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
  Base32,
  DuplicateMatch,
  ErrorCode,
  ISecretItem,
  Logger,
  SecretStore,
  findSameAccount,
  getStringSafe,
  hideKeyboard,
  normalizeSecret,
  sanitizeAccount,
  sanitizeName,
  sanitizeText,
  showErrorToast,
  showToastOptionsSafe
} from "utils";
import { AppButton, BackButton, WarningDialog } from "ui";
import { Constants } from "../common/Constants";
import { BRAND_LIST, BrandEntry, brandDisplayName, filterBrands, matchSite } from "../common/BrandLogo";
import { totpSummary } from "../common/TotpSummary";
import { BrandAvatar } from "../components/BrandAvatar";

const TAG: string = "AccountFormPage";
// 名称类可任意可见字符只限长度，账号是标识符禁空白；备注 200 可容纳 16 组恢复码
const NAME_MAX: number = 50;
const ACCOUNT_MAX: number = 128;
const REMARK_MAX: number = 200;
const SECRET_INPUT_MAX: number = 512;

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

/**
 * 表单输入行：只有值需要随状态变化，其余为构造时固定的常量。
 * 用 @Component + @Prop 而不是 <按值传参的 @Builder>：后者参数是值拷贝，状态变化不会重绘。
 */
/** 表单字段标签：同一套字号字色只写一份 */
@Component
struct FormLabel {
  label: ResourceStr = '';
  required: boolean = false;

  build() {
    Row() {
      Text(this.label)
        .fontSize($r('app.float.fontBody'))
        .fontColor($r('app.color.secondaryText'))

      if (this.required) {
        Text(' *')
          .fontSize($r('app.float.fontBody'))
          .fontColor($r('app.color.warning'))
      }
    }
    .width("100%")
    .alignItems(VerticalAlign.Center)
  }
}

/** 单行输入：字段标签 + 输入框，全站同一规格（高 44、圆角 12、填充底） */
@Component
struct FormField {
  label: ResourceStr = '';
  placeholder: ResourceStr = '';
  @Prop value: string = '';
  required: boolean = false;
  /** 字数上限：原生 maxLength 硬禁止额外输入，超限不进 onChange（-1 不限） */
  maxLength: number = -1;
  enterKey: EnterKeyType = EnterKeyType.Next;
  onChange: (input: string) => void = () => {
  };
  // 键盘弹出时页面要藏吸底栏，焦点进出由调用点透传
  onInputFocus: () => void = () => {
  };
  onInputBlur: () => void = () => {
  };

  build() {
    Column({ space: 8 }) {
      FormLabel({ label: this.label, required: this.required })

      TextInput({ text: this.value, placeholder: this.placeholder })
        .width("100%")
        .height(44)
        .padding({ left: 14, right: 14 })
        .fontSize($r('app.float.fontEmphasis'))
        .fontColor($r('app.color.primaryText'))
        .backgroundColor($r('app.color.fieldBackground'))
        .borderRadius($r('app.float.radiusInput'))
        .caretColor($r('app.color.brandPrimary'))
        .placeholderColor($r('app.color.placeholder'))
        .enterKeyType(this.enterKey)
        .maxLength(this.maxLength)
        .onChange((input: string) => {
          this.onChange(input);
        })
        .onFocus(() => {
          this.onInputFocus();
        })
        .onBlur(() => {
          this.onInputBlur();
        })
    }
    .width("100%")
    .alignItems(HorizontalAlign.Start)
  }
}

/** 分段单选：互斥参数的标准控件，滑块式切换，替代此前散落的小胶囊 */
@Component
struct FormOptionGroup {
  label: ResourceStr = '';
  options: string[] = [];
  @Prop current: string = '';
  onPick: (value: string) => void = () => {
  };

