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
  SecretStore,
  SettingsKeys,
  SettingsStore,
  UserAuth,
  buildDisplayName,
  getStringSafe,
  showToastOptionsSafe,
  showErrorToast,
  isManualItem,
  JumpToApp,
  ErrorCode
} from "utils";
import { GenerateTOTP, GetTOTPRemainFloat } from "totp";
import { AppButton, BackButton, TopBarIconButton, WarningDialog } from "ui";
import { AccountFormParam } from "./AccountFormPage";
import { Constants } from "../common/Constants";
import { BrandAvatar } from "../components/BrandAvatar";
import { extractIssuer, matchSite } from "../common/BrandLogo";
import { ringGradient, ringTextColor } from "../common/TotpRing";

const TAG: string = "AccountDetail";
const AUTH_SUCCESS: number = 12500000;
const QR_SIZE: number = 400;
const RING_SIZE: number = 56;
// 详情页内容少，头像放大一档撑住版面
const AVATAR_SIZE: number = 68;
// 更多菜单按 Material 3 最小宽度取 112，两字动词够放又不显空
const MENU_WIDTH: number = 112;
// 尾段剩余秒数进入该阈值时，环与秒数转警示色

@Builder
export function AccountDetailBuilder(name: string, param: Object) {
  AccountDetail({ item: param as ISecretItem })
}

@Component
export struct AccountDetail {
  @Consume("pathStack") pathStack: NavPathStack;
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
  @LocalStorageLink("dataVersion") @Watch("onDataChanged") dataVersion: number = 0;

  @State code: string = "";
  @State nextCode: string = "";
  // 详情页是否预显示下一组，设置项默认开启
  @State showNextCode: boolean = true;
  @State remainInt: number = 0;
  @State remainValue: number = 0;
  @State showQr: boolean = false;
  @State showMenu: boolean = false;
  @State qrPixelMap: image.PixelMap | undefined = undefined;

  private context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
  private logger: Logger = new Logger();
  private jumpToApp = new JumpToApp(this.context);
  private settings: SettingsStore = SettingsStore.get(this.context);
  private store: SecretStore = SecretStore.get(this.context);
  private timerId: number = -1;
  private tempPrivacy: boolean = false;

  // 仓库变更由首页统一递增 dataVersion 广播到此，本页不再自己订阅
  onDataChanged(): void {
    this.reloadItem();
  }

  private deleteDialog: CustomDialogController = new CustomDialogController({
    builder: WarningDialog({
      cancel: () => {
      },
      confirm: () => {
        this.onDelete();
      },
      title: $r('app.string.AccountDialog_delete_title'),
      // 服务名单独加粗，用户一眼看清要删的是哪个账号
      content: $r('app.string.AccountDialog_delete_content_lead'),
      boldText: this.displayName(),
      boldTail: $r('app.string.AccountDialog_delete_content_tail'),
      danger: true,
      confirmLabel: $r('app.string.DialogAction_delete'),
    }),
    customStyle: true,
    maskColor: $r('app.color.dialogMask'),
  });

