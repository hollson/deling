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

import { scanBarcode, scanCore } from "@kit.ScanKit";
import { BusinessError } from "@kit.BasicServicesKit";
import { Logger } from "../utils/Logger";
import { ProcessSecret, ISecretParams } from "./ProcessSecret"
import { Constants } from "../common/Constants"
import { hilog } from "@kit.PerformanceAnalysisKit";

const TAG: string = "CatchSecretByScan"

interface IScanParam {
  raw: string;
  SecretParams: ISecretParams;
}

/** 用户没扫就退出：扫码页正常关闭，调用方按取消处理，不报错 */
const SCAN_CANCELED: number = 1000500002;

export async function CatchSecretByScan(context: Context): Promise<IScanParam | undefined> {
  const logger = new Logger();
  hilog.info(Constants.DOMAIN, TAG, "CatchSecretByScan Start")

  let options: scanBarcode.ScanOptions = {
    scanTypes: [scanCore.ScanType.ALL],
    enableMultiMode: true,
    enableAlbum: true
  };
  hilog.debug(Constants.DOMAIN, TAG, "ScanOption: %{public}s", String(options))

  if (!canIUse('SystemCapability.Multimedia.Scan.ScanBarcode')) {
    throw new Error('SystemCapability.Multimedia.Scan.ScanBarcode is not supported on this device');
  }

  try {
    const result: scanBarcode.ScanResult = await scanBarcode.startScanForResult(context, options);
    const params = ProcessSecret(result.originalValue);
    hilog.debug(Constants.DOMAIN, TAG,
      "ScanResult(hasProcess): issuer: %{public}s, secret: %{private}s, algorithm: %{public}s, digits: %{public}d, period: %{public}d, ",
      params.issuer, params.secret, params.algorithm, params.digits, params.period)

    logger.info(Constants.DOMAIN, TAG, "CatchSecretByScan Succeed")
    return { raw: result.originalValue, SecretParams: params };
  } catch (e) {
    // 取消是用户主动退出，不是故障：返回 undefined 由调用方静默返回
    if ((e as BusinessError).code === SCAN_CANCELED) {
      logger.info(Constants.DOMAIN, TAG, "CatchSecretByScan canceled")
      return undefined;
    }
    logger.error(Constants.DOMAIN, TAG, "CatchSecretByScan Fatal: %{public}s", String(e))
    throw new Error(`CatchSecretByScan: ${e}`);
  }
}
