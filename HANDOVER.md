# 交接说明

本文记录 2026-12-09 这一轮修改的结论：哪些已经做完并验证、哪些还没解决、下一步从哪里下手。所有结论都来自本机实测，不要凭猜测重走一遍。

## 一、未解决的问题

### 1. GTK 3 的 switch 渲染异常（优先级最高）

**现象**：GTK 3 应用里，开关的轨道被拉伸到整行宽度，滑块变成一个扁椭圆。

**已排除的原因**：不是本主题的 CSS。只含下面一行的最小主题（`~/.local/share/themes/MiniProbe`）同样复现：

```css
@import url("resource:///org/gtk/libgtk/theme/Adwaita/gtk-contained-dark.css");
```

**实测数据**（`/tmp/probe/boxprobe.py`）：

| 控件 | `get_preferred_width()` | 放进 `Gtk.Box` 后的 `get_allocated_width()` |
| --- | --- | --- |
| switch | 50 | 396（整行） |
| progressbar | 152 | 396（整行） |

两者 `hexpand=False`、`halign=FILL`，是用 `pack_start(child, False, False, 0)` 放进去的。

**源码依据**（GTK 3.24.52 `gtk/gtkswitch.c`）：

- `gtk_switch_allocate_contents()` 把滑块分配成 `宽度/2 × 整个高度`。所以只要 switch 被拉宽，滑块必然变成扁椭圆；椭圆形状来自 Adwaita 给 `switch slider` 的 `border-radius: 50%`。
- `gtk_switch_get_content_size()` 的横向尺寸是 `2 × MAX(slider, on, off)`，其中 `on`/`off` 是名为 `switch-on-symbolic` / `switch-off-symbolic` 的图标 gadget。

**下一步排查方向**（都没验证过）：

1. 量一下 `switch.get_preferred_width_for_size(26)`。如果远大于 50，说明是 `on`/`off` 图标 gadget 在给定高度下返回了大尺寸，再去查 `_gtk_icon_helper` 的 for_size 逻辑。
2. 确认是否只在 2x HiDPI + `GDK_BACKEND=x11` 下出现。本轮所有截图都是在 X11 后端下抓的，Wayland 下没测过。
3. 确认 `~/.config/gtk-3.0/gtk.css`、`~/.config/gtk-3.0/settings.ini` 里没有残留规则。

**复现方式**：

```bash
GDK_BACKEND=x11 python3 /tmp/probe/gtk3probe.py     # 窗口含 entry/按钮/复选框/switch/进度条
python3 /tmp/probe/xgrab.py                          # 列出 X11 窗口
python3 /tmp/probe/grabid.py <窗口id> out.png        # 按 id 抓窗口
```

### 2. 与自带主题、Yaru 的完整性对比（本轮做完了）

用户要求“看一下整体还缺哪些，并参考 Ubuntu 的 Yaru 做成完整的 GNOME 主题”。

**比对方法**：写 `/tmp/probe/gap.py`，把自带主题里所有“具体颜色声明”按选择器归一化后与本主题生成的 CSS 做差集，得出未覆盖清单。基线素材：

- GTK 3：`/tmp/probe/adw3-light.css`（本机 libgtk 的 `Adwaita/gtk-contained.css` 编译产物，注意它把颜色**内联成字面量**，不引用 `@define-color`，所以只有选择器覆盖才有效）
- 普通 GTK 4：`/tmp/ref/gtk4-default-light.css`（`Default/Default-light.css`）
- libadwaita：`/tmp/ref/adw/` SCSS 源码 + `strings -n 8 /usr/lib64/libadwaita-1.so.0`（本机 `libadwaita-1.10.0-2.fc45`，SCSS 与编译产物一致）
- Shell：`/tmp/ref/shell/stock-gnome-shell-light.css`
- Yaru：`/tmp/yaru/yaru.tar.gz` 解压出的 `yaru-master/`（`gtk/src/default/gtk-{3,4}.0/`、`gnome-shell/src/gnome-shell-sass/`）。Yaru 不 import 外部主题，整套 fork Adwaita SCSS，所以只取它的 `_tweaks.scss` 当“该覆盖什么”的参考。

