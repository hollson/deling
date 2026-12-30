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

import { huks } from '@kit.UniversalKeystoreKit';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { util } from '@kit.ArkTS';

/** 本机文件格式版本，与导出备份的 version 无关；换机后密钥不在，凭 version 判断是否密文 */
const VAULT_VERSION: number = 1;
/** HUKS 别名：密钥只在本机安全环境内，不导出、不参与跨设备 */
const KEY_ALIAS: string = 'open_authenticator_db';
const IV_BYTES: number = 12;
const TAG_BYTES: number = 16;

/** 落盘密文头：顶层是对象且带 iv/cipher/tag 即为密文，数组仍是旧版明文 */
export interface VaultFile {
  version: number;
  iv: string;
  cipher: string;
  tag: string;
}

function toBytes(text: string): Uint8Array {
  return new util.TextEncoder().encodeInto(text);
}

function toText(bytes: Uint8Array): string {
  return util.TextDecoder.create('utf-8').decodeToString(bytes);
}

function toBase64(bytes: Uint8Array): string {
  return new util.Base64Helper().encodeToStringSync(bytes);
}

function fromBase64(text: string): Uint8Array {
  return new util.Base64Helper().decodeSync(text);
}

export function isEncryptedVault(text: string): boolean {
  try {
    const parsed: Object = JSON.parse(text) as Object;
    if (Array.isArray(parsed)) {
      return false;
    }
    const row: Record<string, Object> = parsed as Record<string, Object>;
    return typeof row.version === 'number' && typeof row.iv === 'string' &&
      typeof row.cipher === 'string' && typeof row.tag === 'string';
  } catch (e) {
    return false;
  }
}

function keySpec(): Array<huks.HuksParam> {
  return [
    { tag: huks.HuksTag.HUKS_TAG_ALGORITHM, value: huks.HuksKeyAlg.HUKS_ALG_AES },
    { tag: huks.HuksTag.HUKS_TAG_KEY_SIZE, value: huks.HuksKeySize.HUKS_AES_KEY_SIZE_256 }
  ];
}

function cryptSpec(purpose: huks.HuksKeyPurpose, iv: Uint8Array): Array<huks.HuksParam> {
  return keySpec().concat([
    { tag: huks.HuksTag.HUKS_TAG_PURPOSE, value: purpose },
    { tag: huks.HuksTag.HUKS_TAG_PADDING, value: huks.HuksKeyPadding.HUKS_PADDING_NONE },
    { tag: huks.HuksTag.HUKS_TAG_BLOCK_MODE, value: huks.HuksCipherMode.HUKS_MODE_GCM },
    { tag: huks.HuksTag.HUKS_TAG_NONCE, value: iv },
    // 明确 tag 长度，加密输出尾部固定 16B 是认证标签，拆分存储才可靠
    { tag: huks.HuksTag.HUKS_TAG_AE_TAG_LEN, value: TAG_BYTES }
  ]);
}

// 首次使用才生成；已存在直接复用，避免覆盖掉加密现有文件的那把钥匙
async function ensureKey(): Promise<void> {
  if (await huks.isKeyItemExist(KEY_ALIAS, { properties: keySpec() })) {
    return;
  }
  const generate: Array<huks.HuksParam> = keySpec().concat([
    {
      tag: huks.HuksTag.HUKS_TAG_PURPOSE,
      value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT | huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_DECRYPT
    },
    { tag: huks.HuksTag.HUKS_TAG_PADDING, value: huks.HuksKeyPadding.HUKS_PADDING_NONE },
    { tag: huks.HuksTag.HUKS_TAG_BLOCK_MODE, value: huks.HuksCipherMode.HUKS_MODE_GCM }
  ]);
  await huks.generateKeyItem(KEY_ALIAS, { properties: generate });
}

/** 明文 JSON → 密文头文本；GCM 输出的尾部 16B 即认证标签，单独存以便诊断 */
export async function vaultEncrypt(plain: string): Promise<string> {
  await ensureKey();
  const iv: Uint8Array = (await cryptoFramework.createRandom().generateRandom(IV_BYTES)).data;
  const properties: Array<huks.HuksParam> = cryptSpec(huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT, iv);

  const handle: huks.HuksSessionHandle = await huks.initSession(KEY_ALIAS, { properties: properties });
  const output: huks.HuksReturnResult = await huks.finishSession(handle.handle, { properties: properties, inData: toBytes(plain) });
  const data: Uint8Array = output.outData as Uint8Array;
  if (data.length <= TAG_BYTES) {
    throw new Error(`vault encrypt output too short: ${data.length}`);
  }

  const file: VaultFile = {
    version: VAULT_VERSION,
    iv: toBase64(iv),
    cipher: toBase64(data.slice(0, data.length - TAG_BYTES)),
    tag: toBase64(data.slice(data.length - TAG_BYTES))
  };
  return JSON.stringify(file, null, 2);
}

/** 密文头文本 → 明文 JSON；密钥丢失、被篡改、版本不符都抛错，由调用方决定出口 */
export async function vaultDecrypt(text: string): Promise<string> {
  const row: Record<string, Object> = JSON.parse(text) as Record<string, Object>;
  const version: number = row.version as number;
  if (version !== VAULT_VERSION) {
    throw new Error(`unsupported vault version: ${version}`);
  }

  const iv: Uint8Array = fromBase64(row.iv as string);
  const cipher: Uint8Array = fromBase64(row.cipher as string);
  const tag: Uint8Array = fromBase64(row.tag as string);

  const properties: Array<huks.HuksParam> = cryptSpec(huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_DECRYPT, iv);
  const handle: huks.HuksSessionHandle = await huks.initSession(KEY_ALIAS, { properties: properties });
  // GCM 解密要求密文与标签连在一起送入，HUKS 才能校验完整性
  const body: Uint8Array = new Uint8Array(cipher.length + tag.length);
  body.set(cipher, 0);
  body.set(tag, cipher.length);

  const output: huks.HuksReturnResult = await huks.finishSession(handle.handle, { properties: properties, inData: body });
  return toText(output.outData as Uint8Array);
}
