# Bell Tower Bounce (BTB) 🔔

<img src="art/btb-icon.png" width="160" alt="BTB app icon">

A Gothic, offline slingshot platformer by **AK Games**. Guide a tiny lantern up a flooded bell tower, leap between ancient platforms, gather stars and stay ahead of the rising water.

## Downloads

[GitHub Releases](https://github.com/akhilbehara999/bell-tower-bounce/releases) is the home of the Windows x64 edition and Android processor variants. Version 1.2.1 includes the BTB app label and new launcher icon, restored splash artwork, lighter procedural story, and improved haptics. Android requires Android 7.0 or newer.

| Platform | Recommended build |
|---|---|
| Android (most modern phones) | [Download ARM64 APK](https://github.com/akhilbehara999/bell-tower-bounce/releases/download/v1.2.1/BTB-1.2.1-Android-arm64.apk) |
| Android (older 32-bit phones) | [Download ARMv7 APK](https://github.com/akhilbehara999/bell-tower-bounce/releases/download/v1.2.1/BTB-1.2.1-Android-armv7.apk) |
| Android (compatible Intel/AMD devices and emulators) | [Download x86_64 APK](https://github.com/akhilbehara999/bell-tower-bounce/releases/download/v1.2.1/BTB-1.2.1-Android-x86_64.apk) |
| Windows 10/11 (64-bit) | [Download v1.2.1 EXE](https://github.com/akhilbehara999/bell-tower-bounce/releases/download/v1.2.1/BTB-1.2.1-Windows-x64.exe) |

**Android updates:** Version 1.2.1 uses the same package and signing certificate as public v1.1.0 and v1.2.0. The older private v1.0.0 test APK uses a different certificate and may require uninstalling first (which may reset progress).

## Screenshots

Actual in-game captures from the released v1.1.0 Godot mobile portrait and desktop landscape previews.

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
- Drag-to-aim slingshot physics: full tutorial preview below 4m, then the first third of the path; quick air-tap release boosts, while holding through a landing buffers the next aim.
- Springs randomly launch the lantern 3–5 platforms upward with protected landing.
- Easy, Medium and Hard water speeds; independent Endless saved runs and Continue/New Game.
- Three deterministic 30-floor campaigns with a summit bell, completion time/stars, saved unlocks and fresh starts on retry.
- Moving platforms and future-position aim (Level 1), sideways wind with matching preview (Level 2), and warned bat encounters (Level 3). Campaign mechanics do not affect Endless.
- Consecutive PERFECT landings build combo; combo 3+ doubles star pickups. A saved wallet funds Gold (free), Blue (50), Green (120) and Purple (250) lantern skins.
- Brief hit freeze, world-only shake and a rising, fading PERFECT! effect.
- No health bar: survive the water and avoid being knocked off the platforms.
- Original relaxing soundtrack and matching sound effects, independently toggleable.
- A fully code-rendered procedural 3D introduction: bronze bell, Gothic stonework, moonlight, flood water, glowing lantern, four camera-driven story scenes, story-only Skip and Replay Story in Settings. Godot splash minimum 0.5s, restored AK Games intro 1s, story 12s on first launch, original title splash 0.5s.
- Optimized live 3D rendering and mobile haptic feedback for menu and gameplay events; Haptics defaults on for new installs and respects saved settings.
- Floating ledges have dedicated stone artwork; wallet claims are safely pruned after finished runs without changing owned skins or balance.
- Full-height mobile portrait layout plus a separate landscape desktop interface.

## Controls

**Android**: Pull in the opposite direction to the desired jump, then release. Quick-tap and release in the air to boost; hold through landing to start aiming. Pause with the on-screen control or Android Back.

**Windows**: Drag and release with the mouse to aim; quick-click and release midair to boost; hold through landing to buffer aim. A / Left or D / Right leaps diagonally; W / Up or Space leaps up. Space also boosts midair. Esc pauses or returns; F11 toggles fullscreen.

## Run from source

1. Install Godot 4.8 (Compatibility renderer).
2. Import `project.godot` and press F5.
3. To preview the mobile portrait layout on a desktop, run `godot --path . -- --mobile-preview`.

Portable export presets: Android ARM64, Android ARMv7, Android x86_64 and Windows x64. The Windows preset embeds the game data and includes the BTB icon and version information; configuring Godot's Windows resource editor may be required for custom resource export. Android release packages require private release signing; never add signing credentials to the repository.

## Verification

```sh
godot --headless --editor --import --path .
XDG_DATA_HOME=/tmp/bell-game-qa godot --headless --path . --script qa/test_game.gd
XDG_DATA_HOME=/tmp/bell-wallet-qa godot --headless --path . --script qa/test_combo_skins.gd
XDG_DATA_HOME=/tmp/bell-haptics-qa godot --headless --path . --script qa/test_haptics.gd
XDG_DATA_HOME=/tmp/bell-levels-qa godot --headless --path . --script qa/test_levels.gd
XDG_DATA_HOME=/tmp/bell-hard-qa godot --headless --path . --script qa/test_levels.gd -- --all-hard
```

Additional QA covers first-launch behavior, saved difficulty slots, audio controls, animation timing, desktop controls, moving platforms, wind and bats. Use separate isolated user-data directories for each QA script. The source update passed 53 gameplay checks, 138 campaign checks, 35 wallet cleanup checks, and 31 haptics checks, including all 90 floors on Hard. Desktop captures can be generated with `qa/test_desktop.gd` in an appropriate graphical environment. Exported binaries should be tested on target hardware before calling them production-verified.

## Credits

Developed by AK Games. Original game art and reference sprites are retained; the soundtrack and effects are composed for Bell Tower Bounce. Built with Godot Engine. Font license files are included in `art/`.