**缺口与处理**（全部已补并实测）：

| 范围 | 缺口 | 依据 |
| --- | --- | --- |
| GTK3 + 普通 GTK4 | 菜单项 hover 是 `#3584e4` 蓝（`menu menuitem:hover` 0-2-1 压过 `menuitem:hover` 0-1-1）；menubar hover 是蓝色 `box-shadow: inset 0 -3px #3584e4` + 蓝色文字 | Yaru `gtk/src/default/gtk-3.0/_tweaks.scss:137-156` |
| GTK3 + 普通 GTK4 | `:selected` 家族带 `:focus`/祖先的变体漏蓝（`.view:selected:focus`、`treeview.view:selected:focus`、`label:selected`、`.view text:selected`、`modelbutton.flat:selected`、`.menuitem.button.flat:selected` 等） | 自带主题 |
| GTK3 + 普通 GTK4 | 失焦/禁用态漏 Adwaita 灰：`.background:backdrop`（0-2-0 压过 `.background`）、`popover.background:backdrop`、`menu:backdrop`、`.view:backdrop`、`entry:backdrop`、`.view:disabled`、`entry:disabled` | 自带主题 |
| GTK3 | 选择模式标题栏残留蓝色渐变（自带主题用 `background` 简写，只覆盖 `background-color` 不够）、`:backdrop` 蓝底、按钮蓝色边框/渐变 | 自带主题 |
| GTK3 | `.entry-tag`、`.content-view:not(list) check`、`.frame`/`.inline-toolbar`/`.location-bar`、`.keycap`、`.gtkstyle-fallback`、OSD/app-notification 按钮 | 自带主题 |
| GTK4 | `columnview.view:selected`（0-2-1 压过 `.view:selected` 0-2-0）、`columnview.view.expander:selected`、`columnview.view button.dnd`、`.content-view .tile check` | `Default-light.css` |
| libadwaita | `toast` 是 `#505053` 灰（`_colors.scss:296` + `_misc.scss:39`）；`tooltip.background` 是 `RGB(0 0 6/80%)`（`_tooltip.scss:6-11`，0-1-1 压过本主题 `tooltip` 0-0-1）；文件选择器选中行是 `#959595` 灰（`_file-chooser.scss:143-144`、`:184-185`） | libadwaita 1.10 |
| Shell | **Dash 图标 hover/active/checked/focus 变近白 `#fafafb`**（自带主题 1-4-0，本主题原来只覆盖了 `background-color`）；Dash 里 `.grid-search-result` 完全没覆盖；顶栏时钟 `#panel .panel-button.clock-display`（1-2-0）用 `#222226` 且外层再叠一层悬浮阴影；`.button`/`.icon-button`/`.button.flat` 底色与前景；`:insensitive` 文字 | `stock-gnome-shell-light.css` |

libadwaita 其余硬编码只有 `_avatar.scss` 头像色板、`_inspector.scss:23` GTK Inspector 深底、`_toolbars.scss:252` banner（已覆盖），都是有意为之，未动。

**缺口数量变化**（`gap.py` 统计的“未覆盖具体颜色声明”）：

| 基线 | 改前 | 改后 |
| --- | --- | --- |
| GTK 3 `adw3-light.css` | 2803 | 2333 |
| 普通 GTK 4 `gtk4-default-light.css` | 1533 | 1412 |

剩下的多数是 `box-shadow: inset 0 1px rgba(255,255,255,0)`（全透明，无视觉影响）和 `button`（0-0-1，已被本主题 0-2-1 的 `button:not(...)` 覆盖，属统计口径的假阳性）。

**实测数据**（全部用 `GDK_BACKEND=x11` 起真实窗口 + `Gtk.WidgetPaintable` 离屏渲染取色；基线 = 同一探针跑原生主题）：

