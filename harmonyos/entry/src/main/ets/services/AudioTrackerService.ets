import { audio } from '@kit.AudioKit';
import { preferences } from '@kit.ArkData';
import { deviceInfo } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';

export interface TrackedSession {
  start: number;
  end: number;
  db: number;
  name: string;
  manufacturer: string;
  model: string;
  source: string;
}

export interface AudioOutputsSnapshot {
  host: string;
  available: string[];
  media: string[];
  changed: boolean;
}

export interface PlaybackSnapshot {
  host: string;
  running: boolean;
  playing: boolean;
  seconds: number;
  activeDevice: string;
  estimatedDb: number;
  savedCount: number;
  savedSeconds: number;
}

const PREFS_NAME = 'podhours_harmony_sessions';
const KEY_SESSIONS = 'sessions_json';
const MAX_SESSIONS = 500;
const MIN_SEGMENT_MS = 15_000;

/**
 * 鸿蒙原生音频路由识别与本机聆听历史持久化服务（基于 @kit.AudioKit + @kit.ArkData）。
 * HarmonyOS NEXT 尚未提供系统级耳机音频暴露分贝直读接口，本服务通过检测蓝牙/USB/有线耳机输出
 * 与媒体音量比例保守估算参考响度（dB）并持久化至本机首选项，支持一键载入报告与 JSON 导出。
 */
