# Cream & Chocolate · 奶油巧克力

为 GNOME Shell 51 制作的双配色主题。

- GNOME Shell、GTK 3、GTK 4 和 libadwaita 共用米黄、巧克力与淡杏色
- 普通按钮和未展开的应用文件夹默认透明底，保留悬停、按下和键盘焦点反馈
- 截图环境：Fedora 45 / GNOME Shell 51.1

## 截图

### 应用抽屉

| 亮色 | 深色 |
| --- | --- |
| ![亮色应用抽屉：细格线](screenshots/light-app-grid.png) | ![深色应用抽屉：细格线](screenshots/dark-app-grid.png) |

### 桌面与快捷设置

| 亮色 | 深色 |
| --- | --- |
| ![亮色桌面与快捷设置](screenshots/light-desktop-quick-settings.png) | ![深色桌面与快捷设置](screenshots/dark-desktop-quick-settings.png) |

### 概览

| 亮色 | 深色 |
| --- | --- |
| ![亮色概览：文件与计算器窗口](screenshots/light-overview-settings.png) | ![深色概览：文本编辑器与文件窗口](screenshots/dark-overview.png) |

### 壁纸

#### 柔和（默认）

| 亮色 | 深色 |
| --- | --- |
| ![柔和浅色壁纸：层叠波浪与圆形色块](wallpapers/cream-chocolate-soft-light.png) | ![柔和深色壁纸：层叠波浪与圆形色块](wallpapers/cream-chocolate-soft-dark.png) |

#### 细线

| 亮色 | 深色 |
| --- | --- |
| ![细线浅色壁纸：同心圆与点阵](wallpapers/cream-chocolate-lines-light.png) | ![细线深色壁纸：同心圆与点阵](wallpapers/cream-chocolate-lines-dark.png) |

## 安装

### 主题与扩展

`./install.sh` 会完成下面这些（不要用 `sudo`；GDM 部分会单独请求提权）：

- 把两套主题和 `index.theme` 装到 `${XDG_DATA_HOME:-$HOME/.local/share}/themes`
- 写入 libadwaita 的样式导入
- 启用 `cream-chocolate.service`
- 安装两组壁纸，并把默认背景设为第一组
- 写入 Flatpak 只读授权，让沙盒里的 GTK 3 与 GTK 4 应用跟随主题；加 `--no-flatpak` 可跳过
- 把主题作为 Shell 的默认样式覆盖，锁屏界面也保持主题外观
- 安装 GDM 登录主题；加 `--no-gdm` 可跳过

装完之后：

1. 启用 GNOME 扩展 **User Themes**。在 **GNOME 优化 → 外观** 中，把 **Shell** 和 **旧版应用程序** 设为 `Cream-Chocolate` 或 `Cream-Chocolate-Dark`。
2. 切换系统浅深色时，服务会在两套 Shell 和 GTK 主题之间同步切换，不需要手动执行 `systemctl`。
3. 按需安装搭配的扩展：Grid、Icon Normalizer 和 Retray，见下一节。

### 搭配的扩展

主题本身不依赖扩展，但下面三个配合使用才是截图里的效果：

