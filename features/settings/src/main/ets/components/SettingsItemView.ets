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

import { bufferToString, Logger, SecretStore, SettingsKeys, SettingsStore, UserAuth, getStringSafe, showToastSafe, showToastOptionsSafe, showErrorToast, ErrorCode } from "utils";
import { WarningDialog } from "ui";
import { BusinessError } from "@kit.BasicServicesKit";
import { common, Want } from "@kit.AbilityKit";
import { Constants } from "../common/Constants";
import { SettingsItemClass } from "../model/SettingsItemModel"
import { hilog } from "@kit.PerformanceAnalysisKit";
import { i18n } from "@kit.LocalizationKit";
import { SelectDialog } from "@kit.ArkUI";
import { window } from "@kit.ArkUI";

const TAG: string = "SettingsItemView";

// 开发者模式下才显示的设置项 key（当前为语言切换、隐私窗口、重置应用），后续新增隐藏开发者项在此追加即可
const DEVELOPER_SETTING_KEYS: Array<string> = ["language", SettingsKeys.BLOCK_SCREENSHOT, "reset"];

interface SettingsTitleMap {
  auth: Resource;
  pinUnlock: Resource;
  hideCode: Resource;
  showNextCode: Resource;
  importExport: Resource;
  passwordVault: Resource;
  language: Resource;
  blockScreenshot: Resource;
  reset: Resource;
  privacy: Resource;
  agreement: Resource;
  about: Resource;
}

interface SettingsContentMap {
  auth: Resource;
  pinUnlock: Resource;
  hideCode: Resource;
  showNextCode: Resource;
  importExport: Resource;
  passwordVault: Resource;
  language: Resource;
  blockScreenshot: Resource;
  reset: Resource;
  privacy: Resource;
  agreement: Resource;
  about: Resource;
}

interface LanguageNameMap {
  zh: Resource;
  en: Resource;
  system: Resource;
}

@Component
export struct SettingsItemView {
  @Consume("pathStack") pathStack: NavPathStack;
  @State SettingsItemList: Array<SettingsItemClass> = [];
  @LocalStorageLink("developerMode") developerModeOn: boolean = false;
  /** 语言偏好：缺省即跟随系统 */
  @State languagePref: string = "default";

  // 卡片分组顺序：安全与显示 / 通用 / 数据 / 关于与法律（组名不展示）
  private GROUP_KEYS: string[][] = [
    [SettingsKeys.AUTH, SettingsKeys.PIN_UNLOCK, SettingsKeys.HIDE_CODE, SettingsKeys.SHOW_NEXT_CODE],
    ["language", SettingsKeys.BLOCK_SCREENSHOT, "reset"],
    ["importExport", "passwordVault"],
    ["privacy", "agreement", "about"]
  ];

  private context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
  private logger: Logger = new Logger();
  private settings = SettingsStore.get(this.context);

  // 语言选择单选弹窗：radio 列表行高比 ActionSheet 宽松，并带当前选中态
  private languageDialog: CustomDialogController = new CustomDialogController({
    builder: SelectDialog({
      title: $r('app.string.Settings_language_sheetTitle'),
      selectedIndex: this.currentLanguageIndex(),
      confirm: {
        value: $r('app.string.Settings_language_cancel'),
        action: () => {}
      },
      radioContent: [
        { title: $r('app.string.Settings_language_system'), action: () => this.applyLanguage("default") },
        { title: $r('app.string.Settings_language_zh'), action: () => this.applyLanguage("zh-Hans") },
        { title: $r('app.string.Settings_language_en'), action: () => this.applyLanguage("en-US") }
      ]
    })
  });

  // 重置应用的二次确认弹窗（仅开发者模式可见）
  private warningReset: CustomDialogController = new CustomDialogController({
    builder: WarningDialog({
      cancel: () => {
      },
      confirm: () => this.resetApp(),
      title: $r('app.string.Settings_reset_confirmTitle'),
      content: $r('app.string.Settings_reset_confirmContent'),
      tone: 'danger',
      confirmLabel: $r('app.string.DialogAction_reset'),
    }),
    customStyle: true,
    maskColor: $r('app.color.dialogMask'),
  });

