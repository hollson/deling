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
import { bundleManager } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';

/** 口令派生密钥后 AES-256-GCM：凭据只有口令，不绑 App 与设备，换机重装才能恢复 */
export class BackupFormat {
  static readonly Version: number = 1;
  static readonly CipherAlg: string = "AES256|GCM|NoPadding";
  static readonly KdfAlg: string = "PBKDF2|SHA256";
  /** OWASP 2023 基准，同时作为读取时的迭代下限 */
  static readonly Iterations: number = 600000;
  static readonly KeyBytes: number = 32;
  static readonly SaltBytes: number = 16;
  static readonly IvBytes: number = 12;
  static readonly TagBytes: number = 16;
  /** 建议长度，界面提示用，不拦截 */
  static readonly MinPassphrase: number = 8;
  /** 写死的应用名：系统 label 会随语言变，反而认不出 */
  static readonly AppName: string = "Deling Authenticator";
}

/**
 * 加密产物结构。appName / appVersion 只是元数据，不参与密钥派生与校验，
 * 改它不影响解密，也无需进 AAD；version 才是文件格式版本，与发版号无关。
 */
export interface BackupFile {
  appName: string;
  appVersion: string;
  version: number;
  iter: number;
  salt: string;
  iv: string;
  cipher: string;
  tag: string;
}

/** 当前应用版本号，取不到就留空，不影响加解密 */
function currentAppVersion(): string {
  try {
    const info: bundleManager.BundleInfo =
      bundleManager.getBundleInfoForSelfSync(bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT);
    return info.versionName;
  } catch (e) {
    return "";
  }
}

function toBytes(text: string): Uint8Array {
  return new util.TextEncoder().encodeInto(text);
}

function toText(bytes: Uint8Array): string {
  return util.TextDecoder.create("utf-8").decodeToString(bytes);
}

function toBase64(bytes: Uint8Array): string {
  return new util.Base64Helper().encodeToStringSync(bytes);
}

function fromBase64(text: string): Uint8Array {
  return new util.Base64Helper().decodeSync(text);
}

/** AAD 绑定文件头，防止迭代数被改小后降级破解 */
function headerAad(version: number, iter: number, saltB64: string, ivB64: string): Uint8Array {
  return toBytes(`${version}|${iter}|${saltB64}|${ivB64}`);
}

/** 口令不合规的原因码；空串表示通过，界面据此取文案 */
export function passphraseIssue(passphrase: string): string {
  if (passphrase.length < BackupFormat.MinPassphrase) {
    return "short";
  }
  if (/^\d+$/.test(passphrase)) {
    return "digits";
  }
  if (/^(.)\1+$/.test(passphrase)) {
    return "repeat";
  }
  return "";
}

/** 顶层是对象且带 version 即为加密备份，其余一律非本应用产物 */
export function isEncryptedBackup(text: string): boolean {
  try {
    const parsed: Object = JSON.parse(text) as Object;
    if (Array.isArray(parsed)) {
      return false;
    }
    const row: Record<string, Object> = parsed as Record<string, Object>;
    return typeof row.version === "number" && typeof row.cipher === "string";
  } catch (e) {
    return false;
  }
}

async function deriveKey(passphrase: string, salt: Uint8Array, iterations: number): Promise<Uint8Array> {
  const spec: cryptoFramework.PBKDF2Spec = {
    algName: "PBKDF2",
    password: passphrase,
    salt: salt,
    iterations: iterations,
    keySize: BackupFormat.KeyBytes
  };
  let secret: cryptoFramework.DataBlob = { data: new Uint8Array(0) };
  try {
    secret = await cryptoFramework.createKdf(BackupFormat.KdfAlg).generateSecret(spec);
  } catch (e) {
    throw new Error(`backup key derive failed: ${e}`);
  }
  return secret.data;
}

async function aesKey(keyBytes: Uint8Array): Promise<cryptoFramework.SymKey> {
  try {
    return await cryptoFramework.createSymKeyGenerator("AES256").convertKey({ data: keyBytes });
  } catch (e) {
    throw new Error(`backup aes key failed: ${e}`);
  }
}

