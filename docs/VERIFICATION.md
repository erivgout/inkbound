# Verification

## v0.3.0

Everything below was measured in the final run of this release, after the last code edit: Godot 4.7.2 stable, GDScript, Compatibility renderer, on a Windows desktop with `--audio-driver Dummy` (so nothing was heard). Every suite ran with no `SCRIPT ERROR` or `Parse Error` in its output.

### Suites

| Suite | Final line |
|---|---|
| `tests/test_runner.gd` | `TEST RESULT: 413 checks, 0 failures` (preceded by `Starter balance: won=true time=44.1s kills=9 keep=1400`) |
| `tests/opening_chapter.gd` | `OPENING CHAPTER: 61 checks, 0 failures` |
| `tests/ui_smoke.gd` | `UI SMOKE: all screens (Chronicle, Boss Rush included), all armory pages, five battle modes; 0 failures` (includes the evolve preview, reveal and Chronicle tier picker for all 16 classes) |
| `tests/art_tiers.gd` (new, headless) | `ART TIERS: 7936 figure draws (16 classes x 5 tiers x 2 factions x 12 poses, 3 detail levels, reduced effects, evolve morph); 0 failures` |
| `tests/chronicle.gd` | `CHRONICLE: 5287 checks, 0 failures` |
| `tests/boss_rush.gd` | `BOSS RUSH: 141 checks, 0 failures` |
| `tests/speed.gd` | `SPEED: 35 checks, 0 failures` |
| `tests/economy.gd` | `ECONOMY: 54 checks, 0 failures` |
| `tests/audio.gd` | `AUDIO: 3445 checks, 0 failures (42s)` |
| `tests/hero_mode.gd` | `HERO MODE: 242 checks, 0 failures` |
| `tests/hero_kit.gd` (new) | `HERO KIT: 751 checks, 0 failures` |
| `tests/campaign.gd -- quick` | `CAMPAIGN: 2121 checks, 0 failures` |
| `tests/campaign.gd` (full) | `CAMPAIGN: 2130 checks, 0 failures` |

The chronicle count is 7 higher than before the final review pass because each hazard portrait is now clipped inside its own control, which the suite counts as one more on-screen element per hazard entry. No assertion was removed or loosened; the only edits to tests were new wording in string assertions (below).

### Evolution looks (unit art; no rules changed)

The seeded simulations are unchanged: `Starter balance: won=true time=44.1s kills=9 keep=1400`, 413 + 61 + 2121 checks as above. Nothing cosmetic touches `battle.rng` (poses use only clock and phase waves). `tests/art_tiers.gd` collects script errors raised while drawing with a `Logger` (a failed draw only prints an error), so a broken tier fails the suite.

Design review used `tests/art_sheets.gd` (inspection sheets in `builds/tiers/<kind>-{large,small,anim-league,anim-cinder,field,evolve}.png`; `tierkit:`, `tierfield:`, `evolve:`, `tierdiff`, `heights`, `spans`, `perfr:<rank>:<n>`). Screens: `builds/ui-after/army-units.png`, `army-units-evolve-preview.png`, `evolve-reveal-flash.png`, `evolve-reveal-rest.png`, `evolve-reveal-reduced.png`, `chronicle-unit-tiers.png`, `hud-busy.png`.

