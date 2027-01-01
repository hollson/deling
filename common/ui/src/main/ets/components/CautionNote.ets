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

/**
 * 操作前的风险告知：统一「警告图标 + 琥珀色文字」，无底色块以免被误认为输入框。
 * 仅用于「继续操作会有影响」的提示；校验失败与不可逆危险确认分别用红色文案与 WarningDialog。
 */
@Component
export struct CautionNote {
  @Prop text: ResourceStr = '';
  /** 提示整体是否水平居中；默认左对齐，供表单/弹层内容区使用 */
  @Prop centered: boolean = false;

  build() {
    Row({ space: 8 }) {
      SymbolGlyph($r('sys.symbol.exclamationmark_triangle_fill'))
        .fontSize(16)
        .fontColor([$r('app.color.warningHint')])
      Text(this.text)
        .fontSize($r('app.float.fontCaption'))
        .fontColor($r('app.color.warningHint'))
        .lineHeight(17)
        .textAlign(this.centered ? TextAlign.Center : TextAlign.Start)
        .layoutWeight(this.centered ? 0 : 1)
    }
    .alignItems(VerticalAlign.Center)
    .justifyContent(this.centered ? FlexAlign.Center : FlexAlign.Start)
    .width('100%')
  }
}
