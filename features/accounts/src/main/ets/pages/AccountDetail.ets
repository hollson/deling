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
import { common } from "@kit.AbilityKit";
import {
  ISecretItem,
  Logger,
  SecretStore,
  UserAuth,
  AUTH_SUCCESS,
  buildDisplayName,
  getStringSafe,
  showToastOptionsSafe,
  showErrorToast,
  isManualItem,
  JumpToApp,
  ErrorCode
} from "utils";
import { AppButton, BackButton, WarningDialog } from "ui";
import { AccountFormParam } from "./AccountFormPage";
import { Constants } from "../common/Constants";
import { BrandAvatar } from "../components/BrandAvatar";
import { TotpCodeView } from "../components/TotpCodeView";
import { QrPanel } from "../components/QrPanel";
import { DetailMenu } from "../components/DetailMenu";
import { extractIssuer, matchSite } from "../common/BrandLogo";
import { totpSummary } from "../common/TotpSummary";
import { formatTime } from "../common/TotpFormat";

const TAG: string = "AccountDetail";
// 品牌素材 192×192，56vp 在 3× 屏仍不放大，与 42 主码构成上半视觉重心
const AVATAR_SIZE: number = 56;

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
    raw: "",
    sort: 0
  };
  @LocalStorageLink("dataVersion") @Watch("onDataChanged") dataVersion: number = 0;

  @State code: string = "";
  @State showQr: boolean = false;
  @State showNextCode: boolean = true;

  private context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
  private logger: Logger = new Logger();
  private jumpToApp = new JumpToApp(this.context);
  private store: SecretStore = SecretStore.get(this.context);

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
      tone: 'danger',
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
      showErrorToast(this.getUIContext(), $r('app.string.Toast_programError'), ErrorCode.ACCOUNT_DELETE_FAILED);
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

  private emptyText(): string {
    return getStringSafe(this.context, $r('app.string.AccountDetail_valueEmpty'), "-");
  }

  private valueOrEmpty(text?: string): string {
    return text && text.length > 0 ? text : this.emptyText();
  }

  // 导航标题与发行方判重都基于同一个显示名，避免标题留空时多出一行重复
  private displayName(): string {
    return buildDisplayName(this.item);
  }

  // 品牌行优先显示服务方，缺失时回落显示名，保证头像边上永远有字
  private brandLabel(): string {
    const issuer: string = extractIssuer(this.item.raw, this.item.issuer).trim();
    return issuer.length > 0 ? issuer : this.displayName();
  }

  private formatParams(): string {
    const digitUnit: string = getStringSafe(this.context, $r('app.string.ManualAdd_digitUnit'), "");
    const secondUnit: string = getStringSafe(this.context, $r('app.string.ManualAdd_secondUnit'), "");
    return totpSummary(this.item.digit, this.item.timeStep, this.item.algorithm, digitUnit, secondUnit);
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
      showErrorToast(this.getUIContext(), $r('app.string.Toast_programError'), ErrorCode.CLIPBOARD_COPY_FAILED);
    }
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

  // 设备不支持二维码生成或身份认证未通过时不开面板；生成、防截屏与释放由 QrPanel 自理
  private async onShowQr(): Promise<void> {
    if (!canIUse('SystemCapability.Multimedia.Scan.GenerateBarcode')) {
      showToastOptionsSafe(this.getUIContext(), {
        message: $r('app.string.AccountDetail_qrcode_unsupported'),
        duration: 2000
      });
      return;
    }
    const passed: boolean = await this.requireAuth();
    if (passed) {
      this.showQr = true;
    }
  }

  @Builder
  Menus() {
    DetailMenu({
      onEdit: () => {
        this.openEdit();
      },
      onShare: () => {
        this.onShowQr();
      },
      onDelete: () => {
        this.deleteDialog.open();
      }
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
      Stack() {
        Column() {
          Scroll() {
            Column({ space: 18 }) {
              // 上半：卡片高 310 固定（下半不变）；仅验证码区自适应：开启下一组时头部下 20 / 码区下 50，
              // 关闭时主码在头部与按钮之间垂直居中，避免留下空洞
              Column() {
                Row() {
                  BrandAvatar({ label: this.brandLabel(), avatarSize: AVATAR_SIZE })

                  Column() {
                    Text(this.brandLabel())
                      .fontSize($r('app.float.fontTitle'))
                      .fontWeight(FontWeight.Medium)
                      .fontColor($r('app.color.primaryText'))
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })

                    if (this.item.account.length > 0) {
                      Text(this.item.account)
                        .fontSize($r('app.float.fontCaption'))
                        .fontColor($r('app.color.secondaryText'))
                        .maxLines(1)
                        .textOverflow({ overflow: TextOverflow.Ellipsis })
                        .margin({ top: 2 })
                    }
                  }
                  .layoutWeight(1)
                  .alignItems(HorizontalAlign.Start)
                  .margin({ left: 12 })
                }
                .width("100%")
                .alignItems(VerticalAlign.Center)

                Column() {
                  TotpCodeView({
                    item: this.item,
                    code: this.code,
                    onShowNextChange: (show: boolean) => {
                      this.showNextCode = show;
                    }
                  })
                }
                .width("100%")
                .layoutWeight(1)
                .justifyContent(this.showNextCode ? FlexAlign.Start : FlexAlign.Center)
                .padding({ top: this.showNextCode ? 20 : 0 })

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
              .constraintSize({ minHeight: 310 })
              .padding({ left: 18, right: 18, top: 24, bottom: 24 })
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
                    .fontSize($r('app.float.fontEmphasis'))
                    .fontWeight(FontWeight.Medium)
                    .fontColor($r('app.color.primaryText'))
                    .layoutWeight(1)
                    .maxLines(3)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .copyOption(CopyOptions.LocalDevice)
                }
                .width("100%")
                .alignItems(VerticalAlign.Top)
                .padding({ top: 16, bottom: 16 })

                Divider().strokeWidth(0.5).color($r('app.color.divider'))

                if (matchSite(this.brandLabel()).length > 0) {
                  Row() {
                    Text($r('app.string.AccountDetail_site'))
                      .fontSize($r('app.float.fontBody'))
                      .fontColor($r('app.color.secondaryText'))
                      .width(76)

                    Text(matchSite(this.brandLabel()))
                      .fontSize($r('app.float.fontEmphasis'))
                      .fontWeight(FontWeight.Medium)
                      .fontColor($r('app.color.brandPrimary'))
                      .layoutWeight(1)
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                  }
                  .width("100%")
                  .alignItems(VerticalAlign.Top)
                  .padding({ top: 16, bottom: 16 })
                  .onClick(() => {
                    this.jumpToApp.browser(`https://${matchSite(this.brandLabel())}`);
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
                    .fontWeight(FontWeight.Medium)
                    .fontColor($r('app.color.primaryText'))
                    .layoutWeight(1)
                    .maxLines(3)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .copyOption(CopyOptions.LocalDevice)
                }
                .width("100%")
                .alignItems(VerticalAlign.Top)
                .padding({ top: 16, bottom: 16 })

                Divider().strokeWidth(0.5).color($r('app.color.divider'))

                Row() {
                  Text($r('app.string.AccountDetail_param'))
                    .fontSize($r('app.float.fontBody'))
                    .fontColor($r('app.color.secondaryText'))
                    .width(76)

                  Text(this.formatParams())
                    .fontSize($r('app.float.fontEmphasis'))
                    .fontWeight(FontWeight.Medium)
                    .fontColor($r('app.color.primaryText'))
                    .layoutWeight(1)
                    .maxLines(3)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                }
                .width("100%")
                .alignItems(VerticalAlign.Top)
                .padding({ top: 16, bottom: 16 })

                Divider().strokeWidth(0.5).color($r('app.color.divider'))

                Row() {
                  Text($r('app.string.AccountDetail_createdAt'))
                    .fontSize($r('app.float.fontBody'))
                    .fontColor($r('app.color.secondaryText'))
                    .width(76)

                  Text(formatTime(this.item.createdAt, this.emptyText()))
                    .fontSize($r('app.float.fontEmphasis'))
                    .fontWeight(FontWeight.Medium)
                    .fontColor($r('app.color.primaryText'))
                    .layoutWeight(1)
                    .maxLines(2)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                }
                .width("100%")
                .alignItems(VerticalAlign.Top)
                .padding({ top: 16, bottom: 16 })
              }
              .width("100%")
              .padding({ left: 18, right: 18, top: 2, bottom: 2 })
              .borderRadius($r('app.float.BorderRadius'))
              .backgroundColor(Color.White)

              // 备注：唯一可能很长的字段，独立成卡，不挤进信息行
              Column({ space: 10 }) {
                Text($r('app.string.AccountDetail_remark'))
                  .fontSize($r('app.float.fontBody'))
                  .fontColor($r('app.color.secondaryText'))

                Text(this.valueOrEmpty(this.item.remark))
                  .fontSize($r('app.float.fontEmphasis'))
                  .fontColor($r('app.color.primaryText'))
                  .lineHeight(26)
                  .width("100%")
                  .copyOption(CopyOptions.LocalDevice)
              }
              .width("100%")
              .padding(18)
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

        // 二维码展示层：生成、防截屏、复制链接与释放由 QrPanel 内聚
        if (this.showQr) {
          QrPanel({ item: this.item, visible: this.showQr })
        }
      }
      .width("100%")
      .height("100%")
    }
    .title(this.NavTitle(), {
        'backgroundColor': $r('app.color.brandPrimary'),
        'backgroundBlurStyle': BlurStyle.NONE
      })
    .menus(this.Menus())
    .hideBackButton(true)
    .backgroundColor($r('app.color.pageBackground'))
    .onBackPressed(() => {
      if (this.showQr) {
        this.showQr = false;
        return true;
      }
      this.pathStack.pop();
      return true;
    })

  }
}
