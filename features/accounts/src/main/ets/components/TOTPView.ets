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

import { fileIo as fs } from "@kit.CoreFileKit"
import { SecretClass } from "../model/TOTPModel"
import { BusinessError } from "@kit.BasicServicesKit";
import { Logger, Preference, ISecretItem, WriteToJson, buildDisplayName, buildAccountName, normalizeItem, isManualItem, SECRET_FILE_DIR, showToastSafe, showToastOptionsSafe, showErrorToast, ErrorCode } from "utils"
import { GenerateTOTP, GetTOTPTimeInfo, GetTOTPRemainFloat } from "totp"
import { Constants } from "../common/Constants";
import { hilog } from "@kit.PerformanceAnalysisKit";
import { EditSecretDialog, WarningDialog } from "ui"
import { BrandAvatar } from "./BrandAvatar";
import { extractIssuer } from "../common/BrandLogo";

const TAG: string = "TOTPView";

@Component
export struct TOTPView {
  @LocalStorageLink("hasKey") hasKey: boolean = false;
  @Link pathStack: NavPathStack;
  @Link @Watch('onRefresh') refresh: boolean;
  @Link onForeground: boolean;
  @Prop keyword: string = "";
  @State TOTPList: Array<SecretClass> = [];
  @State CustomDialog_editTOTPItem_IsClosed: boolean = false;
  @State editTOTPItem_note: string = '';
  @State editTOTPItem_remark: string = '';
  @State editTOTPItem_issuer: string = '';
  @State editTOTPItem_account: string = '';
  @State editTOTPItem_item: ISecretItem = { type: "normal", issuer: "", account: "", note: "", secret: "", digit: 6, timeStep: 30, algorithm: "SHA1", raw: "" }
  @LocalStorageLink("showCode") showCode: boolean = true;

  private context: Context = this.getUIContext().getHostContext() as Context;
  private logger: Logger = new Logger();
  private writeToJson = new WriteToJson(this.context.filesDir + SECRET_FILE_DIR)
  private preferences = new Preference(this.context, "Preferences");
  private deleteSecret: string = "";

  // 弹窗控制器
  editTOTPItem: CustomDialogController = new CustomDialogController({
    builder: EditSecretDialog(
      {
        cancel: () => {
          this.CustomDialog_editTOTPItem_IsClosed = true
        },

        confirm: () => {
          const source: string = this.editTOTPItem_item.source ??
            (isManualItem(this.editTOTPItem_item) ? "manual" : "scan");
          this.writeToJson.edit(this.editTOTPItem_item, {
            type: "normal",
            issuer: this.editTOTPItem_issuer,
            account: this.editTOTPItem_account,
            note: this.editTOTPItem_note,
            secret: this.editTOTPItem_item.secret,
            digit: this.editTOTPItem_item.digit,
            timeStep: this.editTOTPItem_item.timeStep,
            algorithm: this.editTOTPItem_item.algorithm,
            raw: this.editTOTPItem_item.raw,
            createdAt: this.editTOTPItem_item.createdAt,
            remark: this.editTOTPItem_remark,
            source
          })
          this.refresh = true;
          this.CustomDialog_editTOTPItem_IsClosed = true
        },

        symbol: $r('sys.symbol.square_and_pencil'),
        symbolColor: $r('sys.color.font_primary'),
        title: $r('app.string.AccountDialog_note_title'),
        content: $r('app.string.AccountDialog_note_content'),
        confirmButtonFontColor: $r("sys.color.warning"),
        cancelButtonFontColor: $r("sys.color.brand_font"),
        source: isManualItem(this.editTOTPItem_item) ? "manual" : "scan",
        contentRemark: $r('app.string.AccountDialog_remark_content'),
        contentIssuer: $r('app.string.AccountDialog_issuer_content'),
        contentAccount: $r('app.string.AccountDialog_account_content'),

        note: $editTOTPItem_note,
        remark: $editTOTPItem_remark,
        issuer: $editTOTPItem_issuer,
        account: $editTOTPItem_account
      }),

    customStyle: true,
  });

