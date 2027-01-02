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

import { picker, fileUri } from '@kit.CoreFileKit';
import { systemShare } from '@kit.ShareKit';
import { uniformTypeDescriptor as utd } from '@kit.ArkData';
import {
  JumpToApp,
  Logger,
  SecretStore,
  ISecretItem,
  SettingsStore,
  SettingsKeys,
  encryptBackup,
  decryptBackup,
  isEncryptedBackup,
  getStringSafe,
  showToastSafe,
  showErrorToast,
  ErrorCode,
  sortItems,
  UserAuth,
  AUTH_SUCCESS,
  isNoCredential,
  isNoCredentialError
} from "utils";
import { fileIo as fs } from '@kit.CoreFileKit';
import { common } from '@kit.AbilityKit';
import { Constants } from "../common/Constants";
import { AppButton, BackButton, PassphraseDialog } from "ui";

const TAG: string = "ImportAndExport"

@Component
struct ImportAndExport {
  @Consume("pathStack") pathStack: NavPathStack;
  // 首页 tab 索引由 Index 持有，导入成功后切回账号列表
  @LocalStorageLink("tabIndex") homeTabIndex: number = 0;

  private context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
  private logger: Logger = new Logger();
  private store: SecretStore = SecretStore.get(this.context);
  private settings: SettingsStore = SettingsStore.get(this.context);
  private jumpToApp: JumpToApp = new JumpToApp(this.context);
  /** 已读到但尚未解密的备份文本，口令弹窗确认后消费 */
  private pendingEncrypted: string = "";
  /** 上次导出时间戳（毫秒），0 表示从未导出 */
  @State lastExportAt: number = 0;

  /** 备份按当前显示顺序（sort 排序）序列化，导入端按文件顺序入库即可还原排序 */
  private async listForExport(): Promise<ISecretItem[]> {
    return sortItems(await this.store.list());
  }

  aboutToAppear(): void {
    this.loadLastExport();
  }

  private async loadLastExport(): Promise<void> {
    this.lastExportAt = await this.settings.getNumber(SettingsKeys.LAST_EXPORT_AT, 0);
  }

  /**
   * 导出/分享等同把种子搬出去，先确认是本人在操作：恒定只认锁屏密码，不受「仅密码解锁」影响。
   * 取消或失败静默退回；设备没有锁屏密码时提示先去设置。
   */
  private async requireAuth(): Promise<boolean> {
    const title: string = getStringSafe(this.context, $r('app.string.ImportAndExport_authTitle'), "");
    try {
      const result: number = await UserAuth(title, this.context, true);
      if (isNoCredential(result)) {
        this.showNeedScreenLock();
      }
      return result === AUTH_SUCCESS;
    } catch (e) {
      if (isNoCredentialError(e as Object)) {
        this.showNeedScreenLock();
        return false;
      }
      this.logger.error(Constants.DOMAIN, TAG, "auth failed: %{public}s", String(e));
      return false;
    }
  }

  private showNeedScreenLock(): void {
    showToastSafe(this.getUIContext(), $r('app.string.Auth_needScreenLock'));
  }

  /** 零账号导出的是一份空备份，会让人误以为已备份，故在设口令前拦下 */
  private async startExport(share: boolean): Promise<void> {
    const items: ISecretItem[] = await this.store.list();
    if (items.length === 0) {
      showToastSafe(this.getUIContext(), $r('app.string.ImportAndExport_noExport'));
      return;
    }
    // 认证在口令之前：先确认是谁在导出，再决定备份口令
    const passed: boolean = await this.requireAuth();
    if (!passed) {
      return;
    }
    if (share) {
      this.sharePassDialog.open();
      return;
    }
    this.setPassDialog.open();
  }

  /** 导出前设置口令，确认后才拉起保存面板，避免两个弹层叠加 */
  private setPassDialog: CustomDialogController = new CustomDialogController({
    builder: PassphraseDialog({
      mode: "set",
      scene: "export",
      confirm: async (passphrase: string) => {
        this.onExport(passphrase);
        return true;
      }
    }),
    customStyle: true,
    maskColor: $r('app.color.dialogMask'),
  });

  /** 发送前同样设口令，但标题与说明换成发送语境，否则用户以为自己在导出 */
  private sharePassDialog: CustomDialogController = new CustomDialogController({
    builder: PassphraseDialog({
      mode: "set",
      scene: "share",
      confirm: async (passphrase: string) => {
        this.onShare(passphrase);
        return true;
      }
    }),
    customStyle: true,
    maskColor: $r('app.color.dialogMask'),
  });

