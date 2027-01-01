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

@CustomDialog
export struct AddMethodDialog {
  controller: CustomDialogController = new CustomDialogController({ builder: "" });
  title: ResourceStr = "";
  scanTitle: ResourceStr = "";
  pasteTitle: ResourceStr = "";
  manualTitle: ResourceStr = "";
  scanAction: Function = () => {};
  pasteAction: Function = () => {};
  manualAction: Function = () => {};

  @Builder
  private OptionRow(icon: Resource, label: ResourceStr, action: Function) {
    Row() {
      SymbolGlyph(icon)
        .fontSize(20)
        .fontColor([$r('app.color.brandPrimary')])

      Text(label)
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.primaryText'))
        .margin({ left: 14 })

      Blank()

      SymbolGlyph($r('sys.symbol.chevron_right'))
        .fontSize($r('app.float.fontHeadline'))
        .fontColor([$r('app.color.secondaryText')])
    }
    .width('100%')
    .height(56)
    .padding({ left: 20, right: 20 })
    .alignItems(VerticalAlign.Center)
    .onClick(() => {
      this.controller.close();
      action();
    })
  }

  build() {
    Column() {
      Text(this.title)
        .fontSize($r('app.float.fontTitle'))
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.primaryText'))
        .width('100%')
        .textAlign(TextAlign.Center)
        .margin({ bottom: 12 })

      this.OptionRow($r('sys.symbol.qrcode'), this.scanTitle, () => { this.scanAction(); })

      Divider().strokeWidth(1).color($r('app.color.divider')).padding({ left: 20 })

      this.OptionRow($r('sys.symbol.link'), this.pasteTitle, () => { this.pasteAction(); })

      Divider().strokeWidth(1).color($r('app.color.divider')).padding({ left: 20 })

      this.OptionRow($r('sys.symbol.square_and_pencil'), this.manualTitle, () => { this.manualAction(); })
    }
    .width('88%')
    .padding({ top: 20, bottom: 12 })
    .borderRadius($r('app.float.BorderRadius'))
    .backgroundColor(Color.White)
  }
}
