# LCAdaptiveIcons

简体中文 | [English](README.en.md)

一个 LiveContainer UIAddOn：让 LC 里应用的图标**自动跟随系统深色/浅色模式**切换。

## 原理

LiveContainer 本身就能生成浅色和深色两种图标，但显示哪一种由一个手动开关决定——App Group UserDefaults 里的 `darkModeIcon`（设置里的「深色模式图标」）。这个插件接管这个开关：监听系统外观变化（前台切换、回到前台、场景激活时都会同步），把 `darkModeIcon` 自动设成和系统一致的值。

它不替换任何界面，所以可以和 LC-iOSNative、LCGridLayout 这类桌面/网格插件同时使用（前提是它们读的也是这个开关）。

## 安装

需要支持 UIAddOns / 插件管理的 LiveContainer 版本。

1. 从 [Releases](../../releases) 下载 `LCAdaptiveIcons.dylib`（或从 Actions 构建产物里下载）。
2. 把它放到 LiveContainer 的 `Documents/Tweaks/UIAddOns/` 目录。
3. 在 LiveContainer 里对它签名，并在设置 → 插件管理中启用。
4. 完全退出并重新打开 LiveContainer。

之后切换系统深色/浅色模式，LC 里的应用图标会自动跟着变。

## 说明

- 插件启用后，设置里的「深色模式图标」手动开关会被插件接管：手动改动会在下一次外观变化或回到前台时被改回与系统一致。想恢复手动控制，禁用或删除这个插件即可（开关会停留在最后一次同步的值）。
- 图标能不能变深色，取决于客体应用本身是否提供了深色图标变体，或系统能否为它生成。没有深色变体的应用，图标在两种模式下看起来可能一样。
- 本插件只处理浅色/深色，不处理 iOS 18 的着色（tinted）图标。

## 构建

需要 Xcode 命令行工具：

```sh
make
```

产物为 `LCAdaptiveIcons.dylib`（arm64，最低 iOS 15）。推送到 `main` 或打 `v*` 标签时，GitHub Actions 会自动构建；标签构建还会发布 Release。

## License

MIT
