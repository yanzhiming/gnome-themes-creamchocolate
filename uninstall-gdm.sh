#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail

if [[ -z "${DESTDIR:-}" && "$EUID" -ne 0 ]]; then
  printf '卸载 GDM 登录主题需要管理员权限。\n' >&2
  exit 1
fi

overlay_dir="${DESTDIR:-}/usr/local/share/cream-chocolate/gdm"
drop_in="${DESTDIR:-}/etc/systemd/user/org.gnome.Shell@gdm.service.d/cream-chocolate.conf"
state_dir="${DESTDIR:-}/var/lib/cream-chocolate"

rm -f -- "$drop_in"
rm -rf -- "$overlay_dir"
rm -f -- "${DESTDIR:-}/usr/share/gdm/autostart/LoginWindow/cream-chocolate-color-scheme.desktop"
rm -f -- "${DESTDIR:-}/usr/share/gdm/greeter/autostart/cream-chocolate-color-scheme.desktop"
rmdir --ignore-fail-on-non-empty "${DESTDIR:-}/usr/share/gdm/greeter/autostart" 2>/dev/null || true

rm -f -- "$state_dir/color-scheme"
rmdir --ignore-fail-on-non-empty "$state_dir" 2>/dev/null || true

rmdir --ignore-fail-on-non-empty "${overlay_dir%/*}" 2>/dev/null || true
rmdir --ignore-fail-on-non-empty "${drop_in%/*}" 2>/dev/null || true

printf '已卸载 GDM 登录主题，下次打开登录界面时恢复系统样式。\n'
