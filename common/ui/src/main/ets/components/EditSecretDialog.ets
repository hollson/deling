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

import { hilog } from "@kit.PerformanceAnalysisKit";
import { Constants } from "../common/Constants";
import { Logger, WriteToJson, SECRET_FILE_DIR, showToastOptionsSafe } from "utils";

const TAG: string = "EditSecretDialog";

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
  @Link note: string;

  @State secret: string = "";
  private readonly digit: number = 6;
  private readonly timeStep: number = 30;
  private readonly algorithm: string = "SHA1";

  @Prop mode: string;
  @Prop contentSecret: ResourceStr;

  private isConfirm: boolean = true;
  private isConfirm_secret: boolean = true;
  private isConfirm_secretDuplicate: boolean = false;

  private context: Context = this.getUIContext().getHostContext() as Context;
  private logger: Logger = new Logger();
  private writeToJson = new WriteToJson(this.context.filesDir + SECRET_FILE_DIR)

  build() {
    if (this.mode === "edit") {
      Column() {
        this.DialogContent()
      }
      .height("28%")
      .width("96%")
      .borderRadius($r('app.float.BorderRadius'))
      .backgroundColor($r('app.color.background'))
    } else if (this.mode === "new") {
      Column() {
        this.DialogContent()
      }
      .height("38%")
      .width("96%")
      .borderRadius($r('app.float.BorderRadius'))
      .backgroundColor($r('app.color.background'))
    }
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
        this.isConfirm = true;
      })
      .width(Constants.CUSTOMDIALOG_WARNING_TEXT_WIDTH)

    if (this.mode === "new") {
      TextInput({ placeholder: this.contentSecret })
        .margin({ top: $r('app.float.CustomDialog_Warning_TextInput_margin') })
        .enterKeyType(EnterKeyType.Done)
        .onChange(async (input) => {
          if (input) {
            this.secret = input;
            const duplicate = await this.writeToJson.isSecretExist(input, "normal");
            this.isConfirm_secretDuplicate = duplicate;
            this.isConfirm_secret = !duplicate;
            if (duplicate) {
              showToastOptionsSafe(this.getUIContext(), {
                message: $r('app.string.Dialog_secretExists'),
                duration: 1500
              });
            }
          } else {
            this.isConfirm_secret = false;
            this.isConfirm_secretDuplicate = false;
          }
        })
        .width(Constants.CUSTOMDIALOG_WARNING_TEXT_WIDTH);
    }

    Blank()

    Row() {
      Button($r('app.string.Dialog_confirm'), { type: ButtonType.Normal })
        .onClick(async () => {
          if (this.controller != undefined && this.isConfirm && this.isConfirm_secret) {
            if (this.mode === "new") {
              try {
                await this.writeToJson.write({
                  type: "normal",
                  issuer: "",
                  account: "",
                  note: this.note,
                  secret: this.secret,
                  digit: this.digit,
                  timeStep: this.timeStep,
                  algorithm: this.algorithm,
                  raw: this.secret
                });
              } catch (e) {
                this.logger.error(Constants.DOMAIN, TAG, "new: %{public}s, %{public}d", e.message, e.code)
              }
            } //todo: 建议直接在弹窗写入，降低代码修改量
            this.controller.close();
            this.confirm();
          } else if (!this.isConfirm_secret) {
            showToastOptionsSafe(this.getUIContext(), {
              message: this.isConfirm_secretDuplicate ? $r('app.string.Dialog_secretExists') : $r('app.string.Dialog_secretInvalid'),
              duration: 2000
            });
          }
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