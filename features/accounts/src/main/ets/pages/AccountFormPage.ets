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
  DuplicateMatch,
  ErrorCode,
  ISecretItem,
  Logger,
  SecretStore,
  findSameAccount,
  getStringSafe,
  hideKeyboard,
  normalizeSecret,
  showErrorToast,
  showToastOptionsSafe
} from "utils";
import { AppButton, BackButton, WarningDialog } from "ui";
import { Constants } from "../common/Constants";
import { totpSummary } from "../common/TotpSummary";
import { AccountFormModel, SECRET_INPUT_MAX } from "../common/AccountFormModel";
import { AdvancedParams } from "../components/form/AdvancedParams";
import { FormField } from "../components/form/FormField";
import { IdentitySection } from "../components/form/IdentitySection";
import { ReadonlyField } from "../components/form/ReadonlyField";
import { RemarkField } from "../components/form/RemarkField";

const TAG: string = "AccountFormPage";

/**
 * 表单路由参数：添加与编辑共用本页。
 * mode=add 新建（source=manual 手填密钥 / source=scan 二维码带入），mode=edit 修改已有条目。
 * 编辑页只放开标题与备注；服务方与账号是身份事实，创建后一律只读，密钥与参数改了会与服务端不一致。
 * 标题选填，各场景统一可填，落库允许为空、显示层回落服务方名称。
 * 文案 key 沿用 ManualAdd_*，避免大批量资源改名。
 */
export interface AccountFormParam {
  mode: string;
  source: string;
  item?: ISecretItem;
}

/** 覆盖挂起参数：按旧密钥定位原条目，确认后整条替换 */
interface PendingOverwrite {
  oldSecret: string;
  next: ISecretItem;
}

@Builder
export function AccountFormBuilder(name: string, param: Object) {
  AccountFormPage({ param: param as AccountFormParam })
}

@Component
export struct AccountFormPage {
  @Consume("pathStack") pathStack: NavPathStack;
  param: AccountFormParam = { mode: "add", source: "manual" };
  /** 字段值与校验标记都收在 Model（见 common/AccountFormModel），本组件只做渲染与派发 */
  @State model: AccountFormModel = new AccountFormModel("add", "manual");
  private pendingOverwrite: PendingOverwrite | null = null;

  // 覆盖确认：命中同一账号且密钥不同时弹框，确认才整条替换；取消即丢弃挂起数据
  private overwriteDialog: CustomDialogController = new CustomDialogController({
    builder: WarningDialog({
      cancel: () => {
        this.pendingOverwrite = null;
      },
      confirm: () => {
        this.confirmOverwrite();
      },
      title: $r('app.string.AccountForm_overwriteTitle'),
      content: $r('app.string.AccountForm_overwriteContent'),
      tone: 'danger',
      confirmLabel: $r('app.string.DialogAction_overwrite'),
    }),
    customStyle: true,
    maskColor: $r('app.color.dialogMask'),
  });

  /** 统一提示出口：文案走资源，时长恒定，调用点一行 */
  private toast(message: Resource): void {
    showToastOptionsSafe(this.getUIContext(), {
      message: message,
      duration: 2000
    });
  }

  private context: Context = this.getUIContext().getHostContext() as Context;
  private logger: Logger = new Logger();
  private store: SecretStore = SecretStore.get(this.context);
  private digitUnit: string = "";
  private secondUnit: string = "";
  /** 表单滚动控制器：聚焦备注时自动滚到底缘，把最后的备注卡带进键盘上方可视区 */
  private scroller: Scroller = new Scroller();

  aboutToAppear(): void {
    this.digitUnit = getStringSafe(this.context, $r('app.string.ManualAdd_digitUnit'));
    this.secondUnit = getStringSafe(this.context, $r('app.string.ManualAdd_secondUnit'));

    this.model = new AccountFormModel(this.param.mode, this.param.source);
    this.model.loadOrigin(this.param.item);
  }

  private setEditing(editing: boolean): void {
    this.model.editing = editing;
  }

  /** 页眉标题：添加与编辑共用同一套标题样式，仅文案不同 */
  private formTitle(): Resource {
    return this.model.isEdit() ? $r('app.string.AccountForm_editTitle') : $r('app.string.ManualAdd_title');
  }

  /** 参数摘要：详情页与表单页共用同一格式，供预览/编辑态只读核对 */
  private paramsSummary(): string {
    return totpSummary(this.model.digit, this.model.timeStep, this.model.algorithm, this.digitUnit, this.secondUnit);
  }

  /** 统一退页出口：先收键盘再出栈，避免键盘残留到列表 */
  private popPage(): void {
    hideKeyboard(this.getUIContext());
    this.pathStack.pop();
  }

