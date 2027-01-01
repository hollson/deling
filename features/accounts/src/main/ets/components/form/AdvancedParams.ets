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

import { FormOptionGroup } from "./FormOptionGroup";

/** 高级参数卡：低频但改错会让验证码失效，摘要常显、展开带过渡；展开态自包含 */
@Component
export struct AdvancedParams {
  @Prop digit: number = 6;
  @Prop timeStep: number = 30;
  @Prop algorithm: string = "SHA1";
  @Prop digitUnit: string = "";
  @Prop secondUnit: string = "";
  onPickDigit: (value: number) => void = (_value: number) => {
  };
  onPickPeriod: (value: number) => void = (_value: number) => {
  };
  onPickAlgorithm: (value: string) => void = (_value: string) => {
  };
  @State advancedOpen: boolean = false;

  /** 改成非默认组合后摘要转主色，收起状态也看得出改过 */
  private isDefaultParams(): boolean {
    return this.digit === 6 && this.timeStep === 30 && this.algorithm === "SHA1";
  }

  private resetParams(): void {
    this.onPickDigit(6);
    this.onPickPeriod(30);
    this.onPickAlgorithm("SHA1");
  }

  build() {
    Column({ space: 16 }) {
      Row() {
        Text($r('app.string.ManualAdd_advanced'))
          .fontSize($r('app.float.fontEmphasis'))
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.primaryText'))

        Blank()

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
              this.onPickDigit(Number(value));
            }
          })

          FormOptionGroup({
            label: $r('app.string.ManualAdd_period'),
            options: ['30', '60'],
            current: `${this.timeStep}`,
            onPick: (value: string) => {
              this.onPickPeriod(Number(value));
            }
          })

          FormOptionGroup({
            label: $r('app.string.ManualAdd_algorithm'),
            options: ['SHA1', 'SHA256', 'SHA512'],
            current: this.algorithm,
            onPick: (value: string) => {
              this.onPickAlgorithm(value);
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
    .width("100%")
  }
}