export class AudioTrackerService {
  private readonly context: common.UIAbilityContext;
  private readonly audioManager: audio.AudioManager;
  private prefStore: preferences.Preferences | null = null;
  private timerId: number = -1;
  private running: boolean = false;
  private playing: boolean = false;
  private activeMillis: number = 0;
  private lastTickMs: number = 0;
  private segmentStartEpoch: number = 0;
  private segmentActiveMs: number = 0;
  private segmentDbWeighted: number = 0;
  private activeDevice: string = '';
  private estimatedDb: number = 66.0;
  private onPlaybackPush: ((json: string) => void) | null = null;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
    this.audioManager = audio.getAudioManager();
    this.initPrefs();
  }

  private initPrefs(): void {
    try {
      this.prefStore = preferences.getPreferencesSync(this.context, { name: PREFS_NAME });
    } catch (e) {
      this.prefStore = null;
    }
  }

  hostName(): string {
    const brand = deviceInfo.brand ?? 'HarmonyOS';
    const market = deviceInfo.marketName || deviceInfo.productModel || 'Device';
    return market.toLowerCase().startsWith(brand.toLowerCase()) ? market : `${brand} ${market}`;
  }

  setPlaybackListener(listener: (json: string) => void): void {
    this.onPlaybackPush = listener;
  }

  async getOutputsSnapshot(changed: boolean): Promise<AudioOutputsSnapshot> {
    const available: string[] = [];
    const media: string[] = [];
    try {
      const routing = this.audioManager.getRoutingManager();
      const descList = await routing.getDevices(audio.DeviceFlag.OUTPUT_DEVICES_FLAG);
      for (const dev of descList) {
        const label = this.formatDeviceLabel(dev);
        if (label && available.indexOf(label) === -1) {
          available.push(label);
        }
      }
      const mediaDesc = await routing.getPreferredOutputDeviceForRendererInfo({
        usage: audio.StreamUsage.STREAM_USAGE_MUSIC,
        rendererFlags: 0,
      });
      for (const dev of mediaDesc) {
        const label = this.formatDeviceLabel(dev);
        if (label && media.indexOf(label) === -1) {
          media.push(label);
        }
      }
    } catch (e) {
      // 模拟器或无权限场景返回空列表
    }
    return {
      host: this.hostName(),
      available,
      media,
      changed,
    };
  }

  private formatDeviceLabel(dev: audio.AudioDeviceDescriptor): string {
    const name = (dev.name ?? '').trim();
    const kind = this.deviceKindName(dev.deviceType);
    if (!name || name === kind) return kind;
    return `${name} · ${kind}`;
  }

  private deviceKindName(kind: audio.DeviceType): string {
    if (kind === audio.DeviceType.BLUETOOTH_A2DP || kind === audio.DeviceType.BLUETOOTH_SCO) {
      return 'Bluetooth Audio';
    }
    if (kind === audio.DeviceType.USB_HEADSET || kind === audio.DeviceType.USB_ARM_HEADSET) {
      return 'USB Audio';
    }
    if (kind === audio.DeviceType.WIRED_HEADSET || kind === audio.DeviceType.WIRED_HEADPHONES) {
      return 'Wired Audio';
    }
    if (kind === audio.DeviceType.SPEAKER || kind === audio.DeviceType.EARPIECE) {
      return 'Built-in Audio';
    }
    return 'Audio Output';
  }

  private isHeadphoneType(kind: audio.DeviceType): boolean {
    return kind === audio.DeviceType.BLUETOOTH_A2DP
      || kind === audio.DeviceType.BLUETOOTH_SCO
      || kind === audio.DeviceType.USB_HEADSET
      || kind === audio.DeviceType.USB_ARM_HEADSET
      || kind === audio.DeviceType.WIRED_HEADSET
      || kind === audio.DeviceType.WIRED_HEADPHONES;
  }

  private async refreshLiveMetrics(): Promise<void> {
    try {
      const routing = this.audioManager.getRoutingManager();
      const activeList = await routing.getPreferredOutputDeviceForRendererInfo({
        usage: audio.StreamUsage.STREAM_USAGE_MUSIC,
        rendererFlags: 0,
      });
      let detected = '';
      for (const dev of activeList) {
        if (this.isHeadphoneType(dev.deviceType)) {
          detected = (dev.name ?? '').trim() || this.deviceKindName(dev.deviceType);
          break;
        }
      }
      this.activeDevice = detected;

      const volumeMgr = this.audioManager.getVolumeManager();
      const groupMgr = await volumeMgr.getVolumeGroupManager(audio.DEFAULT_VOLUME_GROUP_ID);
      const curVol = await groupMgr.getVolume(audio.AudioVolumeType.MEDIA);
      const maxVol = Math.max(1, await groupMgr.getMaxVolume(audio.AudioVolumeType.MEDIA));
      const ratio = Math.min(1, Math.max(0, curVol / maxVol));
      this.estimatedDb = Math.round((48 + ratio * 46) * 10) / 10;
    } catch (e) {
      // 保持上次采样值
    }
  }

  private async isMediaPlaying(): Promise<boolean> {
    try {
      const streamMgr = this.audioManager.getStreamManager();
      return await streamMgr.isActive(audio.AudioVolumeType.MEDIA);
    } catch (e) {
      return false;
    }
  }

  start(): void {
    if (this.running) return;
    this.running = true;
    this.lastTickMs = Date.now();
    this.tick();
  }

  stop(): void {
    if (!this.running) return;
    if (this.timerId !== -1) {
      clearTimeout(this.timerId);
      this.timerId = -1;
    }
    this.accumulate(Date.now());
    this.flushSegment();
    this.running = false;
    this.playing = false;
    this.pushSnapshot();
  }

  resetAll(): void {
    this.stop();
    this.activeMillis = 0;
    this.writeSessions([]);
    this.pushSnapshot();
  }

  private tick(): void {
    if (!this.running) return;
    const now = Date.now();
    const prevDevice = this.activeDevice;
    this.refreshLiveMetrics().then(async () => {
      if (!this.running) return;
      if (this.playing && prevDevice !== this.activeDevice) {
        this.flushSegment();
      }
      this.accumulate(now);
      this.lastTickMs = now;
      const nowPlaying = await this.isMediaPlaying();
      if (this.playing && !nowPlaying) {
        this.flushSegment();
      }
      this.playing = nowPlaying;
      if (this.playing && this.segmentStartEpoch === 0) {
        this.segmentStartEpoch = now;
      }
      this.pushSnapshot();
      this.timerId = setTimeout(() => this.tick(), 1000);
    }).catch(() => {
      if (this.running) {
        this.timerId = setTimeout(() => this.tick(), 1000);
      }
    });
  }

  private accumulate(now: number): void {
    if (!this.playing) return;
    const delta = Math.min(Math.max(0, now - this.lastTickMs), 1500);
    this.activeMillis += delta;
    this.segmentActiveMs += delta;
    this.segmentDbWeighted += this.estimatedDb * delta;
    if (this.segmentActiveMs >= 300_000) {
      this.flushSegment();
      this.segmentStartEpoch = now;
    }
  }

  private flushSegment(): void {
    if (this.segmentStartEpoch <= 0 || this.segmentActiveMs < MIN_SEGMENT_MS) {
      this.segmentStartEpoch = 0;
      this.segmentActiveMs = 0;
      this.segmentDbWeighted = 0;
      return;
    }
    const start = this.segmentStartEpoch;
    const end = Math.max(start + this.segmentActiveMs, Date.now());
    const avgDb = Math.round((this.segmentDbWeighted / Math.max(1, this.segmentActiveMs)) * 10) / 10;
    const list = this.readSessions();
    list.push({
      start,
      end,
      db: avgDb,
      name: this.activeDevice || `${this.hostName()} Speaker`,
      manufacturer: deviceInfo.brand ?? 'Huawei',
      model: deviceInfo.productModel ?? '',
      source: 'HarmonyOS AudioKit (Estimated)',
    });
    const trimmed = list.length > MAX_SESSIONS ? list.slice(list.length - MAX_SESSIONS) : list;
    this.writeSessions(trimmed);
    this.segmentStartEpoch = 0;
    this.segmentActiveMs = 0;
    this.segmentDbWeighted = 0;
  }

  readSessions(): TrackedSession[] {
    if (!this.prefStore) return [];
    try {
      const raw = this.prefStore.getSync(KEY_SESSIONS, '[]') as string;
      const parsed = JSON.parse(raw) as TrackedSession[];
      return Array.isArray(parsed) ? parsed : [];
    } catch (e) {
      return [];
    }
  }

  private writeSessions(list: TrackedSession[]): void {
    if (!this.prefStore) return;
    try {
      this.prefStore.putSync(KEY_SESSIONS, JSON.stringify(list));
      this.prefStore.flush().catch(() => {});
    } catch (e) {
      // 忽略写入异常
    }
  }

  buildSnapshot(): PlaybackSnapshot {
    const sessions = this.readSessions();
    let savedSeconds = 0;
    for (const s of sessions) {
      if (s.end > s.start) savedSeconds += Math.floor((s.end - s.start) / 1000);
    }
    return {
      host: this.hostName(),
      running: this.running,
      playing: this.playing,
      seconds: Math.floor(this.activeMillis / 1000),
      activeDevice: this.activeDevice,
      estimatedDb: this.estimatedDb,
      savedCount: sessions.length,
      savedSeconds,
    };
  }

  exportSessionsPayload(): string {
    this.flushSegment();
    return JSON.stringify({
      type: 'sessions',
      host: this.hostName(),
      sessions: this.readSessions(),
    });
  }

  pushSnapshot(): void {
    if (this.onPlaybackPush) {
      this.onPlaybackPush(JSON.stringify(this.buildSnapshot()));
    }
  }
}
