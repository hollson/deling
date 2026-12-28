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

import { hilog } from "@kit.PerformanceAnalysisKit";

export class Logger {
  private log(
    hilogMethod: Function,
    domain: number,
    tag: string,
    format: string,
    args: (string | number | boolean)[]
  ): void {
    hilogMethod(domain, tag, format, ...args);
  }

  debug(domain: number, tag: string, format: string, ...args: (string | number | boolean)[]): void {
    this.log(hilog.debug, domain, tag, format, args);
  }

  info(domain: number, tag: string, format: string, ...args: (string | number | boolean)[]): void {
    this.log(hilog.info, domain, tag, format, args);
  }

  warn(domain: number, tag: string, format: string, ...args: (string | number | boolean)[]): void {
    this.log(hilog.warn, domain, tag, format, args);
  }

  error(domain: number, tag: string, format: string, ...args: (string | number | boolean)[]): void {
    this.log(hilog.error, domain, tag, format, args);
  }

  fatal(domain: number, tag: string, format: string, ...args: (string | number | boolean)[]): void {
    this.log(hilog.fatal, domain, tag, format, args);
  }
}