  private titleMap: SettingsTitleMap = {
    auth: $r('app.string.Settings_auth_title'),
    pinUnlock: $r('app.string.Settings_pinUnlock_title'),
    hideCode: $r('app.string.Settings_hideCode_title'),
    showNextCode: $r('app.string.Settings_showNextCode_title'),
    importExport: $r('app.string.Settings_importExport_title'),
    passwordVault: $r('app.string.Settings_passwordVault_title'),
    language: $r('app.string.Settings_language_title'),
    blockScreenshot: $r('app.string.Settings_blockScreenshot_title'),
    reset: $r('app.string.Settings_reset_title'),
    privacy: $r('app.string.Settings_privacy_title'),
    agreement: $r('app.string.Settings_agreement_title'),
    about: $r('app.string.Settings_about_title')
  };

  private contentMap: SettingsContentMap = {
    auth: $r('app.string.Settings_auth_content'),
    pinUnlock: $r('app.string.Settings_pinUnlock_content'),
    hideCode: $r('app.string.Settings_hideCode_content'),
    showNextCode: $r('app.string.Settings_showNextCode_content'),
    importExport: $r('app.string.Settings_importExport_content'),
    passwordVault: $r('app.string.Settings_passwordVault_content'),
    language: $r('app.string.Settings_language_content'),
    blockScreenshot: $r('app.string.Settings_blockScreenshot_content'),
    reset: $r('app.string.Settings_reset_content'),
    privacy: $r('app.string.Settings_privacy_content'),
    agreement: $r('app.string.Settings_agreement_content'),
    about: $r('app.string.Settings_about_content')
  };

  private langNameMap: LanguageNameMap = {
    zh: $r('app.string.Settings_language_zh'),
    en: $r('app.string.Settings_language_en'),
    system: $r('app.string.Settings_language_system')
  };

  private lookupTitle(key: string): Resource | undefined {
    switch (key) {
      case "auth":
        return this.titleMap.auth;
      case "pinUnlock":
        return this.titleMap.pinUnlock;
      case "hideCode":
        return this.titleMap.hideCode;
      case "showNextCode":
        return this.titleMap.showNextCode;
      case "importExport":
        return this.titleMap.importExport;
      case "passwordVault":
        return this.titleMap.passwordVault;
      case "language":
        return this.titleMap.language;
      case "blockScreenshot":
        return this.titleMap.blockScreenshot;
      case "reset":
        return this.titleMap.reset;
      case "privacy":
        return this.titleMap.privacy;
      case "agreement":
        return this.titleMap.agreement;
      case "about":
        return this.titleMap.about;
      default:
        return undefined;
    }
  }

  private lookupContent(key: string): Resource | undefined {
    switch (key) {
      case "auth":
        return this.contentMap.auth;
      case "pinUnlock":
        return this.contentMap.pinUnlock;
      case "hideCode":
        return this.contentMap.hideCode;
      case "showNextCode":
        return this.contentMap.showNextCode;
      case "importExport":
        return this.contentMap.importExport;
      case "passwordVault":
        return this.contentMap.passwordVault;
      case "language":
        return this.contentMap.language;
      case "blockScreenshot":
        return this.contentMap.blockScreenshot;
      case "reset":
        return this.contentMap.reset;
      case "privacy":
        return this.contentMap.privacy;
      case "agreement":
        return this.contentMap.agreement;
      case "about":
        return this.contentMap.about;
      default:
        return undefined;
    }
  }

  aboutToAppear(): void {
    try {
      this.settings.getBool(SettingsKeys.DEVELOPER_MODE, false).then((value: boolean) => {
        this.developerModeOn = value;
      }).catch((e: BusinessError) => {
        this.logger.error(Constants.DOMAIN, TAG, "read developerMode fatal: %{public}s", String(e));
      });
      this.loadLanguagePref();
      this.GetSettingsItemFromJson();
    } catch (e) {
      this.logger.error(Constants.DOMAIN, TAG, "GetSettingsItemFromJson fatal: %{public}s", String(e))
    }
  }

  async GetSettingsItemFromJson() {
    hilog.info(Constants.DOMAIN, TAG, "GetSettingsItemFromJson Start")

    try {
      this.context.resourceManager.getRawFileContent("settings.json").then((content) => {
        const rawList = JSON.parse(bufferToString(content)) as SettingsItemClass[];
        this.SettingsItemList = rawList.map((item) => {
          const title = this.lookupTitle(item.key);
          if (title !== undefined) {
            item.title = title;
          }
          const content = this.lookupContent(item.key);
          if (content !== undefined) {
            item.content = content;
          }
          return item;
        });
        this.refreshLanguageItem();
      })
    } catch (e) {
      this.logger.error(Constants.DOMAIN, TAG, "getRawFileContent fatal: %{public}s", String(e));
    }
  }

