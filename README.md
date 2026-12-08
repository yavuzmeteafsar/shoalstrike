# Shoalstrike

![Shoalstrike](assets-src/brand/preview.png)

A native macOS naval battle game built with SwiftUI and SpriteKit. Requires macOS 14 or later; Liquid Glass on macOS 26 and later.

## Run

```bash
swift run
```

## Test

```bash
swift test
```

## Build the app

```bash
./scripts/build-app.sh
```

The signed app is written to `dist/`. Set `SIGN_ID` to a Developer ID identity to sign for distribution.

## Layout

- `Sources/FleetCore` — game rules, map generation and the bot, no UI dependencies
- `Sources/Shoalstrike` — the app: SwiftUI interface and SpriteKit boards
- `Resources` — sprites and sounds copied into the app bundle
- `tools` — asset pipeline scripts

## Features

- Islands and rocks on every map, ships can't touch each other, a hit earns another shot
- Three bot difficulties (Easy, Normal, Hard)
- Drag to move, click to rotate fleet placement
- Light and dark appearance, English and Turkish
- Liquid Glass on macOS 26 and later
- Separate volume levels for battle effects, interface, music and ocean ambience

## License

Code is licensed under the GNU General Public License v3.0. Third-party assets keep their own licenses; see `CREDITS.md`.
