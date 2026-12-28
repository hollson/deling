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

import { window } from '@kit.ArkUI';
import { AppButton } from "ui";
import { LegalDocView } from "settings";

/**
 * 首启引导：三页一特性（开源 / 免费 / 安全），左右滑动切换。
 * 版面上下分区：上半是带渐变的海报区，只放主图与页名；下半是白底信息区，放卖点、进度点与操作。
 * 页名三页同位置，收在海报下部居中，靠字距与投影做出海报字，不引字体文件。
 * 前两页只有进度点与「跳过」，末页才出条款与主按钮，避免一路按「下一步」。
 * 图形全部用容器、圆角、渐变与 SVG 路径拼成，不引位图：省体积，换密度也不糊边。
 * 隐私政策与用户协议在本页上滑面板打开——本组件挂在 Navigation 之外，推路由没有容器承接。
 * 深色海报页需要浅色状态栏图标，翻到浅色页与进入应用后都要换回深色，否则状态栏看不清。
 */
@Component
export struct OnboardingView {
  onConfirm: () => void = () => {
  };
  onCancel: () => void = () => {
  };

  @State current: number = 0;
  @State showLegal: boolean = false;
  @State legalKind: string = "privacy";

  private swiperController: SwiperController = new SwiperController();
  private readonly pageCount: number = 3;
  private readonly posterGradient: Array<[ResourceColor, number]> = [
    ['#0B5DA8', 0.0], ['#0067C0', 0.46], ['#3E93DC', 1.0]
  ];

  aboutToAppear(): void {
    this.setStatusBarLight(true);
  }

  private setStatusBarLight(light: boolean): void {
    const hostContext = this.getUIContext().getHostContext();
    if (!hostContext) {
      return;
    }
    window.getLastWindow(hostContext).then((win: window.Window) => {
      win.setWindowSystemBarProperties({
        statusBarContentColor: light ? '#FFFFFF' : '#0A0A0A'
      }).catch(() => {
        // 状态栏配色失败只影响图标对比度，不阻断引导流程
      });
    }).catch(() => {
    });
  }

  private legalTitle(): Resource {
    return this.legalKind === "privacy"
      ? $r('app.string.Onboarding_privacy')
      : $r('app.string.Onboarding_agreement');
  }

  private openLegal(kind: string): void {
    this.legalKind = kind;
    this.showLegal = true;
  }

  private finish(): void {
    this.setStatusBarLight(false);
    this.onConfirm();
  }

  @Builder
  private skipText() {
    Text($r('app.string.Onboarding_skip'))
      .fontSize(13)
      .fontColor(this.current === 1 ? '#7A8798' : '#B8FFFFFF')
      .padding({ left: 12, right: 12, top: 8, bottom: 8 })
      .margin({ top: 48, right: 12 })
      // 跳过只翻到末页，不代替用户同意条款
      .onClick(() => this.swiperController.changeIndex(this.pageCount - 1))
  }

  // 装饰环：固定直径的圆形边框，不做命中测试
  @Builder
  private ring(size: number, color: string) {
    Column()
      .width(size)
      .height(size)
      .borderRadius(size / 2)
      .border({ width: 1, color: color })
      .hitTestBehavior(HitTestMode.None)
  }

  // 海报页名：拉开字距加轻投影，两个汉字读起来像海报字而不是正文标题
  @Builder
  private pageName(tag: Resource, onDark: boolean) {
    Column() {
      Text(tag)
        .fontSize(30)
        .fontWeight(700)
        .letterSpacing(10)
        .fontColor(onDark ? '#F2FFFFFF' : '#0B5DA8')
        .textShadow({ radius: 22, color: '#38001429', offsetX: 0, offsetY: 8 })
    }
    .width('100%')
    .height('100%')
    // 字距在末字之后也占位，左内边距把光学居中补回来
    .padding({ left: 10, bottom: 16 })
    .justifyContent(FlexAlign.End)
    .alignItems(HorizontalAlign.Center)
    .hitTestBehavior(HitTestMode.None)
  }

  @Builder
  private copyBlock(title: Resource, content: Resource) {
    Column() {
      Text(title)
        .fontSize(22)
        .fontWeight(600)
        .lineHeight(32)
        .maxLines(1)
        .fontColor('#1F2329')
        .textAlign(TextAlign.Center)
        .width('100%')

      Text(content)
        .fontSize(13)
        .lineHeight(22)
        .fontColor($r('app.color.secondaryText'))
        .textAlign(TextAlign.Center)
        .width('100%')
        .margin({ top: 10 })
    }
    .width('100%')
    .padding({ left: 30, right: 30 })
    .margin({ top: 28 })
    .alignItems(HorizontalAlign.Center)
  }

