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

/**
 * 表单输入行：只有值需要随状态变化，其余为构造时固定的常量。
 * 用 @Component + @Prop 而不是 <按值传参的 @Builder>：后者参数是值拷贝，状态变化不会重绘。
 */
/** 单行输入：字段标签 + 输入框，全站同一规格（高 44、圆角 12、填充底） */
@Component
export struct FormField {
  label: ResourceStr = '';
  placeholder: ResourceStr = '';
  @Prop value: string = '';
  required: boolean = false;
  /** 字数上限：原生 maxLength 硬禁止额外输入，超限不进 onChange（-1 不限） */
  maxLength: number = -1;
  enterKey: EnterKeyType = EnterKeyType.Next;
  onChange: (input: string) => void = () => {
  };
  // 键盘弹出时页面要藏吸底栏，焦点进出由调用点透传
  onInputFocus: () => void = () => {
  };
  onInputBlur: () => void = () => {
  };

  build() {
    Column({ space: 8 }) {
      FormLabel({ label: this.label, required: this.required })

      TextInput({ text: this.value, placeholder: this.placeholder })
        .width("100%")
        .height(44)
        .padding({ left: 14, right: 14 })
        .fontSize($r('app.float.fontEmphasis'))
        .fontColor($r('app.color.primaryText'))
        .backgroundColor($r('app.color.fieldBackground'))
        .borderRadius($r('app.float.radiusInput'))
        .caretColor($r('app.color.brandPrimary'))
        .placeholderColor($r('app.color.placeholder'))
        .enterKeyType(this.enterKey)
        .maxLength(this.maxLength)
        .onChange((input: string) => {
          this.onChange(input);
        })
        .onFocus(() => {
          this.onInputFocus();
        })
        .onBlur(() => {
          this.onInputBlur();
        })
    }
    .width("100%")
    .alignItems(HorizontalAlign.Start)
  }
}
