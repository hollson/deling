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

import { BackButton } from "ui";
import { FaqDocView } from "../components/FaqDocView";

const TAG: string = "Faq";

/**
 * 常见问题：只写普通用户能到达的入口与操作，
 * 开发者模式下隐藏的调试项不在此出现。
 */
@Entry
@Component
struct Faq {
  @Consume("pathStack") pathStack: NavPathStack;

  @Builder
  NavTitle(title: Resource) {
    Row() {
      BackButton({ onBack: () => this.pathStack.pop() })

      Text(title)
        .fontSize($r('app.float.NavTitle_fontSize'))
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
      FaqDocView({ body: $r('app.string.Faq_body') })
    }
    .title(this.NavTitle($r('app.string.Faq_title')), {
        'backgroundColor': $r('app.color.brandPrimary'),
        'backgroundBlurStyle': BlurStyle.NONE
      })
    .hideBackButton(true)
    .backgroundColor(Color.White)
    .onBackPressed(() => {
      this.pathStack.pop();
      return true;
    })
    .onReady((context: NavDestinationContext) => {
      this.pathStack = context.pathStack;
    })
  }
}

@Builder
export function FaqBuilder(name: string, param: Object) {
  Faq()
}