  /** 导入加密备份时输入口令；覆盖风险写在弹窗里，不再单设确认框 */
  private unlockDialog: CustomDialogController = new CustomDialogController({
    builder: PassphraseDialog({
      mode: "unlock",
      warnOverwrite: true,
      cancel: () => {
        this.pendingEncrypted = "";
      },
      confirm: (passphrase: string) => {
        return this.onSubmitPassphrase(passphrase);
      }
    }),
    customStyle: true,
    maskColor: $r('app.color.dialogMask'),
  });

  @Builder
  NavTitle(title: Resource) {
    Row() {
      BackButton({ onBack: () => this.pathStack.pop() })

      Text(title)
        .fontSize($r('app.float.NavTitle_fontSize'))
        .fontWeight(FontWeight.Medium)
        .fontColor(Color.White)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .margin({ left: 4 })
    }
    .height("100%")
    .layoutWeight(1)
    .margin({ left: 8 })
    .justifyContent(FlexAlign.Start)
  }

  private formatDate(ms: number): string {
    const date: Date = new Date(ms);
    return `${date.getFullYear()}-${this.pad2(date.getMonth() + 1)}-${this.pad2(date.getDate())}`;
  }

  private pad2(value: number): string {
    return `${value}`.padStart(2, "0");
  }

  /** 文件名 = 应用名 + 导出时刻，脱离开应用也认得出是什么；精确到分钟，基本上不会重名 */
  private backupFileName(): string {
    const now: Date = new Date();
    const day: string = `${now.getFullYear()}${this.pad2(now.getMonth() + 1)}${this.pad2(now.getDate())}`;
    const time: string = `${this.pad2(now.getHours())}${this.pad2(now.getMinutes())}`;
    return `DelingAuthenticator_${day}_${time}.json`;
  }

  // 导入：选文件后分流——加密备份直接进口令弹窗（覆盖风险写在弹窗内），明文旧文件仍需确认一次
  private async onImport(): Promise<void> {
    const options: picker.DocumentSelectOptions = new picker.DocumentSelectOptions();
    options.maxSelectNumber = 1;
    options.fileSuffixFilters = ["json"];
    const documentPicker: picker.DocumentViewPicker = new picker.DocumentViewPicker(this.context);

    let content: string = "";
    try {
      const selected: string[] = await documentPicker.select(options);
      if (selected.length === 0) {
        return;
      }
      const file: fs.File = await fs.open(selected[0], fs.OpenMode.READ_ONLY);
      try {
        content = await fs.readText(file.path);
      } finally {
        fs.closeSync(file.fd);
      }
    } catch (e) {
      showErrorToast(this.getUIContext(), $r('app.string.Toast_programError'), ErrorCode.DATA_READ_FAILED);
      this.logger.error(Constants.DOMAIN, TAG, "read import file fatal: %{public}s", String(e));
      return;
    }

    const text: string = content.replace(/[\u0000-\u001F\u007F-\u009F]/g, "").trim();
    // 只接受加密备份：明文文件无法辨别来路，一律按格式错误拒绝
    if (!isEncryptedBackup(text)) {
      showToastSafe(this.getUIContext(), $r('app.string.ImportAndExport_invalidFile'));
      return;
    }
    this.pendingEncrypted = text;
    this.unlockDialog.open();
  }

  /** 口令确认后解密；解不开返回 false，由弹窗原地提示而不是关掉重来 */
  private async onSubmitPassphrase(passphrase: string): Promise<boolean> {
    let plain: string = "";
    try {
      plain = await decryptBackup(this.pendingEncrypted, passphrase);
    } catch (e) {
      this.logger.error(Constants.DOMAIN, TAG, "decrypt failed: %{public}s", String(e));
      return false;
    }
    const text: string = plain.trim();
    this.pendingEncrypted = "";
    // 等弹窗关掉再入库，否则切页时弹窗还挂在窗口上
    setTimeout(() => {
      this.applyImport(text);
    }, 0);
    return true;
  }

  /** 合并入库：格式非法整份拒绝，成功即提示并回首页列表，由 dataVersion 广播刷新 */
  private async applyImport(text: string): Promise<void> {
    try {
      await this.store.importItems(text);
    } catch (e) {
      // 格式问题与落盘失败是两回事，报同一个码会让人误导排查方向
      if (String(e).includes("invalid import")) {
        showToastSafe(this.getUIContext(), $r('app.string.ImportAndExport_invalidFile'));
      } else {
        showErrorToast(this.getUIContext(), $r('app.string.Toast_programError'), ErrorCode.DATA_WRITE_FAILED);
      }
      this.logger.error(Constants.DOMAIN, TAG, "import fatal: %{public}s", String(e));
      return;
    }
    showToastSafe(this.getUIContext(), $r('app.string.ImportAndExport_syncDone'));
    // 导入结果要看列表才知道，直接回首页列表而不是退回设置页
    this.homeTabIndex = 0;
    this.pathStack.clear();
  }

