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

import  { picker } from '@kit.CoreFileKit';
import { JumpToApp, Logger, SecretStore, ISecretItem, showErrorToast, ErrorCode } from "utils";
import { fileIo as fs } from '@kit.CoreFileKit';
import { common } from '@kit.AbilityKit';
import { Constants } from "../common/Constants";
import { AppButton, BackButton } from "ui";

const TAG: string = "ImportAndExport"

@Component
struct ImportAndExport {
  @Consume("pathStack") pathStack: NavPathStack;

  private context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
  private logger: Logger = new Logger();
  private store: SecretStore = SecretStore.get(this.context);
  private jumpToApp = new JumpToApp(this.context)

  @Builder
  NavTitle(title: Resource) {
    Row() {
      BackButton({ onBack: () => this.pathStack.pop() })

      Text(title)
        .fontSize($r('app.float.NavTitle_fontSize'))
        .fontWeight(FontWeight.Medium)
        .fontColor(Color.White)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .margin({ left: 4 })
    }
    .height("100%")
    .layoutWeight(1)
    .margin({ left: 8 })
    .justifyContent(FlexAlign.Start)
  }

  // 导入：整份读入后交给仓库，格式非法整份拒绝、同密钥跳过
  private async onImport(): Promise<void> {
    const options: picker.DocumentSelectOptions = new picker.DocumentSelectOptions();
    options.maxSelectNumber = 1;
    options.fileSuffixFilters = ["json"];
    const documentPicker: picker.DocumentViewPicker = new picker.DocumentViewPicker(this.context);

    let content: string = "";
    try {
      const selected: string[] = await documentPicker.select(options);
      const file: fs.File = await fs.open(selected[0], fs.OpenMode.READ_ONLY);
      try {
        content = await fs.readText(file.path);
      } finally {
        fs.closeSync(file.fd);
      }
    } catch (e) {
      showErrorToast(this.getUIContext(), $r('app.string.SettingsToast_error'), ErrorCode.DATA_READ_FAILED);
      this.logger.error(Constants.DOMAIN, TAG, "read import file fatal: %{public}s", String(e));
      return;
    }

    try {
      await this.store.importItems(content.replace(/[\u0000-\u001F\u007F-\u009F]/g, "").trim());
    } catch (e) {
      showErrorToast(this.getUIContext(), $r('app.string.SettingsToast_importInvalid'), ErrorCode.IMPORT_FORMAT_INVALID);
      this.logger.error(Constants.DOMAIN, TAG, "import fatal: %{public}s", String(e));
      return;
    }
    // 导入成功即退页，列表由 dataVersion 广播自行刷新
    this.pathStack.pop();
  }

  // 导出：写内存里的权威数据，保证导出内容与列表所见的完全一致
  private async onExport(): Promise<void> {
    const options: picker.DocumentSaveOptions = new picker.DocumentSaveOptions();
    options.newFileNames = ["secret.json"];
    options.fileSuffixChoices = ['.json'];
    const documentPicker: picker.DocumentViewPicker = new picker.DocumentViewPicker(this.context);

    try {
      const saved: string[] = await documentPicker.save(options);
      const items: ISecretItem[] = await this.store.list();
      const file: fs.File = await fs.open(saved[0], fs.OpenMode.READ_WRITE);
      try {
        await fs.write(file.fd, JSON.stringify(items, null, 2));
      } finally {
        fs.closeSync(file.fd);
      }
      this.jumpToApp.app("com.huawei.hmos.files", "EntryAbility");
    } catch (e) {
      showErrorToast(this.getUIContext(), $r('app.string.SettingsToast_error'), ErrorCode.EXPORT_FAILED);
      this.logger.error(Constants.DOMAIN, TAG, "export fatal: %{public}s", String(e));
    }
  }

  build() {
    NavDestination() {
      Column() {
        SymbolGlyph($r('sys.symbol.doc_text'))
          .fontSize($r('app.float.ImportAndExport_Symbol_size'))
          .margin({ top: Constants.IMPORTANDEXPORT_ITEM_MARGIN, bottom: $r('app.float.ImportAndExport_Symbol_margin') })

        Text($r('app.string.ImportAndExport_explanation_1'))
          .fontColor(Color.Gray)
          .textAlign(TextAlign.Center)
          .margin({ top: $r('app.float.ImportAndExport_Explanation_margin') })
          .width(Constants.IMPORTANDEXPORT_ITEM_WIDTH)
          .fontSize($r('app.float.ImportAndExport_Explanation_fontsize'))

        Text($r('app.string.ImportAndExport_explanation_2'))
          .fontColor(Color.Gray)
          .textAlign(TextAlign.Center)
          .margin({ top: 8 })
          .width(Constants.IMPORTANDEXPORT_ITEM_WIDTH)
          .fontSize($r('app.float.ImportAndExport_Explanation_fontsize'))

        Column() {
          AppButton({
            label: $r('app.string.ImportAndExport_Button_import'),
            variant: 'primary',
            onTap: () => {
              this.onImport();
            }
          })
            .width("100%")

          // 导入在上、为页面主操作（会改动本地密钥）；导出只读，降为次操作减轻整屏色块重量
          AppButton({
            label: $r('app.string.ImportAndExport_Button_export'),
            variant: 'secondary',
            onTap: () => {
              this.onExport();
            }
          })
            .width("100%")
            .margin({ top: 12 })
        }
        .margin({ top: Constants.IMPORTANDEXPORT_ITEM_MARGIN })
        .width(Constants.IMPORTANDEXPORT_ITEM_WIDTH)
      }
      .width(Constants.IMPORTANDEXPORT_SIZE)
      .height(Constants.IMPORTANDEXPORT_SIZE)
      .constraintSize({ maxWidth: Constants.CONTENT_MAX_WIDTH })
      .alignSelf(ItemAlign.Center)
      .justifyContent(FlexAlign.Center)
    }
    .backgroundColor($r('app.color.background'))
    .title(this.NavTitle($r('app.string.ImportAndExport_title')), { backgroundColor: $r('app.color.brandPrimary') })
    .hideBackButton(true)
    .onBackPressed(() => {
      this.pathStack.pop()
      return true;
    })
    .onReady((context: NavDestinationContext) => {
      this.pathStack = context.pathStack;
    })
  }
}

@Builder
export function ImportAndExportBuilder(name: string, param: Object) {
  ImportAndExport()
}