/** 明文 JSON → 加密备份 JSON 文本 */
export async function encryptBackup(plainJson: string, passphrase: string): Promise<string> {
  let salt: Uint8Array = new Uint8Array(0);
  let iv: Uint8Array = new Uint8Array(0);
  try {
    const random: cryptoFramework.Random = cryptoFramework.createRandom();
    salt = (await random.generateRandom(BackupFormat.SaltBytes)).data;
    iv = (await random.generateRandom(BackupFormat.IvBytes)).data;
  } catch (e) {
    throw new Error(`backup random failed: ${e}`);
  }
  const saltB64: string = toBase64(salt);
  const ivB64: string = toBase64(iv);

  const key: cryptoFramework.SymKey = await aesKey(await deriveKey(passphrase, salt, BackupFormat.Iterations));

  const params: cryptoFramework.GcmParamsSpec = {
    algName: "GcmParamsSpec",
    iv: { data: iv },
    aad: { data: headerAad(BackupFormat.Version, BackupFormat.Iterations, saltB64, ivB64) },
    // 加密时占位，GCM 把真实 tag 追加在 doFinal 结果末尾
    authTag: { data: new Uint8Array(BackupFormat.TagBytes) }
  };

  let output: Uint8Array = new Uint8Array(0);
  try {
    const cipher: cryptoFramework.Cipher = cryptoFramework.createCipher(BackupFormat.CipherAlg);
    await cipher.init(cryptoFramework.CryptoMode.ENCRYPT_MODE, key, params);
    output = (await cipher.doFinal({ data: toBytes(plainJson) })).data;
  } catch (e) {
    throw new Error(`backup encrypt failed: ${e}`);
  }
  const bodyLength: number = output.length - BackupFormat.TagBytes;

  const file: BackupFile = {
    appName: BackupFormat.AppName,
    appVersion: currentAppVersion(),
    version: BackupFormat.Version,
    iter: BackupFormat.Iterations,
    salt: saltB64,
    iv: ivB64,
    cipher: toBase64(output.slice(0, bodyLength)),
    tag: toBase64(output.slice(bodyLength))
  };
  return JSON.stringify(file, null, 2);
}

/** 加密备份 JSON 文本 → 明文 JSON；口令错误、文件被改、版本不支持均抛错 */
export async function decryptBackup(text: string, passphrase: string): Promise<string> {
  const row: Record<string, Object> = JSON.parse(text) as Record<string, Object>;
  const version: number = row.version as number;
  if (version !== BackupFormat.Version) {
    throw new Error(`unsupported backup version: ${version}`);
  }
  const iterations: number = row.iter as number;
  if (typeof iterations !== "number" || iterations < BackupFormat.Iterations) {
    throw new Error("invalid kdf iterations");
  }

  // AAD 取自文件里的原始 base64 文本，重新编码可能产生不同字符串导致认证失败
  const saltB64: string = row.salt as string;
  const ivB64: string = row.iv as string;
  const salt: Uint8Array = fromBase64(saltB64);
  const iv: Uint8Array = fromBase64(ivB64);
  const tag: Uint8Array = fromBase64(row.tag as string);
  const body: Uint8Array = fromBase64(row.cipher as string);

  const key: cryptoFramework.SymKey = await aesKey(await deriveKey(passphrase, salt, iterations));

  const params: cryptoFramework.GcmParamsSpec = {
    algName: "GcmParamsSpec",
    iv: { data: iv },
    aad: { data: headerAad(version, iterations, saltB64, ivB64) },
    authTag: { data: tag }
  };

  let output: Uint8Array = new Uint8Array(0);
  try {
    const cipher: cryptoFramework.Cipher = cryptoFramework.createCipher(BackupFormat.CipherAlg);
    await cipher.init(cryptoFramework.CryptoMode.DECRYPT_MODE, key, params);
    output = (await cipher.doFinal({ data: body })).data;
  } catch (e) {
    throw new Error(`backup decrypt failed: ${e}`);
  }
  return toText(output);
}
