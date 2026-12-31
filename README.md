# Obsidian（Modded）API 速查

> 本仓库是把上游单文件脚本拆成模块后的可维护版本，构建产物仍是**单文件** `dist/Obsidian.lua`，用法与上游完全一致。

## 目录结构

```
obsidian-build/
├─ src/                 # 拆好的源码模块（按文件名顺序拼接）
│  ├─ 01_prelude.lua         服务与全局工具
│  ├─ 02_image_manager.lua   内置资源（离线版，base64 内嵌）
│  ├─ 03_library_state.lua   Library 配置/状态表
│  ├─ 06_scheme.lua          配色 + 主题预设
│  ├─ 11_registry.lua        控件注册表 / DPI / 信号
│  ├─ 13_ui_root.lua         ScreenGui / Overlay / 光标
│  ├─ 21_popout.lua          悬浮弹出框
│  ├─ 26_highlighter.lua     本地 Luau 高亮（替换远端 loadstring）
│  ├─ 27_codeblock.lua       代码块
│  ├─ 28_elements_a.lua      颜色选择器等控件
│  ├─ 29_elements_b.lua      Toggle/Input/Slider/Dropdown 等控件
│  ├─ 30_notify.lua          通知
│  ├─ 31_window.lua          窗口 / 页签 / 分组
│  ├─ 32_loading.lua         加载界面
│  ├─ 33_i18n.lua            多语言
│  └─ 35_unload.lua          卸载与清理
├─ dist/Obsidian.lua    # 构建产物（给执行器加载这一个文件即可）
├─ docs/API.md          # 本文档
├─ build.ps1            # 构建脚本（拼接 + luau-compile 语法校验）
└─ source/original.lua  # 上游原始单文件，仅作对照
```

构建：

```powershell
pwsh -File build.ps1
```

> 模块之间共享同一个 Lua 作用域（构建时直接拼接），所以 `local` 变量跨模块可见，不要在两个模块里重复声明同名 `local`。

## 快速开始

```lua
local Library = loadstring(game:HttpGet(".../Obsidian.lua"))()

Library:SetLanguage("zh-cn")          -- 新增：界面自带文案切换成中文
Library:SetTheme("Midnight")          -- 新增：套用配色预设

local Window = Library:CreateWindow({
    Title = "Obsidian",
    Footer = "v1.0",
    Size = UDim2.fromOffset(620, 460),
    ToggleKeybind = Enum.KeyCode.RightShift,
})

local Tab = Window:AddTab("Main", "home", "主功能页")
local Group = Tab:AddLeftGroupbox("General", "settings")

Group:AddToggle("god", {
    Text = "God Mode",
    Tooltip = "不会受到伤害",
    Default = false,
    Callback = function(Value)
        print("god =", Value)
    end,
})
```

## 本次新增能力

### 1. 主题预设（去远端依赖前已存在 Scheme，这里加了预设与运行时切换）

```lua
Library:GetThemeNames()        -- { "Dracula", "Light", "Midnight", "Nord", "Obsidian", "Sand" }
Library:SetTheme("Nord")       -- 切主题，内部会调用 UpdateColorsUsingRegistry 刷新所有控件
Library:GetTheme()             -- 当前主题名
Library:ApplyScheme({          -- 自定义配色：只改传入字段，其余保持
    AccentColor = Color3.fromRGB(0, 200, 180),
    IsLightTheme = false,
}, "MyTheme")
```

可用配色字段：`BackgroundColor` `MainColor` `AccentColor` `OutlineColor` `FontColor` `RedColor` `DestructiveColor` `DarkColor` `WhiteColor`（以及原有的 `Font` / `BackgroundImage`，主题预设不会动它们）。

### 2. 多语言

```lua
Library:SetLanguage("zh-cn")            -- 支持 en / zh-cn（别名 zh、cn、中文 等）
Library:GetLanguage()                   -- "zh-cn"
Library:GetLanguages()                  -- { "en", "zh-cn" }

Library:Locale("copy")                  -- 取词条
Library:Locale("confirm")               -- 当前语言没有则回退英文，再没有就返回 key
Library:AddLocale("zh-cn", {            -- 追加/覆盖词条
    my_key = "我的文案",
})
```

