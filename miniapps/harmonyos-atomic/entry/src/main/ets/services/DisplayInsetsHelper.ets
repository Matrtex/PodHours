import { display, UIContext, window } from '@kit.ArkUI';

export interface AtomicInsets {
  top: number;
  right: number;
  bottom: number;
  left: number;
  corner: number;
  cutout: boolean;
}

/**
 * 元服务异形屏避让采集器：实时读取状态栏、挖孔 / 刘海、导航条与曲面瀑布屏安全区。
 */
export class DisplayInsetsHelper {
  private mainWindow: window.Window | undefined = undefined;
  private uiContext: UIContext | undefined = undefined;
  private callback: ((data: window.AvoidAreaOptions) => void) | undefined = undefined;

  start(uiContext: UIContext | undefined, onUpdate: (insets: AtomicInsets) => void): void {
    this.uiContext = uiContext;
    const win = AppStorage.get<window.Window>('atomicMainWindow');
    if (!win) return;
    this.mainWindow = win;
    this.callback = () => {
      void this.measure().then(onUpdate);
    };
    win.on('avoidAreaChange', this.callback);
    void this.measure().then(onUpdate);
  }

  stop(): void {
    if (this.mainWindow && this.callback) {
      try {
        this.mainWindow.off('avoidAreaChange', this.callback);
      } catch (_e) {
        // 忽略窗口已释放时的解绑异常
      }
    }
    this.callback = undefined;
  }

  private toVp(pxVal: number): number {
    if (pxVal <= 0) return 0;
    const raw = this.uiContext ? this.uiContext.px2vp(pxVal) : px2vp(pxVal);
    return Math.max(0, Math.min(120, Math.round(raw)));
  }

  async measure(): Promise<AtomicInsets> {
    if (!this.mainWindow) {
      return { top: 36, right: 0, bottom: 20, left: 0, corner: 8, cutout: false };
    }
    try {
      const sys = this.mainWindow.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM);
      const cut = this.mainWindow.getWindowAvoidArea(window.AvoidAreaType.TYPE_CUTOUT);
      const nav = this.mainWindow.getWindowAvoidArea(window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR);
      let topPx = Math.max(sys.topRect.height, cut.topRect.height);
      let rightPx = Math.max(sys.rightRect.width, cut.rightRect.width);
      let bottomPx = Math.max(sys.bottomRect.height, nav.bottomRect.height);
      let leftPx = Math.max(sys.leftRect.width, cut.leftRect.width);
      let hasCutout = cut.topRect.height > 0 || cut.leftRect.width > 0 || cut.rightRect.width > 0;
      let hasWaterfall = false;

      try {
        const info = await display.getDefaultDisplaySync().getCutoutInfo();
        if (info.boundingRects && info.boundingRects.length > 0) hasCutout = true;
        const wf = info.waterfallDisplayAreaRects;
        if (wf && (wf.left.width > 0 || wf.right.width > 0)) {
          leftPx = Math.max(leftPx, wf.left.width);
          rightPx = Math.max(rightPx, wf.right.width);
          hasWaterfall = true;
        }
      } catch (_e) {
        // 模拟设备无挖孔元数据
      }

      return {
        top: this.toVp(topPx),
        right: this.toVp(rightPx),
        bottom: this.toVp(bottomPx),
        left: this.toVp(leftPx),
        corner: hasWaterfall ? 16 : (hasCutout ? 10 : 0),
        cutout: hasCutout,
      };
    } catch (_e) {
      return { top: 36, right: 0, bottom: 20, left: 0, corner: 8, cutout: false };
    }
  }
}
