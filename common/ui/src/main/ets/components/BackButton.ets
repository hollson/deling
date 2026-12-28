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

import { TopBarIconButton } from "./TopBarIconButton";

@Component
export struct BackButton {
  onBack: () => void = () => {
  };

  build() {
    TopBarIconButton({
      icon: $r('sys.symbol.chevron_left'),
      iconSize: $r('app.float.Navigation_BackIcon_size'),
      onTap: () => {
        this.onBack();
      }
    })
  }
}
