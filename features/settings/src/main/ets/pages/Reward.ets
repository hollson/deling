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

import { Logger, showToastSafe } from "utils";
import { common } from "@kit.AbilityKit";
import { photoAccessHelper } from "@kit.MediaLibraryKit";
import { fileIo } from "@kit.CoreFileKit";
import { Constants } from "../common/Constants";
import { AppButton, BackButton } from "ui";

const TAG: string = "Reward";
const REWARD_FILE: string = "reward_wechat.png";
/** 弹框预览专用垫白图：预览按填充裁切且比例不可配，原图略竖长会被裁掉上下；落库仍用原图 */
const REWARD_PREVIEW_FILE: string = "reward_wechat_preview.png";

@Entry
@Component
struct Reward {
  @Consume("pathStack") pathStack: NavPathStack;

  private context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
  private logger: Logger = new Logger();
  @State saving: boolean = false;

  private toast(message: ResourceStr): void {
    showToastSafe(this.getUIContext(), message);
  }

  // 弹框预览用垫白图（裁切只裁白边、内容完整），确认后落库复制的是原图字节，图库里保持原始内容
  private async saveToAlbum(): Promise<void> {
    if (this.saving) {
      return;
    }
    this.saving = true;
    let previewPath: string = "";
    try {
      const data: Uint8Array = await this.context.resourceManager.getMediaContent($r('app.media.reward_wechat').id);
      const srcPath: string = `${this.context.filesDir}/${REWARD_FILE}`;
      const file = fileIo.openSync(srcPath, fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE);
      fileIo.writeSync(file.fd, data.buffer);
      fileIo.closeSync(file);

      const previewData: Uint8Array =
        await this.context.resourceManager.getMediaContent($r('app.media.reward_wechat_preview').id);
      previewPath = `${this.context.filesDir}/${REWARD_PREVIEW_FILE}`;
      const previewFile = fileIo.openSync(previewPath, fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE);
      fileIo.writeSync(previewFile.fd, previewData.buffer);
      fileIo.closeSync(previewFile);

      const phAccessHelper = photoAccessHelper.getPhotoAccessHelper(this.context);
      const config: photoAccessHelper.PhotoCreationConfig = {
        title: "reward_wechat",
        fileNameExtension: "png",
        photoType: photoAccessHelper.PhotoType.IMAGE,
        subtype: photoAccessHelper.PhotoSubtype.DEFAULT
      };
      const targets: string[] = await phAccessHelper.showAssetsCreationDialog([previewPath], [config]);
      // 系统弹窗里拒绝保存：静默返回，不算失败也不提示
      if (targets.length === 0) {
        return;
      }
      const srcFile = await fileIo.open(srcPath, fileIo.OpenMode.READ_ONLY);
      const desFile = await fileIo.open(targets[0], fileIo.OpenMode.WRITE_ONLY);
      await fileIo.copyFile(srcFile.fd, desFile.fd);
      fileIo.closeSync(srcFile);
      fileIo.closeSync(desFile);
      this.toast($r('app.string.Reward_saveSuccess'));
    } catch (e) {
      this.logger.error(Constants.DOMAIN, TAG, "save reward qrcode failed: %{public}s", String(e));
      this.toast($r('app.string.Reward_saveFail'));
    } finally {
      this.saving = false;
      if (previewPath !== "") {
        try {
          fileIo.unlinkSync(previewPath);
        } catch (e) {
          this.logger.error(Constants.DOMAIN, TAG, "clean preview temp failed: %{public}s", String(e));
        }
      }
    }
  }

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
      Scroll() {
        Column({ space: 24 }) {
          // 情感头部区
          Column({ space: 8 }) {
            Image($r('app.media.app_icon'))
              .width(64)
              .height(64)
              .borderRadius($r('app.float.BorderRadius'))

            Text($r('app.string.Reward_headline'))
              .fontSize($r('app.float.fontHeadline'))
              .fontWeight(FontWeight.Medium)

            Text($r('app.string.Reward_subhead'))
              .fontSize($r('app.float.fontLabel'))
              .fontColor($r('app.color.secondaryText'))
              .textAlign(TextAlign.Center)
              .width("82%")
          }
          .width("100%")
          .alignItems(HorizontalAlign.Center)
          .margin({ top: 16 })

          // 收款码卡片
          Column({ space: 12 }) {
            Image($r('app.media.reward_wechat'))
              .width("86%")
              .borderRadius($r('app.float.radiusInput'))
              .clip(true)

            Text($r('app.string.Reward_qrcodeHint'))
              .fontSize($r('app.float.fontCaption'))
              .fontColor($r('app.color.secondaryText'))
          }
          .width("80%")
          .backgroundColor(Color.White)
          .borderRadius(20)
          .clip(true)
          .padding(20)
          .alignItems(HorizontalAlign.Center)

          Text($r('app.string.Reward_note'))
            .fontSize($r('app.float.fontCaption'))
            .fontColor($r('app.color.secondaryText'))
            .textAlign(TextAlign.Center)
            .width("80%")

          AppButton({
            label: $r('app.string.Reward_save'),
            variant: 'primary',
            buttonSize: 'M',
            onTap: () => {
              this.saveToAlbum();
            }
          })
            .width('70%')

          Text($r('app.string.Reward_thanks'))
            .fontSize($r('app.float.fontLabel'))
            .fontColor($r('app.color.tertiaryText'))
            .textAlign(TextAlign.Center)
            .width("80%")
            .margin({ top: 4 })
        }
        .width("100%")
        .constraintSize({ maxWidth: Constants.CONTENT_MAX_WIDTH })
        .alignSelf(ItemAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .padding({ top: 16, bottom: 24 })
      }
      .width("100%")
      .height("100%")
    }
    .title(this.NavTitle($r('app.string.Reward_title')), {
        'backgroundColor': $r('app.color.brandPrimary'),
        'backgroundBlurStyle': BlurStyle.NONE
      })
    .hideBackButton(true)
    .backgroundColor($r('app.color.pageBackground'))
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
export function RewardBuilder(name: string, param: Object) {
  Reward()
}
