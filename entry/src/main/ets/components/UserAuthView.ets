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

import { AppButton } from "ui";
import { UserAuth, AUTH_SUCCESS, getStringSafe, SettingsKeys, SettingsStore } from "utils"

const CONTAINER_SIZE: string = '100%';
const LOGO_SIZE: number = 120;
// 距底距离决定单手拇指可及性，改小会贴近手势条
const BUTTON_BOTTOM: number = 128;

@Component
export struct UserAuthView {
  @LocalStorageLink("login") login: boolean = false;
  // 按钮与整页点击共用同一入口，防止冒泡导致重复拉起系统认证
  private authenticating: boolean = false;

  private authenticate(): void {
    if (this.authenticating) {
      return;
    }
    this.authenticating = true;
    const hostContext = this.getUIContext().getHostContext() as Context;
    const authTitle: string = getStringSafe(hostContext, $r('app.string.UserAuth_title'));
    const settings: SettingsStore = SettingsStore.get(hostContext);
    settings.getBool(SettingsKeys.PIN_UNLOCK, true).then((pinOnly: boolean) => {
      // 无锁屏密码的提示由 UserAuth 统一弹出
      UserAuth(authTitle, hostContext, pinOnly, this.getUIContext()).then((result) => {
        this.authenticating = false;
        // AUTH_SUCCESS 为系统认证成功码，其余为失败或取消
        if (result === AUTH_SUCCESS) {
          this.login = true
        }
      }).catch(() => {
        this.authenticating = false;
      })
    }).catch(() => {
      this.authenticating = false;
    })
  }

  build() {
    Column() {
      Column() {
        Image($r("app.media.app_icon_startwindow"))
          .width(LOGO_SIZE)
          .height(LOGO_SIZE)
          .borderRadius(24)

        Text($r('app.string.UserAuthView_slogan'))
          .fontSize($r('app.float.fontLabel'))
          .fontColor($r('app.color.tertiaryText'))
          .margin({ top: 28 })
      }
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)

      // 唯一主按钮，落在屏幕下方拇指可及区
      Column() {
        AppButton({
          label: $r('app.string.UserAuthView_button'),
          variant: 'primary',
          buttonSize: 'XL',
          cta: true,
          icon: $r('sys.symbol.lock'),
          onTap: () => this.authenticate()
        })
      }
      .margin({ bottom: BUTTON_BOTTOM })
    }
    .width(CONTAINER_SIZE)
    .height(CONTAINER_SIZE)
    .backgroundColor($r('app.color.background'))
    .justifyContent(FlexAlign.Start)
    .alignItems(HorizontalAlign.Center)
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
    .onClick(() => {
      this.authenticate()
    })
  }
}
