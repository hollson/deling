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

import { BusinessError, pasteboard } from "@kit.BasicServicesKit";
import { window } from "@kit.ArkUI";
import { common } from "@kit.AbilityKit";
import { image } from "@kit.ImageKit";
import { generateBarcode, scanCore } from "@kit.ScanKit";
import {
  ISecretItem,
  Logger,
  Preference,
  UserAuth,
  WriteToJson,
  SECRET_FILE_DIR,
  buildDisplayName,
  buildIssuerLabel,
  buildAccountName,
  getStringSafe,
  showToastOptionsSafe,
  showErrorToast,
  isManualItem,
  ErrorCode
} from "utils";
import { GenerateTOTP, GetTOTPRemainFloat } from "totp";
import { AppButton, BackButton, WarningDialog } from "ui";
import { AccountFormParam } from "./AccountFormPage";
import { Constants } from "../common/Constants";
import { BrandAvatar } from "../components/BrandAvatar";
import { extractIssuer } from "../common/BrandLogo";

const TAG: string = "AccountDetail";
const PREF_FILE: string = "Preferences";
const PREF_BLOCK_SCREENSHOT: string = "blockScreenshot";
const AUTH_SUCCESS: number = 12500000;
const QR_SIZE: number = 400;

@Builder
export function AccountDetailBuilder(name: string, param: Object) {
  AccountDetail({ item: param as ISecretItem })
}

@Component
export struct AccountDetail {
  @Consume("pathStack") pathStack: NavPathStack;
  // 删除后置位，回到列表由 TOTPView 的 @Watch 重读密钥文件
  @LocalStorageLink("refresh") refresh: boolean = false;
  // 条目变更版本号：表单页保存后 +1，本页 @Watch 回读最新数据
  @LocalStorageLink("dataVersion") @Watch("onDataVersionChanged") dataVersion: number = 0;
  @State item: ISecretItem = {
    type: "normal",
    issuer: "",
    account: "",
    note: "",
    secret: "",
    digit: 6,
    timeStep: 30,
    algorithm: "SHA1",
    raw: ""
  };

  @State code: string = "";
  @State remainInt: number = 0;
  @State showQr: boolean = false;
  @State qrPixelMap: image.PixelMap | undefined = undefined;

  private context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
  private logger: Logger = new Logger();
  private preference: Preference = new Preference(this.context, PREF_FILE);
  private writeToJson = new WriteToJson(this.context.filesDir + SECRET_FILE_DIR);
  private timerId: number = -1;
  private tempPrivacy: boolean = false;

  private deleteDialog: CustomDialogController = new CustomDialogController({
    builder: WarningDialog({
      cancel: () => {
      },
      confirm: () => {
        this.onDelete();
      },
      symbol: $r("sys.symbol.exclamationmark_triangle_fill"),
      symbolColor: "#FF4D4F",
      title: $r('app.string.AccountDialog_delete_title'),
      content: $r('app.string.AccountDialog_delete_content'),
      danger: true,
    }),
    customStyle: true
  });

  // 删除账号：确认后即时移除，返回列表并通知刷新
  private async onDelete(): Promise<void> {
    try {
      await this.writeToJson.remove(this.item.secret);
      this.refresh = true;
      showToastOptionsSafe(this.getUIContext(), {
        message: $r('app.string.AccountToast_deleted'),
        duration: 2000
      });
      this.pathStack.pop();
    } catch (e) {
      this.logger.error(Constants.DOMAIN, TAG, "remove failed: %{public}s", String(e));
      showErrorToast(this.getUIContext(), $r('app.string.AccountToast_error'), ErrorCode.ACCOUNT_DELETE_FAILED);
    }
  }

  /** 编辑走与添加同构的表单页：mode=edit，扫码来源只放开标题与备注 */
  private openEdit(): void {
    const param: AccountFormParam = {
      mode: "edit",
      source: isManualItem(this.item) ? "manual" : "scan",
      item: this.item
    };
    this.pathStack.pushPath({ name: "AccountForm", param: param });
  }

  private onDataVersionChanged(): void {
    this.reloadItem();
  }

  // 回读最新条目，避免详情页显示旧值
  private async reloadItem(): Promise<void> {
    try {
      const list: ISecretItem[] = await this.writeToJson.readAll();
      const found: ISecretItem | undefined = list.find((it: ISecretItem) => it.secret === this.item.secret);
      if (found) {
        this.item = found;
      }
    } catch (e) {
      this.logger.error(Constants.DOMAIN, TAG, "reloadItem failed: %{public}s", String(e));
    }
  }

  private formatCode(code: string): string {
    if (code.length === 6) {
      return `${code.slice(0, 3)} ${code.slice(3)}`;
    }
    if (code.length === 8) {
      return `${code.slice(0, 4)} ${code.slice(4)}`;
    }
    return code;
  }

