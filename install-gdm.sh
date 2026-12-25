#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail

if (( $# )); then
  printf '未知参数：%s\n' "$1" >&2
  exit 1
fi

if [[ -z "${DESTDIR:-}" && "$EUID" -ne 0 ]]; then
  printf '安装 GDM 登录主题需要管理员权限。\n' >&2
  exit 1
fi

project_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
dark_dir="$project_dir/themes/Cream-Chocolate-Dark/gnome-shell"
shell_resource=/usr/share/gnome-shell/gnome-shell-theme.gresource
overlay_dir="${DESTDIR:-}/usr/local/share/cream-chocolate/gdm"
drop_in_dir="${DESTDIR:-}/etc/systemd/user/org.gnome.Shell@gdm.service.d"
state_dir="${DESTDIR:-}/var/lib/cream-chocolate"

if ! command -v gresource >/dev/null 2>&1 &&
   ! python3 -c 'import gi' >/dev/null 2>&1; then
  printf '需要 gresource（glib2 工具）或 python3-gi 来读取 GNOME Shell 资源。\n' >&2
  exit 1
fi
if [[ ! -f "$shell_resource" ]]; then
  printf '未找到 %s。\n' "$shell_resource" >&2
  exit 1
fi
if [[ ! -f "$dark_dir/gnome-shell.css" || ! -f "$dark_dir/gdm.css" ]]; then
  printf '未找到生成的主题样式，请先运行 ./build.sh。\n' >&2
  exit 1
fi

extract_shell_css() {
  local path="$1"
  local dest="$2"
  if command -v gresource >/dev/null 2>&1; then
    gresource extract "$shell_resource" "$path" > "$dest"
  else
    python3 - "$shell_resource" "$path" "$dest" <<'PY'
import sys
from gi.repository import Gio

resource = Gio.Resource.load(sys.argv[1])
data = resource.lookup_data(sys.argv[2], Gio.ResourceLookupFlags.NONE)
with open(sys.argv[3], 'wb') as output:
    output.write(data.get_data())
PY
  fi
}

install -d -m755 "$overlay_dir"
# 登录界面固定深色，旧版本装过的浅色样式不再需要。
rm -f -- "$overlay_dir/gnome-shell-light.css" "$overlay_dir/gnome-shell.css"
staged_dark="$(mktemp "$overlay_dir/.gnome-shell-dark.css.XXXXXX")"
trap 'rm -f -- "$staged_dark"' EXIT

# 使用当前发行版的深色样式作为基础，保留尺寸和布局规则。
extract_shell_css /org/gnome/shell/theme/gnome-shell-dark.css "$staged_dark"
printf '\n' >> "$staged_dark"
cat "$dark_dir/gnome-shell.css" "$dark_dir/gdm.css" >> "$staged_dark"
chmod 644 "$staged_dark"
mv -fT "$staged_dark" "$overlay_dir/gnome-shell-dark.css"
trap - EXIT

install -Dm644 "$project_dir/session/cream-chocolate-gdm.conf" "$drop_in_dir/cream-chocolate.conf"

# 明暗状态文件不再使用，清掉旧版本留下的。
rm -f -- "$state_dir/color-scheme"
rmdir --ignore-fail-on-non-empty "$state_dir" 2>/dev/null || true

install -Dm755 "$project_dir/session/gdm-color-scheme.sh" "$overlay_dir/set-color-scheme.sh"
for autostart_dir in \
  "${DESTDIR:-}/usr/share/gdm/autostart/LoginWindow" \
  "${DESTDIR:-}/usr/share/gdm/greeter/autostart"; do
  install -Dm644 "$project_dir/session/gdm-color-scheme.desktop" \
    "$autostart_dir/cream-chocolate-color-scheme.desktop"
done

printf '已安装 GDM 登录主题（固定深色）；注销或重启后生效。\n'