  private getVisibleList(): SettingsItemClass[] {
    if (this.developerModeOn) {
      return this.SettingsItemList;
    }
    return this.SettingsItemList.filter((item) => !DEVELOPER_SETTING_KEYS.includes(item.key));
  }

  // 按分组顺序过滤可见条目，空组（如隐藏语言项）不渲染
  private getGroups(): SettingsItemClass[][] {
    const visible = this.getVisibleList();
    return this.GROUP_KEYS
      .map((keys: string[]) => {
        const group: SettingsItemClass[] = [];
        keys.forEach((k: string) => {
          const it: SettingsItemClass | undefined = visible.find((x) => x.key === k);
          if (it !== undefined) {
            group.push(it);
          }
        });
        return group;
      })
      .filter((g: SettingsItemClass[]) => g.length > 0);
  }

  private groupKey(group: SettingsItemClass[]): string {
    return group.map((item: SettingsItemClass): string => item.key).join(",");
  }

  private onItemClick(item: SettingsItemClass): void {
    switch (item.key) {
      case "importExport":
        this.pushPage("ImportAndExport");
        break;
      case "passwordVault":
        this.openPasswordVault();
        break;
      case "language":
        this.showLanguageSheet();
        break;
      case "reset":
        this.warningReset.open();
        break;
      case "about":
        this.pushPage("About");
        break;
      case "privacy":
        this.pushPage("PrivacyStatement");
        break;
      case "agreement":
        this.pushPage("UserAgreement");
        break;
    }
  }

  /** 偏好读取：没存过时按“实际语言是否等于系统语言”判定，避免老用户被当成跟随系统 */
  private async loadLanguagePref(): Promise<void> {
    try {
      const saved: string = await this.settings.getString(SettingsKeys.LANGUAGE, "");
      if (saved !== "") {
        this.languagePref = saved;
      } else {
        const preferred: string = i18n.System.getAppPreferredLanguage() ?? "";
        const sysLang: string = i18n.System.getSystemLanguage() ?? "";
        const picked: boolean = preferred !== "" && !preferred.startsWith(sysLang.slice(0, 2)) &&
          !sysLang.startsWith(preferred.slice(0, 2));
        this.languagePref = picked ? preferred : "default";
      }
      this.refreshLanguageItem();
    } catch (e) {
      this.logger.error(Constants.DOMAIN, TAG, "load language pref fatal: %{public}s", String(e));
    }
  }

  /** 语言项右侧文案跟着偏好走：跟随系统时显示“跟随系统”，不显示实际生效语言 */
  private refreshLanguageItem(): void {
    this.SettingsItemList = this.SettingsItemList.map((item: SettingsItemClass) => {
      if (item.key === "language") {
        item.content = this.currentLanguageName();
      }
      return item;
    });
  }

  private currentLanguageName(): Resource {
    if (this.languagePref === "zh-Hans") {
      return this.langNameMap.zh;
    } else if (this.languagePref === "en-US") {
      return this.langNameMap.en;
    }
    return this.langNameMap.system;
  }

  // 当前语言在单选列表中的下标：0 跟随系统 / 1 简体中文 / 2 English
  private currentLanguageIndex(): number {
    if (this.languagePref === "zh-Hans") {
      return 1;
    } else if (this.languagePref === "en-US") {
      return 2;
    }
    return 0;
  }

  private showLanguageSheet(): void {
    // 每次打开按当前偏好重建，保证选中项准确
    this.languageDialog = new CustomDialogController({
      builder: SelectDialog({
        title: $r('app.string.Settings_language_sheetTitle'),
        selectedIndex: this.currentLanguageIndex(),
        confirm: {
          value: $r('app.string.Settings_language_cancel'),
          action: () => {}
        },
        radioContent: [
          { title: $r('app.string.Settings_language_system'), action: () => this.applyLanguage("default") },
          { title: $r('app.string.Settings_language_zh'), action: () => this.applyLanguage("zh-Hans") },
          { title: $r('app.string.Settings_language_en'), action: () => this.applyLanguage("en-US") }
        ]
      })
    });
    this.languageDialog.open();
  }

