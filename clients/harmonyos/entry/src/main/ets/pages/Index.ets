import { webview } from '@kit.ArkWeb';
import { common } from '@kit.AbilityKit';
import { picker, fileIo } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { window } from '@kit.ArkUI';
import { AudioTrackerService } from '../services/AudioTrackerService';
import { DisplayInsetsHelper, DisplayInsetsSnapshot } from '../services/DisplayInsetsHelper';
import { HealthServiceBridge } from '../services/HealthServiceBridge';
import { LocalAiBridge } from '../services/LocalAiBridge';

const VIRTUAL_ORIGIN = 'https://appassets.harmonyos.podhours';
const START_URL = `${VIRTUAL_ORIGIN}/index.html`;
const SPA_ROUTES: string[] = ['/', '/import', '/report', '/catalog', '/tools', '/leaderboard'];

interface AppearanceMessage {
  background?: string;
  scheme?: string;
  theme?: string;
}

interface SaveChunkMessage {
  stage: string;
  filename?: string;
  mime?: string;
  data?: string;
}

/**
 * 供前端工作台通过标准 JS Proxy 调用的鸿蒙原生桥接门面。
 * 与 Android WebView 同构：统一响应 Audio / Playback / Health / Appearance / Save 五类通道。
 */
class PodHoursNativeBridge {
  private readonly hostPage: Index;

  constructor(hostPage: Index) {
    this.hostPage = hostPage;
  }

  postAudio(action: string): void {
    this.hostPage.handleAudioAction(action);
  }

  postPlayback(action: string): void {
    this.hostPage.handlePlaybackAction(action);
  }

  postHealth(action: string): void {
    this.hostPage.handleHealthAction(action);
  }

  postAppearance(payload: string): void {
    this.hostPage.handleAppearanceAction(payload);
  }

  postSave(payload: string): void {
    this.hostPage.handleSaveAction(payload);
  }

  postLocalAI(action: string): void {
    this.hostPage.handleLocalAIAction(action);
  }
}

@Entry
@Component
struct Index {
  private webController: webview.WebviewController = new webview.WebviewController();
  private audioTracker: AudioTrackerService | null = null;
  private healthBridge: HealthServiceBridge | null = null;
  private localAiBridge: LocalAiBridge = new LocalAiBridge();
  private displayHelper: DisplayInsetsHelper = new DisplayInsetsHelper();
  private nativeBridge: PodHoursNativeBridge = new PodHoursNativeBridge(this);
  private saveFilename: string = 'PodHours-Report.png';
  private saveChunks: string[] = [];
  @State private pageBackground: string = '#0B1117';
  @State private keyboardInsetVp: number = 0;

  aboutToAppear(): void {
    const context = AppStorage.get<common.UIAbilityContext>('podhoursContext');
    if (context) {
      this.audioTracker = new AudioTrackerService(context);
      this.healthBridge = new HealthServiceBridge(context);
      this.audioTracker.setPlaybackListener((json: string) => {
        this.dispatchBridgeEvent('PodHoursPlayback', json);
      });
    }
    this.displayHelper.start(this.getUIContext(), (snapshot: DisplayInsetsSnapshot, payloadJson: string) => {
      this.keyboardInsetVp = snapshot.keyboardBottom;
      this.dispatchBridgeEvent('PodHoursDisplay', payloadJson);
    });
  }

  aboutToDisappear(): void {
    this.displayHelper.stop();
    this.audioTracker?.stop();
  }

  private dispatchBridgeEvent(channel: string, jsonPayload: string): void {
    const safeJson = JSON.stringify(jsonPayload);
    const js = `window.${channel} && typeof window.${channel}.onmessage === 'function' && window.${channel}.onmessage({ data: ${safeJson} });`;
    try {
      this.webController.runJavaScript(js);
    } catch (e) {
      // 页面尚未就绪时静默跳过
    }
  }