  warningDelete: CustomDialogController = new CustomDialogController({
    builder: WarningDialog(
      {
        cancel: () => {
          hilog.info(Constants.DOMAIN, TAG, "warningDelete: The CANCEL button has been clicked");
        },

        confirm: () => {
          hilog.info(Constants.DOMAIN, TAG, "warningDelete: The Confirm button has been clicked")

          try {
            this.writeToJson.remove(this.deleteSecret).then((isNull: boolean) => {
              if (!isNull) {
                this.hasKey = isNull;
              }
              this.GetSecretFromJson();
            });
            showToastOptionsSafe(this.getUIContext(), {
              message: $r('app.string.AccountToast_deleted'),
              duration: 2000
            });
          } catch (e) {
            showErrorToast(this.getUIContext(), $r('app.string.AccountToast_error'), ErrorCode.ACCOUNT_DELETE_FAILED);
            this.logger.error(Constants.DOMAIN, TAG, "warningDelete: %{public}s, %{public}d", e.message, e.code)
          }
        },

        symbol: $r("sys.symbol.exclamationmark_triangle_fill"),
        symbolColor: "#FF4D4F",
        title: $r('app.string.AccountDialog_delete_title'),
        content: $r('app.string.AccountDialog_delete_content'),
        confirmButtonFontColor: $r("sys.color.warning"),
        cancelButtonFontColor: $r("sys.color.brand_font")
      }),

    customStyle: true,
  });

  // 生命周期
  async aboutToAppear(): Promise<void> {
    try {
      this.GetSecretFromJson();
    } catch (e) {
      try {
        showErrorToast(this.getUIContext(), $r('app.string.AccountToast_error'), ErrorCode.DATA_READ_FAILED);
      } catch (err) {
        hilog.error(Constants.DOMAIN, TAG, "showToast failed: %{public}s", String(err));
      }
      this.logger.error(Constants.DOMAIN, TAG, "GetSecretFromJson fatal: %{public}s", String(e))
    }

    // 重置刷新控制器
    this.preferences.get("showCode", true).then((value) => {
      this.showCode = Boolean(value);
    });
    this.refresh = false;
    this.onForeground = false;
  }

  // 详情页删除账号后置位 refresh，回到列表即重读密钥文件
  onRefresh(): void {
    if (!this.refresh) {
      return;
    }
    this.refresh = false;
    this.GetSecretFromJson();
  }

  async GetSecretFromJson() {
    hilog.info(Constants.DOMAIN, TAG, "GetSecretFromJson Start")

    const filePath = this.context.filesDir + SECRET_FILE_DIR
    let opened: fs.File | null = null;
    try {
      opened = (await fs.open(filePath, fs.OpenMode.READ_ONLY));
    } catch (e) {
      this.logger.error(Constants.DOMAIN, TAG, "Open secret file fatal: %{public}s", String(e));
      return;
    }
    if (opened === null) {
      return;
    }
    const file: fs.File = opened;

    await fs.readText(file.path).then(async (value: string) => {
      const rawContent: Record<string, Object>[] =  JSON.parse(value.replace(/[\u0000-\u001F\u007F-\u009F]/g, "").trim())
      const content: ISecretItem[] = rawContent.map((item) => normalizeItem(item))
      this.TOTPList = content.filter(item => item.type === "normal") as SecretClass[];
      fs.close(file.fd);

      // 按用户手动拖拽顺序恢复；顺序表中缺失的新增/导入账号追加末尾
      const customOrder = await this.preferences.get("CustomOrder", []) as Array<string>;
      if (Array.isArray(customOrder) && customOrder.length > 0) {
        const remaining = this.TOTPList.slice();
        const ordered: SecretClass[] = [];
        customOrder.forEach((secret: string) => {
          const index = remaining.findIndex((it) => it.secret === secret);
          if (index !== -1) {
            ordered.push(remaining.splice(index, 1)[0]);
          }
        });
        this.TOTPList = ordered.concat(remaining);
      }

      hilog.info(Constants.DOMAIN, TAG, "GetSecretFromJson Succeed")
      this.hasKey = this.TOTPList.length > 0;
    }).catch((e: BusinessError) => {
      fs.close(file.fd)
      this.logger.error(Constants.DOMAIN, TAG, "Read JSON file fatal: %{public}s", String(e))
    })
  }