| 项 | 原生基线 | Cream-Chocolate | Cream-Chocolate-Dark |
| --- | --- | --- | --- |
| GTK3 `menubar > menuitem:hover` | 底 `#f6f5f4`，下划线 `#3584e4`，文字 `#1b6acb` | 底 `#e4dfd4`，下划线 `#594e43`，文字 `#302822` | 底 `#443c36`，下划线 `#e2ccb0`，文字 `#f8f3e8` |
| GTK3 `.background` / `:backdrop` | `#f6f5f4` / 文字 `#929595` | `#f8f3e8` / `#302822` | `#302822` / `#f8f3e8` |
| GTK3 selection-mode 标题栏（正常 / backdrop） | `#3786e5` / `#3584e4`（都是蓝） | `#e2ccb0` / `#e2ccb0` | — |
| GTK3 `.entry-tag` | `#f6f5f4` | `#e2ccb0` | `#695c4f` |
| GTK3 `.keycap` | 底 `#fcfcfc` 边 `#e1dedb` | 底 `#f6f1e6` 边 `#dad5cb` 阴影 `#eee9de` | 底 `#362e28` 边 `#514a43` 阴影 `#3e3630` |
| GTK3 `frame > border` | `#d5d0cc` | `#dcd7cc` | `#4c443e` |
| GTK3 `.inline-toolbar` | 底 `#eae8e6` 边 `#d5d0cc` | 底 `#eee9de` 边 `#d3cec4` | 底 `#3e3630` 边 `#58504a` |
| GTK3 `.content-view check:checked` | `#8d8d8d` | `#e2ccb0` | `#695c4f` |
| GTK3 `.gtkstyle-fallback` | 底 `#f6f5f4` 文字 `#2e3436` | 底 `#f8f3e8` 文字 `#302822` | 底 `#302822` 文字 `#f8f3e8` |
| 普通 GTK4 `columnview.view:selected` | `#3584e4` + `#ffffff` | `#e2ccb0` + `#302822` | — |
| 普通 GTK4 `.content-view .tile check` | `#3584e4` | `#e2ccb0` | — |
| libadwaita `toast` | 底 `#505053` 文字 `#ffffff` | 底 `rgba(48,40,34,.78)` 文字 `#f8f3e8` | 同浅色（OSD 不分变体） |
| libadwaita `tooltip.background` | `RGB(0 0 6/80%)` + `white` | 同选择器同特异性（0-1-1），用户 CSS 优先级 800 > libadwaita 600 | 同左 |

回归检查：GTK 3 的 switch/check/radio × normal/hover/disabled/backdrop 重跑 `swfull.py`，两套主题都仍是调色板内颜色（浅 `#ece7dc`/`#e2ccb0`/`#302822`/`#888179`，深 `#3c342e`/`#695c4f`/`#f8f3e8`/`#a09a91`），没有漏回 Adwaita 蓝或灰。

Shell 侧 18 条原生泄漏（dash `.overview-icon` 各状态的 `color`、`.grid-search-result`、`#panel .panel-button.clock-display` 的 `color` 与 hover `box-shadow`、`.button`/`.icon-button`/`.button.flat`/`.icon-button.flat` 的底色与前景、`:insensitive` 文字）逐条核对已全部被生成的 CSS 覆盖。Shell 本身没法在本机像素级取色（合成器下抓不到根窗口，`org.gnome.Shell.Screenshot` 也返回 `Screenshot is not allowed`），这部分只做了选择器+属性的覆盖核对。

**补修：折叠通知 hover 文本重叠**（提交后又发现的一个问题）

用户报「折叠的通知 hover 会出现文本重叠」。原因是 `.message` 的 hover/active/focus 底色用了半透明的 `$hover` / `$pressed`，而折叠通知组靠上面那条的不透明底色遮住后面几条。已改成按各层底色（`$card` / `$surface` / `$inset`）预先算成的实色，顺带补上自带主题有、本主题漏掉的 `:active:hover` / `:focus:hover` / `:active:focus` 三个组合态。

