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

import { hideKeyboard, passphraseIssue } from "utils";
import { AppButton } from "./AppButton";
import { CautionNote } from "./CautionNote";

/**
 * 备份口令弹窗：set 填新口令（空口令硬拦，弱口令点一次确定时告知、再点一次才提交），
 * unlock 填已有口令。口令只在内存中传递，不落盘、不回显。
 */
@CustomDialog
export struct PassphraseDialog {
  controller: CustomDialogController = new CustomDialogController({ builder: "" });
  /** set：设置新口令；unlock：输入已备份的口令 */
  @Prop mode: string = "set";
  /** set 的去向：export 存文件 / share 发到其他应用，口令同一套但用户在做不同的事 */
  @Prop scene: string = "export";
  /** 导入前告知覆盖风险，中性提示条贴在输入框上方；导出、发送不传 */
  @Prop warnOverwrite: boolean = false;
  cancel: Function = () => {
  };
  /** 返回 false 表示口令没解开：unlock 模式下弹窗留在原地并提示，清空输入便于重试 */
  confirm: (passphrase: string) => Promise<boolean> = async () => true;
  static readonly INPUT_ID: string = "passphrase_input";
  @State inputText: string = "";
  @State emptyError: boolean = false;
  // unlock 口令校验失败：错误提示与输入框红边常驻，直到下一次提交重新校验
  @State unlockError: boolean = false;
  // 弱口令已告知、等待二次点击：此时按钮文案变为“仍要使用”
  @State weakWarned: boolean = false;
  // 解开+入库需要一两秒：期间弹窗转入等待态，按钮换成加载指示，防止误以为卡死再次点击
  @State busy: boolean = false;

  // 弹窗实例可能被复用，每次打开都从空白开始
  aboutToAppear(): void {
    this.inputText = "";
    this.emptyError = false;
    this.weakWarned = false;
    this.unlockError = false;
    this.busy = false;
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
      this.unlockError = false;
      this.verifyUnlock(passphrase);
      return;
    }
    hideKeyboard(this.getUIContext());
    this.controller.close();
    this.confirm(passphrase);
  }

  private async verifyUnlock(passphrase: string): Promise<void> {
    this.busy = true;
    const unlocked: boolean = await this.confirm(passphrase);
    if (unlocked) {
      hideKeyboard(this.getUIContext());
      this.controller.close();
      return;
    }
    // 不设次数上限、不关窗：口令错多半只是打错一位，重选文件是额外负担
    this.busy = false;
    this.unlockError = true;
    // 清空输入并留在输入框，用户能直接看出"这是又一次校验"，不必先删旧内容
    this.inputText = "";
    focusControl.requestFocus(PassphraseDialog.INPUT_ID);
  }

  build() {
    Column({ space: 18 }) {
      Text(this.mode === "set"
        ? (this.scene === "share" ? $r('app.string.Passphrase_shareTitle') : $r('app.string.Passphrase_setTitle'))
        : $r('app.string.Passphrase_unlockTitle'))
        .fontSize($r('app.float.fontTitle'))
        .fontWeight(FontWeight.Medium)

      // 导入只输已有口令，说明并入占位符，不再多一行
      if (this.mode === "set") {
        if (this.scene === "share") {
          // 发送语境是中性说明，保持灰色
          Text($r('app.string.Passphrase_shareHint'))
            .fontSize($r('app.float.fontLabel'))
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.secondaryText'))
            .lineHeight(19)
            .width('100%')
        } else {
          // 忘记口令即无法导入备份，属后果提醒，与其他风险告知统一样式
          CautionNote({ text: $r('app.string.Passphrase_setHint') })
        }
      }

      if (this.warnOverwrite) {
        CautionNote({ text: $r('app.string.Passphrase_importWarning') })
      }

      TextInput({
        placeholder: this.mode === "set" ? $r('app.string.Passphrase_inputHint') : $r('app.string.Passphrase_unlockInputHint'),
        // 双向绑定：失败后清空输入，输入框才会跟着变空
        text: $$this.inputText
      })
        .id(PassphraseDialog.INPUT_ID)
        .type(InputType.Password)
        .height(48)
        .fontSize($r('app.float.fontEmphasis'))
        .backgroundColor($r('app.color.fieldBackground'))
        .border({ width: 1, color: this.unlockError ? $r('app.color.warning') : Color.Transparent })
        .borderRadius($r('app.float.radiusInput'))
        .padding({ left: 12, right: 12 })
        .width('100%')
        .onChange((value: string) => {
          this.inputText = value;
          this.emptyError = false;
          // 口令错误保留到下一次提交，避免重新输入时一闪而过看不清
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
        Text($r('app.string.Passphrase_unlockFail'))
          .fontSize($r('app.float.fontCaption'))
          .fontColor($r('app.color.warning'))
          .width('100%')
          .visibility(this.unlockError ? Visibility.Visible : Visibility.Hidden)
      }

      if (this.busy) {
        // 等待态：按钮换成加载指示，导入期间无可取消操作
        Row({ space: 8 }) {
          LoadingProgress()
            .width(24)
            .height(24)
            .color($r('app.color.secondaryText'))
          Text($r('app.string.Passphrase_busy'))
            .fontSize($r('app.float.fontLabel'))
            .fontColor($r('app.color.secondaryText'))
        }
        .width('100%')
        .justifyContent(FlexAlign.Center)
        .margin({ top: 16 })
      } else {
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
        .margin({ top: 16 })
      }
    }
    .width('88%')
    .padding({ left: 24, right: 24, top: 28, bottom: 24 })
    .borderRadius($r('app.float.BorderRadius'))
    .backgroundColor(Color.White)
    .alignItems(HorizontalAlign.Start)
  }
}