自带词条：`search` `copy` `copied` `copy_color` `copied_color` `key` `close` `confirm` `no_results`。

语言要在 `CreateWindow` **之前**设置：界面文案是在创建窗口/控件时取值的。

### 3. 资源离线化

内置的 4 张贴图（透明遮罩、饱和度图、加载图标、勾选图标）已经以 base64 内嵌进 `02_image_manager.lua`：

```lua
Library.ImageManager.Options.PreferLocalAssets = false  -- 默认：直接用 rbxassetid，零网络零文件
Library.ImageManager.Options.AllowRemoteAssets = false  -- 只有显式打开才会用 game:HttpGet 拉 URL
```

- 默认路径不写文件、不发请求，使用 Roblox CDN 上的同款资源 id。
- 想用本地文件（例如自定义贴图/遮蔽 Roblox CDN）时把 `PreferLocalAssets` 设为 `true`，模块会用内嵌 base64 还原出 `Obsidian/assets/*.png` 再走 `getcustomasset`
- `Library.ImageManager.DecodeBase64(str)` 暴露了纯 Lua 的 base64 解码，可自用。

自定义资源：

```lua
Library.ImageManager.AddAsset("MyIcon", 123456789, "https://.../my.png", false, base64dat) -- 最后一个参数可选
```

### 4. 代码块高亮

原先 `Tab:AddCodeBlock` 会从 GitHub 拉一段 Luau 代码再 `loadstring` 执行。现在改为 `26_highlighter.lua` 里的纯本地分词高亮（注释 / 字符串 / 数字 / 关键字 / 常量 / 常用内建），完全不联网、不执行任何远端代码，输出仍是 RichText 字符串。

## API 速查

### Library

| 方法 | 说明 |
| --- | --- |
| `CreateWindow(WindowInfo)` | 创建主窗口，返回 `Window` |
| `CreateLoading(LoadingInfo)` | 创建加载界面 |
| `Notify(Info)` | 通知，见下 |
| `UpdateColorsUsingRegistry()` | 按 `Scheme` 刷新所有登记过的控件颜色 |
| `SetDPIScale(Scale)` | 缩放（百分比，100 = 1.0） |
| `SetFont(FontFace)` | 全局字体 |
| `SetBackgroundImage(Image)` | 窗口背景图 |
| `SetNotifySide(Side)` | 通知位置，`"Left"/"Right"/"TopLeft"/...` |
| `OnUnload(Callback)` | 注册卸载回调 |
| `GiveSignal(Connection)` | 把连接托管给库，卸载时统一断开 |
| `Unload()` | 卸载整个 UI |

`WindowInfo` 常用字段：`Title` `Icon` `IconSize` `Footer` `CopyableFooter` `Size` `Position` `Center` `Resizable` `Snapping` `SnapDistance` `AlwaysOnTop` `ToggleKeybind` `DisableSearch` `GlobalSearch` `SearchbarSize` `Compact` `EnableCompacting` `Animations` `CornerRadius` `BackgroundImage` `Font` `ShowCustomCursor` `NotifySide` `TabButtonsStyle`。

### Window

| 方法 | 说明 |
| --- | --- |
| `AddTab(Name, Icon, Description, Order)` | 普通页签，返回 `Tab`；也可传表 `{ Name, Icon, Description, Tooltip, Order, SubTabs }` |
| `AddKeyTab(Name, Icon, Description)` | 快捷键页签 |
| `AddCustomTab(Name, Icon, Description)` | 自绘页签 |
| `AddDialog(Idx, Info)` | 弹窗 |
| `ChangeTitle(title)` | 改标题 |
| `SetFooter(text)` / `SetBackgroundImage(img)` | 底栏 / 背景 |
| `SetCornerRadius(r)` / `SetSnapping(on, dist, margin)` / `SetAlwaysOnTop(on)` | 外观行为 |
| `SetAnimations(tbl, transitionTime, swipeOffset, swipeFrom)` | 动画 |
| `SetSidebarWidth(w)` / `SetCompact(state)` / `IsSidebarCompacted()` | 侧边栏 |
| `ShowTabInfo(name, desc)` / `HideTabInfo()` | 页签信息条 |
| `Toggle(value)` | 显示/隐藏 |

