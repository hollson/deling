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

/** 只读字段：与 FormField 同标签规格，但值不带填充底——与可输入的圆角盒一眼区分，密钥等多行值自动撑高 */
@Component
export struct ReadonlyField {
  label: ResourceStr = '';
  @Prop value: string = '';
  multiLine: boolean = false;

  build() {
    Column({ space: 8 }) {
      Text(this.label)
        .fontSize($r('app.float.fontBody'))
        .fontColor($r('app.color.secondaryText'))

      Row() {
        Text(this.value.length > 0 ? this.value : "—")
          .fontSize($r('app.float.fontEmphasis'))
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.primaryText'))
          .maxLines(this.multiLine ? 4 : 1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
      }
      .width("100%")
      // 多行用 'auto'（API 12+ 自适应内容）替代 undefined，语义相同且类型合法
      .height(this.multiLine ? 'auto' : 44)
      .constraintSize({ minHeight: 44 })
      .padding({ left: 2, right: 2 })
      .alignItems(this.multiLine ? VerticalAlign.Top : VerticalAlign.Center)
    }
    .width("100%")
    .alignItems(HorizontalAlign.Start)
  }
}
