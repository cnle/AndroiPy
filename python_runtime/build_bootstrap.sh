#!/usr/bin/env bash
# 构建 AndroiPy 内置的 Termux 风格 Python 环境（usr/ tar 包）。
# 真实流程：基于 termux-packages 交叉编译 python3.11 + pip + clang + git + bash，
# 打包为 usr.tar 放入 assets/python_bootstrap/，由 App 首启解压。
#
# 简化占位：此处仅说明步骤，实际 CI 中使用 termux/termux-docker 或 proot-distro 生成。
set -euo pipefail

OUT_DIR="assets/python_bootstrap"
mkdir -p "$OUT_DIR"

echo ">>> 此脚本在 CI 中由 termux-packages 构建 python 环境"
echo ">>> 产物：assets/python_bootstrap/usr.tar"
echo ">>> 包含：python3.11, pip, clang, git, bash, 预置常用库"

# 示例（示意，需在 termux 环境内执行）：
# pkg install -y python clang git
# tar -cf "$OUT_DIR/usr.tar" -C /data/data/com.termux/files/usr .

echo "done (placeholder)"
