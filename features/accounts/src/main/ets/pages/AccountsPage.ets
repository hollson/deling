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

import { Constants } from "../common/Constants"
import { TOTPView } from "../components/TOTPView"

@Component
export struct AccountsPage {
  @Link pathStack: NavPathStack;
  @Link onForeground: boolean;
  @Link refresh: boolean;
  @Prop keyword: string = "";

  build() {
    Column() {
      if (this.onForeground || this.refresh) {
        TOTPView({ pathStack: this.pathStack, refresh: this.refresh, onForeground: this.onForeground, keyword: this.keyword })
      } else {
        TOTPView({ pathStack: this.pathStack, refresh: this.refresh, onForeground: this.onForeground, keyword: this.keyword })
      }
    }
    .height(Constants.ACCOUNTS_SIZE)
    .width(Constants.ACCOUNTS_SIZE)
    .constraintSize({ maxWidth: Constants.CONTENT_MAX_WIDTH })
    .alignSelf(ItemAlign.Center)
    .padding({ top: $r('app.float.AccountsPage_padding') })
  }
}
