#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail

UNINSTALL_GDM=1
while (( $# )); do
  case "$1" in
    --no-gdm) UNINSTALL_GDM=0 ;;
    -h|--help)
      printf '用法：./uninstall.sh [--no-gdm]\n\n  --no-gdm  不卸载 GDM 登录主题\n'
      exit 0
      ;;
    *)
      printf '未知参数：%s\n' "$1" >&2
      exit 1
      ;;
  esac
  shift
done

if [[ "$EUID" -eq 0 ]]; then
  printf '请不要用 sudo 运行 uninstall.sh；GDM 登录主题会在卸载过程中单独请求权限。\n' >&2
  exit 1
fi

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
THEME_DIR="$DATA_DIR/themes"
THEMES=(Cream-Chocolate Cream-Chocolate-Dark)

if command -v systemctl >/dev/null 2>&1; then
  systemctl --user disable --now cream-chocolate.service >/dev/null 2>&1 || true
fi

rm -f -- "$CONFIG_DIR/systemd/user/cream-chocolate.service"
rm -f -- "$CONFIG_DIR/cream-chocolate/theme-mode.mjs"
rmdir --ignore-fail-on-non-empty "$CONFIG_DIR/cream-chocolate" 2>/dev/null || true
if command -v systemctl >/dev/null 2>&1; then
  systemctl --user daemon-reload >/dev/null 2>&1 || true
fi
printf '已移除 cream-chocolate.service 与 theme-mode.mjs。\n'

qt_conf="$CONFIG_DIR/environment.d/90-qt-theme.conf"
if [[ -f "$qt_conf" ]]; then
  if cmp -s "$qt_conf" "$PROJECT_DIR/session/qt-theme.conf"; then
    rm -f -- "$qt_conf"
    printf '已移除 Qt 平台主题配置。\n'
  else
    printf '保留已修改的 %s，请按需手动删除。\n' "$qt_conf" >&2
  fi
fi

# 只删除安装脚本写入的那一行；gtk.css 若还有其他规则则保留。
gtk4_user_css="$CONFIG_DIR/gtk-4.0/gtk.css"
adaptive_import="@import url(\"$THEME_DIR/Cream-Chocolate/gtk-4.0/adaptive.css\");"
if [[ -f "$gtk4_user_css" ]] && grep -qFx -- "$adaptive_import" "$gtk4_user_css"; then
  staged="$(mktemp)"
  grep -vFx -- "$adaptive_import" "$gtk4_user_css" > "$staged" || true
  if [[ -s "$staged" ]]; then
    install -Dm644 "$staged" "$gtk4_user_css"
    printf '已从 %s 移除主题导入。\n' "$gtk4_user_css"
  else
    rm -f -- "$gtk4_user_css"
    printf '已移除只包含主题导入的 %s。\n' "$gtk4_user_css"
  fi
  rm -f -- "$staged"
fi

for theme in "${THEMES[@]}"; do
  if [[ -d "$THEME_DIR/$theme" ]]; then
    rm -rf -- "$THEME_DIR/$theme"
    printf '已移除 %s\n' "$THEME_DIR/$theme"
  fi
done

if (( UNINSTALL_GDM )); then
  if ! command -v sudo >/dev/null 2>&1; then
    printf '未找到 sudo，跳过 GDM 登录主题；可稍后运行 sudo ./uninstall-gdm.sh。\n' >&2
  elif [[ -e /etc/systemd/user/org.gnome.Shell@gdm.service.d/cream-chocolate.conf ||
          -d /usr/local/share/cream-chocolate/gdm ]]; then
    printf '\n卸载 GDM 登录主题（需要管理员权限）…\n'
    if ! sudo "$PROJECT_DIR/uninstall-gdm.sh"; then
      printf 'GDM 登录主题未卸载；可稍后运行 sudo ./uninstall-gdm.sh。\n' >&2
    fi
  fi
fi

printf '\n卸载完成。请重新登录，并在 GNOME 优化中把 Shell 和旧版应用程序主题改为其他主题。\n'
