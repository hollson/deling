.SILENT:
SHELL := /bin/bash
all: help

# ======================================================================================================
# 鸿蒙（HarmonyOS / ArkTS）工程管理命令 —— 非 IDE 环境推荐
# 工具来源：DevEco Studio 自带，或单独下载 Command Line Tools（内置 SDK / Node / hvigorw / ohpm / hdc）
# 可覆盖变量：make run MODULE=entry@default BUILD_MODE=debug DEVICE=<设备名或序列号>
# ======================================================================================================

DEVECO_STUDIO ?= /Applications/DevEco-Studio.app/Contents
CLI_TOOLS ?= $(HOME)/command-line-tools/command-line-tools

# 自动探测工具链目录（DevEco Studio 优先，其次 Command Line Tools）
ifeq ($(wildcard $(DEVECO_STUDIO)/sdk),)
  ifneq ($(wildcard $(CLI_TOOLS)/sdk),)
    TOOLS_HOME := $(CLI_TOOLS)
  else
    TOOLS_HOME :=
  endif
else
  TOOLS_HOME := $(DEVECO_STUDIO)
endif

ifneq ($(TOOLS_HOME),)
  DEVECO_SDK_HOME := $(TOOLS_HOME)/sdk
  HDC := $(DEVECO_SDK_HOME)/default/openharmony/toolchains/hdc
  ifneq ($(wildcard $(TOOLS_HOME)/tools),)
    # DevEco Studio 安装布局
    DEV_PATH := $(TOOLS_HOME)/tools/node/bin:$(TOOLS_HOME)/tools/ohpm/bin:$(TOOLS_HOME)/tools/hvigor/bin:$(DEVECO_SDK_HOME)/default/openharmony/toolchains
    HVIGORW := $(TOOLS_HOME)/tools/hvigor/bin/hvigorw
    OHPM := $(TOOLS_HOME)/tools/ohpm/bin/ohpm
    DEVECOCLI := $(TOOLS_HOME)/tools/node/bin/devecocli
  else
    # Command Line Tools 安装布局
    DEV_PATH := $(TOOLS_HOME)/node/bin:$(TOOLS_HOME)/bin:$(DEVECO_SDK_HOME)/default/openharmony/toolchains
    HVIGORW := $(TOOLS_HOME)/bin/hvigorw
    OHPM := $(TOOLS_HOME)/bin/ohpm
    DEVECOCLI := devecocli
  endif
endif

ENV := DEVECO_SDK_HOME="$(DEVECO_SDK_HOME)" PATH="$(DEV_PATH):$$PATH"

MODULE ?= entry@default
PRODUCT ?= default
BUILD_MODE ?= debug
BUNDLE ?= com.deling.authenticator
ABILITY ?= EntryAbility
DEVICE ?=
DEVICE_OPT := $(if $(DEVICE),-t $(DEVICE),)
ARGS ?=
PASS ?=

SIGNED_HAP ?= dist/entry-default-signed.hap

.PHONY: check_env
check_env:
	@if [ -z "$(TOOLS_HOME)" ]; then \
		echo "❌ 未找到 DevEco Studio 或 Command Line Tools，请安装后设置 DEVECO_STUDIO / CLI_TOOLS"; \
		exit 1; \
	fi


#HELP init@检查工具链并安装依赖
.PHONY: init
init: check_env
	@echo "🌌 检查鸿蒙工具链..."
	@echo "   SDK: $(DEVECO_SDK_HOME)"
	@$(ENV) $(HVIGORW) --version
	@$(ENV) $(OHPM) --version
	@$(ENV) $(OHPM) install


#HELP build@构建 HAP 包（未签名，默认 debug）
.PHONY: build
build: check_env
	@echo "📦 构建 $(BUILD_MODE) HAP（module=$(MODULE), product=$(PRODUCT)）..."
	@$(ENV) $(HVIGORW) --no-daemon --mode module \
		-p module=$(MODULE) -p product=$(PRODUCT) -p buildMode=$(BUILD_MODE) \
		assembleHap --analyze=normal --parallel --incremental
	@echo "✅ 构建完成：entry/build/default/outputs/default/entry-default-unsigned.hap（未签名，用 make sign 签）"