实测（`/tmp/probe/stackrepro.py`，两条消息叠放、下面那条偏移 14px，离屏渲染）：修复前上面那条范围内有 1775 个深色文字像素（下面那条的标题和正文透了出来，与用户截图一致），修复后只剩 665 个（上面那条自己的文字）。新实色与原半透明叠加结果逐像素一致（`$card` 上 `#E2DDD2`、`$surface` 上 `#E4DFD4`、`$inset` 上 `#DBD6CB`），hover 观感不变。两套主题生成的 `.message` 规则里已无任何半透明 `background-color`。

### 3. README 已同步（本轮顺手改完）

`install.sh` 现在会自动安装并启用 `cream-chocolate.service`，也会把 libadwaita 需要的 `@import` 写进 `~/.config/gtk-4.0/gtk.css`（已存在则前置插入）。README 的第 3 步和“libadwaita 应用”一节已改成对应说明。

### 4. Ptyxis（GNOME 终端）窗口主题色丢失 —— 已定位，**不是主题的问题，CSS 无解**

用户报「gnome 终端应用窗口的主题颜色丢失了」。Fedora 43+ 的「GNOME 终端」是 **Ptyxis**（`ptyxis-50.1-6.fc45`，GTK 4.24 + libadwaita）。它**故意不跟 GTK 主题**，自己接管整个窗口外观：

1. **默认色板里写死了 Adwaita 的颜色。** `org.gnome.Ptyxis.Profile` 的 `palette` 默认值是 `'gnome'`，而内置的 `gnome.palette`（从 `/usr/bin/ptyxis` 里 `strings` 出来的）就是：

   ```
   [Palette]  Name=GNOME  Primary=true  UseSystemAccent=true
   [Dark]  Foreground=#ffffff  Background=#1c1c1f  TitlebarBackground=#2e2e32
           TitlebarForeground=#ffffff  Cursor=#ffffff  Color0=#241f31 ...
   [Light] Foreground=#1d1d20  Background=#ffffff  TitlebarBackground=#ffffff
           TitlebarForeground=#333333 ...
   ```

   实测 Ptyxis 窗口就是 `#1c1c1f`（终端区）和 `#2e2e32`（标题栏），**完全对上**。

2. **注入的 CSS 优先级高于用户 CSS，且不走变量。** `strings` 出来的模板全是直接写死颜色：

   ```
   window.%s { color: %s; background-color: alpha(%s, %s); }
   window.%s .window-contents > revealer windowhandle { color: %s; background-color: %s; }
   window.%s .window-contents revealer.raised.top-bar { background-color: %s; color: %s; }
   window.%s .window-contents popover > contents { color: %s; background-color: alpha(%s, %s); }
   window.%s { --accent-fg-color: %s; --accent-bg-color: mix(%s,%s,.15); }
   ```

   （`%s` 是按色板名生成的 class。）

**三个实验证明 CSS 无解**（别再重走）：

| 实验 | 结果 |
| --- | --- |
| 往 `gtk-4.0/gtk.css` 写 `:root { --window-bg-color: #FF00FF }` | 普通 Adw 应用整个窗口变洋红，**Ptyxis 不变** |
| 改成更高特异性的 `window:not(.a):not(.b) .window-contents > revealer windowhandle`（0-3-3，压过 Ptyxis 的 0-2-3） | **Ptyxis 仍不变** —— 说明它的 provider 优先级 > USER(800)，特异性救不了 |
| 写一条不存在的属性，看 GTK 会不会报解析警告 | **报了** `Theme parser error: gtk.css:1:10-38: No property named "..."` —— Ptyxis **确实读了**用户 CSS，只是压不过自己注入的 |

补充坑：GTK 的 CSS 解析器**不支持 `!important`**，`window { background-color: #FF00FF !important; }` 会被整条丢弃；而裸 `window`（0-0-1）也打不过 libadwaita 的 `.background`（0-1-0）。做「验证用户 CSS 有没有生效」的探针时**必须用 `:root` 变量覆盖或 `.xxx` 类**，别用 `!important` 或裸 `window`，否则会误判成「用户 CSS 没被加载」。