  private getFilteredList(): SecretClass[] {
    const keyword: string = this.keyword.trim().toLowerCase();
    return keyword === ""
      ? this.TOTPList
      : this.TOTPList.filter((item: SecretClass) => buildDisplayName(item).toLowerCase().includes(keyword));
  }

  build() {
    Column() {
      List({ space: Constants.TOTPVIEW_LIST_SPACE }) {
        ForEach(this.getFilteredList(), (item: SecretClass) => {
          ListItem() {
            TOTPItem({ totpItem: item, showCode: this.showCode, pathStack: this.pathStack })
          }
          .swipeAction({
            end: {
              builder: () => {
                this.itemEnd(item.secret, item);
              }
            }
          });
        }, (item: SecretClass) => item.secret)
        .onMove((from: number, to: number) => {
          // 搜索结果为过滤视图，索引与全量不一致，不响应排序
          if (this.keyword.trim() !== "" || from === to) {
            return;
          }
          const arr = this.TOTPList.slice();
          const moved = arr.splice(from, 1)[0];
          if (moved === undefined) {
            return;
          }
          arr.splice(to, 0, moved);
          this.TOTPList = arr;
          this.saveCustomOrder();
        }, {
          onLongPress: (_index: number) => {
            this.showDragHint();
          }
        })
      }
      .transition(TransitionEffect.OPACITY.animation({ duration: Constants.ANIMATION_DURING }))
      .width(Constants.TOTPVIEW_LIST_SIZE)
      .height(Constants.TOTPVIEW_LIST_SIZE)
      .scrollBar(BarState.Auto)
      .padding({ left: $r('app.float.TOTPView_List_padding'), right: $r('app.float.TOTPView_List_padding') })
      .contentEndOffset(16)
    }
    .margin({ top: $r('app.float.TOTPView_List_margin') })
  }

  // 持久化手动拖拽顺序（secret 列表）
  private saveCustomOrder(): void {
    const order: string[] = this.TOTPList.map((it) => it.secret);
    this.preferences.put("CustomOrder", order).catch((e: BusinessError) => {
      showErrorToast(this.getUIContext(), $r('app.string.AccountToast_error'), ErrorCode.PREFERENCE_WRITE_FAILED);
      this.logger.error(Constants.DOMAIN, TAG, "saveCustomOrder: %{public}s, %{public}d", e.message, e.code)
    });
  }

  // 长按条目时提示排序操作
  private showDragHint(): void {
    showToastSafe(this.getUIContext(), $r('app.string.AccountToast_dragHint'));
  }

