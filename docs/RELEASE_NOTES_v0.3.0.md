# Inkbound: Paper Wars v0.3.0

A new look, a rebuilt hero mode, a campaign of 42 stages with seven bosses, a codex, Boss Rush, a speed control, a full synthesized soundscape and an interface designed from scratch. Everything below is in the working tree; nothing is committed or built for Android yet (see Known limits).

## A new look

- Every character and its animation was redrawn: paper-cut figures built on a shared skeleton, with per-class poses and attacks.
- Each of the seven regions has its own scenery and palette, with weather where the region has it (blizzards, tides).
- Hazards, boss strikes and spell effects were redrawn and share one rule: a warning is drawn on the ground before anything lands, and it stays visible with Reduced effects on.

## Evolution looks

Every one of the 16 unit classes has a hand-drawn look for each of its five tiers, for both the League and the Cinder Host, instead of one shared set of trinkets (a gold accent, a cape, a shoulder disc, a star). Outfit, armour, headgear, weapon, mount or machine, materials and silhouette change with the tier, and the tiers read apart at battlefield and card size. Recruits look scrappy, Veterans get their first real gear, Elites armour and plumes, Royals gold and crimson with banners and crowns, Mythics the class fantasy at its peak. The Cinder Host evolves in an ember idiom of its own: scrap iron, glowing seams, horned crowns, molten and white-hot plate.

- **Armory.** The unit slip shows the current look beside the next tier's look before you pay. Evolving opens a brief reveal where the old look gathers ink, flashes, and the new look arrives; tap to skip. With Reduced effects on it is a still before and after.
- **Chronicle.** A unit entry opens at the highest tier you have reached and has previous and next buttons for the tiers you have earned.
- **Battle.** HP bars, rank marks and troop-card portraits are sized to each tier, and the crowd silhouettes used on busy screens still show the tier. Animation (idle, march, wind-up, strike, recovery, hit, death, spawn) works at every tier. Art only: no stat, cost or timing changed.

## Ink Trial

Hero mode is now the Ink Trial: one hero, five rounds of foes pouring from two gates, then a three-phase duel with the Blotted King.

- Every attack shows a red zone first. Dodging just before impact is a perfect dodge: free ink, a moment of slow motion and a fresh dodge.
- Six heroes, six kits: Ash (three-hit combo, roll), Wren (quick arrows or a charged piercing draw, backflip), Ember (firebolts that ignite, blink that leaves flame), Flint (guard, parry, Bulwark shockwave), Nyx (dagger flurry, dashes through foes, Shadow dance), Sol (piercing spear, rise and dive, Daybreak).
- Take one of three boons between rounds (13 in the pool).
- Tiers 1 to 30 open as you win. Runs are graded C to S, and three mastery goals per hero pay gold.

## Heroes learn as they level

Levelling used to give a hero nothing but numbers. Now every hero learns five abilities, in lane battles and in the Ink Trial alike:

| Level | What it is | Ash | Wren | Ember | Flint | Nyx | Sol |
|---|---|---|---|---|---|---|---|
| 2 | A passive that changes how they fight | Finisher | Hunter's mark | Kindling | Ironhide | Assassin's edge | Warm light |
| 4 | An upgrade to their skill | Cyclone | Pinning rain | Wildfire | Warding rally | Afterimage | High noon |
| 7 | A new ability with its own button | War banner | Snare trap | Cinder wall | Shield toss | Vanish | Flare |
| 11 | A reaction that triggers by itself | Unbroken | Parting shot | Pyromania | Bastion heart | Phantom | Feather aegis |
| 16 | A mastery that deepens the others | Warlord | Deadeye | Twin nova | Last bastion | Executioner | Zenith |

- **Automatic.** Unlocks follow the hero's level; there is no choice to make and nothing to respec. Saves that already hold a levelled hero receive everything their level reaches. A level-1 hero plays exactly as before.
- **Two buttons at most.** In lane battles the hero card becomes the level-7 ability's button once the hero is deployed (the hero's health moves to a bar along the button, and `R` is the keyboard key); everything else is a passive or a reaction, so the HUD does not grow. Where an ability needs a place (Snare trap, Cinder wall) it uses the point you tapped. In the Ink Trial the ability gets its own button beside Skill, with its own recovery and no ink cost.
- **Visible and learnable.** The Heroes tab of the Armory shows each hero's track (learned, next, locked, with the level and a New mark) and opens any ability for its lane and Ink Trial text; every result sheet announces what a level-up unlocked; the briefing, the Ink Trial menu and the Chronicle show the hero's current kit; and the Ink Trial explains newly learned abilities once before the first round.
- **Pacing.** A level costs level times 100 experience. A campaign win pays 30 plus 3 per foe plus 70; the scripted veteran reached level 2 after stage 1, 4 after stage 5, 7 after stage 11, 11 after stage 21 and 16 after stage 38 (mean experience per campaign battle: 128 in stages 1 to 6, 322 in 7 to 20, 389 after that).
- **Balance.** Because levelled heroes are now stronger than numbers alone, later campaign stages carry a small enemy multiplier and Ink Trial tiers above 8 grow slightly faster; see the verification notes for the measurements.

