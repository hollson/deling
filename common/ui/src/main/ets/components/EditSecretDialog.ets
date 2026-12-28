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
import { showToastOptionsSafe } from "utils";

/** 编辑已有账号的可改字段：标题、备注，手动来源额外可改服务方与账号 */
@CustomDialog
export struct EditSecretDialog {
  controller: CustomDialogController = new CustomDialogController({ builder: "" });
  cancel: Function = () => {};
  confirm: Function = () => {};

  @Prop symbol: Resource;
  @Prop symbolColor: ResourceStr | Color;
  @Prop title: ResourceStr;
  @Prop content: ResourceStr;
  @Prop confirmButtonFontColor: ResourceStr | Color;
  @Prop cancelButtonFontColor: ResourceStr | Color;
  /** 列表展示名（标题） */
  @Link note: string;
  /** 备注（多行记事，可存密码提示） */
  @Link remark: string;
  /** 服务方：仅手动来源可编辑 */
  @Link issuer: string;
  /** 账号标识：仅手动来源可编辑 */
  @Link account: string;
  /** 来源标识：manual 时开放 issuer / account 编辑 */
  @Prop source: string = "scan";
  @Prop contentRemark: ResourceStr;
  @Prop contentIssuer: ResourceStr = "";
  @Prop contentAccount: ResourceStr = "";

  build() {
    Column() {
      this.DialogContent()
    }
    // 手动来源多两个可编辑字段，弹窗更高
    .height(this.source === "manual" ? "58%" : "46%")
    .width("96%")
    .borderRadius($r('app.float.BorderRadius'))
    .backgroundColor($r('app.color.background'))
  }

  @Builder
  DialogContent() {
    Text() {
      SymbolSpan(this.symbol)
        .fontColor([this.symbolColor]);
      Span(" ");
      Span(this.title);
    }
    .fontSize($r('app.float.CustomDialog_Warning_Title_fontsize'))
    .fontWeight(FontWeight.Medium)
    .textAlign(TextAlign.Start)
    .margin({ top: Constants.CUSTOMDIALOG_WARNING_TITLE_MARGIN })
    .width(Constants.CUSTOMDIALOG_WARNING_TEXT_WIDTH)

    TextInput({ text: this.note, placeholder: this.content })
      .margin({ top: $r('app.float.CustomDialog_Warning_TextInput_margin') })
      .enterKeyType(EnterKeyType.Done)
      .onChange((input: string) => {
        this.note = input;
      })
      .width(Constants.CUSTOMDIALOG_WARNING_TEXT_WIDTH)

    // 扫码来源的服务方 / 账号由二维码决定，保持只读
    if (this.source === "manual") {
      TextInput({ text: this.issuer, placeholder: this.contentIssuer })
        .margin({ top: 8 })
        .enterKeyType(EnterKeyType.Done)
        .onChange((input: string) => {
          this.issuer = input;
        })
        .width(Constants.CUSTOMDIALOG_WARNING_TEXT_WIDTH)

      TextInput({ text: this.account, placeholder: this.contentAccount })
        .margin({ top: 8 })
        .enterKeyType(EnterKeyType.Done)
        .onChange((input: string) => {
          this.account = input;
        })
        .width(Constants.CUSTOMDIALOG_WARNING_TEXT_WIDTH)
    }

    // 备注：多行记事
    TextArea({ text: this.remark, placeholder: this.contentRemark })
      .margin({ top: 8 })
      .height(88)
      .onChange((input: string) => {
        this.remark = input;
      })
      .width(Constants.CUSTOMDIALOG_WARNING_TEXT_WIDTH)

    Blank()

    Row() {
      Button($r('app.string.Dialog_confirm'), { type: ButtonType.Normal })
        .onClick(() => {
          if (this.note.trim().length === 0) {
            showToastOptionsSafe(this.getUIContext(), {
              message: $r('app.string.Dialog_noteRequired'),
              duration: 2000
            });
            return;
          }
          this.controller.close();
          this.confirm();
        })
        .backgroundColor($r('sys.color.comp_background_tertiary'))
        .fontColor(this.confirmButtonFontColor)
        .borderRadius($r('app.float.BorderRadius'))
        .margin({
          bottom: $r('app.float.CustomDialog_Warning_Button_margin'),
          right: $r('app.float.CustomDialog_Warning_Button_margin')
        })
        .width(Constants.CUSTOMDIALOG_WARNING_BUTTON_WIDTH);

      Button($r('app.string.Dialog_cancel'), { type: ButtonType.Normal })
        .onClick(() => {
          this.controller.close();
          this.cancel();
        })
        .backgroundColor($r('sys.color.comp_background_tertiary'))
        .fontColor(this.cancelButtonFontColor)
        .borderRadius($r('app.float.BorderRadius'))
        .margin({
          bottom: $r('app.float.CustomDialog_Warning_Button_margin'),
          left: $r('app.float.CustomDialog_Warning_Button_margin')
        })
        .width(Constants.CUSTOMDIALOG_WARNING_BUTTON_WIDTH);
    }
    .width(Constants.CUSTOMDIALOG_WARNING_BUTTON_TOTAL_WIDTH)
    .padding({ bottom: $r('app.float.CustomDialog_Warning_Button_padding') })
    .justifyContent(FlexAlign.Center)
    .margin({ top: Constants.CUSTOMDIALOG_WARNING_BUTTON_TOTAL_MARGIN })
  }
}
