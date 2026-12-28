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

import { JumpToApp, Logger, UpdateChecker, UpdateInfo, getStringSafe, showToastOptionsSafe, showErrorToast, ErrorCode } from "utils";
import { WarningDialog } from "ui";
import { Constants } from "../common/Constants";
import { bundleManager, common } from "@kit.AbilityKit";
import { BackButton } from "../components/BackButton";

const TAG: string = "About";
@Component
struct About {
  @Consume("pathStack") pathStack: NavPathStack;
  @LocalStorageLink("developerMode") developerModeOn: boolean = false;
  @State versionName: string = "";
  @State checking: boolean = false;
  @State latestVersion: string = "";

  private context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
  private logger: Logger = new Logger();
  private jumpToApp = new JumpToApp(this.context);
  private updateChecker = new UpdateChecker();

  // 发现新版本的确认弹窗，确认后跳转 Release 页面
  private updateDialog: CustomDialogController = new CustomDialogController({
    builder: WarningDialog({
      cancel: () => {
      },
      confirm: () => {
        this.jumpToApp.browser(this.updateReleaseUrl);
      },
      symbol: $r("sys.symbol.arrow_right_up_and_square"),
      symbolColor: $r("sys.color.brand_font"),
      title: $r('app.string.About_update_newTitle'),
      content: $r('app.string.About_update_newContent'),
      confirmButtonFontColor: $r("sys.color.warning"),
      cancelButtonFontColor: $r("sys.color.brand_font")
    }),
    customStyle: true
  });

  private updateReleaseUrl: string = "";

  aboutToAppear(): void {
    // 申请获取bundleInfo和applicationInfo
    let bundleFlags = bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_APPLICATION;

    try {
      bundleManager.getBundleInfoForSelf(bundleFlags, (err, data) => {
        this.versionName = data.versionName;
      });
    } catch (e) {
      this.logger.error(Constants.DOMAIN, TAG, "getBundleInfoForSelf failed: %{public}s %{public}d", e.message, e.code);
    }
  }

