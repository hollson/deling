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

import { AppButton } from "./AppButton";

@CustomDialog
export struct WarningDialog {
  controller: CustomDialogController = new CustomDialogController({ builder: "" });
  cancel: Function = () => {};
  confirm: Function = () => {};

  @Prop symbol: Resource;
  @Prop symbolColor: ResourceStr;
  @Prop title: ResourceStr;
  @Prop content: ResourceStr;
  // 危险操作（删除、重置、关闭安全项）确认按钮用警示色，普通确认沿用主色
  @Prop danger: boolean = false;
  // 确认动作不是"确定"时由调用方覆盖，如导入的"继续"
  @Prop confirmLabel: ResourceStr = $r('app.string.Dialog_confirm');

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
        .fontSize($r('app.float.fontBody'))
        .fontColor($r('app.color.secondaryText'))
        .lineHeight(20)
        .textAlign(TextAlign.Start)
        .width('100%')
        .margin({ top: $r('app.float.CustomDialog_Warning_Content_top') })

      // 操作按钮：统一胶囊按钮，等宽等高；左取消、右确认，与系统弹窗一致
      Row({ space: $r('app.float.CustomDialog_Warning_Button_margin') }) {
        AppButton({
          label: $r('app.string.Dialog_cancel'),
          variant: 'subtle',
          buttonSize: 'M',
          emphasized: false,
          onTap: () => {
            this.controller.close();
            this.cancel();
          }
        })
          .layoutWeight(1)

        AppButton({
          label: this.confirmLabel,
          variant: 'subtle',
          buttonSize: 'M',
          labelColor: this.danger ? $r('app.color.warning') : undefined,
          onTap: () => {
            this.controller.close();
            this.confirm();
          }
        })
          .layoutWeight(1)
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
