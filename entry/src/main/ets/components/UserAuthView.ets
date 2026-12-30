/*
 * Copyright (c) 2024 Hollson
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
import { UserAuth, getStringSafe, SettingsKeys, SettingsStore } from "utils"

const CONTAINER_SIZE: string = '100%';
const LOGO_SIZE: number = 120;
const BUTTON_WIDTH: number = 280;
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
    settings.getBool(SettingsKeys.PIN_UNLOCK, false).then((pinOnly: boolean) => {
      UserAuth(authTitle, hostContext, pinOnly).then((result) => {
        this.authenticating = false;
        if (result === 12500000) {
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
      // 品牌区独占上半：logo 与标语放在上部视觉舒适区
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

      // 唯一主按钮：胶囊、定宽，落在屏幕下方拇指可及区
      Column() {
        AppButton({
          label: $r('app.string.UserAuthView_button'),
          variant: 'primary',
          buttonSize: 'XL',
          icon: $r('sys.symbol.lock'),
          onTap: () => this.authenticate()
        })
      }
      .width(BUTTON_WIDTH)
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