**唯一的解法是给 Ptyxis 做色板**（`~/.local/share/org.gnome.Ptyxis/palettes/*.palette`，或 `ptyxis --import-palette`），格式同 `gnome.palette`，`[Light]` / `[Dark]` 两段跟随它自己的 `interface-style` 切换。用户已决定**不动 Ptyxis、只写文档**，所以本主题不附带色板文件，README 里已写明原因和手动步骤。

要生成色板时可直接取主题的值：浅色 `$surface=#F8F3E8` / `$text=#302822` / `$card=#F6F1E6`；深色 `$surface=#302822` / `$text=#F8F3E8` / `$card=#362E28`。ANSI 16 色用户选定「保留 GNOME 默认色相，只调明度饱和度」。

## 二、本轮已完成并实测通过的问题

| # | 问题 | 处理 | 实测结果 |
| --- | --- | --- | --- |
| 1 | 应用抽屉里拖动应用文件夹露出原生背景 | `_shell.scss` 加了不带祖先的 `.overview-tile` / `.app-folder` 等规则，并给 `#dash` 单独加保护 | 生成的 Shell CSS 里规则已存在；拖动时 DND 会把 actor 挂到 `Main.uiGroup`，带祖先的选择器全部失效 |
| 2 | 通知栏悬浮通知没有 hover 颜色 | 补 `.message:hover/:active`，以及快捷设置、事件、时钟、天气卡片的悬浮/按下反馈 | 规则已出现在 `themes/*/gnome-shell/gnome-shell.css` |
| 3 | 侧边栏分割线是黑线；窗口上下/左右有黑线 | `--sidebar-border-color` / `--secondary-sidebar-border-color` 改为自带透明度（浅 7%、深 36%） | 设置窗口分割线由纯黑 `302822` 变成 `e1dbd1`；窗口四边只剩阴影，没有黑线 |
| 4 | 设置侧边栏标题上下有浅色线条 | libadwaita 路径不再输出 headerbar/toolbar/sidebar/view 的结构规则（`@mixin colors($libadwaita: true)`） | 标题上下都是均匀的 `eee9de` |
| 5 | 深色模式只有 GTK 4 窗口和 Chrome 变色 | `install.sh` 安装并启用 `cream-chocolate.service`；`build.sh` 让 `gtk-dark.css` / `gtk-light.css` 指向兄弟主题 | 切到 `prefer-dark` 后 `gtk-theme` 和 Shell 主题都变成 `Cream-Chocolate-Dark`；GTK 4 窗口实测 `302822` / `3e3630` / `362e28`，GTK 3 窗口也是深色 |

顺带修掉的：

- `:alternate` 在 GTK 3 和 GTK 4 都是无效伪类，会报 `Unknown name of pseudo-class` 并整条丢弃规则 —— 已删除。
- 补齐 `--active-toggle-bg-color` / `--active-toggle-fg-color` / `--overview-bg-color` / `--overview-fg-color`，否则浅色主题里分段选项的选中态会是纯白。
- 清理了 `src/_gtk4-colors.scss` 里重复声明的 `:root` 变量（曾导致 `--overview-bg-color` 在同一个块里出现两次、取值不一致）。
- `build.sh` 现在生成 `index.theme`；`install.sh` 会安装它。

## 三、关键结论（别再重复排查）

- **Ptyxis（Fedora 43+ 的「GNOME 终端」）的窗口外观由它自己的色板决定，GTK 主题管不到**，且 CSS 层面无解（它的 provider 优先级高于 USER）。详见上面「4. Ptyxis」。同理，做「用户 CSS 有没有生效」的探针时**必须用 `:root` 变量覆盖或类选择器** —— GTK 不支持 `!important`（整条丢弃），裸 `window`（0-0-1）也打不过 libadwaita 的 `.background`（0-1-0），用这两种写法会误判成「用户 CSS 没被加载」。

