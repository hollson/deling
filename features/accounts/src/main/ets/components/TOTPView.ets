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

import {
  applyCustomOrder,
  ErrorCode,
  ISecretItem,
  Logger,
  SecretStore,
  SettingsKeys,
  SettingsStore,
  showErrorToast,
  showToastSafe,
  sortItems
} from "utils"
import { BusinessError } from "@kit.BasicServicesKit";
import { Constants } from "../common/Constants";
import { TOTPItem } from "./TOTPItem";

const TAG: string = "TOTPView";

/** 验证码列表：只认 normal 条目，按条目 sort 字段排序，支持长按拖拽排序 */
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

  // 列表只认 normal 条目，按条目 sort 字段排序；旧版偏好顺序在首次加载时迁移进 sort
  private async reload(): Promise<void> {
    try {
      const all: ISecretItem[] = await this.store.list();
      const normals: ISecretItem[] = all.filter((item: ISecretItem) => item.type === "normal");
      await this.migrateLegacyOrder(normals);
      this.TOTPList = sortItems(normals);
      this.hasKey = this.TOTPList.length > 0;
    } catch (e) {
      showErrorToast(this.getUIContext(), $r('app.string.Toast_programError'), ErrorCode.DATA_READ_FAILED);
      this.logger.error(Constants.DOMAIN, TAG, "reload failed: %{public}s", String(e));
    }
  }

  // 一次性迁移：旧版把拖拽顺序存在偏好里，全部条目尚未编序且偏好有记录时才执行；
  // 迁移成功后条目已带 sort，此后自动跳过
  private async migrateLegacyOrder(normals: ISecretItem[]): Promise<void> {
    if (normals.length === 0 || normals.some((item: ISecretItem) => item.sort > 0)) {
      return;
    }
    const legacy: string[] = await this.settings.getStringArray(SettingsKeys.CUSTOM_ORDER);
    if (legacy.length === 0) {
      return;
    }
    await this.store.resort(applyCustomOrder(normals, legacy).map((item: ISecretItem) => item.secret));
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
          this.persistSort();
        }, {
          onLongPress: (_index: number) => {
            this.showDragHint();
          }
        })

        // 尾部数量给滑到底的用户一个确定感；两侧分割线延伸到边缘，搜索时显示的是命中数
        if (this.getFilteredList().length > 0) {
          ListItem() {
            Row() {
              Divider()
                .strokeWidth(1)
                .color($r('app.color.divider'))
                .layoutWeight(1)
              Text($r('app.string.AccountList_total', this.getFilteredList().length))
                .fontSize($r('app.float.fontCaption'))
                .fontColor($r('app.color.secondaryText'))
                .margin({ left: 12, right: 12 })
              Divider()
                .strokeWidth(1)
                .color($r('app.color.divider'))
                .layoutWeight(1)
            }
            .width('100%')
          }
        }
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

  // 拖拽结束按新顺序整表重编 sort 落库；仓库广播刷新后重排结果一致，界面无需再动
  private persistSort(): void {
    this.store.resort(this.TOTPList.map((item: ISecretItem) => item.secret)).catch((e: BusinessError) => {
      showErrorToast(this.getUIContext(), $r('app.string.Toast_programError'), ErrorCode.DATA_WRITE_FAILED);
      this.logger.error(Constants.DOMAIN, TAG, "persistSort: %{public}s, %{public}d", e.message, e.code)
    });
  }

  // 长按条目时提示排序操作
  private showDragHint(): void {
    showToastSafe(this.getUIContext(), $r('app.string.AccountToast_dragHint'));
  }

}
