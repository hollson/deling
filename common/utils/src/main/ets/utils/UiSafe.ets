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

import { UIContext, promptAction } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Constants } from '../common/Constants';

const TAG: string = "UiSafe";

/**
 * 安全 Toast（完整参数版）：统一兜底捕获异常，避免在 catch 分支或回调中因二次抛错导致崩溃。
 * 全应用提示统一走这里，不再直接调用 promptAction.showToast。
 */
export function showToastOptionsSafe(ui: UIContext, options: promptAction.ShowToastOptions): void {
  try {
    ui.getPromptAction().showToast(options);
  } catch (e) {
    hilog.error(Constants.DOMAIN, TAG, "showToast failed: %{public}s", String(e));
  }
}

/**
 * 安全 Toast（简版）：只关心文案与时长时使用。
 */
export function showToastSafe(ui: UIContext, message: ResourceStr, duration: number = 2000): void {
  showToastOptionsSafe(ui, { message: message, duration: duration });
}

/**
 * 兜底错误提示：笼统文案 + 错误编号，编号同时进 hilog。
 * 编号含义见 ErrorCode.ets，界面不解释，仅用于用户口述反馈。
 * 括号形式取自资源 Toast_codeFormat，中文全角、英文半角，避免英文里出现全角括号。
 */
export function showErrorToast(ui: UIContext, message: Resource, code: string): void {
  try {
    const host: Context | undefined = ui.getHostContext();
    if (!host) {
      return;
    }
    const text: string = getStringSafe(host, message);
    hilog.error(Constants.DOMAIN, TAG, "%{public}s: %{public}s", code, text);
    showToastSafe(ui, `${text}${getStringByNameSafe(host, 'Toast_codeFormat').replace('{0}', code)}`);
  } catch (e) {
    hilog.error(Constants.DOMAIN, TAG, "showErrorToast failed: %{public}s", String(e));
  }
}

/** 按资源名取字符串：公共库无资源模块，只能用名字查应用级资源，取不到给空串。 */
function getStringByNameSafe(context: Context, name: string): string {
  try {
    return context.resourceManager.getStringByNameSync(name);
  } catch (e) {
    hilog.error(Constants.DOMAIN, TAG, "getStringByNameSync(%{public}s) failed: %{public}s", name, String(e));
    return "";
  }
}

/**
 * 安全读取字符串资源：同步接口遇资源缺失会抛异常，这里兜底返回 fallback。
 * 使用 resId 重载（旧 Resource 重载自 API 20 起废弃）。
 */
export function getStringSafe(context: Context, res: Resource, fallback: string = ""): string {
  try {
    return context.resourceManager.getStringSync(res.id);
  } catch (e) {
    hilog.error(Constants.DOMAIN, TAG, "getStringSync failed: %{public}s", String(e));
    return fallback;
  }
}

/**
 * 输入清洗：只剔除控制符、零宽字符与（单行场景的）换行，并截断超长内容。
 * 不做字符白名单：真实账号里存在空格、括号、点号（如 PSN 在线 ID、企业 SSO），品牌匹配侧已自带归一化。
 * 允许换行时保留 \n、剔除 \r，即 \r\n 自动归一为 \n，跨平台备份文件不会留隐藏回车。
 */
export function sanitizeText(value: string, maxLen: number = 40, allowNewline: boolean = false): string {
  const pattern: RegExp = allowNewline
    ? /[\u0000-\u0009\u000B-\u001F\u007F\u200B-\u200F\uFEFF]/g
    : /[\u0000-\u001F\u007F\u200B-\u200F\uFEFF]/g;
  return value.replace(pattern, "").slice(0, maxLen);
}

/** 全角转半角：中文输入法容易打出全角数字与符号，看着一样但字符不同。 */
function toHalfWidth(value: string): string {
  let out: string = "";
  for (let i = 0; i < value.length; i++) {
    const code: number = value.charCodeAt(i);
    if (code === 0x3000) {
      out += " ";
    } else if (code >= 0xFF01 && code <= 0xFF5E) {
      out += String.fromCharCode(code - 0xFEE0);
    } else {
      out += value.charAt(i);
    }
  }
  return out;
}

/** 名称类字段：在通用清洗基础上补全角转半角，保证品牌匹配能命中（服务方可能被全角输入）。 */
export function sanitizeName(value: string, maxLen: number = 40): string {
  return sanitizeText(toHalfWidth(value), maxLen);
}

/**
 * 收起软键盘：关闭弹窗 / 离开编辑页前调用，避免键盘残留到下一屏。
 * 系统关闭弹窗与页面不会自动清焦点，这里主动清一次即可收键盘。
 */
export function hideKeyboard(ui: UIContext): void {
  try {
    ui.getFocusController().clearFocus();
  } catch (e) {
    hilog.error(Constants.DOMAIN, TAG, "hideKeyboard failed: %{public}s", String(e));
  }
}

/**
 * 账号字段清洗：账号是标识符（邮箱 / 手机号 / 用户名），不允许任何空白。
 * 顺序为全角转半角 → 剔空白 → 剔控制符与零宽字符 → 限长，手机号中间带空格会被直接去掉。
 */
export function sanitizeAccount(value: string, maxLen: number = 128): string {
  return toHalfWidth(value)
    .replace(/\s+/g, "")
    .replace(/[\u0000-\u001F\u007F\u200B-\u200F\uFEFF]/g, "")
    .slice(0, maxLen);
}
