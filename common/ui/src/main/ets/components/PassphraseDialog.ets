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

import { hideKeyboard, passphraseIssue } from "utils";
import { AppButton } from "./AppButton";

/**
 * 备份口令弹窗：set 填新口令（强度只提示不拦，空口令除外），unlock 填已有口令。
 * 口令只在内存中传递，不落盘、不回显。
 */
@CustomDialog
export struct PassphraseDialog {
  controller: CustomDialogController = new CustomDialogController({ builder: "" });
  /** set：设置新口令；unlock：输入已备份的口令 */
  @Prop mode: string = "set";
  cancel: Function = () => {
  };
  confirm: (passphrase: string) => void = () => {
  };
  @State inputText: string = "";
  @State emptyError: boolean = false;

  // 弹窗实例可能被复用，每次打开都从空白开始
  aboutToAppear(): void {
    this.inputText = "";
    this.emptyError = false;
  }

  /** 强度问题码；unlock 模式与空输入不评价 */
  private strengthIssue(): string {
    if (this.mode !== "set" || this.inputText.length === 0) {
      return "";
    }
    return passphraseIssue(this.inputText.trim());
  }

  private strengthText(): ResourceStr {
    const issue: string = this.strengthIssue();
    if (issue === "digits") {
      return $r('app.string.Passphrase_digits');
    }
    if (issue === "repeat") {
      return $r('app.string.Passphrase_repeat');
    }
    return $r('app.string.Passphrase_short');
  }

  private submit(): void {
    const passphrase: string = this.inputText.trim();
    if (passphrase.length === 0) {
      this.emptyError = true;
      return;
    }
    this.emptyError = false;
    hideKeyboard(this.getUIContext());
    this.controller.close();
    this.confirm(passphrase);
  }

  build() {
    Column({ space: 12 }) {
      Text(this.mode === "set" ? $r('app.string.Passphrase_setTitle') : $r('app.string.Passphrase_unlockTitle'))
        .fontSize(17)
        .fontWeight(FontWeight.Medium)

      Text(this.mode === "set" ? $r('app.string.Passphrase_setHint') : $r('app.string.Passphrase_unlockHint'))
        .fontSize(13)
        .fontWeight(this.mode === "set" ? FontWeight.Medium : FontWeight.Regular)
        .fontColor(Color.Gray)
        .lineHeight(19)
        .width('100%')

      TextInput({ placeholder: $r('app.string.Passphrase_inputHint'), text: this.inputText })
        .type(InputType.Password)
        .height(44)
        .fontSize(15)
        .backgroundColor($r('app.color.fieldBackground'))
        .borderRadius(12)
        .padding({ left: 12, right: 12 })
        .width('100%')
        .onChange((value: string) => {
          this.inputText = value;
          this.emptyError = false;
        })

      if (this.emptyError) {
        Text($r('app.string.Passphrase_empty'))
          .fontSize(12)
          .fontColor($r('sys.color.warning'))
          .width('100%')
      } else if (this.strengthIssue() !== "") {
        Text(this.strengthText())
          .fontSize(12)
          .fontColor($r('sys.color.warning'))
          .width('100%')
      }

      Row({ space: 12 }) {
        AppButton({
          label: $r('app.string.Dialog_cancel'),
          variant: 'subtle',
          buttonSize: 'M',
          emphasized: false,
          onTap: () => {
            hideKeyboard(this.getUIContext());
            this.controller.close();
            this.cancel();
          }
        })
          .layoutWeight(1)

        AppButton({
          label: $r('app.string.Dialog_confirm'),
          variant: 'subtle',
          buttonSize: 'M',
          onTap: () => {
            this.submit();
          }
        })
          .layoutWeight(1)
      }
      .width('100%')
      .margin({ top: 4 })
    }
    .width('88%')
    .padding(24)
    .borderRadius($r('app.float.BorderRadius'))
    .backgroundColor(Color.White)
    .alignItems(HorizontalAlign.Start)
  }
}
