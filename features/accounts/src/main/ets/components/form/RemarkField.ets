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

import { REMARK_MAX } from "../../common/AccountFormModel";
import { FormLabel } from "./FormLabel";

/** 备注卡：唯一可能很长的字段；到限提示与聚焦状态内聚在本组件，页面只接收值与聚焦事件 */
@Component
export struct RemarkField {
  @Prop value: string = "";
  onChange: (input: string) => void = (_input: string) => {
  };
  /** 聚焦即编辑中，页面据此藏吸底保存栏并做滚到底缘的键盘避让 */
  onFocused: (focused: boolean) => void = (_focused: boolean) => {
  };
  /** 字数到达上限：额外输入已被原生 maxLength 静默拦截；红字只在聚焦编辑时出现 */
  @State atLimit: boolean = false;
  @State focused: boolean = false;

  build() {
    Column({ space: 8 }) {
      FormLabel({ label: $r('app.string.ManualAdd_remark') })

      TextArea({ text: this.value, placeholder: $r('app.string.ManualAdd_remarkHint') })
        .width("100%")
        .height(96)
        .padding(12)
        .maxLength(REMARK_MAX)
        .fontSize($r('app.float.fontEmphasis'))
        .fontColor($r('app.color.primaryText'))
        .backgroundColor($r('app.color.fieldBackground'))
        .borderRadius($r('app.float.radiusInput'))
        .caretColor($r('app.color.brandPrimary'))
        .placeholderColor($r('app.color.placeholder'))
        .onChange((input: string) => {
          this.atLimit = input.length >= REMARK_MAX;
          this.onChange(input);
        })
        .onFocus(() => {
          this.focused = true;
          this.onFocused(true);
        })
        .onBlur(() => {
          this.focused = false;
          this.onFocused(false);
        })

      // 到达上限亮红字（额外输入已被原生 maxLength 静默拦截），仅聚焦编辑时出现；提示与计数同行
      Row() {
        if (this.atLimit && this.focused) {
          Text($r('app.string.ManualAdd_remarkMax'))
            .fontSize($r('app.float.fontCaption'))
            .fontColor($r('app.color.warning'))
        }

        Blank()

        Text(`${this.value.length}/${REMARK_MAX}`)
          .fontSize($r('app.float.fontCaption'))
          .fontColor(this.atLimit && this.focused
            ? $r('app.color.warning') : $r('app.color.secondaryText'))
      }
      .width("100%")
      .alignItems(VerticalAlign.Center)
    }
    .width("100%")
  }
}
