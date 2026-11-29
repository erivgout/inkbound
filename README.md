# Inkbound: Paper Wars

A playable, Android-focused Godot lane-defense game inspired by the broad mechanics of Cartoon Wars 2. All characters, graphics, music, sound, setting, text and progression data are original. This is an independent game, not a reproduction of the commercial game's content or balance.

![Gatekeeper slam warning: troop cards, ink gauge, hero skill and the marked ground the boss is about to hit](docs/screenshots/battle-boss-telegraph.png)

Version **0.3.0**. See the [release notes](docs/RELEASE_NOTES_v0.3.0.md) for what changed and [verification](docs/VERIFICATION.md) for what was and was not checked.

## Play in a browser (iPhone included)

**<https://erivgout.github.io/inkbound/>**

On an iPhone, open the link in Safari, then use **Share → Add to Home Screen** to launch it like an app, and hold the phone sideways. Progress is stored by the browser: clearing website data erases it, a home-screen copy may keep a separate save from the Safari tab, and Safari can delete data for sites left unvisited. The web version has no vibration and no master volume limiter. It has not been tried on a real iPhone; see [verification](docs/VERIFICATION.md).

## Play on Android or Windows

The v0.3.0 builds are attached to the GitHub release: `inkbound-0.3.0-debug.apk` for Android and `Inkbound-0.3.0-windows-x64.zip` for Windows (a single `Inkbound.exe`, no installer). They are not stored in the repository; `builds/` is ignored.

The APK supports ARM64 and ARMv7, Android 7.0 / API 24 or newer, OpenGL ES 3, landscape orientation, and works offline. Only the vibration permission is requested. It is a debug build signed with a new debug key, so a phone that still has the v0.2.0 APK installed must uninstall it first (which removes that save). The Windows build is unsigned, so SmartScreen may warn on first run; play with the mouse.

On first start the camp screen offers one-tap **March** to the next stage, and the first battle explains the controls.

## What is in the game

**Lane battles.** Scrolling, animated combat between two keeps. Spend *ink* (the battle resource) on troops and spells, aim the ballista, deploy a hero, and keep an eye on warnings the game gives before every hazard and boss strike.

- **42 campaign stages in seven regions**, each introducing one mechanic: the Paper Fields (the basics), Bramble Frontier (briars), the Ashen March (ember vents), Frostfold Pass (blizzards), the Hollow Citadel (ward pylons), the Drowned Archive (tides) and the Cinder Throne (rift gates). Objectives vary: storm the stronghold, survive, break structures, escort a supply wagon, defeat a boss. Replay stages for gold and a three-star rating.
- **Seven bosses**, one at the end of every region: the Gatekeeper, Thorn Matron, Pyre Marshal, Rime Sovereign, Hollow Regent, Inkmaw and Cinder Warlord. Each marks the ground before it strikes, then opens a window where it takes extra damage.
- **80 unit variants**: 16 classes with five evolution tiers, each with its own look (see "Evolution looks" below). Equip six at a time.
- **Six heroes** with distinct stats and abilities, experience, levels and allocatable power, vitality and agility points. Levelling also teaches abilities (see Hero abilities below).
- **20 spells** with five upgrade levels each (three equipped), six permanent fortress tracks of 20 levels, five temporary ink-well upgrades per battle, and **24 equipment items** in four slots.
- **Battle speed**: 1x, 2x or 3x. The game drops to 1x for as long as a warning is on screen, so a telegraph is never shorter than it was at normal speed.
- **Quick** siege, endless **Hell**, three **Special** missions, and the two modes below.

**Ink Trial.** The hero mode, rebuilt: take direct control of one hero through five rounds of foes from two gates, then duel the Blotted King (three phases). Every attack shows a red zone first; dodging just before impact is a perfect dodge. Each hero plays differently: Ash combos and rolls, Wren draws a bow and backflips, Ember sets foes alight and blinks, Flint guards and parries, Nyx dashes through foes and stabs from behind, Sol rises over ground attacks and dives. Pick one of three boons between rounds. Tiers 1 to 30 open as you win; runs are graded C to S and three mastery goals per hero pay gold.

**Hero abilities.** Every hero learns five abilities as they level, in lane battles and in the Ink Trial: a passive that changes how they fight (level 2), an upgrade to their skill (4), a new ability with its own button (7), a reaction that triggers by itself (11) and a mastery that deepens the others (16). Unlocks are automatic and follow the hero's level, so a saved hero already at level 12 has the first four. Experience goes to the lead hero in every mode and a level costs level times 100. A campaign win pays 30 plus 3 per foe defeated plus 70 (about 130 in stages 1 to 6, 320 in stages 7 to 20 and 390 after that), an Ink Trial win about 240 and a Boss Rush run 40 per boss felled plus 2 per foe. Playing the campaign with one hero, the scripted veteran reached level 2 after stage 1, level 4 after stage 5, level 7 after stage 11, level 11 after stage 21 and level 16 after stage 38.

