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

import { Constants } from './src/main/ets/common/Constants'

export { bufferToString } from './src/main/ets/utils/BufferUtil'

export { JumpToApp } from './src/main/ets/utils/JumpToApp'

export { Base32 } from './src/main/ets/utils/Base32'

export {
  ProcessSecret,
  ISecretParams } from './src/main/ets/domain/ProcessSecret'

export {
  ISecretItem,
  ParsedOtpAuth,
  DuplicateMatch,
  buildDisplayName,
  normalizeItem,
  isManualItem,
  parseOtpAuth,
  normalizeSecret,
  findSameAccount,
  sortItems,
  applyCustomOrder,
  isValidImportItem,
  parseImportRows
} from './src/main/ets/data/SecretModel'

export { SecretStore, ImportResult } from './src/main/ets/data/SecretStore'

export { SettingsStore, SettingsKeys } from './src/main/ets/data/SettingsStore'

export {
  BackupFormat,
  BackupFile,
  encryptBackup,
  decryptBackup,
  isEncryptedBackup,
  passphraseIssue
} from './src/main/ets/data/BackupCipher'

export { Logger } from './src/main/ets/utils/Logger'


export { CatchSecretByScan } from './src/main/ets/domain/CatchSecretByScan'
export { UserAuth, AUTH_SUCCESS, AUTH_NO_CREDENTIAL, isNoCredential, isNoCredentialError } from './src/main/ets/utils/UserAuth'
export { UpdateChecker, UpdateInfo } from './src/main/ets/utils/UpdateChecker'
export { showToastSafe, showToastOptionsSafe, showErrorToast, getStringSafe, sanitizeText, sanitizeName, sanitizeAccount, hideKeyboard } from './src/main/ets/utils/UiSafe'
export { ErrorCode } from './src/main/ets/utils/ErrorCode'

export { Constants } from './src/main/ets/common/Constants'

export { AppLinks } from './src/main/ets/common/AppLinks'

/** 本地账号数据文件相对沙箱目录路径（全应用唯一落库位置） */
export const SECRET_FILE_DIR: string = Constants.SECRET_FILE_DIR;