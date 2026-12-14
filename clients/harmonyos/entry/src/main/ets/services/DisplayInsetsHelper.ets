import { display, UIContext, window } from '@kit.ArkUI';

export interface DisplayInsetsSnapshot {
  top: number;
  right: number;
  bottom: number;
  left: number;
  corner: number;
  cutout: boolean;
  keyboardBottom: number;
}

/**
 * 采集鸿蒙系统状态栏、刘海/单双/三挖孔（TYPE_CUTOUT）、手势导航条（TYPE_NAVIGATION_INDICATOR）
 * 与曲面瀑布屏安全边距，转换为逻辑像素 vp 并下发至 ArkWeb 前端 PodHoursDisplay 通道。
 */
export class DisplayInsetsHelper {
  private mainWindow: window.Window | undefined = undefined;
  private uiContext: UIContext | undefined = undefined;
  private changeCallback: ((data: window.AvoidAreaOptions) => void) | undefined = undefined;
  private latestSnapshot: DisplayInsetsSnapshot = {
    top: 0,
    right: 0,
    bottom: 0,
    left: 0,
    corner: 0,
    cutout: false,
    keyboardBottom: 0,
  };
  private listener: ((snapshot: DisplayInsetsSnapshot, payloadJson: string) => void) | undefined = undefined;

  start(uiContext: UIContext | undefined, onUpdate: (snapshot: DisplayInsetsSnapshot, payloadJson: string) => void): void {
    this.uiContext = uiContext;
    this.listener = onUpdate;
    const win = AppStorage.get<window.Window>('podhoursMainWindow');
    if (!win) return;
    this.mainWindow = win;
    this.changeCallback = (_data: window.AvoidAreaOptions) => {
      void this.refreshAndEmit();
    };
    win.on('avoidAreaChange', this.changeCallback);
    void this.refreshAndEmit();
  }

  stop(): void {
    if (this.mainWindow && this.changeCallback) {
      try {
        this.mainWindow.off('avoidAreaChange', this.changeCallback);
      } catch (e) {
        // 忽略窗口销毁阶段取消订阅异常
      }
    }
    this.changeCallback = undefined;
    this.listener = undefined;
  }

  currentJsonPayload(): string {
    return this.buildJson(this.latestSnapshot);
  }

  private toVp(pxVal: number): number {
    if (pxVal <= 0) return 0;
    const raw = this.uiContext ? this.uiContext.px2vp(pxVal) : px2vp(pxVal);
    return Math.max(0, Math.min(120, Math.round(raw)));
  }

  async refreshAndEmit(): Promise<void> {
    if (!this.mainWindow) return;
    try {
      const sysArea = this.mainWindow.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM);
      const cutoutArea = this.mainWindow.getWindowAvoidArea(window.AvoidAreaType.TYPE_CUTOUT);
      const navArea = this.mainWindow.getWindowAvoidArea(window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR);
      const kbArea = this.mainWindow.getWindowAvoidArea(window.AvoidAreaType.TYPE_KEYBOARD);

      let topPx = Math.max(sysArea.topRect.height, cutoutArea.topRect.height, navArea.topRect.height);
      let rightPx = Math.max(sysArea.rightRect.width, cutoutArea.rightRect.width, navArea.rightRect.width);
      let bottomPx = Math.max(sysArea.bottomRect.height, cutoutArea.bottomRect.height, navArea.bottomRect.height);
      let leftPx = Math.max(sysArea.leftRect.width, cutoutArea.leftRect.width, navArea.leftRect.width);
      let hasCutout = cutoutArea.topRect.height > 0 || cutoutArea.leftRect.width > 0
        || cutoutArea.rightRect.width > 0 || cutoutArea.bottomRect.height > 0;
      let hasWaterfall = false;

      try {
        const defaultDisplay = display.getDefaultDisplaySync();
        const cutoutInfo = await defaultDisplay.getCutoutInfo();
        if (cutoutInfo.boundingRects && cutoutInfo.boundingRects.length > 0) {
          hasCutout = true;
        }
        const wf = cutoutInfo.waterfallDisplayAreaRects;
        if (wf) {
          if (wf.left.width > 0) {
            leftPx = Math.max(leftPx, wf.left.width);
            hasWaterfall = true;
          }
          if (wf.right.width > 0) {
            rightPx = Math.max(rightPx, wf.right.width);
            hasWaterfall = true;
          }
          if (wf.top.height > 0) topPx = Math.max(topPx, wf.top.height);
          if (wf.bottom.height > 0) bottomPx = Math.max(bottomPx, wf.bottom.height);
        }
      } catch (e) {
        // 部分设备无瀑布屏曲边或挖孔信息时保持窗口避让区域基线
      }

      const top = this.toVp(topPx);
      const right = this.toVp(rightPx);
      const bottom = this.toVp(bottomPx);
      const left = this.toVp(leftPx);
      const keyboardBottom = this.toVp(Math.max(0, kbArea.bottomRect.height - bottomPx));
      // 鸿蒙端全面屏圆角/瀑布曲屏给予适度默认角弧避让基准，仍支持网页内面板继续手调
      const corner = hasWaterfall ? 14 : ((bottom > 0 || hasCutout) ? 10 : 0);

      this.latestSnapshot = { top, right, bottom, left, corner, cutout: hasCutout, keyboardBottom };
      if (this.listener) {
        this.listener(this.latestSnapshot, this.buildJson(this.latestSnapshot));
      }
    } catch (e) {
      // 窗口未就绪时等待下次回调
    }
  }

  private buildJson(s: DisplayInsetsSnapshot): string {
    return `{"source":"HarmonyOS 避让区","top":${s.top},"right":${s.right},"bottom":${s.bottom},"left":${s.left},"corner":${s.corner},"cutout":${s.cutout}}`;
  }
}