**Draw cost** (GDScript time spent issuing draw calls per frame in a live battle scene on this desktop, 45 mixed-class units spread over the screen; the engine's own crowd level of detail is part of the result). Before and after were not measured on equally quiet machines (the before run shared the CPU with other Godot processes, so its absolute numbers are inflated about 30%); the tier 1 to tier 5 ratio is the fairer comparison.

| Scene | Before: tier 1 / tier 5 | After: tier 1 / tier 5 |
|---|---|---|
| 12 units, full detail | 8.5 / 10.5 ms (1.2x) | 6.0 / 8.3 ms (1.4x) |
| 20 units, full detail | 10.8 / 14.4 ms (1.3x) | 7.1 / 12.7 ms (1.8x) |
| 45 units, crowd silhouettes | 8.0 / 11.9 ms (1.5x) | 6.2 / 7.3 ms (1.2x) |
| 90 mixed-tier units (existing `perf` sheet) | 7.7 ms | 8.9 ms |

Per unit (`perfk`, 30 units marching, microseconds): tier 1 140 to 250, tier 5 230 to 420 (Lancer 420, Starcaller 410, Sparkmage 395, Siege Cart 420, Warden 360). Two measured hot spots were removed: concave crowns and wings are now fan-triangulated instead of ear-clipped. Full-detail tier 5 is the costly case (about 1.4 to 1.8x tier 1 per screen); a screen of 45 tier 5 units uses the crowd silhouettes and costs about the same as before.

**Tier separation** (`tierdiff`: share of a figure's pixels that differ between neighbouring tiers, HUD-card size): tier 1 to 2 is the closest pair, 14 to 43 percent (lowest: Cinder Field Medic 13.9, Cinder Lancer 14.6, League Stonekin 17.1, Cinder Starcaller 18.2, League Field Medic 18.4); tier 2 to 3 is at least 38 percent (Cinder Stonekin 38, Cinder Lancer 45) and the higher pairs 52 to 95. At crowd level 2 the least different neighbours are 8 to 13 percent (Cinder Ironwalker 1 to 2: 8.1, Cinder Stonekin 8.8 and 11.6, Cinder Starcaller 12.9), where only a crest, collar and banner change. The Cinder Field Medic and Lancer tier 1 to 2 steps are the weakest at card size and were not fixed.

### Balance evidence (scripted players only)

- **Campaign, full run** (with hero abilities; the scripted veteran now levels Ash from battle experience, see below). 127 simulated battles printed by `tests/campaign.gd`. The *balanced* strategy (evolves units, buys upgrades with earned gold only, no injected resources) played all 42 stages with seeds 4 and 5 and **won 84 of 84**. Per region, mean keep health at the end of a win and the lowest single result: Paper Fields 100% / 100%, Bramble Frontier 100% / 100%, Ashen March 76.7% / 26.6%, Frostfold Pass 83.3% / 52.7%, Hollow Citadel 87.7% / 68.3%, Drowned Archive 89.7% / 63.8%, Cinder Throne 82.8% / 64.1%. Mean battle time 53 to 141 seconds. The two weaker strategies still fail as designed: *no spending* first loses at stage 13 and *fortress upgrades only* first loses at stage 27.
- **Opening chapter.** 36 simulated stage 1 to 6 runs (two strategies, three seeds) all won, as in v0.2.0. Starter army: victory in 44.1 simulated seconds, 9 enemies, keep 1400.
- **Ink Trial** (`tests/hero_mode.gd`, scripted player in `tests/hero_bot.gd`, 6 seeds per row):

  | Tier 1, level-1 hero | Expert | Average | Mean clear time | Hits taken per run |
  |---|---|---|---|---|
  | Ash | 100% | 33% | 136 s | 10.8 |
  | Wren | 100% | 83% | 116 s | 3.8 |
  | Ember | 100% | 83% | 104 s | 3.0 |
  | Flint | 66% | 50% | 198 s | 30.8 |
  | Nyx | 100% | 100% | 139 s | 8.7 |
  | Sol | 83% | 66% | 148 s | 15.5 |

  Fixed level-1 hero, all six heroes, 4 seeds, expert play: tier 1 won 23 of 24, tier 12 won 5 of 24. With levelled heroes (level 1 + 0.55 per tier, expert play, 4 seeds): tier 6 at level 3 won 100% for Ash, Wren, Nyx and Sol, 75% for Flint and 50% for Ember; tier 10 at level 5 won 75% Ash, Wren and Ember, 50% Flint, 100% Nyx and Sol; tier 12 at level 7 won 100% for Ash, Wren, Nyx and Sol, 75% Flint, 50% Ember; tier 20 at level 11 the same as tier 12. These now include the abilities the levels teach (below). Flint and Ember are the hardest heroes for the scripted player; whether that matches human experience is unknown.
- **Boss Rush** (`tests/boss_rush.gd`, scripted player, seven-boss lineup): won fights 1 to 4 (stages 6, 12, 18, 24) and **fell in fight 5** (stage 30) with its keep at 0%. Final line of the run: `RUSH run: outcome=fell felled=4/7 time=721 s gold=592`. The scripted player does not clear the full lineup; the rules checks (carry-over, rests, payouts, saves) pass.
- **Audio** (`tests/audio.gd`) checks numbers: every sound file loads, no clipping, RMS inside a sane band, category loudness within 9 dB (median one-shot RMS: Alert -19.9 dB, SFX -23.9 dB, UI -20.6 dB), loops loop, voice limits and the music director's switching. In the simulated battles 108 of 158 named sounds were triggered; interface sounds and rarer moments are checked separately.

### Hero abilities (levels teach abilities in both modes)

What was measured, with the scripted players only. The "before" numbers are a copy of the tree taken before any hero-kit code (same suites, same seeds); the "after" numbers are the final tree.

**Pacing** (the campaign veteran, one hero, seed 4): level 2 after stage 1, 4 after stage 5, 7 after stage 11, 11 after stage 21, 16 after stage 38. Mean experience per campaign battle: 128 in stages 1 to 6, 322 in stages 7 to 20, 389 in stages 21 to 42 (30 plus 3 per foe plus 70 for a win). An Ink Trial win pays about 240 and a Boss Rush run 40 per boss felled plus 2 per foe; all of it goes to the lead hero.

**Level-1 heroes are unchanged.** `Starter balance: won=true time=44.1s kills=9 keep=1400` is identical, the opening-chapter suite (61 checks) is untouched, and the six tier-1 level-1 rows of the Ink Trial table are byte-identical to the baseline.

**Campaign** (balanced strategy, seeds 4 and 5, mean keep health at the end of a win / lowest result):

| Region | Before | After |
|---|---|---|
| 1 Paper Fields | 100.0% / 100% | 100.0% / 100% |
| 2 Bramble Frontier | 100.0% / 100% | 100.0% / 100% |
| 3 Ashen March | 75.4% / 37.1% | 76.7% / 26.6% |
| 4 Frostfold Pass | 77.4% / 55.0% | 83.3% / 52.7% |
| 5 Hollow Citadel | 83.5% / 71.0% | 87.7% / 68.3% |
| 6 Drowned Archive | 94.1% / 85.6% | 89.7% / 63.8% |
| 7 Cinder Throne | 77.4% / 59.0% | 82.8% / 64.1% |

All 84 battles are won before and after, and the suite's own shape checks hold (forgiving first regions, a last region that costs real keep, at least six stages under 75%). Boss Rush is unchanged: `RUSH run: outcome=fell felled=4/7 time=721 s gold=592`, the veteran falls at fight 5.

**Ink Trial** (scripted player, level = 1 + 0.55 per tier, points in power and vitality, 12 seeds; expert / average win rate; the "after" heroes use their techniques):

| Hero | Tier 1 before | after | Tier 10 (level 5) before | after | Tier 20 (level 11) before | after |
|---|---|---|---|---|---|---|
| Ash | 100 / 83 | 100 / 83 | 91 / 50 | 83 / 66 | 91 / 58 | 91 / 50 |
| Wren | 100 / 75 | 100 / 75 | 100 / 66 | 100 / 50 | 100 / 50 | 75 / 25 |
| Ember | 100 / 91 | 100 / 91 | 41 / 8 | 50 / 16 | 58 / 16 | 50 / 50 |
| Flint | 100 / 83 | 100 / 83 | 91 / 83 | 91 / 75 | 41 / 25 | 83 / 33 |
| Nyx | 100 / 83 | 100 / 83 | 100 / 50 | 100 / 83 | 100 / 83 | 100 / 75 |
| Sol | 100 / 83 | 100 / 83 | 66 / 25 | 100 / 91 | 91 / 58 | 100 / 100 |
| Mean | 100 / 83 | 100 / 83 | 81 / 47 | 87 / 64 | 80 / 48 | 83 / 56 |

**What was re-tuned.** Ability numbers first: every number is in `Kit.N` (`scripts/hero_kit.gd`). The campaign veteran (Ash only) found the finisher, banner and unbroken far too strong at first (keep health 90 to 100% from stage 25 on), so the lane numbers were cut roughly in half. The Ink Trial numbers (the `_t` keys, plus Sol's and Nyx's) were cut until the average-skill win rates came back toward the old curve, which made Sol and Nyx the least affected and Ember the most. Two difficulty dials were still needed: `Content.PRESSURE` (a per-stage enemy-strength multiplier for 22 later campaign stages, 1.04 to 1.32, and 0.92 for stage 32 which was a cliff) and `HeroBattle.KIT_PRESSURE` (0.025 per tier above 8, so tier 20 foes carry +30% health and +14% damage on top of the old scaling). The per-level stat scaling is unchanged. Both dials are applied only in the Campaign and Ink Trial modes; Boss Rush, Quick, Hell and Special are untouched.

**Honest limits of the balance work.**
- The campaign simulation is chaotic. Changing the veteran's decision cadence (every 24 or 36 ticks instead of 30) made the *old* game lose 10 of 126 stage runs, so the baseline was tuned to one cadence. With the new kit and the pressure table the same perturbation loses none, but the keep-health curve it produces (mean of regions 3 to 7: 84%) is still higher than the old one at the old cadence (81%); a stage that was a 76% grind may now be a 100% win or a collapse. The table was fitted to the two seeds the suite uses.
- Only Ash is simulated through the whole campaign. The other five heroes were checked on a stage-18 lane battle (level 1, 11 and 16, three seeds: all won, keep health 79 to 100% rising with level) and by direct unit tests, not through all 42 stages.
- The Ink Trial win rates are 12 seeds per cell, so one cell moves by 8 points per run. Ember at tier 10 (50 / 16) and Wren's average play at tier 20 (75 / 25) are the weak spots; Sol (100 / 100 at tier 20) and Nyx are probably still too strong against the scripted player. None of it has met a human.
- The scripted players use the new abilities with simple rules (`tests/campaign_bot.gd` `hero_extra`, `tests/hero_bot.gd` `_technique`). A human will use them better or worse; the numbers say nothing about how they feel.

**Screens and effects.** `tests/capture_hero_kit.gd` renders 46 screenshots into `builds/hero-kit/`: the Heroes tab in six states, the ability sheet, the level-up strips on lane and Ink Trial results, the coaching sheet, the briefing, the trial menu, two Chronicle entries, every hero's extra ability and skill in a lane battle and in the Ink Trial, and a busy lane HUD with a fully unlocked Ash. About twenty of them were opened and fixed (clipped New tags, the level-up strip covering the result buttons, the coaching sheet's chips); the rest were rendered without errors but not each inspected. `capture_ui`, `capture_battle_ui` and `hero_capture` ran with no script error.

**The 15 `ui_smoke.gd` failures seen while this feature was being built were fixed afterwards; the final tree runs `ui_smoke.gd` with 0 failures.** They were the Chronicle folder tabs (48 px tall by design) failing the thumb-size sweep and the tier picker assertions that another engineer's unit-art work added to the Chronicle while this feature was built; they were present before and after the hero screens were added (the hero Chronicle sweep skips the tab buttons for that reason). Every hero-kit assertion, including the new clipping sweeps over the Heroes tab (30 states), ability sheet, level-up results (lane, Ink Trial, Boss Rush), coaching, both HUDs with the extra ability, the briefing, the trial menu and the Chronicle hero entries, passes.

### Visual review

Desktop OpenGL screenshots were rendered with all eight capture scripts (`capture_ui`, `capture_battle_ui`, `capture_lore_ui`, `capture_screens`, `capture_campaign`, `capture_features`, `hero_capture`, `art_sheets`; none printed a script error). In the final review pass every screenshot in `builds/ui-after/` that was on the review list was opened before the fixes, and those a fix touched were opened again afterwards. Of the older sets, a sample was opened (home, battle, heroes, campaign map, briefings, Gatekeeper, Ink Trial HUD, tutorial, draft and results, Boss Rush fight, rest and result, speed, a boss telegraph, a weather region, Chronicle); the other older captures (the `art-*` sheets, the remaining `boss-`, `strike-`, `telegraph-`, `region-` and `hero-attack/dodge/skill-` images) were regenerated but not individually inspected. That pass found and fixed: disabled and cooling-down labels drawn over hatching, locked slips hatched behind their text, a dragon hidden behind the camp card, hazard portraits overflowing the Chronicle seat, a "Leads" stamp covering a hero's weapon, boss portraits poking out of their cards, a banner that read "ROUND I" (Fell's numeral 1), numerals set in Fell italic, shouted warning text, mixed "mana" and "ink" wording, and an Ink Trial duel capture that never showed the hero or the King. These are staged fixtures on a desktop, not human playtests.