  // 手动检查更新：请求 GitHub 最新 Release 版本号并与本地版本比对，不做后台轮询
  private async checkUpdate(): Promise<void> {
    if (this.checking) {
      return;
    }
    this.checking = true;
    try {
      const info: UpdateInfo = await this.updateChecker.check(this.versionName);
      if (info.hasUpdate) {
        this.latestVersion = info.latestVersion;
        this.updateReleaseUrl = info.releaseUrl;
        this.updateDialog.open();
      } else {
        showToastOptionsSafe(this.getUIContext(), {
          message: $r('app.string.About_update_latest'),
          duration: 2000
        });
      }
    } catch (e) {
      this.logger.error(Constants.DOMAIN, TAG, "checkUpdate failed: %{public}s", String(e));
      showErrorToast(this.getUIContext(), $r('app.string.About_update_fail'), ErrorCode.UPDATE_CHECK_FAILED);
    } finally {
      this.checking = false;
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
      Column() {
        // 品牌区
        Column() {
          Image($r('app.media.app_icon'))
            .width(96)
            .height(96)
            .borderRadius(22)

          Text($r('app.string.About_appName'))
            .fontSize(18)
            .fontWeight(FontWeight.Medium)
            .margin({ top: 12 })

          Text($r('app.string.About_slogan'))
            .fontSize(13)
            .fontColor(Color.Gray)
            .margin({ top: 4 })

          Button() {
            Row() {
              SymbolGlyph($r('sys.symbol.heart_fill'))
                .fontSize(16)
                .fontColor([$r('app.color.brandPrimary')])
              Text($r('app.string.About_rate'))
                .margin({ left: 6 })
            }
          }
            .width('60%')
            .height(40)
            .margin({ top: 20 })
            .backgroundColor(Color.White)
            .border({ width: 1, color: '#D9D9D9' })
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.brandPrimary'))
            .borderRadius(20)
            .onClick(() => {
              showToastOptionsSafe(this.getUIContext(), {
                message: $r('app.string.About_rate_placeholder'),
                duration: 2000
              });
            })

          // 开发者模式可见：打赏作者入口
          if (this.developerModeOn) {
            Button() {
              Row() {
                SymbolGlyph($r('sys.symbol.gift'))
                  .fontSize(16)
                  .fontColor([Color.White])
                Text($r('app.string.About_reward'))
                  .margin({ left: 6 })
              }
            }
              .width('60%')
              .height(40)
              .margin({ top: 12 })
              .backgroundColor($r('app.color.brandPrimary'))
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor(Color.White)
              .borderRadius(20)
              .onClick(() => {
                this.pathStack.pushPath({ name: "Reward" });
              })
          }
        }
        .width('100%')
        .alignItems(HorizontalAlign.Center)

        // 信息卡，与品牌区保持固定间距
        Column() {
          Column() {
          Row() {
            Text($r('app.string.About_name'))
              .fontSize(15)
              .fontWeight(FontWeight.Medium)

            Blank()

            Text($r('app.string.About_appName'))
              .fontColor(Color.Gray)
          }
          .width("100%")
          .height(52)
          .padding({ left: 16, right: 16 })
          .alignItems(VerticalAlign.Center)

          Divider().strokeWidth(1).color('#F0F0F0')

          Row() {
            Text($r('app.string.About_version'))
              .fontSize(15)
              .fontWeight(FontWeight.Medium)

            Blank()

            Text(`v${this.versionName}`)
              .fontColor(Color.Gray)
          }
          .width("100%")
          .height(52)
          .padding({ left: 16, right: 16 })
          .alignItems(VerticalAlign.Center)

          Divider().strokeWidth(1).color('#F0F0F0')

          Row() {
            Text($r('app.string.About_update_check'))
              .fontSize(15)
              .fontWeight(FontWeight.Medium)

            Blank()

            SymbolGlyph($r('sys.symbol.chevron_right'))
              .fontSize(18)
          }
          .width("100%")
          .height(52)
          .padding({ left: 16, right: 16 })
          .alignItems(VerticalAlign.Center)
          .onClick(() => this.checkUpdate())

          // 开发者模式可见：系统分享入口
          if (this.developerModeOn) {
            Divider().strokeWidth(1).color('#F0F0F0')

            Row() {
              Text($r('app.string.About_share'))
                .fontSize(15)
                .fontWeight(FontWeight.Medium)

              Blank()

              SymbolGlyph($r('sys.symbol.chevron_right'))
                .fontSize(18)
            }
            .width("100%")
            .height(52)
            .padding({ left: 16, right: 16 })
            .alignItems(VerticalAlign.Center)
            .onClick(() => {
              const title: string = getStringSafe(this.context, $r('app.string.About_appName'));
              const desc: string = getStringSafe(this.context, $r('app.string.About_shareDesc'));
              this.jumpToApp.shareLink(title, desc, "https://github.com/hollson/open_authenticator");
            })
          }

          Divider().strokeWidth(1).color('#F0F0F0')

          Row() {
            Text($r('app.string.About_repo'))
              .fontSize(15)
              .fontWeight(FontWeight.Medium)

            Blank()

            SymbolGlyph($r('sys.symbol.arrow_right_up_and_square'))
              .fontSize(18)
          }
          .width("100%")
          .height(52)
          .padding({ left: 16, right: 16 })
          .alignItems(VerticalAlign.Center)
          .onClick(() => {
            const url: string = "https://github.com/hollson/open_authenticator"
            this.jumpToApp.browser(url)
          })

          Divider().strokeWidth(1).color('#F0F0F0')

          Row() {
            Text($r('app.string.About_changelog'))
              .fontSize(15)
              .fontWeight(FontWeight.Medium)

            Blank()

            SymbolGlyph($r('sys.symbol.arrow_right_up_and_square'))
              .fontSize(18)
          }
          .width("100%")
          .height(52)
          .padding({ left: 16, right: 16 })
          .alignItems(VerticalAlign.Center)
          .onClick(() => {
            const url: string = "https://github.com/hollson/open_authenticator/releases"
            this.jumpToApp.browser(url)
          })

          Divider().strokeWidth(1).color('#F0F0F0')

          Row() {
            Text($r('app.string.About_feedback'))
              .fontSize(15)
              .fontWeight(FontWeight.Medium)

            Blank()

            Text("hollson@qq.com")
              .fontColor(Color.Gray)
          }
          .width("100%")
          .height(52)
          .padding({ left: 16, right: 16 })
          .alignItems(VerticalAlign.Center)
          .onClick(() => {
            const subject: string = "Open Authenticator Feedback";
            const body: string = `App version: ${this.versionName}\n`;
            this.jumpToApp.mail("hollson@qq.com", subject, body).catch(() => {
              showToastOptionsSafe(this.getUIContext(), {
                message: $r('app.string.About_noMailApp'),
                duration: 2000
              });
            });
          })

        }
        .width("85%")
        .backgroundColor(Color.White)
        .borderRadius(16)
        .clip(true)
        }
        .width("100%")
        .alignItems(HorizontalAlign.Center)
        .margin({ top: 40 })
      }
      .width("100%")
      .height("100%")
      .constraintSize({ maxWidth: Constants.CONTENT_MAX_WIDTH })
      .alignSelf(ItemAlign.Center)
      .justifyContent(FlexAlign.Center)
    }
    .title(this.NavTitle($r('app.string.About_title')), { backgroundColor: $r('app.color.brandPrimary') })
    .hideBackButton(true)
    .backgroundColor("#FFFFFF")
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
export function AboutBuilder(name: string, param: Object) {
  About()
}
