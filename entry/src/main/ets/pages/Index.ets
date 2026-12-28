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
import { SymbolGlyphModifier } from '@kit.ArkUI';
import { preferences } from '@kit.ArkData';
import { BusinessError } from '@kit.BasicServicesKit';
import { OnboardingView } from '../components/OnboardingView'
import { AccountsPage, NoKeyInJSONView } from "accounts"
import { SettingsPage } from "settings"
import { WriteToJson, Logger, Preference, CatchSecretByScan, UserAuth, SECRET_FILE_DIR, getStringSafe, showToastOptionsSafe, showErrorToast, ErrorCode } from "utils"
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Constants } from '../common/Constants';
import { UserAuthView } from '../components/UserAuthView';
import { EditSecretDialog, TopBarIconButton, AddMethodDialog } from "ui"
const TAG: string = "Index"

// 身份认证宽限时长：解锁后 30 秒内切回前台免重复认证
const AUTH_GRACE_MS: number = 30 * 1000;

// 开发者模式彩蛋：设置页标题栏连点 7 次切换，本组总时长窗口 3 秒
const DEV_TAP_TARGET: number = 7;
const DEV_TAP_WINDOW: number = 3000;

const storage = new LocalStorage();

@Entry(storage)
@Component
struct Index {
  @Provide("pathStack") pathStack: NavPathStack = new NavPathStack();;
  @LocalStorageLink("login") login: boolean = false;
  @LocalStorageLink("hasKey") hasKey: boolean = false;
  @LocalStorageLink("refresh") refresh: boolean = false;
  @LocalStorageLink("lastUnlock") lastUnlock: number = 0;
  @LocalStorageLink("developerMode") developerModeOn: boolean = false;

  // 开发者模式彩蛋连点计数
  private devTapCount: number = 0;
  private devGroupStartTime: number = 0;
  @State CustomDialog_editTOTPItemIsClosed: boolean = false;
  @State note: string = "";
  @State issuer: string = "";
  @State account: string = "";
  @State secret: string = "";
  @State digit: number = 6;
  @State timeStep: number = 30;
  @State algorithm: string = "SHA1";
  @State rawSecretParam: string = "";
  @State useDefault: boolean = false;
  @State currentIndex: number = 0;
  @State onForeground: boolean = false;
  @State isConfirm: boolean = false;
  @State isSearching: boolean = false;
  @State searchKeyword: string = "";
  @State showOnboarding: boolean = false;

  // 添加方式选择弹窗
  dialogControllerList: CustomDialogController = new CustomDialogController({
    builder: AddMethodDialog({
      title: $r('app.string.EntrySelect_title'),
      scanTitle: $r('app.string.EntrySelect_scan'),
      manualTitle: $r('app.string.EntrySelect_manual'),
      scanAction: () => this.addTOTPKeyByScan(),
      manualAction: () => this.addTOTPKeyByInput()
    }),
    customStyle: true
  })

  editTOTPItem: CustomDialogController = new CustomDialogController({
    builder: EditSecretDialog(
      {
        cancel: () => {
          this.isConfirm = false;
          this.CustomDialog_editTOTPItemIsClosed = false
        },

        confirm: () => {
          this.isConfirm = true
          this.CustomDialog_editTOTPItemIsClosed = true
        },

        symbol: $r('sys.symbol.square_and_pencil'),
        symbolColor: $r('sys.color.font_primary'),
        title: $r('app.string.EntryDialog_note_title'),
        content: $r('app.string.EntryDialog_note_content'),
        confirmButtonFontColor: $r("sys.color.warning"),
        cancelButtonFontColor: $r("sys.color.brand_font"),
        mode: "edit",

        note: $note
      }),

    customStyle: true,

    onWillDismiss:(dismissDialogAction: DismissDialogAction)=> {
      hilog.debug(Constants.DOMAIN, TAG, "editTOTPItem: User try to exit. Action: %{public}s", dismissDialogAction.reason.toString())
    }
  });

