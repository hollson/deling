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

export interface ISecretParams {
  secret: string;
  algorithm: string;
  digits: number;
  period: number;
  issuer: string;
  account: string;
}

export function ProcessSecret(input: string): ISecretParams {
  const params: ISecretParams = {
    secret: "",
    algorithm: "SHA1",
    digits: 6,
    period: 30,
    issuer: "",
    account: ""
  };

  // 先解析 otpauth label 段（otpauth://totp/<label>?query），取出 account，issuer 仅作兜底
  const labelMatch = input.match(/^otpauth:\/\/[^/]+\/([^?]*)/);
  if (labelMatch && labelMatch[1]) {
    let label = "";
    try {
      label = decodeURIComponent(labelMatch[1]);
    } catch (error) {
      label = labelMatch[1];
    }
    const colon = label.search(/[:\s]/);
    if (colon > 0) {
      if (!params.issuer) {
        params.issuer = label.slice(0, colon).trim();
      }
      params.account = label.slice(colon + 1).trim();
    } else {
      params.account = label.trim();
    }
  }

  if (input.indexOf('secret=') !== -1) {
    const queryParams = input.match(/[?&]([^=]+)=([^&]*)/g);

    if (queryParams) {
      queryParams.forEach(param => {
        const keyValue = param.slice(1).split('=');
        const key = keyValue[0];
        const value = decodeURIComponent(keyValue[1]);

        if (key === 'secret') {
          params.secret = value;
        } else if (key === 'issuer') {
          params.issuer = value;
        } else if (key === 'algorithm') {
          params.algorithm = value;
        } else if (key === 'digits') {
          params.digits = parseInt(value);
        } else if (key === 'period') {
          params.period = parseInt(value);
        }
      });
    }
  } else {
    params.secret = input.replace(/\s+/g, '');
  }

  return params;
}