- **libadwaita 应用不读主题目录里的 GTK 4 样式**。libadwaita 把 `gtk-theme-name` 固定成 `Adwaita-empty`，实际生效链路只有一条：`~/.config/gtk-4.0/gtk.css` → `themes/Cream-Chocolate/gtk-4.0/adaptive.css` → `user-colors.css`（浅色）或 `@media (prefers-color-scheme: dark)` 下的深色版 `user-colors.css`。级联顺序实测为：主题 `gtk.css` < libadwaita 样式表 < 用户 CSS。
- **libadwaita 变量的语义不一样**：`--headerbar-border-color` 是不透明基色，使用处再乘 `--border-opacity`；而 `--sidebar-border-color`、`--secondary-sidebar-border-color`、各种 `*-shade-color`、`--scrollbar-outline-color` 是**原样使用**，必须自带 alpha。给它们写纯色就会出现黑线。
- **不要用通用控件选择器盖掉 libadwaita 的结构规则**：`toolbarview > .top-bar headerbar` 的内联标题栏（透明底、无阴影）、`.navigation-sidebar` 的透明背景、`.sidebar-pane` 的 `inset -1px 0` 阴影、`listview/list` 的 `--view-bg-color`。这就是 `_gtk-controls.scss` 里 `@mixin colors($libadwaita: false)` 守卫存在的原因。
- **Shell 拖动时的选择器**：`dnd.js` 会把拖动 actor 重新挂到 `Main.uiGroup`，所以 `.apps-scroll-view .overview-tile` 这类带祖先的规则在拖动时必然失效。默认主题的 `.app-folder` 自带深灰凸起底色，必须一起覆盖。
- **GTK 3 不支持 `prefers-color-scheme`**，深色只能靠切换 `gtk-theme-name`（`session/theme-mode.mjs` + `cream-chocolate.service`）。
- **GTK 的 CSS 解析器要求 `@import` 位于文件最前面**，追加到末尾会解析失败。
- **本机没有 `gnome-themes-extra`**：`/usr/share/themes` 只有 `Default`（仅 `gtk-keys.css`）和 `Emacs`。GTK 3 的基础样式来自主题 CSS 里 `@import` 的 libgtk 内置资源 `resource:///org/gtk/libgtk/theme/Adwaita/gtk-contained.css` / `gtk-contained-dark.css`（GTK 3.24.52，实测可加载，约 171KB）。注意这些资源要在 libgtk 加载之后才可读。
- **抓窗口必须用 X11 后端**：`GDK_BACKEND=x11` 启动应用，否则 Wayland 窗口不会出现在 X11 窗口树里。合成器下抓根窗口会失败，只能按窗口 id 抓。
- **不要用 `pkill -f`**：会连带杀掉自己的 shell。用 `for p in $(ps -eo pid,comm | awk '$2 ~ /gnome-control/ {print $1}'); do kill $p; done`。
- **GTK 3 的 `GtkFrame` 没有 `.frame` 类。** 实测 `get_style_context().list_classes()` 返回空，节点名是 `frame`，自带主题用的是 `frame > border`；`.frame` 只被 `scrolledwindow viewport` 这类用类名的控件命中。两个都要写，否则边框漏回 `#d5d0cc`。
- **GTK 3 的 `GtkButton` 节点名是 `button`，同样没有 `.button` 类**，所以 `.entry-tag.button` 这种写法匹配不到任何东西。而且自带主题给 `button` 写的是**不透明** `background-image` 渐变（0-0-1），会盖住 `.entry-tag`（0-1-0）的 `background-color`，必须显式 `background-image: none`。
- **本主题的 `$_flat-button` 是 `button:not(.suggested-action):not(.destructive-action)`（0-2-1）**，任何只有 0-1-0/0-1-1 的控件规则都会被它盖掉。已把 `:not(.entry-tag)` 加进 `$_flat-button` 排除输入框标签。
- **普通 GTK 4 应用装了 `~/.config/gtk-4.0/gtk.css` 后，`gtk-theme-name` 就不再决定配色了。** 想取“原生 Default 基线”必须临时把 `~/.config/gtk-4.0/gtk.css` 移走，否则测出来的基线其实是本主题的。
- **`Gtk.Widget.do_get_css_name` 在 PyGObject 里覆盖不了**（实测返回的仍是 `box`），没法用伪装 CSS 节点的方式单独测某个选择器；真实 tooltip 窗口在本机也弹不出来（XTest 在 XWayland 下发不进 motion 事件，`trigger_tooltip_query` 需要指针真的在控件上）。这类规则只能靠“选择器与特异性一致 + 用户 CSS 优先级更高”加同类实测来证明。
- **`xgrab.py` 没给 `XFlush`/`XSync` 设 argtypes**，ctypes 会把 64 位指针截成 `c_int` 直接段错误。要用 XTest（`libXtst.so.6`）必须自己设 `argtypes`。
- **叠在一起的 Shell 控件，底色必须是不透明的。** 折叠的通知组把同一条来源的多条消息叠成一摞（`:second-in-stack` / `:lower-in-stack`），上面那条靠自己的不透明底色把后面几条遮住，只露出一条边。`$hover` / `$pressed` 是半透明叠加色（`rgba(text, .10 / .14)`），一旦用在 `.message` 上，hover 时底色只剩 10% 不透明，后面几条消息的标题、正文和关闭按钮会直接透出来跟上面那条叠成重影。修法是按各层自己的底色把叠加结果预先算成实色（`p.mix(p.$text, $base, 10%)`，与原半透明叠加结果逐像素一致）。单层卡片（`.events-button`、`.world-clocks-button`、`.weather-button`、`.quick-toggle-menu`、`.datemenu-today-button`）不受影响，继续用半透明。

