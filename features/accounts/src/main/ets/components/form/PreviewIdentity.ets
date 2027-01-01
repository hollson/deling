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

import { BrandAvatar } from '../BrandAvatar';
import { matchSite } from '../../common/BrandLogo';
import { NoteField } from './NoteField';
import { ReadonlyField } from './ReadonlyField';

/**
 * 预览/编辑态身份卡：品牌头沿用详情页规格（56 头像 + 17 Medium），标题复用手动页同款输入，
 * 账号与网址为只读字段盒，规格与 FormField 完全一致——仅解析内容由可写变只读，布局不变。
 * 手动、预览、编辑三态共用这套组件语言（设计稿验收点），不得另写一套。
 */
@Component
export struct PreviewIdentity {
  @Prop issuer: string = '';
  @Prop account: string = '';
  @Prop note: string = '';
  maxLength: number = 50;
  onChangeNote: (input: string) => void = () => {
  };
  onInputFocus: () => void = () => {
  };
  onInputBlur: () => void = () => {
  };

  /** 只读身份的头像标签：优先按服务方匹配品牌图 */
  private identityLabel(): string {
    return this.issuer.length > 0 ? this.issuer : this.account;
  }

  build() {
    Column({ space: 16 }) {
      Row() {
        // 与详情页同源的品牌图：按服务方匹配，服务方为空时退回账号首字母头像
        BrandAvatar({ label: this.identityLabel(), avatarSize: 56 })

        Text(this.issuer.length > 0 ? this.issuer : "—")
          .fontSize($r('app.float.fontTitle'))
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.primaryText'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
          .margin({ left: 12 })
      }
      .width("100%")
      .alignItems(VerticalAlign.Center)

      NoteField({
        label: $r('app.string.ManualAdd_note'),
        placeholder: $r('app.string.ManualAdd_noteHint'),
        value: this.note,
        maxLength: this.maxLength,
        onChange: (input: string) => {
          this.onChangeNote(input);
        },
        onInputFocus: () => {
          this.onInputFocus();
        },
        onInputBlur: () => {
          this.onInputBlur();
        }
      })

      ReadonlyField({ label: $r('app.string.ManualAdd_account'), value: this.account, multiLine: false })

      // 官网只从品牌表取，匹配不到就不显示，与详情页同一规则，避免猜错域名
      if (matchSite(this.identityLabel()).length > 0) {
        ReadonlyField({ label: $r('app.string.AccountDetail_site'), value: matchSite(this.identityLabel()), multiLine: false })
      }
    }
    .width("100%")
  }
}