  newTOTPItem: CustomDialogController = new CustomDialogController({
    builder: EditSecretDialog(
      {
        cancel: () => {
          this.refresh = false;
        },

        confirm: async () => {
          this.hasKey = true
          this.refresh = true
        },

        symbol: $r('sys.symbol.plus_square_on_square'),
        symbolColor: $r('sys.color.font_primary'),
        title: $r('app.string.EntryDialog_add_title'),
        content: $r('app.string.EntryDialog_note_optional'),
        confirmButtonFontColor: $r("sys.color.warning"),
        cancelButtonFontColor: $r("sys.color.brand_font"),
        mode: "new",

        contentSecret: $r('app.string.EntryDialog_secret_hint'),

        note: $note
      }),

    customStyle: true,

    onWillDismiss:(dismissDialogAction: DismissDialogAction)=> {
      hilog.debug(Constants.DOMAIN, TAG, "newTOTPItem: User try to exit. Action: %{public}s", dismissDialogAction.reason.toString())
    }
  });

  // 系统图标
  private plus: SymbolGlyphModifier = new SymbolGlyphModifier($r('sys.symbol.plus'));

  // 初始化必要数据
  private context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
  private logger: Logger = new Logger();
  private writeToJson = new WriteToJson(this.context.filesDir + SECRET_FILE_DIR)
  private preferences = new Preference(this.context, "Preferences")

  // 退出搜索态，清空关键字，回到主页导航栏
  private exitSearch(): void {
    this.isSearching = false;
    this.searchKeyword = "";
  }

  // 设置页标题栏连点：满 7 次切换开发者模式（本组 3 秒总窗口）
  private onDevTitleTap(): void {
    const now: number = Date.now();
    if (this.devTapCount === 0 || now - this.devGroupStartTime > DEV_TAP_WINDOW) {
      this.devGroupStartTime = now;
      this.devTapCount = 0;
    }
    this.devTapCount++;

    if (this.devTapCount >= DEV_TAP_TARGET) {
      this.devTapCount = 0;
      const next: boolean = !this.developerModeOn;
      this.preferences.put("developerMode", next).then(() => {
        this.developerModeOn = next;
        showToastOptionsSafe(this.getUIContext(), {
          message: next ? $r('app.string.Entry_developer_on') : $r('app.string.Entry_developer_off'),
          duration: 2000
        });
      }).catch((e: BusinessError) => {
        hilog.error(Constants.DOMAIN, TAG, "toggle developerMode fatal: %{public}s", String(e));
      });
    }
  }

  // 标题栏
  @Builder
  Title() {
    Row() {
      if (this.isSearching && this.currentIndex === 0) {
        Row({ space: 4 }) {
          TopBarIconButton({
            icon: $r('sys.symbol.chevron_left'),
            onTap: () => {
              this.exitSearch();
            }
          })
          TextInput({ text: this.searchKeyword, placeholder: $r('app.string.Search_placeholder') })
            .id('search_input')
            .layoutWeight(1)
            .height(36)
            .backgroundColor('rgba(255,255,255,0.15)')
            .borderRadius(18)
            .fontColor(Color.White)
            .placeholderColor('rgba(255,255,255,0.6)')
            .caretColor(Color.White)
            .onAppear(() => {
              this.getUIContext().getFocusController().requestFocus('search_input');
            })
            .onChange((value: string) => {
              this.searchKeyword = value;
            })
        }
        .layoutWeight(1)
        .transition(TransitionEffect.OPACITY.animation({ duration: 200 }))
      } else if (this.currentIndex === 0) {
        Text($r('app.string.Title'))
          .fontSize($r('app.float.AppBar_Title_fontSize'))
          .fontWeight(FontWeight.Medium)
          .fontColor(Color.White)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .transition(TransitionEffect.OPACITY.animation({ duration: 200 }))
      } else {
        Text($r("app.string.Title_Settings"))
          .fontSize($r('app.float.AppBar_Title_fontSize'))
          .fontWeight(FontWeight.Medium)
          .fontColor(Color.White)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .onClick(() => this.onDevTitleTap())
      }
    }
    .height("100%")
    .layoutWeight(1)
    .margin({ left: 18, right: 8 })
    .justifyContent(FlexAlign.Start)
  }

  @Builder
  TitleMenuItem() {
    Row({ space: 8 }) {
      if (this.isSearching && this.currentIndex === 0) {
        Row({ space: 8 }) {
          TopBarIconButton({
            icon: $r('sys.symbol.xmark'),
            onTap: () => {
              // 有关键字先清空；已为空则退出搜索栏
              if (this.searchKeyword.length > 0) {
                this.searchKeyword = "";
              } else {
                this.exitSearch();
              }
            }
          })
        }
        .transition(TransitionEffect.OPACITY.animation({ duration: 200 }))
      } else if (this.currentIndex === 0) {
        Row({ space: 8 }) {
          TopBarIconButton({
            icon: $r('sys.symbol.magnifyingglass'),
            onTap: () => {
              this.isSearching = true;
            }
          })

          TopBarIconButton({
            icon: $r('sys.symbol.plus'),
            onTap: () => {
              this.dialogControllerList.open()
            }
          })
        }
        .transition(TransitionEffect.OPACITY.animation({ duration: 200 }))
      }
    }
    .height("100%")
    .margin({ right: 12 })
    .justifyContent(FlexAlign.End)
  };