  build() {
    // 单行式：label 左、分段控件右，展开区高度减半；控件占 2/3 宽保证 SHA512 不挤压
    Row({ space: 12 }) {
      FormLabel({ label: this.label })
        .layoutWeight(1)

      Row() {
        ForEach(this.options, (option: string) => {
          Text(option)
            .fontSize($r('app.float.fontBody'))
            .fontWeight(option === this.current ? FontWeight.Medium : FontWeight.Regular)
            .fontColor(option === this.current ? Color.White : $r('app.color.secondaryText'))
            .textAlign(TextAlign.Center)
            .layoutWeight(1)
            .height(32)
            .borderRadius(8)
            .backgroundColor(option === this.current ? $r('app.color.brandPrimary') : Color.Transparent)
            .onClick(() => {
              this.onPick(option);
            })
        }, (option: string) => option)
      }
      .layoutWeight(2)
      .height(36)
      .padding(2)
      .borderRadius(10)
      .backgroundColor($r('app.color.fieldBackground'))
    }
    .width("100%")
    .alignItems(VerticalAlign.Center)
  }
}

@Builder
export function AccountFormBuilder(name: string, param: Object) {
  AccountFormPage({ param: param as AccountFormParam })
}

@Component
export struct AccountFormPage {
  @Consume("pathStack") pathStack: NavPathStack;
  param: AccountFormParam = { mode: "add", source: "manual" };

  /** 标题只是显示名：仅编辑页可改，新建落库留空、显示层回落服务方 */
  @State note: string = "";
  @State issuer: string = "";
  @State account: string = "";
  /** 输入框显示值：粘贴的 Base32 密钥原文 */
  @State secretText: string = "";
  @State secret: string = "";
  @State remark: string = "";
  @State digit: number = 6;
  @State timeStep: number = 30;
  @State algorithm: string = "SHA1";
  @State advancedOpen: boolean = false;
  @State candidates: BrandEntry[] = [];
  @State candidatesOpen: boolean = false;
  /** 服务方字段实测宽度，浮层按它出宽，避免按屏幕宽算越界 */
  @State issuerWidth: number = 0;
  @State secretError: string = "";
  @State issuerError: string = "";
  @State accountError: string = "";
  /** 字数到达上限：额外输入已被原生 maxLength 静默拦截；红字只在「该字段聚焦编辑」时出现，
   *  初始化回填触发的 onChange 不聚焦，不会在刚进页面时误报满额 */
  @State noteAtLimit: boolean = false;
  @State remarkAtLimit: boolean = false;
  @State noteFocused: boolean = false;
  @State saving: boolean = false;
  /** 任一输入框聚焦即视为编辑中：键盘弹出时藏吸底保存栏，避免压住底部字段 */
  @State editing: boolean = false;
  /** 仅备注聚焦才做滚到底缘的避让；顶部字段（标题等）无需也不应滚动，否则会被顶出视口 */
  @State remarkFocused: boolean = false;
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

  private pickBrand(entry: BrandEntry): void {
    this.issuer = brandDisplayName(entry);
    this.issuerError = "";
    this.candidates = [];
    this.candidatesOpen = false;
  }

  /** 边打边选：有命中共候选跟展开态一起变 */
  private syncCandidates(): void {
    this.candidates = filterBrands(this.issuer);
    this.candidatesOpen = this.candidates.length > 0;
  }

  /** 清空服务方：连同候选浮层一起收起，落回首字母头像 */
  private clearIssuer(): void {
    this.issuer = "";
    this.issuerError = "";
    this.candidates = [];
    this.candidatesOpen = false;
  }

