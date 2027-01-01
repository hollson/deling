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

/**
 * 仓库对外地址：分享、关于页跳转与更新检查统一取这里，改仓库名只改 REPO 一处。
 * 注：oh-package.json5 与 package.json 由 hvigor/npm 读取，无法引用本常量，需单独同步。
 */
export class AppLinks {
  static readonly REPO: string = "https://github.com/hollson/deling";

  static readonly RELEASES: string = AppLinks.REPO + "/releases";

  static readonly ISSUES: string = AppLinks.REPO + "/issues";

  /** GitHub 最新 Release 接口；仓库改名时须与 REPO 同步 */
  static readonly LATEST_RELEASE_API: string = "https://api.github.com/repos/hollson/deling/releases/latest";
}