  // 导航栏
  private tabsController: TabsController = new TabsController()

  private addTOTPKeyByInput(): void {
    this.note = "";
    this.issuer = "";
    this.account = "";
    this.newTOTPItem.open();
  }

  private async addTOTPKeyByScan(): Promise<void> {
    try {
      hilog.info(Constants.DOMAIN, TAG, "The ADD button was clicked");

      CatchSecretByScan(this.context).then((value) => {
        this.rawSecretParam = value.raw;
        const secretParam = value.SecretParams;
        this.secret = secretParam.secret;
        this.digit = secretParam.digits;
        this.algorithm = secretParam.algorithm;
        this.timeStep = secretParam.period;
        this.issuer = secretParam.issuer;
        this.account = secretParam.account;
        this.note = "";

        hilog.info(Constants.DOMAIN, TAG, "The SECRET accepted: %{public}s / %{public}s", this.issuer, this.account);

        this.editTOTPItem.open();
        hilog.info(Constants.DOMAIN, TAG, "The editTOTPItem DIALOG opened");
      });

          // 等待用户输入
          while (!this.CustomDialog_editTOTPItemIsClosed) {
            await new Promise<void>(resolve => setTimeout(resolve, 100));
          }

          if (this.isConfirm) {
            hilog.debug(Constants.DOMAIN, TAG, "The edited note is %{public}s", this.note);

            if (await this.writeToJson.isSecretExist(this.secret, "normal")) {
              showToastOptionsSafe(this.getUIContext(), {
                message: $r('app.string.EntryToast_existing'),
                duration: 2000
              });
              this.CustomDialog_editTOTPItemIsClosed = false;
              this.logger.warn(Constants.DOMAIN, TAG, "Duplicate secret rejected, note: %{public}s", this.note);
              return;
            }

            await this.writeToJson.write({
              type: "normal",
              issuer: this.issuer,
              account: this.account,
              note: this.note,
              secret: this.secret,
              digit: this.digit,
              timeStep: this.timeStep,
              algorithm: this.algorithm,
              raw: this.rawSecretParam
            });
            hilog.debug(Constants.DOMAIN, TAG, "WriteToJson completed, note: %{public}s", this.note);

            // 控制页面刷新
            this.hasKey = true;
            this.refresh = true;
            this.CustomDialog_editTOTPItemIsClosed = false;
            this.logger.info(Constants.DOMAIN, TAG, "The SECRET(%{public}s) has been added", this.note);
          }
        } catch (e) {
          showErrorToast(this.getUIContext(), $r('app.string.EntryToast_error'), ErrorCode.DATA_WRITE_FAILED);
          this.logger.error(Constants.DOMAIN, TAG, "ADD button: %{public}s", String(e));
        }
  }

  @Builder tabBuilder(targetIndex: number, selectedImg: Resource, normalImg: Resource, title?: Resource) {
    Column() {
      SymbolGlyph(this.currentIndex === targetIndex ? selectedImg : normalImg)
        .fontSize($r("app.float.TabBar_Icon_size"))
        .fontColor([this.currentIndex === targetIndex ? '#FFFFFF' : '#BFD9F2'])
      if (title) {
        Text(title)
          .fontSize($r("app.float.TabBar_Label_fontSize"))
          .fontColor(this.currentIndex === targetIndex ? '#FFFFFF' : '#BFD9F2')
          .margin({ top: 2 })
      }
    }
    .width('100%')
    .height("100%")
    .justifyContent(FlexAlign.Center)
  }

  // 身份认证流程：认证开关关闭 / 宽限内直接进入，否则拉起系统认证
  private startAuth(): void {
    this.preferences.get(Constants.SETTINGS_USERAUTH, true).then((value: preferences.ValueType) => {
      hilog.debug(Constants.DOMAIN, TAG, "The UserAuth is: %{public}s", value.toString())

      if (!value) {
        this.login = true;
        return;
      }

      // 宽限时长内免重复认证
      if (Date.now() - this.lastUnlock <= AUTH_GRACE_MS) {
        this.login = true;
        return;
      }

      // 超出宽限：先上锁，认证通过后再进入；失败 / 取消保持锁定
      this.login = false;
      const authTitle: string = getStringSafe(this.context, $r('app.string.UserAuth_title'));
      UserAuth(authTitle, this.context).then((result) => {
        if (result === 12500000) {
          this.lastUnlock = Date.now();
          this.login = true;
        } else {
          this.login = false;
        }
      });
    });
  }