  @Builder
  itemEnd(secret: string, item: SecretClass) {
    Row() {
      // 编辑按钮
      Button({ type: ButtonType.Circle }) {
        SymbolGlyph($r('sys.symbol.square_and_pencil'))
          .fontSize($r('app.float.TOTPView_ListItem_DeleteButton_Symbol_size'))
          .fontColor([Color.White])
      }
      .backgroundColor($r('app.color.brandPrimary'))
      .width($r("app.float.TOTPView_ListItem_Button_size"))
      .height($r("app.float.TOTPView_ListItem_Button_size"))
      .margin({ right: $r('app.float.TOTPView_ListItem_ActionButton_gap') })
      .onClick(async () => {
        try {
          this.editTOTPItem_item = item as ISecretItem;
          this.editTOTPItem_note = item.note;
          this.editTOTPItem_remark = item.remark ?? "";
          this.editTOTPItem_issuer = item.issuer;
          this.editTOTPItem_account = item.account;
          this.editTOTPItem.open()
          while (!this.CustomDialog_editTOTPItem_IsClosed) {
            await new Promise<void>(resolve => setTimeout(resolve, 100));
          }
          this.CustomDialog_editTOTPItem_IsClosed = false;
        } catch (e) {
          showErrorToast(this.getUIContext(), $r('app.string.AccountToast_error'), ErrorCode.ACCOUNT_EDIT_FAILED);
          this.logger.error(Constants.DOMAIN, TAG, "editTOTPItem_Secret: %{public}s, %{public}d", e.message, e.code)
        }
      })

      // 删除按钮
      Button({ type: ButtonType.Circle }) {
        SymbolGlyph($r('sys.symbol.trash'))
          .fontSize($r('app.float.TOTPView_ListItem_DeleteButton_Symbol_size'))
          .fontColor([Color.White])
      }
      .backgroundColor($r('app.color.TOTPView_ListItem_deleteButton'))
      .width($r("app.float.TOTPView_ListItem_Button_size"))
      .height($r("app.float.TOTPView_ListItem_Button_size"))
      .onClick(() => {
        try {
          this.deleteSecret = secret;
          this.warningDelete.open()
        } catch (e) {
          showErrorToast(this.getUIContext(), $r('app.string.AccountToast_error'), ErrorCode.DIALOG_OPEN_FAILED);
          this.logger.error(Constants.DOMAIN, TAG, "warningDelete: %{public}s, %{public}d", e.message, e.code)
        }
      })
    }
    .height('100%')
    .justifyContent(FlexAlign.End)
    .padding({ right: $r('app.float.TOTPView_ListItem_ActionButton_rightPadding') })
  }
}

@Component
struct TOTPItem {
  @Link pathStack: NavPathStack;
  @Prop totpItem: SecretClass;
  @Prop showCode: boolean = true;
  @State code: string = '';
  @State totalTime: number = this.totpItem.timeStep;
  @State currentRemain: number = GetTOTPTimeInfo(this.totpItem.timeStep);
  @State remainValue: number = GetTOTPRemainFloat(this.totpItem.timeStep);

  private timerId: number = -1;
  private logger: Logger = new Logger();

  private gradientColor: LinearGradient = new LinearGradient([{ color: $r('app.color.TOTPView_ListItem_Progress_end'), offset: 0.2 },
                                                              { color: $r('app.color.brandPrimary'), offset: 1.0 }])

  // 展示分段：6 位 3+3，8 位 4+4；复制仍使用原始纯数字
  private formatCode(code: string): string {
    if (code.length === 6) {
      return `${code.slice(0, 3)} ${code.slice(3)}`;
    }
    if (code.length === 8) {
      return `${code.slice(0, 4)} ${code.slice(4)}`;
    }
    return code;
  }

  private generateTOTP() {
    GenerateTOTP(this.totpItem.secret, this.totpItem.digit, this.totpItem.timeStep, this.totpItem.algorithm).then((result) => {
      this.code = result.code;
      hilog.info(Constants.DOMAIN, TAG, "GenerateTOTP(%{public}s) Succeed", buildDisplayName(this.totpItem));
    }).catch((e: BusinessError) => {
      showErrorToast(this.getUIContext(), $r('app.string.AccountToast_error'), ErrorCode.TOTP_GENERATE_FAILED);
      this.logger.error(Constants.DOMAIN, TAG, "GenerateTOTP fatal: %{public}s", String(e));
    });
  }

  aboutToAppear(): void {
    this.generateTOTP();
    try {
      this.timerId = setInterval(() => {
        const remain = GetTOTPRemainFloat(this.totalTime);
        this.remainValue = remain;
        const remainInt = Math.ceil(remain);
        // 跨过周期边界（1 秒 → 新周期整周期）时刷新验证码
        const crossedBoundary = this.currentRemain === 1 && remainInt === this.totalTime;
        this.currentRemain = remainInt;
        if (crossedBoundary) {
          this.generateTOTP();
        }
      }, 50)
    } catch (e) {
      try {
        showErrorToast(this.getUIContext(), $r('app.string.AccountToast_error'), ErrorCode.TOTP_REFRESH_FAILED);
      } catch (err) {
        hilog.error(Constants.DOMAIN, TAG, "showToast failed: %{public}s", String(err));
      }
      this.logger.error(Constants.DOMAIN, TAG, "Get the TOTP time parameter fatal: %{public}s", String(e));
    }
  }

