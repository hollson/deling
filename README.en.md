<div align="center">
  <img src=".github/assets/logo.png" width="108" alt="Deling Authenticator">
  <h3>Deling Authenticator</h3>
  <a href="https://www.harmonyos.com/"><img src="https://img.shields.io/badge/HarmonyOS-6.0%2B-0A59F7?style=flat-square" alt="HarmonyOS"></a>
  <a href="https://developer.huawei.com/consumer/cn/doc/harmonyos-references/"><img src="https://img.shields.io/badge/API-20-0A59F7?style=flat-square" alt="HarmonyOS API"></a>
  <a href="https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/arkts-get-started"><img src="https://img.shields.io/badge/ArkTS-Stage%20Model-3178C6?style=flat-square" alt="ArkTS"></a>
  <a href="https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/hvigor"><img src="https://img.shields.io/badge/hvigor-6.26.22-3178C6?style=flat-square" alt="hvigor"></a>
  <a href="#-tech-stack"><img src="https://img.shields.io/badge/Device-Phone-brightgreen?style=flat-square" alt="Device"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-Apache%202.0-lightgreen?style=flat-square" alt="License"></a>
  <p><b>Open source · Free · Secure 2FA authenticator</b></p>
 <a href="README.md">中文</a> | <a href="README.en.md">English</a>
<br/>
</div>

<br/>

## 📖 Overview

Deling Authenticator (Chinese name **得令验证器**) is an open-source 2FA authenticator, currently built natively for HarmonyOS in ArkTS. It manages two-step verification codes for websites and apps: add an account by scanning a QR code or pasting a secret, then open the app to read its code. Secrets stay on the device only, with no sign-up and no network access, and the code is released in full under Apache-2.0. Only the HarmonyOS version is available today; the core algorithm layer is platform-independent.

<br/>

## 📱 Preview

![Deling Authenticator interface preview](.github/assets/preview-en.webp)

<sub>_From left to right: account list, account details, and add account. The interface follows the system language, supporting English and Simplified Chinese._</sub>

<br/>

## ✨ Features

- 🪶 **Clean interface**: clean, uncluttered layout with no redundant information, simple and intuitive to operate.

- 🔒 **Local storage**: accounts and secrets stay on the device only, with no sign-up, no upload, no cloud sync.

- 📴 **Works offline**: codes are computed locally and remain available with no network or in airplane mode.

- 🛡️ **Verified on launch**: fingerprint, face, or lock-screen password is required to enter, adding another layer over your secrets.

- ⌨️ **Easy to add**: scan a QR code, enter a secret manually, or paste a link, with support for common code parameters.

- 💾 **Backup and migrate**: an encrypted backup restores on a new device, and stays unreadable without its passphrase.

- 👁️ **Display controls**: hide list codes, preview the next code, block screenshots and screen recording, with only 2 system permissions.

<br/>

## 🚀 Quick Start

### DevEco Studio

The official IDE, bundling the SDK, an emulator, and a signing wizard, with no extra command-line setup.

```bash
$ git clone https://github.com/hollson/deling.git
```

Open the project in DevEco Studio → complete [automatic signing](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides-V5/ide-signing-V5) → run with `Shift + F10`.

### Command Line

Built for developers who prefer editors such as VS Code: building, signing, installing, and launching all happen in the terminal, with no IDE window. It relies on `hvigorw`, `ohpm`, `hdc`, and the signing tool shipped with DevEco Studio or the Command Line Tools; `make` locates the toolchain automatically.

```bash
$ make init      # check the toolchain and install dependencies
$ make devices   # confirm the device is connected
$ make key       # generate the key and CSR; first run only, exchange them at AGC
$ make run       # build + sign + install + launch
```

The certificate and Profile are issued in AGC; follow the [Huawei signing guide](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/ide-signing). Afterwards `make run` is all it takes, and `make help` lists every command (build, signing, lint, logs, clean).

### Install the HAP

A HAP is the HarmonyOS app package, the counterpart of an APK on Android. If you would rather not build it yourself, download the `.hap` from [Releases](https://github.com/hollson/deling/releases) and push it to a device with [Auto-Installer](https://github.com/likuai2010/auto-installer.git).

> To install on a real device through DevEco or a HAP installer, enable Developer mode and USB debugging first.

### Feature Test

With no real accounts at hand, generate a batch of `otpauth://` test data with the script, then add one account through each of the three paths — QR scan, pasted link, and manual secret entry — to verify account entry and code generation.

```bash
$ make genqr
```

The output lands in `scripts/qrcodes/`:

- `*.png`: one QR code per case; scan any of them to add an account.
- `accounts.csv`: the list, with issuer, account, parameters, secret, and otpauth link; copy a link to paste-import, or enter its secret manually.

To print character QR codes in the terminal as well, run `make genqr ARGS=--terminal`.

<br/>

## 🧱 Tech Stack

| Item                 | Details                                                                                                |
| -------------------- | ------------------------------------------------------------------------------------------------------ |
| Platform             | HarmonyOS (current)                                                                                    |
| Language / framework | ArkTS · Stage model                                                                                    |
| Minimum OS           | HarmonyOS 6.0.0 (API 20)                                                                               |
| Build                | hvigor + Makefile                                                                                      |
| Modules              | `entry` + 5 HARs: `common/utils`, `common/totp`, `common/ui`, `features/accounts`, `features/settings` |
| Backup encryption    | PBKDF2-SHA256 key derivation + AES-256-GCM                                                             |
| OTP algorithm        | TOTP (RFC 6238), HMAC-SHA1 / 256 / 512                                                                 |
| Permissions          | `ohos.permission.ACCESS_BIOMETRIC`, `ohos.permission.PRIVACY_WINDOW`                                   |

<br/>

## 📁 Project Structure

`entry` holds only the app entry and home screen, reusable capabilities are extracted into HARs under `common`, and business features live under `features`; none of the three depends on another's business details, so each can be reworked or reused on its own.

```bash
$ deling/
├── AppScope/                  # global config: bundleName, version, app icon
├── entry/                     # app shell: entry ability, home screen, global components
├── common/
│   ├── totp/                  # TOTP / HMAC algorithms
│   ├── utils/                 # encoding, logging, preferences, scanning, local encrypted storage
│   └── ui/                    # reusable components and custom dialogs
├── features/
│   ├── accounts/              # account list, details, entry form
│   └── settings/              # settings, import/export, agreements, about
├── scripts/                   # helper scripts: QR generation, command-line signing
├── Makefile                   # command-line build entry
└── code-linter.json5          # code inspection rules
```

<br/>

## 💬 Feedback

Found a problem or have a suggestion? Feel free to [open an issue](https://github.com/hollson/deling/issues). If this project helps you, a **Star** is welcome.

<br/>

## 📄 License

Released under the [Apache-2.0 License](LICENSE). Attribution and licenses for third-party assets such as account brand icons are listed in [Third-Party Notices](THIRD-PARTY-NOTICES.md).
