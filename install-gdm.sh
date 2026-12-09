#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail

color_scheme=""
while (( $# )); do
  case "$1" in
    --color-scheme)
      if [[ $# -lt 2 ]]; then
        printf '--color-scheme 缺少取值。\n' >&2
        exit 1
      fi
      color_scheme="$2"
      shift 2
      ;;
    --color-scheme=*)
      color_scheme="${1#*=}"
      shift
      ;;
    *)
      printf '未知参数：%s\n' "$1" >&2
      exit 1
      ;;
  esac
done

# 未指定时沿用上次安装的模式，避免重装后登录界面被重置为浅色。
state_file="${DESTDIR:-}/var/lib/cream-chocolate/color-scheme"
if [[ -z "$color_scheme" && -r "$state_file" ]]; then
  IFS= read -r color_scheme < "$state_file" || true
fi
color_scheme="${color_scheme:-default}"

case "$color_scheme" in
  default|prefer-dark|prefer-light) ;;
  *)
    printf '无效的颜色模式：%s（可选 default、prefer-dark、prefer-light）\n' "$color_scheme" >&2
    exit 1
    ;;
esac

if [[ -z "${DESTDIR:-}" && "$EUID" -ne 0 ]]; then
  printf '安装 GDM 登录主题需要管理员权限。\n' >&2
  exit 1
fi

project_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
light_dir="$project_dir/themes/Cream-Chocolate/gnome-shell"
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
for theme_dir in "$light_dir" "$dark_dir"; do
  if [[ ! -f "$theme_dir/gnome-shell.css" || ! -f "$theme_dir/gdm.css" ]]; then
    printf '未找到生成的主题样式，请先运行 ./build.sh。\n' >&2
    exit 1
  fi
done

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
rm -f -- "$overlay_dir/gnome-shell.css"
staged_light="$(mktemp "$overlay_dir/.gnome-shell-light.css.XXXXXX")"
staged_dark="$(mktemp "$overlay_dir/.gnome-shell-dark.css.XXXXXX")"
trap 'rm -f -- "$staged_light" "$staged_dark"' EXIT

# 使用当前发行版的亮色/深色样式作为基础，保留尺寸和布局规则。
extract_shell_css /org/gnome/shell/theme/gnome-shell-light.css "$staged_light"
printf '\n' >> "$staged_light"
cat "$light_dir/gnome-shell.css" "$light_dir/gdm.css" >> "$staged_light"
chmod 644 "$staged_light"
mv -fT "$staged_light" "$overlay_dir/gnome-shell-light.css"

extract_shell_css /org/gnome/shell/theme/gnome-shell-dark.css "$staged_dark"
printf '\n' >> "$staged_dark"
cat "$dark_dir/gnome-shell.css" "$dark_dir/gdm.css" >> "$staged_dark"
chmod 644 "$staged_dark"
mv -fT "$staged_dark" "$overlay_dir/gnome-shell-dark.css"
trap - EXIT

install -Dm644 "$project_dir/session/cream-chocolate-gdm.conf" "$drop_in_dir/cream-chocolate.conf"

# 登录界面的明暗选择由 GDM 自己的 dconf 决定。这里保存最近一次桌面的选择，
# 由 GDM 启动脚本在登录界面出现时读取并应用。
install -d -m755 "$state_dir"
printf '%s\n' "$color_scheme" > "$state_dir/color-scheme"
chmod 644 "$state_dir/color-scheme"
if [[ -z "${DESTDIR:-}" ]]; then
  state_owner="${SUDO_USER:-}"
  if [[ -n "$state_owner" && "$state_owner" != root ]]; then
    state_group="$(id -gn "$state_owner" 2>/dev/null || true)"
    if [[ -n "$state_group" ]]; then
      chown "$state_owner:$state_group" "$state_dir" "$state_dir/color-scheme"
    fi
  else
    printf '提示：未检测到 sudo 用户，登录界面只会使用本次安装时的明暗模式。\n' >&2
  fi
fi

install -Dm755 "$project_dir/session/gdm-color-scheme.sh" "$overlay_dir/set-color-scheme.sh"
for autostart_dir in \
  "${DESTDIR:-}/usr/share/gdm/autostart/LoginWindow" \
  "${DESTDIR:-}/usr/share/gdm/greeter/autostart"; do
  install -Dm644 "$project_dir/session/gdm-color-scheme.desktop" \
    "$autostart_dir/cream-chocolate-color-scheme.desktop"
done

printf '已安装 GDM 登录主题（浅色与深色）；注销或重启后，登录界面会跟随最近一次桌面的明暗设置。\n'