  private applyLanguage(code: string): void {
    try {
      i18n.System.setAppPreferredLanguage(code);
      this.languagePref = code;
      this.settings.putString(SettingsKeys.LANGUAGE, code).catch((e: BusinessError) => {
        this.logger.error(Constants.DOMAIN, TAG, "save language pref fatal: %{public}s", String(e));
      });
      this.refreshLanguageItem();
      showToastOptionsSafe(this.getUIContext(), { message: $r('app.string.Settings_language_toastDone'), duration: 2000 });
    } catch (e) {
      try {
        showErrorToast(this.getUIContext(), $r('app.string.Settings_language_toastFail'), ErrorCode.LANGUAGE_SWITCH_FAILED);
      } catch (err) {
        hilog.error(Constants.DOMAIN, TAG, "showToast failed: %{public}s", String(err));
      }
      this.logger.error(Constants.DOMAIN, TAG, "setAppPreferredLanguage fatal: %{public}s", String(e));
    }
  }

  // 清空偏好设置与本地密钥，随后退出应用；下次打开即为首次安装状态
  private resetApp(): void {
    this.settings.clear()
      .then(() => SecretStore.get(this.context).clear())
      .then(() => this.context.terminateSelf())
      .catch((e: BusinessError) => {
        this.logger.error(Constants.DOMAIN, TAG, "resetApp failed: %{public}s", String(e));
        showErrorToast(this.getUIContext(), $r('app.string.SettingsToast_error'), ErrorCode.PREFERENCE_WRITE_FAILED);
      });
  }

  // 密码保险箱是系统设置里的页面，本应用只负责跳到那儿，不读取其中数据
  private async openPasswordVault(): Promise<void> {
    const want: Want = {
      bundleName: Constants.SETTINGS_BUNDLE,
      abilityName: Constants.SETTINGS_ABILITY,
      uri: Constants.SETTINGS_URI_PASSWORD_VAULT,
      parameters: { pushParams: this.context.abilityInfo.bundleName }
    };
    try {
      await this.context.startAbility(want);
    } catch (e) {
      this.logger.error(Constants.DOMAIN, TAG, "startAbility failed: %{public}s", String(e));
      showToastSafe(this.getUIContext(), $r('app.string.Settings_passwordVault_unavailable'));
    }
  }

  private pushPage(name: string): void {
    try {
      this.pathStack.pushPath({ name: name })
    } catch (e) {
      showErrorToast(this.getUIContext(), $r('app.string.SettingsToast_error'), ErrorCode.PAGE_NAVIGATION_FAILED);
      this.logger.error(Constants.DOMAIN, TAG, "pushPath(%s) Fatal: %{public}s code: {public}d", name, e.message, e.code)
    }
  }

  build() {
    List({ space: Constants.SETTINGSITEM_LIST_SPACE }) {
      ForEach(this.getGroups(), (group: SettingsItemClass[]) => {
        ListItem() {
          Column() {
            ForEach(group, (item: SettingsItemClass, idx: number) => {
              SettingsItem({ settingsItem: item })
                .onClick(() => this.onItemClick(item))
              if (idx < group.length - 1) {
                Divider()
                  .strokeWidth(1)
                  .color($r('app.color.divider'))
                  .width(Constants.SETTINGSITEM_LIST_SIZE)
              }
            }, (item: SettingsItemClass) => item.key)
          }
          .backgroundColor(Color.White)
          .borderRadius($r('app.float.BorderRadius'))
          .width(Constants.SETTINGSITEM_LIST_SIZE)
          .alignItems(HorizontalAlign.Start)
        }
      }, (group: SettingsItemClass[]) => this.groupKey(group))
    }
    .width(Constants.SETTINGSITEM_LIST_SIZE)
    .height(Constants.SETTINGSITEM_LIST_SIZE)
    .scrollBar(BarState.Auto)
    .padding({ left: $r('app.float.SettingsItemView_List_padding'), right: $r('app.float.SettingsItemView_List_padding') })
    .margin({ top: $r('app.float.SettingsItemView_List_margin') })
  }
}

