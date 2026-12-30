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

const TONE_INFO: string = 'info';
const TONE_CAUTION: string = 'caution';
const TONE_DANGER: string = 'danger';

@CustomDialog
export struct WarningDialog {
  controller: CustomDialogController = new CustomDialogController({ builder: "" });
  cancel: Function = () => {};
  confirm: Function = () => {};

  @Prop title: ResourceStr;
  /** 一句话说清后果；颜色由 tone 统一约束，不在调用处散设 */
  @Prop content: ResourceStr;
  /** 关键词加粗：设置后正文按「content + boldText + boldTail」拼三段，用于保留服务名等需要区分的词 */
  @Prop boldText: ResourceStr = '';
  @Prop boldTail: ResourceStr = '';
  /** info 普通确认 / caution 风险提醒 / danger 不可逆危险操作 */
  @Prop tone: string = TONE_INFO;
  /** 确认动作不是"确定"时由调用方覆盖，如导入的"继续" */
  @Prop confirmLabel: ResourceStr = $r('app.string.Dialog_confirm');

  private contentColor(): Resource {
    if (this.tone === TONE_DANGER) {
      return $r('app.color.warning');
    }
    if (this.tone === TONE_CAUTION) {
      return $r('app.color.warningHint');
    }
    return $r('app.color.secondaryText');
  }

  private hasWarningIcon(): boolean {
    return this.tone === TONE_CAUTION || this.tone === TONE_DANGER;
  }

  private iconColor(): Resource {
    return this.tone === TONE_DANGER ? $r('app.color.warning') : $r('app.color.warningHint');
  }

  build() {
    Column() {
      Text(this.title)
        .fontSize($r('app.float.CustomDialog_Warning_Title_fontsize'))
        .fontWeight(FontWeight.Medium)
        .textAlign(TextAlign.Start)
        .width('100%')

      // 正文即后果：警告图标放在提示行首，与 CautionNote 一致；颜色由 tone 决定，关键词只加重字重
      Row({ space: 8 }) {
        if (this.hasWarningIcon()) {
          SymbolGlyph($r('sys.symbol.exclamationmark_triangle_fill'))
            .fontSize(16)
            .fontColor([this.iconColor()])
            .margin({ top: 2 })
        }
        Text() {
          Span(this.content)
          Span(this.boldText ?? '')
            .fontWeight(FontWeight.Medium)
          Span(this.boldTail ?? '')
        }
          .fontSize($r('app.float.fontBody'))
          .fontColor(this.contentColor())
          .lineHeight(20)
          .textAlign(TextAlign.Start)
          .layoutWeight(1)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)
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
          labelColor: this.tone === TONE_DANGER ? $r('app.color.warning') : undefined,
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
