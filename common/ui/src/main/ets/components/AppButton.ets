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
 * 全应用唯一操作按钮，新增按钮一律使用本组件，禁止再手写 Button 的圆角与边框。
 *
 * 形状：胶囊，圆角恒等于高度一半（M 40→20，L 44→22，XL 48→24）。卡片与弹窗
 *      的 16 圆角属于另一套语义（app.float.BorderRadius），两者不可互相套用。
 * 层级 variant：
 *      primary   蓝底白字            主操作（添加、复制、保存图片、打赏）
 *      secondary 白底+1px 灰边+蓝字    次操作（恢复、转发二维码、关闭弹层、好评）
 *      danger    白底+1px 灰边+红字    危险操作（删除账号），边框与次操作共用，只靠字色区分
 *      subtle    灰底无边框+蓝字      对话框内的等宽并排操作（确认/取消）
 *      text      透明无边框          引导页跳过/取消等轻量文字操作
 * 字重：默认 Medium（强调）；同一组里的次要操作（对话框取消、引导页跳过）置 emphasized: false，
 *      降为 Regular，形状与底色不变，只靠字重拉开层级。
 * 允许个性化：宽度、图标、间距、可用态、labelColor、emphasized、cta；
 * 不允许个性化：圆角、边框宽度、字号、配色层级。
 */
@Component
export struct AppButton {
  @Prop label: ResourceStr = '';
  @Prop variant: string = 'primary';
  @Prop buttonSize: string = 'L';
  @Prop usable: boolean = true;
  @Prop emphasized: boolean = true;
  /** 页面级主操作开关：宽度撑满可用区并以 buttonCtaWidth（280）封顶，窄屏自动收缩 */
  @Prop cta: boolean = false;
  icon: Resource | undefined = undefined;
  // 仅引导页等少数场景覆盖字色，其余一律走 variant 默认层级色
  labelColor: ResourceColor | undefined = undefined;
  onTap: () => void = () => {
  };

  private heightValue(): number {
    return this.buttonSize === 'M' ? 40 : this.buttonSize === 'XL' ? 48 : 44;
  }

  private backgroundColorValue(): ResourceColor {
    if (this.variant === 'primary') {
      return $r('app.color.brandPrimary');
    }
    if (this.variant === 'text') {
      return Color.Transparent;
    }
    return this.variant === 'subtle' ? $r('app.color.fieldBackground') : Color.White;
  }

  private fontColorValue(): ResourceColor {
    if (this.labelColor) {
      return this.labelColor as ResourceColor;
    }
    if (this.variant === 'primary') {
      return Color.White;
    }
    if (this.variant === 'danger') {
      return $r('app.color.warning');
    }
    // 同组的次要操作（emphasized: false）统一灰字：字重差一档在 15 号字上几乎看不出，靠字色拉开层级
    if (!this.emphasized) {
      return $r('app.color.secondaryText');
    }
    if (this.variant === 'subtle') {
      return $r('app.color.brandPrimary');
    }
    return $r('app.color.brandPrimary');
  }

  build() {
    Button({ type: ButtonType.Normal }) {
      Row({ space: 6 }) {
        if (this.icon) {
          SymbolGlyph(this.icon as Resource)
            .fontSize(16)
            .fontColor([this.fontColorValue()])
        }
        Text(this.label)
          .fontSize($r('app.float.fontEmphasis'))
          .fontWeight(this.emphasized ? FontWeight.Medium : FontWeight.Regular)
          .fontColor(this.fontColorValue())
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(VerticalAlign.Center)
    }
    .type(ButtonType.Normal)
    // 关闭默认强调样式与系统材质，避免 brandPrimary 被叠亮；须在 backgroundColor 之前
    .buttonStyle(ButtonStyleMode.NORMAL)
    .backgroundBlurStyle(BlurStyle.NONE)
    .width('100%')
    .constraintSize(this.cta ? { maxWidth: $r('app.float.buttonCtaWidth') } : { maxWidth: '100%' })
    .height(this.heightValue())
    .borderRadius(this.heightValue() / 2)
    .backgroundColor(this.backgroundColorValue())
    .borderWidth(this.variant === 'secondary' || this.variant === 'danger' ? 1 : 0)
    .borderColor('#D9D9D9')
    .enabled(this.usable)
    .opacity(this.usable ? 1 : 0.6)
    .onClick(() => {
      this.onTap();
    })
  }
}
