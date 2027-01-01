#!/usr/bin/env bash
# 命令行签名工具：不依赖 DevEco Studio 图形界面，也不调用 devecocli。
#
#   scripts/sign.sh key    生成 .sign/deling.p12 与 .sign/deling.csr（CSR 上传 AGC 换证书）
#   scripts/sign.sh sign   用 .sign/ 下的 p12 + cer + p7b 给未签名 HAP 签名，产物到 dist/
#
# 材料全部放在 .sign/（已被 .gitignore 忽略）：
#   deling.p12   私钥库，由 key 步骤生成
#   deling.csr   证书请求，上传 AGC 换取 deling.cer
#   deling.cer   AGC 签发的应用证书（证书链）
#   deling.p7b   AGC 签发的调试或发布 Profile
#   pass         密钥库口令，由 key 步骤生成（也可用环境变量 SIGN_PASS 覆盖）
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$ROOT"

SIGN_DIR=".sign"
KEY_ALIAS="${SIGN_KEY_ALIAS:-deling}"
SUBJECT="C=CN,O=Deling,OU=Dev,CN=Deling Authenticator"
SIGN_ALG="SHA256withECDSA"
KS="$SIGN_DIR/deling.p12"
CSR="$SIGN_DIR/deling.csr"
CER="$SIGN_DIR/deling.cer"
P7B="$SIGN_DIR/deling.p7b"
PASS_FILE="$SIGN_DIR/pass"
UNSIGNED="entry/build/default/outputs/default/entry-default-unsigned.hap"
SIGNED="dist/entry-default-signed.hap"

info() { echo "$1"; }
fail() { echo "❌ $1" >&2; exit 1; }

find_java() {
  if [ -n "${JAVA_HOME:-}" ] && [ -x "$JAVA_HOME/bin/java" ]; then
    echo "$JAVA_HOME/bin/java"; return
  fi
  local candidates=(
    "/Applications/DevEco-Studio.app/Contents/jbr/Contents/Home/bin/java"
    "$HOME/command-line-tools/command-line-tools/jbr/Contents/Home/bin/java"
  )
  local c
  for c in "${candidates[@]}"; do
    [ -x "$c" ] && { echo "$c"; return; }
  done
  command -v java >/dev/null 2>&1 && { command -v java; return; }
  fail "未找到 java，请安装 JDK 或 DevEco Studio / Command Line Tools"
}

find_jar() {
  local candidates=()
  [ -n "${DEVECO_SDK_HOME:-}" ] && candidates+=("$DEVECO_SDK_HOME/default/openharmony/toolchains/lib/hap-sign-tool.jar")
  candidates+=(
    "/Applications/DevEco-Studio.app/Contents/sdk/default/openharmony/toolchains/lib/hap-sign-tool.jar"
    "$HOME/command-line-tools/command-line-tools/sdk/default/openharmony/toolchains/lib/hap-sign-tool.jar"
  )
  local c
  for c in "${candidates[@]}"; do
    [ -f "$c" ] && { echo "$c"; return; }
  done
  fail "未找到 hap-sign-tool.jar，请安装 SDK 或设置 DEVECO_SDK_HOME"
}

read_pass() {
  if [ -n "${SIGN_PASS:-}" ]; then echo "$SIGN_PASS"; return; fi
  [ -f "$PASS_FILE" ] || fail "缺少口令文件 ${PASS_FILE}，先执行 make key"
  tr -d '\r\n' < "$PASS_FILE"
}

read_bundle() {
  sed -n 's/.*"bundleName"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' AppScope/app.json5 | head -1
}

read_api_version() {
  sed -n 's/.*"compatibleSdkVersion"[[:space:]]*:[[:space:]]*"[^"]*(\([0-9]*\))".*/\1/p' build-profile.json5 | head -1
}

