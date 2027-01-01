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

import { ISecretItem, hideKeyboard, parseOtpAuth, sanitizeText } from "utils";
import { BackButton } from "ui";
import { AccountFormParam } from "./AccountFormPage";

// otpauth 链接含密钥与少量参数，512 足够容纳
const LINK_INPUT_MAX: number = 512;

/**
 * 粘贴 otpauth 链接添加：解析成功即替换本页为预览表单（身份只读、标题与备注可改），
 * 空输入与解析失败留在本页行内提示。
 */
@Builder
export function PasteLinkBuilder(name: string, param: Object) {
  PasteLinkPage()
}

@Component
export struct PasteLinkPage {
  @Consume("pathStack") pathStack: NavPathStack;
  @State linkText: string = "";
  @State linkInvalid: boolean = false;

  /** 解析结果直接构造成条目，走扫码来源的预览与保存流程 */
  private buildItem(raw: string): ISecretItem {
    const parsed = parseOtpAuth(raw);
    return {
      type: "normal",
      issuer: parsed.issuer,
      account: parsed.account,
      note: "",
      secret: parsed.secret,
      digit: parsed.digit,
      timeStep: parsed.timeStep,
      algorithm: parsed.algorithm,
      raw: raw,
      remark: "",
      source: "scan",
      sort: 0
    };
  }

  private onLinkChange(input: string): void {
    const value: string = sanitizeText(input, LINK_INPUT_MAX).trim();
    this.linkText = value;
    this.linkInvalid = false;
    if (value.length === 0) {
      return;
    }
    if (!value.startsWith("otpauth://")) {
      this.linkInvalid = true;
      return;
    }
    const parsed = parseOtpAuth(value);
    if (parsed.secret.length === 0) {
      this.linkInvalid = true;
      return;
    }
    // 解析成功：收键盘后把本页替换为预览表单，返回键直达列表
    hideKeyboard(this.getUIContext());
    const param: AccountFormParam = { mode: "add", source: "scan", item: this.buildItem(value) };
    this.pathStack.replacePath({ name: "AccountForm", param: param });
  }

  @Builder
  NavTitle() {
    Row() {
      BackButton({ onBack: () => this.pathStack.pop() })

      Text($r('app.string.PasteLink_title'))
        .fontSize($r('app.float.fontTitle'))
        .fontWeight(FontWeight.Medium)
        .fontColor(Color.White)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .margin({ left: 4 })
    }
    .height("100%")
    .layoutWeight(1)
    .margin({ left: 8 })
    .justifyContent(FlexAlign.Start)
  }

  build() {
    NavDestination() {
      Column({ space: 16 }) {
        Column({ space: 8 }) {
          TextInput({ text: this.linkText, placeholder: $r('app.string.PasteLink_hint') })
            .width("100%")
            .height(44)
            .padding({ left: 14, right: 14 })
            .fontSize($r('app.float.fontEmphasis'))
            .fontColor($r('app.color.primaryText'))
            .backgroundColor($r('app.color.fieldBackground'))
            .borderRadius($r('app.float.radiusInput'))
            .caretColor($r('app.color.brandPrimary'))
            .placeholderColor($r('app.color.placeholder'))
            .enterKeyType(EnterKeyType.Done)
            .onChange((input: string) => {
              this.onLinkChange(input);
            })

          if (this.linkInvalid) {
            Text($r('app.string.PasteLink_invalid'))
              .fontSize($r('app.float.fontCaption'))
              .fontColor($r('app.color.warning'))
              .width("100%")
              .padding({ left: 2 })
          }
        }
        .width("100%")
        .alignItems(HorizontalAlign.Start)
        .padding(16)
        .borderRadius($r('app.float.BorderRadius'))
        .backgroundColor(Color.White)
      }
      .width("100%")
      .padding(16)
      .alignItems(HorizontalAlign.Center)
    }
    .title(this.NavTitle(), {
      'backgroundColor': $r('app.color.brandPrimary'),
      'backgroundBlurStyle': BlurStyle.NONE
    })
    .hideBackButton(true)
    .backgroundColor($r('app.color.pageBackground'))
    .onBackPressed(() => {
      this.pathStack.pop();
      return true;
    })
  }
}
