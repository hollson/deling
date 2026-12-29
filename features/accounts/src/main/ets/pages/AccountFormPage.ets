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
  Base32,
  ErrorCode,
  ISecretItem,
  Logger,
  SecretStore,
  getStringSafe,
  hideKeyboard,
  parseOtpAuth,
  sanitizeAccount,
  sanitizeName,
  sanitizeText,
  showErrorToast,
  showToastOptionsSafe
} from "utils";
import { AppButton, BackButton } from "ui";
import { Constants } from "../common/Constants";
import { BRAND_LIST, BrandEntry, brandDisplayName, filterBrands } from "../common/BrandLogo";
import { BrandAvatar } from "../components/BrandAvatar";

const TAG: string = "AccountFormPage";
// 名称类可任意可见字符只限长度，账号是标识符禁空白；备注 200 可容纳 16 组恢复码
const NAME_MAX: number = 40;
const ACCOUNT_MAX: number = 128;
const REMARK_MAX: number = 200;
const SECRET_INPUT_MAX: number = 512;

/**
 * 表单路由参数：添加与编辑共用本页。
 * mode=add 新建（source=manual 手填密钥 / source=scan 二维码带入），mode=edit 修改已有条目。
 * 文案 key 沿用 ManualAdd_*，避免大批量资源改名。
 */
export interface AccountFormParam {
  mode: string;
  source: string;
  item?: ISecretItem;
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
        .fontSize($r('app.float.fontCaption'))
        .fontColor($r('app.color.secondaryText'))