#HELP release@构建 Release HAP 包
.PHONY: release
release:
	$(MAKE) build BUILD_MODE=release

#HELP run@编译 + 签名 + 安装 + 启动（纯命令行）
.PHONY: run
run: check_env
	@$(MAKE) --no-print-directory build
	@$(MAKE) --no-print-directory install
	@echo "🚀 启动 $(BUNDLE) ..."
	@$(ENV) $(HDC) $(DEVICE_OPT) shell aa start -a $(ABILITY) -b $(BUNDLE)

#HELP install@签名并安装已构建 HAP（跳过编译）
.PHONY: install
install: check_env
	@echo "🔏 命令行签名（材料见 .sign/）..."
	@bash scripts/sign.sh sign
	@echo "📲 安装 $(SIGNED_HAP) ..."
	@log=$$(mktemp); set -o pipefail; $(ENV) $(HDC) $(DEVICE_OPT) install -r $(SIGNED_HAP) 2>&1 | tee $$log; rc=$$?; \
	if grep -q 9568332 $$log; then \
		echo "⚠️  设备上已有签名不一致的同包名应用，先执行 make uninstall 再重装"; \
	elif [ $$rc -ne 0 ]; then exit $$rc; fi; rm -f $$log

#HELP uninstall@卸载应用
.PHONY: uninstall
uninstall: check_env
	@echo "🗑️  卸载 $(BUNDLE)..."
	@$(ENV) $(HDC) $(DEVICE_OPT) uninstall -n $(BUNDLE)

#HELP key@生成签名密钥与 CSR（上传 AGC 换证书，仅首次）
.PHONY: key
key:
	@SIGN_PASS="$(PASS)" bash scripts/sign.sh key $(ARGS)

#HELP sign@命令行签名已构建 HAP（不依赖 IDE）
.PHONY: sign
sign:
	@bash scripts/sign.sh sign $(ARGS)

#HELP devices@查看已连接设备
.PHONY: devices
devices: check_env
	@$(ENV) $(HDC) list targets

#HELP logs@实时查看应用日志
.PHONY: logs
logs: check_env
	@echo "📜 实时日志（Ctrl+C 退出）..."
	@$(ENV) $(HDC) $(DEVICE_OPT) shell hilog

#HELP lint@ArkTS 代码检查
.PHONY: lint
lint: check_env
	@echo "🔍 运行 DevEco Code Linter..."
	@$(ENV) $(DEVECOCLI) check lint

#HELP genqr@生成测试二维码（PNG + accounts.csv）
.PHONY: genqr
genqr:
	@echo "🔳 生成 otpauth 测试二维码..."
	@python3 scripts/generate_qrcode.py $(ARGS)

#HELP clean@清理构建产物
.PHONY: clean
clean: check_env
	@echo "🧹 清理构建产物..."
	@$(ENV) $(HVIGORW) --no-daemon clean
	@echo "✅ 清理完成"

#HELP cleans@深度清理（含依赖与缓存）
.PHONY: cleans
cleans: clean
	@echo "🧹 深度清理依赖与缓存..."
	@find . -type d \( -name oh_modules -o -name node_modules -o -name build -o -name .hvigor -o -name .cache -o -name .preview \) \
		-not -path "./.git/*" -prune -exec rm -rf {} + 2>/dev/null || true
	@echo "✅ 深度清理完成"

#HELP help@查看帮助
.PHONY: help
help:
	@echo "Usage:  make [command] [options]"
	@echo
	@echo "Available Commands:"
	@sed -n "s/^#HELP//p" $(firstword $(MAKEFILE_LIST)) | awk -F'@' '{ printf "  \033[1;31m%-16s\033[0m%s\n", $$1, $$2 }'
	@echo
	@echo "For more to see https://github.com/hollson"
	@echo