  private toggleCandidates(): void {
    if (this.candidatesOpen) {
      this.candidatesOpen = false;
      return;
    }
    this.candidates = filterBrands(this.issuer);
    if (this.candidates.length === 0) {
      this.candidates = BRAND_LIST;
    }
    this.candidatesOpen = true;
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

    // 编辑与扫码添加都带原始条目：回填展示字段（服务方、账号、参数）与可改字段（标题、备注）
    const origin: ISecretItem | undefined = this.param.item;
    if (!origin) {
      return;
    }
    this.note = origin.note ?? "";
    this.issuer = origin.issuer ?? "";
    this.account = origin.account ?? "";
    this.remark = origin.remark ?? "";
    this.digit = origin.digit;
    this.timeStep = origin.timeStep;
    this.algorithm = origin.algorithm;
    // 扫码添加时密钥已由二维码给出，不再要求用户输入
    if (this.param.source !== "manual") {
      this.secret = origin.secret ?? "";
    }
  }

  private isEdit(): boolean {
    return this.param.mode === "edit";
  }

  /** 页眉标题：添加与编辑共用同一套标题样式，仅文案不同 */
  private formTitle(): Resource {
    return this.isEdit() ? $r('app.string.AccountForm_editTitle') : $r('app.string.ManualAdd_title');
  }

  /** 参数摘要：详情页与表单页共用同一格式，供预览/编辑态只读核对 */
  private paramsSummary(): string {
    return totpSummary(this.digit, this.timeStep, this.algorithm, this.digitUnit, this.secondUnit);
  }

  /** 手动来源新建时可填服务方与账号；之后与扫码来源一样只读，由二维码或创建时的输入决定 */
  private isManual(): boolean {
    return this.param.source === "manual";
  }

  /** 手动新建：唯一可填身份与密钥参数的场景，页面结构与保存校验都以此为准 */
  private isManualCreate(): boolean {
    return !this.isEdit() && this.isManual();
  }

  /** 统一退页出口：先收键盘再出栈，避免键盘残留到列表 */
  private popPage(): void {
    hideKeyboard(this.getUIContext());
    this.pathStack.pop();
  }

  /** 参数是否仍为 TOTP 默认组合 */
  private isDefaultParams(): boolean {
    return this.digit === 6 && this.timeStep === 30 && this.algorithm === "SHA1";
  }

  private resetParams(): void {
    this.digit = 6;
    this.timeStep = 30;
    this.algorithm = "SHA1";
  }

  private isBase32(value: string): boolean {
    try {
      Base32.decodeToBase32(value);
      return true;
    } catch (e) {
      return false;
    }
  }

  // 只收 Base32 密钥；otpauth 链接走粘贴链接入口，本页不再解析
  private onSecretChange(input: string): void {
    const value: string = sanitizeText(input, SECRET_INPUT_MAX).trim();
    this.secretError = "";
    if (value.length === 0) {
      this.secretText = "";
      this.secret = "";
      return;
    }
    this.secret = value;
    this.secretText = value;
    if (!this.isBase32(value)) {
      this.secretError = getStringSafe(this.context, $r('app.string.ManualAdd_secretInvalid'));
    }
  }

  /** 构造新建待落库条目：手动来源取输入值，扫码/粘贴来源取解析值；标题各来源统一选填 */
  private buildNewItem(): ISecretItem {
    const origin: ISecretItem | undefined = this.param.item;
    const manual: boolean = this.isManual();
    return {
      type: "normal",
      issuer: manual ? sanitizeName(this.issuer, NAME_MAX).trim() : (origin?.issuer ?? ""),
      account: manual ? sanitizeAccount(this.account, ACCOUNT_MAX) : (origin?.account ?? ""),
      // 标题只做显示名，落库允许为空、由显示层回落服务方；唯一性判定不依赖标题
      note: sanitizeText(this.note, NAME_MAX).trim(),
      secret: this.secret,
      digit: this.digit,
      timeStep: this.timeStep,
      algorithm: this.algorithm,
      raw: manual ? "" : (origin?.raw ?? ""),
      // 落库前清洗保底：输入态不截断，超限已被保存拦截拦下
      remark: sanitizeText(this.remark, REMARK_MAX, true),
      source: manual ? "manual" : "scan",
      // 新条目排序值由仓库 add 统一分配（追加末尾），此处占位
      sort: 0
    };
  }

