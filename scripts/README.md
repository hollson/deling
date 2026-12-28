# scripts/ 测试辅助脚本

仅用于开发阶段本地测试，不参与鸿蒙应用编译打包。

## 二维码生成（`generate_qrcode.py`）

生成 otpauth:// 二维码，终端直接打印（白底黑块，可直接用手机扫码），同时保存 PNG 兜底；用真机走到「扫描添加」扫码即可。

### 依赖

```bash
pip3 install "qrcode[pil]"
```

### 用法

在项目根目录执行：

```bash
# 用默认测试账号生成（终端打印 + PNG）
python3 scripts/generate_qrcode.py

# 批量生成脚本内 ACCOUNTS 配置的全部账号
python3 scripts/generate_qrcode.py --batch

# 命令行覆盖参数（密钥 / 发行方 / 位数 / 周期 / 算法）
python3 scripts/generate_qrcode.py --secret JBSWY3DPEHPK3PXP --issuer Demo --digits 8 --period 60

# 只保存 PNG，不在终端打印
python3 scripts/generate_qrcode.py --no-terminal
```

也可通过 Makefile 调用：`make genqr` 或 `make genqr ARGS="--batch"`。

- 二维码图片输出到 `scripts/qrcodes/`（已在 .gitignore 中忽略）。
- 终端会同时打印 otpauth URL、当前 TOTP 校验码，扫码后和 App 出的码对照即可。
- 想新增测试账号，编辑脚本顶部的 `ACCOUNTS` 列表。

### 参数对应 App 解析字段

| URL 参数 | 含义 | 取值 |
|---|---|---|
| `secret` | Base32 密钥 | 如 `JBSWY3DPEHPK3PXP` |
| `issuer` | 发行方 / 账号名 | 如 `Test` |
| `algorithm` | 哈希算法 | `SHA1` / `SHA256` / `SHA512` |
| `digits` | 验证码位数 | `6` / `8` |
| `period` | 刷新周期（秒） | 如 `30` / `60` |
