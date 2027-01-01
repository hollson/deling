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

import {
  BRAND_ICONS,
  BrandEntry,
  fallbackColor,
  fallbackInitials,
  matchBrand
} from "../common/BrandLogo";

@Component
export struct BrandAvatar {
  @Prop @Watch('onLabelChange') label: string;
  @Prop avatarSize: number = 52;
  @State iconResource: Resource | null = null;
  @State iconFailed: boolean = false;

  private brand: BrandEntry | null = null;

  private get initialsFontSize(): number {
    return Math.round(this.avatarSize * 0.62);
  }

  private resolve(): void {
    this.brand = matchBrand(this.label);
    this.iconResource = this.brand ? (BRAND_ICONS[this.brand.resource] ?? null) : null;
    this.iconFailed = false;
  }

  aboutToAppear(): void {
    this.resolve();
  }

  private onLabelChange(): void {
    this.resolve();
  }

  @Builder
  private fallbackAvatar() {
    Stack({ alignContent: Alignment.Center }) {
      Text(fallbackInitials(this.label))
        .fontSize(this.initialsFontSize)
        .fontWeight(FontWeight.Bold)
        .fontColor(Color.White)
    }
    .width(this.avatarSize)
    .height(this.avatarSize)
    .borderRadius("50%")
    .clip(true)
    .backgroundColor(fallbackColor(this.label))
  }

  build() {
    if (this.iconResource && !this.iconFailed) {
      Image(this.iconResource)
        .width(this.avatarSize)
        .height(this.avatarSize)
        .borderRadius($r('app.float.TOTPView_ListItem_Avatar_cornerRadius'))
        .objectFit(ImageFit.Contain)
        .clip(true)
        .onError(() => {
          this.iconFailed = true;
        })
    } else {
      this.fallbackAvatar()
    }
  }
}