      if (this.required) {
        Text(' *')
          .fontSize($r('app.float.fontCaption'))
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
  enterKey: EnterKeyType = EnterKeyType.Next;
  onChange: (input: string) => void = () => {
  };

  build() {
    Column({ space: 8 }) {
      FormLabel({ label: this.label, required: this.required })

      TextInput({ text: this.value, placeholder: this.placeholder })
        .width("100%")
        .height(44)
        .padding({ left: 14, right: 14 })
        .fontSize($r('app.float.fontBody'))
        .fontColor($r('app.color.primaryText'))
        .backgroundColor($r('app.color.fieldBackground'))
        .borderRadius($r('app.float.radiusInput'))
        .caretColor($r('app.color.brandPrimary'))
        .placeholderColor($r('app.color.placeholder'))
        .enterKeyType(this.enterKey)
        .onChange((input: string) => {
          this.onChange(input);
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
    Column({ space: 10 }) {
      FormLabel({ label: this.label })

      Row() {
        ForEach(this.options, (option: string) => {
          Text(option)
            .fontSize($r('app.float.fontBody'))
            .fontWeight(option === this.current ? FontWeight.Medium : FontWeight.Regular)
            .fontColor(option === this.current ? Color.White : $r('app.color.secondaryText'))
            .textAlign(TextAlign.Center)
            .layoutWeight(1)
            .height(36)
            .borderRadius(8)
            .backgroundColor(option === this.current ? $r('app.color.brandPrimary') : Color.Transparent)
            .onClick(() => {
              this.onPick(option);
            })
        }, (option: string) => option)
      }
      .width("100%")
      .height(40)
      .padding(2)
      .borderRadius(10)
      .backgroundColor($r('app.color.fieldBackground'))
    }
    .width("100%")
    .alignItems(HorizontalAlign.Start)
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

  @State note: string = "";
  @State issuer: string = "";
  @State account: string = "";
  /** 输入框显示值：粘贴 otpauth 链接后回填成纯密钥 */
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
  @State saving: boolean = false;

  private pickBrand(entry: BrandEntry): void {
    this.issuer = brandDisplayName(entry);
    this.candidates = [];
    this.candidatesOpen = false;
  }

  /** 边打边选：有命中共候选跟展开态一起变 */
  private syncCandidates(): void {
    this.candidates = filterBrands(this.issuer);
    this.candidatesOpen = this.candidates.length > 0;
  }

  /** 箭头：没命中或没输入时展开品牌全量前 8 个，再点收起 */
  private clearIssuer(): void {
    this.issuer = "";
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

  aboutToAppear(): void {
    this.digitUnit = getStringSafe(this.context, $r('app.string.ManualAdd_digitUnit'));
    this.secondUnit = getStringSafe(this.context, $r('app.string.ManualAdd_secondUnit'));

    // 编辑与扫码添加都带原始条目：回填可改字段，密钥与参数保持不变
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

  /** 手动来源可改服务方与账号；扫码来源这两项由二维码决定 */
  private isManual(): boolean {
    return this.param.source === "manual";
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

  // 粘贴 otpauth 链接时一次带出服务方、账号与全部参数，输入框回填成纯密钥
  private onSecretChange(input: string): void {
    const value: string = sanitizeText(input, SECRET_INPUT_MAX).trim();
    this.secretError = "";
    if (value.length === 0) {
      this.secretText = "";
      this.secret = "";
      return;
    }
    if (value.startsWith("otpauth://")) {
      const parsed = parseOtpAuth(value);
      if (parsed.secret.length === 0) {
        this.secret = "";
        this.secretError = getStringSafe(this.context, $r('app.string.ManualAdd_secretInvalid'));
        return;
      }
      this.secret = parsed.secret;
      this.secretText = parsed.secret;
      this.issuer = sanitizeName(parsed.issuer, NAME_MAX);
      this.account = sanitizeAccount(parsed.account, ACCOUNT_MAX);
      this.digit = parsed.digit;
      this.timeStep = parsed.timeStep;
      this.algorithm = parsed.algorithm;
      return;
    }
    this.secret = value;
    this.secretText = value;
    if (!this.isBase32(value)) {
      this.secretError = getStringSafe(this.context, $r('app.string.ManualAdd_secretInvalid'));
    }
  }

  /** 新建：密钥必填且不重复；扫码来源的密钥与参数取自二维码 */
  private async createNew(): Promise<boolean> {
    if (this.secret.length === 0 || this.secretError.length > 0) {
      showToastOptionsSafe(this.getUIContext(), {
        message: $r('app.string.ManualAdd_secretInvalid'),
        duration: 2000
      });
      return false;
    }
    if (await this.store.exists(this.secret)) {
      this.secretError = getStringSafe(this.context, $r('app.string.ManualAdd_secretExists'));
      return false;
    }
    const manual: boolean = this.isManual();
    const origin: ISecretItem | undefined = this.param.item;
    await this.store.add({
      type: "normal",
      issuer: manual ? sanitizeName(this.issuer, NAME_MAX).trim() : (origin?.issuer ?? ""),
      account: manual ? sanitizeAccount(this.account, ACCOUNT_MAX) : (origin?.account ?? ""),
      note: this.note.trim(),
      secret: this.secret,
      digit: this.digit,
      timeStep: this.timeStep,
      algorithm: this.algorithm,
      raw: manual ? "" : (origin?.raw ?? ""),
      remark: this.remark,
      source: manual ? "manual" : "scan"
    });
    return true;
  }

  /** 编辑：只改标题/备注，手动来源再放开服务方与账号；密钥与参数改了会与服务端绑定不一致 */
  private async updateExisting(): Promise<boolean> {
    const origin: ISecretItem | undefined = this.param.item;
    if (!origin) {
      return false;
    }
    const manual: boolean = this.isManual();
    const next: ISecretItem = {
      type: origin.type,
      issuer: manual ? sanitizeName(this.issuer, NAME_MAX).trim() : origin.issuer,
      account: manual ? sanitizeAccount(this.account, ACCOUNT_MAX) : origin.account,
      note: this.note.trim(),
      secret: origin.secret,
      digit: origin.digit,
      timeStep: origin.timeStep,
      algorithm: origin.algorithm,
      raw: origin.raw,
      createdAt: origin.createdAt,
      remark: this.remark,
      source: origin.source
    };
    await this.store.update(next);
    return true;
  }

  private async onSave(): Promise<void> {
    if (this.saving) {
      return;
    }
    // 标题、服务方、账号全空才拦；扫码来源服务方与账号本就非空
    if (this.note.trim().length === 0 && this.issuer.trim().length === 0 && this.account.trim().length === 0) {
      showToastOptionsSafe(this.getUIContext(), {
        message: $r('app.string.ManualAdd_noteRequired'),
        duration: 2000
      });
      return;
    }
    this.saving = true;
    try {
      const done: boolean = this.isEdit() ? await this.updateExisting() : await this.createNew();
      if (!done) {
        return;
      }
      // 落库成功即由仓库通知列表与详情刷新，本页直接退栈
      this.popPage();
    } catch (e) {
      this.logger.error(Constants.DOMAIN, TAG, "save failed: %{public}s", String(e));
      const code: string = this.isEdit() ? ErrorCode.ACCOUNT_EDIT_FAILED : ErrorCode.DATA_WRITE_FAILED;
      showErrorToast(this.getUIContext(), $r('app.string.AccountToast_error'), code);
    } finally {
      this.saving = false;
    }
  }

  @Styles
  cardStyle() {
    .width("100%")
    .padding(14)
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
        .padding({ left: 14 })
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
            .height(50)
            .padding({ left: 12, right: 12 })
            .border({ width: { bottom: 0.5 }, color: $r('app.color.divider') })
            .onClick(() => {
              this.pickBrand(entry);
            })
          }, (entry: BrandEntry) => entry.resource)
        }
        .width("100%")
      }
      .width("100%")
      .constraintSize({ maxHeight: 280 })
      .scrollBar(BarState.Off)
      .align(Alignment.Top)
    }
    .width("100%")
  }

  // 下拉 + 输入：点箭头看品牌全量，输入即过滤，选中归正为标准名，未命中仍可自由输入
  @Builder
  IssuerField() {
    Column({ space: 8 }) {
      FormLabel({ label: $r('app.string.ManualAdd_issuer') })

      Stack({ alignContent: Alignment.End }) {
        TextInput({ text: this.issuer, placeholder: $r('app.string.ManualAdd_issuerHint') })
          .width("100%")
          .height(44)
          .padding({ left: 14, right: 44 })
          .fontSize($r('app.float.fontBody'))
          .fontColor($r('app.color.primaryText'))
          .backgroundColor($r('app.color.fieldBackground'))
          .borderRadius($r('app.float.radiusInput'))
          .caretColor($r('app.color.brandPrimary'))
          .placeholderColor($r('app.color.placeholder'))
          .enterKeyType(EnterKeyType.Next)
          .onChange((input: string) => {
            this.issuer = sanitizeName(input, NAME_MAX);
            this.syncCandidates();
          })

        // 箭头方向跟展开态走，热区撑到 44 高
        SymbolGlyph($r('sys.symbol.chevron_right'))
          .fontSize($r('app.float.fontBody'))
          .fontColor([$r('app.color.placeholder')])
          .rotate({ angle: this.candidatesOpen ? 270 : 90 })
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
    }
    .width("100%")
    .alignItems(HorizontalAlign.Start)
  }

  // 扫码来源的身份只读展示，改动会与二维码内容不一致
  @Builder
  ReadonlyIdentity() {
    Column({ space: 4 }) {
      Text(this.issuer.length > 0 ? this.issuer : "—")
        .fontSize($r('app.float.fontEmphasis'))
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.primaryText'))
        .width("100%")
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })

      Text(this.account.length > 0 ? this.account : "—")
        .fontSize($r('app.float.fontBody'))
        .fontColor($r('app.color.secondaryText'))
        .width("100%")
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })

      Text($r('app.string.AccountForm_identityHint'))
        .fontSize($r('app.float.fontCaption'))
        .fontColor($r('app.color.secondaryText'))
        .width("100%")
    }
    .width("100%")
    .alignItems(HorizontalAlign.Start)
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
        Scroll() {
          Column({ space: 16 }) {
            // 身份：扫码来源只读展示，手动来源可填
            Column({ space: 16 }) {
              if (!this.isManual()) {
                this.ReadonlyIdentity()
                Divider().strokeWidth(0.5).color($r('app.color.divider'))
              }

              if (this.isManual()) {
                this.IssuerField()
              }

              // 标题可选：留空时列表与详情页都回落到服务方名称
              FormField({
                label: $r('app.string.ManualAdd_note'),
                placeholder: $r('app.string.ManualAdd_noteHint'),
                value: this.note,
                onChange: (input: string) => {
                  this.note = sanitizeText(input, NAME_MAX);
                }
              })

              if (this.isManual()) {
                FormField({
                  label: $r('app.string.ManualAdd_account'),
                  placeholder: $r('app.string.ManualAdd_accountHint'),
                  value: this.account,
                  enterKey: EnterKeyType.Done,
                  onChange: (input: string) => {
                    this.account = sanitizeAccount(input, ACCOUNT_MAX);
                  }
                })
              }
            }
            .cardStyle()

            // 密钥与高级参数：仅手动新建时录入，编辑与扫码添加都不出现
            if (!this.isEdit() && this.isManual()) {
              Column({ space: 16 }) {
                Column({ space: 6 }) {
                  FormField({
                    label: $r('app.string.ManualAdd_secret'),
                    placeholder: $r('app.string.ManualAdd_secretHint'),
                    value: this.secretText,
                    required: true,
                    enterKey: EnterKeyType.Done,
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

                Divider().strokeWidth(0.5).color($r('app.color.divider'))

                Row() {
                  Text($r('app.string.ManualAdd_advanced'))
                    .fontSize($r('app.float.fontEmphasis'))
                    .fontWeight(FontWeight.Medium)
                    .fontColor($r('app.color.primaryText'))

                  Blank()

                  Text(`${this.digit} ${this.digitUnit} · ${this.timeStep} ${this.secondUnit} · ${this.algorithm}`)
                    .fontSize($r('app.float.fontCaption'))
                    .fontColor($r('app.color.secondaryText'))

                  SymbolGlyph($r('sys.symbol.chevron_right'))
                    .fontSize($r('app.float.fontBody'))
                    .fontColor([$r('app.color.placeholder')])
                    .rotate({ angle: this.advancedOpen ? 90 : 0 })
                    .margin({ left: 4 })
                }
                .width("100%")
                .height(44)
                .alignItems(VerticalAlign.Center)
                .onClick(() => {
                  this.advancedOpen = !this.advancedOpen;
                })

                // 展开后收进浅底面板，并在顶部交代协议：类型不可选，参数会同步到详情页
                if (this.advancedOpen) {
                  Column({ space: 14 }) {
                    Text($r('app.string.ManualAdd_protoNote'))
                      .fontSize($r('app.float.fontCaption'))
                      .fontColor($r('app.color.secondaryText'))
                      .width("100%")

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

                    if (!this.isDefaultParams()) {
                      Row() {
                        Blank()

                        Text($r('app.string.ManualAdd_resetParams'))
                          .fontSize($r('app.float.fontLabel'))
                          .fontColor($r('app.color.brandPrimary'))
                          .padding({ left: 10, top: 2, bottom: 2 })
                          .onClick(() => {
                            this.resetParams();
                          })
                      }
                      .width("100%")
                    }
                  }
                  .width("100%")
                  .padding(14)
                  .borderRadius($r('app.float.radiusInput'))
                  .backgroundColor($r('app.color.pageBackground'))
                  .alignItems(HorizontalAlign.Start)
                }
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
                .fontSize($r('app.float.fontBody'))
                .fontColor($r('app.color.primaryText'))
                .backgroundColor($r('app.color.fieldBackground'))
                .borderRadius($r('app.float.radiusInput'))
                .caretColor($r('app.color.brandPrimary'))
                .placeholderColor($r('app.color.placeholder'))
                .onChange((input: string) => {
                  this.remark = sanitizeText(input, REMARK_MAX, true);
                })
            }
            .cardStyle()
          }
          .width("100%")
          .padding({ left: 16, right: 16, top: 16, bottom: 88 })
          .alignItems(HorizontalAlign.Center)
        }
        .width("100%")
        .height("100%")
        .scrollBar(BarState.Off)
        .align(Alignment.Top)

        // 保存吸底：与详情页「复制」同规格，字段多少都不改位置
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
        .padding({ left: 16, right: 16, top: 12, bottom: 16 })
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
