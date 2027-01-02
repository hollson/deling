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

import { bufferToString, Logger, SecretStore, SettingsKeys, SettingsStore, showToastSafe, showErrorToast, ErrorCode } from "utils";
import { WarningDialog } from "ui";
import { BusinessError } from "@kit.BasicServicesKit";
import { common, Want } from "@kit.AbilityKit";
import { Constants } from "../common/Constants";
import { lookupContent, lookupTitle, languageName } from "../common/SettingsText";
import { SettingsItem } from "./SettingsItem";
import { SettingsItemClass } from "../model/SettingsItemModel"
import { hilog } from "@kit.PerformanceAnalysisKit";
import { i18n } from "@kit.LocalizationKit";
import { SelectDialog } from "@kit.ArkUI";

const TAG: string = "SettingsItemView";

// 开发者模式下才显示的设置项 key（当前为语言切换、隐私窗口、重置应用），后续新增隐藏开发者项在此追加即可
const DEVELOPER_SETTING_KEYS: Array<string> = ["language", SettingsKeys.BLOCK_SCREENSHOT, "reset"];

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
    ["privacy", "agreement", "thirdParty", "faq", "about"]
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
          const title = lookupTitle(item.key);
          if (title !== undefined) {
            item.title = title;
          }
          const content = lookupContent(item.key);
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
      case "thirdParty":
        this.pushPage("ThirdPartyNotices");
        break;
      case "faq":
        this.pushPage("Faq");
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
        item.content = languageName(this.languagePref);
      }
      return item;
    });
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
    } catch (e) {
      try {
        showErrorToast(this.getUIContext(), $r('app.string.Toast_programError'), ErrorCode.LANGUAGE_SWITCH_FAILED);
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
        showErrorToast(this.getUIContext(), $r('app.string.Toast_programError'), ErrorCode.PREFERENCE_WRITE_FAILED);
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
      showErrorToast(this.getUIContext(), $r('app.string.Toast_programError'), ErrorCode.PAGE_NAVIGATION_FAILED);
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
    .layoutWeight(1)
    .scrollBar(BarState.Auto)
    .padding({ left: $r('app.float.SettingsItemView_List_padding'), right: $r('app.float.SettingsItemView_List_padding') })
    .contentEndOffset(Constants.SETTINGSITEM_LIST_CONTENT_END_OFFSET)
  }
}
