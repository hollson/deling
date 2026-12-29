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

import { getStringSafe } from "utils";
import { Constants } from "../common/Constants";

/**
 * 隐私政策 / 用户协议的统一正文视图。
 * 正文按换行分段渲染，段间距固定，末尾附联系邮箱；引导页的上滑面板与设置页的二
 * 级页共用本组件，改一处两处同步。正文资源由调用方传入，本组件不绑定具体文档。
 */
@Component
export struct LegalDocView {
  @Prop @Watch('parse') body: Resource = $r('app.string.PrivacyPolicy_title');
  @State paragraphs: string[] = [];

  private context: Context = this.getUIContext().getHostContext() as Context;

  aboutToAppear(): void {
    this.parse();
  }

  parse(): void {
    const text: string = getStringSafe(this.context, this.body);
    this.paragraphs = text.split('\n')
      .map((line: string) => line.trim())
      .filter((line: string) => line.length > 0);
  }

  build() {
    Scroll() {
      Column({ space: 14 }) {
        ForEach(this.paragraphs, (paragraph: string, index: number) => {
          Text(paragraph)
            .fontSize($r('app.float.fontBody'))
            .lineHeight(24)
            .fontColor($r('app.color.primaryText'))
            .width('100%')
        }, (paragraph: string, index: number) => `${index}`)

        Divider()
          .strokeWidth(0.5)
          .color($r('app.color.divider'))
          .margin({ top: 8 })

        Text($r('app.string.Legal_contact'))
          .fontSize($r('app.float.fontLabel'))
          .lineHeight(20)
          .fontColor($r('app.color.secondaryText'))
      }
      .width('100%')
      .constraintSize({ maxWidth: Constants.CONTENT_MAX_WIDTH })
      .alignItems(HorizontalAlign.Start)
      .padding({ left: 24, right: 24, top: 12, bottom: 40 })
    }
    .width('100%')
    .height('100%')
    .align(Alignment.Top)
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
  }
}