| Hero | Level 2 | Level 4 | Level 7 (own button) | Level 11 | Level 16 |
|---|---|---|---|---|---|
| Ash | Finisher | Cyclone | War banner | Unbroken | Warlord |
| Wren | Hunter's mark | Pinning rain | Snare trap | Parting shot | Deadeye |
| Ember | Kindling | Wildfire | Cinder wall | Pyromania | Twin nova |
| Flint | Ironhide | Warding rally | Shield toss | Bastion heart | Last bastion |
| Nyx | Assassin's edge | Afterimage | Vanish | Phantom | Executioner |
| Sol | Warm light | High noon | Flare | Feather aegis | Zenith |

The same unlock does the same thing in both modes, expressed for the mode: the Heroes tab of the Armory shows the track (learned, next, locked) with the lane and Ink Trial text of each, a level-up announces what it unlocked on every result sheet, and the Ink Trial explains new abilities once before the first round. Definitions, numbers and text are in `scripts/hero_kit.gd`; the lane rules are `scripts/hero_lane.gd` and the Ink Trial rules `scripts/hero_battle.gd`. To balance the campaign and the Ink Trial against the abilities, later campaign stages carry a small enemy multiplier (`Content.PRESSURE`) and Ink Trial tiers above 8 grow slightly faster (`HeroBattle.KIT_PRESSURE`).

**Boss Rush.** Once you have beaten two region bosses, fight the bosses you have beaten back to back with the army you built. Health, ink, cooldowns and survivors carry over, with a short rest between fights. Cash out between fights or push on; falling keeps 60 percent of the bank, clearing the lineup adds a 25 percent bonus.

**Chronicle.** A codex of 58 entries: units, heroes, foes, structures, hazards and bosses. An entry is written down the first time you meet it; until then it shows a hatched silhouette and a one-line rumour of where to find it. Each entry says what it does and how to deal with it, and briefings link straight to the foes of the stage.

**Evolution looks.** Every class changes as it evolves, and differently: a Scribble grows from a paper hat and pencil sword to a plumed gold-and-crimson swordsman with a radiant blade, a Stonekin from a mossy boulder to a crystal-veined titan, a Kite Rider from a paper diamond to a star-kite, a Stormwing from a wyrmling to a storm wyrm (outfit, headgear, weapon, mount or machine, and silhouette all change; the Cinder Host evolves in its own jagged ember style). The Armory shows the current and the next look beside the price, Evolve plays a short skippable reveal (a static before and after with Reduced effects), and the Chronicle lets you page through the tiers you have reached.

**Look and sound.** Paper-cut characters with a shared skeleton and per-class animation, region scenery and weather, a hand-built interface (a bound chronicle on a bookcloth desk, set in IM Fell English and Atkinson Hyperlegible), five music themes, about 190 sound-effect files and short haptic pulses. Every sound and every music track is synthesized from source by the scripts in `tools/`; no samples are used.

**Everything else.** Local records, atomic JSON saves with backup recovery, pause and application-background pausing, and settings for sound effects, music, vibration and reduced effects. No account, no ads, no network access.

## Controls

### Lane battles

| Action | Touch |
|---|---|
| Deploy troops | Tap a troop card (it says Ready, Wait, Need or Army full) |
| Cast a spell | Tap a spell button; area spells use the aim mark |
| Grow ink income | Tap Grow ink |
| Deploy the hero / use its skill / use its extra ability (level 7) | Tap the green hero buttons: the hero card becomes the extra ability once the hero is deployed |
| Aim the ballista and area spells, then fire | Tap the battlefield, then Fire |
| Pan the battlefield | Swipe the field, or tap the edge arrows |
| Follow the hero | Tap the eye button |
| Battle speed | Tap the speed button (1x, 2x, 3x) |
| Pause | Upper-left pause button, or Android Back |

Keyboard (editor and desktop builds): `1` to `6` deploy troops, `H` hero, `Q` hero skill, `R` extra ability, `B` ballista, `Esc` pause.

### Ink Trial

