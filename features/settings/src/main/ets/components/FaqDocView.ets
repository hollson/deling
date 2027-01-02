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

import { common } from '@kit.AbilityKit';
import { getStringSafe, JumpToApp } from "utils";
import { Constants } from "../common/Constants";
import { RichLine, RichLink, parseRichLine } from "../common/RichText";

interface FaqBlock {
  text: string;
  kind: string;
  link: RichLink | null;
  /** 组内问答序号，仅供问题行使用；分组标题与回答为 0 */
  seq: number;
}

const KIND_TITLE: string = 'title';
const KIND_GROUP: string = 'group';
const KIND_QUESTION: string = 'question';
const KIND_ANSWER: string = 'answer';

/**
 * 常见问题正文视图：按「标题 / 分组 / 问题 / 回答」分层。
 * 文案里用 **问题？** 标注问题行，一、二、三 开头标注分组，其余为回答。
 */
@Component
export struct FaqDocView {
  @Prop @Watch('parse') body: Resource = $r('app.string.Faq_title');
  @State blocks: FaqBlock[] = [];

  private context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
  private jumpToApp: JumpToApp = new JumpToApp(this.context);

  aboutToAppear(): void {
    this.parse();
  }

  parse(): void {
    const lines: string[] = getStringSafe(this.context, this.body).split('\n')
      .map((line: string) => line.trim())
      .filter((line: string) => line.length > 0);
    const blocks: FaqBlock[] = [];
    // 序号在每个分组内从 1 重新开始，新增问答不必手工维护编号
    let seq: number = 0;
    lines.forEach((line: string, index: number) => {
      let kind: string = KIND_ANSWER;
      let raw: string = line;
      let order: number = 0;
      if (index === 0) {
        kind = KIND_TITLE;
        if (line.startsWith('**') && line.endsWith('**')) {
          raw = line.slice(2, line.length - 2);
        }
      } else if (this.isGroup(line)) {
        kind = KIND_GROUP;
        seq = 0;
      } else if (line.startsWith('**') && line.endsWith('**') && line.length > 4) {
        kind = KIND_QUESTION;
        raw = line.slice(2, line.length - 2);
        seq++;
        order = seq;
      }
      const rich: RichLine = kind === KIND_ANSWER ? parseRichLine(raw) : { text: raw, link: null };
      blocks.push({ text: rich.text, kind: kind, link: rich.link, seq: order });
    });
    this.blocks = blocks;
  }

  private isGroup(line: string): boolean {
    return /^[一二三四五六七八九十]+、/.test(line) || /^[IVX]+\.\s/.test(line);
  }

  private openLink(target: string): void {
    const uri: string = target.indexOf('@') >= 0 && !target.startsWith('mailto:')
      ? `mailto:${target}` : target;
    this.jumpToApp.browser(uri);
  }

  @Builder
  private answerText(block: FaqBlock) {
    if (block.link === null) {
      Text(block.text)
        .fontSize($r('app.float.fontBody'))
        .lineHeight(24)
        .fontColor($r('app.color.primaryText'))
        .width('100%')
        .padding({ left: 14 })
        .margin({ bottom: 16 })
    } else {
      Text() {
        Span(block.text.slice(0, block.link.start))
        Span(block.text.slice(block.link.start, block.link.end))
          .fontColor($r('app.color.brandPrimary'))
          .decoration({ type: TextDecorationType.Underline, color: $r('app.color.brandPrimary') })
          .onClick(() => this.openLink(block.link?.target ?? ''))
        Span(block.text.slice(block.link.end))
      }
      .fontSize($r('app.float.fontBody'))
      .lineHeight(24)
      .fontColor($r('app.color.primaryText'))
      .width('100%')
      .padding({ left: 14 })
      .margin({ bottom: 16 })
    }
  }

  @Builder
  private blockView(block: FaqBlock) {
    if (block.kind === KIND_TITLE) {
      Text(block.text)
        .fontSize($r('app.float.fontHeadline'))
        .fontWeight(FontWeight.Bold)
        .lineHeight(28)
        .fontColor($r('app.color.primaryText'))
        .textAlign(TextAlign.Center)
        .width('100%')
        .margin({ top: 4, bottom: 10 })
    } else if (block.kind === KIND_GROUP) {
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
      .margin({ top: 18, bottom: 10 })
    } else if (block.kind === KIND_QUESTION) {
      // 一条问答一个块：问题前一个品牌色小圆点，回答左缩进对齐问题文字，块与块之间用发丝线隔开
      Column() {
        if (block.seq > 1) {
          Column()
            .width('100%')
            .height(0.5)
            .backgroundColor($r('app.color.divider'))
            .margin({ bottom: 16 })
        }
        Row({ space: 8 }) {
          Column()
            .width(6)
            .height(6)
            .borderRadius(3)
            .backgroundColor($r('app.color.brandPrimary'))
            .margin({ top: 9 })
          Text(block.text)
            .fontSize($r('app.float.fontBody'))
            .fontWeight(FontWeight.Medium)
            .lineHeight(24)
            .fontColor($r('app.color.primaryText'))
            .layoutWeight(1)
        }
        .width('100%')
        .alignItems(VerticalAlign.Top)
        .margin({ bottom: 6 })
      }
      .width('100%')
    } else {
      this.answerText(block)
    }
  }

  build() {
    Scroll() {
      Column({ space: 0 }) {
        ForEach(this.blocks, (block: FaqBlock, index: number) => {
          this.blockView(block)
        }, (block: FaqBlock, index: number) => `${index}`)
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