### Tab

| 方法 | 说明 |
| --- | --- |
| `AddLeftGroupbox(Name, Icon, Visible, Collapsed, DisableCollapsing)` | 左栏分组，返回 `Groupbox` |
| `AddRightGroupbox(...)` | 右栏分组 |
| `AddLeftTabbox(Name)` / `AddRightTabbox(Name)` | 次级页签容器 |
| `AddParagraph(Info)` | 段落文本 |
| `AddCodeBlock(Info)` | 代码块（`{ Title=..., Code=..., SyntaxHighlight=true }`） |
| `AddInfoCard(Info)` | 信息卡 |
| `AddParagraphDropdown(Info)` | 可折叠段落 |
| `AddSubTab(...)` | 子页签 |
| `AddKeyBox(Callback)` | 按键录入框 |
| `Show() / Hide() / SetVisible(v) / Resize()` | 显隐与布局 |
| `SetOrder(n) / SetTooltip(text)` | 排序、悬浮提示 |
| `IsExpanded() / SetExpanded(v) / ToggleExpanded()` | 展开状态 |
| `Destroy()` | 销毁 |

### Groupbox 控件

统一签名 `Add*(Idx, Info)`，返回控件对象；`Idx` 为唯一字符串（用于依赖与保存）。

公共 Info 字段：`Text`（显示名）、`Tooltip`、`Default`、`Disabled`、`Visible`、`Risky`、`Callback(value, ...)`、`Changed`。

| 方法 | 额外 Info 字段 |
| --- | --- |
| `AddToggle(Idx, Info)` | — |
| `AddInput(Idx, Info)` | `Placeholder` `Numeric` `Finished` `AllowEmpty` `ClearTextOnFocus` `VerifyValue` |
| `AddSlider(Idx, Info)` | `Min` `Max` `Rounding` `Prefix` `Suffix` `AllowRightClickInput` |
| `AddDropdown(Idx, Info)` | `Values` `DisabledValues` `ValueImages` `Multi` `DragSelect` `MaxVisibleDropdownItems` `AutoWidth` |
| `AddColorPicker(Idx, Info)` | `Default`(Color3) `Resizable` |
| `AddButton({ Text, Func, Icon, Tooltip, DoubleClick })` | 也可写成 `AddButton("文字", 回调)` |
| `AddLabel({ Text, DoesWrap, Size })` | 也可写成 `AddLabel("文字")` |
| `AddDivider()` | 分隔线 |

控件通用方法：`SetValue(v)` `GetValue()` `OnChanged(fn)` `SetVisible(b)` `SetDisabled(b)` `SetText(t)` `Destroy()`；Dropdown 额外支持 `SetValues/AddValues/GetActiveValues/SetValueImages/SetDragSelect/Expand/Collapse`。

### Groupbox

`SetCollapsed(b)` `ToggleCollapsed()` `SetDescription(s)` `SetMaxHeight(h)` `SetVisible(b)` `Show()` `Hide()` `Resize()` `Destroy()`

### Notify

```lua
Library:Notify({
    Title = "提示",
    Description = "内容",
    Time = 5,            -- 秒
    Icon = "check",      -- 图标名
    IconColor = Color3.fromRGB(120, 200, 120),
    Closable = true,
    Persist = false,
    SoundId = "rbxassetid://...",
})
-- 简写：Library:Notify("内容", 5)
```

## 与上游的差异

| 项 | 上游 | 本版本 |
| --- | --- | --- |
| 启动网络请求 | 每次加载都从 GitHub 拉 4 张图 | 无（base64 内嵌 / rbxassetid） |
| 代码高亮 | 远端 `loadstring` 执行 GitHub 上的 Luau 模块 | 本地分词高亮，零网络零远程执行 |
| 主题 | 仅一套暗色 + `IsLightTheme` | 6 套预设 + `ApplyScheme` 自定义 + 运行时切换 |
| 文案 | 硬编码英文 | i18n（en / zh-cn），可扩展 |
| 源码 | 单文件 2.1 万行 | 34 个模块 + 构建脚本 |
