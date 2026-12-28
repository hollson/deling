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

import { UserAuth, getStringSafe } from "utils"
const CONTAINER_SIZE: string = '100%';
const LOGO_SIZE: number = 120;

@Component
export struct UserAuthView {
  @LocalStorageLink("login") login: boolean = false;
  @LocalStorageLink("lastUnlock") lastUnlock: number = 0;

  private authenticate(): void {
    const hostContext = this.getUIContext().getHostContext() as Context;
    const authTitle: string = getStringSafe(hostContext, $r('app.string.UserAuth_title'));
    UserAuth(authTitle, hostContext).then((result) => {
      if (result === 12500000) {
        this.lastUnlock = Date.now();
        this.login = true
      }
    })
  }

  build() {
    Column({ space: 28 }) {
      Image($r("app.media.app_icon_startwindow"))
        .width(LOGO_SIZE)
        .height(LOGO_SIZE)
        .borderRadius(24)

      Column({ space: 10 }) {
        Text($r('app.string.UserAuthView_button'))
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor('#333333')

        Text($r('app.string.UserAuthView_slogan'))
          .fontSize(13)
          .fontColor('#9AA0A6')

        Text($r('app.string.UserAuthView_tapHint'))
          .fontSize(14)
          .fontColor('#6B7280')
          .margin({ top: 10 })
      }
      .alignItems(HorizontalAlign.Center)
    }
    .width(CONTAINER_SIZE)
    .height(CONTAINER_SIZE)
    .backgroundColor($r('app.color.background'))
    .justifyContent(FlexAlign.Center)
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
    .onClick(() => {
      this.authenticate()
    })
  }
}