@Component
struct SettingsItem {
  @Prop settingsItem: SettingsItemClass;
  @State isOn: boolean = false;
  @State isClick: boolean = false;
  @LocalStorageLink("hideCode") hideCodeLink: boolean = true;

  private settings = SettingsStore.get(this.getUIContext().getHostContext() as Context)

  // 关闭身份认证的安全确认弹窗（确认后仍需二次身份验证）
  private warningAuthOff: CustomDialogController = new CustomDialogController({
    builder: WarningDialog({
      cancel: () => {
        this.isOn = true;
      },
      confirm: () => {
        this.confirmDisableAuth();
      },
      title: $r('app.string.Settings_auth_offTitle'),
      content: $r('app.string.Settings_auth_offContent'),
      tone: 'caution',
      confirmLabel: $r('app.string.DialogAction_close'),
    }),
    customStyle: true,
    maskColor: $r('app.color.dialogMask'),
  });

  aboutToAppear(): void {
    // 身份认证、仅密码解锁、隐藏验证码、禁止截屏、显示下一个验证码默认开启
    const defaultValue: boolean = this.settingsItem.key === SettingsKeys.HIDE_CODE ||
      this.settingsItem.key === SettingsKeys.AUTH || this.settingsItem.key === SettingsKeys.PIN_UNLOCK ||
      this.settingsItem.key === SettingsKeys.BLOCK_SCREENSHOT || this.settingsItem.key === SettingsKeys.SHOW_NEXT_CODE;
    this.settings.getBool(this.settingsItem.key, defaultValue).then((value: boolean) => {
      this.isOn = value
      if (this.settingsItem.key === SettingsKeys.HIDE_CODE) {
        this.hideCodeLink = value
      }
    })
  }

  // 确认关闭身份认证：拉起系统二次验证，通过才关闭，未通过/失败回弹到开启
  private confirmDisableAuth(): void {
    const hostContext = this.getUIContext().getHostContext() as Context;
    const authTitle: string = getStringSafe(hostContext, $r('app.string.Settings_auth_title'));
    // 关闭身份认证属降级操作，只认锁屏密码
    UserAuth(authTitle, hostContext, true).then((result: number) => {
      if (result === 12500000) {
        this.settings.putBool(SettingsKeys.AUTH, false).catch((e: BusinessError) => {
          showErrorToast(this.getUIContext(), $r('app.string.SettingsToast_error'), ErrorCode.PREFERENCE_WRITE_FAILED);
          hilog.error(Constants.DOMAIN, TAG, "write auth fatal: %{public}s", String(e));
        });
        this.isOn = false;
      } else {
        this.isOn = true;
        this.showAuthToast($r('app.string.Settings_auth_verifyFail'));
      }
    }).catch((e: BusinessError) => {
      this.isOn = true;
      this.showAuthToast($r('app.string.Settings_auth_verifyFail'));
      hilog.error(Constants.DOMAIN, TAG, "disable auth verify fatal: %{public}s", String(e));
    });
  }

  private showAuthToast(message: Resource): void {
    showToastSafe(this.getUIContext(), message);
  }

  // 写配置：落盘失败给出编号提示，界面默认值仍以内存开关为准
  private putSetting(key: string, value: boolean): void {
    this.settings.putBool(key, value).catch((e: BusinessError) => {
      showErrorToast(this.getUIContext(), $r('app.string.SettingsToast_error'), ErrorCode.PREFERENCE_WRITE_FAILED);
      hilog.error(Constants.DOMAIN, TAG, "putSetting(%{public}s) fatal: %{public}s", key, String(e));
    });
  }

  // 按开关状态设置窗口隐私模式：开启即禁止截屏 / 录屏
  private applyPrivacyMode(block: boolean): void {
    const hostContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
    window.getLastWindow(hostContext).then((win: window.Window) => {
      win.setWindowPrivacyMode(block).catch((e: BusinessError) => {
        hilog.error(Constants.DOMAIN, TAG, "setWindowPrivacyMode failed: %{public}s", String(e));
      });
    }).catch((e: BusinessError) => {
      hilog.error(Constants.DOMAIN, TAG, "getLastWindow failed: %{public}s", String(e));
    });
  }

