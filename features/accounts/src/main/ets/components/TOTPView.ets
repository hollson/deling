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

import {
  buildDisplayName,
  ErrorCode,
  ISecretItem,
  Logger,
  SecretStore,
  SettingsKeys,
  SettingsStore,
  showErrorToast,
  showToastSafe
} from "utils"
import { GenerateTOTP, GetTOTPTimeInfo, GetTOTPRemainFloat } from "totp"
import { BusinessError } from "@kit.BasicServicesKit";
import { Constants } from "../common/Constants";
import { hilog } from "@kit.PerformanceAnalysisKit";
import { BrandAvatar } from "./BrandAvatar";
import { extractIssuer } from "../common/BrandLogo";
import { ringGradient, ringTextColor } from "../common/TotpRing";

const TAG: string = "TOTPView";

@Component
export struct TOTPView {
  @LocalStorageLink("hasKey") hasKey: boolean = false;
  @LocalStorageLink("dataVersion") @Watch("onDataChanged") dataVersion: number = 0;
  @Link pathStack: NavPathStack;
  @Prop keyword: string = "";
  @State TOTPList: Array<ISecretItem> = [];
  @LocalStorageLink("hideCode") hideCode: boolean = false;

  private context: Context = this.getUIContext().getHostContext() as Context;
  private logger: Logger = new Logger();
  private store: SecretStore = SecretStore.get(this.context);
  private settings: SettingsStore = SettingsStore.get(this.context);

  async aboutToAppear(): Promise<void> {
    this.hideCode = await this.settings.getBool(SettingsKeys.HIDE_CODE, true);
    await this.reload();
  }

  // 仓库变更由首页统一递增 dataVersion 广播到此，不再各页自己订阅
  onDataChanged(): void {
    this.reload();
  }

  // 列表只认 normal 条目，并按用户手动拖拽顺序恢复；顺序表中缺失的新增/导入账号追加末尾
  private async reload(): Promise<void> {
    try {
      const all: ISecretItem[] = await this.store.list();
      const normals: ISecretItem[] = all.filter((item: ISecretItem) => item.type === "normal");
      const customOrder: string[] = await this.settings.getStringArray(SettingsKeys.CUSTOM_ORDER);
      this.TOTPList = this.applyOrder(normals, customOrder);
      this.hasKey = this.TOTPList.length > 0;
    } catch (e) {
      showErrorToast(this.getUIContext(), $r('app.string.Toast_programError'), ErrorCode.DATA_READ_FAILED);
      this.logger.error(Constants.DOMAIN, TAG, "reload failed: %{public}s", String(e));
    }
  }

  private applyOrder(items: ISecretItem[], customOrder: string[]): ISecretItem[] {
    if (customOrder.length === 0) {
      return items;
    }
    const remaining: ISecretItem[] = items.slice();
    const ordered: ISecretItem[] = [];
    customOrder.forEach((secret: string) => {
      const index: number = remaining.findIndex((it: ISecretItem) => it.secret === secret);
      if (index !== -1) {
        ordered.push(remaining.splice(index, 1)[0]);
      }
    });
    return ordered.concat(remaining);
  }

  // 标题、发行方、账号、备注任一模糊命中即可，保持用户自定义顺序不做相关度重排
  private getFilteredList(): ISecretItem[] {
    const keyword: string = this.keyword.trim().toLowerCase();
    return keyword === ""
      ? this.TOTPList
      : this.TOTPList.filter((item: ISecretItem) =>
        `${item.note}\n${item.issuer}\n${item.account}\n${item.remark}`.toLowerCase().includes(keyword));
  }

  // ForEach 仅在 key 变化时重建条目：列表上会变的字段必须并入 key，否则编辑后仍显示旧值。
  // 位数/周期/算法影响验证码生成，覆盖保存会只改参数不改密钥，漏掉它们会导致更新后仍显示旧值
  private itemKey(item: ISecretItem): string {
    return `${item.secret}|${item.note}|${item.issuer}|${item.account}|${item.digit}|${item.timeStep}|${item.algorithm}|${item.remark ?? ''}`;
  }

  build() {
    Column() {
      List({ space: Constants.TOTPVIEW_LIST_SPACE }) {
        ForEach(this.getFilteredList(), (item: ISecretItem) => {
          ListItem() {
            TOTPItem({ totpItem: item, hideCode: this.hideCode, pathStack: this.pathStack })
          }
        }, (item: ISecretItem) => this.itemKey(item))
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
    const order: string[] = this.TOTPList.map((it: ISecretItem) => it.secret);
    this.settings.putStringArray(SettingsKeys.CUSTOM_ORDER, order).catch((e: BusinessError) => {
      showErrorToast(this.getUIContext(), $r('app.string.Toast_programError'), ErrorCode.PREFERENCE_WRITE_FAILED);
      this.logger.error(Constants.DOMAIN, TAG, "saveCustomOrder: %{public}s, %{public}d", e.message, e.code)
    });
  }

  // 长按条目时提示排序操作
  private showDragHint(): void {
    showToastSafe(this.getUIContext(), $r('app.string.AccountToast_dragHint'));
  }

}

@Component
struct TOTPItem {
  @Link pathStack: NavPathStack;
  @Prop totpItem: ISecretItem;
  @Prop hideCode: boolean = false;
  @State code: string = '';
  @State totalTime: number = this.totpItem.timeStep;
  @State currentRemain: number = GetTOTPTimeInfo(this.totpItem.timeStep);
  @State remainValue: number = GetTOTPRemainFloat(this.totpItem.timeStep);

  private timerId: number = -1;
  private logger: Logger = new Logger();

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
      showErrorToast(this.getUIContext(), $r('app.string.Toast_programError'), ErrorCode.TOTP_GENERATE_FAILED);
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
        showErrorToast(this.getUIContext(), $r('app.string.Toast_programError'), ErrorCode.TOTP_REFRESH_FAILED);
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
          Text(this.totpItem.account)
            .width('100%')
            .fontSize($r('app.float.fontLabel'))
            .fontColor($r('app.color.secondaryText'))
            .textAlign(TextAlign.Start)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .maxLines(Constants.TOTPVIEW_LISTITEM_MAXLINE)
            .margin({ top: 2 })
        }

        // 验证码行：仅「隐藏验证码」关闭时展示
        if (!this.hideCode) {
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

      // 倒计时环：与验证码一体，仅「隐藏验证码」关闭时展示
      if (!this.hideCode) {
        Stack({ alignContent: Alignment.Center }) {
          Progress({ value: this.remainValue, total: this.totalTime, type: ProgressType.Ring })
            .color(ringGradient(this.currentRemain))
            .style({ strokeWidth: $r('app.float.TOTPView_ListItem_Progress_strokeWidth'), shadow: false, enableScanEffect: false })
            .width($r('app.float.TOTPView_ListItem_Progress_size'))
            .height($r('app.float.TOTPView_ListItem_Progress_size'))

          Text(`${this.currentRemain}`)
            .fontSize($r('app.float.TOTPView_ListItem_Progress_fontsize'))
            .fontColor(ringTextColor(this.currentRemain))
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
        showErrorToast(this.getUIContext(), $r('app.string.Toast_programError'), ErrorCode.PAGE_NAVIGATION_FAILED);
      }
    })
  }
}
