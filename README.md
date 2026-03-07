# Hushbar

A macOS menu bar app that controls system audio mute state.

## Features

- Menu bar icon showing current mute state (muted/unmuted)
- One-click mute/unmute toggle
- Global keyboard shortcut (Cmd+Shift+M)
- Launch at login support

## Requirements

- macOS 14.0 (Sonoma) or later
- Xcode 16.0 or later
- [XcodeGen](https://github.com/yonaskolb/XcodeGen)

## Build

```bash
xcodegen generate
xcodebuild -project Hushbar.xcodeproj -scheme Hushbar -configuration Release build
```

The built app will be at `build/Release/Hushbar.app`.

## Install

Copy `Hushbar.app` to `/Applications`.
