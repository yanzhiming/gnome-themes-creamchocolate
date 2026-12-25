#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"
temp_dir="$(mktemp -d)"
trap 'rm -rf -- "$temp_dir"' EXIT

inputs=()
for variant in cream chocolate; do
  modules=(shell gtk3 gtk4 gtk4-colors gdm)
  for module in "${modules[@]}"; do
    path="$temp_dir/$variant-$module"
    {
      printf '/* SPDX-License-Identifier: LicenseRef-MITNC-1.0 */\n'
      printf '/* 由 build.sh 生成，调色请编辑 src/_palette.scss。 */\n'
      printf "@use 'palette' with (\$variant: '%s');\n@use '%s';\n" "$variant" "$module"
    } > "$path.scss"
    inputs+=("$path.scss:$path.css")
  done
done

npx --yes sass@1.97.3 --load-path=src --no-source-map --no-charset "${inputs[@]}"

install -Dm644 "$temp_dir/cream-gdm.css" themes/Cream-Chocolate/gnome-shell/gdm.css
install -Dm644 "$temp_dir/chocolate-gdm.css" themes/Cream-Chocolate-Dark/gnome-shell/gdm.css

for variant in cream chocolate; do
  theme=Cream-Chocolate
  if [[ "$variant" == chocolate ]]; then
    theme=Cream-Chocolate-Dark
  fi

  install -Dm644 "$temp_dir/$variant-shell.css" "themes/$theme/gnome-shell/gnome-shell.css"
  install -Dm644 "$temp_dir/$variant-gtk3.css" "themes/$theme/gtk-3.0/gtk.css"
  install -Dm644 "$temp_dir/$variant-gtk4.css" "themes/$theme/gtk-4.0/gtk.css"
  install -Dm644 "$temp_dir/$variant-gtk4-colors.css" "themes/$theme/gtk-4.0/user-colors.css"

  # GTK 先按 gtk-theme-name 选目录，再按应用请求的深浅外观挑变体文件，
  # 所以变体文件要指向另一套主题的样式，否则深色请求仍会拿到浅色样式。
  for gtk in gtk-3.0 gtk-4.0; do
    if [[ "$variant" == cream ]]; then
      printf '@import url("../../Cream-Chocolate-Dark/%s/gtk.css");\n' "$gtk" > "themes/$theme/$gtk/gtk-dark.css"
      printf '@import url("gtk.css");\n' > "themes/$theme/$gtk/gtk-light.css"
    else
      printf '@import url("gtk.css");\n' > "themes/$theme/$gtk/gtk-dark.css"
      printf '@import url("../../Cream-Chocolate/%s/gtk.css");\n' "$gtk" > "themes/$theme/$gtk/gtk-light.css"
    fi
  done

  printf '[Desktop Entry]\nType=Theme\nName=%s\nComment=Cream & Chocolate\nEncoding=UTF-8\nGenericName=Theme\n' \
    "$theme" > "themes/$theme/index.theme"
done
