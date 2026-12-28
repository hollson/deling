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
import { JumpToApp, Logger, WriteToJson, SECRET_FILE_DIR, showErrorToast, ErrorCode } from "utils";
import { BusinessError } from '@kit.BasicServicesKit';
import { fileIo as fs } from '@kit.CoreFileKit';
import { common } from '@kit.AbilityKit';
import { Constants } from "../common/Constants";
import { hilog } from '@kit.PerformanceAnalysisKit';
import { router } from '@kit.ArkUI';
import { BackButton } from "../components/BackButton";

const TAG: string = "ImportAndExport"

@Component
struct ImportAndExport {
  @LocalStorageLink("refresh") refresh: boolean = false;
  @Consume("pathStack") pathStack: NavPathStack;

  private context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
  private logger: Logger = new Logger();
  private writeToJson = new WriteToJson(this.context.filesDir + SECRET_FILE_DIR)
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
          Button($r('app.string.ImportAndExport_Button_import'))
            .width("100%")
            .backgroundColor($r('app.color.brandPrimary'))
            .fontSize($r('app.float.ImportAndExport_Button_fontSize'))
            .fontWeight(FontWeight.Regular)
            .fontColor(Color.White)
            .borderRadius(22)
            .onClick(() => {
              let documentSelectOptions = new picker.DocumentSelectOptions();
              documentSelectOptions.maxSelectNumber = 1;
              documentSelectOptions.fileSuffixFilters = ["json"];

              let documentPicker = new picker.DocumentViewPicker(this.context);
              documentPicker.select(documentSelectOptions).then((documentSelectResult: Array<string>) => {
                fs.open(documentSelectResult[0], fs.OpenMode.READ_ONLY).then((file) => {
                  fs.readText(file.path).then((content) => {
                    this.writeToJson.append(content.replace(/[\u0000-\u001F\u007F-\u009F]/g, "").trim()).then(() => {
                      fs.close(file.fd)
                      this.getUIContext().getRouter().pushUrl({
                        url: 'pages/Index'
                      }, router.RouterMode.Standard, (e) => {
                        if (e) {
                          showErrorToast(this.getUIContext(), $r('app.string.SettingsToast_error'), ErrorCode.PAGE_NAVIGATION_FAILED);
                          this.logger.error(Constants.DOMAIN, TAG, "router.pushUrl: %{public}s, %{public}d", e.message, e.code)
                          return;
                        }
                      });
                      hilog.info(Constants.DOMAIN, TAG, "WriteToJson Succeed")
                    }).catch((e: BusinessError) => {
                      fs.close(file.fd)
                      showErrorToast(this.getUIContext(), $r('app.string.SettingsToast_importInvalid'), ErrorCode.IMPORT_FORMAT_INVALID);
                      this.logger.error(Constants.DOMAIN, TAG, "Import fatal: %{public}s", String(e))
                    })
                  }).catch((e: BusinessError) => {
                    showErrorToast(this.getUIContext(), $r('app.string.SettingsToast_error'), ErrorCode.DATA_READ_FAILED);
                    fs.close(file.fd)
                    this.logger.error(Constants.DOMAIN, TAG, "Read JSON file fatal: %{public}s", String(e))
                  })
                })
                hilog.info(Constants.DOMAIN, TAG, "WriteToJson Succeed")
              }).catch((e: BusinessError) => {
                showErrorToast(this.getUIContext(), $r('app.string.SettingsToast_error'), ErrorCode.DATA_READ_FAILED);
                this.logger.error(Constants.DOMAIN, TAG, "documentViewPicker.select Fatal: %{public}s code: {public}d", e.message, e.code)
              });
            })

          Button($r('app.string.ImportAndExport_Button_export'))
            .width("100%")
            .margin({ top: 12 })
            .backgroundColor($r('app.color.brandPrimary'))
            .fontSize($r('app.float.ImportAndExport_Button_fontSize'))
            .fontWeight(FontWeight.Regular)
            .fontColor(Color.White)
            .borderRadius(22)
            .onClick(() => {
              const documentSaveOptions = new picker.DocumentSaveOptions();
              documentSaveOptions.newFileNames = ["secret.json"];
              documentSaveOptions.fileSuffixChoices = ['.json'];

              const documentViewPicker = new picker.DocumentViewPicker(this.context);
              documentViewPicker.save(documentSaveOptions).then((documentSaveResult: Array<string>) => {
                fs.open(documentSaveResult[0], fs.OpenMode.READ_WRITE).then((file) => {
                  fs.copyFile(this.context.filesDir + SECRET_FILE_DIR, file.fd).then(() => {
                    fs.close(file.fd)
                    this.jumpToApp.app("com.huawei.hmos.files", "EntryAbility")
                    hilog.debug(Constants.DOMAIN, TAG, "copyFile: Export Succeed")
                  }).catch((e: BusinessError) => {
                    showErrorToast(this.getUIContext(), $r('app.string.SettingsToast_error'), ErrorCode.EXPORT_FAILED);
                    fs.close(file.fd)
                    this.logger.error(Constants.DOMAIN, TAG, "copyFile Fatal: %{public}s code: {public}d", e.message, e.code)
                  });
                })
              }).catch((e: BusinessError) => {
                showErrorToast(this.getUIContext(), $r('app.string.SettingsToast_error'), ErrorCode.EXPORT_FAILED);
                this.logger.error(Constants.DOMAIN, TAG, "documentViewPicker.save Fatal: %{public}s code: {public}d", e.message, e.code)
              })
            })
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
