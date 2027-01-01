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
 * 版面上下分区：上半是海报区（含 44vp 状态栏，首两页 392vp、安全页 380vp），只放大元素与页名；
 * 下半是白底信息区，放卖点、进度点与操作。
 * 页名三页同位置，收在海报下部居中：中文大字第二字半透明，下一行等宽英文。
 * 三页右上角统一「跳过」胶囊，前两页另有进度点，末页才出条款与主按钮，避免一路按「下一步」。
 * 图形全部用容器、圆角、渐变与路径拼成，不引位图：省体积，换密度也不糊边。
 * 隐私声明与用户协议在本页上滑面板打开——本组件挂在 Navigation 之外，推路由没有容器承接。
 * 三页海报均为蓝色底，状态栏图标始终浅色；进入应用后换回深色。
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
  private readonly statusBarHeight: number = 44;
  private readonly posterGradient: Array<[ResourceColor, number]> = [
    ['#0B5DA8', 0.0], [$r('app.color.brandPrimary'), 0.46], ['#3E93DC', 1.0]
  ];
  // 与一、三页同角度、同色系：仍是三页里最亮的一页，但去掉接近粉白的浅端，避免失衡
  private readonly freeGradient: Array<[ResourceColor, number]> = [
    ['#6DBBF0', 0.0], ['#3692DF', 0.46], ['#1572C4', 1.0]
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

  // 右上角半透明胶囊：相对安全区顶部 14vp（外层已 expandSafeArea，不再叠加状态栏高度）
  // 前两页跳到末页；末页不再给跳过，同意条款只能走「同意并继续」，两个出口并存会互相打架
  @Builder
  private skipText() {
    Text($r('app.string.Onboarding_skip'))
      .fontSize(12)
      .fontColor('#E6FFFFFF')
      .padding({ left: 13, right: 13, top: 7, bottom: 7 })
      .borderRadius(15)
      .backgroundColor('#24FFFFFF')
      .border({ width: 1, color: '#38FFFFFF' })
      .position({ top: 14, right: 24 })
      .onClick(() => {
        this.swiperController.changeIndex(this.pageCount - 1);
      })
  }

  // 中心光晕：白色 20% 渐隐，不做命中测试
  @Builder
  private glow(size: number, offsetY: number) {
    Column()
      .width(size)
      .height(size)
      .offset({ y: offsetY })
      .radialGradient({
        center: [size / 2, size / 2],
        radius: size / 2,
        colors: [['#33FFFFFF', 0.0], ['#00FFFFFF', 1.0]]
      })
      .hitTestBehavior(HitTestMode.None)
  }

  // 装饰环：固定直径的圆形边框，不做命中测试
  @Builder
  private ring(size: number, color: string, offsetY: number) {
    Column()
      .width(size)
      .height(size)
      .borderRadius(size / 2)
      .border({ width: 1, color: color })
      .offset({ y: offsetY })
      .hitTestBehavior(HitTestMode.None)
  }

  // 海报页名：拉开字距加轻投影，第二字半透明，下一行等宽英文
  @Builder
  private pageName(first: Resource, rest: Resource, en: Resource) {
    Column() {
      Row() {
        Text(first)
          .fontSize(30)
          .fontWeight(700)
          .letterSpacing(10)
          .fontColor('#F2FFFFFF')
          .textShadow({ radius: 22, color: '#38001429', offsetX: 0, offsetY: 8 })
        Text(rest)
          .fontSize(30)
          .fontWeight(700)
          .fontColor('#79FFFFFF')
          .textShadow({ radius: 22, color: '#38001429', offsetX: 0, offsetY: 8 })
      }
      .justifyContent(FlexAlign.Center)
      .padding({ left: 10 })

      Text(en)
        .fontSize(9.5)
        .letterSpacing(4)
        .fontColor('#6BFFFFFF')
        .fontFamily('monospace')
        .padding({ left: 4 })
        .margin({ top: 8 })
    }
    .width('100%')
    .height('100%')
    .padding({ bottom: 16 })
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
        .textAlign(TextAlign.Start)
        .width('100%')

      Text(content)
        .fontSize(14)
        .lineHeight(24)
        .fontColor($r('app.color.secondaryText'))
        .textAlign(TextAlign.Start)
        .width('94%')
        .margin({ top: 12 })
    }
    .width('100%')
    .padding({ left: 32, right: 32, top: 28 })
    .alignItems(HorizontalAlign.Start)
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
          .backgroundColor(index === this.current ? $r('app.color.brandPrimary') : '#D5DDE7')
      }, (index: number) => String(index))
    }
    .width('100%')
    .height(10)
    .justifyContent(FlexAlign.Center)
    .margin({ bottom: 24 })
  }

  // 页一 海报：深色代码窗 + 彩色语法高亮，算法摆在明面上
  @Builder
  private codeWindow() {
    Column() {
      Column()
        .width('100%')
        .height(1)
        .backgroundColor('#0FFFFFFF')

      Row({ space: 7 }) {
        Column().width(9).height(9).borderRadius(4.5).backgroundColor('#FF5F57')
        Column().width(9).height(9).borderRadius(4.5).backgroundColor('#FEBC2E')
        Column().width(9).height(9).borderRadius(4.5).backgroundColor('#28C840')
        Blank()
        Text('totp.ts')
          .fontSize(11.5)
          .fontColor('#8FA3BC')
          .fontFamily('monospace')
          .letterSpacing(0.3)
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 14, bottom: 14 })
      .backgroundColor('#162236')
      .border({ width: { bottom: 1 }, color: '#14FFFFFF' })

      Column() {
        Text() {
          Span('const ').fontColor('#C586C0')
          Span('totp').fontColor('#DCDCAA')
          Span(' = ').fontColor('#D4D4D4')
          Span('(').fontColor('#89DDFF')
          Span('secret').fontColor('#9CDCFE')
          Span(': ').fontColor('#89DDFF')
          Span('string').fontColor('#4EC9B0')
          Span(') =>').fontColor('#89DDFF')
        }
        .fontSize(13)
        .lineHeight(36)
        .width('100%')
        .fontFamily('monospace')

        Text() {
          Span('hotp').fontColor('#DCDCAA')
          Span('(').fontColor('#89DDFF')
          Span('secret').fontColor('#9CDCFE')
          Span(',').fontColor('#89DDFF')
          Span(' ').fontColor('#D4D4D4')
          Span('step').fontColor('#DCDCAA')
          Span('(').fontColor('#89DDFF')
          Span('now').fontColor('#9CDCFE')
          Span('))').fontColor('#89DDFF')
          Span(' ').fontColor('#D4D4D4')
          Span('// local').fontColor('#6A9955')
        }
        .fontSize(13)
        .lineHeight(36)
        .width('100%')
        .padding({ left: 15 })
        .fontFamily('monospace')

        Text() {
          Span('// no network · no cloud').fontColor('#6A9955')
        }
        .fontSize(13)
        .lineHeight(36)
        .width('100%')
        .fontFamily('monospace')
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 20, bottom: 22 })
      .alignItems(HorizontalAlign.Start)
    }
    .width(348)
    .borderRadius(22)
    .backgroundColor('#0E1726')
    .border({ width: 1, color: '#2EFFFFFF' })
    .shadow({ radius: 60, color: '#99000000', offsetY: 20 })
    .clip(true)
  }

  @Builder
  private openPage() {
    Column() {
      Stack({ alignContent: Alignment.Center }) {
        this.glow(400, -8)
        this.ring(372, '#1CFFFFFF', -8)
        this.ring(290, '#1CFFFFFF', -8)

        // 主图整体上移，把海报下部的页名位置让出来
        Column() {
          this.codeWindow()

          Text($r('app.string.Onboarding_source_tag'))
            .fontSize(11)
            .letterSpacing(2)
            .fontColor('#8CFFFFFF')
            .fontFamily('monospace')
            .margin({ top: 18 })
        }
        .alignItems(HorizontalAlign.Center)
        .margin({ bottom: 56 })

        this.pageName(
          $r('app.string.Onboarding_open_tag_a'),
          $r('app.string.Onboarding_open_tag_b'),
          $r('app.string.Onboarding_open_en')
        )
      }
      .width('100%')
      .height(this.statusBarHeight + 392)
      .padding({ top: this.statusBarHeight })
      .linearGradient({ angle: 155, colors: this.posterGradient })
      .clip(true)

      this.infoArea($r('app.string.Onboarding_open_title'), $r('app.string.Onboarding_open_content'))
    }
    .width('100%')
    .height('100%')
  }

  // 页二 海报：主题蓝 $0 概念卡（无芯片无卡号，只表达零元），下方细线引出一行卖点
  @Builder
  private freeCard() {
    Stack({ alignContent: Alignment.TopEnd }) {
      // 斜向高光
      Column()
        .width('100%')
        .height('100%')
        .linearGradient({
          angle: 118,
          colors: [['#33FFFFFF', 0.0], ['#0DFFFFFF', 0.36], ['#00FFFFFF', 0.58]]
        })
        .hitTestBehavior(HitTestMode.None)

      // 右下角淡圆环，呼应海报同心环
      Column()
        .width(180)
        .height(180)
        .borderRadius(90)
        .border({ width: 1, color: '#29FFFFFF' })
        .offset({ x: 64, y: 84 })
        .hitTestBehavior(HitTestMode.None)

      Column() {
        Text($r('app.string.Onboarding_free_card_tag'))
          .fontSize(10)
          .fontWeight(600)
          .letterSpacing(2.6)
          .fontColor('#C2FFFFFF')
          .fontFamily('monospace')

        Row() {
          Text('$')
            .fontSize(26)
            .fontWeight(400)
            .fontColor('#E6FFFFFF')
            .margin({ top: 12, right: 4 })
          Text('0')
            .fontSize(92)
            .fontWeight(300)
            .fontColor(Color.White)
            .letterSpacing(-4)
            .fontFamily('monospace')
        }
        .alignItems(VerticalAlign.Top)
        .margin({ top: -4 })
      }
      .width('100%')
      .height('100%')
      .padding({ left: 22, right: 22, top: 18, bottom: 20 })
      .justifyContent(FlexAlign.SpaceBetween)
      .alignItems(HorizontalAlign.Start)

      Text($r('app.string.Onboarding_free_card_note'))
        .fontSize(11)
        .letterSpacing(2.4)
        .fontColor('#D1FFFFFF')
        .position({ right: 22, bottom: 20 })
    }
    .width(288)
    .height(180)
    .borderRadius(22)
    .linearGradient({
      angle: 150,
      colors: [['#0B7FD6', 0.0], [$r('app.color.brandPrimary'), 0.55], ['#0B5DA8', 1.0]]
    })
    .border({ width: 1, color: '#8CFFFFFF' })
    .shadow({ radius: 54, color: '#75003064', offsetY: 30 })
    .clip(true)
    .rotate({ angle: -5 })
  }

  @Builder
  private freePage() {
    Column() {
      Stack({ alignContent: Alignment.TopStart }) {
        Column() {
          this.freeCard()

          Column() {
            Column()
              .width(34)
              .height(1)
              .backgroundColor('#8CFFFFFF')
              .margin({ bottom: 14 })

            Text() {
              Span($r('app.string.Onboarding_chip_ad'))
              Span(' · ').fontColor('#8CFFFFFF')
              Span($r('app.string.Onboarding_chip_iap'))
              Span(' · ').fontColor('#8CFFFFFF')
              Span($r('app.string.Onboarding_chip_stats'))
            }
            .fontSize(13)
            .letterSpacing(2)
            .fontColor('#EBFFFFFF')
            .textAlign(TextAlign.Center)
          }
          .margin({ top: 34 })
        }
        .width('100%')
        .margin({ top: 64 })
        .alignItems(HorizontalAlign.Center)

        this.pageName(
          $r('app.string.Onboarding_free_tag_a'),
          $r('app.string.Onboarding_free_tag_b'),
          $r('app.string.Onboarding_free_en')
        )
      }
      .width('100%')
      .height(this.statusBarHeight + 392)
      .padding({ top: this.statusBarHeight })
      .linearGradient({ angle: 155, colors: this.freeGradient })
      .clip(true)

      this.infoArea($r('app.string.Onboarding_free_title'), $r('app.string.Onboarding_free_content'))
    }
    .width('100%')
    .height('100%')
  }

  // 页三 海报：主题蓝 6 位密码挂锁，一把锁讲完"密钥留在本机"
  @Builder
  private padlock() {
    Stack({ alignContent: Alignment.TopStart }) {
      // 锁梁：顶部圆角白弧，下端没入锁身
      Column()
        .width(96)
        .height(92)
        .border({
          width: { left: 14, right: 14, top: 14, bottom: 0 },
          color: '#E6F0FB',
          radius: { topLeft: 48, topRight: 48, bottomLeft: 0, bottomRight: 0 }
        })
        .shadow({ radius: 10, color: '#73001E46', offsetY: 10 })
        .position({ left: 33, top: 0 })

      // 锁身：与 $0 概念卡同一套主题蓝渐变材质
      Stack({ alignContent: Alignment.Center }) {
        // 斜向高光
        Column()
          .width('100%')
          .height('100%')
          .linearGradient({
            angle: 118,
            colors: [['#33FFFFFF', 0.0], ['#0DFFFFFF', 0.36], ['#00FFFFFF', 0.58]]
          })
          .hitTestBehavior(HitTestMode.None)

        Column({ space: 11 }) {
          // 6 位遮罩码：每格一个白点，密钥不外露
          Row({ space: 5 }) {
            ForEach([0, 1, 2, 3, 4, 5], (index: number) => {
              Column() {
                Column()
                  .width(4.5)
                  .height(4.5)
                  .borderRadius(2.25)
                  .backgroundColor('#E0FFFFFF')
              }
              .width(18)
              .height(24)
              .borderRadius(5)
              .backgroundColor('#33FFFFFF')
              .border({ width: 1, color: '#2EFFFFFF' })
              .justifyContent(FlexAlign.Center)
              .alignItems(HorizontalAlign.Center)
            }, (index: number) => String(index))
          }

          Text($r('app.string.Onboarding_safe_lock'))
            .fontSize(9.5)
            .fontWeight(600)
            .letterSpacing(2.4)
            .fontColor('#C2FFFFFF')
            .fontFamily('monospace')
        }
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      }
      .width(162)
      .height(114)
      .borderRadius(30)
      .linearGradient({
        angle: 150,
        colors: [['#0B7FD6', 0.0], [$r('app.color.brandPrimary'), 0.55], ['#0B5DA8', 1.0]]
      })
      .border({ width: 1, color: '#8CFFFFFF' })
      .shadow({ radius: 42, color: '#8C003064', offsetY: 24 })
      .clip(true)
      .position({ left: 0, top: 80 })
    }
    .width(162)
    .height(194)
  }

  @Builder
  private safePage() {
    Column() {
      Stack({ alignContent: Alignment.Center }) {
        this.glow(400, -16)
        this.ring(360, '#1CFFFFFF', -14)
        this.ring(284, '#1CFFFFFF', -14)

        Column() {
          this.padlock()
        }
        .margin({ bottom: 56 })

        this.pageName(
          $r('app.string.Onboarding_safe_tag_a'),
          $r('app.string.Onboarding_safe_tag_b'),
          $r('app.string.Onboarding_safe_en')
        )
      }
      .width('100%')
      .height(this.statusBarHeight + 380)
      .padding({ top: this.statusBarHeight })
      .linearGradient({ angle: 155, colors: this.posterGradient })
      .clip(true)

      Column() {
        this.copyBlock($r('app.string.Onboarding_safe_title'), $r('app.string.Onboarding_safe_content'))

        Blank()

        // 底部操作区自带 26 左右留白，避免与 copyBlock 的 32 内边距叠加导致标题偏右
        Column() {
          Text() {
            Span($r('app.string.Onboarding_terms_prefix'))
            Span($r('app.string.Onboarding_agreement_link'))
              .fontColor($r('app.color.brandPrimary'))
              .decoration({ type: TextDecorationType.Underline, color: '#590A6FD8' })
              .onClick(() => this.openLegal('agreement'))
            Span($r('app.string.Onboarding_terms_and'))
            Span($r('app.string.Onboarding_privacy_link'))
              .fontColor($r('app.color.brandPrimary'))
              .decoration({ type: TextDecorationType.Underline, color: '#590A6FD8' })
              .onClick(() => this.openLegal('privacy'))
          }
          .fontSize(12.5)
          .lineHeight(21)
          .fontColor('#8A94A6')
          .textAlign(TextAlign.Center)
          .width('100%')
          .margin({ bottom: 18 })

          // 主按钮不铺满信息区，留出左右呼吸空间
          Column() {
            AppButton({
              label: $r('app.string.Onboarding_accept'),
              variant: 'primary',
              buttonSize: 'XL',
              onTap: () => this.finish()
            })
          }
          .width('76%')

          Text($r('app.string.Onboarding_decline'))
            .fontSize(12)
            .fontColor('#AEB8C6')
            .margin({ top: 13 })
            .onClick(() => this.onCancel())
        }
        .width('100%')
        .padding({ left: 26, right: 26, bottom: 22 })
        .alignItems(HorizontalAlign.Center)
      }
      .width('100%')
      .layoutWeight(1)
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
        ? $r('app.string.PrivacyStatement_body')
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
      // 默认 86% 而非半屏：协议正文很长，矮首档要滑好几屏才见正文；上滑仍可到近全屏
      detents: ['86%', SheetSize.LARGE],
      showClose: true,
      dragBar: true,
      backgroundColor: $r('app.color.background'),
      title: { title: this.legalTitle() }
    })
  }
}