  /** 编辑待落库条目：原条目仅换标题与备注，身份、密钥与参数一律保留原值 */
  private buildEditedItem(origin: ISecretItem): ISecretItem {
    return {
      type: origin.type,
      issuer: origin.issuer,
      account: origin.account,
      note: sanitizeText(this.note, NAME_MAX).trim(),
      secret: origin.secret,
      digit: origin.digit,
      timeStep: origin.timeStep,
      algorithm: origin.algorithm,
      raw: origin.raw,
      createdAt: origin.createdAt,
      remark: sanitizeText(this.remark, REMARK_MAX, true),
      source: origin.source,
      // 编辑不改排序，仓库 update 亦会强制沿用原值
      sort: origin.sort
    };
  }

  /** 新建：先查唯一性——命中同一账号弹覆盖确认，证据不足或密钥被其他账号占用则拒绝；返回是否已落库 */
  private async saveNew(next: ISecretItem): Promise<boolean> {
    const all: ISecretItem[] = await this.store.list();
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
    if (this.saving) {
      return;
    }
    // 手动新建身份两字段必填，错误就地红字标在字段下（首错即视口顶部，无需滚动定位）；
    // 编辑与扫码添加身份只读，标题与备注可全空（显示回落服务方）
    if (this.isManualCreate()) {
      this.issuerError = this.issuer.trim().length === 0
        ? getStringSafe(this.context, $r('app.string.ManualAdd_issuerRequired')) : "";
      this.accountError = this.account.trim().length === 0
        ? getStringSafe(this.context, $r('app.string.ManualAdd_accountRequired')) : "";
      if (this.issuerError.length > 0 || this.accountError.length > 0) {
        return;
      }
    }
    if (!this.isEdit()) {
      if (this.secret.length === 0) {
        this.toast($r('app.string.ManualAdd_secretRequired'));
        return;
      }
      if (this.secretError.length > 0) {
        // 格式错误红字已在密钥输入框下方，保存不再叠加同一级提示
        return;
      }
    }
    this.saving = true;
    try {
      let done: boolean = false;
      if (this.isEdit()) {
        const origin: ISecretItem | undefined = this.param.item;
        if (origin) {
          done = await this.saveEdit(this.buildEditedItem(origin));
        }
      } else {
        done = await this.saveNew(this.buildNewItem());
      }
      if (!done) {
        return;
      }
      // 落库成功即由仓库通知列表与详情刷新，本页直接退栈；覆盖流程在确认框回调内退栈
      this.popPage();
    } catch (e) {
      this.logger.error(Constants.DOMAIN, TAG, "save failed: %{public}s", String(e));
      const code: string = this.isEdit() ? ErrorCode.ACCOUNT_EDIT_FAILED : ErrorCode.DATA_WRITE_FAILED;
      showErrorToast(this.getUIContext(), $r('app.string.Toast_programError'), code);
    } finally {
      this.saving = false;
    }
  }

  @Styles
  cardStyle() {
    .width("100%")
    .padding(16)
    .borderRadius($r('app.float.BorderRadius'))
    .backgroundColor(Color.White)
  }

  // 候选浮层：非空输入时顶部一行清空，其余品牌滚动列表
  @Builder
  CandidatePopup() {
    Column() {
      if (this.issuer.length > 0) {
        Row() {
          Text($r('app.string.ManualAdd_issuerClear'))
            .fontSize($r('app.float.fontBody'))
            .fontColor($r('app.color.brandPrimary'))
        }
        .width("100%")
        .height(44)
        .justifyContent(FlexAlign.End)
        .padding({ right: 14 })
        .border({ width: { bottom: 0.5 }, color: $r('app.color.divider') })
        .onClick(() => {
          this.clearIssuer();
        })
      }

      Scroll() {
        Column() {
          ForEach(this.candidates, (entry: BrandEntry) => {
            Row() {
              BrandAvatar({ label: brandDisplayName(entry), avatarSize: 24 })

              Text(brandDisplayName(entry))
                .fontSize($r('app.float.fontEmphasis'))
                .fontColor($r('app.color.primaryText'))
                .margin({ left: 10 })
            }
            .width("100%")
            .height(52)
            .padding({ left: 14, right: 14 })
            .border({ width: { bottom: 0.5 }, color: $r('app.color.divider') })
            .onClick(() => {
              this.pickBrand(entry);
            })
          }, (entry: BrandEntry) => entry.resource)
        }
        .width("100%")
      }
      .width("100%")
      // 高度随候选条数自适应，只留约六成屏高的安全上限，超出才滚动
      .constraintSize({ maxHeight: 460 })
      .scrollBar(BarState.Off)
      .align(Alignment.Top)
    }
    .width("100%")
  }