### Wording assertions updated

Display strings that tests matched by substring were reworded to sentence case; each assertion still checks the same thing:

- `tests/ui_smoke.gd`: troop status `"WAIT"`, `"NEED"` and `"ARMY FULL"` became `"Wait"`, `"Need"` and `"Army full"` (and the message says ink, not mana).
- `tests/campaign.gd`: `"BLIZZARD IN"`, `"BLIZZARD"`, `"SLACK"`, `"FLOOD"` in the environment hint became `"Blizzard in"`, `"Blizzard"`, `"Slack water"`, `"Flood tide"`; the goal readout titles `"STRUCTURES"` and `"SUPPLY WAGON"` became `"Structures"` and `"Supply wagon"`.
- `tests/chronicle.gd`: the locked-entry hint now names the region in title case (`"Rumoured in Bramble Frontier."`, `"... The Cinder Throne."`, `"... The Drowned Archive."`).

### Not verified

- **No build was run on a physical phone for this release.** Touch input, frame rate on real hardware, haptic feel, thermal behaviour, memory over long sessions and the on-device look of the new interface are all unchecked.
- **The 0.3.0 packages were not played.** They were built and checked as packages only (see "Builds" below): no install on a device, no play-through of the exported Windows exe.
- **Nobody has listened to the new audio.** It was verified numerically only; whether it sounds good, is balanced against the music, or is annoying over a long session is unknown. Haptics were checked through a log, not felt.
- **All balance evidence comes from scripted players, not people.** There was no playtest by a first-time player, and no measurement of how hard the campaign, the Ink Trial or Boss Rush feels to a person.

