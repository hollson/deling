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
        SymbolGlyph($r('sys.symbol.lock_shield'))
          .fontSize($r('app.float.iconHero'))
          .fontWeight(FontWeight.Lighter)
          .fontColor([$r('app.color.brandPrimary')])
          .margin({ bottom: Constants.NOKEYINJSON_ICON_MARGIN })

        Text($r('app.string.NoKeyInJSON_content'))
          .fontSize($r('app.float.NoKeyInJSON_fontsize'))
          .fontWeight(FontWeight.Regular)
          .fontColor($r('app.color.NoKeyInJSON_fontcolor'))
          .margin({ bottom: 24 })

        AppButton({
          label: $r('app.string.NoKeyInJSON_add'),
          variant: 'primary',
          onTap: () => {
            this.onAdd();
          }
        })
          .width('70%')

        AppButton({
          label: $r('app.string.NoKeyInJSON_restore'),
          variant: 'secondary',
          onTap: () => {
            this.onRestore();
          }
        })
          .width('70%')
          .margin({ top: 12 })
      }
      .width(Constants.ACCOUNTS_SIZE)
    }
    .height(Constants.ACCOUNTS_SIZE)
  }
}
