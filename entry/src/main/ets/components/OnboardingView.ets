/*
 * Copyright (c) 2024 Hollson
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

import { AppButton } from "ui";
import { LegalDocView } from "settings";

/**
 * 首启引导：两页卖点 + 一页合规确认，左右滑动切换，底部操作区常驻。
 * 图形全部用容器、圆角、渐变与系统符号拼成，不引位图——省体积，也不会在不同密度下糊边。
 * 隐私政策与用户协议在本页上滑面板中打开：本组件挂在 Navigation 之外，推路由没有容器承接。
 */
@Component
export struct OnboardingView {
  onConfirm: () => void = () => {};
  onCancel: () => void = () => {};

  @State current: number = 0;
  @State agreed: boolean = false;
  @State showLegal: boolean = false;
  @State legalKind: string = "privacy";

  private swiperController: SwiperController = new SwiperController();
  private readonly pageCount: number = 3;

  private legalTitle(): Resource {
    return this.legalKind === "privacy"
      ? $r('app.string.Onboarding_privacy')
      : $r('app.string.Onboarding_agreement');
  }

  private openLegal(kind: string): void {
    this.legalKind = kind;
    this.showLegal = true;
  }

  @Builder
  private digitCell() {
    Column()
      .width(34)
      .height(40)
      .borderRadius(9)
      .backgroundColor('#F1F6FB')
  }

