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

import { Want, common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { systemShare } from '@kit.ShareKit';
import { uniformTypeDescriptor as utd } from '@kit.ArkData';
import { Constants } from '../common/Constants';

const TAG = "JumpToApp"

export class JumpToApp {
  private context: common.UIAbilityContext;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  public app(bundleName: string, abilityName: string, uri?: string) {
    let want: Want = {
      bundleName: bundleName,
      abilityName: abilityName,
      uri: uri
    };
    hilog.debug(Constants.DOMAIN, TAG, "app: Jump to %{public}s, abilityName: %{public}s, uri: %{public}s", bundleName, abilityName, uri)
    this.context.startAbility(want).catch((err: BusinessError) => {
      hilog.error(Constants.DOMAIN, TAG, "startAbility failed: %{public}s", String(err));
    });
  }

  public browser(uriContent: string) {
    let want: Want = {
      action: 'ohos.want.action.viewData',
      entities: ['entity.system.browsable'],
      uri: uriContent
    };
    hilog.debug(Constants.DOMAIN, TAG, "browser: Jump to Browser")
    this.context.startAbility(want).catch((err: BusinessError) => {
      hilog.error(Constants.DOMAIN, TAG, "startAbility failed: %{public}s", String(err));
    });
  }

  // 拉起系统分享面板，分享一条链接（免接社交 SDK）
  public shareLink(title: string, description: string, url: string): void {
    let shareData: systemShare.SharedData = new systemShare.SharedData({
      utd: utd.UniformDataType.HYPERLINK,
      content: url,
      title: title,
      description: description
    });
    let controller: systemShare.ShareController = new systemShare.ShareController(shareData);
    controller.show(this.context, {
      previewMode: systemShare.SharePreviewMode.DEFAULT,
      selectionMode: systemShare.SelectionMode.SINGLE
    }).catch((err: BusinessError) => {
      hilog.error(Constants.DOMAIN, TAG, "share failed: %{public}s", String(err));
    });
  }

  public mail(to: string, subject: string, body?: string): Promise<void> {
    let uri: string = `mailto:${to}?subject=${encodeURIComponent(subject)}`;
    if (body) {
      uri += `&body=${encodeURIComponent(body)}`;
    }
    let want: Want = {
      action: 'ohos.want.action.viewData',
      uri: uri
    };
    hilog.debug(Constants.DOMAIN, TAG, "mail: Jump to mail app, to: %{public}s", to)
    return this.context.startAbility(want).then(() => {
    }).catch((err: BusinessError) => {
      hilog.error(Constants.DOMAIN, TAG, "startAbility mail failed: %{public}s", String(err));
      throw new Error(`startAbility mail failed: code=${err.code}, message=${err.message}`);
    });
  }
}