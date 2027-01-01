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

import { TopBarIconButton } from "ui";

// 更多菜单按 Material 3 最小宽度取 112，两字动词够放又不显空
const MENU_WIDTH: number = 112;

/** 详情页右上角更多菜单：低频或危险操作收进弹层，删除置底标红 */
@Component
export struct DetailMenu {
  onEdit: () => void = () => {
  };
  onShare: () => void = () => {
  };
  onDelete: () => void = () => {
  };
  @State showMenu: boolean = false;

  @Builder
  ActionRow(label: Resource, danger: boolean, action: () => void) {
    Row() {
      Text(label)
        .fontSize($r('app.float.fontEmphasis'))
        .fontColor(danger ? $r('app.color.warning') : $r('app.color.primaryText'))
        .layoutWeight(1)
        .textAlign(TextAlign.Start)
    }
    .width("100%")
    .height(48)
    .padding({ left: 16, right: 16 })
    .onClick(() => {
      this.showMenu = false;
      action();
    })
  }

  @Builder
  ActionMenu() {
    Column() {
      this.ActionRow($r('app.string.AccountDetail_edit'), false, () => {
        this.onEdit();
      })

      this.ActionRow($r('app.string.AccountDetail_actionShare'), false, () => {
        this.onShare();
      })

      Divider()
        .strokeWidth(0.5)
        .color($r('app.color.divider'))
        .margin({ left: 12, right: 12 })

      this.ActionRow($r('app.string.AccountDetail_delete'), true, () => {
        this.onDelete();
      })
    }
    .width("100%")
    .padding({ top: 4, bottom: 4 })
  }

  build() {
    Row() {
      TopBarIconButton({
        icon: $r('sys.symbol.more'),
        onTap: () => {
          this.showMenu = !this.showMenu;
        }
      })
    }
    // 与首页标题栏完全同一套数值：高度铺满标题栏并居中，右侧留白同首页标题 Row 的 right 8
    .height("100%")
    .padding({ right: 8 })
    .alignItems(VerticalAlign.Center)
    .justifyContent(FlexAlign.Center)
    .bindPopup(this.showMenu, {
      builder: this.ActionMenu,
      placement: Placement.BottomRight,
      popupColor: Color.White,
      enableArrow: false,
      radius: 12,
      width: MENU_WIDTH,
      onStateChange: (event) => {
        if (!event.isVisible) {
          this.showMenu = false;
        }
      }
    })
  }
}
