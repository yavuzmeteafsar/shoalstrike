# Shoalstrike

![Shoalstrike home screen](docs/screenshots/home.png)

A native macOS naval battle game built with SwiftUI and SpriteKit. Requires macOS 14 or later; Liquid Glass on macOS 26 and later.

## Screenshots

| Fleet placement | Battle |
| --- | --- |
| ![Fleet placement](docs/screenshots/placement.png) | ![Battle](docs/screenshots/battle.png) |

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

## Assets

Everything the game needs is already in `Resources`, processed and ready to build: ship sprites, effects, tiles, sounds, the display font, brand files and the app icon. You don't need to download anything to run the game.

The original asset packs are only needed if you want to regenerate the processed files (for example, change ship lengths with `tools/compose_ships.py`). They're free and CC0 licensed:

- [Pirate Pack](https://kenney.nl/assets/pirate-pack), [Interface Sounds](https://kenney.nl/assets/interface-sounds) and [Music Jingles](https://kenney.nl/assets/music-jingles) by Kenney
- [Battle at Sea](https://opengameart.org/content/battle-at-sea) by Thimras
- [Beach Ocean Waves](https://opengameart.org/content/beach-ocean-waves) by jasinski

Put the unpacked Pirate Pack under `assets-raw/pirate` before running the ship script. The `assets-raw` folder is ignored by git.

## License

Code is licensed under the GNU General Public License v3.0. Third-party assets keep their own licenses; see `CREDITS.md`.
