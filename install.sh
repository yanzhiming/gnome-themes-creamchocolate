#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail

INSTALL_GDM=1
INSTALL_FLATPAK=1
while (( $# )); do
  case "$1" in
    --no-gdm) INSTALL_GDM=0 ;;
    --no-flatpak) INSTALL_FLATPAK=0 ;;
    -h|--help)
      printf '用法：./install.sh [--no-gdm] [--no-flatpak]\n\n  --no-gdm      不安装 GDM 登录主题\n  --no-flatpak  不写入 Flatpak 授权\n'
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
  printf '请不要用 sudo 运行 install.sh；GDM 登录主题会在安装过程中单独请求权限。\n' >&2
  exit 1
fi

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
THEME_DIR="$DATA_DIR/themes"
THEMES=(Cream-Chocolate Cream-Chocolate-Dark)

if [[ ! -f "$PROJECT_DIR/themes/Cream-Chocolate/gtk-4.0/adaptive.css" ]]; then
  printf '未找到生成的主题样式，请先运行 ./build.sh。\n' >&2
  exit 1
fi

for theme in "${THEMES[@]}"; do
  install -Dm644 "$PROJECT_DIR/themes/$theme/index.theme" "$THEME_DIR/$theme/index.theme"
  for stylesheet in "$PROJECT_DIR/themes/$theme"/{gnome-shell,gtk-3.0,gtk-4.0}/*.css; do
    relative_path="${stylesheet#"$PROJECT_DIR/themes/"}"
    install -Dm644 "$stylesheet" "$THEME_DIR/$relative_path"
  done
  printf '已安装 %s → %s\n' "$theme" "$THEME_DIR/$theme"
done

# 锁屏会切到 unlock-dialog 会话模式，GNOME Shell 只保留声明了该模式的扩展，
# user-theme 不在其中，主题样式随之被撤掉，解锁界面回落到默认样式。这里把
# 主题追加到发行版 Shell 样式之后，通过资源覆盖作为 Shell 的默认样式，锁屏时
# 也能保持主题外观；扩展正常时加载的是同一份样式，不冲突。
shell_resource=/usr/share/gnome-shell/gnome-shell-theme.gresource
shell_overlay_dir="$DATA_DIR/cream-chocolate/shell"
shell_overlay_unit="$CONFIG_DIR/systemd/user/org.gnome.Shell@.service.d/cream-chocolate.conf"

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

if [[ ! -f "$shell_resource" ]]; then
  printf '未找到 GNOME Shell 主题资源，跳过锁屏样式覆盖。\n' >&2
elif ! command -v gresource >/dev/null 2>&1 &&
     ! python3 -c 'import gi' >/dev/null 2>&1; then
  printf '未找到 gresource 或 python3-gi，跳过锁屏样式覆盖。\n' >&2
else
  for variant in light dark; do
    theme=Cream-Chocolate
    [[ "$variant" == dark ]] && theme=Cream-Chocolate-Dark
    staged_shell="$(mktemp)"
    extract_shell_css "/org/gnome/shell/theme/gnome-shell-$variant.css" "$staged_shell"
    printf '\n' >> "$staged_shell"
    cat "$THEME_DIR/$theme/gnome-shell/gnome-shell.css" >> "$staged_shell"
    install -Dm644 "$staged_shell" "$shell_overlay_dir/gnome-shell-$variant.css"
    rm -f -- "$staged_shell"
  done
  install -d "$(dirname "$shell_overlay_unit")"
  cat > "$shell_overlay_unit" <<EOF
[Service]
# 锁屏时 user-theme 扩展会被禁用，这里把主题作为 Shell 的默认样式资源覆盖。
Environment="G_RESOURCE_OVERLAYS=/org/gnome/shell/theme/gnome-shell-light.css=$shell_overlay_dir/gnome-shell-light.css:/org/gnome/shell/theme/gnome-shell-dark.css=$shell_overlay_dir/gnome-shell-dark.css"
EOF
  printf '已写入锁屏样式覆盖，重新登录后生效。\n'
fi

# libadwaita 应用把 gtk-theme-name 固定为 Adwaita-empty，只读取用户样式；
# 这条 @import 必须位于 gtk.css 最前面，放在其他规则之后会解析失败。
gtk4_user_css="$CONFIG_DIR/gtk-4.0/gtk.css"
adaptive_import="@import url(\"$THEME_DIR/Cream-Chocolate/gtk-4.0/adaptive.css\");"
install -d "$CONFIG_DIR/gtk-4.0"

if [[ ! -f "$gtk4_user_css" ]]; then
  printf '%s\n' "$adaptive_import" > "$gtk4_user_css"
  printf '已创建 %s 并写入主题导入。\n' "$gtk4_user_css"
elif [[ "$(head -n 1 "$gtk4_user_css")" == "$adaptive_import" ]] &&
     [[ "$(grep -cFx -- "$adaptive_import" "$gtk4_user_css" || true)" -eq 1 ]]; then
  printf '%s 已包含主题导入，未改动。\n' "$gtk4_user_css"
else
  staged="$(mktemp)"
  awk -v import="$adaptive_import" 'BEGIN { print import } $0 != import { print }' \
    "$gtk4_user_css" > "$staged"
  install -Dm644 "$staged" "$gtk4_user_css"
  rm -f -- "$staged"
  printf '已在 %s 最前面加入主题导入，原有规则保持不变。\n' "$gtk4_user_css"
fi

# Flatpak 沙盒看不到主机的用户样式和主题目录，GTK 只能回退到 Adwaita。
# 全局（不带 APP ID）用户级 override 只读放行三处；用户已有的更宽授权不降级。
flatpak_covers() {
  local path="$1" entry="$2"
  case "$entry" in
    host) return 0 ;;
    home) [[ "$path" == "$HOME"/* ]] ;;
    home/*) entry="$HOME/${entry#home/}"; [[ "$path" == "$entry" || "$path" == "$entry"/* ]] ;;
    *) [[ "$path" == "$entry" || "$path" == "$entry"/* ]] ;;
  esac
}

if (( INSTALL_FLATPAK )); then
  if ! command -v flatpak >/dev/null 2>&1; then
    printf '未找到 flatpak，跳过 Flatpak 授权。\n' >&2
  else
    flatpak_record="$CONFIG_DIR/cream-chocolate/flatpak-filesystems"
    install -d "$CONFIG_DIR/cream-chocolate"
    granted="$(flatpak override --user --show 2>/dev/null |
               sed -n 's/^filesystems=//p' | tr ';' '\n' || true)"
    for path in xdg-config/gtk-4.0 xdg-data/themes "$THEME_DIR"; do
      covered=0
      while IFS= read -r entry; do
        [[ -n "$entry" ]] || continue
        # 否定项（!路径）是撤销留下的拒绝，重新授权会替换它，不能算已覆盖。
        case "$entry" in
          !*) continue ;;
        esac
        entry="${entry%:ro}"
        entry="${entry%:create}"
        entry="${entry%:rw}"
        if flatpak_covers "$path" "$entry"; then
          covered=1
        fi
      done <<<"$granted"
      if (( covered )); then
        printf 'Flatpak 已覆盖 %s，未改动。\n' "$path"
      elif flatpak override --user --filesystem="$path:ro"; then
        grep -qxF -- "$path" "$flatpak_record" 2>/dev/null ||
          printf '%s\n' "$path" >> "$flatpak_record"
        printf '已写入 Flatpak 只读授权：%s\n' "$path"
      else
        printf '未能写入 Flatpak 授权：%s\n' "$path" >&2
      fi
    done
  fi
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
  printf '已写入 Qt 平台主题配置，注销重登后 Qt 应用会跟随 GTK 配色。\n'
else
  printf '未找到 Qt 6 的 gtk3 平台主题插件，跳过 Qt 配色配置。\n' >&2
fi

install -Dm644 "$PROJECT_DIR/session/theme-mode.mjs" "$CONFIG_DIR/cream-chocolate/theme-mode.mjs"
install -Dm644 "$PROJECT_DIR/session/cream-chocolate.service" "$CONFIG_DIR/systemd/user/cream-chocolate.service"

if command -v systemctl >/dev/null 2>&1 &&
   systemctl --user daemon-reload &&
   systemctl --user enable --now cream-chocolate.service; then
  systemctl --user try-restart cream-chocolate.service >/dev/null 2>&1 || true
  printf '已启用 cream-chocolate.service：系统深浅色切换时同步 Shell 与 GTK 主题。\n'
else
  printf '未能启用 cream-chocolate.service，请手动运行：systemctl --user enable --now cream-chocolate.service\n' >&2
fi

# 壁纸：两组图都装进用户背景目录，再写一份 gnome-background-properties 描述，
# GNOME 设置的“背景”面板只读这个目录里的 XML，不会扫描 backgrounds 目录。
# 默认用第一组（柔和）；picture-uri / picture-uri-dark 分别对应浅色和深色，
# 系统切换深浅色时 GNOME 会自己换图。
BACKGROUND_DIR="$DATA_DIR/backgrounds/cream-chocolate"
WALLPAPER_XML="$DATA_DIR/gnome-background-properties/cream-chocolate.xml"
WALLPAPER_GROUPS=(soft lines)
WALLPAPER_NAMES=('Cream &amp; Chocolate 柔和' 'Cream &amp; Chocolate 细线')

for group in "${WALLPAPER_GROUPS[@]}"; do
  for variant in light dark; do
    install -Dm644 "$PROJECT_DIR/wallpapers/cream-chocolate-$group-$variant.png" \
      "$BACKGROUND_DIR/cream-chocolate-$group-$variant.png"
  done
done

staged_xml="$(mktemp)"
{
  printf '%s\n' '<?xml version="1.0"?>' '<!DOCTYPE wallpapers SYSTEM "gnome-wp-list.dtd">' '<wallpapers>'
  for index in "${!WALLPAPER_GROUPS[@]}"; do
    group="${WALLPAPER_GROUPS[$index]}"
    printf '  <wallpaper deleted="false">\n'
    printf '    <name>%s</name>\n' "${WALLPAPER_NAMES[$index]}"
    printf '    <filename>%s</filename>\n' "$BACKGROUND_DIR/cream-chocolate-$group-light.png"
    printf '    <filename-dark>%s</filename-dark>\n' "$BACKGROUND_DIR/cream-chocolate-$group-dark.png"
    printf '    <options>zoom</options>\n'
    printf '    <shade_type>solid</shade_type>\n'
    printf '    <pcolor>#F8F3E8</pcolor>\n'
    printf '    <scolor>#302822</scolor>\n'
    printf '  </wallpaper>\n'
  done
  printf '%s\n' '</wallpapers>'
} > "$staged_xml"
install -Dm644 "$staged_xml" "$WALLPAPER_XML"
rm -f -- "$staged_xml"
printf '已安装两组壁纸 → %s\n' "$BACKGROUND_DIR"

if command -v gsettings >/dev/null 2>&1; then
  # 记录安装前的壁纸，卸载时恢复；重复安装不覆盖这份记录。
  previous_wallpaper="$CONFIG_DIR/cream-chocolate/wallpaper-previous"
  install -d "$CONFIG_DIR/cream-chocolate"
  if [[ ! -f "$previous_wallpaper" ]]; then
    {
      gsettings get org.gnome.desktop.background picture-uri 2>/dev/null || true
      gsettings get org.gnome.desktop.background picture-uri-dark 2>/dev/null || true
    } > "$previous_wallpaper"
  fi
  gsettings set org.gnome.desktop.background picture-uri \
    "file://$BACKGROUND_DIR/cream-chocolate-soft-light.png"
  gsettings set org.gnome.desktop.background picture-uri-dark \
    "file://$BACKGROUND_DIR/cream-chocolate-soft-dark.png"
  printf '已把默认壁纸设为第一组（柔和），系统切换深浅色时自动换图。\n'
else
  printf '未找到 gsettings，未设置默认壁纸；可在 GNOME 设置 → 背景中手动选择。\n' >&2
fi

if (( INSTALL_GDM )); then
  if ! command -v sudo >/dev/null 2>&1; then
    printf '未找到 sudo，跳过 GDM 登录主题；可稍后运行 sudo ./install-gdm.sh。\n' >&2
  elif [[ ! -x /usr/sbin/gdm && ! -x /usr/bin/gdm ]]; then
    printf '未检测到 GDM，跳过登录主题。\n' >&2
  elif ! command -v gresource >/dev/null 2>&1 &&
       ! python3 -c 'import gi' >/dev/null 2>&1; then
    printf '未找到 gresource 或 python3-gi，跳过 GDM 登录主题；可稍后运行 sudo ./install-gdm.sh。\n' >&2
  elif [[ ! -f /usr/share/gnome-shell/gnome-shell-theme.gresource ]]; then
    printf '未找到 GNOME Shell 主题资源，跳过 GDM 登录主题。\n' >&2
  else
    printf '\n安装 GDM 登录主题（固定深色，需要管理员权限）…\n'
    if ! sudo "$PROJECT_DIR/install-gdm.sh"; then
      printf 'GDM 登录主题未安装；可稍后运行 sudo ./install-gdm.sh。\n' >&2
    fi
  fi
fi

printf '\n完成。请重新登录，在 GNOME 优化中把 Shell 和旧版应用程序主题设为 Cream-Chocolate（需启用 User Themes 扩展）。\n'
