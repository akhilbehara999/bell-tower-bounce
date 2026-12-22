# Bell Tower Bounce 🔔

A Gothic, offline slingshot platformer by **AK Games**. Guide a tiny lantern up a flooded bell tower, leap between ancient platforms, gather stars and stay ahead of the rising water.

## Downloads

[GitHub Releases](https://github.com/akhilbehara999/bell-tower-bounce/releases) is the home of the Windows x64 edition and Android processor variants. Version 1.1.0 is available for all four platforms below. Android requires Android 7.0 or newer.

| Platform | Recommended build |
|---|---|
| Android (most modern phones) | [Download ARM64 APK](https://github.com/akhilbehara999/bell-tower-bounce/releases/download/v1.1.0/Bell-Tower-Bounce-1.1.0-Android-arm64.apk) |
| Android (older 32-bit phones) | [Download ARMv7 APK](https://github.com/akhilbehara999/bell-tower-bounce/releases/download/v1.1.0/Bell-Tower-Bounce-1.1.0-Android-armv7.apk) |
| Android (compatible Intel/AMD devices and emulators) | [Download x86_64 APK](https://github.com/akhilbehara999/bell-tower-bounce/releases/download/v1.1.0/Bell-Tower-Bounce-1.1.0-Android-x86_64.apk) |
| Windows 10/11 (64-bit) | [Download v1.1.0 EXE](https://github.com/akhilbehara999/bell-tower-bounce/releases/download/v1.1.0/Bell-Tower-Bounce-1.1.0-Windows-x64.exe) |

**Android test-build migration:** The public release uses a new release signing certificate. Uninstall the earlier private test APK before installation; game progress may be reset. All three new APKs share the same certificate.

## Screenshots

Actual in-game captures from the Godot mobile portrait and desktop landscape previews.

### Android / Mobile

| Home | Difficulty selection | Gameplay |
| :---: | :---: | :---: |
| <img src="docs/screenshots/mobile-home.jpg" width="230" alt="Bell Tower Bounce mobile home"> | <img src="docs/screenshots/mobile-difficulty.jpg" width="230" alt="Easy, Medium and Hard modes"> | <img src="docs/screenshots/mobile-gameplay.jpg" width="230" alt="Mobile slingshot gameplay in the flooded tower"> |

### Windows / Desktop

![Bell Tower Bounce Windows gameplay with live tower, game stats and keyboard controls](docs/screenshots/desktop-gameplay.jpg)

| Home | Settings |
| :---: | :---: |
| <img src="docs/screenshots/desktop-home.jpg" width="440" alt="Landscape desktop home screen"> | <img src="docs/screenshots/desktop-settings.jpg" width="440" alt="Desktop music, sound effects and display settings"> |

## Features

- Original lantern idle, jump, landing and defeat animations.
- Drag-to-aim slingshot physics, projected landing marker and one midair boost.
- Springs randomly launch the lantern 3–5 platforms upward with protected landing.
- Easy, Medium and Hard water speeds; independent saved runs and Continue/New Game.
- No health bar: survive the water and avoid being knocked off the platforms.
- Original relaxing soundtrack and matching sound effects, independently toggleable.
- A first-launch animated story, recurring AK Games and game title splashes, and no story replay.
- Full-height mobile portrait layout plus a separate landscape desktop interface.

## Controls

**Android**: Pull in the opposite direction to the desired jump, then release. Tap in the air to boost. Pause with the on-screen control or Android Back.

**Windows**: Drag and release with the mouse to aim; click midair to boost. A / Left or D / Right leaps diagonally; W / Up or Space leaps up. Space also boosts midair. Esc pauses or returns; F11 toggles fullscreen.

## Run from source

1. Install Godot 4.8 (Compatibility renderer).
2. Import `project.godot` and press F5.
3. To preview the mobile portrait layout on a desktop, run `godot --path . -- --mobile-preview`.

Portable export presets: Android ARM64, Android ARMv7, Android x86_64 and Windows x64. The Windows preset embeds the game data. Android release packages require private release signing; never add signing credentials to the repository.

## Verification

```sh
godot --headless --editor --import --path .
godot --headless --path . --script qa/test_game.gd
```

Additional QA covers first-launch behavior, saved difficulty slots, audio controls, animation timing and desktop controls. Desktop captures can be generated with `qa/test_desktop.gd` in an appropriate graphical environment. Exported binaries should be tested on target hardware before calling them production-verified.

## Credits

Developed by AK Games. Original game art and reference sprites are retained; the soundtrack and effects are composed for Bell Tower Bounce. Built with Godot Engine. Font license files are included in `art/`.