### Web build and Android Back fix — 2026-11-28

- **Android Back (found on a Samsung SM-S928U):** the 0.3.0 APK on the release quit the game on Back, because `SceneTree.quit_on_go_back` was left at its default (`true`); v0.2.0 had the same code. On that phone the APK installed, launched, won the first battle by touch, paid the reward and evolved a unit before the Back press. Fixed in `scripts/main.gd`; the fix has not been retried on the phone.
- **Web startup crash in WebKit:** adding the `AudioEffectHardLimiter` to the Master bus made the web export run out of memory during startup in WebKit (Chromium was unaffected, and an empty project started fine). The limiter is now skipped on web only.
- **Browser checks:** Playwright 1.55 with its Windows WebKit build (iPhone 15 Pro landscape emulation) and its Chromium build, audio suppressed. Both loaded the game, opened stage 1 and played about 20 seconds of battle by emulated touch, and returned to camp after a reload; the "turn sideways" cover showed in portrait in Chromium. In WebKit the save file was read back from IndexedDB after the reload. Headless frame rates were about 56 (Chromium) and 19 (WebKit) and say nothing about a real iPhone. WebKit logged "driver doesn't support sample playback" for sounds and WebGL `glBlitFramebuffer` messages (the latter also appear with an empty project).
- **Not checked:** a real iPhone or Safari, sound in any browser, Add to Home Screen, and a battle played to the end on web.
- `test_runner.gd` (413 checks), `ui_smoke.gd` and `audio.gd` pass after both changes.