  // 下半信息区：两页卖点共用白底 + 文案 + 进度点，末页结构不同另写
  @Builder
  private infoArea(title: Resource, content: Resource) {
    Column() {
      this.copyBlock(title, content)

      Blank()

      this.indicator()
    }
    .width('100%')
    .layoutWeight(1)
    .backgroundColor($r('app.color.background'))
    .alignItems(HorizontalAlign.Center)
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
    .margin({ bottom: 30 })
  }

  // 页一 海报：玻璃质感的代码窗，算法与存储实现摆在明面上
  @Builder
  private codeWindow() {
    Column() {
      Row({ space: 5 }) {
        Column().width(7).height(7).borderRadius(3.5).backgroundColor('#4DFFFFFF')
        Column().width(7).height(7).borderRadius(3.5).backgroundColor('#4DFFFFFF')
        Column().width(7).height(7).borderRadius(3.5).backgroundColor('#4DFFFFFF')
        Blank()
        Text('totp.ts')
          .fontSize(10.5)
          .fontColor('#73FFFFFF')
      }
      .width('100%')
      .padding({ left: 15, right: 15, top: 13, bottom: 11 })
      .border({ width: { bottom: 1 }, color: '#24FFFFFF' })

      Column() {
        Text() {
          Span('export const').fontColor('#A6D4F5')
          Span(' totp ').fontColor(Color.White)
          Span('= (secret) =>').fontColor('#80FFFFFF')
        }
        .fontSize(12)
        .lineHeight(27)
        .width('100%')

        Text() {
          Span('hmac').fontColor(Color.White)
          Span('(secret, step(now))').fontColor('#80FFFFFF')
        }
        .fontSize(12)
        .lineHeight(27)
        .padding({ left: 10 })
        .width('100%')

        Text() {
          Span('// no network · no cloud').fontColor('#66FFFFFF')
        }
        .fontSize(12)
        .lineHeight(27)
        .width('100%')
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 16, bottom: 18 })
      .alignItems(HorizontalAlign.Start)
    }
    .width(306)
    .borderRadius(20)
    .backgroundColor('#1AFFFFFF')
    .border({ width: 1, color: '#47FFFFFF' })
  }

  @Builder
  private openPage() {
    Column() {
      Stack({ alignContent: Alignment.Center }) {
        this.ring(372, '#1CFFFFFF')
        this.ring(290, '#1CFFFFFF')

        // 主图整体上移，把海报下部的页名位置让出来
        Column() {
          this.codeWindow()

          Text($r('app.string.Onboarding_source_tag'))
            .fontSize(11)
            .letterSpacing(2)
            .fontColor('#8CFFFFFF')
            .margin({ top: 18 })
        }
        .alignItems(HorizontalAlign.Center)
        .margin({ bottom: 56 })

        this.pageName($r('app.string.Onboarding_open_tag'), true)
      }
      .width('100%')
      .height('52%')
      .padding({ top: 44 })
      .linearGradient({ angle: 155, colors: this.posterGradient })
      .clip(true)

      this.infoArea($r('app.string.Onboarding_open_title'), $r('app.string.Onboarding_open_content'))
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  private chip(label: Resource) {
    Text(label)
      .fontSize(11.5)
      .fontColor('#0B5DA8')
      .padding({ left: 12, right: 12, top: 6, bottom: 6 })
      .backgroundColor(Color.White)
      .border({ width: 1, color: '#CDE2F4' })
      .borderRadius(999)
  }

  // 页二 海报：环心一枚价格盘，¥0 是这一页唯一要说的事
  @Builder
  private priceDisk() {
    Column() {
      Text('¥')
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.brandPrimary'))

      Text('0')
        .fontSize(64)
        .fontWeight(600)
        .letterSpacing(-3)
        .fontColor($r('app.color.brandPrimary'))

      Text($r('app.string.Onboarding_price_sub'))
        .fontSize(10.5)
        .fontColor('#7A8798')
    }
    .width(150)
    .height(150)
    .borderRadius(75)
    .backgroundColor(Color.White)
    .border({ width: 1, color: '#E2EEF9' })
    .shadow({ radius: 26, color: '#4D003C78', offsetY: 13 })
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  private freePage() {
    Column() {
      Stack({ alignContent: Alignment.Center }) {
        Column()
          .width(400)
          .height(400)
          .radialGradient({
            center: [200, 200],
            radius: 200,
            colors: [['#260067C0', 0.0], ['#000067C0', 1.0]]
          })
          .hitTestBehavior(HitTestMode.None)

        this.ring(372, '#330067C0')
        this.ring(290, '#330067C0')

        Column() {
          this.priceDisk()

          Row({ space: 8 }) {
            this.chip($r('app.string.Onboarding_chip_ad'))
            this.chip($r('app.string.Onboarding_chip_iap'))
            this.chip($r('app.string.Onboarding_chip_stats'))
          }
          .margin({ top: 22 })
        }
        .alignItems(HorizontalAlign.Center)
        .margin({ bottom: 56 })

        this.pageName($r('app.string.Onboarding_free_tag'), false)
      }
      .width('100%')
      .height('52%')
      .padding({ top: 44 })
      .linearGradient({
        angle: 180,
        colors: [['#E4F1FC', 0.0], ['#FFFFFF', 0.5], ['#D3E7F8', 1.0]]
      })
      .clip(true)

      this.infoArea($r('app.string.Onboarding_free_title'), $r('app.string.Onboarding_free_content'))
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  private digitCell() {
    Column()
      .width(25)
      .height(30)
      .borderRadius(7)
      .backgroundColor('#38FFFFFF')
      .border({ width: 1, color: '#29FFFFFF' })
  }

  // 页三 海报：盾里一部手机，把"密钥留在本机"画成能看懂的形状
  @Builder
  private safePage() {
    Column() {
      Stack({ alignContent: Alignment.Center }) {
        this.ring(360, '#1CFFFFFF')
        this.ring(284, '#1CFFFFFF')

        Stack({ alignContent: Alignment.Center }) {
          Shape() {
            Path({
              commands: 'M12 1.9 L3.4 5 L3.4 11.9 C3.4 17.1 7 21.8 12 23.3 C17 21.8 20.6 17.1 20.6 11.9 L20.6 5 Z'
            })
              .fill('#1AFFFFFF')
              .stroke('#57FFFFFF')
              .strokeWidth(0.6)
          }
          .width(214)
          .height(214)
          .viewPort({ x: 0, y: 0, width: 24, height: 24 })

          Column() {
            Column({ space: 6 }) {
              Row({ space: 6 }) {
                this.digitCell()
                this.digitCell()
                this.digitCell()
              }

              Row({ space: 6 }) {
                this.digitCell()
                this.digitCell()
                this.digitCell()
              }
            }
            .padding(9)
          }
          .width(114)
          .height(186)
          .borderRadius(22)
          .backgroundColor('#0FFFFFFF')
          .border({ width: 2, color: '#9EFFFFFF' })
          .justifyContent(FlexAlign.Center)

          Column() {
            SymbolGlyph($r('sys.symbol.lock_shield'))
              .fontSize(20)
              .fontColor([$r('app.color.brandPrimary')])
          }
          .width(44)
          .height(44)
          .borderRadius(22)
          .backgroundColor(Color.White)
          .shadow({ radius: 14, color: '#33000000', offsetY: 5 })
          .offset({ x: 62, y: 64 })
        }
        .width(214)
        .height(214)
        .margin({ bottom: 56 })

        this.pageName($r('app.string.Onboarding_safe_tag'), true)
      }
      .width('100%')
      .height('50%')
      .padding({ top: 44 })
      .linearGradient({ angle: 155, colors: this.posterGradient })
      .clip(true)

      Column() {
        this.copyBlock($r('app.string.Onboarding_safe_title'), $r('app.string.Onboarding_safe_content'))

        Blank()

        Text() {
          Span($r('app.string.Onboarding_terms_prefix'))
          Span($r('app.string.Onboarding_agreement_link'))
            .fontColor($r('app.color.brandPrimary'))
            .decoration({ type: TextDecorationType.Underline, color: '#590067C0' })
            .onClick(() => this.openLegal('agreement'))
          Span($r('app.string.Onboarding_terms_and'))
          Span($r('app.string.Onboarding_privacy_link'))
            .fontColor($r('app.color.brandPrimary'))
            .decoration({ type: TextDecorationType.Underline, color: '#590067C0' })
            .onClick(() => this.openLegal('privacy'))
        }
        .fontSize(12.5)
        .lineHeight(21)
        .fontColor('#8A94A6')
        .textAlign(TextAlign.Center)
        .width('100%')
        .margin({ bottom: 18 })

        AppButton({
          label: $r('app.string.Onboarding_accept'),
          variant: 'primary',
          buttonSize: 'XL',
          onTap: () => this.finish()
        })

        Text($r('app.string.Onboarding_decline'))
          .fontSize(12)
          .fontColor('#9AA4B2')
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .margin({ top: 8 })
          .onClick(() => this.onCancel())
      }
      .width('100%')
      .layoutWeight(1)
      .padding({ left: 24, right: 24, bottom: 22 })
      .backgroundColor($r('app.color.background'))
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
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
    Stack({ alignContent: Alignment.TopStart }) {
      Swiper(this.swiperController) {
        this.openPage()
        this.freePage()
        this.safePage()
      }
      .index(this.current)
      .loop(false)
      .indicator(false)
      .duration(280)
      .width('100%')
      .height('100%')
      .onChange((index: number) => {
        this.current = index;
        // 只有第二页海报是浅色，状态栏图标随之换深
        this.setStatusBarLight(index !== 1);
      })

      if (this.current < this.pageCount - 1) {
        this.skipText()
      }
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