  private emptyText(): string {
    return getStringSafe(this.context, $r('app.string.AccountDetail_valueEmpty'), "-");
  }

  private valueOrEmpty(text?: string): string {
    return text && text.length > 0 ? text : this.emptyText();
  }

  private formatTime(ts?: number): string {
    if (!ts || ts <= 0) {
      return this.emptyText();
    }
    const d: Date = new Date(ts);
    const pad = (n: number): string => n < 10 ? `0${n}` : `${n}`;
    return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())} ${pad(d.getHours())}:${pad(d.getMinutes())}`;
  }

  private formatPeriod(): string {
    const unit: string = getStringSafe(this.context, $r('app.string.AccountDetail_periodUnit'), "s");
    return `${this.item.timeStep} ${unit}`;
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
        const remainInt = Math.ceil(GetTOTPRemainFloat(this.item.timeStep));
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
    this.releaseQr();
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
      this.logger.error(Constants.DOMAIN, TAG, "copy failed: %{public}s", e.message);
      showErrorToast(this.getUIContext(), $r('app.string.AccountToast_error'), ErrorCode.CLIPBOARD_COPY_FAILED);
    }
  }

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

  private async requireAuth(): Promise<boolean> {
    const title: string = getStringSafe(this.context, $r('app.string.AccountDetail_authTitle'), "");
    try {
      const result: number = await UserAuth(title, this.context);
      return result === AUTH_SUCCESS;
    } catch (e) {
      this.logger.error(Constants.DOMAIN, TAG, "auth failed: %{public}s", String(e));
      return false;
    }
  }

  // 未开启全局禁截屏时，二维码展示期间临时开启，关闭后恢复
  private async enableTempPrivacy(): Promise<void> {
    try {
      const blocked: boolean = Boolean(await this.preference.get(PREF_BLOCK_SCREENSHOT, true));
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

  private closeQr(): void {
    this.showQr = false;
    this.releaseQr();
    this.restorePrivacy();
  }

  private async onShowQr(): Promise<void> {
    if (!canIUse('SystemCapability.Multimedia.Scan.GenerateBarcode')) {
      showToastOptionsSafe(this.getUIContext(), {
        message: $r('app.string.AccountDetail_qrcode_unsupported'),
        duration: 2000
      });
      return;
    }
    const passed: boolean = await this.requireAuth();
    if (!passed) {
      return;
    }
    try {
      await this.enableTempPrivacy();
      const options: generateBarcode.CreateOptions = {
        scanType: scanCore.ScanType.QR_CODE,
        height: QR_SIZE,
        width: QR_SIZE,
        margin: 2
      };
      this.qrPixelMap = await generateBarcode.createBarcode(this.buildOtpAuthUri(), options);
      this.showQr = true;
    } catch (e) {
      this.logger.error(Constants.DOMAIN, TAG, "createBarcode failed: %{public}s", String(e));
      showErrorToast(this.getUIContext(), $r('app.string.AccountDetail_qrcode_failed'), ErrorCode.QRCODE_GENERATE_FAILED);
      await this.restorePrivacy();
    }
  }

  @Builder
  NavMenus() {
    Text($r('app.string.AccountDetail_edit'))
      .fontSize(16)
      .fontColor(Color.White)
      .height("100%")
      .padding({ left: 8, right: 16 })
      .onClick(() => {
        this.openEdit();
      })
  }

  @Builder
  NavTitle(title: Resource) {
    Row() {
      BackButton({ onBack: () => this.pathStack.pop() })

      Text(title)
        .fontSize(17)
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

  @Builder
  InfoRow(label: Resource, value: string, maxLines: number = 2) {
    Row() {
      Text(label)
        .fontSize(15)
        .fontColor('#666666')

      Blank()

      Text(value)
        .fontSize(15)
        .fontColor('#182431')
        .maxLines(maxLines)
        .textAlign(TextAlign.End)
        .layoutWeight(1)
        .margin({ left: 16 })
    }
    .width("100%")
    .padding({ left: 16, right: 16, top: 14, bottom: 14 })
    .alignItems(VerticalAlign.Center)
  }

  build() {
    NavDestination() {
      Stack() {
        Column() {
          Scroll() {
            Column({ space: 12 }) {
              // 头部卡：品牌 + 验证码 + 复制
              Column({ space: 10 }) {
                BrandAvatar({ label: extractIssuer(this.item.raw, this.item.issuer), avatarSize: 56 })

                Text(buildDisplayName(this.item))
                  .fontSize(16)
                  .fontWeight(FontWeight.Medium)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .textAlign(TextAlign.Center)

                if (this.item.issuer && this.item.issuer !== this.item.note) {
                  Text(buildIssuerLabel(this.item))
                    .fontSize(13)
                    .fontColor(Color.Gray)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                }

                if (this.item.account) {
                  Text(buildAccountName(this.item))
                    .fontSize(13)
                    .fontColor(Color.Gray)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                }

                Text(this.formatCode(this.code))
                  .fontSize(32)
                  .fontWeight(FontWeight.Bold)
                  .fontColor($r('app.color.brandPrimary'))
                  .letterSpacing(2)
                  .margin({ top: 8 })

                Text() {
                  Span($r('app.string.AccountDetail_remainPrefix'))
                  Span(` ${this.remainInt} `)
                  Span($r('app.string.AccountDetail_remainSuffix'))
                }
                .fontSize(13)
                .fontColor(Color.Gray)

                AppButton({
                  label: $r('app.string.AccountDetail_copy'),
                  variant: 'primary',
                  onTap: () => {
                    this.onCopy();
                  }
                })
                  .width("100%")
                  .margin({ top: 12 })
              }
              .width("100%")
              .padding({ left: 16, right: 16, top: 24, bottom: 20 })
              .borderRadius($r('app.float.BorderRadius'))
              .backgroundColor(Color.White)

              // 字段卡
              Column() {
                this.InfoRow($r('app.string.AccountDetail_note'), this.valueOrEmpty(this.item.note))
                Divider().strokeWidth(1).color('#F0F0F0')
                this.InfoRow($r('app.string.AccountDetail_issuer'), this.valueOrEmpty(this.item.issuer))
                Divider().strokeWidth(1).color('#F0F0F0')
                this.InfoRow($r('app.string.AccountDetail_account'), this.valueOrEmpty(this.item.account))
                Divider().strokeWidth(1).color('#F0F0F0')
                this.InfoRow($r('app.string.AccountDetail_remark'), this.valueOrEmpty(this.item.remark), 5)
                Divider().strokeWidth(1).color('#F0F0F0')
                this.InfoRow($r('app.string.AccountDetail_algorithm'), `${this.item.algorithm} · ${this.formatPeriod()}`)
                Divider().strokeWidth(1).color('#F0F0F0')
                this.InfoRow($r('app.string.AccountDetail_createdAt'), this.formatTime(this.item.createdAt))
              }
              .width("100%")
              .borderRadius($r('app.float.BorderRadius'))
              .backgroundColor(Color.White)

              // 转发二维码（次要操作）
              AppButton({
                label: $r('app.string.AccountDetail_qrcode'),
                variant: 'secondary',
                onTap: () => {
                  this.onShowQr();
                }
              })
                .width("100%")

              // 删除账号（危险操作，二次确认后即时删除）
              AppButton({
                label: $r('app.string.AccountDetail_delete'),
                variant: 'danger',
                onTap: () => {
                  this.deleteDialog.open();
                }
              })
                .width("100%")
                .margin({ top: 12 })
            }
            .width("100%")
            .padding({ left: 16, right: 16, top: 12, bottom: 24 })
          }
          .width("100%")
          .layoutWeight(1)
          .scrollBar(BarState.Off)
          .align(Alignment.Top)
        }
        .width("100%")
        .height("100%")

        // 二维码展示层
        if (this.showQr) {
          Column() {
            Column({ space: 14 }) {
              Text($r('app.string.AccountDetail_qrcode'))
                .fontSize(17)
                .fontWeight(FontWeight.Medium)

              if (this.qrPixelMap) {
                Image(this.qrPixelMap)
                  .width(240)
                  .height(240)
                  .borderRadius(8)
              }

              Text($r('app.string.AccountDetail_qrcode_tip'))
                .fontSize(12)
                .fontColor(Color.Gray)
                .textAlign(TextAlign.Center)

              // 二维码等同密钥，展示期间明确风险与处理方式
              Text($r('app.string.AccountDetail_qrcode_warning'))
                .fontSize(12)
                .fontColor('#E84026')
                .lineHeight(18)
                .textAlign(TextAlign.Center)

              AppButton({
                label: $r('app.string.AccountDetail_close'),
                variant: 'secondary',
                buttonSize: 'M',
                onTap: () => {
                  this.closeQr();
                }
              })
                .width("100%")
            }
            .width("84%")
            .padding(20)
            .borderRadius(16)
            .backgroundColor(Color.White)
            .alignItems(HorizontalAlign.Center)
          }
          .width("100%")
          .height("100%")
          .justifyContent(FlexAlign.Center)
          .backgroundColor('#73000000')
        }
      }
      .width("100%")
      .height("100%")
    }
    .title(this.NavTitle($r('app.string.AccountDetail_title')), { backgroundColor: $r('app.color.brandPrimary') })
    .menus(this.NavMenus())
    .hideBackButton(true)
    .backgroundColor('#F7F8FA')
    .onBackPressed(() => {
      if (this.showQr) {
        this.closeQr();
        return true;
      }
      this.pathStack.pop();
      return true;
    })
  }
}