  // 下拉 + 输入：点箭头看品牌全量，输入即过滤，选中归正为标准名，未命中仍可自由输入
  @Builder
  IssuerField() {
    Column({ space: 8 }) {
      FormLabel({ label: $r('app.string.ManualAdd_issuer'), required: true })

      Stack({ alignContent: Alignment.End }) {
        TextInput({ text: this.issuer, placeholder: $r('app.string.ManualAdd_issuerHint') })
          .width("100%")
          .height(44)
          .padding({ left: 14, right: 44 })
          .maxLength(NAME_MAX)
          .fontSize($r('app.float.fontEmphasis'))
          .fontColor($r('app.color.primaryText'))
          .backgroundColor($r('app.color.fieldBackground'))
          .borderRadius($r('app.float.radiusInput'))
          .caretColor($r('app.color.brandPrimary'))
          .placeholderColor($r('app.color.placeholder'))
          .enterKeyType(EnterKeyType.Next)
          .onFocus(() => {
            this.editing = true;
          })
          .onBlur(() => {
            this.editing = false;
          })
          .onChange((input: string) => {
            this.issuer = sanitizeName(input, NAME_MAX);
            this.issuerError = "";
            this.syncCandidates();
          })

        // 下拉指示：chevron_down 原生朝下，展开翻 180°；次级色保证可发现，热区撑到 44 高
        SymbolGlyph($r('sys.symbol.chevron_down'))
          .fontSize(18)
          .fontColor([$r('app.color.secondaryText')])
          .rotate({ angle: this.candidatesOpen ? 180 : 0 })
          .padding({ left: 12, right: 14 })
          .height(44)
          .onClick(() => {
            this.toggleCandidates();
          })
      }
      .width("100%")
      .onAreaChange((_old: Area, area: Area) => {
        this.issuerWidth = Number(area.width);
      })
      // 浮层覆盖在字段下方，宽度取实测字段宽，不推挤下面的账号与密钥
      .bindPopup(this.candidatesOpen, {
        builder: this.CandidatePopup,
        placement: Placement.Bottom,
        popupColor: Color.White,
        enableArrow: false,
        radius: 12,
        width: this.issuerWidth,
        onStateChange: (event) => {
          if (!event.isVisible) {
            this.candidatesOpen = false;
          }
        }
      })

      if (this.issuerError.length > 0) {
        Text(this.issuerError)
          .fontSize($r('app.float.fontCaption'))
          .fontColor($r('app.color.warning'))
          .width("100%")
          .padding({ left: 2 })
      }
    }
    .width("100%")
    .alignItems(HorizontalAlign.Start)
  }

