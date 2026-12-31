<div align="center">
<h1>Open Authenticator 🚀</h1>
<a href="#"><img src="https://img.shields.io/badge/HarmonyOS-API%2012%2B-0A59F7" /></a>
<a href="#"><img src="https://img.shields.io/badge/ArkTS-Stage-3178C6" /></a>
<a href="#"><img src="https://img.shields.io/badge/Hvigor-6.26-00B48A" /></a>
<a href="#"><img src="https://img.shields.io/badge/License-Apache%202.0-lightgreen" /></a>
<p>开源 · 免费 · 安全，原生鸿蒙双因素认证（2FA）身份验证器</p>
</div>

<br/>

## 📋 概述

- 🔐 **密钥留在手机**：账号文件加密存储、不上传、无需注册，不上云备份、不随系统迁移
- ✈️ **离线照常取码**：验证码本地计算，飞行、无信号环境照常使用
- 📖 **开源可自查**：Apache-2.0 协议公开全部源码，无广告、无追踪、无隐藏权限
- 🛡️ **解锁有把关**：生物识别 / PIN 验证后才能查看口令
- ⏱️ **扫码即添加**：兼容标准 `otpauth://` 二维码，支持 SHA1 / SHA256 / SHA512、6 / 8 位与自定义周期
- 📷 **换机不丢账号**：导出加密备份再导入，随时备份与迁移

> ⚠️ 通过 DevEco Studio 或 HAP 安装到真机时，必须开启手机「开发者模式」，否则应用无法运行。

<br/>

## 🗂️ 项目结构

```bash
$ open_authenticator/
├── AppScope/                       #  应用全局配置（bundleName / 版本 / 全局资源）
├── entry/                          #  entry 应用壳（模块名 entry）
│   └── src/main/ets/
│       ├── entryability/           #  入口 Ability
│       ├── components/             #  通用组件（免责声明、认证视图、数据无法读取出口）
│       ├── utils/                  #  设备能力封装（身份认证）
│       ├── common/                 #  全局常量
│       └── pages/                  #  首页
├── common/                         #  基础 HAR 共享库
│   ├── utils/                      #  编码、日志、偏好存储、扫码、JSON 读写
│   ├── totp/                       #  TOTP / HMAC 算法
│   └── ui/                          #  可复用自定义弹窗
├── features/                       #  业务 HAR 模块
│   ├── accounts/                   #  账号列表（页面 / 模型 / 组件）
│   └── settings/                   #  设置页（路由页面 / 模型 / 组件）
├── docs/                           #  项目文档
│   ├── 规范约定/                   #  设计规范、文案与术语约定、组件词汇
│   ├── 设计稿/                     #  页面视觉稿（HTML，共用 assets/mockup.css）
│   ├── 功能方案/                   #  功能实现方案
│   ├── 法律文本/                   #  用户协议、隐私声明
│   └── 开发文档/                   #  鸿蒙开发指南
├── scripts/                        #  测试辅助脚本（二维码生成）
├── Makefile                        #  工程命令（非 IDE 环境推荐）
├── hvigor/                         #  hvigor 构建配置（modelVersion / 构建参数）
├── hvigorfile.ts                   #  hvigor 构建入口脚本
├── build-profile.json5             #  产品、模块、签名配置
├── oh-package.json5                #  应用三方依赖
├── code-linter.json5               #  代码检查规则
├── LICENSE                         #  Apache-2.0 许可证
└── README.md
```

<br/>

## 🚀 快速开始

- **帮助命令**

```bash
$ make help
Usage:  make [command] [options]

Available Commands:
   init           检查工具链并安装依赖
   build          构建 HAP 包（默认 debug）
   release        构建 Release HAP 包
   run            编译并安装运行到设备
   install        只安装已构建 HAP（跳过编译）
   uninstall      卸载应用
   sign           生成调试签名
   devices        查看已连接设备
   logs           实时查看应用日志
   lint           ArkTS 代码检查
   genqr          生成测试二维码（终端打印 + PNG）
   clean          清理构建产物
   cleans         深度清理（含依赖与缓存）
   help           查看帮助

For more to see https://github.com/hollson
```

- **DevEco Studio 运行（推荐）**

```bash
$ git clone https://github.com/hollson/open_authenticator.git
```

用 DevEco Studio 打开项目 → 完成 [自动签名](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides-V5/ide-signing-V5) → `Shift + F10` 构建运行。

- **非 IDE 环境（VS Code + Command Line Tools）**

```bash
$ make init        # 检查工具链、ohpm install
$ make devices     # 确认已连接设备
$ make sign        # 首次运行生成调试签名
$ make run         # 编译 + 安装 + 启动
```