## 四、构建、安装与验证

```bash
./build.sh     # 需要 Node.js 和 npm，首次会下载 Dart Sass；生成 themes/
./install.sh   # 安装两套主题 + index.theme，写 ~/.config/gtk-4.0/gtk.css，启用 service
```

验证时用过的临时脚本都在 `/tmp/probe/`（会被清理，逻辑很简单，需要时重写）：

| 脚本 | 作用 |
| --- | --- |
| `xgrab.py` | 遍历 X11 窗口树并列出；可按窗口名抓图 |
| `grabid.py` | 按窗口 id 抓图（`cairo.FORMAT_ARGB32`） |
| `px.py` | 读 PNG 并在指定坐标取色 |
| `gtk3probe.py` | 带 headerbar/entry/按钮/复选框/switch/进度条的 GTK 3 窗口 |
| `styleprobe.py` / `iconprobe.py` / `boxprobe.py` | 读控件的计算样式、图标尺寸、实际分配尺寸 |
| `render.py` | 用 `Gtk.WidgetPaintable` + `Gtk.Snapshot` 离屏渲染 GTK 4 控件 |
| `gap.py` | 比对“自带主题的具体颜色声明”与“本主题 CSS”的差集，产出缺口清单（`gap.py <stock.css> <ours.css> --min N`） |
| `gtk3gap.py` | GTK 3：menuitem hover / backdrop / selection-mode / entry-tag / keycap / frame / inline-toolbar / content-view check / gtkstyle-fallback 取色（`GDK_BACKEND=x11 python3 gtk3gap.py <主题名> <前缀>`） |
| `tagprobe.py` | 单独渲染 `.entry-tag` 按钮取色（组合窗口里 `translate_coordinates` 会被 CSD 阴影偏移，测不准） |
| `gtk4gap.py` | 普通 GTK 4：`columnview.view:selected` 与 `.content-view .tile check` 取色 |
| `adwgap.py` | libadwaita：离屏渲染 `toast` 节点取色（tooltip 节点本机弹不出来，见三） |

## 五、仓库状态

改动都在工作区，**没有提交**（用户没要求）：

- 已修改：`build.sh`、`install.sh`、`src/_palette.scss`、`src/_shell.scss`、`src/_gtk-controls.scss`、`src/_gtk4.scss`、`src/_gtk4-colors.scss`，以及 `themes/` 下生成的样式。
- 新增未跟踪：`themes/Cream-Chocolate/index.theme`、`themes/Cream-Chocolate-Dark/index.theme`、`themes/Cream-Chocolate-Dark/gtk-3.0/gtk-light.css`、`themes/Cream-Chocolate/gtk-3.0/gtk-light.css`。
