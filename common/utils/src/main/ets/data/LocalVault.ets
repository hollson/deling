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

import { huks } from '@kit.UniversalKeystoreKit';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { util } from '@kit.ArkTS';
import { BusinessError } from '@kit.BasicServicesKit';

/** 本机文件格式版本，与导出备份的 version 无关；换机后密钥不在，凭 version 判断是否密文 */
const VAULT_VERSION: number = 2;
/** 加密与完整性各一把密钥：只在本机安全环境内，不导出、不参与跨设备 */
const CIPHER_ALIAS: string = 'deling_authenticator_db_cbc';
const MAC_ALIAS: string = 'deling_authenticator_db_mac';
const IV_BYTES: number = 16;
/**
 * HUKS 单次会话数据上限 100KB（官方通用流程），超限会在 IPC 层报 -2 直接失败。
 * 取 96KB 整块：既是安全的余量，也是 CBC 16 字节块长的整数倍。
 */
const CHUNK_BYTES: number = 96 * 1024;

/** 落盘密文头：顶层对象带 version/iv/cipher/mac，缺字段即非本应用数据 */
export interface VaultFile {
  version: number;
  iv: string;
  cipher: string;
  mac: string;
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
      typeof row.cipher === 'string' && typeof row.mac === 'string';
  } catch (e) {
    return false;
  }
}

// 选 CBC 不选 GCM：实测本机 HUKS 在 GCM 解密 init 阶段直接返回 -30，CBC 可正常解密
function cipherBase(): Array<huks.HuksParam> {
  return [
    { tag: huks.HuksTag.HUKS_TAG_ALGORITHM, value: huks.HuksKeyAlg.HUKS_ALG_AES },
    { tag: huks.HuksTag.HUKS_TAG_KEY_SIZE, value: huks.HuksKeySize.HUKS_AES_KEY_SIZE_256 },
    { tag: huks.HuksTag.HUKS_TAG_PADDING, value: huks.HuksKeyPadding.HUKS_PADDING_PKCS7 },
    { tag: huks.HuksTag.HUKS_TAG_BLOCK_MODE, value: huks.HuksCipherMode.HUKS_MODE_CBC }
  ];
}

function cipherKeySpec(): Array<huks.HuksParam> {
  return cipherBase().concat([{
    tag: huks.HuksTag.HUKS_TAG_PURPOSE,
    value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT | huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_DECRYPT
  }]);
}

// IV 只在加解密时给，混进生成参数会被 HUKS 判成非法参数
function cipherSpec(purpose: number, iv: Uint8Array): Array<huks.HuksParam> {
  return cipherBase().concat([
    { tag: huks.HuksTag.HUKS_TAG_PURPOSE, value: purpose },
    { tag: huks.HuksTag.HUKS_TAG_IV, value: iv }
  ]);
}

// 密钥不存在时 isKeyItemExist 会以 -13 抛错，按「不存在」处理，不能让它挡住首次生成
async function keyExists(alias: string, properties: Array<huks.HuksParam>): Promise<boolean> {
  try {
    return await huks.isKeyItemExist(alias, { properties: properties });
  } catch (e) {
    return false;
  }
}

async function ensureCipherKey(): Promise<void> {
  if (await keyExists(CIPHER_ALIAS, cipherKeySpec())) {
    return;
  }
  try {
    await huks.generateKeyItem(CIPHER_ALIAS, { properties: cipherKeySpec() });
  } catch (e) {
    throw new Error(`vault cipher key init failed: ${e}`);
  }
}

function macSpec(): Array<huks.HuksParam> {
  return [
    { tag: huks.HuksTag.HUKS_TAG_ALGORITHM, value: huks.HuksKeyAlg.HUKS_ALG_HMAC },
    { tag: huks.HuksTag.HUKS_TAG_KEY_SIZE, value: huks.HuksKeySize.HUKS_AES_KEY_SIZE_256 },
    { tag: huks.HuksTag.HUKS_TAG_PURPOSE, value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_MAC },
    { tag: huks.HuksTag.HUKS_TAG_DIGEST, value: huks.HuksKeyDigest.HUKS_DIGEST_SHA256 }
  ];
}

