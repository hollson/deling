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
  buildDisplayName,
  showErrorToast,
  showToastOptionsSafe,
  ErrorCode
} from "utils";
import { AppButton, BackButton, CautionNote } from "ui";
import { Constants } from "../common/Constants";

const TAG: string = "ShareQr";
// 按 400px 生成、240vp 显示，缩放后边缘仍清晰
const QR_SIZE: number = 400;
const QR_DISPLAY_SIZE: number = 240;

/**
 * 转发页：二维码与风险告知都属于信息展示，独立成页而不是浮层。
 * 身份认证由详情页在进入前完成，本页只负责展示、复制与收尾。
 */
@Builder
export function ShareQrBuilder(name: string, param: Object) {
  ShareQrPage({ item: param as ISecretItem });
}

@Component
export struct ShareQrPage {
  @Consume("pathStack") pathStack: NavPathStack;
  @Prop item: ISecretItem;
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

  // 未开启全局禁截屏时，本页停留期间临时开启，离开后恢复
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
      // 生成失败不弹栈：转场未完成就 pop 会闪烁，留在本页由返回键退出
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

  /** 复制 otpauth 链接：与二维码同源（buildOtpAuthUri），复制后留在本页便于再操作 */
  private async onCopyLink(): Promise<void> {
    try {
      await pasteboard.getSystemPasteboard()
        .setData(pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, this.buildOtpAuthUri()));
      showToastOptionsSafe(this.getUIContext(), {
        message: $r('app.string.AccountDetail_linkCopied'),
        duration: 2000
      });
    } catch (error) {
      const e = error as BusinessError;
      this.logger.error(Constants.DOMAIN, TAG, "copy link failed: %{public}s", e.message);
      showErrorToast(this.getUIContext(), $r('app.string.Toast_programError'), ErrorCode.CLIPBOARD_COPY_FAILED);
    }
  }

  @Builder
  NavTitle() {
    Row() {
      BackButton({ onBack: () => this.pathStack.pop() })

      Text($r('app.string.AccountDetail_qrcode'))
        .fontSize($r('app.float.fontTitle'))
        .fontWeight(FontWeight.Medium)
        .fontColor(Color.White)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
        .margin({ left: 4 })
    }
    .height("100%")
    .layoutWeight(1)
    .margin({ left: 8 })
    .justifyContent(FlexAlign.Start)
  }

  build() {
    NavDestination() {
      Column() {
        // 内容区在标题栏与吸底按钮之间上下居中：这一页只有一个视觉主体（二维码）
        // 不加白卡，二维码自带白底静区，在页面底色上已足够突出
        Column({ space: 16 }) {
          // 转发前最后核对一次转的是哪个账号
          Column({ space: 4 }) {
            Text(buildDisplayName(this.item))
              .fontSize($r('app.float.fontTitle'))
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.primaryText'))
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .textAlign(TextAlign.Center)

            if (this.item.account.length > 0) {
              Text(this.item.account)
                .fontSize($r('app.float.fontCaption'))
                .fontColor($r('app.color.secondaryText'))
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
          }
          .width("100%")
          .alignItems(HorizontalAlign.Center)

          // 占位等尺寸，生成中高度不跳动
          if (this.qrPixelMap) {
            Image(this.qrPixelMap)
              .width(QR_DISPLAY_SIZE)
              .height(QR_DISPLAY_SIZE)
              .borderRadius(8)
          } else {
            Row()
              .width(QR_DISPLAY_SIZE)
              .height(QR_DISPLAY_SIZE)
          }

          Text($r('app.string.AccountDetail_qrcode_tip'))
            .fontSize($r('app.float.fontCaption'))
            .fontColor($r('app.color.secondaryText'))
            .textAlign(TextAlign.Center)

          // 二维码等同密钥，风险告知跟随内容展示
          CautionNote({ text: $r('app.string.AccountDetail_qrcode_warning'), centered: true })
        }
        .width("100%")
        .constraintSize({ maxWidth: Constants.CONTENT_MAX_WIDTH })
        .alignSelf(ItemAlign.Center)
        .padding({ left: 16, right: 16 })
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)

        // 本页唯一出口动作，固定在底部便于单手触达
        AppButton({
          label: $r('app.string.DialogAction_copyLink'),
          variant: 'primary',
          buttonSize: 'XL',
          cta: true,
          onTap: () => {
            this.onCopyLink();
          }
        })
          .constraintSize({ maxWidth: Constants.CONTENT_MAX_WIDTH })
          .margin({ top: 12, bottom: 24 })
      }
      .width("100%")
      .height("100%")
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
