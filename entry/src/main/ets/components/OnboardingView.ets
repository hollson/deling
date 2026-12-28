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

interface OnboardingSlide {
  icon: Resource;
  title: Resource;
  content: Resource;
}

@Component
export struct OnboardingView {
  @Consume('pathStack') pathStack: NavPathStack;
  onConfirm: () => void = () => {};
  onCancel: () => void = () => {};
  @State current: number = 0;

  private swiperController: SwiperController = new SwiperController();

  private readonly slideCount: number = 3;

  private slides: OnboardingSlide[] = [
    {
      icon: $r('sys.symbol.lock_shield'),
      title: $r('app.string.Onboarding_safe_title'),
      content: $r('app.string.Onboarding_safe_content')
    },
    {
      icon: $r('sys.symbol.doc_text'),
      title: $r('app.string.Onboarding_open_title'),
      content: $r('app.string.Onboarding_open_content')
    },
    {
      icon: $r('sys.symbol.checkmark_shield'),
      title: $r('app.string.Onboarding_simple_title'),
      content: $r('app.string.Onboarding_simple_content')
    }
  ];

  private openPage(name: string): void {
    try {
      this.pathStack.pushPath({ name: name })
    } catch (e) {
    }
  }

  @Builder
  private slidePage(slide: OnboardingSlide) {
    Column() {
      SymbolGlyph(slide.icon)
        .fontSize(72)
        .fontColor([$r('app.color.brandPrimary')])
      Text(slide.title)
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 28 })
      Text(slide.content)
        .fontSize(15)
        .fontColor(Color.Gray)
        .textAlign(TextAlign.Center)
        .margin({ top: 14 })
        .width('78%')
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  private confirmPage() {
    Column() {
      SymbolGlyph($r('sys.symbol.info_circle'))
        .fontSize(72)
        .fontColor([$r('app.color.brandPrimary')])
      Text($r('app.string.Onboarding_confirm_title'))
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 28 })
      Text($r('app.string.Onboarding_confirm_content'))
        .fontSize(15)
        .fontColor(Color.Gray)
        .textAlign(TextAlign.Center)
        .margin({ top: 14 })
        .width('78%')
      Row({ space: 16 }) {
        Text($r('app.string.Onboarding_privacy'))
          .fontSize(15)
          .fontColor($r('app.color.brandPrimary'))
          .onClick(() => this.openPage('PrivacyPolicy'))
        Text($r('app.string.Onboarding_agreement'))
          .fontSize(15)
          .fontColor($r('app.color.brandPrimary'))
          .onClick(() => this.openPage('UserAgreement'))
      }
      .margin({ top: 20 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  private indicator() {
    Row({ space: 8 }) {
      ForEach([0, 1, 2, 3], (i: number) => {
        Column()
          .width(i === this.current ? 8 : 6)
          .height(i === this.current ? 8 : 6)
          .borderRadius(i === this.current ? 4 : 3)
          .backgroundColor(i === this.current ? $r('app.color.brandPrimary') : '#D9D9D9')
      })
    }
    .margin({ bottom: 16 })
  }

  build() {
    Column() {
      Swiper(this.swiperController) {
        ForEach(this.slides, (slide: OnboardingSlide, index: number) => {
          this.slidePage(slide)
        }, (_: OnboardingSlide, index: number) => String(index))

        this.confirmPage()
      }
      .index(this.current)
      .loop(false)
      .indicator(false)
      .layoutWeight(1)
      .onChange((index: number) => {
        this.current = index
      })

      this.indicator()

      Row() {
        if (this.current < this.slideCount) {
          Button($r('app.string.Onboarding_skip'))
            .width('42%')
            .height(48)
            .type(ButtonType.Normal)
            .backgroundColor(Color.Transparent)
            .fontColor($r('app.color.brandPrimary'))
            .fontSize(15)
            .onClick(() => {
              this.swiperController.changeIndex(this.slideCount)
            })
          Blank()
          Button($r('app.string.Onboarding_next'))
            .width('42%')
            .height(48)
            .backgroundColor($r('app.color.brandPrimary'))
            .fontColor(Color.White)
            .fontSize(15)
            .borderRadius(24)
            .onClick(() => {
              this.swiperController.changeIndex(this.current + 1)
            })
        } else {
          Button($r('app.string.Disclaimer_cancel'))
            .width('42%')
            .height(48)
            .type(ButtonType.Normal)
            .backgroundColor(Color.Transparent)
            .fontColor(Color.Gray)
            .fontSize(15)
            .onClick(() => this.onCancel())
          Blank()
          Button($r('app.string.Disclaimer_confirm'))
            .width('42%')
            .height(48)
            .backgroundColor($r('app.color.brandPrimary'))
            .fontColor(Color.White)
            .fontSize(15)
            .borderRadius(24)
            .onClick(() => this.onConfirm())
        }
      }
      .width('100%')
      .padding({ left: 24, right: 24, bottom: 24 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.White)
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
  }
}
