import { webview } from '@kit.ArkWeb';
import { http } from '@kit.NetworkKit';
import { AtomicInsets, DisplayInsetsHelper } from '../services/DisplayInsetsHelper';

interface BoardItem {
  rank: number;
  nickname: string;
  minutes: number;
}

interface BoardResponse {
  entries?: BoardItem[];
}

const ORIGINS: string[] = ['https://podhours.daipai.dev', 'https://podhours-api.daipai.dev'];

/**
 * PodHours 鸿蒙元服务首页：轻工作台（WHO 护耳预算 + 异形屏避让手调）、实时公开榜单与完整网页工作台。
 */
@Entry
@Component
struct Index {
  @StorageLink('atomicInitialTab') activeTab: string = 'lite';
  @State db: number = 75;
  @State boardPeriod: string = 'week';
  @State boardLoading: boolean = false;
  @State boardError: string = '';
  @State boardEntries: BoardItem[] = [];
  @State sysInsets: AtomicInsets = { top: 36, right: 0, bottom: 20, left: 0, corner: 8, cutout: false };
  @State extraTop: number = 0;
  @State extraBottom: number = 0;
  @State extraSide: number = 0;
  @State extraCorner: number = 0;
  @State glassOpacity: number = 55;

  private insetsHelper: DisplayInsetsHelper = new DisplayInsetsHelper();
  private webController: webview.WebviewController = new webview.WebviewController();
  // 按周期缓存 60 秒公开榜单数据，避免来回切 Tab / 周期重复发起网络请求
  private boardCache: Map<string, { ts: number; items: BoardItem[] }> = new Map();

  aboutToAppear(): void {
    this.insetsHelper.start(this.getUIContext(), (snapshot: AtomicInsets) => {
      this.sysInsets = snapshot;
      this.pushInsetsToWeb();
    });
    void this.loadBoard('week');
  }

  aboutToDisappear(): void {
    this.insetsHelper.stop();
  }

  private whoWeeklyText(): string {
    const hours = 40 * Math.pow(2, (80 - this.db) / 3);
    const rounded = hours >= 100 ? Math.round(hours) : Math.round(hours * 10) / 10;
    return `${rounded} 小时 / 周`;
  }

  private formatMin(minutes: number): string {
    const m = Math.round(minutes);
    if (m < 60) return `${m} 分钟`;
    const h = Math.floor(m / 60);
    return `${h} 小时${m % 60 ? ` ${m % 60} 分` : ''}`;
  }

  private pushInsetsToWeb(): void {
    const payload = JSON.stringify({
      source: 'HarmonyOS 元服务避让区',
      top: this.sysInsets.top + this.extraTop,
      right: this.sysInsets.right + this.extraSide,
      bottom: this.sysInsets.bottom + this.extraBottom,
      left: this.sysInsets.left + this.extraSide,
      corner: this.sysInsets.corner + this.extraCorner,
      cutout: this.sysInsets.cutout,
    });
    try {
      this.webController.runJavaScript(`window.PodHoursDisplay?.setNativeInsets?.(${payload});`);
      this.webController.runJavaScript(`window.PodHoursGlass?.set?.(${this.glassOpacity});`);
    } catch (_e) {
      // ArkWeb 尚未挂载时跳过
    }
  }

  private cardBgColor(): string {
    const ratio = Math.max(0, Math.min(100, this.glassOpacity)) / 100;
    const alpha = Math.round((0.96 - ratio * 0.4) * 255).toString(16).padStart(2, '0').toUpperCase();
    return `#${alpha}151B23`;
  }

  private cardBorderColor(): string {
    const ratio = Math.max(0, Math.min(100, this.glassOpacity)) / 100;
    const alpha = Math.round((0.08 + ratio * 0.14) * 255).toString(16).padStart(2, '0').toUpperCase();
    return `#${alpha}FFFFFF`;
  }

