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
import { OnboardingView } from '../components/OnboardingView'
import { AccountsPage, NoAccountView, AccountFormParam } from "accounts"
import { SettingsPage } from "settings"
import {
  ISecretItem,
  Logger,
  SecretStore,
  SettingsKeys,
  SettingsStore,
  CatchSecretByScan,
  UserAuth,
  getStringSafe,
  showToastOptionsSafe,
  showErrorToast,
  ErrorCode
} from "utils"
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Constants } from '../common/Constants';
import { UserAuthView } from '../components/UserAuthView';
import { VaultBrokenView } from '../components/VaultBrokenView';
import { TopBarIconButton, AddMethodDialog, WarningDialog } from "ui"
const TAG: string = "Index"

// 身份认证宽限时长：离开应用不超过 30 秒回来免重复认证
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
  // 离开前台时刻，用于按离开时长判断是否免验证
  private leftAt: number = 0;
  @LocalStorageLink("developerMode") developerModeOn: boolean = false;
  // 仓库变更广播：订阅只留在本页一份，各页面用 @Watch 响应
  @LocalStorageLink("dataVersion") dataVersion: number = 0;

  // 开发者模式彩蛋连点计数
  private devTapCount: number = 0;
  private devGroupStartTime: number = 0;
  @LocalStorageLink("tabIndex") currentIndex: number = 0;
  @State isSearching: boolean = false;
  @State searchKeyword: string = "";
  @State showOnboarding: boolean = false;
  // 本地库解不开时不能退化成空态，否则用户会以为账号丢了
  @State vaultBroken: boolean = false;

  private resetVaultDialog: CustomDialogController = new CustomDialogController({
    builder: WarningDialog({
      cancel: () => {
      },
      confirm: () => {
        this.resetLocalData();
      },
      symbol: $r('sys.symbol.exclamationmark_triangle_fill'),
      symbolColor: $r('app.color.warning'),
      title: $r('app.string.EntryVault_reset'),
      content: $r('app.string.EntryVault_resetContent'),
      danger: true
    }),
    customStyle: true
  });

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

  // 初始化必要数据
  private context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
  private logger: Logger = new Logger();
  private store: SecretStore = SecretStore.get(this.context);
  private settings: SettingsStore = SettingsStore.get(this.context);
  // 仓库任意变更都同步空态判定并广播版本号，新建/导入/编辑后无需页面间互相通知
  private onStoreChange: () => void = () => {
    this.refreshHasKey();
    this.dataVersion++;
  };

  aboutToAppear(): void {
    this.store.subscribe(this.onStoreChange);
  }

  aboutToDisappear(): void {
    this.store.unsubscribe(this.onStoreChange);
  }

  private async refreshHasKey(): Promise<void> {
    try {
      const all: ISecretItem[] = await this.store.list();
      this.hasKey = all.some((item: ISecretItem) => item.type === "normal");
      this.vaultBroken = false;
    } catch (e) {
      this.vaultBroken = this.store.isUnreadable();
      this.logger.error(Constants.DOMAIN, TAG, "refreshHasKey fatal: %{public}s", String(e));
    }
  }

  // 重试读盘：解不开就明确告知，不反复弹窗
  private async retryVault(): Promise<void> {
    await this.store.retryLoad();
    if (this.store.isUnreadable()) {
      showToastOptionsSafe(this.getUIContext(), {
        message: $r('app.string.EntryVault_stillBroken'),
        duration: 2000
      });
    }
    await this.refreshHasKey();
  }

  // 从备份导入前先把坏文件腾开（改名留证），否则仓库一直拒写；notify 会驱动本页刷新
  private async importFromBackup(): Promise<void> {
    try {
      await this.store.rebuildAfterFailure();
      this.pathStack.pushPath({ name: "ImportAndExport" });
    } catch (e) {
      showErrorToast(this.getUIContext(), $r('app.string.EntryToast_error'), ErrorCode.DATA_WRITE_FAILED);
      this.logger.error(Constants.DOMAIN, TAG, "importFromBackup fatal: %{public}s", String(e));
    }
  }

  // 重建失败时保持不可读状态，绝不把空库写回去覆盖那个解不开的文件
  private async resetLocalData(): Promise<void> {
    try {
      await this.store.rebuildAfterFailure();
    } catch (e) {
      showErrorToast(this.getUIContext(), $r('app.string.EntryToast_error'), ErrorCode.DATA_WRITE_FAILED);
      this.logger.error(Constants.DOMAIN, TAG, "resetLocalData fatal: %{public}s", String(e));
    }
  }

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
      this.settings.putBool(SettingsKeys.DEVELOPER_MODE, next).then(() => {
        this.developerModeOn = next;
        showToastOptionsSafe(this.getUIContext(), {
          message: next ? $r('app.string.Entry_developer_on') : $r('app.string.Entry_developer_off'),
          duration: 2000
        });
      }).catch((e: BusinessError) => {
        showErrorToast(this.getUIContext(), $r('app.string.EntryToast_error'), ErrorCode.PREFERENCE_WRITE_FAILED);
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
    const param: AccountFormParam = { mode: "add", source: "manual" };
    this.pathStack.pushPath({ name: "AccountForm", param: param });
  }

  // 扫码后带出的密钥与参数直接进表单页，由用户补别名与备注
  private async addTOTPKeyByScan(): Promise<void> {
    try {
      const scanned = await CatchSecretByScan(this.context);
      const secretParam = scanned.SecretParams;
      const item: ISecretItem = {
        type: "normal",
        issuer: secretParam.issuer,
        account: secretParam.account,
        note: "",
        secret: secretParam.secret,
        digit: secretParam.digits,
        timeStep: secretParam.period,
        algorithm: secretParam.algorithm,
        raw: scanned.raw,
        remark: "",
        source: "scan"
      };
      const param: AccountFormParam = { mode: "add", source: "scan", item: item };
      this.pathStack.pushPath({ name: "AccountForm", param: param });
    } catch (e) {
      this.logger.error(Constants.DOMAIN, TAG, "addTOTPKeyByScan failed: %{public}s", String(e));
      showErrorToast(this.getUIContext(), $r('app.string.EntryToast_error'), ErrorCode.DATA_WRITE_FAILED);
    }
  }

  @Builder tabBuilder(targetIndex: number, selectedImg: Resource, normalImg: Resource, title?: Resource) {
    Column() {
      SymbolGlyph(this.currentIndex === targetIndex ? selectedImg : normalImg)
        .fontSize($r("app.float.TabBar_Icon_size"))
        .fontColor([this.currentIndex === targetIndex ? '#FFFFFF' : $r('app.color.onBrandMuted')])
      if (title) {
        Text(title)
          .fontSize($r("app.float.TabBar_Label_fontSize"))
          .fontColor(this.currentIndex === targetIndex ? '#FFFFFF' : $r('app.color.onBrandMuted'))
          .margin({ top: 2 })
      }
    }
    .width('100%')
    .height("100%")
    .justifyContent(FlexAlign.Center)
  }

  // 需重新验证后再进入时才回首页列表：短暂切后台免认证的继续停在原页面
  private enterApp(): void {
    this.pathStack.clear();
    this.currentIndex = 0;
    this.login = true;
  }

  // 身份认证流程：认证开关关闭 / 离开未超宽限直接进入，否则拉起系统认证
  private startAuth(): void {
    // 按"离开多久"而非"距上次验证多久"判断，连续使用后再短暂切换不该被拦
    const awayMs: number = this.leftAt === 0 ? 0 : Date.now() - this.leftAt;
    this.leftAt = 0;
    this.settings.getBool(SettingsKeys.AUTH, true).then((enabled: boolean) => {
      if (!enabled) {
        this.login = true;
        return;
      }

      // 已解锁且离开未超宽限：保持原页面，不打断
      if (this.login && awayMs <= AUTH_GRACE_MS) {
        return;
      }

      // 超出宽限：先上锁，认证通过后再进入；失败 / 取消保持锁定
      this.login = false;
      const authTitle: string = getStringSafe(this.context, $r('app.string.UserAuth_title'));
      UserAuth(authTitle, this.context).then((result) => {
        if (result === 12500000) {
          this.enterApp();
        } else {
          this.login = false;
        }
      });
    });
  }

  // 切到后台只记录离开时刻，回前台时由 startAuth 按离开时长决定是否验证
  onPageHide(): void {
    this.leftAt = Date.now();
  }

  // 首启引导确认：写入同意标记，关闭引导并进入认证流程
  private confirmOnboarding(): void {
    this.settings.putBool(SettingsKeys.DISCLAIMER_CONFIRMED, true).catch((e: BusinessError) => {
      this.logger.error(Constants.DOMAIN, TAG, "confirm disclaimer fatal: %{public}s", String(e));
    });
    this.showOnboarding = false;
    this.startAuth();
  }

  // 生命周期函数
  async onPageShow(): Promise<void> {
    const confirmed: boolean = await this.settings.getBool(SettingsKeys.DISCLAIMER_CONFIRMED, false);
    this.showOnboarding = !confirmed;
    if (confirmed) {
      this.startAuth();
    }

    this.developerModeOn = await this.settings.getBool(SettingsKeys.DEVELOPER_MODE, false);

    // 校验是否已有账号数据
    await this.refreshHasKey();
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
          if (this.vaultBroken) {
            VaultBrokenView({
              onRetry: () => {
                this.retryVault();
              },
              onImport: () => {
                this.importFromBackup();
              },
              onReset: () => {
                this.resetVaultDialog.open();
              }
            });
          } else if (this.hasKey) {
            AccountsPage({ pathStack: this.pathStack, keyword: this.searchKeyword });
          } else {
            NoAccountView({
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
        // 关掉标题栏系统材质，顶栏才与页面内按钮同为纯色渲染，否则同一 token 会显示成两种蓝
        'backgroundBlurStyle': BlurStyle.NONE,
      }
    )
    .titleMode(NavigationTitleMode.Mini)
    .hideBackButton(true)
    .menus(this.TitleMenuItem())
    .backgroundColor($r('app.color.background'))
  }
}