## 42 campaign stages and seven bosses

- The campaign grew from 30 to 42 stages in seven regions. Each region adds one mechanic: briars, ember vents, blizzards, ward pylons, tides and rift gates, after the opening chapter.
- New objectives: survive, break structures, escort a supply wagon, plus boss stages. Briefings list what to expect and what is new.
- Seven bosses (Gatekeeper, Thorn Matron, Pyre Marshal, Rime Sovereign, Hollow Regent, Inkmaw, Cinder Warlord). Each cycles through armoured, telegraphed-strike and exposed states, and the HUD banner names the current state and the time left.
- Saves from the 30-stage layout migrate (the campaign suite covers this); the new stages start locked behind the old ones.

## The Chronicle

A codex of 58 entries in six tabs: units, heroes, foes, structures, hazards and bosses. Entries are written down the first time you meet them (a hatched silhouette and a one-line rumour until then). Each says what it does and how to counter it, and a stage briefing links straight to its foes. New entries show a badge on the side rail.

## Boss Rush

Unlocks after you beat two region bosses. Fight the bosses you have beaten back to back with your own army: health, ink, cooldowns, hero and survivors carry over, with a short rest between fights. Cash out between fights, or fall and keep 60 percent of the bank. A full clear adds 25 percent. The lineup gets harder as it goes.

## Battle speed

A speed button cycles 1x, 2x and 3x (the choice is saved). When a warning appears on screen the game drops to 1x and says so, so a telegraph is never shorter than it was at normal speed. Battles play out identically at every speed.

## Sound and haptics

- Five music themes (camp, battle, late battle, boss, Ink Trial) that switch with the situation.
- About 190 sound-effect files: troops, spells, boss telegraphs, hazards, interface and ambience loops for wind and tide. Warnings use a separate alert channel.
- Short haptic pulses on hits and results, capped so they never become a buzz. Sound effects, music and vibration have separate toggles.
- All of it is synthesized from source by Godot scripts (`tools/generate_audio.gd`); the old Python tool and the nine original sounds are gone.

## The interface

- Redesigned from scratch as a bound chronicle on a bookcloth desk: paper slips, hang-tags, stamps and folder tabs, a side rail of index tabs, and one-tap March from the camp screen. The system is documented in `docs/UI_DESIGN.md`.
- In battle there are no slabs: gauges, cards and seals float over the field. Troop cards say Ready, Wait, Need or Army full; unavailable buttons are hatched around their words rather than behind them.
- Type is IM Fell English for titles and Atkinson Hyperlegible for everything you need to read quickly; tap targets are at least 56 px and the main battle controls at least 96 px.
- Warnings, hints and coaching text are written in sentence case, and the battle resource is called ink everywhere.

## Under the hood

- Version 0.3.0 (version code 3). The battle HUD and menus moved out of `main.gd` into `scripts/ui/`; the lane simulation stays independent of drawing and deterministic under a fixed seed.
- The suites grew from three to eleven (see [verification](VERIFICATION.md)), including scripted players for the campaign (`tests/campaign_bot.gd`) and the Ink Trial (`tests/hero_bot.gd`).
- The interface no longer uses DejaVu: two of its three font files were removed. `bold.ttf` stays because the Ink Trial's floating popups still draw with it.
- One display-string coupling is worth knowing: the audio director recognises the tide's "slack water, flood follows" label and denied-action toasts by their text (`scripts/audio.gd`). Rewording those strings means updating it.

## Known limits

- No build was run on a physical phone for this release.
- The Android debug APK and a Windows x86_64 exe were built for 0.3.0 and checked as packages only (APK signature and manifest; the exe starts and runs). Neither was played through, and the APK was not installed on a device. The APK is signed with a new debug key, so the v0.2.0 APK must be uninstalled before installing it.
- Nobody has listened to the new audio; it was verified numerically only.
- Hero abilities were balanced against scripted players only. The campaign was re-tuned for Ash (the one hero the campaign simulation plays) and the other five heroes were spot-checked; the Ink Trial win rates are noisy (12 seeds per cell) and Sol and Nyx are probably still strong. Expect to retune `Kit.N` after real play.
- The hero kit's lane abilities are exercised in tests, screenshots and a scripted veteran; none of it has been played on a phone.
- All balance evidence comes from scripted players, not people. The scripted Boss Rush run falls in the fifth fight of seven.
- Unit variants are still 16 illustrated classes with stat tiers; there are no online features, no battle checkpoint saves and no localisation.
