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

import { Constants } from "../common/Constants";

/**
 * 空态展示页：仅负责引导文案与操作入口，扫码 / 手动录入与落库逻辑由父页面统一持有，
 * 本组件通过回调上抛事件，不再维护重复的弹窗状态与写入流程。
 */
@Component
export struct NoKeyInJSONView {
  onAdd: () => void = () => {};
  onRestore: () => void = () => {};

  build() {
    Row() {
      Column() {
        Image($r('app.media.plus_square'))
          .size({ height: $r('app.float.NoKeyInJSON_Image_size'), width: $r('app.float.NoKeyInJSON_Image_size') })
          .margin({ bottom: Constants.NOKEYINJSON_IMAGE_MARGIN })

        Text($r('app.string.NoKeyInJSON_content'))
          .fontSize($r('app.float.NoKeyInJSON_fontsize'))
          .fontWeight(FontWeight.Regular)
          .fontColor($r('app.color.NoKeyInJSON_fontcolor'))
          .margin({ bottom: 24 })

        Button($r('app.string.NoKeyInJSON_add'))
          .width('70%')
          .height(44)
          .backgroundColor($r('app.color.brandPrimary'))
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(Color.White)
          .borderRadius(22)
          .onClick(() => { this.onAdd(); })

        Button($r('app.string.NoKeyInJSON_restore'))
          .width('70%')
          .height(44)
          .margin({ top: 12 })
          .type(ButtonType.Normal)
          .backgroundColor(Color.White)
          .border({ width: 1, color: '#D9D9D9' })
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.brandPrimary'))
          .borderRadius(22)
          .onClick(() => { this.onRestore(); })
      }
      .width(Constants.ACCOUNTS_SIZE)
    }
    .height(Constants.ACCOUNTS_SIZE)
  }
}
