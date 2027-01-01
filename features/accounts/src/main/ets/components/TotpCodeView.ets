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

import { BusinessError } from "@kit.BasicServicesKit";
import { ISecretItem, Logger, SettingsKeys, SettingsStore } from "utils";
import { GenerateTOTP, GetTOTPRemainFloat } from "totp";
import { Constants } from "../common/Constants";
import { codeFontSize, formatCode, slotHeight, slotWidth } from "../common/TotpFormat";
import { ringGradient, ringTextColor } from "../common/TotpRing";

const TAG: string = "TotpCodeView";

/** 详情页主码区：滚轮动画、倒计时环与下一组码内聚于此，对外只暴露当前码（双向绑定）供复制 */
@Component
export struct TotpCodeView {
  @Prop item: ISecretItem;
  @Link code: string;
  onShowNextChange: (show: boolean) => void = () => {};
  @State nextCode: string = "";
  // 详情页是否预显示下一组，设置项默认开启
  @State showNextCode: boolean = true;
  @State remainInt: number = 0;
  @State remainValue: number = 0;
  // 周期切换时的逐位滚轮：槽内恒两行（旧码/新码），rollOffset 决定视口落在哪一行
  @State rollFrom: string = '';
  @State rollTo: string = '';
  @State rollOffset: number = 0;

  private timerId: number = -1;
  private rollStartTimerId: number = -1;
  private logger: Logger = new Logger();
  private settings: SettingsStore = SettingsStore.get(this.getUIContext().getHostContext() as Context);

  private clearRollTimers(): void {
    if (this.rollStartTimerId !== -1) {
      clearTimeout(this.rollStartTimerId);
      this.rollStartTimerId = -1;
    }
  }

  /**
   * 滚轮状态机：槽内恒定两行（上行旧码、下行新码），视口由 rollOffset 决定落在哪一行。
   * 静止态 offset=-槽高（视口=下行=最新码）；进入滚动先把 offset 瞬时归零（视口=上行=旧码，
   * 与上一帧显示内容一致，故无闪动），16ms 后用 animateTo 滚回 -槽高——动画期间视口渐变为最新码。
   * 结束零操作：offset 已停在 -槽高，不切数据源、不增删行，无二次内容切换。
   */
  private startRoll(from: string, to: string): void {
    this.clearRollTimers();
    this.rollFrom = from;
    this.rollTo = to;
    this.rollOffset = 0;
    this.rollStartTimerId = setTimeout(() => {
      this.getUIContext().animateTo({ duration: 240, curve: Curve.EaseOut }, () => {
        this.rollOffset = -slotHeight(this.item.digit);
      });
    }, 16);
  }

  private generate(withRoll: boolean = false): void {
    const epoch: number = Math.floor(Date.now() / 1000);
    const previous: string = this.code;
    GenerateTOTP(this.item.secret, this.item.digit, this.item.timeStep, this.item.algorithm, epoch)
      .then((result) => {
        this.code = result.code;
        if (withRoll && previous.length === result.code.length && previous !== result.code) {
          this.startRoll(previous, result.code);
        }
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
      this.onShowNextChange(value);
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
          this.generate(true);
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
    this.clearRollTimers();
  }

  @Builder
  DigitSlot(digit: string, index: number) {
    // 槽内双行顶部对齐：上行旧码、下行新码，恒定渲染、随数据更新；
    // 变化位 offset 0 → -槽高 让新码滚入视口，未变化位恒 -槽高（视口恒停在新码行，数字相同故静止）
    Stack({ alignContent: Alignment.Top }) {
      Column() {
        Text(this.rollFrom[index] ?? digit)
          .fontSize(codeFontSize(this.item.digit))
          .fontWeight(600)
          .fontColor($r('app.color.brandPrimary'))
          .height(slotHeight(this.item.digit))
          .lineHeight(slotHeight(this.item.digit))

        Text(this.rollTo[index] ?? digit)
          .fontSize(codeFontSize(this.item.digit))
          .fontWeight(600)
          .fontColor($r('app.color.brandPrimary'))
          .height(slotHeight(this.item.digit))
          .lineHeight(slotHeight(this.item.digit))
      }
      .translate({
        y: this.rollFrom[index] !== this.rollTo[index] ? this.rollOffset : -slotHeight(this.item.digit)
      })
    }
    .width(slotWidth(this.item.digit))
    .height(slotHeight(this.item.digit))
    .clip(true)
  }

  @Builder
  CodeWheel() {
    Row() {
      ForEach(this.code.split(''), (digit: string, index: number) => {
        Row() {
          if (index === (this.item.digit === 8 ? 4 : 3)) {
            Row().width(11)
          }
          this.DigitSlot(digit, index)
        }
      }, (digit: string, index: number) => `${index}`)
    }
    .alignItems(VerticalAlign.Center)
    .layoutWeight(1)
  }

  /** 下一组文字：自下而上浅灰到深灰渐变（整体加深） */
  private nextCodeGradient(): LinearGradientStyle {
    const colors: Array<[ResourceColor, number]> = [
      [$r('app.color.tertiaryText'), 0],
      ['#4B5563', 1]
    ];
    return new LinearGradientStyle({ angle: 0, colors: colors });
  }

  /** 当前主码（滚轮数字区）宽度：槽宽 × 位数 + 中间分隔 11 */
  private codePixelWidth(): number {
    return this.item.digit * slotWidth(this.item.digit) + 11;
  }

  build() {
    Column({ space: 10 }) {
      // 主码逐位滚轮，环与列表卡完全同源（44 / 4 / 13）
      Row() {
        this.CodeWheel()

        Stack({ alignContent: Alignment.Center }) {
          Progress({ value: this.remainValue, total: this.item.timeStep, type: ProgressType.Ring })
            .color(ringGradient(this.remainInt))
            .style({
              strokeWidth: $r('app.float.TOTPView_ListItem_Progress_strokeWidth'),
              shadow: false,
              enableScanEffect: false
            })
            .width($r('app.float.TOTPView_ListItem_Progress_size'))
            .height($r('app.float.TOTPView_ListItem_Progress_size'))

          Text(`${this.remainInt}`)
            .fontSize($r('app.float.TOTPView_ListItem_Progress_fontsize'))
            .fontWeight(FontWeight.Medium)
            .fontColor(ringTextColor(this.remainInt))
        }
        .width($r('app.float.TOTPView_ListItem_Progress_size'))
        .height($r('app.float.TOTPView_ListItem_Progress_size'))
        .margin({ left: 12 })
      }
      .width("100%")
      .alignItems(VerticalAlign.Center)

      // 下一组为可提前使用的第二组码：灰阶渐变字 + 灰色 ↑ 提示接替，仅供展示不可点按
      if (this.showNextCode && this.nextCode.length > 0) {
        Row({ space: 6 }) {
          // 左侧对称占位（与右侧箭头同宽），使下一组码中心与主码中心同轴
          Row()
            .width(14)
            .height(14)
          Text(formatCode(this.nextCode))
            .fontSize(this.item.digit === 8 ? 20 : 24)
            .letterSpacing(0.8)
            .shaderStyle(this.nextCodeGradient())

          SymbolGlyph($r('sys.symbol.arrow_up'))
            .fontSize(14)
            .fontColor([$r('app.color.secondaryText')])
        }
        .width(this.codePixelWidth())
        .justifyContent(FlexAlign.Center)
        .alignItems(VerticalAlign.Center)
      }
    }
    .width("100%")
    .alignItems(HorizontalAlign.Start)
  }
}
