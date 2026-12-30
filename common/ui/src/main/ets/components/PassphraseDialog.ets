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

import { hideKeyboard, passphraseIssue, showToastSafe } from "utils";
import { AppButton } from "./AppButton";

/**
 * 备份口令弹窗：set 填新口令（空口令硬拦，弱口令点一次确定时告知、再点一次才提交），
 * unlock 填已有口令。口令只在内存中传递，不落盘、不回显。
 */
@CustomDialog
export struct PassphraseDialog {
  controller: CustomDialogController = new CustomDialogController({ builder: "" });
  /** unlock 连续失败到这个次数就关窗，不再原地耗着 */
  static readonly UNLOCK_MAX: number = 3;
  /** set：设置新口令；unlock：输入已备份的口令 */
  @Prop mode: string = "set";
  /** set 的去向：export 存文件 / share 发到其他应用，口令同一套但用户在做不同的事 */
  @Prop scene: string = "export";
  /** 导入前告知覆盖风险，红字贴在输入框上方；导出、发送不传 */
  @Prop warnOverwrite: boolean = false;
  cancel: Function = () => {
  };
  /** 返回 false 表示口令没解开：unlock 模式下弹窗留在原地并提示，不丢已输入内容 */
  confirm: (passphrase: string) => Promise<boolean> = async () => true;
  @State inputText: string = "";
  @State emptyError: boolean = false;
  // unlock 连续失败次数，用来把提示从"口令不对"推进到"检查文件"
  @State unlockFails: number = 0;
  // 弱口令已告知、等待二次点击：此时按钮文案变为“仍要使用”
  @State weakWarned: boolean = false;

  // 弹窗实例可能被复用，每次打开都从空白开始
  aboutToAppear(): void {
    this.inputText = "";
    this.emptyError = false;
    this.weakWarned = false;
    this.unlockFails = 0;
  }

  /** 强度问题码；unlock 模式与空输入不评价 */
  private strengthIssue(): string {
    if (this.mode !== "set" || this.inputText.length === 0) {
      return "";
    }
    return passphraseIssue(this.inputText.trim());
  }

  private submit(): void {
    const passphrase: string = this.inputText.trim();
    if (passphrase.length === 0) {
      this.emptyError = true;
      return;
    }
    this.emptyError = false;
    // 弱口令只在提交时告知一次，用户再点一次即视为强制使用
    if (this.strengthIssue() !== "" && !this.weakWarned) {
      this.weakWarned = true;
      return;
    }
    // unlock 要先解开才关：解不开就留在原地，用户不必重选文件
    if (this.mode === "unlock") {
      this.verifyUnlock(passphrase);
      return;
    }
    hideKeyboard(this.getUIContext());
    this.controller.close();
    this.confirm(passphrase);
  }

  private async verifyUnlock(passphrase: string): Promise<void> {
    const unlocked: boolean = await this.confirm(passphrase);
    if (unlocked) {
      hideKeyboard(this.getUIContext());
      this.controller.close();
      return;
    }
    this.unlockFails += 1;
    // 连错三次基本是真忘了，留在原地只是耗着：关窗退回导入页，想再试重新导入
    if (this.unlockFails >= PassphraseDialog.UNLOCK_MAX) {
      hideKeyboard(this.getUIContext());
      this.controller.close();
      showToastSafe(this.getUIContext(), $r('app.string.ImportAndExport_unlockFailRepeat', this.unlockFails));
      this.cancel();
    }
  }

  build() {
    Column({ space: 12 }) {
      Text(this.mode === "set"
        ? (this.scene === "share" ? $r('app.string.Passphrase_shareTitle') : $r('app.string.Passphrase_setTitle'))
        : $r('app.string.Passphrase_unlockTitle'))
        .fontSize($r('app.float.fontTitle'))
        .fontWeight(FontWeight.Medium)

      // 导入只输已有口令，说明并入占位符，不再多一行
      if (this.mode === "set") {
        Text(this.scene === "share" ? $r('app.string.Passphrase_shareHint') : $r('app.string.Passphrase_setHint'))
          .fontSize($r('app.float.fontLabel'))
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.secondaryText'))
          .lineHeight(19)
          .width('100%')
      }

      if (this.warnOverwrite) {
        Text($r('app.string.Passphrase_importWarning'))
          .fontSize($r('app.float.fontCaption'))
          .fontColor($r('app.color.warning'))
          .lineHeight(17)
          .width('100%')
      }

      TextInput({
        placeholder: this.mode === "set" ? $r('app.string.Passphrase_inputHint') : $r('app.string.Passphrase_unlockInputHint'),
        text: this.inputText
      })
        .type(InputType.Password)
        .height(44)
        .fontSize($r('app.float.fontEmphasis'))
        .backgroundColor($r('app.color.fieldBackground'))
        .borderRadius($r('app.float.radiusInput'))
        .padding({ left: 12, right: 12 })
        .width('100%')
        .onChange((value: string) => {
          this.inputText = value;
          this.emptyError = false;
          // 内容一变，上一次的弱口令确认就失效，重新走一次告知
          this.weakWarned = false;
        })

      if (this.emptyError) {
        Text($r('app.string.Passphrase_empty'))
          .fontSize($r('app.float.fontCaption'))
          .fontColor($r('app.color.warning'))
          .width('100%')
      } else if (this.weakWarned) {
        Text($r('app.string.Passphrase_weak'))
          .fontSize($r('app.float.fontCaption'))
          .fontColor($r('app.color.warning'))
          .width('100%')
      } else if (this.mode === "unlock") {
        // 占位常驻，出提示时弹窗不长高跳动
        Text($r('app.string.ImportAndExport_unlockFailFirst', this.unlockFails))
          .fontSize($r('app.float.fontCaption'))
          .fontColor($r('app.color.warning'))
          .width('100%')
          .visibility(this.unlockFails > 0 ? Visibility.Visible : Visibility.Hidden)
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
          label: this.weakWarned ? $r('app.string.Passphrase_useAnyway') : $r('app.string.Dialog_confirm'),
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
