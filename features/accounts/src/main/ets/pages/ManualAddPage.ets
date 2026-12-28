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
  Logger,
  SECRET_FILE_DIR,
  WriteToJson,
  getStringSafe,
  parseOtpAuth,
  showErrorToast,
  showToastOptionsSafe
} from "utils";
import { BackButton } from "ui";
import { Constants } from "../common/Constants";

const TAG: string = "ManualAddPage";

@Builder
export function ManualAddBuilder(name: string, param: Object) {
  ManualAddPage()
}

@Component
export struct ManualAddPage {
  @Consume("pathStack") pathStack: NavPathStack;
  // 保存后置位，回到列表由 TOTPView 的 @Watch 重读密钥文件
  @LocalStorageLink("refresh") refresh: boolean = false;
  @LocalStorageLink("hasKey") hasKey: boolean = false;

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
  @State secretError: string = "";
  @State saving: boolean = false;

  private context: Context = this.getUIContext().getHostContext() as Context;
  private logger: Logger = new Logger();
  private writeToJson = new WriteToJson(this.context.filesDir + SECRET_FILE_DIR);
  private digitUnit: string = "";
  private secondUnit: string = "";

  aboutToAppear(): void {
    this.digitUnit = getStringSafe(this.context, $r('app.string.ManualAdd_digitUnit'));
    this.secondUnit = getStringSafe(this.context, $r('app.string.ManualAdd_secondUnit'));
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
    const value: string = input.trim();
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
      this.issuer = parsed.issuer;
      this.account = parsed.account;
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

  private async onSave(): Promise<void> {
    if (this.saving) {
      return;
    }
    if (this.note.trim().length === 0) {
      showToastOptionsSafe(this.getUIContext(), { message: $r('app.string.ManualAdd_noteRequired'), duration: 2000 });
      return;
    }
    if (this.secret.length === 0 || this.secretError.length > 0) {
      showToastOptionsSafe(this.getUIContext(), { message: $r('app.string.ManualAdd_secretInvalid'), duration: 2000 });
      return;
    }
    this.saving = true;
    try {
      if (await this.writeToJson.isSecretExist(this.secret, "normal")) {
        this.secretError = getStringSafe(this.context, $r('app.string.ManualAdd_secretExists'));
        return;
      }
      await this.writeToJson.write({
        type: "normal",
        issuer: this.issuer.trim(),
        account: this.account.trim(),
        note: this.note.trim(),
        secret: this.secret,
        digit: this.digit,
        timeStep: this.timeStep,
        algorithm: this.algorithm,
        raw: "",
        remark: this.remark,
        source: "manual"
      });
      this.hasKey = true;
      this.refresh = true;
      this.pathStack.pop();
    } catch (e) {
      this.logger.error(Constants.DOMAIN, TAG, "save failed: %{public}s", String(e));
      showErrorToast(this.getUIContext(), $r('app.string.AccountToast_error'), ErrorCode.DATA_WRITE_FAILED);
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

  @Builder
  FieldLabel(label: Resource, required: boolean) {
    Row({ space: 2 }) {
      Text(label)
        .fontSize(12)
        .fontColor('#8A8A8E')

      if (required) {
        Text('*')
          .fontSize(12)
          .fontColor('#E84026')
      }
    }
    .width("100%")
  }

  @Builder
  Field(label: Resource, required: boolean, placeholder: Resource, value: string,
    onChange: (input: string) => void) {
    Column({ space: 6 }) {
      this.FieldLabel(label, required)

      TextInput({ text: value, placeholder: placeholder })
        .width("100%")
        .height(40)
        .padding({ left: 10, right: 10 })
        .fontSize(15)
        .backgroundColor('#F5F6F8')
        .borderRadius(8)
        .caretColor($r('app.color.brandPrimary'))
        .placeholderColor('#B0B0B5')
        .enterKeyType(EnterKeyType.Next)
        .onChange(onChange)
    }
    .width("100%")
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  OptionGroup(label: Resource, options: string[], current: string, onPick: (value: string) => void) {
    Column({ space: 8 }) {
      Text(label)
        .fontSize(12)
        .fontColor('#8A8A8E')
        .width("100%")

      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(options, (option: string) => {
          Text(option)
            .fontSize(14)
            .height(32)
            .padding({ left: 16, right: 16 })
            .margin({ right: 8, bottom: 8 })
            .borderRadius(16)
            .backgroundColor(option === current ? $r('app.color.brandPrimary') : '#F2F3F5')
            .fontColor(option === current ? Color.White : '#182431')
            .onClick(() => {
              onPick(option);
            })
        }, (option: string) => option)
      }
      .width("100%")
    }
    .width("100%")
    .alignItems(HorizontalAlign.Start)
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

  build() {
    NavDestination() {
      Column() {
        Scroll() {
          Column({ space: 12 }) {
            // 账号信息
            Column({ space: 14 }) {
              this.Field($r('app.string.ManualAdd_note'), true, $r('app.string.ManualAdd_noteHint'), this.note,
                (input: string) => {
                  this.note = input;
                })

              this.Field($r('app.string.ManualAdd_issuer'), false, $r('app.string.ManualAdd_issuerHint'),
                this.issuer, (input: string) => {
                  this.issuer = input;
                })

              this.Field($r('app.string.ManualAdd_account'), false, $r('app.string.ManualAdd_accountHint'),
                this.account, (input: string) => {
                  this.account = input;
                })
            }
            .cardStyle()

            // 密钥与高级参数
            Column({ space: 14 }) {
              Column({ space: 6 }) {
                this.FieldLabel($r('app.string.ManualAdd_secret'), true)

                TextInput({ text: this.secretText, placeholder: $r('app.string.ManualAdd_secretHint') })
                  .width("100%")
                  .height(40)
                  .padding({ left: 10, right: 10 })
                  .fontSize(15)
                  .backgroundColor('#F5F6F8')
                  .borderRadius(8)
                  .caretColor($r('app.color.brandPrimary'))
                  .placeholderColor('#B0B0B5')
                  .onChange((input: string) => {
                    this.onSecretChange(input);
                  })

                if (this.secretError.length > 0) {
                  Text(this.secretError)
                    .fontSize(12)
                    .fontColor('#E84026')
                    .width("100%")
                }
              }
              .width("100%")
              .alignItems(HorizontalAlign.Start)

              Row() {
                Text($r('app.string.ManualAdd_advanced'))
                  .fontSize(15)
                  .fontColor('#182431')

                Blank()

                Text(`${this.digit} ${this.digitUnit} · ${this.timeStep} ${this.secondUnit} · ${this.algorithm}`)
                  .fontSize(13)
                  .fontColor('#8A8A8E')

                SymbolGlyph($r('sys.symbol.chevron_right'))
                  .fontSize(14)
                  .fontColor(['#C0C0C5'])
                  .rotate({ angle: this.advancedOpen ? 90 : 0 })
                  .margin({ left: 4 })
              }
              .width("100%")
              .height(28)
              .alignItems(VerticalAlign.Center)
              .onClick(() => {
                this.advancedOpen = !this.advancedOpen;
              })

              if (this.advancedOpen) {
                this.OptionGroup($r('app.string.ManualAdd_digits'), ['6', '8'], `${this.digit}`,
                  (value: string) => {
                    this.digit = Number(value);
                  })

                this.OptionGroup($r('app.string.ManualAdd_period'), ['30', '60'], `${this.timeStep}`,
                  (value: string) => {
                    this.timeStep = Number(value);
                  })

                this.OptionGroup($r('app.string.ManualAdd_algorithm'), ['SHA1', 'SHA256', 'SHA512'], this.algorithm,
                  (value: string) => {
                    this.algorithm = value;
                  })
              }
            }
            .cardStyle()

            // 备注
            Column({ space: 6 }) {
              this.FieldLabel($r('app.string.ManualAdd_remark'), false)

              TextArea({ text: this.remark, placeholder: $r('app.string.ManualAdd_remarkHint') })
                .width("100%")
                .height(88)
                .padding(10)
                .fontSize(15)
                .backgroundColor('#F5F6F8')
                .borderRadius(8)
                .caretColor($r('app.color.brandPrimary'))
                .placeholderColor('#B0B0B5')
                .onChange((input: string) => {
                  this.remark = input;
                })
            }
            .cardStyle()
          }
          .width("100%")
          .padding({ left: 16, right: 16, top: 12, bottom: 24 })
        }
        .width("100%")
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .align(Alignment.Top)

        // 保存
        Row() {
          Button($r('app.string.ManualAdd_save'), { type: ButtonType.Normal })
            .width("100%")
            .height(44)
            .backgroundColor($r('app.color.brandPrimary'))
            .fontColor(Color.White)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .borderRadius(22)
            .opacity(this.saving ? 0.6 : 1)
            .enabled(!this.saving)
            .onClick(() => {
              this.onSave();
            })
        }
        .width("100%")
        .padding({ left: 16, right: 16, top: 10, bottom: 10 })
        .backgroundColor(Color.White)
        .border({ width: { top: 0.5 }, color: '#E5E5E7' })
      }
      .width("100%")
      .height("100%")
    }
    .title(this.NavTitle($r('app.string.ManualAdd_title')), { backgroundColor: $r('app.color.brandPrimary') })
    .hideBackButton(true)
    .backgroundColor('#F7F8FA')
    .onBackPressed(() => {
      this.pathStack.pop();
      return true;
    })
  }
}
