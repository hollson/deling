/*
 * Copyright (c) 2026 Hollson
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

import {
  AUTH_SUCCESS, ErrorCode, SettingsKeys, SettingsStore, UserAuth,
  getStringSafe, isNoCredential, isNoCredentialError, showErrorToast, showToastSafe
} from "utils";
import { WarningDialog } from "ui";
import { BusinessError } from "@kit.BasicServicesKit";
import { common } from "@kit.AbilityKit";
import { hilog } from "@kit.PerformanceAnalysisKit";
import { window } from "@kit.ArkUI";
import { Constants } from "../common/Constants";
import { SettingsItemClass } from "../model/SettingsItemModel";

const TAG: string = "SettingsItem";

/** 设置列表的单项：开关类（身份认证/仅密码解锁/隐藏验证码/禁止截屏/下一组码）承载读写与即时联动；其余渲染箭头 */
@Component
export struct SettingsItem {
  @Prop settingsItem: SettingsItemClass;
  @State isOn: boolean = false;
  @LocalStorageLink("hideCode") hideCodeLink: boolean = true;

  private settings = SettingsStore.get(this.getUIContext().getHostContext() as Context)

  // 关闭身份认证的安全确认弹窗（确认后仍需二次身份验证）
  private warningAuthOff: CustomDialogController = new CustomDialogController({
    builder: WarningDialog({
      cancel: () => {
        this.isOn = true;
      },
      confirm: () => {
        this.confirmDisableAuth();
      },
      title: $r('app.string.Settings_auth_offTitle'),
      content: $r('app.string.Settings_auth_offContent'),
      tone: 'caution',
      confirmLabel: $r('app.string.DialogAction_close'),
    }),
    customStyle: true,
    maskColor: $r('app.color.dialogMask'),
  });

  aboutToAppear(): void {
    // 身份认证、仅密码解锁、隐藏验证码、禁止截屏、显示下一个验证码默认开启
    const defaultValue: boolean = this.settingsItem.key === SettingsKeys.HIDE_CODE ||
      this.settingsItem.key === SettingsKeys.AUTH || this.settingsItem.key === SettingsKeys.PIN_UNLOCK ||
      this.settingsItem.key === SettingsKeys.BLOCK_SCREENSHOT || this.settingsItem.key === SettingsKeys.SHOW_NEXT_CODE;
    this.settings.getBool(this.settingsItem.key, defaultValue).then((value: boolean) => {
      this.isOn = value
      if (this.settingsItem.key === SettingsKeys.HIDE_CODE) {
        this.hideCodeLink = value
      }
    })
  }

  // 确认关闭身份认证：拉起系统二次验证，通过才关闭，未通过/失败回弹到开启
  private confirmDisableAuth(): void {
    const hostContext = this.getUIContext().getHostContext() as Context;
    const authTitle: string = getStringSafe(hostContext, $r('app.string.Settings_auth_title'));
    // 关闭身份认证属降级操作，只认锁屏密码
    UserAuth(authTitle, hostContext, true).then((result: number) => {
      if (result === AUTH_SUCCESS) {
        this.settings.putBool(SettingsKeys.AUTH, false).catch((e: BusinessError) => {
          showErrorToast(this.getUIContext(), $r('app.string.Toast_programError'), ErrorCode.PREFERENCE_WRITE_FAILED);
          hilog.error(Constants.DOMAIN, TAG, "write auth fatal: %{public}s", String(e));
        });
        this.isOn = false;
      } else {
        this.isOn = true;
        this.showAuthToast(isNoCredential(result) ? $r('app.string.Auth_needScreenLock') : $r('app.string.Settings_auth_verifyFail'));
      }
    }).catch((e: BusinessError) => {
      this.isOn = true;
      this.showAuthToast(isNoCredentialError(e) ? $r('app.string.Auth_needScreenLock') : $r('app.string.Settings_auth_verifyFail'));
      hilog.error(Constants.DOMAIN, TAG, "disable auth verify fatal: %{public}s", String(e));
    });
  }

  private showAuthToast(message: Resource): void {
    showToastSafe(this.getUIContext(), message);
  }

  // 写配置：落盘失败给出编号提示，界面默认值仍以内存开关为准
  private putSetting(key: string, value: boolean): void {
    this.settings.putBool(key, value).catch((e: BusinessError) => {
      showErrorToast(this.getUIContext(), $r('app.string.Toast_programError'), ErrorCode.PREFERENCE_WRITE_FAILED);
      hilog.error(Constants.DOMAIN, TAG, "putSetting(%{public}s) fatal: %{public}s", key, String(e));
    });
  }

