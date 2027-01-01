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
import { hilog } from "@kit.PerformanceAnalysisKit";
import {
  buildDisplayName,
  ErrorCode,
  ISecretItem,
  Logger,
  showErrorToast
} from "utils";
import { GenerateTOTP, GetTOTPTimeInfo, GetTOTPRemainFloat } from "totp";
import { Constants } from "../common/Constants";
import { BrandAvatar } from "./BrandAvatar";
import { extractIssuer } from "../common/BrandLogo";
import { formatCode } from "../common/TotpFormat";
import { ringGradient, ringTextColor } from "../common/TotpRing";

const TAG: string = "TOTPItem";

/** 列表行：验证码与倒计时环一体，点击进详情页；隐藏验证码开启时不展示码区 */
@Component
export struct TOTPItem {
  @Link pathStack: NavPathStack;
  @Prop totpItem: ISecretItem;
  @Prop hideCode: boolean = false;
  @State code: string = '';
  @State totalTime: number = this.totpItem.timeStep;
  @State currentRemain: number = GetTOTPTimeInfo(this.totpItem.timeStep);
  @State remainValue: number = GetTOTPRemainFloat(this.totpItem.timeStep);

  private timerId: number = -1;
  private logger: Logger = new Logger();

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
          Text(formatCode(this.code))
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
