# LCAdaptiveIcons

[简体中文](README.md) | English

A LiveContainer UIAddOn that makes guest app icons **automatically follow the system light/dark appearance**.

## How it works

LiveContainer can already generate both light and dark variants of guest app icons, but which one is shown is controlled by a manual toggle: the `darkModeIcon` boolean in LiveContainer's app-group UserDefaults (the "dark mode icon" setting). This add-on takes over that toggle: it observes system appearance changes (switching while in the foreground, returning to the foreground, and scene activation all trigger a sync) and keeps `darkModeIcon` in sync with the system.

It does not replace any UI, so it can be used together with desktop/grid add-ons such as LC-iOSNative or LCGridLayout, as long as they read the same preference.

## Installation

Requires a LiveContainer version with UIAddOns / plugin management support.

1. Download `LCAdaptiveIcons.dylib` from [Releases](../../releases) (or from the Actions build artifacts).
2. Place it in LiveContainer's `Documents/Tweaks/UIAddOns/` folder.
3. Sign it in LiveContainer and enable it under Settings → Plugin Management.
4. Fully quit and reopen LiveContainer.

From then on, guest app icons in LiveContainer switch automatically when you toggle the system light/dark mode.

## Notes

- While this add-on is enabled, it owns the "dark mode icon" toggle: manual changes are reverted to match the system on the next appearance change or when returning to the foreground. Disable or remove the add-on to regain manual control (the toggle stays at its last synced value).
- Whether an icon actually changes depends on whether the guest app provides a dark icon variant, or the system can generate one for it. Apps without a dark variant may look the same in both modes.
- This add-on only handles light/dark. It does not handle iOS 18 tinted icons.

## Building

Requires the Xcode command line tools:

```sh
make
```

This produces `LCAdaptiveIcons.dylib` (arm64, iOS 15+). Pushing to `main` or tagging `v*` triggers a GitHub Actions build; tag builds also publish a Release.

## License

MIT
