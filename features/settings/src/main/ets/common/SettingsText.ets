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

/** 设置项 key → 标题/副文案 的键值映射：列表渲染前把 settings.json 的 key 归位到资源 */

const TITLE_MAP: Record<string, Resource> = {
  "auth": $r('app.string.Settings_auth_title'),
  "pinUnlock": $r('app.string.Settings_pinUnlock_title'),
  "hideCode": $r('app.string.Settings_hideCode_title'),
  "showNextCode": $r('app.string.Settings_showNextCode_title'),
  "importExport": $r('app.string.Settings_importExport_title'),
  "passwordVault": $r('app.string.Settings_passwordVault_title'),
  "language": $r('app.string.Settings_language_title'),
  "blockScreenshot": $r('app.string.Settings_blockScreenshot_title'),
  "reset": $r('app.string.Settings_reset_title'),
  "privacy": $r('app.string.Settings_privacy_title'),
  "agreement": $r('app.string.Settings_agreement_title'),
  "thirdParty": $r('app.string.Settings_thirdParty_title'),
  "faq": $r('app.string.Settings_faq_title'),
  "about": $r('app.string.Settings_about_title')
};

const CONTENT_MAP: Record<string, Resource> = {
  "auth": $r('app.string.Settings_auth_content'),
  "pinUnlock": $r('app.string.Settings_pinUnlock_content'),
  "hideCode": $r('app.string.Settings_hideCode_content'),
  "showNextCode": $r('app.string.Settings_showNextCode_content'),
  "importExport": $r('app.string.Settings_importExport_content'),
  "passwordVault": $r('app.string.Settings_passwordVault_content'),
  "language": $r('app.string.Settings_language_content'),
  "blockScreenshot": $r('app.string.Settings_blockScreenshot_content'),
  "reset": $r('app.string.Settings_reset_content'),
  "privacy": $r('app.string.Settings_privacy_content'),
  "agreement": $r('app.string.Settings_agreement_content'),
  "thirdParty": $r('app.string.Settings_thirdParty_content'),
  "faq": $r('app.string.Settings_faq_content'),
  "about": $r('app.string.Settings_about_content')
};

export function lookupTitle(key: string): Resource | undefined {
  return TITLE_MAP[key];
}

export function lookupContent(key: string): Resource | undefined {
  return CONTENT_MAP[key];
}

/** 语言项右侧文案跟着偏好走：跟随系统时显示「跟随系统」，不显示实际生效语言 */
export function languageName(pref: string): Resource {
  if (pref === "zh-Hans") {
    return $r('app.string.Settings_language_zh');
  } else if (pref === "en-US") {
    return $r('app.string.Settings_language_en');
  }
  return $r('app.string.Settings_language_system');
}