  private applyGlassOpacity(nextPct: number): void {
    this.glassOpacity = Math.round(Math.max(0, Math.min(100, nextPct)));
    try {
      this.webController.runJavaScript(`window.PodHoursGlass?.set?.(${this.glassOpacity});`);
    } catch (_e) {
      // ArkWeb 尚未挂载时跳过
    }
  }

  private async loadBoard(period: string): Promise<void> {
    this.boardPeriod = period;
    const hit = this.boardCache.get(period);
    if (hit && Date.now() - hit.ts < 60000) {
      this.boardEntries = hit.items;
      this.boardLoading = false;
      this.boardError = '';
      return;
    }
    this.boardLoading = true;
    this.boardError = '';
    for (const origin of ORIGINS) {
      const client = http.createHttp();
      try {
        const res = await client.request(`${origin}/api/v2/board/${period}`, {
          method: http.RequestMethod.GET,
          expectDataType: http.HttpDataType.OBJECT,
          connectTimeout: 8000,
          readTimeout: 8000,
        });
        if (res.responseCode >= 200 && res.responseCode < 300 && res.result) {
          const body = res.result as BoardResponse;
          const items = (body.entries ?? []).slice(0, 30);
          this.boardEntries = items;
          this.boardCache.set(period, { ts: Date.now(), items });
          this.boardLoading = false;
          client.destroy();
          return;
        }
      } catch (_e) {
        // 主域不可用时尝试备用 API 域名
      } finally {
        client.destroy();
      }
    }
    this.boardLoading = false;
    this.boardError = '暂时无法连接到榜单服务，请稍后重试。';
  }