  // 导出：读内存里的权威数据，用口令加密后落盘；文件名带时间，不暴露内容性质
  private async onExport(passphrase: string): Promise<void> {
    const fileName: string = this.backupFileName();
    const options: picker.DocumentSaveOptions = new picker.DocumentSaveOptions();
    options.newFileNames = [fileName];
    options.fileSuffixChoices = ['.json'];
    const documentPicker: picker.DocumentViewPicker = new picker.DocumentViewPicker(this.context);

    let saved: string[] = [];
    try {
      saved = await documentPicker.save(options);
    } catch (e) {
      showErrorToast(this.getUIContext(), $r('app.string.Toast_programError'), ErrorCode.EXPORT_FAILED);
      this.logger.error(Constants.DOMAIN, TAG, "save panel fatal: %{public}s", String(e));
      return;
    }
    if (saved.length === 0) {
      return;
    }

    try {
      const items: ISecretItem[] = await this.listForExport();
      const encrypted: string = await encryptBackup(JSON.stringify(items, null, 2), passphrase);
      const file: fs.File = await fs.open(saved[0], fs.OpenMode.READ_WRITE | fs.OpenMode.TRUNC);
      try {
        await fs.write(file.fd, encrypted);
      } finally {
        fs.closeSync(file.fd);
      }
      const now: number = Date.now();
      await this.settings.putNumber(SettingsKeys.LAST_EXPORT_AT, now);
      this.lastExportAt = now;
      // 只提示不跳转：跳文件管理会吃掉 toast，也打断用户继续操作
      showToastSafe(this.getUIContext(), $r('app.string.ImportAndExport_exportDone'));
    } catch (e) {
      showErrorToast(this.getUIContext(), $r('app.string.Toast_programError'), ErrorCode.EXPORT_FAILED);
      this.logger.error(Constants.DOMAIN, TAG, "export fatal: %{public}s", String(e));
    }
  }

  /** 分享：产物与保存到文件完全相同，先落缓存再由系统面板交给用户选中的应用 */
  private async onShare(passphrase: string): Promise<void> {
    const fileName: string = this.backupFileName();
    const path: string = `${this.context.cacheDir}/${fileName}`;
    try {
      const items: ISecretItem[] = await this.listForExport();
      const encrypted: string = await encryptBackup(JSON.stringify(items, null, 2), passphrase);
      const file: fs.File = await fs.open(path, fs.OpenMode.READ_WRITE | fs.OpenMode.CREATE | fs.OpenMode.TRUNC);
      try {
        await fs.write(file.fd, encrypted);
      } finally {
        fs.closeSync(file.fd);
      }
      const data: systemShare.SharedData = new systemShare.SharedData({
        utd: utd.UniformDataType.FILE,
        uri: fileUri.getUriFromPath(path),
        title: fileName,
        // 邮件等应用按 label 决定附件呈现方式，缺省时部分应用读不出附件
        label: 'FILE'
      });
      await new systemShare.ShareController(data).show(this.context, {
        previewMode: systemShare.SharePreviewMode.DETAIL,
        selectionMode: systemShare.SelectionMode.SINGLE
      });
      this.scheduleClean(path);
    } catch (e) {
      showErrorToast(this.getUIContext(), $r('app.string.Toast_programError'), ErrorCode.EXPORT_FAILED);
      this.logger.error(Constants.DOMAIN, TAG, "share fatal: %{public}s", String(e));
      return;
    }
  }

  /** 目标应用在面板关闭后才异步读取附件，缓存副本须延后清理，过早删除会让附件变空 */
  private scheduleClean(filePath: string): void {
    setTimeout(() => {
      try {
        fs.unlinkSync(filePath);
      } catch (e) {
        this.logger.error(Constants.DOMAIN, TAG, "clean cache fatal: %{public}s", String(e));
      }
    }, 120000);
  }