### Builds — 2026-11-28

Exported with Godot 4.7.2 (Steam build, same commit `ed1daf0bf`) and its bundled export templates, Temurin JDK 17.0.21 and Android SDK build-tools 36.0.0.

- **Android:** `--export-debug Android` completed. `apksigner verify` passes (v2 and v3 schemes, one signer). `aapt2 dump badging` reports package `com.inkbound.paperwars`, version name 0.3.0, version code 3, minimum SDK 24, target SDK 36, native code for `arm64-v8a` and `armeabi-v7a`, and the vibrate permission only. 60.8 MB. Signed with a newly generated debug key, not the key used for the v0.2.0 APK, so it will not install over v0.2.0. No device was connected; the APK was not installed or run.
- **Windows:** `--export-release "Windows Desktop"` completed: one 112 MB `Inkbound.exe` (x86_64, data embedded, unsigned). It was started with `--audio-driver Dummy --quit-after 240`, rendered with OpenGL 3.3 Compatibility on Intel Iris Xe and exited with code 0 and no script errors. It was not played.

## Earlier results (kept for history)


## Opening chapter update — 2026-09-19

- Godot 4.7.2, Compatibility renderer. `tests/test_runner.gd`: **406 checks passed**; starter victory in **44.1 simulated seconds**.
- `tests/opening_chapter.gd`: **60 checks passed**, including scheduled air introductions, survival/death priority, boss shield/windup/slam/exposure, stasis, both finale objectives, later-chapter/mode isolation, Lightning targeting, spell durations, version-1 save round trips, and chapter reward persistence.
- That suite completes **36 stage simulations**: stages 1–6, three seeds, and two strategies. Strategy one uses Ash and no permanent purchases; strategy two uses Flint, three initial fortress upgrades, and purchases funded by victories. Neither needs repeated stages or injected resources. All runs retain full keep health, so this establishes a forgiving baseline rather than validated difficulty. Finite siege missions take roughly 43–70 seconds, and the defense mission takes 90 seconds.
- `tests/ui_smoke.gd`: **passed**. Includes the existing screen and multi-touch checks plus tutorial entry/replay, distinct Hero guidance, live cooldown/mana labels, opening encounter warnings, and duplicate result-display protection.
- Desktop OpenGL screenshots rendered through `tests/capture_screens.gd`. Opening guidance, briefing, Gatekeeper shield, and Gatekeeper slam were inspected; the slam warning remains visible with reduced effects enabled. These are staged visual fixtures, not human playtests.
- Android debug export completed for **0.2.0 / version code 2**, using Java 17, Android SDK, and matching templates. `apksigner verify` passed; the manifest confirms minimum SDK 24, target SDK 36, ARM64 and ARMv7. The output is `builds/inkbound-debug.apk`. The editor's debug-adapter listener logged malformed local probe messages during export; APK export and signature verification succeeded.
- No physical-device battle validation or observed first-time-player study was performed for this update. Those remain the next validation steps. The broader five-region redesign and content expansion have not been implemented.

