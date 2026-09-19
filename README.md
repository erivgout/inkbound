# Inkbound: Paper Wars

A playable, Android-focused Godot lane-defense game inspired by the broad mechanics of Cartoon Wars 2. All characters, graphics, music, setting, and progression data are original. This is an independent first version, not an exact reproduction of the commercial game's content or balance.

![Inkbound battlefield with troop deployment, a hero, and a defensive ballista](docs/screenshots/battle.png)

## Play on Android

Download **`inkbound-debug.apk`** from the repository's **Releases** page. Local builds are written to `builds/inkbound-debug.apk`; build artifacts are distributed as release assets rather than committed to Git. Copy the APK to an Android phone, open it, and allow installation from the file app if Android asks. The build supports ARM64 and ARMv7 devices, Android 7.0/API 24 or newer, with OpenGL ES 3. It uses landscape orientation and works offline. Only vibration permission is requested.

Open **Inkbound** → **To the front** → **01** → **March to battle**. The introductory overlay explains the controls. Start with troops and the hero, upgrade the ink well to increase mana generation, and use the ballista against clusters of enemies.

## Included

- Scrolling, animated lane combat; friendly and hostile keeps; melee, ranged, flying, anti-air, armored, healing, and splash-damage units.
- 30 campaign battles across five named regions, escalating enemy ranks, boss spawns, replayable stages, gold rewards, and three-star ratings.
- **80 unit variants:** 16 original classes with five stat-based evolution tiers. Equip up to six classes at once. Tiers share class artwork with size variation; they are not 80 individually illustrated characters.
- **Six heroes** with distinct stats and active abilities, persistent experience, leveling, and allocatable power/vitality/agility points. Hero mode offers direct movement and attack controls.
- **20 spells**, five upgrade levels each, three equipped slots, individual mana costs and cooldowns.
- Six permanent fortress/army upgrade tracks, **20 levels each**; five temporary mana-well upgrades per battle.
- **24 equipment items** across four slots, with actual combat/economy bonuses.
- Campaign, Quick siege, endless Hell, three Special challenges, and Hero missions.
- Local records; atomic JSON saves with backup recovery; pause/resume; application-background pausing; music, effects, vibration, and reduced-effects settings.
- Original vector-style procedural art, animated fighters, projectiles, spell effects, a synthesized music loop, and nine synthesized effects.

## Controls

| Action | Touch |
|---|---|
| Deploy troops | Tap a unit card when affordable |
| Increase mana income | Tap Ink Well |
| Deploy hero / use ability | Tap the two hero controls |
| Aim ballista / area spell | Tap the battlefield, then the action |
| Pan battlefield | Swipe the field or tap edge arrows |
| Follow hero | Tap Hero Cam |
| Hero mode movement / attack | Hold the left/right and attack controls together |
| Pause | Upper-left pause button or Android Back |

Editor-only convenience controls also work: `1–6` deploy, `H` hero, `Q` ability, `B` ballista, `A/D` or arrows move, `Space` attacks in Hero mode, `Esc` pauses.

## Open and build

Open `project.godot` in Godot 4. The project was built and tested with the installed **Godot 4.7.2**. Press **F6/F5** to run. No plugins or third-party scripts are required.

The `Android` export preset is configured. With matching Godot Android export templates, Java 17, and the Android SDK configured in Editor Settings:

```sh
mkdir -p builds
godot --headless --editor --path . --import --quit
godot --headless --path . --export-debug Android builds/inkbound-debug.apk
```

The debug APK can be installed over this development version. Publishing to Google Play requires your release signing key and an AAB/Gradle export setup; neither store publication nor credentials are included. See [Godot's Android export guide](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html).

## Verification

```sh
godot --headless --path . --script tests/test_runner.gd
godot --headless --path . --script tests/ui_smoke.gd
```

The combat suite checks roster progression, spending limits, save/reload/backup recovery, loadout restrictions, cooldowns, air targeting, all spells and hero abilities, each mode's win/loss conditions, campaign rewards, and a complete starter-army victory. The UI suite visits every screen and armory page, injects simultaneous touch events, checks pause, and displays results in every mode. Test profiles use separate save files.

## Project layout

| File | Responsibility |
|---|---|
| `scripts/content.gd` | Unit, hero, spell, upgrade, equipment, and stage definitions |
| `scripts/battle.gd` | Deterministic, fixed-step combat model |
| `scripts/profile.gd` | Purchases, progression, validation, atomic saves |
| `scripts/main.gd` | Menus, touch input, battle HUD, audio, app lifecycle |
| `scripts/art.gd` | Original procedural scenery and fighter illustrations |
| `tools/generate_audio.py` | Reproducible original sound synthesis, Python standard library |
| `export_presets.cfg` | Android export settings |

Progress lives in Godot's application-specific `user://campaign.json`, with `.bak` and temporary-write siblings. Completed progression is saved; an interrupted battle is not serialized and restarts after the app process is killed. Replays grant gold, so no purchases or ads are necessary.

## Scope and remaining work

This implements the feature categories in the reference game's published descriptions with new content. It does not include the original game's copyrighted assets, story, exact 80-unit roster, missions, enemy AI, individual item values, or online/Game Center leaderboards. Campaign regions currently share the same battlefield artwork. Quick, Hell, Special, and Hero modes use new rules and balance. Further device coverage, long-term campaign/economy balance, more varied scenery, and authored boss encounters remain production work.

Reference descriptions: [Cartoon Wars 2 feature listing](https://www.metacritic.com/game/cartoon-wars-2/details/), [archived publisher app description](https://www.apkmirror.com/apk/gamevil/cartoon-wars-2/cartoon-wars-2-1-1-2-release/cartoon-wars-2-1-1-2-android-apk-download/). These were used for feature scope, not as a source of art, audio, or code. Bundled DejaVu font attribution is in `assets/fonts/LICENSE.txt`.
