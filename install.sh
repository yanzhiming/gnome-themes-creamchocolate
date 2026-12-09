#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
THEME_DIR="$DATA_DIR/themes"

for theme in Cream-Chocolate Cream-Chocolate-Dark; do
  install -Dm644 "$PROJECT_DIR/themes/$theme/index.theme" "$THEME_DIR/$theme/index.theme"
  for stylesheet in "$PROJECT_DIR/themes/$theme"/{gnome-shell,gtk-3.0,gtk-4.0}/*.css; do
    relative_path="${stylesheet#"$PROJECT_DIR/themes/"}"
    install -Dm644 "$stylesheet" "$THEME_DIR/$relative_path"
  done
  printf '已安装 %s → %s\n' "$theme" "$THEME_DIR/$theme"
done

# libadwaita 应用把 gtk-theme-name 固定为 Adwaita-empty，主题目录里的样式基本不生效，
# 只有 ~/.config/gtk-4.0/gtk.css 这条用户样式会被读取，所以必须写入这条导入。
# @import 必须位于文件最前面，追加到末尾会触发解析错误。
gtk4_user_css="$CONFIG_DIR/gtk-4.0/gtk.css"
adaptive_import="@import url(\"$THEME_DIR/Cream-Chocolate/gtk-4.0/adaptive.css\");"
install -d "${gtk4_user_css%/*}"
if [[ ! -f "$gtk4_user_css" ]]; then
  printf '%s\n' "$adaptive_import" > "$gtk4_user_css"
  printf '已写入 %s\n' "$gtk4_user_css"
elif ! grep -qF "$adaptive_import" "$gtk4_user_css"; then
  staged="$(mktemp)"
  printf '%s\n' "$adaptive_import" > "$staged"
  cat "$gtk4_user_css" >> "$staged"
  install -Dm644 "$staged" "$gtk4_user_css"
  rm -f "$staged"
  printf '已在 %s 顶部加入主题导入；原有的规则仍然生效。\n' "$gtk4_user_css"
fi

# Qt 默认不读 GTK 主题配色，需要 gtk3 平台主题插件桥接。
# 只有系统装了该插件时才写配置，避免在别的发行版上产生加载告警。
qt_gtk3_plugin=""
for candidate in \
  /usr/lib64/qt6/plugins/platformthemes/libqgtk3.so \
  /usr/lib/x86_64-linux-gnu/qt6/plugins/platformthemes/libqgtk3.so; do
  if [[ -f "$candidate" ]]; then
    qt_gtk3_plugin="$candidate"
    break
  fi
done
if [[ -n "$qt_gtk3_plugin" ]]; then
  install -Dm644 "$PROJECT_DIR/session/qt-theme.conf" "$CONFIG_DIR/environment.d/90-qt-theme.conf"
  printf '已写入 Qt 平台主题配置：注销重登后 Qt 应用会跟随 GTK 主题配色。\n'
else
  printf '未找到 Qt 6 的 gtk3 平台主题插件，跳过 Qt 配色配置。\n' >&2
fi

install -Dm644 "$PROJECT_DIR/session/theme-mode.mjs" "$CONFIG_DIR/cream-chocolate/theme-mode.mjs"
install -Dm644 "$PROJECT_DIR/session/cream-chocolate.service" "$CONFIG_DIR/systemd/user/cream-chocolate.service"

if systemctl --user daemon-reload && systemctl --user enable --now cream-chocolate.service; then
  printf '已启用 cream-chocolate.service：切换系统深浅色时会同步 Shell 与 GTK 主题。\n'
else
  printf '未能启用 cream-chocolate.service，请手动运行：systemctl --user enable --now cream-chocolate.service\n' >&2
fi

printf '\n在 GNOME 优化中把 Shell 和旧版应用程序主题设为 Cream-Chocolate（需启用 User Themes 扩展）。\n'
