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

import { ISecretItem } from "utils";

export class SecretClass implements ISecretItem {
  type: string = "";
  /** 固定服务方，来自二维码 */
  issuer: string = "";
  /** 固定账号标识，来自二维码 */
  account: string = "";
  /** 用户备注名，可空 */
  note: string = "";
  secret: string = "";
  digit: number = 6;
  timeStep: number = 30;
  algorithm: string = "SHA1";
  raw: string = "";
  /** 添加时间戳（毫秒）；旧数据缺省，展示时兜底为“未记录” */
  createdAt?: number;
  /** 备注：多行记事，可存密码提示等 */
  remark?: string;
  /** 来源：scan / manual；旧数据缺省 */
  source?: string;

  constructor(
    type: string,
    issuer: string,
    account: string,
    note: string,
    secret: string,
    digit: number,
    timeStep: number,
    algorithm: string,
    raw: string = ""
  ) {
    this.type = type;
    this.issuer = issuer;
    this.account = account;
    this.note = note;
    this.secret = secret;
    this.digit = digit;
    this.timeStep = timeStep;
    this.algorithm = algorithm;
    this.raw = raw;
  }
}
