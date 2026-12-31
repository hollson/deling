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

export class Constants {
  static readonly DOMAIN: number = 0x00202;

  /** 大屏内容区最大宽度（vp），超出后居中，避免被拉得过宽 */
  static readonly CONTENT_MAX_WIDTH: number = 480;

  static readonly IMPORTANDEXPORT_ITEM_MARGIN: string = "12%";

  static readonly IMPORTANDEXPORT_ITEM_WIDTH: string = "80%";

  static readonly IMPORTANDEXPORT_SIZE: string = "100%";

  static readonly SETTINGSITEM_LIST_SIZE: string = "100%";

  static readonly SETTINGSITEM_LIST_SPACE: number = 16;

  /** 列表滚动到末尾时在内容下方留白，最后一项不贴死在滚动区底边 */
  static readonly SETTINGSITEM_LIST_CONTENT_END_OFFSET: number = 16;

  static readonly SETTINGSITEMVIEW_LISTITEM_MAXLINE: number = 1;

  static readonly SETTINGSITEMVIEW_LISTITEM_TITLE_WIDTH: string = "70%";

  static readonly SETTINGSITEMVIEW_LISTITEM_CONTENT_WIDTH: string = "70%";

  /** 说明行允许两行：个别条目要把「做什么 + 仅为入口」说全 */
  static readonly SETTINGSITEMVIEW_LISTITEM_CONTENT_MAXLINE: number = 2;

  static readonly SETTINGSITEMVIEW_LISTITEM_WIDTH: string = "100%";

  /** 系统设置应用：密码保险箱是设置里的页面，不是独立应用，只能按 uri 拉起 */
  static readonly SETTINGS_BUNDLE: string = "com.huawei.hmos.settings";
  static readonly SETTINGS_ABILITY: string = "com.huawei.hmos.settings.MainAbility";
  /** 密码保险箱没有公开 uri，按候选顺序试；privacy_settings 是官方支持的落点，保证始终能跳过去 */
  // 密码保险箱没有对外 uri，官方清单只到隐私与安全；保险箱自己的 Ability 需系统权限，第三方拉不起
  static readonly SETTINGS_URI_PASSWORD_VAULT: string = "privacy_settings";
}