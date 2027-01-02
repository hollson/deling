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

import { userAuth } from '@kit.UserAuthenticationKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { UIContext } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { util } from '@kit.ArkTS';
import { Constants } from "../common/Constants";
import { showToastSafe } from './UiSafe';

const TAG: string = "UserAuth";

/** 系统身份认证成功码（userAuth 固定值），判断认证结果一律用它，不写魔法数字 */
export const AUTH_SUCCESS: number = 12500000;

/** 未录入凭据的错误码：设备没有锁屏密码时密码类认证无从进行，需引导用户先设置 */
export const AUTH_NO_CREDENTIAL: number = 12500010;

/** 认证结果码是否表示“没有锁屏密码”（结果与异常两种形态共用同一个码） */
export function isNoCredential(code: number): boolean {
  return code === AUTH_NO_CREDENTIAL;
}

/** 认证异常是否表示“没有锁屏密码” */
export function isNoCredentialError(e: Object | undefined): boolean {
  return e !== undefined && (e as BusinessError).code === AUTH_NO_CREDENTIAL;
}

/** 无锁屏密码时提示引导设置；提示统一在这里发，调用方不再各自判码 */
function showNeedScreenLock(ui?: UIContext): void {
  if (ui) {
    showToastSafe(ui, $r('app.string.Auth_needScreenLock'));
  }
}

function generateChallenge(): Uint8Array {
  const hex: string = util.generateRandomUUID(false).replace(/-/g, '');
  const bytes = new Uint8Array(16);
  for (let i = 0; i < bytes.length; i++) {
    bytes[i] = parseInt(hex.substring(i * 2, i * 2 + 2), 16);
  }
  return bytes;
}

/**
 * 拉起系统身份认证（PIN / 人脸 / 指纹，ATL2）。
 * @param title 认证弹窗标题（由调用方传入已解析的字符串，避免工具模块引用业务资源）
 * @param uiContext 宿主 UI 上下文，传入后认证弹窗以应用模态展示
 * @param pinOnly 敏感或破坏性操作置 true，只接受锁屏密码：面容在手机已解锁时可被动通过
 * @param ui 宿主 UIContext；传入后无锁屏密码的提示在本函数内统一弹出
 * @returns AUTH_SUCCESS 表示认证成功，其余为失败/取消码
 */
export function UserAuth(title: string, uiContext?: Context, pinOnly: boolean = false, ui?: UIContext): Promise<number> {
  return new Promise<number>((resolve, reject) => {
    try {
      const authParam: userAuth.AuthParam = {
        challenge: generateChallenge(),
        authType: pinOnly
          ? [userAuth.UserAuthType.PIN]
          : [
            userAuth.UserAuthType.PIN,
            userAuth.UserAuthType.FACE,
            userAuth.UserAuthType.FINGERPRINT,
          ],
        authTrustLevel: userAuth.AuthTrustLevel.ATL2,
      };
      const widgetParam: userAuth.WidgetParam = {
        title: title,
        uiContext: uiContext,
      };
      const userAuthInstance = userAuth.getUserAuthInstance(authParam, widgetParam);

      userAuthInstance.on('result', {
        onResult(result) {
          if (result.result === AUTH_SUCCESS) {
            hilog.debug(Constants.DOMAIN, TAG, "Authentication Successful")
          } else {
            hilog.debug(Constants.DOMAIN, TAG, "Authentication Failed: %{public}d", result.result)
          }
          try {
            userAuthInstance.off('result');
          } catch (err) {
            hilog.warn(Constants.DOMAIN, TAG, "off('result') failed: %{public}s", String(err));
          }
          if (isNoCredential(result.result)) {
            showNeedScreenLock(ui);
          }
          resolve(result.result);
        },
      });

      userAuthInstance.start();
    } catch (e) {
      hilog.fatal(Constants.DOMAIN, TAG, "Authentication FATAL: %{public}s", String(e));
      if (isNoCredentialError(e)) {
        showNeedScreenLock(ui);
      }
      reject(e);
    }
  });
}
