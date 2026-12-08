# Cream & Chocolate · 奶油巧克力

为 GNOME Shell 51 制作的双配色主题。桌面、GTK 3、GTK 4 和 libadwaita 共用米黄、巧克力和淡选中色。普通按钮和未展开的应用文件夹在默认状态下为透明底，保留悬停、按下和键盘焦点反馈。

## 截图

### 应用抽屉

| 亮色 | 深色 |
| --- | --- |
| ![亮色应用抽屉：细格线与整格悬停](screenshots/light-app-grid.png) | ![深色应用抽屉：细格线与整格悬停](screenshots/dark-app-grid.png) |

### 桌面与快捷设置

| 亮色 | 深色 |
| --- | --- |
| ![亮色桌面：计算器、设置与快捷设置](screenshots/light-desktop-quick-settings.png) | ![深色桌面：计算器、设置与快捷设置](screenshots/dark-desktop-quick-settings.png) |

### 概览

| 亮色 | 深色 |
| --- | --- |
| ![亮色概览：系统设置窗口与 Dash](screenshots/light-overview-settings.png) | ![深色概览：工作区与计算器窗口](screenshots/dark-overview.png) |

## 安装与切换

1. 运行 `./install.sh`，将两套主题安装到 `${XDG_DATA_HOME:-$HOME/.local/share}/themes`。
2. 启用 GNOME 扩展 **User Themes**。在 **GNOME 优化 → 外观** 中，把 **Shell** 和 **旧版应用程序** 设为 `Cream-Chocolate` 或 `Cream-Chocolate-Dark`。
3. 切换 GNOME 的浅深色模式时，会在已选用的这两套 Shell 和 GTK 主题之间同步切换。`install.sh` 已经安装并启用 `cream-chocolate.service`，不需要再手动执行 `systemctl`。
4. 在 GNOME 扩展中启用 **Cream & Chocolate Grid**。应用抽屉和展开的文件夹会沿图标行列显示细格线，鼠标移入或移出图标时，整格高亮会淡入淡出。刚安装或更新扩展后，重新登录即可加载新版。如果装过其他绘制应用网格格线的扩展，应保持停用，避免重复绘制并覆盖配色。

在 **GNOME 扩展 → Cream & Chocolate Grid → 设置** 中可调整格线延伸长度和颜色。默认延伸 8 像素，颜色跟随主题。两项可各自恢复默认值。

### GDM 登录界面

Fedora 的 GNOME 51 登录界面可以另外安装亮色奶油主题。运行 `sudo ./install-gdm.sh` 后，下次打开 GDM 登录界面时启用。此脚本给 GDM 的 Shell 单独配置样式，两种常规外观都使用米黄背景和巧克力色文字，高对比度模式仍使用系统样式。

恢复系统登录样式时，运行 `sudo unlink /etc/systemd/user/org.gnome.Shell@gdm.service.d/cream-chocolate.conf`。GNOME Shell 更新后，可重新运行安装脚本，以新版系统样式为基础重新生成登录主题。

### libadwaita 应用

`install.sh` 会把这条导入写进 `${XDG_CONFIG_HOME:-$HOME/.config}/gtk-4.0/gtk.css`：文件不存在时直接创建，已存在时插到最前面（`@import` 必须位于文件最前面）。完全退出并重新打开应用一次，之后 GTK 4 会按应用当前的浅深色外观切换。

```css
@import url("/home/用户名/.local/share/themes/Cream-Chocolate/gtk-4.0/adaptive.css");
```

这条导入也会影响能读取该用户配置的普通 GTK 4 应用。恢复时移除这条导入。Flatpak 应用使用沙盒中的 GTK 用户配置和可见路径。

### Ptyxis（GNOME 终端）

Ptyxis（Fedora 43 起默认的「GNOME 终端」）的窗口外观**不跟 GTK 主题**，本主题也改不了它。它用自己的色板接管标题栏、标签栏、弹出菜单和终端背景：

- 默认色板 `gnome` 里写死了 Adwaita 的颜色（深色段 `Background=#1c1c1f`、`TitlebarBackground=#2e2e32`）。
- 这些颜色由 Ptyxis 用 `GtkCssProvider` 注入，优先级**高于**用户 CSS，且直接写 `background-color`，不走 `--window-bg-color` 这类变量。

所以无论主题怎么写 `~/.config/gtk-4.0/gtk.css`，Ptyxis 窗口都不会变色。要让它用奶油/巧克力色，只能给它做一个色板：

```bash
# 写好色板文件后导入
ptyxis --import-palette Cream-Chocolate.palette
```

色板格式与内置的 `gnome.palette` 相同，`[Light]` / `[Dark]` 两段会跟随 Ptyxis 自己的明暗设置切换：

```ini
[Palette]
Name=Cream & Chocolate
Primary=true
UseSystemAccent=true

[Light]
Foreground=#302822
Background=#F8F3E8
TitlebarBackground=#F8F3E8
TitlebarForeground=#302822
Cursor=#302822
Color0=#302822
...

[Dark]
Foreground=#F8F3E8
Background=#302822
TitlebarBackground=#302822
TitlebarForeground=#F8F3E8
Cursor=#F8F3E8
Color0=#241f31
...
```

色板放在 `~/.local/share/org.gnome.Ptyxis/palettes/`，或在 终端 → 首选项 → 外观 里选。本主题不附带色板文件。

## 配色表