  // 预览/编辑态身份卡：品牌头沿用详情页规格（56 头像 + 17 Medium），标题复用手动页同款输入，
  // 账号与网址为只读字段盒，规格与 FormField 完全一致——仅解析内容由可写变只读，布局不变
  @Builder
  PreviewIdentity() {
    Row() {
      // 与详情页同源的品牌图：按服务方匹配，服务方为空时退回账号首字母头像
      BrandAvatar({ label: this.identityLabel(), avatarSize: 56 })

      Text(this.issuer.length > 0 ? this.issuer : "—")
        .fontSize($r('app.float.fontTitle'))
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.primaryText'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
        .margin({ left: 12 })
    }
    .width("100%")
    .alignItems(VerticalAlign.Center)

    this.NoteField()

    this.ReadonlyField($r('app.string.ManualAdd_account'), this.account, false)

    // 官网只从品牌表取，匹配不到就不显示，与详情页同一规则，避免猜错域名
    if (matchSite(this.identityLabel()).length > 0) {
      this.ReadonlyField($r('app.string.AccountDetail_site'), matchSite(this.identityLabel()), false)
    }
  }

  /** 只读字段：与 FormField 同标签规格，但值不带填充底——与可输入的圆角盒一眼区分，密钥等多行值自动撑高 */
  @Builder
  ReadonlyField(label: Resource, value: string, multiLine: boolean) {
    Column({ space: 8 }) {
      Text(label)
        .fontSize($r('app.float.fontBody'))
        .fontColor($r('app.color.secondaryText'))

      Row() {
        Text(value.length > 0 ? value : "—")
          .fontSize($r('app.float.fontEmphasis'))
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.primaryText'))
          .maxLines(multiLine ? 4 : 1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
      }
      .width("100%")
      // 多行用 'auto'（API 12+ 自适应内容）替代 undefined，语义相同且类型合法
      .height(multiLine ? 'auto' : 44)
      .constraintSize({ minHeight: 44 })
      .padding({ left: 2, right: 2 })
      .alignItems(multiLine ? VerticalAlign.Top : VerticalAlign.Center)
    }
    .width("100%")
    .alignItems(HorizontalAlign.Start)
  }

  /** 只读身份的头像标签：优先按服务方匹配品牌图 */
  private identityLabel(): string {
    return this.issuer.length > 0 ? this.issuer : this.account;
  }

  /** 手动录入的标题输入（选填）：原生 maxLength 禁止超 50 字，到达上限亮红字提示 */
  @Builder
  NoteField() {
    Column({ space: 6 }) {
      FormField({
        label: $r('app.string.ManualAdd_note'),
        placeholder: $r('app.string.ManualAdd_noteHint'),
        value: this.note,
        maxLength: NAME_MAX,
        onInputFocus: () => {
          this.editing = true;
          this.noteFocused = true;
        },
        onInputBlur: () => {
          this.editing = false;
          this.noteFocused = false;
        },
        onChange: (input: string) => {
          this.note = input;
          this.noteAtLimit = input.length >= NAME_MAX;
        }
      })

      if (this.noteAtLimit && this.noteFocused) {
        Text($r('app.string.ManualAdd_noteMax'))
          .fontSize($r('app.float.fontCaption'))
          .fontColor($r('app.color.warning'))
          .width("100%")
          .padding({ left: 2 })
      }
    }
    .width("100%")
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
            Column({ space: 16 }) {
              if (this.isManualCreate()) {
                // 标题与其他字段同一层级选填，不设内部分割线
                this.NoteField()

                this.IssuerField()

                Column({ space: 6 }) {
                  FormField({
                    label: $r('app.string.ManualAdd_account'),
                    placeholder: $r('app.string.ManualAdd_accountHint'),
                    value: this.account,
                    required: true,
                    maxLength: ACCOUNT_MAX,
                    enterKey: EnterKeyType.Done,
                    onInputFocus: () => {
                      this.editing = true;
                    },
                    onInputBlur: () => {
                      this.editing = false;
                    },
                    onChange: (input: string) => {
                      this.account = sanitizeAccount(input, ACCOUNT_MAX);
                      this.accountError = "";
                    }
                  })

                  if (this.accountError.length > 0) {
                    Text(this.accountError)
                      .fontSize($r('app.float.fontCaption'))
                      .fontColor($r('app.color.warning'))
                      .width("100%")
                      .padding({ left: 2 })
                  }
                }
                .width("100%")
              } else {
                // 预览态（编辑与扫码/粘贴来源同构）：品牌头 + 发行方，标题可改，解析数据只读
                this.PreviewIdentity()
              }
            }
            .cardStyle()

            // 密钥与高级参数各自成卡：仅手动新建时录入，编辑与扫码添加都不出现
            if (this.isManualCreate()) {
              // 密钥卡
              Column({ space: 16 }) {
                Column({ space: 6 }) {
                  FormField({
                    label: $r('app.string.ManualAdd_secret'),
                    placeholder: $r('app.string.ManualAdd_secretHint'),
                    value: this.secretText,
                    required: true,
                    maxLength: SECRET_INPUT_MAX,
                    enterKey: EnterKeyType.Done,
                    onInputFocus: () => {
                      this.editing = true;
                    },
                    onInputBlur: () => {
                      this.editing = false;
                    },
                    onChange: (input: string) => {
                      this.onSecretChange(input);
                    }
                  })

                  if (this.secretError.length > 0) {
                    Text(this.secretError)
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

              // 高级参数独立成卡：低频但改错会让验证码失效，摘要常显、展开带过渡
              Column({ space: 16 }) {
                Row() {
                  Text($r('app.string.ManualAdd_advanced'))
                    .fontSize($r('app.float.fontEmphasis'))
                    .fontWeight(FontWeight.Medium)
                    .fontColor($r('app.color.primaryText'))

                  Blank()

                  // 改成非默认组合后摘要转主色，收起状态也看得出改过
                  Text(`${this.digit} ${this.digitUnit} · ${this.timeStep} ${this.secondUnit} · ${this.algorithm}`)
                    .fontSize($r('app.float.fontCaption'))
                    .fontColor(this.isDefaultParams() ? $r('app.color.secondaryText') : $r('app.color.brandPrimary'))

                  SymbolGlyph($r('sys.symbol.chevron_down'))
                    .fontSize(18)
                    .fontColor([$r('app.color.secondaryText')])
                    .rotate({ angle: this.advancedOpen ? 180 : 0 })
                    .margin({ left: 8 })
                }
                .width("100%")
                .height(52)
                .alignItems(VerticalAlign.Center)
                .onClick(() => {
                  this.getUIContext().animateTo({ duration: 180, curve: Curve.EaseInOut }, () => {
                    this.advancedOpen = !this.advancedOpen;
                  });
                })

                // 展开后收进浅底面板：顶部一行左侧交代协议、右侧露出「恢复默认」（仅非默认组合出现）
                if (this.advancedOpen) {
                  Column({ space: 14 }) {
                    Row({ space: 12 }) {
                      Text($r('app.string.ManualAdd_protoNote'))
                        .fontSize($r('app.float.fontCaption'))
                        .fontColor($r('app.color.secondaryText'))
                        .layoutWeight(1)

                      if (!this.isDefaultParams()) {
                        Text($r('app.string.ManualAdd_resetParams'))
                          .fontSize($r('app.float.fontLabel'))
                          .fontColor($r('app.color.brandPrimary'))
                          .onClick(() => {
                            this.resetParams();
                          })
                      }
                    }
                    .width("100%")
                    .alignItems(VerticalAlign.Center)

                    FormOptionGroup({
                      label: $r('app.string.ManualAdd_digits'),
                      options: ['6', '8'],
                      current: `${this.digit}`,
                      onPick: (value: string) => {
                        this.digit = Number(value);
                      }
                    })

                    FormOptionGroup({
                      label: $r('app.string.ManualAdd_period'),
                      options: ['30', '60'],
                      current: `${this.timeStep}`,
                      onPick: (value: string) => {
                        this.timeStep = Number(value);
                      }
                    })

                    FormOptionGroup({
                      label: $r('app.string.ManualAdd_algorithm'),
                      options: ['SHA1', 'SHA256', 'SHA512'],
                      current: this.algorithm,
                      onPick: (value: string) => {
                        this.algorithm = value;
                      }
                    })
                  }
                  .width("100%")
                  .padding(16)
                  .borderRadius($r('app.float.radiusInput'))
                  .backgroundColor($r('app.color.pageBackground'))
                  .alignItems(HorizontalAlign.Start)
                  .transition(TransitionEffect.OPACITY.animation({ duration: 180, curve: Curve.EaseInOut }))
                }
              }
              .cardStyle()
            } else {
              // 预览/编辑的密钥与高级选项只读：卡片结构、标签样式与手动页完全一致，仅值不可改
              Column({ space: 16 }) {
                this.ReadonlyField($r('app.string.ManualAdd_secret'), this.param.item?.secret ?? "", true)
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

            // 备注
            Column({ space: 8 }) {
              FormLabel({ label: $r('app.string.ManualAdd_remark') })

              TextArea({ text: this.remark, placeholder: $r('app.string.ManualAdd_remarkHint') })
                .width("100%")
                .height(96)
                .padding(12)
                .maxLength(REMARK_MAX)
                .fontSize($r('app.float.fontEmphasis'))
                .fontColor($r('app.color.primaryText'))
                .backgroundColor($r('app.color.fieldBackground'))
                .borderRadius($r('app.float.radiusInput'))
                .caretColor($r('app.color.brandPrimary'))
                .placeholderColor($r('app.color.placeholder'))
                .onChange((input: string) => {
                  this.remark = input;
                  this.remarkAtLimit = input.length >= REMARK_MAX;
                })
                .onFocus(() => {
                  this.editing = true;
                  this.remarkFocused = true;
                  // 键盘弹出后框架不会自动滚动，滚到底缘让最后的备注卡整体进入键盘上方可视区
                  this.scroller.scrollEdge(Edge.Bottom);
                })
                .onBlur(() => {
                  this.editing = false;
                  this.remarkFocused = false;
                })

              // 到达上限亮红字（额外输入已被原生 maxLength 静默拦截），仅聚焦编辑时出现；提示与计数同行
              Row() {
                if (this.remarkAtLimit && this.remarkFocused) {
                  Text($r('app.string.ManualAdd_remarkMax'))
                    .fontSize($r('app.float.fontCaption'))
                    .fontColor($r('app.color.warning'))
                }

                Blank()

                Text(`${this.remark.length}/${REMARK_MAX}`)
                  .fontSize($r('app.float.fontCaption'))
                  .fontColor(this.remarkAtLimit && this.remarkFocused
                    ? $r('app.color.warning') : $r('app.color.secondaryText'))
              }
              .width("100%")
              .alignItems(VerticalAlign.Center)
            }
            .cardStyle()
          }
          .width("100%")
          // 编辑中保存栏已隐藏，底部 88 的预留让位，滚动到底缘时备注贴近键盘上方而非被推得过远
          .padding({ left: 16, right: 16, top: 16, bottom: this.editing ? 16 : 88 })
          .alignItems(HorizontalAlign.Center)
        }
        .width("100%")
        .height("100%")
        .scrollBar(BarState.Off)
        .align(Alignment.Top)
        // 键盘收缩窗口晚于 onFocus：备注聚焦时可视区变化再次滚到底缘补齐避让；其他字段不滚
        .onAreaChange((_old: Area, _new: Area) => {
          if (this.remarkFocused) {
            this.scroller.scrollEdge(Edge.Bottom);
          }
        })

        // 保存吸底：与详情页「复制」同规格，字段多少都不改位置；键盘弹出时让位，避免压住底部字段
        Row() {
          AppButton({
            label: $r('app.string.ManualAdd_save'),
            variant: 'primary',
            buttonSize: 'XL',
            usable: !this.saving,
            onTap: () => {
              this.onSave();
            }
          })
        }
        .width("100%")
        .visibility(this.editing ? Visibility.None : Visibility.Visible)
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