  // 页一：一张验证码卡（两行三位一段）+ 一枚锁徽章，点出"验证码只在本地"
  @Builder
  private offlinePage() {
    Column() {
      Stack({ alignContent: Alignment.Center }) {
        Column()
          .width('100%')
          .height('100%')
          .linearGradient({
            angle: 160,
            colors: [['#EAF3FC', 0.0], ['#F7FBFE', 0.6], ['#FFFFFF', 1.0]]
          })

        Column()
          .width(280)
          .height(280)
          .borderRadius(140)
          .backgroundColor('#0D0067C0')
          .offset({ x: -86, y: -104 })

        Column()
          .width(180)
          .height(180)
          .borderRadius(90)
          .backgroundColor('#0A0067C0')
          .offset({ x: 104, y: 96 })

        Column({ space: 8 }) {
          Row({ space: 7 }) {
            this.digitCell()
            this.digitCell()
            this.digitCell()
          }

          Row({ space: 7 }) {
            this.digitCell()
            this.digitCell()
            this.digitCell()
          }
        }
        .padding(16)
        .borderRadius(20)
        .backgroundColor($r('app.color.background'))
        .border({ width: 1, color: '#E8F0F8' })
        .shadow({ radius: 28, color: '#1A0067C0', offsetY: 12 })
        .offset({ x: -10, y: 6 })

        Column() {
          SymbolGlyph($r('sys.symbol.lock_shield'))
            .fontSize(24)
            .fontColor([$r('app.color.brandPrimary')])
        }
        .width(52)
        .height(52)
        .borderRadius(26)
        .backgroundColor($r('app.color.background'))
        .border({ width: 1, color: '#E8F0F8' })
        .shadow({ radius: 18, color: '#1F0067C0', offsetY: 6 })
        .offset({ x: 88, y: -68 })
      }
      .width('100%')
      .height('44%')
      .clip(true)

      this.textBlock($r('app.string.Onboarding_safe_tag'), $r('app.string.Onboarding_safe_title'),
        $r('app.string.Onboarding_safe_content'))
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  private chipRow(label: Resource) {
    Row({ space: 10 }) {
      Stack({ alignContent: Alignment.Center }) {
        Column()
          .width(18)
          .height(18)
          .borderRadius(9)
          .backgroundColor('#1A0067C0')
        SymbolGlyph($r('sys.symbol.checkmark'))
          .fontSize(11)
          .fontColor([$r('app.color.brandPrimary')])
      }

      Text(label)
        .fontSize(13)
        .fontColor($r('app.color.primaryText'))
    }
    .width('100%')
    .padding({ top: 7, bottom: 7 })
  }

  // 页二：三张卡叠放，前卡列三条"没有"，把开源免费说成人话
  @Builder
  private openPage() {
    Column() {
      Stack({ alignContent: Alignment.Center }) {
        Column()
          .width('100%')
          .height('100%')
          .linearGradient({
            angle: 200,
            colors: [['#F2F8FE', 0.0], ['#FFFFFF', 0.7], ['#EFF6FD', 1.0]]
          })

        Column()
          .width(190)
          .height(96)
          .borderRadius(18)
          .backgroundColor('#0D0067C0')
          .rotate({ angle: -9 })
          .offset({ x: -8, y: -58 })

        Column()
          .width(190)
          .height(96)
          .borderRadius(18)
          .backgroundColor('#120067C0')
          .rotate({ angle: 7 })
          .offset({ x: 12, y: 62 })

        Column({ space: 2 }) {
          this.chipRow($r('app.string.Onboarding_chip_ad'))
          this.chipRow($r('app.string.Onboarding_chip_iap'))
          this.chipRow($r('app.string.Onboarding_chip_stats'))
        }
        .width(182)
        .padding({ left: 18, right: 18, top: 12, bottom: 12 })
        .borderRadius(18)
        .backgroundColor($r('app.color.background'))
        .border({ width: 1, color: '#E8F0F8' })
        .shadow({ radius: 28, color: '#1A0067C0', offsetY: 12 })
      }
      .width('100%')
      .height('44%')
      .clip(true)

      this.textBlock($r('app.string.Onboarding_open_tag'), $r('app.string.Onboarding_open_title'),
        $r('app.string.Onboarding_open_content'))
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  private textBlock(tag: Resource, title: Resource, content: Resource) {
    Column({ space: 12 }) {
      Text(tag)
        .fontSize(12)
        .letterSpacing(1.6)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.brandPrimary'))
      Text(title)
        .fontSize(22)
        .fontWeight(FontWeight.Medium)
        .lineHeight(32)
        .fontColor($r('app.color.primaryText'))
      Text(content)
        .fontSize(14)
        .lineHeight(24)
        .fontColor($r('app.color.secondaryText'))
        .width('94%')
      Blank()
    }
    .width('100%')
    .layoutWeight(1)
    .padding({ left: 32, right: 32, top: 24 })
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Start)
  }

  // 页三：合规确认
  @Builder
  private legalRow(icon: Resource, title: Resource, desc: Resource, kind: string) {
    Row({ space: 12 }) {
      Stack({ alignContent: Alignment.Center }) {
        Column()
          .width(36)
          .height(36)
          .borderRadius(18)
          .backgroundColor('#1A0067C0')
        SymbolGlyph(icon)
          .fontSize(19)
          .fontColor([$r('app.color.brandPrimary')])
      }

      Column({ space: 2 }) {
        Text(title)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.primaryText'))
        Text(desc)
          .fontSize(12)
          .fontColor($r('app.color.secondaryText'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      SymbolGlyph($r('sys.symbol.chevron_right'))
        .fontSize(14)
        .fontColor(['#BFBFBF'])
    }
    .width('100%')
    .padding({ top: 14, bottom: 14 })
    .onClick(() => this.openLegal(kind))
  }

  @Builder
  private confirmPage() {
    Column() {
      Column({ space: 12 }) {
        Image($r('app.media.app_icon'))
          .width(56)
          .height(56)
          .borderRadius(14)

        Text($r('app.string.Onboarding_confirm_title'))
          .fontSize(22)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.primaryText'))
          .margin({ top: 4 })

        Text($r('app.string.Onboarding_confirm_content'))
          .fontSize(14)
          .lineHeight(23)
          .fontColor($r('app.color.secondaryText'))
          .width('100%')
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column() {
        this.legalRow($r('sys.symbol.lock_shield'), $r('app.string.Onboarding_privacy'),
          $r('app.string.Onboarding_privacy_desc'), "privacy")
        Divider()
          .strokeWidth(0.5)
          .color('#E3E9F0')
          .margin({ left: 48 })
        this.legalRow($r('sys.symbol.doc_text'), $r('app.string.Onboarding_agreement'),
          $r('app.string.Onboarding_agreement_desc'), "agreement")
      }
      .width('100%')
      .margin({ top: 24 })
      .padding({ left: 16, right: 16 })
      .borderRadius(16)
      .backgroundColor($r('app.color.background'))
      .border({ width: 1, color: '#E3E9F0' })
      .shadow({ radius: 12, color: '#0D000000', offsetY: 4 })

      Row({ space: 10 }) {
        Stack({ alignContent: Alignment.Center }) {
          Column()
            .width(21)
            .height(21)
            .borderRadius(10.5)
            .backgroundColor(this.agreed ? $r('app.color.brandPrimary') : Color.Transparent)
            .border({
              width: 1.5,
              color: this.agreed ? $r('app.color.brandPrimary') : '#C7CDD6'
            })
          if (this.agreed) {
            SymbolGlyph($r('sys.symbol.checkmark'))
              .fontSize(13)
              .fontColor([Color.White])
          }
        }

        Text($r('app.string.Onboarding_agree_text'))
          .fontSize(13)
          .lineHeight(20)
          .fontColor($r('app.color.secondaryText'))
          .layoutWeight(1)
      }
      .width('100%')
      .margin({ top: 20 })
      .onClick(() => {
        this.agreed = !this.agreed;
      })

      Blank()
    }
    .width('100%')
    .height('100%')
    .padding({ left: 24, right: 24, top: 56 })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  private indicator() {
    Row({ space: 6 }) {
      ForEach([0, 1, 2], (index: number) => {
        Column()
          .height(6)
          .width(index === this.current ? 20 : 6)
          .borderRadius(3)
          .backgroundColor(index === this.current ? $r('app.color.brandPrimary') : '#DCE1E8')
      }, (index: number) => String(index))
    }
    .width('100%')
    .height(10)
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  private legalSheet() {
    LegalDocView({
      body: this.legalKind === "privacy"
        ? $r('app.string.PrivacyPolicy_body')
        : $r('app.string.UserAgreement_body')
    })
  }

  build() {
    Column() {
      Swiper(this.swiperController) {
        this.offlinePage()
        this.openPage()
        this.confirmPage()
      }
      .index(this.current)
      .loop(false)
      .indicator(false)
      .layoutWeight(1)
      .onChange((index: number) => {
        this.current = index;
      })

      Column({ space: 14 }) {
        this.indicator()

        Row() {
          if (this.current < this.pageCount - 1) {
            AppButton({
              label: $r('app.string.Onboarding_skip'),
              variant: 'text',
              buttonSize: 'XL',
              emphasized: false,
              onTap: () => {
                this.swiperController.changeIndex(this.pageCount - 1);
              }
            })
              .width('36%')

            Blank()

            AppButton({
              label: $r('app.string.Onboarding_next'),
              variant: 'primary',
              buttonSize: 'XL',
              onTap: () => {
                this.swiperController.changeIndex(this.current + 1);
              }
            })
              .width('56%')
          } else {
            AppButton({
              label: $r('app.string.Disclaimer_cancel'),
              variant: 'text',
              buttonSize: 'XL',
              emphasized: false,
              labelColor: $r('app.color.secondaryText'),
              onTap: () => this.onCancel()
            })
              .width('36%')

            Blank()

            AppButton({
              label: $r('app.string.Disclaimer_confirm'),
              variant: 'primary',
              buttonSize: 'XL',
              usable: this.agreed,
              onTap: () => this.onConfirm()
            })
              .width('56%')
          }
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      }
      .width('100%')
      .padding({ left: 24, right: 24, top: 10, bottom: 20 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.background'))
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
    .bindSheet($$this.showLegal, this.legalSheet(), {
      detents: [SheetSize.MEDIUM, SheetSize.LARGE],
      showClose: true,
      dragBar: true,
      backgroundColor: $r('app.color.background'),
      title: { title: this.legalTitle() }
    })
  }
}
