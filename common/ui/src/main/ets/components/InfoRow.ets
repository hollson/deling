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

/**
 * 信息行：左标签、右值，行高不低于 52 保证触控与视觉一致。
 * 只有 value 随父组件状态刷新（@Prop）；标签与行数是调用处固定的常量，走普通成员。
 */
@Component
export struct InfoRow {
  label: ResourceStr = '';
  @Prop value: ResourceStr = '';
  maxLines: number = 2;

  labelColor: ResourceColor = $r('app.color.secondaryText');
  valueColor: ResourceColor = $r('app.color.primaryText');
  labelWeight: FontWeight = FontWeight.Normal;

  build() {
    Row() {
      Text(this.label)
        .fontSize($r('app.float.fontEmphasis'))
        .fontWeight(this.labelWeight)
        .fontColor(this.labelColor)

      Blank()

      Text(this.value)
        .fontSize($r('app.float.fontEmphasis'))
        .fontColor(this.valueColor)
        .maxLines(this.maxLines)
        .textAlign(TextAlign.End)
        .layoutWeight(1)
        .margin({ left: 16 })
    }
    .width("100%")
    .padding({ left: 16, right: 16, top: 14, bottom: 14 })
    .constraintSize({ minHeight: 52 })
    .alignItems(VerticalAlign.Center)
  }
}
