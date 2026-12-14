import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';

const DOMAIN = 0x0000;
const TAG = 'PodHoursAbility';

/**
 * PodHours HarmonyOS NEXT 主入口（Stage 模型）。
 * 负责初始化沉浸式窗口安全区，并将 UIAbilityContext / Window 实例写入 AppStorage 供原生桥接使用。
 */
export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    AppStorage.setOrCreate('podhoursContext', this.context);
    hilog.info(DOMAIN, TAG, 'PodHours HarmonyOS Ability created: %{public}s', want.abilityName ?? '');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    hilog.info(DOMAIN, TAG, 'WindowStage created');
    windowStage.getMainWindow().then((mainWin: window.Window) => {
      AppStorage.setOrCreate('podhoursMainWindow', mainWin);
      mainWin.setWindowLayoutFullScreen(true).then(() => {
        mainWin.setWindowSystemBarProperties({
          statusBarColor: '#00000000',
          navigationBarColor: '#00000000',
        }).catch(() => {});
      }).catch(() => {
        // 沉浸式全屏初始化失败时回退系统默认布局
      });
    }).catch(() => {
      // 忽略窗口句柄获取异常
    });

    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, 'Failed to load Index page: %{public}s', JSON.stringify(err));
      }
    });
  }

  onForeground(): void {
    AppStorage.setOrCreate('podhoursForeground', true);
  }

  onBackground(): void {
    AppStorage.setOrCreate('podhoursForeground', false);
  }
}