  build() {
    NavDestination() {
      Column() {
        // 主区：导入导出是这一页的本职，占满上方并与下方发送区分离
        Column() {
          SymbolGlyph($r('sys.symbol.doc_text'))
            .fontSize($r('app.float.iconHero'))
            .fontWeight(FontWeight.Lighter)
            .fontColor([$r('app.color.brandPrimary')])
            .margin({ top: Constants.IMPORTANDEXPORT_ITEM_MARGIN, bottom: 24 })

          Text($r('app.string.ImportAndExport_explanation_1'))
            .fontColor($r('app.color.secondaryText'))
            .textAlign(TextAlign.Center)
            .width(Constants.IMPORTANDEXPORT_ITEM_WIDTH)
            .fontSize($r('app.float.ImportAndExport_Explanation_fontsize'))

          Column() {
            AppButton({
              label: $r('app.string.ImportAndExport_Button_import'),
              variant: 'primary',
              buttonSize: 'XL',
              cta: true,
              onTap: () => {
                this.onImport();
              }
            })

            // 导入在上、为页面主操作（会改动本地密钥）；导出只读，降为次操作减轻整屏色块重量
            AppButton({
              label: $r('app.string.ImportAndExport_Button_export'),
              variant: 'secondary',
              buttonSize: 'XL',
              emphasized: false,
              cta: true,
              onTap: () => {
                this.startExport(false);
              }
            })
              .margin({ top: 12 })
          }
          .margin({ top: Constants.IMPORTANDEXPORT_ITEM_MARGIN })
          .width(Constants.IMPORTANDEXPORT_ITEM_WIDTH)

          // 上次导出只报时间：文件名可被用户改名，写死反而指错
          if (this.lastExportAt > 0) {
            Row({ space: 4 }) {
              Text(`${getStringSafe(this.context, $r('app.string.ImportAndExport_lastExport'))} ${this.formatDate(this.lastExportAt)}`)
                .fontSize($r('app.float.fontCaption'))
                .fontColor($r('app.color.secondaryText'))

              Text($r('app.string.ImportAndExport_openBackupDir'))
                .fontSize($r('app.float.fontCaption'))
                .fontColor($r('app.color.brandPrimary'))

              SymbolGlyph($r('sys.symbol.chevron_right'))
                .fontSize($r('app.float.fontCaption'))
                .fontColor([$r('app.color.secondaryText')])
            }
            .margin({ top: 24 })
            .onClick(() => {
              this.jumpToApp.app("com.huawei.hmos.files", "EntryAbility");
            })
          } else {
            Text($r('app.string.ImportAndExport_neverExported'))
              .fontSize($r('app.float.fontCaption'))
              .fontColor($r('app.color.secondaryText'))
              .margin({ top: 24 })
          }
        }
        .layoutWeight(1)
        .width(Constants.IMPORTANDEXPORT_SIZE)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)

        // 发送只是导出的另一种去向：分隔线 + 一句正文，份量压到最低
        Divider()
          .width(Constants.IMPORTANDEXPORT_ITEM_WIDTH)
          .color($r('app.color.divider'))

        // 链接内嵌在句子里，点击即走发送流程；句号随链接文案，中英各用各的标点
        Text() {
          Span($r('app.string.ImportAndExport_shareHintPrefix'))

          Span($r('app.string.ImportAndExport_shareEntry'))
            .fontColor($r('app.color.brandPrimary'))
            .decoration({ type: TextDecorationType.Underline, color: $r('app.color.brandPrimary') })
            .onClick(() => {
              this.startExport(true);
            })
        }
        .fontSize($r('app.float.fontLabel'))
        .fontColor($r('app.color.secondaryText'))
        .lineHeight(20)
        .width(Constants.IMPORTANDEXPORT_ITEM_WIDTH)
        .textAlign(TextAlign.Center)
        .margin({ top: 16, bottom: 24 })
      }
      .width(Constants.IMPORTANDEXPORT_SIZE)
      .height(Constants.IMPORTANDEXPORT_SIZE)
      .constraintSize({ maxWidth: Constants.CONTENT_MAX_WIDTH })
      .alignSelf(ItemAlign.Center)
      .justifyContent(FlexAlign.Center)
    }
    .backgroundColor($r('app.color.background'))
    .title(this.NavTitle($r('app.string.ImportAndExport_title')), {
        'backgroundColor': $r('app.color.brandPrimary'),
        'backgroundBlurStyle': BlurStyle.NONE
      })
    .hideBackButton(true)
    .onBackPressed(() => {
      this.pathStack.pop()
      return true;
    })
    .onReady((context: NavDestinationContext) => {
      this.pathStack = context.pathStack;
    })
  }
}

@Builder
export function ImportAndExportBuilder(name: string, param: Object) {
  ImportAndExport()
}
