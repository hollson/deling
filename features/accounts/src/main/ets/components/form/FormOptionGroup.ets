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

import { FormLabel } from './FormLabel';

/** 分段单选：互斥参数的标准控件，滑块式切换，替代此前散落的小胶囊 */
@Component
export struct FormOptionGroup {
  label: ResourceStr = '';
  options: string[] = [];
  @Prop current: string = '';
  onPick: (value: string) => void = () => {
  };

  build() {
    // 单行式：label 左、分段控件右，展开区高度减半；控件占 2/3 宽保证 SHA512 不挤压
    Row({ space: 12 }) {
      FormLabel({ label: this.label })
        .layoutWeight(1)

      Row() {
        ForEach(this.options, (option: string) => {
          Text(option)
            .fontSize($r('app.float.fontBody'))
            .fontWeight(option === this.current ? FontWeight.Medium : FontWeight.Regular)
            .fontColor(option === this.current ? Color.White : $r('app.color.secondaryText'))
            .textAlign(TextAlign.Center)
            .layoutWeight(1)
            .height(32)
            .borderRadius(8)
            .backgroundColor(option === this.current ? $r('app.color.brandPrimary') : Color.Transparent)
            .onClick(() => {
              this.onPick(option);
            })
        }, (option: string) => option)
      }
      .layoutWeight(2)
      .height(36)
      .padding(2)
      .borderRadius(10)
      .backgroundColor($r('app.color.fieldBackground'))
    }
    .width("100%")
    .alignItems(VerticalAlign.Center)
  }
}