  // 首启引导确认：写入同意标记，关闭引导并进入认证流程
  private confirmOnboarding(): void {
    this.preferences.put("disclaimerIsConfirm", true);
    this.showOnboarding = false;
    this.startAuth();
  }

  // 生命周期函数
  async onPageShow(): Promise<void> {
    this.onForeground = true;

    this.preferences.get("disclaimerIsConfirm", false).then((value) => {
      hilog.debug(Constants.DOMAIN, TAG, "The disclaimerIsConfirm is: %{public}s", value.toString())

      if (!value) {
        this.showOnboarding = true;
        return;
      }
      this.showOnboarding = false;
      this.startAuth();
    });

    this.preferences.get("developerMode", false).then((value: preferences.ValueType) => {
      this.developerModeOn = Boolean(value);
    });

    // 校验 JSON 文件是否存在数据
    try {
      this.hasKey = await this.writeToJson.isExist(undefined, "normal");
    } catch (e) {
      this.logger.error(Constants.DOMAIN, TAG, "Detect whether to add a key fatal: %{public}s", String(e));
    }
  }

  onPageHide(): void {
    this.onForeground = false;
  }

  // 系统返回手势/返回键：搜索态先退回默认导航栏；设置一级页切回首页；其余放行
  onBackPress(): boolean {
    if (this.isSearching) {
      this.exitSearch();
      return true;
    }
    // 栈内有子页面时放行，由系统弹栈；仅设置一级页侧滑返回切回首页
    if (this.currentIndex === 1 && this.pathStack.size() === 0) {
      this.tabsController.changeIndex(0);
      this.currentIndex = 0;
      return true;
    }
    return false;
  }

  build() {
    if (this.showOnboarding) {
      OnboardingView({
        onConfirm: () => this.confirmOnboarding(),
        onCancel: () => this.context.terminateSelf()
      })
    } else if (this.login) {
      this.Index()
    } else {
      UserAuthView()
    }
  }

  @Builder
  Index() {
    Navigation(this.pathStack) {
      Tabs({ barPosition: BarPosition.End, index: this.currentIndex, controller: this.tabsController }) {
        TabContent() {
          if (this.hasKey) {
            AccountsPage({ pathStack: this.pathStack, refresh: this.refresh, onForeground: this.onForeground, keyword: this.searchKeyword });
          } else {
            NoKeyInJSONView({
              onAdd: () => { this.dialogControllerList.open(); },
              onRestore: () => { this.pathStack.pushPath({ name: "ImportAndExport" }); }
            });
          }
        }
        .tabBar(this.tabBuilder(0, $r('sys.symbol.checkmark_shield_fill'), $r('sys.symbol.checkmark_shield'), $r('app.string.TabBar_Accounts')))
        .backgroundColor($r('app.color.pageBackground'))
        .padding({ top: 18 });

        TabContent() {
          SettingsPage();
        }
        .tabBar(this.tabBuilder(1, $r('sys.symbol.gearshape_fill'), $r('sys.symbol.gearshape'), $r('app.string.TabBar_Settings')))
        .backgroundColor($r('app.color.pageBackground'));
      }
      .scrollable(false)
      .vertical(false)
      .barMode(BarMode.Fixed)
      .width("100%")
      .height("100%")
      .margin({ top: "3%" })
      .backgroundColor($r('app.color.brandPrimary'))
      .divider({ strokeWidth: 0.5, color: '#33FFFFFF' })
      .onChange((index: number) => {
        this.currentIndex = index;
        if (index !== 0) {
          this.isSearching = false;
          this.searchKeyword = "";
        }
      });
    }
    .mode(NavigationMode.Auto)
    .title(this.Title(),
      {
        'barStyle': BarStyle.STACK,
        'backgroundColor': $r('app.color.brandPrimary'),
      }
    )
    .titleMode(NavigationTitleMode.Mini)
    .hideBackButton(true)
    .menus(this.TitleMenuItem())
    .backgroundColor($r('app.color.background'))
  }
}