在 [`src/_palette.scss`](src/_palette.scss) 中修改三种基础色。两套主题对调米黄和巧克力作为背景与正文。分隔线、抽屉格线、悬停和按钮按下色通过透明度或混色派生。深色主题的选中背景将淡选中色混入巧克力，以便在深色背景下保持柔和。

| 参数 | 色值 | 用途 |
| --- | --- | --- |
| `$cream` | `#F8F3E8` | 浅色主背景、深色正文 |
| `$chocolate` | `#302822` | 深色主背景、浅色正文 |
| `$highlight` | `#E2CCB0` | 选中项、开启的开关与强调色的基准 |

## 各界面的颜色设置位置

| 界面 | 样式文件 | 可以搜索的选择器或参数 |
| --- | --- | --- |
| 顶栏与概览 | [`src/_shell.scss`](src/_shell.scss) | `#panel`、`#overviewGroup` |
| 登录界面 | [`src/_gdm.scss`](src/_gdm.scss) | `#lockDialogGroup`、`.login-dialog` |
| 应用网格、文件夹、Dash、工作区 | [`src/_shell.scss`](src/_shell.scss) | `.apps-scroll-view`、`.cream-chocolate-app-grid`、`.app-folder-dialog`、`#dash` |
| 搜索、菜单与输入法 | [`src/_shell.scss`](src/_shell.scss) | `.search-entry`、`.search-section-content`、`.popup-menu-content`、`.candidate-box` |
| 日历、通知、快捷设置和滑块 | [`src/_shell.scss`](src/_shell.scss) | `.calendar-day`、`.message`、`.quick-toggle`、`.toggle-switch`、`-barlevel-active-background-color` |
| 系统对话框、屏上提示与切换器 | [`src/_shell.scss`](src/_shell.scss) | `.modal-dialog`、`.osd-window`、`.switcher-list`、`.screenshot-ui-panel` |
| GTK 通用控件 | [`src/_gtk-controls.scss`](src/_gtk-controls.scss) | `.background`、`headerbar`、`.sidebar`、`button`、`entry`、`switch` |
| GTK 3 命名颜色 | [`src/_gtk3.scss`](src/_gtk3.scss) | `@define-color theme_bg_color`、`theme_selected_bg_color` |
| GTK 4 和 libadwaita | [`src/_gtk4-colors.scss`](src/_gtk4-colors.scss) | `--window-bg-color`、`--headerbar-bg-color`、`--sidebar-bg-color`、`--accent-bg-color` |

全局调色改 `src/_palette.scss`。单独调整某处时，在对应样式里重新映射到所需的配色参数。改完后运行 `./build.sh`（需要 Node.js 和 npm，首次运行会下载 Dart Sass），再运行 `./install.sh`。生成的样式位于 `themes/`；安装现成样式只需运行安装脚本。

## 面板与菜单样式

面板顶部贴合、圆角和阴影集中在 [`src/_shell.scss`](src/_shell.scss)：

| 位置 | 选择器 | 作用 |
| --- | --- | --- |
| 顶栏面板菜单 | `.popup-menu-boxpointer.panel-menu`、`.panel-menu > .popup-menu-boxpointer` | `-boxpointer-gap: 0`、`-arrow-rise: 0`，菜单顶部贴住顶栏并去掉箭头 |
| 顶栏面板菜单内容 | `.popup-menu-boxpointer.panel-menu .popup-menu-content`、`.panel-menu > .popup-menu-boxpointer .popup-menu-content` | 顶部直角、去掉上边框和阴影；常规面板菜单底部 20px 圆角 |
| 快捷设置 | `.panel-menu > .popup-menu-boxpointer .quick-settings` | 顶部直角、底部 36px 圆角 |
| 时钟通知菜单 | `.popup-menu-boxpointer.panel-menu .datemenu-popover` | 顶部直角、底部 30px 圆角 |
| 通知横幅 | `.notification-banner` | 顶部贴住顶栏、顶部直角、底部 16px 圆角，无阴影 |
| 浮动菜单（输入法候选、应用右键菜单） | `.popup-menu-content`、`.candidate-popup-content` | 不套用贴顶规则，保留默认圆角、边框和阴影，只覆盖配色 |

St 对四个圆角分别长写的支持在不同版本上不一致，这里统一使用 `border-radius: 左上 右上 右下 左下` 的简写。修改后运行 `./build.sh` 和 `./install.sh` 重新生成并安装。

## 官方参考

- GNOME Shell 用 St 读取 CSS。要查某个组件的类名，在 GNOME 中按 `Alt+F2`，输入 `lg`，用 Looking Glass 的检查器选中组件。还可以按版本查看 GNOME 的默认调色和组件样式。[St ThemeNode](https://gnome.pages.gitlab.gnome.org/gnome-shell/st/class.ThemeNode.html) · [Looking Glass](https://github.com/GNOME/gnome-shell/blob/main/docs/looking-glass.md) · [GNOME Shell 51.1 组件样式](https://github.com/GNOME/gnome-shell/tree/51.1/data/theme/gnome-shell-sass/widgets)
- GTK 3 通过命名颜色和控件选择器配置，GTK 4 会读取用户样式，libadwaita 提供窗口、标题栏、侧栏、弹出层和强调色等 CSS 变量。[GTK 3 CSS](https://docs.gtk.org/gtk3/css-overview.html) · [GTK 4 样式加载](https://docs.gtk.org/gtk4/class.CssProvider.html) · [libadwaita CSS 变量](https://gnome.pages.gitlab.gnome.org/libadwaita/doc/main/css-variables.html)

项目采用 Apache-2.0 许可。
