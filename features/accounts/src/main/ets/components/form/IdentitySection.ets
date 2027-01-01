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

import { ACCOUNT_MAX, AccountFormModel, NAME_MAX } from "../../common/AccountFormModel";
import { BrandEntry } from "../../common/BrandLogo";
import { FormField } from "./FormField";
import { IssuerField } from "./IssuerField";
import { NoteField } from "./NoteField";
import { PreviewIdentity } from "./PreviewIdentity";

/**
 * 身份卡：手动添加为标题 + 服务方 + 账号输入；预览/编辑为品牌头 + 字段行。
 * 三态共用同一套字段组件与间距、标签位置、只读呈现，是设计稿的验收点。
 */
@Component
export struct IdentitySection {
  @ObjectLink model: AccountFormModel;

  build() {
    Column({ space: 16 }) {
      if (this.model.isManualCreate()) {
        // 标题与其他字段同一层级选填，不设内部分割线
        NoteField({
          label: $r('app.string.ManualAdd_note'),
          placeholder: $r('app.string.ManualAdd_noteHint'),
          value: this.model.note,
          maxLength: NAME_MAX,
          onChange: (input: string) => {
            this.model.onNoteInput(input);
          },
          onInputFocus: () => {
            this.model.editing = true;
          },
          onInputBlur: () => {
            this.model.editing = false;
          }
        })

        IssuerField({
          issuer: this.model.issuer,
          missing: this.model.issuerMissing,
          onInput: (input: string) => {
            this.model.onIssuerInput(input);
          },
          onPick: (entry: BrandEntry) => {
            this.model.pickBrand(entry);
          },
          onClear: () => {
            this.model.clearIssuer();
          },
          onEditingChange: (editing: boolean) => {
            this.model.editing = editing;
          }
        })

        Column({ space: 6 }) {
          FormField({
            label: $r('app.string.ManualAdd_account'),
            placeholder: $r('app.string.ManualAdd_accountHint'),
            value: this.model.account,
            required: true,
            maxLength: ACCOUNT_MAX,
            enterKey: EnterKeyType.Done,
            onInputFocus: () => {
              this.model.editing = true;
            },
            onInputBlur: () => {
              this.model.editing = false;
            },
            onChange: (input: string) => {
              this.model.onAccountInput(input);
            }
          })

          if (this.model.accountMissing) {
            Text($r('app.string.ManualAdd_accountRequired'))
              .fontSize($r('app.float.fontCaption'))
              .fontColor($r('app.color.warning'))
              .width("100%")
              .padding({ left: 2 })
          }
        }
        .width("100%")
      } else {
        // 预览态（编辑与扫码/粘贴来源同构）：品牌头 + 发行方，标题可改，解析数据只读
        PreviewIdentity({
          issuer: this.model.issuer,
          account: this.model.account,
          note: this.model.note,
          maxLength: NAME_MAX,
          onChangeNote: (input: string) => {
            this.model.onNoteInput(input);
          },
          onInputFocus: () => {
            this.model.editing = true;
          },
          onInputBlur: () => {
            this.model.editing = false;
          }
        })
      }
    }
    .width("100%")
  }
}
