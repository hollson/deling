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

import { Base32, ISecretItem, sanitizeAccount, sanitizeName, sanitizeText } from "utils";
import { BrandEntry, brandDisplayName } from "./BrandLogo";

// 名称类可任意可见字符只限长度，账号是标识符禁空白；备注 200 可容纳 16 组恢复码
export const NAME_MAX: number = 50;
export const ACCOUNT_MAX: number = 128;
export const REMARK_MAX: number = 200;
export const SECRET_INPUT_MAX: number = 512;

/** 只收 Base32 密钥；otpauth 链接走粘贴链接入口，本页不再解析 */
export function isBase32(value: string): boolean {
  try {
    Base32.decodeToBase32(value);
    return true;
  } catch (e) {
    return false;
  }
}

/**
 * 表单状态与校验（纯 ArkTS，可单测）：持有可能变化的字段值与错误标记，
 * 组件只做渲染与派发。mode × source 保持正交，派生判断集中在本类一处：
 * 手动新建可填全部字段；扫码/粘贴新建只读预览身份、可改标题与备注；编辑既有条目同理。
 */
@Observed
export class AccountFormModel {
  readonly mode: string;
  readonly source: string;
  /** 标题只是显示名：仅编辑页可改，新建落库留空、显示层回落服务方 */
  note: string = "";
  issuer: string = "";
  account: string = "";
  /** 粘贴的 Base32 密钥原文 */
  secret: string = "";
  remark: string = "";
  digit: number = 6;
  timeStep: number = 30;
  algorithm: string = "SHA1";
  /** 错误只存标记，文案由页面映射资源，保持本类不依赖 UI */
  issuerMissing: boolean = false;
  accountMissing: boolean = false;
  secretInvalid: boolean = false;
  saving: boolean = false;
  /** 任一输入框聚焦即视为编辑中：键盘弹出时藏吸底保存栏，避免压住底部字段 */
  editing: boolean = false;
  /** 仅备注聚焦才做滚到底缘的避让；顶部字段（标题等）无需也不应滚动，否则会被顶出视口 */
  remarkFocused: boolean = false;

  constructor(mode: string, source: string) {
    this.mode = mode;
    this.source = source;
  }

  isEdit(): boolean {
    return this.mode === "edit";
  }

  /** 手动来源新建时可填服务方与账号；之后与扫码来源一样只读，由二维码或创建时的输入决定 */
  isManual(): boolean {
    return this.source === "manual";
  }

  /** 手动新建：唯一可填身份与密钥参数的场景，页面结构与保存校验都以此为准 */
  isManualCreate(): boolean {
    return !this.isEdit() && this.isManual();
  }

  /** 编辑与扫码添加都带原始条目：回填展示字段（服务方、账号、参数）与可改字段（标题、备注） */
  loadOrigin(origin: ISecretItem | undefined): void {
    if (!origin) {
      return;
    }
    this.note = origin.note ?? "";
    this.issuer = origin.issuer ?? "";
    this.account = origin.account ?? "";
    this.remark = origin.remark ?? "";
    this.digit = origin.digit;
    this.timeStep = origin.timeStep;
    this.algorithm = origin.algorithm;
    // 扫码添加时密钥已由二维码给出，不再要求用户输入
    if (this.source !== "manual") {
      this.secret = origin.secret ?? "";
    }
  }

  /** 参数是否仍为 TOTP 默认组合 */
  isDefaultParams(): boolean {
    return this.digit === 6 && this.timeStep === 30 && this.algorithm === "SHA1";
  }

  onNoteInput(input: string): void {
    this.note = input;
  }

  onIssuerInput(input: string): void {
    this.issuer = sanitizeName(input, NAME_MAX);
    this.issuerMissing = false;
  }

  /** 选中归正为标准名，未命中仍可自由输入 */
  pickBrand(entry: BrandEntry): void {
    this.issuer = brandDisplayName(entry);
    this.issuerMissing = false;
  }

  clearIssuer(): void {
    this.issuer = "";
    this.issuerMissing = false;
  }

  onAccountInput(input: string): void {
    this.account = sanitizeAccount(input, ACCOUNT_MAX);
    this.accountMissing = false;
  }

  onSecretInput(input: string): void {
    const value: string = sanitizeText(input, SECRET_INPUT_MAX).trim();
    this.secretInvalid = false;
    if (value.length === 0) {
      this.secret = "";
      return;
    }
    this.secret = value;
    this.secretInvalid = !isBase32(value);
  }

  onRemarkInput(input: string): void {
    this.remark = input;
  }

  /** 手动新建身份两字段必填，错误就地红字标在字段下（首错即视口顶部，无需滚动定位） */
  validateIdentity(): boolean {
    if (!this.isManualCreate()) {
      return true;
    }
    this.issuerMissing = this.issuer.trim().length === 0;
    this.accountMissing = this.account.trim().length === 0;
    return !this.issuerMissing && !this.accountMissing;
  }

  /** 构造新建待落库条目：手动来源取输入值，扫码/粘贴来源取解析值；标题各来源统一选填 */
  buildNewItem(origin: ISecretItem | undefined): ISecretItem {
    const manual: boolean = this.isManual();
    return {
      type: "normal",
      issuer: manual ? sanitizeName(this.issuer, NAME_MAX).trim() : (origin?.issuer ?? ""),
      account: manual ? sanitizeAccount(this.account, ACCOUNT_MAX) : (origin?.account ?? ""),
      // 标题只做显示名，落库允许为空、由显示层回落服务方；唯一性判定不依赖标题
      note: sanitizeText(this.note, NAME_MAX).trim(),
      secret: this.secret,
      digit: this.digit,
      timeStep: this.timeStep,
      algorithm: this.algorithm,
      raw: manual ? "" : (origin?.raw ?? ""),
      // 落库前清洗保底：输入态不截断，超限已被保存拦截拦下
      remark: sanitizeText(this.remark, REMARK_MAX, true),
      source: manual ? "manual" : "scan",
      // 新条目排序值由仓库 add 统一分配（追加末尾），此处占位
      sort: 0
    };
  }

  /** 编辑待落库条目：原条目仅换标题与备注，身份、密钥与参数一律保留原值 */
  buildEditedItem(origin: ISecretItem): ISecretItem {
    return {
      type: origin.type,
      issuer: origin.issuer,
      account: origin.account,
      note: sanitizeText(this.note, NAME_MAX).trim(),
      secret: origin.secret,
      digit: origin.digit,
      timeStep: origin.timeStep,
      algorithm: origin.algorithm,
      raw: origin.raw,
      createdAt: origin.createdAt,
      remark: sanitizeText(this.remark, REMARK_MAX, true),
      source: origin.source,
      // 编辑不改排序，仓库 update 亦会强制沿用原值
      sort: origin.sort
    };
  }
}