async function ensureMacKey(): Promise<void> {
  if (await keyExists(MAC_ALIAS, macSpec())) {
    return;
  }
  try {
    await huks.generateKeyItem(MAC_ALIAS, { properties: macSpec() });
  } catch (e) {
    throw new Error(`vault mac key init failed: ${e}`);
  }
}

async function macOf(data: Uint8Array): Promise<Uint8Array> {
  await ensureMacKey();
  try {
    return await sessionRun(MAC_ALIAS, macSpec(), data);
  } catch (e) {
    throw new Error(`vault mac failed: ${errText(e)}`);
  }
}

function concat(a: Uint8Array, b: Uint8Array): Uint8Array {
  const out: Uint8Array = new Uint8Array(a.length + b.length);
  out.set(a, 0);
  out.set(b, a.length);
  return out;
}

/** BusinessError 直接 String 化只会得到 [object Object]，拼出 code/message 才有排查价值 */
function errText(e: Object): string {
  const be: BusinessError = e as BusinessError;
  return be.message ? `${be.code} ${be.message}` : String(e);
}

/**
 * 三段式执行一个密钥会话：数据不超限时与单次 finish 等价，超限按块 update 再 finish 收尾。
 * 小数据与大数据走同一条路径，CBC 的 96KB 整块保证 update 阶段块对齐，PKCS7 补齐只发生在 finish。
 * 会话出错必须 abort 终止，防止会话泄漏。
 */
async function sessionRun(alias: string, properties: Array<huks.HuksParam>,
  data: Uint8Array): Promise<Uint8Array> {
  const handle: number = (await huks.initSession(alias, { properties: properties })).handle;
  let out: Uint8Array = new Uint8Array(0);
  try {
    let start: number = 0;
    while (data.length - start > CHUNK_BYTES) {
      const part: huks.HuksReturnResult = await huks.updateSession(handle,
        { properties: properties, inData: data.slice(start, start + CHUNK_BYTES) });
      out = concat(out, part.outData as Uint8Array);
      start += CHUNK_BYTES;
    }
    const rest: huks.HuksReturnResult = await huks.finishSession(handle,
      { properties: properties, inData: data.slice(start) });
    out = concat(out, rest.outData as Uint8Array);
  } catch (e) {
    try {
      await huks.abortSession(handle, { properties: properties });
    } catch (_) {
    }
    throw e as Error;
  }
  return out;
}

// 逐字节比较且不提前返回，避免用比较耗时泄露对错位置
function sameBytes(a: Uint8Array, b: Uint8Array): boolean {
  if (a.length !== b.length) {
    return false;
  }
  let diff: number = 0;
  for (let i: number = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff === 0;
}

/** 明文 JSON → 密文头文本；CBC 本身没有完整性，故另用 HMAC-SHA256 覆盖 iv 与密文 */
export async function vaultEncrypt(plain: string): Promise<string> {
  await ensureCipherKey();
  let iv: Uint8Array = new Uint8Array(0);
  let cipher: Uint8Array = new Uint8Array(0);
  try {
    iv = (await cryptoFramework.createRandom().generateRandom(IV_BYTES)).data;
    cipher = await sessionRun(CIPHER_ALIAS,
      cipherSpec(huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT, iv), toBytes(plain));
  } catch (e) {
    throw new Error(`vault encrypt failed: ${errText(e)}`);
  }
  const mac: Uint8Array = await macOf(concat(iv, cipher));

  const file: VaultFile = {
    version: VAULT_VERSION,
    iv: toBase64(iv),
    cipher: toBase64(cipher),
    mac: toBase64(mac)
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
  // 先验完整性再解密，被改过的文件不进入解密流程
  if (!sameBytes(await macOf(concat(iv, cipher)), fromBase64(row.mac as string))) {
    throw new Error("vault mac mismatch");
  }

  const properties: Array<huks.HuksParam> = cipherSpec(huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_DECRYPT, iv);
  let plain: Uint8Array = new Uint8Array(0);
  try {
    plain = await sessionRun(CIPHER_ALIAS, properties, cipher);
  } catch (e) {
    throw new Error(`vault decrypt failed: ${errText(e)}`);
  }
  return toText(plain);
}
