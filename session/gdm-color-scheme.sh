#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# GDM 有自己的 dconf 配置，不会自动读取登录用户的明暗设置。
# 该脚本在登录界面启动时读取最近一次桌面写入的状态，再同步给 GDM。
set -eu

state=/var/lib/cream-chocolate/color-scheme
[ -r "$state" ] || exit 0
IFS= read -r scheme < "$state" || exit 0

case "$scheme" in
  default|prefer-dark|prefer-light) ;;
  *) exit 0 ;;
esac

exec gsettings set org.gnome.desktop.interface color-scheme "$scheme"