  private injectShimScript(): void {
    const deviceLabel = JSON.stringify(this.audioTracker?.hostName() ?? 'HarmonyOS');
    const shim = `
      (function () {
        if (window.__podHoursHarmonyReady) return;
        window.__podHoursHarmonyReady = true;
        window.PodHoursHarmony = { platform: 'HarmonyOS', deviceName: ${deviceLabel} };
        window.PodHoursAudio = { onmessage: null, postMessage: function (m) { window.__PodHoursBridge.postAudio(String(m)); } };
        window.PodHoursPlayback = { onmessage: null, postMessage: function (m) { window.__PodHoursBridge.postPlayback(String(m)); } };
        window.PodHoursHealth = { onmessage: null, postMessage: function (m) { window.__PodHoursBridge.postHealth(String(m)); } };
        window.PodHoursAppearance = { postMessage: function (m) { window.__PodHoursBridge.postAppearance(String(m)); } };
        window.PodHoursSave = { postMessage: function (m) { window.__PodHoursBridge.postSave(String(m)); } };
        window.PodHoursLocalAI = { onmessage: null, postMessage: function (m) { window.__PodHoursBridge.postLocalAI(String(m)); } };
        if (!window.PodHoursDisplay) {
          window.PodHoursDisplay = { setNativeInsets: function () {}, onmessage: null };
        }
      })();
    `;
    try {
      this.webController.runJavaScript(shim);
    } catch (e) {
      // 忽略注入时机异常
    }
  }

  handleAudioAction(action: string): void {
    if (action === 'snapshot' && this.audioTracker) {
      this.audioTracker.getOutputsSnapshot(false).then((snap) => {
        this.dispatchBridgeEvent('PodHoursAudio', JSON.stringify(snap));
      }).catch(() => {});
    }
  }

  handlePlaybackAction(action: string): void {
    if (!this.audioTracker) return;
    if (action === 'start') {
      this.audioTracker.start();
    } else if (action === 'stop') {
      this.audioTracker.stop();
    } else if (action === 'reset') {
      this.audioTracker.resetAll();
    } else if (action === 'export') {
      this.dispatchBridgeEvent('PodHoursPlayback', this.audioTracker.exportSessionsPayload());
    } else if (action === 'status') {
      this.audioTracker.pushSnapshot();
    }
  }

  handleHealthAction(action: string): void {
    if (!this.healthBridge) return;
    if (action === 'status') {
      this.dispatchBridgeEvent('PodHoursHealth', JSON.stringify(this.healthBridge.baseStatus()));
    } else if (action === 'read') {
      this.healthBridge.readRecentSummary().then((summary) => {
        this.dispatchBridgeEvent('PodHoursHealth', JSON.stringify(summary));
      }).catch(() => {});
    } else if (action === 'open_vendor_health') {
      this.healthBridge.openHuaweiHealth().catch(() => {});
    }
  }

  handleLocalAIAction(action: string): void {
    if (action === 'probe') {
      this.dispatchBridgeEvent('PodHoursLocalAI', JSON.stringify(this.localAiBridge.probe()));
    }
  }

