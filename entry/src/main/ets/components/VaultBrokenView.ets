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

/**
 * 本地库解不开时的出口页：不能显示成空态，否则用户会以为账号丢了。
 * 主操作是"从备份导入"（唯一能找回数据的路），重置压到文字层级。
 */
@Component
export struct VaultBrokenView {
  onRetry: () => void = () => {};
  onImport: () => void = () => {};
  onReset: () => void = () => {};

  build() {
    Row() {
      Column() {
        SymbolGlyph($r('sys.symbol.exclamationmark_triangle'))
          .fontSize($r('app.float.iconHero'))
          .fontWeight(FontWeight.Lighter)
          .fontColor([$r('app.color.warning')])
          .margin({ bottom: 16 })

        Text($r('app.string.EntryVault_title'))
          .fontSize($r('app.float.fontTitle'))
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.primaryText'))
          .margin({ bottom: 8 })

        Text($r('app.string.EntryVault_desc'))
          .fontSize($r('app.float.fontLabel'))
          .fontColor($r('app.color.secondaryText'))
          .lineHeight(20)
          .textAlign(TextAlign.Center)
          .margin({ bottom: 24 })

        AppButton({
          label: $r('app.string.EntryVault_import'),
          variant: 'primary',
          onTap: () => {
            this.onImport();
          }
        })
          .width('70%')

        AppButton({
          label: $r('app.string.EntryVault_retry'),
          variant: 'secondary',
          onTap: () => {
            this.onRetry();
          }
        })
          .width('70%')
          .margin({ top: 12 })

        AppButton({
          label: $r('app.string.EntryVault_reset'),
          variant: 'text',
          emphasized: false,
          onTap: () => {
            this.onReset();
          }
        })
          .width('70%')
          .margin({ top: 6 })
      }
      .width('100%')
      .padding({ left: 24, right: 24 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
}
