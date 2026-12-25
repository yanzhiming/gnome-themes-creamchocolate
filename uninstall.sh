#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail

UNINSTALL_GDM=1
UNINSTALL_FLATPAK=1
while (( $# )); do
  case "$1" in
    --no-gdm) UNINSTALL_GDM=0 ;;
    --no-flatpak) UNINSTALL_FLATPAK=0 ;;
    -h|--help)
      printf '用法：./uninstall.sh [--no-gdm] [--no-flatpak]\n\n  --no-gdm      不卸载 GDM 登录主题\n  --no-flatpak  不撤销 Flatpak 授权\n'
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
rm -f -- "$CONFIG_DIR/systemd/user/org.gnome.Shell@.service.d/cream-chocolate.conf"
rmdir --ignore-fail-on-non-empty "$CONFIG_DIR/systemd/user/org.gnome.Shell@.service.d" 2>/dev/null || true
rm -rf -- "$DATA_DIR/cream-chocolate/shell"
rmdir --ignore-fail-on-non-empty "$DATA_DIR/cream-chocolate" 2>/dev/null || true
if command -v systemctl >/dev/null 2>&1; then
  systemctl --user daemon-reload >/dev/null 2>&1 || true
fi
printf '已移除 cream-chocolate.service、theme-mode.mjs 与锁屏样式覆盖。\n'

# 壁纸：先恢复安装前的背景设置，再删除壁纸与背景描述文件。
background_dir="$DATA_DIR/backgrounds/cream-chocolate"
wallpaper_xml="$DATA_DIR/gnome-background-properties/cream-chocolate.xml"
previous_wallpaper="$CONFIG_DIR/cream-chocolate/wallpaper-previous"
if command -v gsettings >/dev/null 2>&1; then
  current_light="$(gsettings get org.gnome.desktop.background picture-uri 2>/dev/null || true)"
  current_dark="$(gsettings get org.gnome.desktop.background picture-uri-dark 2>/dev/null || true)"
  if [[ "$current_light" == *"$background_dir/"* || "$current_dark" == *"$background_dir/"* ]]; then
    previous_light="''"
    previous_dark="''"
    if [[ -f "$previous_wallpaper" ]]; then
      mapfile -t saved_wallpaper < "$previous_wallpaper"
      previous_light="${saved_wallpaper[0]:-''}"
      previous_dark="${saved_wallpaper[1]:-''}"
    fi
    gsettings set org.gnome.desktop.background picture-uri "$previous_light"
    gsettings set org.gnome.desktop.background picture-uri-dark "$previous_dark"
    printf '已恢复安装前的桌面壁纸。\n'
  fi
fi
rm -f -- "$wallpaper_xml" "$previous_wallpaper"
rm -rf -- "$background_dir"

# Flatpak：只撤销安装脚本写入的授权，用户其他 override 保留。
flatpak_record="$CONFIG_DIR/cream-chocolate/flatpak-filesystems"
if (( UNINSTALL_FLATPAK )) && [[ -s "$flatpak_record" ]]; then
  if command -v flatpak >/dev/null 2>&1; then
    while IFS= read -r path; do
      [[ -n "$path" ]] || continue
      if flatpak override --user --nofilesystem="$path"; then
        printf '已撤销 Flatpak 授权：%s\n' "$path"
      else
        printf '未能撤销 Flatpak 授权：%s\n' "$path" >&2
      fi
    done < "$flatpak_record"
    rm -f -- "$flatpak_record"
  else
    printf '未找到 flatpak，未撤销 Flatpak 授权；可手动运行：\n' >&2
    while IFS= read -r path; do
      [[ -n "$path" ]] || continue
      printf '  flatpak override --user --nofilesystem="%s"\n' "$path" >&2
    done < "$flatpak_record"
  fi
fi

rmdir --ignore-fail-on-non-empty "$CONFIG_DIR/cream-chocolate" 2>/dev/null || true
printf '已移除壁纸与背景描述文件。\n'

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