  /** 新建：先查唯一性——命中同一账号弹覆盖确认，证据不足或密钥被其他账号占用则拒绝；返回是否已落库 */
  private async saveNew(next: ISecretItem): Promise<boolean> {
    const all: ISecretItem[] = await this.store.list();
    if (all.length >= SecretStore.MaxItems) {
      this.toast($r('app.string.AccountForm_limitReached'));
      return false;
    }
    const dup: DuplicateMatch = findSameAccount(all, next);
    if (dup.ambiguous) {
      this.toast($r('app.string.AccountForm_ambiguous'));
      return false;
    }
    if (dup.item) {
      // 新密钥若被其他条目占用则拒绝，避免覆盖后出现重复密钥
      const dupSecret: string = normalizeSecret(dup.item.secret);
      const occupied: boolean = all.some((it: ISecretItem) =>
        normalizeSecret(it.secret) === normalizeSecret(next.secret) &&
        normalizeSecret(it.secret) !== dupSecret);
      if (occupied) {
        this.toast($r('app.string.AccountForm_secretUsed'));
        return false;
      }
      this.pendingOverwrite = { oldSecret: dup.item.secret, next: next };
      this.overwriteDialog.open();
      // 落库在覆盖确认回调内完成并自行退栈
      return false;
    }
    if (await this.store.exists(next.secret)) {
      this.toast($r('app.string.AccountForm_secretUsed'));
      return false;
    }
    await this.store.add(next);
    return true;
  }

  /** 覆盖确认后整条替换：密钥与参数换成新值，添加时间沿用原条目 */
  private async confirmOverwrite(): Promise<void> {
    const pending: PendingOverwrite | null = this.pendingOverwrite;
    this.pendingOverwrite = null;
    if (!pending) {
      return;
    }
    try {
      await this.store.update(pending.next, pending.oldSecret);
      this.popPage();
    } catch (e) {
      this.logger.error(Constants.DOMAIN, TAG, "overwrite failed: %{public}s", String(e));
      showErrorToast(this.getUIContext(), $r('app.string.Toast_programError'), ErrorCode.DATA_WRITE_FAILED);
    }
  }

  /** 编辑：撞上其他条目的账号信息则拦截，不提供覆盖（密钥与参数本就不动）；返回是否已落库 */
  private async saveEdit(next: ISecretItem): Promise<boolean> {
    const all: ISecretItem[] = await this.store.list();
    // add 拒绝重复密钥、覆盖前预检占用，密钥在库内唯一，用它排除自身
    const others: ISecretItem[] = all.filter((it: ISecretItem) =>
      normalizeSecret(it.secret) !== normalizeSecret(next.secret));
    const dup: DuplicateMatch = findSameAccount(others, next);
    if (dup.ambiguous) {
      this.toast($r('app.string.AccountForm_ambiguous'));
      return false;
    }
    if (dup.item) {
      this.toast($r('app.string.AccountForm_duplicate'));
      return false;
    }
    await this.store.update(next);
    return true;
  }

  private async onSave(): Promise<void> {
    if (this.model.saving) {
      return;
    }
    // 手动新建身份两字段必填，错误就地红字标在字段下（首错即视口顶部，无需滚动定位）；
    // 编辑与扫码添加身份只读，标题与备注可全空（显示回落服务方）
    if (!this.model.validateIdentity()) {
      return;
    }
    if (!this.model.isEdit()) {
      if (this.model.secret.length === 0) {
        this.toast($r('app.string.ManualAdd_secretRequired'));
        return;
      }
      if (this.model.secretInvalid) {
        // 格式错误红字已在密钥输入框下方，保存不再叠加同一级提示
        return;
      }
    }
    this.model.saving = true;
    try {
      let done: boolean = false;
      if (this.model.isEdit()) {
        const origin: ISecretItem | undefined = this.param.item;
        if (origin) {
          done = await this.saveEdit(this.model.buildEditedItem(origin));
        }
      } else {
        done = await this.saveNew(this.model.buildNewItem(this.param.item));
      }
      if (!done) {
        return;
      }
      // 落库成功即由仓库通知列表与详情刷新，本页直接退栈；覆盖流程在确认框回调内退栈
      this.popPage();
    } catch (e) {
      this.logger.error(Constants.DOMAIN, TAG, "save failed: %{public}s", String(e));
      const code: string = this.model.isEdit() ? ErrorCode.ACCOUNT_EDIT_FAILED : ErrorCode.DATA_WRITE_FAILED;
      showErrorToast(this.getUIContext(), $r('app.string.Toast_programError'), code);
    } finally {
      this.model.saving = false;
    }
  }

  @Styles
  cardStyle() {
    .width("100%")
    .padding(16)
    .borderRadius($r('app.float.BorderRadius'))
    .backgroundColor(Color.White)
  }

