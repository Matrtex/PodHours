import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';

/**
 * PodHours 鸿蒙元服务主入口：启用全屏沉浸式布局并共享主窗口对象供异形屏避让监听使用。
 */
export default class EntryAbility extends UIAbility {
  onCreate(want: Want, _launchParam: AbilityConstant.LaunchParam): void {
    const tab = want.parameters?.['tab'];
    if (typeof tab === 'string') {
      AppStorage.setOrCreate<string>('atomicInitialTab', tab);
    }
  }

  onNewWant(want: Want, _launchParam: AbilityConstant.LaunchParam): void {
    const tab = want.parameters?.['tab'];
    if (typeof tab === 'string') {
      AppStorage.setOrCreate<string>('atomicInitialTab', tab);
    }
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.getMainWindow((err, win) => {
      if (!err && win) {
        AppStorage.setOrCreate<window.Window>('atomicMainWindow', win);
        try {
          win.setWindowLayoutFullScreen(true);
          win.setWindowSystemBarProperties({
            statusBarColor: '#00000000',
            statusBarContentColor: '#EEF2F6',
            navigationBarColor: '#00000000',
            navigationBarContentColor: '#EEF2F6',
          });
        } catch (_e) {
          // 部分平板 / 2in1 自由窗口模式不支持全屏设置，忽略即可
        }
      }
      windowStage.loadContent('pages/Index');
    });
  }
}
