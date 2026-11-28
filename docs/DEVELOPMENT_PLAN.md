# Inkbound: Paper Wars — improvement and content plan

> **Status at v0.3.0.** The plan below is the original roadmap and is kept as written. Against it:
>
> **Delivered (v0.2.0 and v0.3.0).**
> - Section 2, the opening-chapter milestone (v0.2.0): authored stages 1–6, the Gatekeeper, readable HUD blockers, guided first actions, first-clear reward.
> - Section 4, a distinct identity for every region: stages 7–42 are authored, in seven regions (the plan's five plus the Drowned Archive and the Cinder Throne), each with its own scenery, palette and one hazard (briars, ember vents, blizzards, ward pylons, tides, rift gates). Bosses ship for every region, but they are not the plan's proposals: Thorn Matron, Pyre Marshal, Rime Sovereign, Hollow Regent, Inkmaw and Cinder Warlord.
> - Section 5, the Drowned Archive as a region (stages 31–36, tides, Inkmaw). Its new player classes, the three enemy archetypes and the reward set were **not** delivered.
> - Section 6, Boss Rush (beaten bosses back to back with rest rules and its own record), and the Hero idea of a boss duel built on manual movement, as the Ink Trial with the Blotted King (five rounds, boons, tiers, grades, mastery goals).
> - Section 7, orders B, C and E in scripted form: named stage definitions with objectives, scheduled waves and a boss state machine; the six-stage milestone; and difficulty simulations across all 42 stages. The balance evidence comes from scripted players only.
> - Not in the plan, added in v0.3.0: the Chronicle codex, a 1x/2x/3x battle speed that drops to 1x for warnings, a full synthesized soundscape with haptics, redrawn art and animation, and the redesigned interface ([design system](UI_DESIGN.md)).
>
> **Remaining.**
> - Section 7 order A and every acceptance criterion that needs people: Android battle playtests, observed first-time players, device performance targets. A v0.3.0 APK and Windows exe were built, but no build was run on a phone.
> - Section 7 order D in full: content IDs and versioned save migrations beyond the 30-to-42 stage migration, and removing fixed catalog sizes.
> - Resumable battle checkpoints.
> - Section 3, roster and progression depth: unit traits, hero passives and respecs, loadout presets, level-specific spell text, equipment sidegrades, richer battle results.
> - Section 5 extras (Ink Alchemist, Bannerbearer, Eraser, Blotling, Ink Leech, the Archivist) and Section 6's Hell wave themes, expanded Special missions and an optional seeded challenge.
>
> The sections that follow still describe the 30-stage, five-region game that the review began with.


Roadmap based on the source, documentation, and saved battle screenshot reviewed on 2026-09-19. Priorities below are design judgments to validate through playtesting, not measured player feedback.

Implementation update: the v0.2.0 opening-chapter prototype is now implemented, including six authored encounters, the Gatekeeper, guidance and HUD improvements, purchase previews, and a first-clear reward. See [release notes](RELEASE_NOTES_v0.2.0.md) and [verification](VERIFICATION.md). Human playtesting and Android battle validation remain open; subsequent roadmap phases are still proposed. The baseline descriptions below document the original review.

The next release should make the opening chapter more readable, varied, and rewarding. Use that chapter to prove the direction before extending it through the campaign and adding another region.

**1. What the current game gives us**

- A compact combat model separate from rendering, with seeded randomness available for repeatable simulations.
- 30 campaign stages, 16 unit classes with five stat tiers, six heroes, 20 spells, equipment, and several modes. There is already enough breadth to support considerable depth.
- A recognizable paper-and-ink style that can support new scenery, enemy silhouettes, and effects without replacing the visual identity.
- Existing progression and UI test suites. The recorded 406 checks are a previous verification result, not a fresh run for this plan.

The main opportunities are visible in the implementation:

| Current behavior | Proposed improvement |
| --- | --- |
| Campaign stages reuse six names, a difficulty formula, and a common random enemy selection system. | Author enemy compositions, introductions, pressure spikes, and objectives per mission. |
| Every sixth campaign stage spawns an enhanced Stonekin boss. | Give each chapter a boss with distinct attacks, warnings, and counterplay. |
| All regions use the same battlefield scenery. | Add region palettes, scenery, keeps, ambience, and selected gameplay modifiers. |
| Unit evolution increases health, damage, cost, and drawn size. | Add visible rank details and selected role-defining traits. |
| Equipment consists of increasing percentage bonuses in four slots. | Add a small number of equipment choices that support different strategies. |
| The tutorial is one instruction overlay; disabled troop cards do not show their specific blocker. | Teach actions during play and expose mana, cooldown, and population requirements. |
| Saves and menus contain fixed roster sizes and index limits. | Add migration and content-driven limits before growing the catalogs. |

Source anchors: [content definitions](../scripts/content.gd), [combat](../scripts/battle.gd), [progression](../scripts/profile.gd), [UI](../scripts/main.gd), [art](../scripts/art.gd), and [existing verification limits](VERIFICATION.md).

**2. First milestone: a stronger opening chapter**

Keep the scope to stages 1–6, the existing starter army, and one authored boss. This combines improvements to existing play with a concrete piece of new content.

1. **Make actions and threats readable.** Add troop cooldown overlays, an army population indicator, distinct unavailable states, a visible hero health display, and a footprint preview for aimed attacks. Keep attack warnings distinguishable by shape as well as color. Preserve essential warnings when reduced effects are enabled.
2. **Teach through short encounters.** Introduce troop deployment, ranged support, the ink well, hero abilities, and aiming one at a time. Allow replaying or skipping the tutorial. Add a separate short explanation for Hero mode's simultaneous movement and attack controls.
3. **Author six encounters.** Stage 1 teaches deployment; stage 2 introduces protected ranged enemies; stage 3 introduces a small, announced air wave; stage 4 introduces siege pressure; stage 5 uses a timed defense objective; stage 6 introduces the boss. Reuse Last Stand's timer concept for stage 5. Provide an enemy preview and a direct route to adjust the loadout before starting.
4. **Create the Gatekeeper.** A paper-armored guardian periodically braces behind a shield, then exposes itself after a clearly signaled slam. Small reinforcement waves create a choice between clearing support troops and saving damage for its exposed phase. Define exactly what the shield blocks and make that visible. Require defeating the boss for mission completion so stronghold damage cannot bypass the encounter.
5. **Make rewards understandable.** Show star requirements before a battle, explain the result afterward, and add a first-clear chapter reward. Keep replay rewards useful. Preview the next unit tier's stats and mana cost before purchase, including whether it exceeds the player's starting capacity.
6. **Improve presentation selectively.** Add stronger attack poses, impact effects, and sound cues for the starter roster and Gatekeeper. Give tier upgrades recognizable weapon or armor details at actual phone size.

Suggested acceptance criteria:

- In observed first-time playtests, players can deploy, upgrade income, aim, and use a hero ability without spoken assistance after the tutorial.
- Stages 1–6 are completable with an intentional purchase path and no required replay grind; verify with several plausible loadouts and multiple seeds, then human playtests.
- Players can recognize the boss warning and explain how they responded. At least two starter-compatible strategies can win.
- Actual Android tests cover complete battles, simultaneous touches, camera gestures, pause/background/resume, and result rewards.
- Existing save files load with purchases and progression intact; each battle pays its reward once.

**3. Improve the existing roster and progression**

After the opening chapter establishes a baseline, make existing choices more useful before increasing their number.

- **Unit identity:** give Pikemen a clear anti-charge purpose, make Lancer charges a readable mechanic, and test a protective role for Warden. Start with three traits; expand only when they create useful choices. Preserve cheap units as viable tactical tools.
- **Hero identity:** add one passive per existing hero, such as Ash helping nearby frontline troops or Wren rewarding consecutive shots at a priority target. Offer stat respecs and saved army/spell loadouts so experimenting is inexpensive. Keep currently available heroes available to existing players.
- **Spell clarity:** generate level-specific descriptions from the same values combat uses. Audit targeting and timing before adding combos: Rally currently advertises seven seconds but uses the shared eight-second buff duration; Lightning iterates enemy insertion order despite describing the leading enemies. Resolve these discrepancies and add focused regression checks.
- **Progression pacing:** compare troop evolution, income, army upgrades, spells, and equipment at each chapter boundary. Track time to an affordable upgrade, losses, and repeat runs needed. Use local test reports rather than requiring online analytics.
- **Equipment choices:** pilot a few sidegrades, such as a Siege Lens that strengthens keep damage at an explicit cost to troop damage, or a Medic Satchel that improves healing. Show tradeoffs before equipping. Avoid stacking a large new loot system onto the existing economy.
- **Useful battle results:** show keep damage, hero survival, and the major enemy threats encountered. Add actionable advice only when supported by recorded events, such as unopposed flying enemies damaging the keep.

**4. Give all five regions a distinct identity**

Roll the opening chapter's encounter format through stages 7–30. Introduce each mechanic safely before combining it with others. Hazards should be announced and predictable; begin with one mechanic per region.

| Region | Visual direction | Encounter theme | Proposed boss |
| --- | --- | --- | --- |
| Paper Fields | Warm notebook paper, pennants, folded hills | Basic army composition and siege defense | Gatekeeper: shield and exposed phases |
| Bramble Frontier | Green washes, thorn silhouettes, overgrown keeps | Healing groups and summoned defenders | Thornbinder: summons rooted support that must be cleared |
| Ashen March | Charcoal ground, ember accents, ruined towers | Slow armored pushes and announced siege volleys | Furnace Cart: alternates travel and artillery phases |
| Frostfold Pass | Blue paper layers, crystalline scenery, snow | Forecast slow periods and timed attack openings | Frost Scribe: marked freezing attacks with recovery windows |
| Hollow Citadel | Torn dark paper, purple ink, fractured fortifications | Mixed formations and familiar mechanics combined | Hollow Regent: summons distinct squads between attack phases |

Keep the story lightweight: a short region introduction, a boss line, and a chapter-completion illustration or vignette. Gameplay should carry most of the progression.

**5. Add a focused content expansion**

Once the existing campaign supports varied battles, build **The Drowned Archive**, a six-stage region with flooded parchment, broken bookshelves, and ink-stained enemies.

- **Two new player classes:** Ink Alchemist places a brief slowing puddle; Bannerbearer supports nearby allies while remaining vulnerable. Bound effects and stacking so neither replaces the entire existing support roster.
- **Three enemy archetypes:** Eraser strips temporary buffs with a visible cast warning; Blotling splits once into weaker enemies; Ink Leech threatens the mana economy through a clearly warned, interruptible channel. Introduce each individually before combining them.
- **One boss:** the Archivist alternates between summoning defenders and a warned ink flood, leaving an exposed recovery period.
- **A small reward set:** several sidegrade items, a region completion cosmetic, and an optional mastery challenge. Reuse existing currencies.

Treat each new unit as a complete feature: behavior, counters, art, sound, descriptions, progression, save compatibility, and tests. Ship the first new class before starting the second if the content pipeline still needs work.

**6. Deepen replay modes after campaign content is reusable**

- **Hell:** add announced wave themes and a choice among three temporary upgrades every few waves. Introduce elite encounters at regular milestones. Track personal bests by the ruleset used.
- **Special:** expand the existing three challenges with authored combinations such as limited deployment, siege-only support, or restricted spell loadouts. Reward completion and mastery without making these required for campaign progression.
- **Hero:** give existing heroes a short personal mission with an objective beyond reaching a kill count, followed by a boss duel built around manual movement and ability timing.
- **Boss Rush:** reuse completed boss encounters with explicit between-fight recovery rules and a separate local record.
- **Optional seeded challenge:** a repeatable offline challenge with fixed enemies and starting resources. Add calendar rotation only if playtests show it improves replay interest.

**7. Technical sequence and validation**

Do foundation work alongside the first milestone; broaden it only as the content requires.

| Order | Work | Why it comes here | Relative effort |
| --- | --- | --- | --- |
| A | Capture baseline battle/economy reports and complete Android playtests | Establish which friction and balance problems players actually encounter | Small–medium |
| B | Introduce named stage definitions, explicit objectives, scheduled waves, and a boss state machine | Required for the opening chapter's authored encounters | Medium |
| C | Implement and playtest the six-stage milestone | Validate the design before producing more chapters | Large |
| D | Add content IDs and versioned save migrations; remove fixed catalog sizes from validation and menus | Required before adding units, spells, heroes, or stages beyond current limits | Medium |
| E | Tune progression, then expand the format across the five regions | Reuse proven systems and balance against realistic player inventories | Large |
| F | Deliver Drowned Archive, then expand replay modes | New content builds on tested encounters, saves, and progression | Large, split into separate releases |

Effort labels are comparative, not calendar estimates. Estimate dates after the opening-chapter prototype and device pass reveal actual art, balance, and UI work.

Implementation boundaries:

- Preserve the rendering-independent combat model. Make new encounter and boss behavior deterministic under a fixed seed.
- Replace positional content arrays incrementally with named definitions where authors need to edit them. Maintain a mapping from existing numeric IDs during migration.
- Before expanding catalogs, test loading a version-1 save, applying defaults for new content, saving again, and recovering the backup without losing existing unlocks. Update roster pagination, campaign navigation, and record displays too.
- Extract battle HUD and encounter logic from the main scripts when new features need clear ownership; avoid a full rewrite as a prerequisite.
- Use simulation to find difficulty spikes across all campaign stages, several seeds, and realistic purchase histories. Simulation supports human balance testing; it does not establish whether combat is enjoyable.
- Profile a crowded battlefield and long Hell runs on actual devices. The current targeting loop compares units against one another, so measure its cost before increasing army limits or adding many summons.
- Set device performance targets before release; a proposed starting target is stable 60 FPS on the existing test phone and a stable 30 FPS floor on a chosen lower-end phone. These are targets, not current measurements.
- Add resumable battle checkpoints as a separate mobile reliability feature before shipping longer runs. Persist the random state, encounter state, cooldowns, and reward status; test process termination and duplicate-reward prevention.

The recommended next implementation task is the stage-definition and opening-chapter prototype, paired with clearer battle controls. Its result should be six battles worth replaying and an encounter format that makes the remaining work easier to build and evaluate.