| 扩展 | 作用 | 仓库 |
| --- | --- | --- |
| Cream & Chocolate Grid | 在应用抽屉和展开的文件夹里绘制细格线，悬停时整格高亮并淡入淡出 | [creamchocolate-grid](https://cnb.cool/yanzhiming/gnome-extensions/creamchocolate-grid) |
| Icon Normalizer | 把第三方应用图标的图案占比统一（默认 88%），让网格里的图标看起来一样大；系统图标不动 | [icon-normalizer](https://cnb.cool/yanzhiming/gnome-extensions/icon-normalizer) |
| Retray | 在顶栏显示 AppIndicator、KStatusNotifierItem 和旧式托盘图标 | [retray](https://cnb.cool/yanzhiming/gnome-extensions/retray) |

Wayland 下新装的扩展要注销重登才会被 Shell 加载，重登后在「扩展」应用里启用，或用 `gnome-extensions enable <uuid>`。

#### Cream & Chocolate Grid

- 在扩展仓库运行 `./install.sh`，重新登录后启用
- 若装过其他绘制格线的扩展，先停用，避免重复绘制
- 扩展设置可调格线延伸长度（默认 12 px）和颜色，两项都能恢复默认

#### Icon Normalizer

```bash
git clone https://cnb.cool/yanzhiming/gnome-extensions/icon-normalizer \
  ~/.local/share/gnome-shell/extensions/icon-normalizer@yanzhiming.com
cd ~/.local/share/gnome-shell/extensions/icon-normalizer@yanzhiming.com
./build.sh
gnome-extensions enable icon-normalizer@yanzhiming.com
```

- 结果写入用户级图标目录，不需要 sudo
- 新装应用、图标更新后自动处理
- 设置面板可改目标占比（60%~100%）、立即扫描、恢复原始图标

#### Retray

```bash
git clone https://cnb.cool/yanzhiming/gnome-extensions/retray.git
meson setup retray-build retray
meson install -C retray-build
gnome-extensions enable retray@yanzhiming.com
```

- X11 下装完可能要重启 Shell（<kbd>Alt</kbd>+<kbd>F2</kbd> → <kbd>r</kbd>），Wayland 下注销重登
- 很多应用靠 libappindicator 提供托盘图标，没装这个库就不会显示图标

### 壁纸安装

`install.sh` 把 `wallpapers/` 里的两组壁纸装到用户背景目录，并写入 `gnome-background-properties` 描述文件（GNOME 设置只从这个目录读壁纸列表），所以 **GNOME 设置 → 背景** 里可以直接选到：

| 组 | 浅色 | 深色 |
| --- | --- | --- |
| 柔和（默认） | `cream-chocolate-soft-light.png` | `cream-chocolate-soft-dark.png` |
| 细线 | `cream-chocolate-lines-light.png` | `cream-chocolate-lines-dark.png` |

- 壁纸目录：`${XDG_DATA_HOME:-$HOME/.local/share}/backgrounds/cream-chocolate/`
- 背景列表：`${XDG_DATA_HOME:-$HOME/.local/share}/gnome-background-properties/cream-chocolate.xml`
- 默认背景：第一组；`picture-uri` 用浅色版，`picture-uri-dark` 用深色版，系统切换浅深色时 GNOME 自动换图
- 卸载：背景仍指向本主题时才恢复安装前的记录 `${XDG_CONFIG_HOME:-$HOME/.config}/cream-chocolate/wallpaper-previous`，随后删除壁纸和描述文件

### GDM 登录界面

- `./install.sh` 默认安装登录主题，也可以单独运行 `sudo ./install-gdm.sh`
- 登录界面固定为深色，不跟随桌面的明暗设置
- 高对比度模式保持系统样式
- 需要 `gresource`（glib2 工具）或 `python3-gi` 读取系统样式
- 恢复系统样式：`sudo ./uninstall-gdm.sh`；GNOME Shell 更新后重跑安装脚本，按新版系统样式重新生成

### 锁屏界面

GNOME Shell 锁屏时会切到 `unlock-dialog` 会话模式，只保留声明了该模式的扩展，User Themes 不在其中：主题样式会被卸载，解锁界面回落到默认样式。因此 `install.sh` 不走扩展，而是把主题追加到发行版 Shell 样式后面，通过 `G_RESOURCE_OVERLAYS` 作为用户 Shell 的默认样式装进 `org.gnome.Shell@.service`：

- 生成的样式在 `${XDG_DATA_HOME:-$HOME/.local/share}/cream-chocolate/shell`，浅色、深色各一份
- 单元覆盖写入 `${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user/org.gnome.Shell@.service.d/cream-chocolate.conf`
- 重新登录后生效；`./uninstall.sh` 会一并移除
- 高对比度模式仍使用系统样式（只覆盖普通浅色与深色变体）

### libadwaita 应用

`install.sh` 把下面这条导入插到 `${XDG_CONFIG_HOME:-$HOME/.config}/gtk-4.0/gtk.css` 最前面（文件不存在则创建）：

```css
@import url("/home/用户名/.local/share/themes/Cream-Chocolate/gtk-4.0/adaptive.css");
```

- 重新打开应用后生效，之后跟随应用当前的浅深色切换
- 恢复时移除这条导入

### Flatpak 应用

沙盒的 `XDG_CONFIG_HOME` 是 `~/.var/app/<应用 ID>/config`，也看不到主机的 `~/.local/share/themes`，所以 Flatpak 应用默认不跟随主题。`install.sh` 写一条全局（不带应用 ID）用户级 override，只读放行三处：

| 授权 | 作用 |
| --- | --- |
| `xdg-config/gtk-4.0` | libadwaita 应用读主机用户样式 |
| `xdg-data/themes` | GTK 3 与非 libadwaita 的 GTK 4 应用按主题名找主题目录 |
| 主题目录绝对路径 | 让 `gtk.css` 里那条绝对路径 `@import` 能解析 |

- 不需要设置 `GTK_THEME`：沙盒里的 GTK 已经能读到主机的 `gtk-theme-name`，深浅色随主机切换，切换后重启 Flatpak 应用生效
- 目标路径已被 `home` 等更宽的授权覆盖时不会重复写入，也不会把已有的读写授权降级成只读
- 只读挂载会遮住应用自身 `~/.var/app/<应用 ID>/config/gtk-4.0` 与 `data/themes` 下的同名文件
- 加 `--no-flatpak` 可跳过；撤销见「卸载」

### Ptyxis（GNOME 终端）

Ptyxis 的窗口外观不跟 GTK 主题：默认 `gnome` 色板写死了 Adwaita 颜色，并以高于用户 CSS 的优先级注入，所以改主题或 `gtk.css` 都无效，只能用它的色板：

```bash
ptyxis --import-palette Cream-Chocolate.palette
```

- 色板放在 `~/.local/share/org.gnome.Ptyxis/palettes/`，格式同内置 `gnome.palette`
- `[Light]` / `[Dark]` 两段跟随 Ptyxis 自己的明暗设置
- 字段：`Foreground`、`Background`、`TitlebarBackground`、`TitlebarForeground`、`Cursor`、`Color0`–`Color15`
- 本主题不附带色板文件

### 卸载

| 命令 | 作用 |
| --- | --- |
| `./uninstall.sh` | 主题、用户样式导入、Qt 配置、切换服务、锁屏样式覆盖、壁纸、Flatpak 授权与 GDM 登录主题 |
| `./uninstall.sh --no-gdm` | 同上，保留 GDM 登录主题 |
| `./uninstall.sh --no-flatpak` | 同上，保留 Flatpak 授权 |
| `sudo ./uninstall-gdm.sh` | 只卸载 GDM 登录主题 |

- 卸载后重新登录，并在 GNOME 优化中把 Shell 和旧版应用程序主题改为其他主题
- Flatpak 只撤销安装时记录的那几条授权，其余 override 保留；撤销后全局 override 里会留下对应的 `!路径` 否定项，重新安装会自动替换

## 配色

在 [`src/_palette.scss`](src/_palette.scss) 中修改三种基色：

| 参数 | 色值 | 用途 |
| --- | --- | --- |
| `$cream` | `#F8F3E8` | 浅色主背景、深色正文 |
| `$chocolate` | `#302822` | 深色主背景、浅色正文 |
| `$highlight` | `#E2CCB0` | 选中项、开启的开关与强调色的基准 |

- 两套主题对调米黄和巧克力作为背景与正文
- 分隔线、格线、悬停和按下色由透明度或混色派生
- 深色主题的选中背景会把淡杏色混入巧克力

## 开发

### 构建与安装

```bash
./build.sh    # 需要 Node.js 和 npm，首次运行会下载 Dart Sass；生成 themes/
./install.sh  # 安装主题、壁纸与登录主题，步骤见上文
```

### 源码结构

| 文件 | 内容 |
| --- | --- |
| [`src/_shell.scss`](src/_shell.scss) | 顶栏 `#panel`、概览 `#overviewGroup`、应用网格 `.apps-scroll-view`、文件夹 `.app-folder-dialog`、Dash `#dash`、搜索、菜单、日历、通知、快捷设置、对话框与切换器 |
| [`src/_gdm.scss`](src/_gdm.scss) | 登录界面 `#lockDialogGroup`、`.login-dialog` |
| [`src/_gtk-controls.scss`](src/_gtk-controls.scss) | GTK 通用控件：`button`、`entry`、`switch`、`headerbar`、`.sidebar` 等 |
| [`src/_gtk3.scss`](src/_gtk3.scss) | GTK 3 命名颜色：`theme_bg_color`、`theme_selected_bg_color` 等 |
| [`src/_gtk4-colors.scss`](src/_gtk4-colors.scss) | GTK 4 与 libadwaita 的 CSS 变量、`window.csd` 阴影 |
| [`src/_palette.scss`](src/_palette.scss) | 基色与派生色 |
| [`wallpapers/`](wallpapers/) | 两组壁纸（柔和、细线）的浅色与深色版本，2160×1440 |
| [`session/`](session/) | 浅深色切换服务、GDM 深色设置与 Qt 主题配置 |
| `build.sh` · `install.sh` · `uninstall.sh` | 生成样式，管理用户级主题、样式导入、Qt 配置、切换服务、Flatpak 授权与 GDM 安装 |
| `install-gdm.sh` · `uninstall-gdm.sh` | 安装与卸载 GDM 登录主题（固定深色） |

### 实现要点

- Shell 使用 St CSS：`border-radius` 统一用四角简写；`box-shadow` 不支持逗号分隔的多层阴影。
- 顶栏面板菜单、快捷设置和通知菜单共用同一个 `.popup-menu-content`，规则集中在 `_shell.scss`：
  - 顶部贴住顶栏、顶部直角、底部圆角
  - 浮动菜单保留默认圆角、边框和阴影
- libadwaita 应用不读主题目录里的 GTK 4 样式，生效链路是 `~/.config/gtk-4.0/gtk.css` → `adaptive.css` → `user-colors.css`；GTK 的 `@import` 必须位于文件最前面。
- GTK 3 不支持 `prefers-color-scheme`，深色由 [`session/theme-mode.mjs`](session/theme-mode.mjs) 和 `cream-chocolate.service` 切换 `gtk-theme-name` 实现。
- Window List 的覆盖样式放在 Cream & Chocolate Grid 扩展的 `stylesheet-light.css` / `stylesheet-dark.css`（手写维护，配色取自主题调色板）：扩展样式表会压过主题样式，写在主题里不生效。该扩展会把自己排到扩展表末尾，保证样式表最后加载。
- 登录界面固定深色，不跟随桌面明暗：
  - GDM 使用独立的 dconf 配置，启动脚本在登录界面出现时把它的 `color-scheme` 设为 `prefer-dark`
  - 浅色与深色资源都映射到同一份深色 Shell 样式
- 锁屏界面不依赖扩展：锁屏时 GNOME Shell 会禁用 User Themes，主题改由 `G_RESOURCE_OVERLAYS` 作为默认样式提供，见[锁屏界面](#锁屏界面)。
- Shell 主题只在登录时读取，改动后需要注销重登；Shell 侧只能核对生成的 CSS，无法截图取色。

### 已知问题

- GTK 3 的 switch 在 2x HiDPI + X11 下可能被拉伸到整行、滑块变扁。用只导入 Adwaita 的最小主题同样能复现，与本主题 CSS 无关，尚待排查 GTK 的图标 gadget 尺寸计算。

## 参考

| 主题 | 参考 |
| --- | --- |
| GNOME Shell | [St ThemeNode](https://gnome.pages.gitlab.gnome.org/gnome-shell/st/class.ThemeNode.html) · [Looking Glass](https://github.com/GNOME/gnome-shell/blob/main/docs/looking-glass.md) · [GNOME Shell 51.1 组件样式](https://github.com/GNOME/gnome-shell/tree/51.1/data/theme/gnome-shell-sass/widgets) |
| GTK | [GTK 3 CSS](https://docs.gtk.org/gtk3/css-overview.html) · [GTK 4 样式加载](https://docs.gtk.org/gtk4/class.CssProvider.html) · [libadwaita CSS 变量](https://gnome.pages.gitlab.gnome.org/libadwaita/doc/main/css-variables.html) |

项目采用 MITNC-1.0（MIT + NO CLAUDE License）许可。
