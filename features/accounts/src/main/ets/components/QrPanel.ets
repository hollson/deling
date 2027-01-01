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

import { BusinessError, pasteboard } from "@kit.BasicServicesKit";
import { window } from "@kit.ArkUI";
import { common } from "@kit.AbilityKit";
import { image } from "@kit.ImageKit";
import { generateBarcode, scanCore } from "@kit.ScanKit";
import {
  ISecretItem,
  Logger,
  SettingsKeys,
  SettingsStore,
  showErrorToast,
  showToastOptionsSafe,
  ErrorCode
} from "utils";
import { AppButton, CautionNote } from "ui";
import { Constants } from "../common/Constants";

const TAG: string = "QrPanel";
const QR_SIZE: number = 400;

/**
 * 二维码转发面板：生成、临时防截屏、复制链接与像素释放全部内聚，由 visible 控制显隐。
 * 身份认证由调用方在打开前完成，本组件只负责展示与收尾。
 */
@Component
export struct QrPanel {
  @Prop item: ISecretItem;
  @Link visible: boolean;
  @State qrPixelMap: image.PixelMap | undefined = undefined;

  private context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
  private logger: Logger = new Logger();
  private settings: SettingsStore = SettingsStore.get(this.context);
  private tempPrivacy: boolean = false;

  // 转发二维码：字段重拼标准 otpauth 链接，优先使用扫码时的原始链接
  private buildOtpAuthUri(): string {
    const raw: string = this.item.raw ?? "";
    if (raw.startsWith("otpauth://") && raw.indexOf("secret=") > 0) {
      return raw;
    }
    const issuer: string = this.item.issuer ?? "";
    const account: string = this.item.account ?? "";
    const label: string = issuer.length > 0
      ? `${encodeURIComponent(issuer)}:${encodeURIComponent(account)}`
      : encodeURIComponent(account);
    const params: string =
      `secret=${this.item.secret}&issuer=${encodeURIComponent(issuer)}` +
        `&algorithm=${this.item.algorithm}&digits=${this.item.digit}&period=${this.item.timeStep}`;
    return `otpauth://totp/${label}?${params}`;
  }

  // 未开启全局禁截屏时，二维码展示期间临时开启，关闭后恢复
  private async enableTempPrivacy(): Promise<void> {
    try {
      const blocked: boolean = await this.settings.getBool(SettingsKeys.BLOCK_SCREENSHOT, true);
      if (blocked) {
        return;
      }
      const win: window.Window = await window.getLastWindow(this.context);
      await win.setWindowPrivacyMode(true);
      this.tempPrivacy = true;
    } catch (e) {
      this.logger.error(Constants.DOMAIN, TAG, "enableTempPrivacy failed: %{public}s", String(e));
    }
  }

  private async restorePrivacy(): Promise<void> {
    if (!this.tempPrivacy) {
      return;
    }
    this.tempPrivacy = false;
    try {
      const win: window.Window = await window.getLastWindow(this.context);
      await win.setWindowPrivacyMode(false);
    } catch (e) {
      this.logger.error(Constants.DOMAIN, TAG, "restorePrivacy failed: %{public}s", String(e));
    }
  }

  private releaseQr(): void {
    if (this.qrPixelMap) {
      this.qrPixelMap.release().catch((e: BusinessError) => {
        this.logger.error(Constants.DOMAIN, TAG, "release pixelMap failed: %{public}s", e.message);
      });
      this.qrPixelMap = undefined;
    }
  }

  private async createQr(): Promise<void> {
    try {
      const options: generateBarcode.CreateOptions = {
        scanType: scanCore.ScanType.QR_CODE,
        height: QR_SIZE,
        width: QR_SIZE,
        margin: 2
      };
      this.qrPixelMap = await generateBarcode.createBarcode(this.buildOtpAuthUri(), options);
    } catch (e) {
      this.logger.error(Constants.DOMAIN, TAG, "createBarcode failed: %{public}s", String(e));
      showErrorToast(this.getUIContext(), $r('app.string.Toast_programError'), ErrorCode.QRCODE_GENERATE_FAILED);
      await this.restorePrivacy();
      this.visible = false;
    }
  }

  aboutToAppear(): void {
    this.enableTempPrivacy().then(() => {
      this.createQr();
    });
  }

  aboutToDisappear(): void {
    this.releaseQr();
    this.restorePrivacy();
  }

  /** 复制 otpauth 链接：与二维码同源（buildOtpAuthUri），成功后收起面板 */
  private async onCopyLink(): Promise<void> {
    try {
      await pasteboard.getSystemPasteboard()
        .setData(pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, this.buildOtpAuthUri()));
      showToastOptionsSafe(this.getUIContext(), {
        message: $r('app.string.AccountDetail_linkCopied'),
        duration: 2000
      });
      this.visible = false;
    } catch (error) {
      const e = error as BusinessError;
      this.logger.error(Constants.DOMAIN, TAG, "copy link failed: %{public}s", e.message);
      showErrorToast(this.getUIContext(), $r('app.string.Toast_programError'), ErrorCode.CLIPBOARD_COPY_FAILED);
    }
  }

  build() {
    Column() {
      Column({ space: 14 }) {
        Text($r('app.string.AccountDetail_qrcode'))
          .fontSize($r('app.float.fontTitle'))
          .fontWeight(FontWeight.Medium)

        if (this.qrPixelMap) {
          Image(this.qrPixelMap)
            .width(240)
            .height(240)
            .borderRadius(8)
        }

        Text($r('app.string.AccountDetail_qrcode_tip'))
          .fontSize($r('app.float.fontCaption'))
          .fontColor($r('app.color.secondaryText'))
          .textAlign(TextAlign.Center)

        // 二维码等同密钥，展示期间明确风险与处理方式
        CautionNote({ text: $r('app.string.AccountDetail_qrcode_warning'), centered: true })

        // 复制链接是主操作（Medium），关闭是同组次要位（Regular），总宽与二维码对齐
        Row({ space: 12 }) {
          AppButton({
            label: $r('app.string.AccountDetail_close'),
            variant: 'secondary',
            buttonSize: 'M',
            emphasized: false,
            onTap: () => {
              this.visible = false;
            }
          })
            .layoutWeight(1)

          AppButton({
            label: $r('app.string.DialogAction_copyLink'),
            variant: 'secondary',
            buttonSize: 'M',
            onTap: () => {
              this.onCopyLink();
            }
          })
            .layoutWeight(1)
        }
        .width(240)
      }
      .width("84%")
      .padding(20)
      .borderRadius($r('app.float.BorderRadius'))
      .backgroundColor(Color.White)
      .alignItems(HorizontalAlign.Center)
    }
    .width("100%")
    .height("100%")
    .justifyContent(FlexAlign.Center)
    .backgroundColor($r('app.color.dialogMask'))
  }
}
