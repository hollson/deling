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

/** 文档类次级页面（隐私/协议/FAQ/第三方声明）共用的导航栏标题行 */
@Component
export struct DocNavTitle {
  title: Resource = $r('app.string.Faq_title');
  @Consume("pathStack") pathStack: NavPathStack;

  build() {
    Row() {
      BackButton({ onBack: () => this.pathStack.pop() })

      Text(this.title)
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
}
