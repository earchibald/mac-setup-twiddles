# Twiddles

A one-window Mac app that applies my preferred changes to a stock macOS install:
text-input settings, trackpad, Dock, Finder, and Homebrew bash as the login shell.

Each row shows whether the change is already in place. Tick the ones you want and apply.

## Keyboard

| Key | Action |
| --- | --- |
| ↑ ↓ | Move between rows (Shift extends the selection) |
| Space or Return | Check or uncheck the selected rows |
| ⌘Return | Apply the checked changes |
| ⌘⌫ | Revert the selected rows to the macOS default |
| ⇧⌘A / ⇧⌘D | Check all / uncheck all |
| ⌘F | Filter |
| ⌘R | Re-read this Mac's settings |
| ⌘L | Show or hide the activity log |

## Adding a twiddle

Twiddles live in `Sources/Twiddles/Catalog`, one list per section.
A preference is a few lines:

```swift
.preference(
    "finder.path-bar", .finder,
    title: "Show the path bar",
    detail: "Finder windows show the folder path along the bottom.",
    effects: [.restart("Finder")],
    PrefSetting(PrefKey(domain: "com.apple.finder", key: "ShowPathbar"), .bool(true))),
```

Reverting a preference removes the key, which is how macOS ships.
Anything that isn't a preference is a `Twiddle` with its own `isApplied` and `apply`;
see `Catalog/Shell.swift`. Use `Privileged.run` for steps that need root.

## Building

Requires Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`).

```sh
xcodegen generate && open Twiddles.xcodeproj    # develop
scripts/release.sh                              # sign, notarize, staple -> dist/Twiddles.zip
swift scripts/make-icon.swift                   # redraw the app icon
```

`release.sh` signs with the Developer ID Application identity for the team in `project.yml`
and notarizes with the `twistwright` notarytool keychain profile
(pass another profile name as the first argument).
