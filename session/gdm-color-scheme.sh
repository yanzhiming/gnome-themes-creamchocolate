#!/bin/sh
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
# 登录界面固定深色：GDM 有自己的 dconf 配置，这里在登录界面启动时把它设为深色，
# 让 GTK 部件和深色 Shell 样式保持一致。
set -eu

exec gsettings set org.gnome.desktop.interface color-scheme prefer-dark
