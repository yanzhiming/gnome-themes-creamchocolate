#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
set -euo pipefail

if [[ -z "${DESTDIR:-}" && "$EUID" -ne 0 ]]; then
  printf '安装 GDM 登录主题需要管理员权限。\n' >&2
  exit 1
fi

project_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
theme_dir="$project_dir/themes/Cream-Chocolate/gnome-shell"
shell_resource=/usr/share/gnome-shell/gnome-shell-theme.gresource
overlay_dir="${DESTDIR:-}/usr/local/share/cream-chocolate/gdm"
drop_in_dir="${DESTDIR:-}/etc/systemd/user/org.gnome.Shell@gdm.service.d"

install -d -m755 "$overlay_dir"
staged_css="$(mktemp "$overlay_dir/.gnome-shell.css.XXXXXX")"
trap 'unlink "$staged_css"' EXIT

# 使用当前发行版的亮色样式作为基础，保留尺寸和布局规则。
gresource extract "$shell_resource" /org/gnome/shell/theme/gnome-shell-light.css > "$staged_css"
printf '\n' >> "$staged_css"
cat "$theme_dir/gnome-shell.css" "$theme_dir/gdm.css" >> "$staged_css"
chmod 644 "$staged_css"
mv -fT "$staged_css" "$overlay_dir/gnome-shell.css"
trap - EXIT

install -Dm644 "$project_dir/session/cream-chocolate-gdm.conf" "$drop_in_dir/cream-chocolate.conf"
printf '已安装亮色登录主题，下次启动 GDM 登录界面时加载。\n'
