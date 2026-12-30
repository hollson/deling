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

/**
 * 错误码规范（仅开发者知晓，用户只需报出编号）
 * 1. 4 位纯数字，一号一因，编号不复用，只追加不修改；
 * 2. 分段：1xxx 数据读写（账号数据文件/偏好/导入导出），2xxx 账号与验证码，3xxx 界面与设置；
 * 3. 只拼在兜底 toast 文案后，形如「操作出错（1003）」，界面不解释含义，不做反馈入口、不另写文档；
 * 4. 同一编号同时写入 hilog，格式「1003: xxx failed」，便于日后对日志；
 * 5. 新增编号只在本文件追加，注释写清触发场景；调用统一走 showErrorToast。
 */
export class ErrorCode {
  /** 1001 读账号数据文件失败：列表读取 secret.json、导入时选文件或读内容失败 */
  static readonly DATA_READ_FAILED: string = "1001";
  /** 1002 导入内容格式非法：整份拒绝，不做半导入 */
  static readonly IMPORT_FORMAT_INVALID: string = "1002";
  /** 1003 写账号数据文件失败：添加账号落盘失败 */
  static readonly DATA_WRITE_FAILED: string = "1003";
  /** 1004 偏好读写失败：拖拽顺序、开发者模式等本地偏好写入失败 */
  static readonly PREFERENCE_WRITE_FAILED: string = "1004";
  /** 1005 删除账号失败 */
  static readonly ACCOUNT_DELETE_FAILED: string = "1005";
  /** 1006 编辑账号失败 */
  static readonly ACCOUNT_EDIT_FAILED: string = "1006";
  /** 1007 导出账号数据文件失败：复制到用户所选文件失败 */
  static readonly EXPORT_FAILED: string = "1007";

  /** 2001 验证码生成失败：HMAC/TOTP 计算异常（多为密钥非法） */
  static readonly TOTP_GENERATE_FAILED: string = "2001";
  /** 2002 验证码定时刷新异常：卡片计时器启动失败 */
  static readonly TOTP_REFRESH_FAILED: string = "2002";
  /** 2003 预留：账号操作弹窗异常（侧滑入口已并入详情页，编号保留不复用） */
  static readonly DIALOG_OPEN_FAILED: string = "2003";
  /** 2004 复制验证码失败：剪贴板写入失败 */
  static readonly CLIPBOARD_COPY_FAILED: string = "2004";
  /** 2006 扫码失败：扫码页内部错误（用户取消走静默返回，不占编号） */
  static readonly SCAN_FAILED: string = "2006";
  /** 2005 转发二维码生成失败：createBarcode 异常 */
  static readonly QRCODE_GENERATE_FAILED: string = "2005";

  /** 3001 页面跳转失败：路由跳转异常 */
  static readonly PAGE_NAVIGATION_FAILED: string = "3001";
  /** 3002 语言切换失败：应用语言配置写入失败 */
  static readonly LANGUAGE_SWITCH_FAILED: string = "3002";
  /** 3003 检查更新失败：网络请求或 Release 解析失败 */
  static readonly UPDATE_CHECK_FAILED: string = "3003";
}