  @Builder
  NavTitle(title: Resource) {
    Row() {
      BackButton({ onBack: () => this.popPage() })

      Text(title)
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
      Stack({ alignContent: Alignment.Bottom }) {
        Scroll(this.scroller) {
          Column({ space: 18 }) {
            // 身份卡：手动添加为标题 + 服务方 + 账号输入；预览/编辑为品牌头 + 字段行
            Column() {
              IdentitySection({ model: this.model })
            }
            .cardStyle()

            // 密钥与高级参数各自成卡：仅手动新建时录入，编辑与扫码添加都不出现
            if (this.model.isManualCreate()) {
              // 密钥卡
              Column({ space: 16 }) {
                Column({ space: 6 }) {
                  FormField({
                    label: $r('app.string.ManualAdd_secret'),
                    placeholder: $r('app.string.ManualAdd_secretHint'),
                    value: this.model.secret,
                    required: true,
                    maxLength: SECRET_INPUT_MAX,
                    enterKey: EnterKeyType.Done,
                    onInputFocus: () => {
                      this.setEditing(true);
                    },
                    onInputBlur: () => {
                      this.setEditing(false);
                    },
                    onChange: (input: string) => {
                      this.model.onSecretInput(input);
                    }
                  })

                  if (this.model.secretInvalid) {
                    Text($r('app.string.ManualAdd_secretInvalid'))
                      .fontSize($r('app.float.fontCaption'))
                      .fontColor($r('app.color.warning'))
                      .width("100%")
                      .padding({ left: 2 })
                  }
                }
                .width("100%")
                .alignItems(HorizontalAlign.Start)
              }
              .cardStyle()

              // 高级参数独立成卡，展开态自包含在组件内
              Column({ space: 16 }) {
                AdvancedParams({
                  digit: this.model.digit,
                  timeStep: this.model.timeStep,
                  algorithm: this.model.algorithm,
                  digitUnit: this.digitUnit,
                  secondUnit: this.secondUnit,
                  onPickDigit: (value: number) => {
                    this.model.digit = value;
                  },
                  onPickPeriod: (value: number) => {
                    this.model.timeStep = value;
                  },
                  onPickAlgorithm: (value: string) => {
                    this.model.algorithm = value;
                  }
                })
              }
              .cardStyle()
            } else {
              // 预览/编辑的密钥与高级选项只读：卡片结构、标签样式与手动页完全一致，仅值不可改
              Column({ space: 16 }) {
                ReadonlyField({ label: $r('app.string.ManualAdd_secret'), value: this.param.item?.secret ?? "", multiLine: true })
              }
              .cardStyle()

              Column({ space: 16 }) {
                Row() {
                  Text($r('app.string.ManualAdd_advanced'))
                    .fontSize($r('app.float.fontEmphasis'))
                    .fontWeight(FontWeight.Medium)
                    .fontColor($r('app.color.primaryText'))

                  Blank()

                  Text(this.paramsSummary())
                    .fontSize($r('app.float.fontCaption'))
                    .fontColor($r('app.color.secondaryText'))
                }
                .width("100%")
                .height(52)
                .alignItems(VerticalAlign.Center)
              }
              .cardStyle()
            }

            // 备注：唯一可能很长的字段，独立成卡；到限与聚焦状态内聚在组件内
            Column() {
              RemarkField({
                value: this.model.remark,
                onChange: (input: string) => {
                  this.model.onRemarkInput(input);
                },
                onFocused: (focused: boolean) => {
                  this.setEditing(focused);
                  this.model.remarkFocused = focused;
                  if (focused) {
                    // 键盘弹出后框架不会自动滚动，滚到底缘让最后的备注卡整体进入键盘上方可视区
                    this.scroller.scrollEdge(Edge.Bottom);
                  }
                }
              })
            }
            .cardStyle()
          }
          .width("100%")
          // 编辑中保存栏已隐藏，底部 88 的预留让位，滚动到底缘时备注贴近键盘上方而非被推得过远
          .padding({ left: 16, right: 16, top: 16, bottom: this.model.editing ? 16 : 88 })
          .alignItems(HorizontalAlign.Center)
        }
        .width("100%")
        .height("100%")
        .scrollBar(BarState.Off)
        .align(Alignment.Top)
        // 键盘收缩窗口晚于 onFocus：备注聚焦时可视区变化再次滚到底缘补齐避让；其他字段不滚
        .onAreaChange((_old: Area, _new: Area) => {
          if (this.model.remarkFocused) {
            this.scroller.scrollEdge(Edge.Bottom);
          }
        })

        // 保存吸底：与详情页「复制」同规格，字段多少都不改位置；键盘弹出时让位，避免压住底部字段
        Row() {
          AppButton({
            label: $r('app.string.ManualAdd_save'),
            variant: 'primary',
            buttonSize: 'XL',
            usable: !this.model.saving,
            onTap: () => {
              this.onSave();
            }
          })
        }
        .width("100%")
        .visibility(this.model.editing ? Visibility.None : Visibility.Visible)
        // 左右 32 = 页面 16 + 卡片 16 的复合内边距，按钮与表单字段等宽对齐
        .padding({ left: 32, right: 32, top: 12, bottom: 16 })
        .linearGradient({ angle: 180, colors: [['#00F7F8FA', 0], ['#FFF7F8FA', 1]] })
      }
      .width("100%")
      .height("100%")
    }
    .title(this.NavTitle(this.formTitle()), {
        'backgroundColor': $r('app.color.brandPrimary'),
        'backgroundBlurStyle': BlurStyle.NONE
      })
    .hideBackButton(true)
    .backgroundColor($r('app.color.pageBackground'))
    .onBackPressed(() => {
      this.popPage();
      return true;
    })
  }
}