  // 按开关状态设置窗口隐私模式：开启即禁止截屏 / 录屏
  private applyPrivacyMode(block: boolean): void {
    const hostContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
    window.getLastWindow(hostContext).then((win: window.Window) => {
      win.setWindowPrivacyMode(block).catch((e: BusinessError) => {
        hilog.error(Constants.DOMAIN, TAG, "setWindowPrivacyMode failed: %{public}s", String(e));
      });
    }).catch((e: BusinessError) => {
      hilog.error(Constants.DOMAIN, TAG, "getLastWindow failed: %{public}s", String(e));
    });
  }

  build() {
    Row() {
      SymbolGlyph($r(this.settingsItem.symbol))
        .fontSize($r('app.float.SettingsItemView_ListItem_Symbol_size'))
        .alignSelf(ItemAlign.Center)

      Column({ space: 2 }) {
        Text(this.settingsItem.title)
          .width(Constants.SETTINGSITEMVIEW_LISTITEM_TITLE_WIDTH)
          .fontSize($r('app.float.SettingsItemView_ListItem_Title_fontsize'))
          .fontWeight(FontWeight.Medium)
          .textAlign(TextAlign.Start)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .maxLines(Constants.SETTINGSITEMVIEW_LISTITEM_MAXLINE)

        Text(this.settingsItem.content)
          .width(Constants.SETTINGSITEMVIEW_LISTITEM_CONTENT_WIDTH)
          .fontSize($r('app.float.SettingsItemView_ListItem_Content_fontsize'))
          .fontColor($r('app.color.secondaryText'))
          .textAlign(TextAlign.Start)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .maxLines(Constants.SETTINGSITEMVIEW_LISTITEM_CONTENT_MAXLINE)
      }
      .alignItems(HorizontalAlign.Start)
      .margin({ left: $r('app.float.SettingsItemView_ListItem_Text_left_margin') })

      if (this.settingsItem.key === SettingsKeys.AUTH || this.settingsItem.key === SettingsKeys.PIN_UNLOCK ||
        this.settingsItem.key === SettingsKeys.HIDE_CODE || this.settingsItem.key === SettingsKeys.BLOCK_SCREENSHOT ||
        this.settingsItem.key === SettingsKeys.SHOW_NEXT_CODE) {
        this.Toggle()
      } else {
        this.SwitchPage()
      }
    }
    .width(Constants.SETTINGSITEMVIEW_LISTITEM_WIDTH)
    .padding({
      left: $r('app.float.SettingsItemView_ListItem_padding'),
      right: $r('app.float.SettingsItemView_ListItem_padding'),
      top: $r('app.float.SettingsItemView_ListItem_padding_v'),
      bottom: $r('app.float.SettingsItemView_ListItem_padding_v')
    })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  Toggle() {
    Blank()

    // 双向绑定：认证失败 / 取消时把状态写回，开关视觉才跟着回弹
    Toggle({ type: ToggleType.Switch, isOn: $$this.isOn })
      .onChange((isOn: boolean) => {
        // 身份认证：开启直接生效；关闭属降级操作，先弹安全确认，确认后二次验证
        if (this.settingsItem.key === SettingsKeys.AUTH) {
          if (isOn) {
            this.putSetting(SettingsKeys.AUTH, true);
          } else {
            this.warningAuthOff.open();
          }
          return;
        }
        this.putSetting(this.settingsItem.key, isOn);
        // 隐藏验证码即时联动列表页
        if (this.settingsItem.key === SettingsKeys.HIDE_CODE) {
          this.hideCodeLink = isOn;
          return;
        }
        // 禁止截屏即时切换窗口隐私模式
        if (this.settingsItem.key === SettingsKeys.BLOCK_SCREENSHOT) {
          this.applyPrivacyMode(isOn);
        }
      })
      .size({
        "width": $r('app.float.switchWidth'),
        "height": $r('app.float.switchHeight')
      })
      .selectedColor($r('app.color.brandPrimary'))
      .margin({ right: $r('app.float.SettingsItemView_ListItem_Control_margin') })
      .alignSelf(ItemAlign.Center)
  }

  @Builder
  SwitchPage() {
    Blank()

    SymbolGlyph($r('sys.symbol.chevron_right'))
      .fontSize(20)
      .fontWeight(FontWeight.Normal)
      .fontColor([$r('app.color.secondaryText')])
      .margin({ right: $r('app.float.SettingsItemView_ListItem_Control_margin') })
      .alignSelf(ItemAlign.Center)
  }
}
