#!/usr/bin/env bash
#
# 把 xcodebuild 产出的 .app 打成未签名 IPA（Payload/ + zip）。
#
# 用法：
#   ./scripts/pack-ipa.sh [APP_PATH] [OUTPUT_IPA]
#
# 默认值：
#   APP_PATH   = build/Build/Products/Release-iphoneos/2048.app
#   OUTPUT_IPA = 2048-unsigned.ipa
#
set -euo pipefail

APP_PATH="${1:-build/Build/Products/Release-iphoneos/2048.app}"
OUTPUT_NAME="${2:-2048-unsigned.ipa}"

if [ ! -d "$APP_PATH" ]; then
  echo "错误：找不到 .app 目录 => $APP_PATH" >&2
  exit 1
fi

WORK_DIR="$(mktemp -d)"
cleanup() {
  rm -rf "$WORK_DIR"
}
trap cleanup EXIT

mkdir -p "$WORK_DIR/Payload"
# 用 -R 保留 symlink / 权限位 / 目录结构
cp -R "$APP_PATH" "$WORK_DIR/Payload/"

APP_BUNDLE="$WORK_DIR/Payload/$(basename "$APP_PATH")"

# 未签名 IPA 不应带这些残留物，否则侧载工具有时会报签名冲突
rm -rf "$APP_BUNDLE/_CodeSignature"
rm -f "$APP_BUNDLE/embedded.mobileprovision"

# 输出路径统一成绝对路径，避免 cd 之后写错位置
case "$OUTPUT_NAME" in
  /*) OUTPUT_PATH="$OUTPUT_NAME" ;;
  *)  OUTPUT_PATH="$(pwd)/$OUTPUT_NAME" ;;
esac
rm -f "$OUTPUT_PATH"

# 必须在 Payload 的父目录里压缩，才能得到 Payload/xxx.app 这样的结构
( cd "$WORK_DIR" && zip -qry "$OUTPUT_PATH" Payload )

echo "已生成 IPA: $OUTPUT_PATH"
echo "大小: $(du -h "$OUTPUT_PATH" | cut -f1)"
echo "Payload 结构校验："
unzip -l "$OUTPUT_PATH" | sed -n '1,6p'