| Action | Touch | Keyboard |
|---|---|---|
| Move | Hold the left or right arrow | `A` / `D` or the arrow keys |
| Attack | Hold Attack (hold or tap depending on the hero) | `Space` |
| Dodge (Flint: guard, hold) | Dodge button | `Shift` or `E` |
| Hero skill | Skill button once its gauge is full | `Q` |
| Extra ability (from level 7) | The button beside Skill; it recovers on its own, no ink | `R` |
| Choose a boon | Tap Take | `1` to `3` |
| Pause | Pause button | `Esc` |

Both thumbs work at once: move with one, attack or dodge with the other.

## Open and build

Open `project.godot` in Godot 4. The project was built and tested with **Godot 4.7.2** (Compatibility renderer). Run the main scene with F5. No plugins or third-party scripts are required.

Three export presets are configured: `Android` (version name 0.3.0, version code 3), `Windows Desktop` (x86_64, game data embedded in the exe) and `Web` (single-threaded, installable as a web app; the published copy is the export folder pushed to the `gh-pages` branch). All need matching Godot export templates; Android also needs Java 17, the Android SDK (platform-tools and build-tools) and a debug keystore set in Editor Settings:

```sh
mkdir -p builds/windows
godot --headless --editor --path . --import --quit
godot --headless --path . --export-debug Android builds/inkbound-debug.apk
godot --headless --path . --export-release "Windows Desktop" builds/windows/Inkbound.exe
mkdir -p builds/web
godot --headless --path . --export-release "Web" builds/web/index.html
```

