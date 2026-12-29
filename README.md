# Gloomwick

A top-down action adventure about relighting a town swallowed by fog, in two acts: the town above and the crypts below the bell tower. Built with Godot 4.7 (GDScript, Compatibility renderer) for Android in landscape with touch controls; keyboard, mouse and gamepad work on desktop.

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

The title screen lists Continue above New Game, and only once the save holds progress (a district beyond the first, a lit lamp, a rest, an open gate, embers, an upgrade, a death or a minute of play); without it New Game starts straight away instead of asking to erase anything.

## Act 2: Below the Bells

Felling the Gloom King in the Bell Tower no longer ends the game: his death opens the way down, and five more districts follow. Each greets you with a one-line hint as a toast, and the Shadow King waits at the end.

- **Crumbling Crypt** (district 6): the sandstone floor over the water shakes for 0.6 s when you step on it, then breaks. A tile breaking under you costs a heart and puts you back on the last solid tile; the tile returns after 6 s. Gloomhounds treat broken tiles as water, Motes float over everything.
- **Sunken Vault** (7): walk into one of the round rocks for 0.25 s and it slides one tile; rocks stop at walls, water, lamps, plates' gates and other rocks, and a Gloomhound that charges one gets dizzy. The gate needs a rock on each of the three pressure plates and all three lamps lit. Rocks are not saved.
- **Bell-Ringer's Cellar** (8): four braziers start cold. Hold Use for a second to light one; it burns for 30 s, flickering and ticking through the last 5, and standing by a lit brazier refills your oil. The gate opens while all four burn at once and stays open after that.
- **Lantern Locks** (9): lamps 1 to 4 each lower a wooden bridge for good. A bridge is water until its lamp is lit and stays down afterwards, even if the lamp is snuffed or you leave the district. The gate needs all four lamps.
- **The Last Toll** (10): no gate, five waves from the four corners after a 1 s warning ring: six Motes; three Gloomhounds; four Motes with two Snuffers that go for the braziers; an Alpha Gloomhound with two Motes; and finally the Shadow King. A cleared wave heals 2 and gives you 5 s; dying restarts the current wave. The Alpha is a 1.5x red Gloomhound with 10 health that charges twice in a row. The Shadow King (40 health, dark red) slams, casts a soot ring, summons Motes and rests for 1.8 s, and can only be hurt while resting; under 20 health he slams three times in a row. Beat him for the victory screen: "The bell under the town goes quiet. Gloomwick sleeps with the lights on."

## Tests

