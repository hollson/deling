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

import { sanitizeName } from "utils";
import { BRAND_LIST, BrandEntry, brandDisplayName, filterBrands } from "../../common/BrandLogo";
import { NAME_MAX } from "../../common/AccountFormModel";
import { BrandAvatar } from "../BrandAvatar";
import { FormLabel } from "./FormLabel";

/** 候选品牌逻辑自包含：候选列表、展开态与浮层宽度都不上抛，页面只接收归正结果 */
@Component
export struct IssuerField {
  @Prop issuer: string = "";
  @Prop missing: boolean = false;
  onInput: (input: string) => void = (_input: string) => {
  };
  onPick: (entry: BrandEntry) => void = (_entry: BrandEntry) => {
  };
  onClear: () => void = () => {
  };
  onEditingChange: (editing: boolean) => void = (_editing: boolean) => {
  };
  @State candidates: BrandEntry[] = [];
  @State candidatesOpen: boolean = false;
  /** 服务方字段实测宽度，浮层按它出宽，避免按屏幕宽算越界 */
  @State issuerWidth: number = 0;

  /** 边打边选：按本次输入过滤候选，不能读 @Prop issuer（同步到子组件晚于 onChange） */
  private syncCandidates(keyword: string): void {
    this.candidates = filterBrands(keyword);
    this.candidatesOpen = this.candidates.length > 0;
  }

  /** 收起候选浮层并清空暂存列表：选中或清空后由父级改写 issuer，本地候选不能残留 */
  private closeCandidates(): void {
    this.candidates = [];
    this.candidatesOpen = false;
  }

  private toggleCandidates(): void {
    if (this.candidatesOpen) {
      this.candidatesOpen = false;
      return;
    }
    this.candidates = filterBrands(this.issuer);
    if (this.candidates.length === 0) {
      this.candidates = BRAND_LIST;
    }
    this.candidatesOpen = true;
  }

  // 候选浮层：非空输入时顶部一行清空，其余品牌滚动列表
  @Builder
  CandidatePopup() {
    Column() {
      if (this.issuer.length > 0) {
        Row() {
          Text($r('app.string.ManualAdd_issuerClear'))
            .fontSize($r('app.float.fontBody'))
            .fontColor($r('app.color.brandPrimary'))
        }
        .width("100%")
        .height(44)
        .justifyContent(FlexAlign.End)
        .padding({ right: 14 })
        .border({ width: { bottom: 0.5 }, color: $r('app.color.divider') })
        .onClick(() => {
          this.closeCandidates();
          this.onClear();
        })
      }

      Scroll() {
        Column() {
          ForEach(this.candidates, (entry: BrandEntry) => {
            Row() {
              BrandAvatar({ label: brandDisplayName(entry), avatarSize: 24 })

              Text(brandDisplayName(entry))
                .fontSize($r('app.float.fontEmphasis'))
                .fontColor($r('app.color.primaryText'))
                .margin({ left: 10 })
            }
            .width("100%")
            .height(52)
            .padding({ left: 14, right: 14 })
            .border({ width: { bottom: 0.5 }, color: $r('app.color.divider') })
            .onClick(() => {
              this.closeCandidates();
              this.onPick(entry);
            })
          }, (entry: BrandEntry) => entry.resource)
        }
        .width("100%")
      }
      .width("100%")
      // 高度随候选条数自适应，只留约六成屏高的安全上限，超出才滚动
      .constraintSize({ maxHeight: 460 })
      .scrollBar(BarState.Off)
      .align(Alignment.Top)
    }
    .width("100%")
  }

  // 下拉 + 输入：点箭头看品牌全量，输入即过滤
  build() {
    Column({ space: 8 }) {
      FormLabel({ label: $r('app.string.ManualAdd_issuer'), required: true })

      Stack({ alignContent: Alignment.End }) {
        TextInput({ text: this.issuer, placeholder: $r('app.string.ManualAdd_issuerHint') })
          .width("100%")
          .height(44)
          .padding({ left: 14, right: 44 })
          .maxLength(NAME_MAX)
          .fontSize($r('app.float.fontEmphasis'))
          .fontColor($r('app.color.primaryText'))
          .backgroundColor($r('app.color.fieldBackground'))
          .borderRadius($r('app.float.radiusInput'))
          .caretColor($r('app.color.brandPrimary'))
          .placeholderColor($r('app.color.placeholder'))
          .enterKeyType(EnterKeyType.Next)
          .onFocus(() => {
            this.onEditingChange(true);
          })
          .onBlur(() => {
            this.onEditingChange(false);
          })
          .onChange((input: string) => {
            const value: string = sanitizeName(input, NAME_MAX);
            this.onInput(value);
            this.syncCandidates(value);
          })

        // 下拉指示：chevron_down 原生朝下，展开翻 180°；次级色保证可发现，热区撑到 44 高
        SymbolGlyph($r('sys.symbol.chevron_down'))
          .fontSize(18)
          .fontColor([$r('app.color.secondaryText')])
          .rotate({ angle: this.candidatesOpen ? 180 : 0 })
          .padding({ left: 12, right: 14 })
          .height(44)
          .onClick(() => {
            this.toggleCandidates();
          })
      }
      .width("100%")
      .onAreaChange((_old: Area, area: Area) => {
        this.issuerWidth = Number(area.width);
      })
      // 浮层覆盖在字段下方，宽度取实测字段宽，不推挤下面的账号与密钥
      .bindPopup(this.candidatesOpen, {
        builder: this.CandidatePopup,
        placement: Placement.Bottom,
        popupColor: Color.White,
        enableArrow: false,
        radius: 12,
        width: this.issuerWidth,
        onStateChange: (event) => {
          if (!event.isVisible) {
            this.candidatesOpen = false;
          }
        }
      })

      if (this.missing) {
        Text($r('app.string.ManualAdd_issuerRequired'))
          .fontSize($r('app.float.fontCaption'))
          .fontColor($r('app.color.warning'))
          .width("100%")
          .padding({ left: 2 })
      }
    }
    .width("100%")
    .alignItems(HorizontalAlign.Start)
  }
}