cmd_key() {
  local java; java=$(find_java)
  local jar; jar=$(find_jar)
  mkdir -p "$SIGN_DIR"

  if [ -f "$KS" ] && [ "${1:-}" != "--force" ]; then
    info "ℹ️  $KS 已存在，跳过生成（重建请加 --force）"
  else
    local pass="${SIGN_PASS:-}"
    if [ -z "$pass" ]; then
      pass=$(LC_ALL=C dd if=/dev/urandom bs=32 count=1 2>/dev/null | od -An -tx1 | LC_ALL=C tr -d ' \n' | cut -c1-16)
    fi
    printf '%s' "$pass" > "$PASS_FILE"
    chmod 600 "$PASS_FILE"
    "$java" -jar "$jar" generate-keypair \
      -keyAlias "$KEY_ALIAS" -keyAlg ECC -keySize NIST-P-256 \
      -keystoreFile "$KS" -keyPwd "$pass" -keystorePwd "$pass" >/dev/null
    "$java" -jar "$jar" generate-csr \
      -keyAlias "$KEY_ALIAS" -subject "$SUBJECT" -signAlg "$SIGN_ALG" \
      -keystoreFile "$KS" -keyPwd "$pass" -keystorePwd "$pass" -outFile "$CSR" >/dev/null
    info "✅ 已生成 ${KS}、${CSR}，口令写入 ${PASS_FILE}（请自行留存，丢失无法找回）"
  fi

  info ""
  info "下一步（AGC 网页操作一次，长期有效）："
  info "  1. 证书管理 → 新建调试证书 → 上传 ${CSR} → 下载证书存为 ${CER}"
  info "  2. 设备管理 → 添加真机 UDID（hdc shell bm get -u）"
  info "  3. 应用（$(read_bundle)）→ HAP Provisioning → 新建调试 Profile，勾选证书与设备 → 下载存为 ${P7B}"
  info "  4. 回来执行 make sign 或 make run"
}

cmd_sign() {
  local input="${1:-$UNSIGNED}"
  local missing=()
  [ -f "$KS" ] || missing+=("$KS")
  [ -f "$CER" ] || missing+=("$CER")
  [ -f "$P7B" ] || missing+=("$P7B")
  [ -f "$PASS_FILE" ] || missing+=("$PASS_FILE")
  if [ ${#missing[@]} -gt 0 ]; then
    fail "签名材料不全：${missing[*]}；先执行 make key 并完成 AGC 出证"
  fi
  [ -f "$input" ] || fail "未找到待签名 HAP：${input}（先执行 make build）"

  local bundle; bundle=$(read_bundle)
  [ -n "$bundle" ] || fail "无法从 AppScope/app.json5 读取 bundleName"

  # Profile 里绑定的包名必须与 app.json5 一致，否则装包会被拒（SignHap 阶段也会直接报错）
  if ! LC_ALL=C grep -a -q "${bundle}" "$P7B"; then
    fail "Profile $P7B 里没有 ${bundle}，说明它是旧包名签发的；请到 AGC 按新包名重新申请调试 Profile"
  fi

  local java; java=$(find_java)
  local jar; jar=$(find_jar)
  local pass; pass=$(read_pass)
  local api; api=$(read_api_version)
  mkdir -p "$(dirname "$SIGNED")"

  "$java" -jar "$jar" sign-app -mode localSign -signAlg "$SIGN_ALG" \
    -keyAlias "$KEY_ALIAS" -keyPwd "$pass" -keystorePwd "$pass" \
    -keystoreFile "$KS" -appCertFile "$CER" -profileFile "$P7B" \
    -inFile "$input" -outFile "$SIGNED" -compatibleVersion "${api:-20}" >/dev/null

  info "✅ 签名完成：$SIGNED"
}

case "${1:-}" in
  key)  shift; cmd_key "$@" ;;
  sign) shift; cmd_sign "$@" ;;
  *)
    info "用法: scripts/sign.sh {key|sign} [--force | <unsigned.hap>]"
    exit 1
    ;;
esac