Headless logic tests (maps, tileset collision, district building, player states and timings, lamps and gates, combat, pickups, every enemy, flare and oil, save data, Act 2's crumbling floor, rocks and plates, braziers, bridges, waves and the Shadow King, and the full game flow including death, rest, both bosses and victory):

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

Reference sets live in `docs/screenshots/desktop`, `docs/screenshots/touch` and `docs/screenshots/wide` (a 20:9 phone, so a 400×180 viewport); each set has 35 shots, the second showing the title with Continue available and the last fourteen covering Act 2 (shaking and broken floor, a rock on its plate, the lit Cellar, a lowered bridge, the Toll's warning ring and first wave, the resting Shadow King). The original map pictures are in `docs/maps`.

## Android build (Google Play bundle)

The `Android` preset uses the Gradle build to produce an Android App Bundle for Google Play: package `com.balibabu.gloomwick`, label `Gloomwick`, `arm64-v8a` + `armeabi-v7a`, immersive landscape, min SDK 24 and target SDK 36. It is signed with the upload keystore `~/.android/gloomwick-release.keystore` (alias `gloomwick`, credentials in `export_presets.cfg`). Back that keystore up: every later upload to Play must be signed with it.

Requirements: Godot 4.7 export templates for Android (including `android_source.zip`), an Android SDK with platform 36 and build-tools 36.1.0, JDK 17, and the keystore. The paths are configured in Godot's editor settings.

```sh
godot --headless --path . --import
godot --headless --path . --install-android-build-template --export-release "Android" build/gloomwick-1.1.1.aab
```

`--install-android-build-template` unpacks the Gradle project into `android/build/` (git-ignored, skipped when already installed; delete `android/` after a Godot upgrade so it is reinstalled). Verify with `jarsigner -verify build/gloomwick-1.1.1.aab` and `java -jar bundletool-all.jar dump manifest --bundle=build/gloomwick-1.1.1.aab`. For a device test of the same content, derive an APK with `java -jar bundletool-all.jar build-apks --bundle=build/gloomwick-1.1.1.aab --output=build/test.apks --ks=~/.android/debug.keystore --ks-pass=pass:android --ks-key-alias=androiddebugkey`, unzip it and install `universal.apk`.

The filename carries the version (`build/gloomwick-<version>.aab`). To release a new version, bump `config/version` in `project.godot`, `version/name` and `version/code` (Play needs a higher code for every upload) in `export_presets.cfg`, and update `export_path` to match. For a plain sideload APK instead of a bundle, set `gradle_build/export_format` to `0` and export to a `.apk` path.

## Android build (phone APK)

For a build to hand to a phone, use the second preset, `Android APK`: it skips Gradle, packages `com.gloomwick.game` (so it installs over earlier test builds), and debug-signs with `~/.android/debug.keystore` (user `androiddebugkey`, password `android`, in `export_presets.cfg`). It is about a fifth of the universal APK and needs no bundletool:

```sh
godot --headless --path . --export-release "Android APK" build/gloomwick-1.3.1.apk
```

Bump `version/code`, `version/name` and `export_path` in that preset together with the `Android` one.

## Art

`tools/make_ui_art.py` (Python 3 with Pillow) draws the open-gate tile in `art/tiles.png`; run `python3 tools/make_ui_art.py` to regenerate it. `art/controls` holds the touch control sprites from the designer's controls pack (joystick base and knob, Swing/Dash/Flare/Use in normal, pressed and disabled states, pause). The Act 2 tiles from the same pack are in use: `art/crumble.png` (solid, shaking and broken floor) and `art/plate.png` (pressure plate up and down); bridges reuse the Drowned Gardens' plank tiles.

## Sounds

All 34 effects are synthesized from scratch by `tools/make_sfx.py` (Python 3, standard library only, deterministic). Run `python3 tools/make_sfx.py` to regenerate `audio/*.wav`; `tools/Make_sfx_report.md` lists every effect with its recipe and loudness. Act 2 added the floor shake and break, the rock scrape, the plate clack, the bridge planks, the warning puff, the brazier tick and the wave horn.

## Layout

- `scenes/`, `scripts/` — game scenes and scripts. `scripts/game.gd` is the autoload that owns run state, saving, scene flow and the sfx pool; `scripts/district_builder.gd` turns the ASCII maps in `scripts/districts.gd` into tiles, lamps, gates, enemies and the bosses; `scripts/puzzle_objects.gd` (with `crumble_tile.gd`, `pushable_rock.gd`, `pressure_plate.gd`) owns the Act 2 floor, rocks, plates and bridges, `scripts/wave_director.gd` runs The Last Toll, and `warning_puff.gd` is its spawn marker; enemies live in `scripts/enemies/` with their numbers in `resources/stats/*.tres`; UI in `scenes/ui/` and `scripts/ui/`.
- `art/`, `audio/`, `fonts/` — assets. `fonts/PressStart2P-Regular.ttf` is licensed under the OFL (see `fonts/OFL.txt`).
- `tools/` — asset generators (`make_sfx.py` for the sounds, `make_ui_art.py` for the gate tile).
- `tests/` — headless test runner (`run_tests.gd`, with `ui_checks.gd` for the menus and touch input and `act2_checks.gd` for Act 2) and screenshot driver (excluded from the export).
- `docs/` — map references and screenshots (excluded from the export).