  @Builder
  private buildLiteView() {
    Scroll() {
      Column({ space: 14 }) {
        Column({ space: 6 }) {
          Text('PodHours 鸿蒙元服务')
            .fontSize(22).fontWeight(FontWeight.Bolder).fontColor('#7CE8D3')
          Text('免安装即点即用 · 护耳安全预算、异形屏手调与 1,777 款音频设备工作台')
            .fontSize(13).fontColor('#8B95A5')
        }
        .width('100%').padding(16).borderRadius(20).backgroundColor(this.cardBgColor()).border({ width: 1, color: this.cardBorderColor() }).alignItems(HorizontalAlign.Start)

        Column({ space: 8 }) {
          Text('WHO 安全聆听预算').fontSize(16).fontWeight(FontWeight.Bold).fontColor('#EEF2F6')
          Row() {
            Text(`${this.db} dB`).fontSize(26).fontWeight(FontWeight.Bolder).fontColor('#EEF2F6')
            Blank()
            Text(this.whoWeeklyText()).fontSize(20).fontWeight(FontWeight.Bold).fontColor('#7CE8D3')
          }.width('100%')
          Slider({ value: this.db, min: 55, max: 105, step: 1 })
            .selectedColor('#7CE8D3')
            .onChange((val: number) => { this.db = Math.round(val); })
        }
        .width('100%').padding(16).borderRadius(20).backgroundColor(this.cardBgColor()).border({ width: 1, color: this.cardBorderColor() }).alignItems(HorizontalAlign.Start)

        Column({ space: 8 }) {
          Text('异形屏与屏幕边缘手调').fontSize(16).fontWeight(FontWeight.Bold).fontColor('#EEF2F6')
          Text(`自动避让 + 手调 · 上 ${this.sysInsets.top + this.extraTop} / 下 ${this.sysInsets.bottom + this.extraBottom} / 侧 ${this.extraSide} / R角 ${this.sysInsets.corner + this.extraCorner} vp`)
            .fontSize(12).fontColor('#8B95A5')
          Text(`顶部微调 (${this.extraTop} vp)`).fontSize(12).fontColor('#8B95A5')
          Slider({ value: this.extraTop, min: -12, max: 40, step: 2 }).selectedColor('#7CE8D3')
            .onChange((v: number) => { this.extraTop = Math.round(v); this.pushInsetsToWeb(); })
          Text(`左右与曲面微调 (${this.extraSide} vp)`).fontSize(12).fontColor('#8B95A5')
          Slider({ value: this.extraSide, min: 0, max: 40, step: 2 }).selectedColor('#7CE8D3')
            .onChange((v: number) => { this.extraSide = Math.round(v); this.pushInsetsToWeb(); })
          Text(`四角 R 角弧度 (${this.extraCorner} vp)`).fontSize(12).fontColor('#8B95A5')
          Slider({ value: this.extraCorner, min: 0, max: 32, step: 2 }).selectedColor('#7CE8D3')
            .onChange((v: number) => { this.extraCorner = Math.round(v); this.pushInsetsToWeb(); })
        }
        .width('100%').padding(16).borderRadius(20).backgroundColor(this.cardBgColor()).border({ width: 1, color: this.cardBorderColor() }).alignItems(HorizontalAlign.Start)

        Column({ space: 8 }) {
          Row() {
            Text('液态玻璃通透度').fontSize(16).fontWeight(FontWeight.Bold).fontColor('#EEF2F6')
            Blank()
            Text(`${this.glassOpacity}%`).fontSize(13).fontColor('#7CE8D3')
          }
          .width('100%')
          Text('向左凝实护眼 · 向右晶莹通透，并实时同步到完整网页工作台。')
            .fontSize(12).fontColor('#8B95A5')
          Slider({
            value: this.glassOpacity,
            min: 0,
            max: 100,
            step: 1,
            style: SliderStyle.OutSet,
          })
            .selectedColor('#7CE8D3')
            .trackColor('#2A3340')
            .onChange((val: number) => this.applyGlassOpacity(val))
          Row({ space: 8 }) {
            Button('凝实 15%').layoutWeight(1).height(34).fontSize(12)
              .fontColor(this.glassOpacity <= 25 ? '#062A24' : '#EEF2F6')
              .backgroundColor(this.glassOpacity <= 25 ? '#7CE8D3' : '#1D2530')
              .borderRadius(17)
              .onClick(() => this.applyGlassOpacity(15))
            Button('均衡 55%').layoutWeight(1).height(34).fontSize(12)
              .fontColor(this.glassOpacity > 25 && this.glassOpacity < 75 ? '#062A24' : '#EEF2F6')
              .backgroundColor(this.glassOpacity > 25 && this.glassOpacity < 75 ? '#7CE8D3' : '#1D2530')
              .borderRadius(17)
              .onClick(() => this.applyGlassOpacity(55))
            Button('通透 88%').layoutWeight(1).height(34).fontSize(12)
              .fontColor(this.glassOpacity >= 75 ? '#062A24' : '#EEF2F6')
              .backgroundColor(this.glassOpacity >= 75 ? '#7CE8D3' : '#1D2530')
              .borderRadius(17)
              .onClick(() => this.applyGlassOpacity(88))
          }
          .width('100%')
        }
        .width('100%').padding(16).borderRadius(20).backgroundColor(this.cardBgColor()).border({ width: 1, color: this.cardBorderColor() }).alignItems(HorizontalAlign.Start)

        Column({ space: 8 }) {
          Text('隐私声明与本地边界').fontSize(16).fontWeight(FontWeight.Bold).fontColor('#EEF2F6')
          Text('零账号、零广告追踪，原始健康数据仅在本机解析处理，绝不上传服务器。')
            .fontSize(12).fontColor('#8B95A5')
          Button('查看完整隐私声明')
            .width('100%').height(40).fontSize(14).fontColor('#EEF2F6')
            .backgroundColor('#1D2530').borderRadius(20)
            .onClick(() => {
              AlertDialog.show({
                title: 'PodHours 隐私声明',
                message: '1. 核心承诺：原始健康文件与佩戴记录仅在本机沙箱解析，绝不上传服务器。\n2. 零账号、零广告、零第三方追踪。\n3. 可选联网：仅在您主动查看公开榜单或访问完整网页工作台时发起必要请求。\n4. 非医疗声明：WHO 安全预算与声级统计仅供日常护耳参考，不构成医疗诊断。',
                confirm: { value: '我知道了', action: () => {} },
              });
            })
        }
        .width('100%').padding(16).borderRadius(20).backgroundColor(this.cardBgColor()).border({ width: 1, color: this.cardBorderColor() }).alignItems(HorizontalAlign.Start)
      }
      .padding({
        top: this.sysInsets.top + this.extraTop + 12,
        left: this.sysInsets.left + this.extraSide + 16,
        right: this.sysInsets.right + this.extraSide + 16,
        bottom: 24,
      })
    }
    .layoutWeight(1)
  }

