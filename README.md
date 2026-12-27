# Gloomwick

A top-down action adventure about relighting a town swallowed by fog. Built with Godot 4.7 (GDScript, Compatibility renderer) for Android in landscape with touch controls; keyboard, mouse and gamepad work on desktop.

## Run

```sh
godot --path .                                   # desktop (title scene)
godot --path . -- --touch                        # desktop with the touch controls forced on
godot --path . -- --no-touch                     # desktop with the touch controls forced off
```

Controls: WASD / arrows / left stick to move, J / left click / X to swing the pole, K / right click / Y for the lantern flare, Space / A to dash, E / B to interact, Esc / Start / the system back button to pause.
A picture-based HOW TO PLAY page (one line per control, sprites for the rules) is available from the title screen and the pause menu; on a phone it shows the same button art the game uses. Touches are never treated as mouse clicks, so tapping the screen never swings the pole.

Touch controls (Android, landscape): a fixed joystick bottom-left and four round action buttons on the right with normal, pressed and disabled art from the controls pack (`art/controls`): Swing, Flare, Dash and Use. Use only appears next to a lamp, brazier or Maren; Dash and Flare grey out while cooling down, and Flare also under 25 oil. Swing turns you toward the nearest enemy within 32 px. The viewport stretches with aspect `expand`, so wide phones see more of the town instead of black bars, the Android back button pauses, and leaving the app saves and pauses too.

Open gates are lit, glow, bounce a gold arrow and announce `GATE OPEN!` the first time each one opens. Walking into the boss pushes you back out of his body instead of hurting you; his slams and the soot ring still do.

## Tests

Headless logic tests (maps, tileset collision, district building, player states and timings, lamps and gates, combat, pickups, every enemy, flare and oil, save data, the full game flow including death, rest, boss and victory):

```sh
godot --headless --path . res://tests/run_tests.tscn
```

The runner prints one line per check and exits with code 1 if anything failed.

## Screenshots

Needs a display (Xvfb works). Writes a numbered set of PNGs to the output folder:

```sh
DISPLAY=:99 godot --path . --display-driver x11 --rendering-driver opengl3 \
  res://tests/screenshot_run.tscn -- --out=docs/screenshots/desktop --no-touch
DISPLAY=:99 godot --path . --display-driver x11 --rendering-driver opengl3 \
  res://tests/screenshot_run.tscn -- --out=docs/screenshots/touch --touch
DISPLAY=:99 godot --path . --display-driver x11 --rendering-driver opengl3 --resolution 1600x720 \
  res://tests/screenshot_run.tscn -- --out=docs/screenshots/wide --touch
```

Reference sets live in `docs/screenshots/desktop`, `docs/screenshots/touch` and `docs/screenshots/wide` (a 20:9 phone, so a 400×180 viewport); the original map pictures are in `docs/maps`.

## Android build (phone APK)

Requirements: Godot 4.7 export templates for Android, an Android SDK with build-tools, and a JDK. The paths are configured in Godot's editor settings. The `Android APK` preset is the plain exporter: it builds `arm64-v8a` and `armeabi-v7a` into one APK (package `com.gloomwick.game`, immersive mode, landscape), debug-signed with `~/.android/debug.keystore` (user `androiddebugkey`, password `android`, credentials in `export_presets.cfg`), so it installs straight over an earlier test build. That is the build to hand to a phone.

```sh
godot --headless --path . --import
godot --headless --path . --export-release "Android APK" build/gloomwick-1.2.0.apk
```

The APK filename carries the version (`build/gloomwick-<version>.apk`). To release a new version, bump `config/version` in `project.godot`, `version/name` and `version/code` (Android needs a higher code to install over the old build) in `export_presets.cfg`, and update `export_path` to match. Verify with `aapt2 dump badging build/gloomwick-1.2.0.apk` and `apksigner verify build/gloomwick-1.2.0.apk` from the SDK's build-tools. Drop `armeabi-v7a` in the preset to halve the file size for arm64-only distribution. The Google Play bundle comes from the separate `Android` preset (Gradle build).

## Art

`tools/make_ui_art.py` (Python 3 with Pillow) draws the open-gate tile in `art/tiles.png`; run `python3 tools/make_ui_art.py` to regenerate it. `art/controls` holds the touch control sprites from the designer's controls pack (joystick base and knob, Swing/Dash/Flare/Use in normal, pressed and disabled states, pause); the Act 2 tile sheets from the same pack wait in `docs/art_pack` until Act 2 is built.

## Sounds

All 26 effects are synthesized from scratch by `tools/make_sfx.py` (Python 3, standard library only, deterministic). Run `python3 tools/make_sfx.py` to regenerate `audio/*.wav`; `tools/Make_sfx_report.md` lists every effect with its recipe and loudness.

## Layout

- `scenes/`, `scripts/` — game scenes and scripts. `scripts/game.gd` is the autoload that owns run state, saving, scene flow and the sfx pool; `scripts/district_builder.gd` turns the ASCII maps in `scripts/districts.gd` into tiles, lamps, gates, enemies and the boss; enemies live in `scripts/enemies/` with their numbers in `resources/stats/*.tres`; UI in `scenes/ui/` and `scripts/ui/`.
- `art/`, `audio/`, `fonts/` — assets. `fonts/PressStart2P-Regular.ttf` is licensed under the OFL (see `fonts/OFL.txt`).
- `tools/` — asset generators (`make_sfx.py` for the sounds, `make_ui_art.py` for the gate tile).
- `tests/` — headless test runner (`run_tests.gd`, with `ui_checks.gd` for the menus and touch input) and screenshot driver (excluded from the export).
- `docs/` — map references and screenshots (excluded from the export).