  build() {
    Row() {
      SymbolGlyph($r(this.settingsItem.symbol))
        .fontSize($r('app.float.SettingsItemView_ListItem_Symbol_size'))
        .alignSelf(ItemAlign.Center)

      Column({ space: 2 }) {
        Text(this.settingsItem.title)
          .width(Constants.SETTINGSITEMVIEW_LISTITEM_TITLE_WIDTH)
          .fontSize($r('app.float.SettingsItemView_ListItem_Title_fontsize'))
          .fontWeight(FontWeight.Medium)
          .textAlign(TextAlign.Start)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .maxLines(Constants.SETTINGSITEMVIEW_LISTITEM_MAXLINE)

        Text(this.settingsItem.content)
          .width(Constants.SETTINGSITEMVIEW_LISTITEM_CONTENT_WIDTH)
          .fontSize($r('app.float.SettingsItemView_ListItem_Content_fontsize'))
          .fontColor($r('app.color.secondaryText'))
          .textAlign(TextAlign.Start)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .maxLines(Constants.SETTINGSITEMVIEW_LISTITEM_CONTENT_MAXLINE)
      }
      .alignItems(HorizontalAlign.Start)
      .margin({ left: $r('app.float.SettingsItemView_ListItem_Text_left_margin') })

      if (this.settingsItem.key === SettingsKeys.AUTH || this.settingsItem.key === SettingsKeys.PIN_UNLOCK ||
        this.settingsItem.key === SettingsKeys.HIDE_CODE || this.settingsItem.key === SettingsKeys.BLOCK_SCREENSHOT ||
        this.settingsItem.key === SettingsKeys.SHOW_NEXT_CODE) {
        this.Toggle()
      } else {
        this.SwitchPage()
      }
    }
    .width(Constants.SETTINGSITEMVIEW_LISTITEM_WIDTH)
    .padding({
      left: $r('app.float.SettingsItemView_ListItem_padding'),
      right: $r('app.float.SettingsItemView_ListItem_padding'),
      top: $r('app.float.SettingsItemView_ListItem_padding_v'),
      bottom: $r('app.float.SettingsItemView_ListItem_padding_v')
    })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  Toggle() {
    Blank()

    // 双向绑定：认证失败 / 取消时把状态写回，开关视觉才跟着回弹
    Toggle({ type: ToggleType.Switch, isOn: $$this.isOn })
      .onClick(() => {
        this.isClick = true
      })
      .onChange((isOn: boolean) => {
        // 身份认证：开启直接生效；关闭属降级操作，先弹安全确认，确认后二次验证
        if (this.settingsItem.key === SettingsKeys.AUTH) {
          if (isOn) {
            this.putSetting(SettingsKeys.AUTH, true);
          } else {
            this.warningAuthOff.open();
          }
          return;
        }
        this.putSetting(this.settingsItem.key, isOn);
        // 隐藏验证码即时生效，联动列表页，不提示重启
        if (this.settingsItem.key === SettingsKeys.HIDE_CODE) {
          this.hideCodeLink = isOn;
          return;
        }
        // 下一组开关只影响详情页渲染，进页面时读取，无需重启
        if (this.settingsItem.key === SettingsKeys.SHOW_NEXT_CODE) {
          return;
        }
        // 禁止截屏即时切换窗口隐私模式
        if (this.settingsItem.key === SettingsKeys.BLOCK_SCREENSHOT) {
          this.applyPrivacyMode(isOn);
          return;
        }
        if (this.isClick) {
          const toast: Resource = isOn ? $r('app.string.Settings_toggle_restartOn') : $r('app.string.Settings_toggle_restartOff');
          showToastOptionsSafe(this.getUIContext(), { message: toast, duration: 2500 });
        }
      })
      .size({
        "width": $r('app.float.switchWidth'),
        "height": $r('app.float.switchHeight')
      })
      .selectedColor($r('app.color.brandPrimary'))
      .margin({ right: $r('app.float.SettingsItemView_ListItem_Control_margin') })
      .alignSelf(ItemAlign.Center)
  }

  @Builder
  SwitchPage() {
    Blank()

    SymbolGlyph($r('sys.symbol.chevron_right'))
      .fontSize(20)
      .fontWeight(FontWeight.Normal)
      .fontColor([$r('app.color.secondaryText')])
      .margin({ right: $r('app.float.SettingsItemView_ListItem_Control_margin') })
      .alignSelf(ItemAlign.Center)
  }
}
