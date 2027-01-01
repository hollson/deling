import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { window } from '@kit.ArkUI';
import { KeyboardAvoidMode } from '@ohos.arkui.UIContext';
import { Constants } from '../common/Constants';
import { SettingsKeys, SettingsStore } from 'utils';

const TAG: string = "EntryAbility";

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(Constants.DOMAIN, TAG, '%{public}s', 'Ability onCreate');
  }

  onDestroy(): void {
    hilog.info(Constants.DOMAIN, TAG, '%{public}s', 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    hilog.info(Constants.DOMAIN, TAG, '%{public}s', 'Ability onWindowStageCreate');

    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(Constants.DOMAIN, TAG, 'Failed to load the content. Cause: %{public}s', JSON.stringify(err) ?? '');
        return;
      }
      hilog.info(Constants.DOMAIN, TAG, 'Succeeded in loading the content.');

      // 键盘避让用 RESIZE：窗口随键盘收缩，底部字段可滚动到可视区；默认 OFFSET 整体上抬会遮住底部字段
      windowStage.getMainWindowSync().getUIContext().setKeyboardAvoidMode(KeyboardAvoidMode.RESIZE);

      // 按偏好设置窗口隐私模式，默认开启，防截屏与录屏泄露验证码
      SettingsStore.get(this.context).getBool(SettingsKeys.BLOCK_SCREENSHOT, true).then((block: boolean) => {
        windowStage.getMainWindow().then((mainWindow: window.Window) => {
          mainWindow.setWindowPrivacyMode(block).catch((privacyErr: BusinessError) => {
            hilog.error(Constants.DOMAIN, TAG, 'Failed to set window privacy mode. Cause: %{public}s', privacyErr.message);
          });
        });
      }).catch((e: BusinessError) => {
        hilog.error(Constants.DOMAIN, TAG, 'Read blockScreenshot preference failed. Cause: %{public}s', e.message);
      });
    });
  }

  onWindowStageDestroy(): void {
    hilog.info(Constants.DOMAIN, TAG, '%{public}s', 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    hilog.info(Constants.DOMAIN, TAG, '%{public}s', 'Ability onForeground');
  }

  onBackground(): void {
    hilog.info(Constants.DOMAIN, TAG, '%{public}s', 'Ability onBackground');
  }
}
