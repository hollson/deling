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

import { pasteboard, BusinessError } from "@kit.BasicServicesKit";
import { ISecretItem, Logger, buildDisplayName, buildIssuerLabel, buildAccountName, showToastOptionsSafe, showErrorToast, ErrorCode } from "utils";
import { GenerateTOTP, GetTOTPRemainFloat } from "totp";
import { Constants } from "../common/Constants";
import { BrandAvatar } from "./BrandAvatar";
import { extractIssuer } from "../common/BrandLogo";

const TAG: string = "CodeDetailDialog";

@CustomDialog
export struct CodeDetailDialog {
  controller: CustomDialogController = new CustomDialogController({ builder: "" });

  @Prop item: ISecretItem;
  @State code: string = "";
  @State remainInt: number = 0;

  private timerId: number = -1;
  private logger: Logger = new Logger();

  private formatCode(code: string): string {
    if (code.length === 6) {
      return `${code.slice(0, 3)} ${code.slice(3)}`;
    }
    if (code.length === 8) {
      return `${code.slice(0, 4)} ${code.slice(4)}`;
    }
    return code;
  }

  private generate(): void {
    GenerateTOTP(this.item.secret, this.item.digit, this.item.timeStep, this.item.algorithm)
      .then((result) => {
        this.code = result.code;
      })
      .catch((e: BusinessError) => {
        this.logger.error(Constants.DOMAIN, TAG, "GenerateTOTP fatal: %{public}s", e.message);
      });
  }

  aboutToAppear(): void {
    this.generate();
    this.remainInt = Math.ceil(GetTOTPRemainFloat(this.item.timeStep));
    try {
      this.timerId = setInterval(() => {
        const remain = GetTOTPRemainFloat(this.item.timeStep);
        const remainInt = Math.ceil(remain);
        const crossedBoundary = this.remainInt === 1 && remainInt === this.item.timeStep;
        this.remainInt = remainInt;
        if (crossedBoundary) {
          this.generate();
        }
      }, 50);
    } catch (e) {
      this.logger.error(Constants.DOMAIN, TAG, "timer fatal: %{public}s", String(e));
    }
  }

  aboutToDisappear(): void {
    if (this.timerId !== -1) {
      clearInterval(this.timerId);
      this.timerId = -1;
    }
  }

  private async onCopy(): Promise<void> {
    try {
      await pasteboard.getSystemPasteboard()
        .setData(pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, this.code));
      showToastOptionsSafe(this.getUIContext(), {
        message: $r('app.string.AccountDetail_copied'),
        duration: 2000
      });
    } catch (error) {
      const e = error as BusinessError;
      showErrorToast(this.getUIContext(), $r('app.string.AccountToast_error'), ErrorCode.CLIPBOARD_COPY_FAILED);
    }
  }

  build() {
    Column() {
      // 信息区：品牌头像 + 主标题 + 服务方 + 账号
      Column({ space: 8 }) {
        BrandAvatar({ label: extractIssuer(this.item.raw, this.item.issuer), avatarSize: 64 })

        Text(buildDisplayName(this.item))
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .textAlign(TextAlign.Center)

        // 服务方 issuer（备注为主标题时单独展示）
        if (this.item.issuer && this.item.issuer !== this.item.note) {
          Text(buildIssuerLabel(this.item))
            .fontSize(13)
            .fontColor(Color.Gray)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .textAlign(TextAlign.Center)
        }

        // 账号 account
        if (this.item.account) {
          Text(buildAccountName(this.item))
            .fontSize(13)
            .fontColor(Color.Gray)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .textAlign(TextAlign.Center)
        }
      }
      .width("100%")

      // 验证码区：分段验证码 + 剩余倒计时
      Column({ space: 6 }) {
        Text(this.formatCode(this.code))
          .fontSize(30)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.brandPrimary'))
          .letterSpacing(2)

        Text() {
          Span($r('app.string.AccountDetail_remainPrefix'))
          Span(` ${this.remainInt} `)
          Span($r('app.string.AccountDetail_remainSuffix'))
        }
          .fontSize(13)
          .fontColor(Color.Gray)
      }
      .width("100%")
      .margin({ top: 24 })

      // 操作区：复制 / 关闭
      Row({ space: 12 }) {
        Button($r('app.string.AccountDetail_copy'), { type: ButtonType.Normal })
          .layoutWeight(1)
          .backgroundColor($r('sys.color.comp_background_tertiary'))
          .fontColor($r('sys.color.brand_font'))
          .fontSize(14)
          .fontWeight(FontWeight.Regular)
          .borderRadius($r('app.float.BorderRadius'))
          .onClick(() => {
            this.onCopy();
          })

        Button($r('app.string.AccountDetail_close'), { type: ButtonType.Normal })
          .layoutWeight(1)
          .backgroundColor($r('sys.color.comp_background_tertiary'))
          .fontColor(Color.Gray)
          .fontSize(14)
          .fontWeight(FontWeight.Regular)
          .borderRadius($r('app.float.BorderRadius'))
          .onClick(() => {
            this.controller.close();
          })
      }
      .width("100%")
      .margin({ top: 24 })
    }
    .width("88%")
    .padding(24)
    .borderRadius($r('app.float.BorderRadius'))
    .backgroundColor(Color.White)
    .alignItems(HorizontalAlign.Center)
  }
}
