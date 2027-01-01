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

import { http } from "@kit.NetworkKit";
import { Logger } from "./Logger";
import { Constants } from "../common/Constants";

const TAG: string = "UpdateChecker";

// GitHub 最新 Release 接口与 release 页面；仅公开版本信息，不携带设备或账号数据
const LATEST_RELEASE_API: string = "https://api.github.com/repos/hollson/open_authenticator/releases/latest";
const RELEASE_PAGE_URL: string = "https://github.com/hollson/open_authenticator/releases";

export interface UpdateInfo {
  hasUpdate: boolean;
  latestVersion: string;
  releaseUrl: string;
}

interface ReleaseResponse {
  tag_name?: string;
}

// 去掉前缀 v/V，按点号拆成数值段，便于逐段比较
function parseVersion(version: string): number[] {
  const parts: string[] = version.replace(/^[vV]/, "").split(".");
  const result: number[] = [];
  for (const part of parts) {
    const n: number = parseInt(part, 10);
    result.push(Number.isNaN(n) ? 0 : n);
  }
  return result;
}

function compareVersion(a: string, b: string): number {
  const pa: number[] = parseVersion(a);
  const pb: number[] = parseVersion(b);
  const len: number = Math.max(pa.length, pb.length);
  for (let i = 0; i < len; i++) {
    const x: number = i < pa.length ? pa[i] : 0;
    const y: number = i < pb.length ? pb[i] : 0;
    if (x > y) {
      return 1;
    }
    if (x < y) {
      return -1;
    }
  }
  return 0;
}

export class UpdateChecker {
  private logger: Logger = new Logger();

  // 拉取最新 Release 版本号并与本地版本比对；请求失败或无 Release 时抛错，由调用方兜底提示
  async check(currentVersion: string): Promise<UpdateInfo> {
    let request: http.HttpRequest | null = null;
    try {
      const client: http.HttpRequest = http.createHttp();
      request = client;
      const response = await client.request(LATEST_RELEASE_API, {
        method: http.RequestMethod.GET,
        connectTimeout: 8000,
        readTimeout: 8000
      });

      if (response.responseCode !== 200) {
        throw new Error(`responseCode=${response.responseCode}`);
      }

      const body = JSON.parse(response.result as string) as ReleaseResponse;
      const tag: string = body.tag_name ? body.tag_name : "";
      const latest: string = tag.trim();
      if (latest.length === 0) {
        throw new Error("empty tag_name");
      }

      const hasUpdate: boolean = compareVersion(latest, currentVersion) > 0;
      return { hasUpdate, latestVersion: latest, releaseUrl: RELEASE_PAGE_URL };
    } catch (e) {
      throw new Error(`checkUpdate failed: ${e}`);
    } finally {
      if (request !== null) {
        try {
          request.destroy();
        } catch (err) {
          this.logger.error(Constants.DOMAIN, TAG, "destroy request failed: %{public}s", String(err));
        }
      }
    }
  }
}