  @Builder
  private buildBoardView() {
    Scroll() {
      Column({ space: 12 }) {
        Row({ space: 8 }) {
          ForEach(['week', 'month', 'year'], (key: string) => {
            Button(key === 'week' ? '本周' : (key === 'month' ? '本月' : '年度'))
              .height(34)
              .layoutWeight(1)
              .fontSize(13)
              .fontColor(this.boardPeriod === key ? '#062A24' : '#8B95A5')
              .backgroundColor(this.boardPeriod === key ? '#7CE8D3' : '#1D2530')
              .borderRadius(17)
              .onClick(() => void this.loadBoard(key))
          })
        }.width('100%')

        if (this.boardLoading) {
          Text('正在加载榜单…').fontColor('#8B95A5').margin({ top: 24 })
        } else if (this.boardError.length > 0) {
          Text(this.boardError).fontColor('#F5C26B').margin({ top: 24 })
        } else {
          ForEach(this.boardEntries, (item: BoardItem) => {
            Row() {
              Text(`${item.rank}`).width(32).fontWeight(FontWeight.Bold).fontColor('#7CE8D3')
              Text(item.nickname).layoutWeight(1).fontColor('#EEF2F6').maxLines(1)
              Text(this.formatMin(item.minutes)).fontColor('#7CE8D3').fontSize(13)
            }
            .width('100%').padding({ top: 12, bottom: 12, left: 14, right: 14 })
            .borderRadius(14).backgroundColor(this.cardBgColor()).border({ width: 1, color: this.cardBorderColor() })
          }, (item: BoardItem) => `${item.rank}-${item.nickname}`)
        }
      }
      .padding({
        top: this.sysInsets.top + this.extraTop + 12,
        left: this.sysInsets.left + this.extraSide + 16,
        right: this.sysInsets.right + this.extraSide + 16,
        bottom: 24,
      })
    }
    .layoutWeight(1)
  }

  build() {
    Column() {
      if (this.activeTab === 'lite') {
        this.buildLiteView()
      } else if (this.activeTab === 'board') {
        this.buildBoardView()
      } else {
        Web({ src: 'https://podhours.daipai.dev/', controller: this.webController })
          .javaScriptAccess(true)
          .domStorageAccess(true)
          .onPageEnd(() => this.pushInsetsToWeb())
          .layoutWeight(1)
          .width('100%')
      }

      Row({ space: 8 }) {
        ForEach([['lite', '轻工作台'], ['board', '榜单'], ['web', '完整网页']], (pair: string[]) => {
          Button(pair[1])
            .height(38)
            .layoutWeight(1)
            .fontSize(13)
            .fontColor(this.activeTab === pair[0] ? '#062A24' : '#EEF2F6')
            .backgroundColor(this.activeTab === pair[0] ? '#7CE8D3' : '#1A222C')
            .borderRadius(19)
            .onClick(() => { this.activeTab = pair[0]; })
        })
      }
      .width('100%')
      .padding({
        top: 10,
        left: this.sysInsets.left + this.extraSide + 14,
        right: this.sysInsets.right + this.extraSide + 14,
        bottom: this.sysInsets.bottom + this.extraBottom + 10,
      })
      .backgroundColor('#10151C')
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#0B0F14')
    .linearGradient({ angle: 145, colors: [['#0F1D2C', 0], ['#0B0F14', 0.55], ['#141828', 1]] })
  }
}