  // 删除账号：弹框确认后再验一次身份，通过才移除；列表由 dataVersion 广播自动刷新
  private async onDelete(): Promise<void> {
    if (!await this.requireAuth(true)) {
      return;
    }
    try {
      await this.store.remove(this.item.secret);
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

  // 回读最新条目，避免详情页显示旧值
  private async reloadItem(): Promise<void> {
    try {
      const found: ISecretItem | undefined = await this.store.get(this.item.secret);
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

  // 导航标题与发行方判重都基于同一个显示名，避免别名留空时多出一行重复
  private displayName(): string {
    return buildDisplayName(this.item);
  }

  // 品牌行优先显示服务方，缺失时回落显示名，保证头像边上永远有字
  private brandLabel(): string {
    const issuer: string = extractIssuer(this.item.raw, this.item.issuer).trim();
    return issuer.length > 0 ? issuer : this.displayName();
  }

  private hasTitle(): boolean {
    return (this.item.note ?? "").trim().length > 0;
  }

  private formatParams(): string {
    const digitUnit: string = getStringSafe(this.context, $r('app.string.ManualAdd_digitUnit'), "");
    const secondUnit: string = getStringSafe(this.context, $r('app.string.ManualAdd_secondUnit'), "");
    return `TOTP · ${this.item.digit} ${digitUnit} · ${this.item.timeStep} ${secondUnit} · ${this.item.algorithm}`;
  }

  // 官网只从品牌表取，匹配不到就不显示，避免猜错域名
  private siteDomain(): string {
    return matchSite(this.brandLabel());
  }

  // 环与秒数共用同一颜色判据：尾段转红，其余走品牌色
  private generate(): void {
    const epoch: number = Math.floor(Date.now() / 1000);
    GenerateTOTP(this.item.secret, this.item.digit, this.item.timeStep, this.item.algorithm, epoch)
      .then((result) => {
        this.code = result.code;
      })
      .catch((e: BusinessError) => {
        this.logger.error(Constants.DOMAIN, TAG, "GenerateTOTP fatal: %{public}s", e.message);
      });
    if (!this.showNextCode) {
      return;
    }
    // 下一组按"下一个时间窗"算，跨周期后它自然顶上来，像电表翻页
    GenerateTOTP(this.item.secret, this.item.digit, this.item.timeStep, this.item.algorithm, epoch + this.item.timeStep)
      .then((result) => {
        this.nextCode = result.code;
      })
      .catch((e: BusinessError) => {
        this.logger.error(Constants.DOMAIN, TAG, "GenerateTOTP(next) fatal: %{public}s", e.message);
      });
  }

  aboutToAppear(): void {
    this.settings.getBool(SettingsKeys.SHOW_NEXT_CODE, true).then((value: boolean) => {
      this.showNextCode = value;
      this.generate();
    }).catch((e: BusinessError) => {
      this.logger.error(Constants.DOMAIN, TAG, "read showNextCode fatal: %{public}s", String(e));
      this.generate();
    });
    this.remainValue = GetTOTPRemainFloat(this.item.timeStep);
    this.remainInt = Math.ceil(this.remainValue);
    try {
      this.timerId = setInterval(() => {
        const remain: number = GetTOTPRemainFloat(this.item.timeStep);
        const remainInt = Math.ceil(remain);
        const crossedBoundary = this.remainInt === 1 && remainInt === this.item.timeStep;
        this.remainValue = remain;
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

  // pinOnly 用于删除这类破坏性操作，只认锁屏密码
  private async requireAuth(pinOnly: boolean = false): Promise<boolean> {
    const title: string = getStringSafe(this.context, $r('app.string.AccountDetail_authTitle'), "");
    try {
      const result: number = await UserAuth(title, this.context, pinOnly);
      return result === AUTH_SUCCESS;
    } catch (e) {
      this.logger.error(Constants.DOMAIN, TAG, "auth failed: %{public}s", String(e));
      return false;
    }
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
    Row() {
      TopBarIconButton({
        icon: $r('sys.symbol.more'),
        onTap: () => {
          this.showMenu = !this.showMenu;
        }
      })
    }
    // 与首页标题栏完全同一套数值：高度铺满标题栏并居中，右侧留白同首页标题 Row 的 right 8
    .height("100%")
    .padding({ right: 8 })
    .alignItems(VerticalAlign.Center)
    .justifyContent(FlexAlign.Center)
    .bindPopup(this.showMenu, {
      builder: this.ActionMenu,
      placement: Placement.BottomRight,
      popupColor: Color.White,
      enableArrow: false,
      radius: 12,
      width: MENU_WIDTH,
      onStateChange: (event) => {
        if (!event.isVisible) {
          this.showMenu = false;
        }
      }
    })
  }

  // 编辑、转发、删除都是低频或危险操作，统一收进更多菜单，删除置底标红
  @Builder
  ActionMenu() {
    Column() {
      this.ActionRow($r('app.string.AccountDetail_edit'), false, () => {
        this.openEdit();
      })

      this.ActionRow($r('app.string.AccountDetail_actionShare'), false, () => {
        this.onShowQr();
      })

      Divider()
        .strokeWidth(0.5)
        .color($r('app.color.divider'))
        .margin({ left: 12, right: 12 })

      this.ActionRow($r('app.string.AccountDetail_delete'), true, () => {
        this.deleteDialog.open();
      })
    }
    .width("100%")
    .padding({ top: 4, bottom: 4 })
  }

  @Builder
  ActionRow(label: Resource, danger: boolean, action: () => void) {
    Row() {
      Text(label)
        .fontSize($r('app.float.fontEmphasis'))
        .fontColor(danger ? $r('app.color.warning') : $r('app.color.primaryText'))
        .layoutWeight(1)
        .textAlign(TextAlign.Start)
    }
    .width("100%")
    .height(48)
    .padding({ left: 16, right: 16 })
    .onClick(() => {
      this.showMenu = false;
      action();
    })
  }

  @Builder
  NavTitle() {
    Row() {
      BackButton({ onBack: () => this.pathStack.pop() })

      Text(this.displayName())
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
      Stack() {
        Column() {
          Scroll() {
            Column({ space: 16 }) {
              // 上半：品牌行靠左上，码与环并排——这页内容不多，版面留给呼吸
              Column() {
                Row() {
                  BrandAvatar({ label: this.brandLabel(), avatarSize: AVATAR_SIZE })

                  Text(this.brandLabel())
                    .fontSize(19)
                    .fontWeight(FontWeight.Medium)
                    .fontColor($r('app.color.primaryText'))
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .layoutWeight(1)
                    .margin({ left: 14 })
                }
                .width("100%")
                .alignItems(VerticalAlign.Center)

                // 码左对齐放大，环只留剩余秒数，与列表卡同一套渐变与线宽
                Row() {
                  Text(this.formatCode(this.code))
                    .fontSize(this.item.digit === 8 ? 30 : 34)
                    .fontWeight(600)
                    .fontColor($r('app.color.brandPrimary'))
                    .letterSpacing(1.6)
                    .maxLines(1)
                    .layoutWeight(1)

                  Stack({ alignContent: Alignment.Center }) {
                    Progress({ value: this.remainValue, total: this.item.timeStep, type: ProgressType.Ring })
                      .color(ringGradient(this.remainInt))
                      .style({ strokeWidth: 4, shadow: false, enableScanEffect: false })
                      .width(RING_SIZE)
                      .height(RING_SIZE)

                    Text(`${this.remainInt}`)
                      .fontSize($r('app.float.fontLabel'))
                      .fontWeight(FontWeight.Medium)
                      .fontColor(ringTextColor(this.remainInt))
                  }
                  .width(RING_SIZE)
                  .height(RING_SIZE)
                  .margin({ left: 12 })
                }
                .width("100%")
                .alignItems(VerticalAlign.Center)

                if (this.showNextCode && this.nextCode.length > 0) {
                  Row({ space: 8 }) {
                    Text($r('app.string.AccountDetail_nextLabel'))
                      .fontSize($r('app.float.fontCaption'))
                      .fontColor($r('app.color.tertiaryText'))

                    Text(this.formatCode(this.nextCode))
                      .fontSize(18)
                      .fontWeight(FontWeight.Medium)
                      .fontColor($r('app.color.tertiaryText'))
                      .letterSpacing(1.2)
                  }
                  .width("100%")
                  .alignItems(VerticalAlign.Center)
                }

                AppButton({
                  label: $r('app.string.AccountDetail_copy'),
                  variant: 'primary',
                  buttonSize: 'XL',
                  onTap: () => {
                    this.onCopy();
                  }
                })
                  .width("100%")
              }
              .width("100%")
              .constraintSize({ minHeight: 340 })
              .justifyContent(FlexAlign.SpaceBetween)
              .padding({ left: 18, right: 18, top: 26, bottom: 24 })
              .borderRadius($r('app.float.BorderRadius'))
              .backgroundColor(Color.White)
              .alignItems(HorizontalAlign.Start)

              // 下半：只放要核对的结构性字段
              Column() {
                Row() {
                  Text($r('app.string.AccountDetail_note'))
                    .fontSize($r('app.float.fontBody'))
                    .fontColor($r('app.color.secondaryText'))
                    .width(76)

                  Text(this.displayName())
                    .fontSize(this.hasTitle() ? 15 : 14)
                    .fontColor(this.hasTitle() ? $r('app.color.primaryText') : $r('app.color.secondaryText'))
                    .layoutWeight(1)
                    .maxLines(3)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                }
                .width("100%")
                .alignItems(VerticalAlign.Top)
                .padding({ top: 13, bottom: 13 })

                Divider().strokeWidth(0.5).color($r('app.color.divider'))

                if (this.siteDomain().length > 0) {
                  Row() {
                    Text($r('app.string.AccountDetail_site'))
                      .fontSize($r('app.float.fontBody'))
                      .fontColor($r('app.color.secondaryText'))
                      .width(76)

                    Text(this.siteDomain())
                      .fontSize($r('app.float.fontEmphasis'))
                      .fontColor($r('app.color.brandPrimary'))
                      .layoutWeight(1)
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                  }
                  .width("100%")
                  .alignItems(VerticalAlign.Top)
                  .padding({ top: 13, bottom: 13 })
                  .onClick(() => {
                    this.jumpToApp.browser(`https://${this.siteDomain()}`);
                  })

                  Divider().strokeWidth(0.5).color($r('app.color.divider'))
                }

                Row() {
                  Text($r('app.string.AccountDetail_account'))
                    .fontSize($r('app.float.fontBody'))
                    .fontColor($r('app.color.secondaryText'))
                    .width(76)

                  Text(this.valueOrEmpty(this.item.account))
                    .fontSize($r('app.float.fontEmphasis'))
                    .fontColor($r('app.color.primaryText'))
                    .layoutWeight(1)
                    .maxLines(3)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                }
                .width("100%")
                .alignItems(VerticalAlign.Top)
                .padding({ top: 13, bottom: 13 })

                Divider().strokeWidth(0.5).color($r('app.color.divider'))

                Row() {
                  Text($r('app.string.AccountDetail_param'))
                    .fontSize($r('app.float.fontBody'))
                    .fontColor($r('app.color.secondaryText'))
                    .width(76)

                  Text(this.formatParams())
                    .fontSize($r('app.float.fontEmphasis'))
                    .fontColor($r('app.color.primaryText'))
                    .layoutWeight(1)
                    .maxLines(3)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                }
                .width("100%")
                .alignItems(VerticalAlign.Top)
                .padding({ top: 13, bottom: 13 })

                Divider().strokeWidth(0.5).color($r('app.color.divider'))

                Row() {
                  Text($r('app.string.AccountDetail_createdAt'))
                    .fontSize($r('app.float.fontBody'))
                    .fontColor($r('app.color.secondaryText'))
                    .width(76)

                  Text(this.formatTime(this.item.createdAt))
                    .fontSize($r('app.float.fontEmphasis'))
                    .fontColor($r('app.color.primaryText'))
                    .layoutWeight(1)
                    .maxLines(2)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                }
                .width("100%")
                .alignItems(VerticalAlign.Top)
                .padding({ top: 13, bottom: 13 })
              }
              .width("100%")
              .padding({ left: 16, right: 16, top: 2, bottom: 2 })
              .borderRadius($r('app.float.BorderRadius'))
              .backgroundColor(Color.White)

              // 备注：唯一可能很长的字段，独立成卡，不挤进信息行
              Column({ space: 8 }) {
                Text($r('app.string.AccountDetail_remark'))
                  .fontSize($r('app.float.fontBody'))
                  .fontColor($r('app.color.secondaryText'))

                Text(this.valueOrEmpty(this.item.remark))
                  .fontSize($r('app.float.fontBody'))
                  .fontColor($r('app.color.primaryText'))
                  .lineHeight(24)
                  .width("100%")
              }
              .width("100%")
              .padding(16)
              .borderRadius($r('app.float.BorderRadius'))
              .backgroundColor(Color.White)
              .alignItems(HorizontalAlign.Start)

            }
            .width("100%")
            .padding({ left: 16, right: 16, top: 16, bottom: 24 })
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
              Text($r('app.string.AccountDetail_qrcode_warning'))
                .fontSize($r('app.float.fontCaption'))
                .fontColor($r('app.color.warning'))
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
      .width("100%")
      .height("100%")
    }
    .title(this.NavTitle(), {
        'backgroundColor': $r('app.color.brandPrimary'),
        'backgroundBlurStyle': BlurStyle.NONE
      })
    .menus(this.NavMenus())
    .hideBackButton(true)
    .backgroundColor($r('app.color.pageBackground'))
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
