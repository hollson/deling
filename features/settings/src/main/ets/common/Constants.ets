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

  static readonly SETTINGSITEMVIEW_LISTITEM_MAXLINE: number = 1;

  static readonly SETTINGSITEMVIEW_LISTITEM_TITLE_WIDTH: string = "70%";

  static readonly SETTINGSITEMVIEW_LISTITEM_CONTENT_WIDTH: string = "70%";

  static readonly SETTINGSITEMVIEW_LISTITEM_WIDTH: string = "100%";
}