  aboutToDisappear(): void {
    if (this.timerId !== -1) {
      clearInterval(this.timerId);
      this.timerId = -1;
    }
  }

  build() {
    Row() {
      BrandAvatar({ label: extractIssuer(this.totpItem.raw, this.totpItem.issuer), avatarSize: 44 })
        .margin({ right: $r('app.float.TOTPView_ListItem_Text_margin') })

      Column() {
        // 主行：备注优先，其次服务方 issuer，最后账号 account
        Text(buildDisplayName(this.totpItem))
          .width('100%')
          .fontSize($r('app.float.TOTPView_ListItem_Alias_fontsize'))
          .fontWeight(FontWeight.Medium)
          .textAlign(TextAlign.Start)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .maxLines(Constants.TOTPVIEW_LISTITEM_MAXLINE)
          .transition(TransitionEffect.OPACITY.animation({ duration: Constants.ANIMATION_DURING }))

        // 次行：仅显示账号 account（灰字）
        if (this.totpItem.account) {
          Text(buildAccountName(this.totpItem))
            .width('100%')
            .fontSize(13)
            .fontColor(Color.Gray)
            .textAlign(TextAlign.Start)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .maxLines(Constants.TOTPVIEW_LISTITEM_MAXLINE)
            .margin({ top: 2 })
        }

        // 验证码行：仅「显示验证码」开启时展示
        if (this.showCode) {
          Text(this.formatCode(this.code))
            .width('100%')
            .fontSize($r('app.float.TOTPView_ListItem_Secret_fontsize'))
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.brandPrimary'))
            .textAlign(TextAlign.Start)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .maxLines(Constants.TOTPVIEW_LISTITEM_MAXLINE)
            .margin({ top: $r('app.float.TOTPView_ListItem_Secret_margin') })
            .transition(TransitionEffect.OPACITY.animation({ duration: Constants.ANIMATION_DURING }))
        }
      }
      .layoutWeight(1)
      .margin({ right: $r('app.float.TOTPView_ListItem_Text_margin') })

      // 倒计时环：与验证码一体，仅「显示验证码」开启时展示
      if (this.showCode) {
        Stack({ alignContent: Alignment.Center }) {
          Progress({ value: this.remainValue, total: this.totalTime, type: ProgressType.Ring })
            .color(this.gradientColor)
            .style({ strokeWidth: $r('app.float.TOTPView_ListItem_Progress_strokeWidth'), shadow: false, enableScanEffect: false })
            .width($r('app.float.TOTPView_ListItem_Progress_size'))
            .height($r('app.float.TOTPView_ListItem_Progress_size'))

          Text(`${this.currentRemain}`)
            .fontSize($r('app.float.TOTPView_ListItem_Progress_fontsize'))
            .fontColor($r('app.color.brandPrimary'))
            .fontWeight(FontWeight.Medium)
        }
      }
    }
    .width(Constants.TOTPVIEW_LISTITEM_WIDTH)
    .borderRadius($r('app.float.BorderRadius'))
    .backgroundColor(Color.White)
    .padding($r('app.float.TOTPView_ListItem_padding'))
    .alignItems(VerticalAlign.Center)
    .onClick(() => {
      try {
        this.pathStack.pushPath({ name: 'AccountDetail', param: this.totpItem });
      } catch (e) {
        this.logger.error(Constants.DOMAIN, TAG, "pushPath failed: %{public}s", String(e));
        showErrorToast(this.getUIContext(), $r('app.string.AccountToast_error'), ErrorCode.PAGE_NAVIGATION_FAILED);
      }
    })
  }
}
