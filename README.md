<div align="center">
  <img src=".github/assets/logo.png" width="108" alt="Deling Authenticator">
  <h3>Deling Authenticator</h3>
  <a href="https://www.harmonyos.com/"><img src="https://img.shields.io/badge/HarmonyOS-6.0%2B-0A59F7?style=flat-square" alt="HarmonyOS"></a>
  <a href="https://developer.huawei.com/consumer/cn/doc/harmonyos-references/"><img src="https://img.shields.io/badge/API-20-0A59F7?style=flat-square" alt="HarmonyOS API"></a>
  <a href="https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/arkts-get-started"><img src="https://img.shields.io/badge/ArkTS-Stage%20Model-3178C6?style=flat-square" alt="ArkTS"></a>
  <a href="https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/hvigor"><img src="https://img.shields.io/badge/hvigor-6.26.22-3178C6?style=flat-square" alt="hvigor"></a>
  <a href="#-技术栈"><img src="https://img.shields.io/badge/Device-Phone-brightgreen?style=flat-square" alt="Device"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-Apache%202.0-lightgreen?style=flat-square" alt="License"></a>
  <p><b>开源 · 免费 · 安全的身份验证器</b></p>
 <a href="README.md">中文</a> | <a href="README.en.md">English</a>
<br/>
</div>

<br/>

## 📖 概述

Deling Authenticator（中文名**得令验证器**）是一款开源的 2FA 认证器，当前版本基于鸿蒙原生 ArkTS 开发。它用来看管网站与 App 的两步验证口令：扫码或粘贴密钥添加账号，打开即可取码。密钥只存在手机本地，无需注册与联网，代码以 Apache-2.0 全部开放。当前提供 HarmonyOS 版本，核心算法层与平台无关。

<br/>

## 📱 预览

![Deling Authenticator 界面预览](.github/assets/preview.webp)

<sub>_从左至右依次是账号列表、账号详情和添加账号。界面语言跟随系统设置，支持简体中文与 English。_</sub>

<br/>

## ✨ 特性

- 🪶 **界面清爽**：界面干净清爽、无冗余信息，操作简单直观。

- 🔒 **本地保存**：账号与密钥只存本机，无需注册，不上传、不云同步。

- 📴 **离线可用**：验证码本地计算，无网络或飞行模式下仍可取码。

- 🛡️ **打开需验证**：进入应用需指纹、面容或锁屏密码，密钥再多一层保护。

- ⌨️ **添加便捷**：支持扫码、手动输入与粘贴链接，兼容常见验证码参数。

- 💾 **备份可迁移**：导出加密备份即可在新设备恢复，口令缺失则无法解密。

- 👁️ **显示可控**：可隐藏列表验证码、预显下一组，支持防截屏录屏，仅申请 2 项系统权限。

<br/>

## 🚀 快速开始

### DevEco Studio

官方 IDE，自带 SDK、模拟器与签名向导，无需另外配置命令行工具。

```bash
$ git clone https://github.com/hollson/deling.git
```

用 DevEco Studio 打开工程 → 完成[自动签名](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides-V5/ide-signing-V5) → `Shift + F10` 运行。

### 命令行构建

适合习惯 VS Code 等编辑器的开发者，编译、签名、安装、启动全在终端完成，无需打开 IDE。依赖 DevEco Studio 或 Command Line Tools 提供的 `hvigorw`、`ohpm`、`hdc` 与签名工具，`make` 会自动定位工具链。

```bash
$ make init      # 检查工具链、安装依赖
$ make devices   # 确认设备已连接
$ make key       # 生成密钥与 CSR，首次需到 AGC 换回证书与 Profile
$ make run       # 编译 + 签名 + 安装 + 启动
```

证书与 Profile 需在 AGC 申请，流程见[华为签名指南](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/ide-signing)；之后日常只需 `make run`。`make help` 可查看全部命令（构建、签名、Lint、日志、清理等）。

### 安装 HAP

HAP 是鸿蒙应用的安装包，作用类似 Android 的 APK。不想自己编译时，从 [Release](https://github.com/hollson/deling/releases) 下载 `.hap`，用 [Auto-Installer](https://github.com/likuai2010/auto-installer.git) 推到真机安装即可。

> 真机经 DevEco 或 HAP 安装时，需先开启「开发者模式」与「USB 调试」。

### 功能测试

没有真实账号时，可用脚本批量生成一批 `otpauth://` 测试数据，再从扫码、粘贴链接、手动输入密钥三条路径各添加一次，验证账号录入与取码是否正常。

```bash
$ make genqr
```

生成结果在 `scripts/qrcodes/`：

- `*.png`：每条用例一张二维码，扫任意一张即可添加。
- `accounts.csv`：清单，含发行方、账号、参数、密钥与 otpauth 链接；可复制链接粘贴导入，也可按其中的密钥手动输入。

需要同时在终端打印字符二维码时，执行 `make genqr ARGS=--terminal`。

<br/>

## 🧱 技术栈

| 项目        | 说明                                                                                                     |
| ----------- | -------------------------------------------------------------------------------------------------------- |
| 平台        | HarmonyOS（当前版本）                                                                                    |
| 语言 / 框架 | ArkTS・Stage 模型                                                                                        |
| 最低系统    | HarmonyOS 6.0.0（API 20）                                                                                |
| 构建        | hvigor + Makefile                                                                                        |
| 模块划分    | `entry` + 5 个 HAR：`common/utils`、`common/totp`、`common/ui`、`features/accounts`、`features/settings` |
| 备份加密    | PBKDF2-SHA256 派生密钥 + AES-256-GCM                                                                     |
| 口令算法    | TOTP（RFC 6238），HMAC-SHA1 / 256 / 512                                                                  |
| 申请权限    | `ohos.permission.ACCESS_BIOMETRIC`、`ohos.permission.PRIVACY_WINDOW`                                     |

<br/>

## 📁 项目结构

`entry` 只放应用入口与首页，通用能力按领域抽成 `common` 下的 HAR，业务功能落在 `features` 下，三者互不依赖业务细节，便于单独改造与复用。

```bash
$ deling/
├── AppScope/                  # 全局配置：bundleName、版本、应用图标
├── entry/                     # 应用壳：入口 Ability、首页、全局组件
├── common/
│   ├── totp/                  # TOTP / HMAC 算法
│   ├── utils/                 # 编码、日志、偏好存储、扫码、本地加密存储
│   └── ui/                    # 可复用组件与自定义弹窗
├── features/
│   ├── accounts/              # 账号列表、详情、录入表单
│   └── settings/              # 设置、导入导出、协议与关于
├── scripts/                   # 二维码生成、命令行签名等辅助脚本
├── Makefile                   # 命令行构建入口
└── code-linter.json5          # 代码检查规则
```

<br/>

## 💬 问题反馈

遇到问题或有改进建议，欢迎[提交 Issue](https://github.com/hollson/deling/issues)。如果这个项目对你有帮助，欢迎点一个 **Star**。

<br/>

## 📄 许可证

本项目采用 [Apache-2.0 License](LICENSE) 协议开源。账号品牌图标等第三方素材的归属与许可，见 [第三方素材归属声明](THIRD-PARTY-NOTICES.md)。