## Original release — 2026-09-18

Engine: Godot 4.7.2 stable, GDScript, Compatibility renderer.

## Automated

- `tests/test_runner.gd`: **406 checks passed**. Covers all 80 unit variants, upgrade caps, purchases, equipment bonuses, save round trips and backup recovery, corrupt schema rejection, deployment after reloading, mana and cooldown rules, air-targeting restrictions, all 20 spells, all six heroes, each mode's objective, rewards, experience, star persistence, population limits, and chapter boss deployment.
- Starter-army campaign simulation: **victory in 43.5 simulated seconds**, nine enemies defeated, keep health 1,400/1,400. Uses the initial roster, hero, ballista, and income upgrades, without permanent purchases.
- `tests/ui_smoke.gd`: **passed**. All screens, every armory page, all five modes, pause/resume, result overlays, and two simultaneous injected finger inputs with release and mouse-emulation filtering. Saves isolated from player progress.
- `tests/capture_screens.gd`: desktop OpenGL rendering of home, campaign, army, heroes, battle, and hero mission screens; images inspected during development.

## Android

- Android debug export built with matching templates, Java 17, and Android SDK build-tools 36.0.0.
- APK contains ARM64 and ARMv7 native libraries; minimum SDK 24, target SDK 36.
- Manifest requests vibration permission; no Internet permission.
- APK installed and launched successfully on the connected **Samsung SM-S928U**. Actual device rendering used OpenGL ES 3.2 on Adreno 750. Home screen rendered correctly in landscape with aspect-preserving side margins.
- Device log inspected after launch: no Godot script errors or Android runtime exception.
- Further automated device input was stopped when another app came to the foreground. Full physical-device battle play, true concurrent finger gestures, audio/vibration perception, thermal behavior, and long-session performance have **not** been validated. Injected touch tests run locally, not on the physical device.

## Practical limits

This is a playable independent first version. Automated checks verify mechanics; they do not establish complete campaign balance or exact parity with Cartoon Wars 2. There is no online leaderboard, store publishing configuration, battle checkpoint serialization, or original-game content. Larger Android device coverage and long-term balance remain follow-up work.
