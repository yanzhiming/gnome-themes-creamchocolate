#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"
temp_dir="$(mktemp -d)"
trap 'rm -rf -- "$temp_dir"' EXIT

inputs=()
for variant in cream chocolate; do
  modules=(shell gtk3 gtk4 gtk4-colors)
  if [[ "$variant" == cream ]]; then
    modules+=(gdm)
  fi
  for module in "${modules[@]}"; do
    path="$temp_dir/$variant-$module"
    {
      printf '/* SPDX-License-Identifier: GPL-3.0-or-later */\n'
      printf '/* 由 build.sh 生成，调色请编辑 src/_palette.scss。 */\n'
      printf "@use 'palette' with (\$variant: '%s');\n@use '%s';\n" "$variant" "$module"
    } > "$path.scss"
    inputs+=("$path.scss:$path.css")
  done
done

npx --yes sass@1.97.3 --load-path=src --no-source-map --no-charset "${inputs[@]}"

install -Dm644 "$temp_dir/cream-gdm.css" themes/Cream-Chocolate/gnome-shell/gdm.css

for variant in cream chocolate; do
  theme=Cream-Chocolate
  if [[ "$variant" == chocolate ]]; then
    theme=Cream-Chocolate-Dark
  fi

  install -Dm644 "$temp_dir/$variant-shell.css" "themes/$theme/gnome-shell/gnome-shell.css"
  install -Dm644 "$temp_dir/$variant-gtk3.css" "themes/$theme/gtk-3.0/gtk.css"
  install -Dm644 "$temp_dir/$variant-gtk4.css" "themes/$theme/gtk-4.0/gtk.css"
  install -Dm644 "$temp_dir/$variant-gtk4-colors.css" "themes/$theme/gtk-4.0/user-colors.css"
  for gtk in gtk-3.0 gtk-4.0; do
    printf '@import url("gtk.css");\n' > "themes/$theme/$gtk/gtk-dark.css"
  done
  printf '@import url("gtk.css");\n' > "themes/$theme/gtk-4.0/gtk-light.css"
done
