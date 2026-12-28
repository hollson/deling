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

@CustomDialog
export struct AddMethodDialog {
  controller: CustomDialogController = new CustomDialogController({ builder: "" });
  title: ResourceStr = "";
  scanTitle: ResourceStr = "";
  manualTitle: ResourceStr = "";
  scanAction: Function = () => {};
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
        .fontColor(Color.Black)
        .margin({ left: 14 })

      Blank()

      SymbolGlyph($r('sys.symbol.chevron_right'))
        .fontSize(18)
        .fontColor(['#999999'])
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
        .fontSize(17)
        .fontWeight(FontWeight.Medium)
        .fontColor(Color.Black)
        .width('100%')
        .textAlign(TextAlign.Center)
        .margin({ bottom: 12 })

      this.OptionRow($r('sys.symbol.qrcode'), this.scanTitle, () => { this.scanAction(); })

      Divider().strokeWidth(1).color('#F0F0F0').padding({ left: 20 })

      this.OptionRow($r('sys.symbol.square_and_pencil'), this.manualTitle, () => { this.manualAction(); })
    }
    .width('88%')
    .padding({ top: 20, bottom: 12 })
    .borderRadius(16)
    .backgroundColor(Color.White)
  }
}
