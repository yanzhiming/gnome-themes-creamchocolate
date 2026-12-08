#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
THEME_DIR="$DATA_DIR/themes"

for theme in Cream-Chocolate Cream-Chocolate-Dark; do
  for stylesheet in "$PROJECT_DIR/themes/$theme"/{gnome-shell,gtk-3.0,gtk-4.0}/*.css; do
    relative_path="${stylesheet#"$PROJECT_DIR/themes/"}"
    install -Dm644 "$stylesheet" "$THEME_DIR/$relative_path"
  done
  printf '已安装 %s → %s\n' "$theme" "$THEME_DIR/$theme"
done

install -Dm644 "$PROJECT_DIR/session/theme-mode.mjs" "$CONFIG_DIR/cream-chocolate/theme-mode.mjs"
install -Dm644 "$PROJECT_DIR/session/cream-chocolate.service" "$CONFIG_DIR/systemd/user/cream-chocolate.service"

printf '\n在 GNOME 优化中选择 Shell 和 GTK 主题，跟随系统的启用方式见 README。\n'