手机需开启「开发者模式」与「USB 调试」，并完成调试签名后才能安装运行。

- **从已编译 HAP 安装**：从 [Release](https://github.com/hollson/open_authenticator/releases) 下载 HAP 包，使用 [Auto-Installer](https://github.com/likuai2010/auto-installer.git) 安装。
- **生成测试二维码**：`make genqr`，终端直接打印白底黑块二维码（可用手机扫码），同时保存 PNG。

<br/>

## 📋 测试验证
```bash
$ make genqr
🔳 生成 otpauth 测试二维码...
[test-01]
  URL   : otpauth://totp/Test%3Atest-01?secret=JBSWY3DPEHPK3PXP&issuer=Test&algorithm=SHA1&digits=6&period=30
  密钥  : JBSWY3DPEHPK3PXP
  参数  : SHA1 / 6 位 / 30 秒
  二维码: /Users/sybs/gitee/open_authenticator/scripts/qrcodes/test-01.png
  当前码: 105078（13s 后刷新，App 应对照一致）/                                           
                                                 
    █▀▀▀▀▀█  █▄█▀▀▄▄█▀█ ▄▄▄█▄▀▀█  █▀  █▀▀▀▀▀█    
    █ ███ █  ▄▀▄▀█▄▄▀▄██▄▄▀▀▀ █▄█▀▀▄█ █ ███ █    
    █ ▀▀▀ █ ▄ █    ▄▄ ██ ▄▄  ██▄███▄  █ ▀▀▀ █    
    ▀▀▀▀▀▀▀ ▀▄█▄█ █ █▄█▄▀▄█▄▀ ▀ █▄█ █ ▀▀▀▀▀▀▀    
    ▀▄ █▄█▀ ▀▄█ ▄▀▀▄█▄▄ ▄█▀▀▄█  ▄▄▀  █▄▀  ▄▄▄    
    ▀ ██▀█▀ ▄▀█▀▄ ▀▀▄ ▀█▀▄█▄ ▄ ▄▄  ▀█ ▀█▀ ▄█▄    
    █▄█▀█ ▀███▄▀▄▀  ▄ ▄  ▄▄  ▄▄ ▀███ ▀▀  ▀ █▀    
     ███ ▀▀▀▄ ▀▀   ▀▄█▀▄▀▄ ▀ ▄▀ ▀█▄▄█▀▀▄ ▄ ██    
     ▀   ▀▀▄██▄▄  ▀▀█  █ ▀▀▄█ ▄ ▄▀▄▄ ▀▄█ ▄ ▀▄         
     ▀ ▄  ▀█▄▀ ▄█▄▀█▀ ▄█▀ █▄ ▄▀▀█   ▄▀▄█ ▄▄▄▄    
    ▀  █▄█▀ ▀▀▄█▀█▀▄█▄███▄█▄▄▀▄▄ ██▄ ██▀▄▀▀▄█    
    ▀ ▀▀▀ ▀▀██▀▄█ ▀▀▀ █▀▀█  ▄█▀ ▀▄▄ █▀▀▀██▀▄█    
    █▀▀▀▀▀█ ▄▄ ██▄ ▀██ █ ▄▄▄▄█▄▄▄ ▀▄█ ▀ █ ▄▄     
    █ ███ █ ▄█▄ ██ █▀▄ ▀█▄▀██▀█▄▀█  █▀███▀▄█▀    
    █ ▀▀▀ █  ▀▀ ▀█▀ ▄█▀▄ ██▀ ▄▀ ▀█  ▄▄ ▄▀▀ █▀    
    ▀▀▀▀▀▀▀ ▀▀ ▀     ▀▀▀▀ ▀ ▀  ▀ ▀  ▀▀▀ ▀▀ ▀     
                                                 
                                                 
二维码已输出到：/Users/sybs/gitee/open_authenticator/scripts/qrcodes
提示：直接扫上方终端二维码，或把 PNG 显示在电脑屏幕上，用真机「扫描添加」扫码即可。
```

<br/>

## 📄 许可证

源码以 [Apache-2.0 License](LICENSE) 发布。

### 第三方图标

账号列表中的品牌标识来源于开源图标集，统一归一化为 96×96 透明底 PNG：

- [simple-icons](https://simpleicons.org)（CC0 1.0）
- [Font Awesome Free](https://fontawesome.com)（CC BY 4.0），部分品牌图标版权归各商标方所有，仅用于服务方识别

暂未收录的服务以「品牌色块 + 首字母」兜底头像展示。
