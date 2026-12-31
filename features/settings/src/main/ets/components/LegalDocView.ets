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

import { common } from '@kit.AbilityKit';
import { getStringSafe, JumpToApp } from "utils";
import { Constants } from "../common/Constants";

interface LegalBlock {
  text: string;
  kind: string;
  link: LegalLink | null;
}

interface LegalLink {
  start: number;
  end: number;
  target: string;
}

const KIND_TITLE: string = 'title';
const KIND_META: string = 'meta';
const KIND_HEADING: string = 'heading';
const KIND_ITEM: string = 'item';
const KIND_BODY: string = 'body';

const EMAIL_RE: RegExp = /[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}/;
const URL_RE: RegExp = /https?:\/\/[^\s，。；]+/;

/**
 * 隐私声明 / 用户协议的统一正文视图。
 * 按标题、日期、章节标题、条目与正文分层渲染，邮箱与网址可点击；
 * 引导页的上滑面板与设置页的二级页共用本组件，改一处两处同步。
 */
@Component
export struct LegalDocView {
  @Prop @Watch('parse') body: Resource = $r('app.string.PrivacyStatement_title');
  @State blocks: LegalBlock[] = [];

  private context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
  private jumpToApp: JumpToApp = new JumpToApp(this.context);

  aboutToAppear(): void {
    this.parse();
  }

  parse(): void {
    const lines: string[] = getStringSafe(this.context, this.body).split('\n')
      .map((line: string) => line.trim())
      .filter((line: string) => line.length > 0);
    const blocks: LegalBlock[] = [];
    lines.forEach((line: string, index: number) => {
      let kind: string = KIND_BODY;
      if (index === 0) {
        kind = KIND_TITLE;
      } else if (this.isHeading(line)) {
        kind = KIND_HEADING;
      } else if (/^\d+\./.test(line)) {
        kind = KIND_ITEM;
      }
      blocks.push({ text: line, kind: kind, link: this.findLink(line) });
    });
    // 生效日期单独成资源：正文不再包含日期行，改日期只改 Legal_effectiveDate
    blocks.push({
      text: getStringSafe(this.context, $r('app.string.Legal_effectiveDate')),
      kind: KIND_META,
      link: null
    });
    this.blocks = blocks;
  }

  private isHeading(line: string): boolean {
    return /^[一二三四五六七八九十]+、/.test(line) || /^[IVX]+\.\s/.test(line);
  }

  private findLink(line: string): LegalLink | null {
    const email: RegExpExecArray | null = EMAIL_RE.exec(line);
    const url: RegExpExecArray | null = URL_RE.exec(line);
    const match: RegExpExecArray | null = email !== null ? email : url;
    if (match === null) {
      return null;
    }
    return { start: match.index, end: match.index + match[0].length, target: match[0] };
  }

  private linkTarget(block: LegalBlock): string {
    return block.link === null ? '' : block.link.target;
  }

  private openLink(target: string): void {
    const uri: string = target.indexOf('@') >= 0 && !target.startsWith('mailto:')
      ? `mailto:${target}` : target;
    this.jumpToApp.browser(uri);
  }

  @Builder
  private richText(block: LegalBlock, bottom: number): void {
    if (block.link === null) {
      Text(block.text)
        .fontSize($r('app.float.fontBody'))
        .lineHeight(24)
        .fontColor($r('app.color.primaryText'))
        .width('100%')
        .margin({ bottom: bottom })
    } else {
      Text() {
        Span(block.text.slice(0, block.link.start))
        Span(block.text.slice(block.link.start, block.link.end))
          .fontColor($r('app.color.brandPrimary'))
          .decoration({ type: TextDecorationType.Underline, color: $r('app.color.brandPrimary') })
          .onClick(() => this.openLink(this.linkTarget(block)))
        Span(block.text.slice(block.link.end))
      }
      .fontSize($r('app.float.fontBody'))
      .lineHeight(24)
      .fontColor($r('app.color.primaryText'))
      .width('100%')
      .margin({ bottom: bottom })
    }
  }

  @Builder
  private blockView(block: LegalBlock) {
    if (block.kind === KIND_TITLE) {
      Text(block.text)
        .fontSize($r('app.float.fontHeadline'))
        .fontWeight(FontWeight.Bold)
        .lineHeight(28)
        .fontColor($r('app.color.primaryText'))
        .textAlign(TextAlign.Center)
        .width('100%')
        .margin({ top: 4, bottom: 10 })
    } else if (block.kind === KIND_META) {
      Text(block.text)
        .fontSize($r('app.float.fontCaption'))
        .lineHeight(20)
        .fontColor($r('app.color.secondaryText'))
        .textAlign(TextAlign.End)
        .width('100%')
        .margin({ top: 20, bottom: 2 })
    } else if (block.kind === KIND_HEADING) {
      Row({ space: 8 }) {
        Column()
          .width(3)
          .height(18)
          .borderRadius(1.5)
          .backgroundColor($r('app.color.brandPrimary'))
        Text(block.text)
          .fontSize($r('app.float.fontEmphasis'))
          .fontWeight(FontWeight.Bold)
          .lineHeight(22)
          .fontColor($r('app.color.primaryText'))
          .layoutWeight(1)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      .margin({ top: 18, bottom: 6 })
    } else if (block.kind === KIND_ITEM) {
      this.richText(block, 6)
    } else {
      this.richText(block, 10)
    }
  }

  build() {
    Scroll() {
      Column({ space: 0 }) {
        ForEach(this.blocks, (block: LegalBlock, index: number) => {
          this.blockView(block)
        }, (block: LegalBlock, index: number) => `${index}`)
      }
      .width('100%')
      .constraintSize({ maxWidth: Constants.CONTENT_MAX_WIDTH })
      .alignItems(HorizontalAlign.Start)
      .padding({ left: 24, right: 24, top: 12, bottom: 40 })
    }
    .width('100%')
    .height('100%')
    .align(Alignment.Top)
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
  }
}