  handleAppearanceAction(payload: string): void {
    try {
      const parsed = JSON.parse(payload) as AppearanceMessage;
      const bg = parsed.background ?? '';
      if (!/^#[0-9a-fA-F]{6}$/.test(bg)) return;
      this.pageBackground = bg;
      const isLight = parsed.scheme === 'light';
      const mainWin = AppStorage.get<window.Window>('podhoursMainWindow');
      if (mainWin) {
        mainWin.setWindowSystemBarProperties({
          statusBarColor: '#00000000',
          navigationBarColor: '#00000000',
          statusBarContentColor: isLight ? '#101F22' : '#F3F6FA',
          navigationBarContentColor: isLight ? '#101F22' : '#F3F6FA',
        }).catch(() => {});
      }
    } catch (e) {
      // 忽略格式异常的主题消息
    }
  }

  handleSaveAction(payload: string): void {
    try {
      const msg = JSON.parse(payload) as SaveChunkMessage;
      if (msg.stage === 'start') {
        this.saveFilename = msg.filename || 'PodHours-Export.json';
        this.saveChunks = [];
      } else if (msg.stage === 'chunk' && msg.data) {
        this.saveChunks.push(msg.data);
      } else if (msg.stage === 'finish') {
        const joined = this.saveChunks.join('');
        this.saveChunks = [];
        this.saveBase64File(this.saveFilename, joined).catch(() => {});
      }
    } catch (e) {
      // 忽略异常分块
    }
  }

  private async saveBase64File(filename: string, base64Data: string): Promise<void> {
    const context = AppStorage.get<common.UIAbilityContext>('podhoursContext');
    if (!context) return;
    const docPicker = new picker.DocumentViewPicker(context);
    const saveOpts = new picker.DocumentSaveOptions();
    saveOpts.newFileNames = [filename];
    const uris = await docPicker.save(saveOpts);
    if (!uris || uris.length === 0) return;
    const helper = new util.Base64Helper();
    const bytes = helper.decodeSync(base64Data);
    const file = fileIo.openSync(uris[0], fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
    try {
      fileIo.writeSync(file.fd, bytes.buffer);
    } finally {
      fileIo.closeSync(file);
    }
  }

  private resolveMimeType(path: string): string {
    const lower = path.toLowerCase();
    if (lower.endsWith('.html')) return 'text/html';
    if (lower.endsWith('.js') || lower.endsWith('.mjs')) return 'text/javascript';
    if (lower.endsWith('.css')) return 'text/css';
    if (lower.endsWith('.json')) return 'application/json';
    if (lower.endsWith('.svg')) return 'image/svg+xml';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.png')) return 'image/png';
    return 'text/plain';
  }

  private interceptVirtualAsset(requestUrl: string): WebResourceResponse | null {
    if (!requestUrl.startsWith(VIRTUAL_ORIGIN)) return null;
    let relPath = requestUrl.slice(VIRTUAL_ORIGIN.length).split('?')[0].split('#')[0];
    if (SPA_ROUTES.indexOf(relPath) !== -1) {
      relPath = '/index.html';
    }
    relPath = relPath.replace(/^\/assets\/(?:v-[0-9a-f]{10}\/)?/, '/');
    const cleanRel = relPath.replace(/^\/+/, '');
    if (!cleanRel || cleanRel.indexOf('..') !== -1) return null;

    const response = new WebResourceResponse();
    response.setResponseData($rawfile(`web/${cleanRel}`));
    response.setResponseEncoding('utf-8');
    response.setResponseMimeType(this.resolveMimeType(cleanRel));
    response.setResponseCode(200);
    response.setReasonMessage('OK');
    response.setResponseIsReady(true);
    return response;
  }

  build() {
    Column() {
      Web({ src: START_URL, controller: this.webController })
        .width('100%')
        .height('100%')
        .javaScriptAccess(true)
        .domStorageAccess(true)
        .cacheMode(CacheMode.Default)
        .fileAccess(false)
        .mixedMode(MixedMode.None)
        .backgroundColor(this.pageBackground)
        .javaScriptProxy({
          object: this.nativeBridge,
          name: '__PodHoursBridge',
          methodList: ['postAudio', 'postPlayback', 'postHealth', 'postAppearance', 'postSave', 'postLocalAI'],
          controller: this.webController,
        })
        .onPageBegin(() => {
          this.injectShimScript();
        })
        .onPageEnd(() => {
          this.injectShimScript();
          this.dispatchBridgeEvent('PodHoursDisplay', this.displayHelper.currentJsonPayload());
        })
        .onInterceptRequest((event) => {
          if (!event) return null;
          return this.interceptVirtualAsset(event.request.getRequestUrl());
        })
        .onShowFileSelector((event) => {
          if (!event) return false;
          const context = AppStorage.get<common.UIAbilityContext>('podhoursContext');
          if (!context) return false;
          const docPicker = new picker.DocumentViewPicker(context);
          const selectOpts = new picker.DocumentSelectOptions();
          selectOpts.maxSelectNumber = 1;
          selectOpts.fileSuffixFilters = ['.zip', '.xml', '.json', '.csv'];
          docPicker.select(selectOpts).then((uris: string[]) => {
            event.result.handleFileList(uris);
          }).catch(() => {
            event.result.handleFileList([]);
          });
          return true;
        })
    }
    .width('100%')
    .height('100%')
    .padding({ bottom: this.keyboardInsetVp })
    .backgroundColor(this.pageBackground)
  }
}
