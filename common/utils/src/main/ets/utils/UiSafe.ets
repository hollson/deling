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
 * 兜底错误提示：文案 + 错误编号，编号同时进 hilog。
 * 编号含义见 ErrorCode.ets，界面不解释，仅用于用户口述反馈。
 */
export function showErrorToast(ui: UIContext, message: Resource, code: string): void {
  try {
    const host: Context | undefined = ui.getHostContext();
    if (!host) {
      return;
    }
    const text: string = getStringSafe(host, message);
    hilog.error(Constants.DOMAIN, TAG, "%{public}s: %{public}s", code, text);
    showToastSafe(ui, `${text}（${code}）`);
  } catch (e) {
    hilog.error(Constants.DOMAIN, TAG, "showErrorToast failed: %{public}s", String(e));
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
