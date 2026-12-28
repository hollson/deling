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

@CustomDialog
export struct WarningDialog {
  controller: CustomDialogController = new CustomDialogController({ builder: "" });
  cancel: Function = () => {};
  confirm: Function = () => {};

  @Prop symbol: Resource;
  @Prop symbolColor: ResourceStr;
  @Prop title: ResourceStr;
  @Prop content: ResourceStr;
  @Prop confirmButtonFontColor: Resource;
  @Prop cancelButtonFontColor: Resource;

  build() {
    Column() {
      // 标题行：图标 + 标题，垂直居中
      Row({ space: 10 }) {
        SymbolGlyph(this.symbol)
          .fontSize($r('app.float.CustomDialog_Warning_Icon_size'))
          .fontColor([this.symbolColor])

        Text(this.title)
          .fontSize($r('app.float.CustomDialog_Warning_Title_fontsize'))
          .fontWeight(FontWeight.Medium)
          .textAlign(TextAlign.Start)
          .layoutWeight(1)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      // 正文说明
      Text(this.content)
        .fontSize(14)
        .fontColor(Color.Gray)
        .lineHeight(20)
        .textAlign(TextAlign.Start)
        .width('100%')
        .margin({ top: $r('app.float.CustomDialog_Warning_Content_top') })

      // 操作按钮：等高、等宽、统一间距
      Row({ space: $r('app.float.CustomDialog_Warning_Button_margin') }) {
        Button($r('app.string.Dialog_confirm'), { type: ButtonType.Normal })
          .layoutWeight(1)
          .height($r('app.float.CustomDialog_Warning_Button_height'))
          .backgroundColor($r('sys.color.comp_background_tertiary'))
          .fontColor(this.confirmButtonFontColor)
          .fontSize(14)
          .borderRadius($r('app.float.CustomDialog_Warning_Button_radius'))
          .onClick(() => {
            this.controller.close()
            this.confirm()
          })

        Button($r('app.string.Dialog_cancel'), { type: ButtonType.Normal })
          .layoutWeight(1)
          .height($r('app.float.CustomDialog_Warning_Button_height'))
          .backgroundColor($r('sys.color.comp_background_tertiary'))
          .fontColor(this.cancelButtonFontColor)
          .fontSize(14)
          .borderRadius($r('app.float.CustomDialog_Warning_Button_radius'))
          .onClick(() => {
            this.controller.close();
            this.cancel();
          })
      }
      .width('100%')
      .margin({ top: $r('app.float.CustomDialog_Warning_Button_top') })
    }
    .width('88%')
    .padding($r('app.float.CustomDialog_Warning_Padding'))
    .borderRadius($r('app.float.BorderRadius'))
    .backgroundColor($r('app.color.background'))
  }
}
