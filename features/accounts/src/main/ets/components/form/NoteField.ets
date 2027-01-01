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

import { FormField } from './FormField';

/** 标题输入（选填）：原生 maxLength 硬禁止超限输入，到达上限且聚焦时亮红字提示 */
@Component
export struct NoteField {
  label: ResourceStr = '';
  placeholder: ResourceStr = '';
  @Prop value: string = '';
  maxLength: number = 50;
  onChange: (input: string) => void = () => {
  };
  onInputFocus: () => void = () => {
  };
  onInputBlur: () => void = () => {
  };
  /** 聚焦态自持：红字只在「到上限且本字段聚焦」时出现，初始化回填触发的 onChange 不聚焦，不会刚进页面就误报满额 */
  @State focused: boolean = false;

  build() {
    Column({ space: 6 }) {
      FormField({
        label: this.label,
        placeholder: this.placeholder,
        value: this.value,
        maxLength: this.maxLength,
        onInputFocus: () => {
          this.focused = true;
          this.onInputFocus();
        },
        onInputBlur: () => {
          this.focused = false;
          this.onInputBlur();
        },
        onChange: (input: string) => {
          this.onChange(input);
        }
      })

      if (this.value.length >= this.maxLength && this.focused) {
        Text($r('app.string.ManualAdd_noteMax'))
          .fontSize($r('app.float.fontCaption'))
          .fontColor($r('app.color.warning'))
          .width("100%")
          .padding({ left: 2 })
      }
    }
    .width("100%")
  }
}