Publishing to Google Play requires your own release signing key and an AAB/Gradle export setup; neither store publication nor credentials are included. See [Godot's Android export guide](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html).

## Tests

Everything runs from Godot; there is nothing else to install. Add `--audio-driver Dummy` if you do not want game audio to play during runs. Test profiles use separate save files.

```sh
godot --headless --path . --import --quit                      # once, so resources are imported
godot --headless --path . --script tests/test_runner.gd        # core rules, saves, spells, heroes, modes
godot --headless --path . --script tests/opening_chapter.gd    # stages 1-6 and the Gatekeeper
godot --headless --path . --script tests/ui_smoke.gd           # every screen, armory page and battle mode
godot --headless --path . --script tests/chronicle.gd          # the codex
godot --headless --path . --script tests/boss_rush.gd          # Boss Rush rules and a scripted run
godot --headless --path . --script tests/speed.gd              # battle speed
godot --headless --path . --script tests/economy.gd            # gold per minute across modes
godot --headless --path . --script tests/audio.gd              # sound files, mixer, music director, haptics
godot --headless --path . --script tests/hero_mode.gd          # Ink Trial (a few minutes with balance runs)
godot --headless --path . --script tests/hero_kit.gd           # every hero unlock in both modes, saves, determinism (add -- quick to skip the sims)
godot --headless --path . --script tests/campaign.gd -- quick  # all 42 stages without the long simulations
godot --headless --path . --script tests/campaign.gd           # full campaign simulations (several minutes)
```

Screenshots are rendered by scripts that need a window (not `--headless`) and write PNGs under `builds/`: `tests/capture_ui.gd`, `capture_battle_ui.gd` and `capture_lore_ui.gd` (into `builds/ui-after/`), plus `capture_screens.gd`, `capture_campaign.gd`, `capture_features.gd`, `hero_capture.gd`, `capture_hero_kit.gd` (into `builds/hero-kit/`) and `art_sheets.gd`.

The suites check mechanics and run scripted players. They do not measure whether the game is fun, and the sound is verified numerically only (see [verification](docs/VERIFICATION.md)).

### Regenerating the audio

All sound and music are rebuilt from source with Godot:

```sh
godot --headless --path . --script tools/generate_audio.gd                 # everything (a few minutes)
godot --headless --path . --script tools/generate_audio.gd -- sfx          # sound effects only
godot --headless --path . --script tools/generate_audio.gd -- music        # music loops only
godot --headless --path . --script tools/generate_audio.gd -- boss_telegraph menu   # named files
godot --headless --path . --import --quit                                  # then re-import
```

The output is deterministic (same source, same bytes) and lands in `assets/audio/sfx/` and `assets/audio/music/`. The recipes are in `tools/sfx_recipes.gd`, `tools/sfx_recipes_b.gd` and `tools/music_recipes.gd`; the synthesizer is `tools/synth.gd`.

## Project layout

| Path | Responsibility |
|---|---|
| `scripts/content.gd` | Unit, hero, spell, upgrade, equipment and opening-stage definitions |
| `scripts/campaign_data.gd` | Regions, stages 7 to 42, foes, hazards, boss state machines and briefings |
| `scripts/battle.gd` | Deterministic, fixed-step lane combat model (no drawing) |
| `scripts/hero_battle.gd` | The Ink Trial: hero kits, foes, rounds, boons, the Blotted King |
| `scripts/hero_kit.gd`, `scripts/hero_lane.gd` | What heroes learn as they level: the unlock tracks (data, numbers, text) and their rules in lane battles |
| `scripts/boss_rush.gd` | Boss Rush rules: lineup, carry-over, rests, payouts |
| `scripts/chronicle.gd` | Codex entries, text and unlock rules |
| `scripts/profile.gd` | Purchases, progression, validation, atomic saves |
| `scripts/main.gd` | Navigation, input, battle loop, app lifecycle |
| `scripts/audio.gd` | Mixer, sound director, music switching, haptics |
| `scripts/ui/` | The interface kit and screens (`ui.gd`, `ink_box.gd`, `ink_button.gd`, `ink_gauge.gd`, `menus.gd`, `army.gd`, `battle_hud.gd`); see [the design system](docs/UI_DESIGN.md) |
| `scripts/chronicle_screen.gd`, `scripts/rush_screen.gd` | The Chronicle and Boss Rush screens |
| `scripts/art*.gd` | Procedural artwork: canvas and rig, units, heroes, bosses, foes, hazards, region scenery, effects |
| `tools/` | Audio synthesis (`generate_audio.gd`, `synth.gd` and the recipe files) |
| `tests/` | Test suites, scripted players (`campaign_bot.gd`, `hero_bot.gd`) and capture scripts |
| `assets/fonts/` | IM Fell English, Atkinson Hyperlegible and one DejaVu face; licences included |
| `assets/audio/` | Generated sound effects and music, kept in the project so it runs without regenerating |
| `docs/` | Design system, development plan, release notes, verification, screenshots |
| `export_presets.cfg` | Android export settings |

Progress lives in Godot's application-specific `user://campaign.json`, with `.bak` and temporary-write siblings. Completed progression is saved; an interrupted battle is not serialized and restarts after the app process is killed. Replays grant gold, so no purchases or ads are necessary.

## Scope and limits

- **Not tested on a phone for this version.** The only physical-device check on record is the v0.1.0 smoke test described in [verification](docs/VERIFICATION.md). Touch handling, performance on lower-end hardware, haptic feel, thermal behaviour and long sessions are unverified for v0.3.0.
- **The v0.3.0 builds are checked only as packages.** The APK's signature and manifest were verified and the Windows exe was started and run for a few seconds without errors; neither was played through, and the APK was not installed on a device.
- **Nobody has listened to the new audio.** It is checked numerically (levels, clipping, loudness balance, loops, mixer behaviour), not by ear.
- **Hero abilities are balanced for one scripted hero and spot-checked for the rest.** The campaign simulation plays Ash; the other five heroes' lane and Ink Trial numbers (all in `Kit.N`, `scripts/hero_kit.gd`) were tuned against short scripted runs and may need retuning after real play.
- **Balance comes from scripted players, not people.** The campaign, Ink Trial and Boss Rush figures in [verification](docs/VERIFICATION.md) show that authored content is completable and where scripted strategies fail; they say nothing about how a first-time player finds it. The scripted Boss Rush run does not clear the full lineup.
- The 80 unit variants are 16 illustrated classes with stat tiers, not 80 individual drawings. Region scenery is procedural.
- No online leaderboards, store publishing configuration, battle checkpoint saves or localisation.
- This implements the feature categories of the reference game's published descriptions with new content. It does not include that game's copyrighted assets, story, roster, missions, enemy behaviour or item values.

See [the development plan](docs/DEVELOPMENT_PLAN.md) for what is delivered and what remains, and the release notes for [v0.3.0](docs/RELEASE_NOTES_v0.3.0.md) and [v0.2.0](docs/RELEASE_NOTES_v0.2.0.md).

## References and attribution

Reference descriptions: [Cartoon Wars 2 feature listing](https://www.metacritic.com/game/cartoon-wars-2/details/), [archived publisher app description](https://www.apkmirror.com/apk/gamevil/cartoon-wars-2/cartoon-wars-2-1-1-2-release/cartoon-wars-2-1-1-2-android-apk-download/). These were used for feature scope, not as a source of art, audio or code.

Fonts bundled in `assets/fonts/` (details and licences in that folder):

- **IM Fell English** (roman and italic), copyright 2010 Igino Marini, SIL Open Font License 1.1: titles and flavour text.
- **Atkinson Hyperlegible** (regular and bold), copyright 2020 Braille Institute of America, SIL Open Font License 1.1: all functional text.
- **DejaVu Sans Bold** (`bold.ttf`), Bitstream Vera licence: used only for the floating combat popups in the Ink Trial.
