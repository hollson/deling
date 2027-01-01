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

import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Constants } from '../common/Constants';

const TAG: string = "GenerateHMAC"

// 创建 HMAC 对称密钥；能力判断包裹调用，受限设备直接给出明确错误
async function generateSymKeyByData(symKeyData: Uint8Array): Promise<cryptoFramework.SymKey> {
  if (canIUse("SystemCapability.Security.CryptoFramework.Key.SymKey")) {
    try {
      const keyGenerator: cryptoFramework.SymKeyGenerator = cryptoFramework.createSymKeyGenerator('HMAC');
      const symKey: cryptoFramework.SymKey = await keyGenerator.convertKey({ data: symKeyData });
      hilog.info(Constants.DOMAIN, TAG, "GenerateSymKey Succeed")
      return symKey;
    } catch (e) {
      hilog.error(Constants.DOMAIN, TAG, "generateSymKeyByData failed: %{public}s", String(e));
      throw new Error(`generateSymKeyByData failed: ${e}`);
    }
  }
  throw new Error(`generateSymKeyByData failed: SystemCapability.Security.CryptoFramework.Key.SymKey is not supported on this device`);
}

export async function GenerateHMAC(secret: ArrayBuffer, message: ArrayBuffer, macAlgName: string): Promise<ArrayBuffer> {
  hilog.info(Constants.DOMAIN, TAG, "GenerateHMAC Start")

  const key: cryptoFramework.SymKey = await generateSymKeyByData(new Uint8Array(secret));

  if (canIUse("SystemCapability.Security.CryptoFramework.Mac")) {
    try {
      const mac: cryptoFramework.Mac = cryptoFramework.createMac(macAlgName);
      await mac.init(key);
      await mac.update({ data: new Uint8Array(message) });
      const macResult: cryptoFramework.DataBlob = await mac.doFinal();
      hilog.info(Constants.DOMAIN, TAG, "GenerateHMAC Succeed")
      return macResult.data;
    } catch (e) {
      hilog.error(Constants.DOMAIN, TAG, "GenerateHMAC failed: %{public}s", String(e));
      throw new Error(`GenerateHMAC failed: ${e}`);
    }
  }
  throw new Error(`GenerateHMAC failed: SystemCapability.Security.CryptoFramework.Mac is not supported on this device`);
}
