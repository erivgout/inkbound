extends RefCounted
## HERO KITS - what a hero LEARNS as they level. Pure data and lookups; the rules live in hero_lane.gd (lane battles) and
## hero_battle.gd (the Ink Trial). Every number a rule uses is in N below, and the descriptions are written from the same N,
## so the text on the Heroes tab cannot drift from what the battle does.
##
## HOW AN UNLOCK WORKS   Unlocks are automatic and derived from the hero's level (profile.data.hero_levels), so a save that
##                       already holds a high-level hero is entitled to everything its level reaches, and nothing about the
##                       unlocks themselves is stored. (profile.data.hero_kit only remembers what the player has been told.)
## ADD AN UNLOCK         1. add an entry to the hero's list in TRACKS (id, level, name, type, lane / trial text, brief);
##                       2. read it in hero_lane.gd and hero_battle.gd with has(id);   3. put its numbers in N;
##                       4. give it an effect in art_fx.gd (fx_hk_*) and a test in tests/hero_kit.gd (the suite walks TRACKS).
## SLOTS                 Every track has the same five slots: a passive that changes how the hero fights (level 2), an upgrade
##                       to the hero's skill (4), a new ability (7: one extra button in lane battles and the Ink Trial), a
##                       reaction that triggers on its own (11) and a mastery that deepens the others (16).
const LEVELS = [2, 4, 7, 11, 16]
const TYPE_WORDS = {"passive": "Passive", "skill": "Skill upgrade", "active": "New ability", "reaction": "Reaction", "mastery": "Mastery"}

## Tuning knobs. Percent values are whole numbers; times are seconds; distances are lane / arena pixels.
const N = {
	# ASH
	"fin_pct": 25, "fin_splash": 110, "fin_stun": 0.15, "fin_sp": 25,
	"cyc_r": 40, "cyc_pct": 8, "cyc_foes": 3, "cyc_cd": 3, "cyc_ink": 20,
	"ban_ttl_l": 8, "ban_r_l": 260, "ban_cd_l": 28, "ban_ttl_t": 7, "ban_r_t": 200, "ban_cd_t": 16, "ban_dmg": 10, "ban_dr": 10, "ban_dmg_t": 20, "ban_dr_t": 18,
	"unb_hp": 30, "unb_heal": 15, "unb_dr": 30, "unb_t": 3, "unb_heal_t": 20,
	"war_cd": 0.75, "war_ink": 6,
	# WREN
	"mark_ttl": 6, "mark_pct": 20, "mark_pct_t": 12, "hawk_pct": 35, "hawk_pct_t": 20,
	"pin_slow": 4, "pin_pct": 15, "pin_arrows": 20, "pin_slow_t": 2.0,
	"snare_cd_l": 12, "snare_cd_t": 9, "snare_pct": 250, "snare_pct_t": 160, "snare_stun": 2.5, "snare_stun_t": 1.6, "snare_max": 2,
	"part_cd": 7, "part_pct": 200, "part_range": 130, "part_back": 170, "part_pct_t": 70,
	# EMBER
	"kin_dps": 28, "kin_taken": 15, "kin_taken_t": 12, "kin_ttl": 5, "kin_spread": 110,
	"wild_r_l": 100, "wild_r_t": 70, "wild_det": 50, "wild_det_t": 40,
	"wall_cd_l": 16, "wall_cd_t": 10, "wall_ttl_l": 7, "wall_ttl_t": 5.5, "wall_w": 140,
	"pyro_cd": 20, "pyro_max": 4, "pyro_foes": 3,
	"twin_pct": 60, "twin_pct_t": 45, "twin_delay": 1.2,
	# FLINT
	"iron_pct": 20, "iron_guard": 30, "iron_parry": 0.08,
	"ward_heal": 100, "ward_keep": 80, "ward_hp": 70, "ward_dr_t": 25, "ward_t": 4, "ward_heal_t": 30,
	"toss_cd_l": 14, "toss_cd_t": 10, "toss_pct": 180, "toss_pct_t": 120, "toss_stun_l": 1.5, "toss_stun_t": 0.9, "toss_range": 520, "toss_away": 1.5,
	"bast_pct": 15, "bast_r": 200, "bast_heal": 10, "bast_parry": 3,
	"last_hp": 40, "last_hp_t": 35, "last_cd": 30,
	# NYX
	"edge_pct": 100, "edge_stab": 25, "edge_ink": 4,
	"after_pct": 60, "after_delay": 0.5, "after_targets": 6,
	"van_cd_l": 18, "van_cd_t": 11, "van_t_l": 2.5, "van_t_t": 3, "van_pct": 200, "van_inv": 1.5,
	"phan_pct": 25, "phan_mark": 2.0,
	"exe_hp": 30, "exe_pct": 100, "exe_cd": 3, "exe_hp_t": 25, "exe_ink": 4, "exe_boss": 15,
	# SOL
	"warm_pct": 50, "warm_heal_t": 0.5,
	"noon_heal": 100, "noon_pct": 15, "noon_keep": 120, "noon_r_t": 40, "noon_life_t": 1,
	"flare_cd_l": 20, "flare_cd_t": 14, "flare_r_l": 380, "flare_r_t": 340, "flare_stun_l": 2, "flare_stun_t": 0.7,
	"aegis_cd": 10, "aegis_cd_t": 15, "aegis_hp": 90, "aegis_r": 450,
	"zen_ttl": 6, "zen_heal": 4, "zen_r": 300, "zen_life_t": 2,
}

## id, level (see LEVELS), name, type, lane text, Ink Trial text, brief (one line for narrow rows).
const TRACKS = [
	[  # ASH, the Vanguard: a bruiser who builds momentum
		{"id": "finisher", "level": 2, "name": "Finisher", "type": "passive", "brief": "Every third strike lands hard.",
			"lane": "Every third swing is a finisher: +{fin_pct}% damage, splashing the foes around its target, with a brief stun.",
			"trial": "The third hit of your combo sends a shockwave rolling across the floor, striking every foe in its path."},
		{"id": "cyclone", "level": 4, "name": "Cyclone", "type": "skill", "brief": "Wider Whirlwind, faster recovery.",
			"lane": "Whirlwind reaches {cyc_r} px further and hits {cyc_pct}% harder. Catch {cyc_foes} or more foes and it recovers {cyc_cd} seconds sooner.",
			"trial": "Whirlwind gains a fourth sweep and a wider ring. Catch {cyc_foes} or more foes and it refunds {cyc_ink} ink."},
		{"id": "banner", "level": 7, "name": "War banner", "type": "active", "brief": "A banner that empowers all near it.",
			"lane": "Plant a banner for {ban_ttl_l} seconds. Allies near it deal +{ban_dmg}% damage and take {ban_dr}% less. Recovers in {ban_cd_l} seconds.",
			"trial": "Plant a banner at your feet for {ban_ttl_t} seconds. Standing in it you deal +{ban_dmg_t}% damage and take {ban_dr_t}% less. Recovers in {ban_cd_t} seconds."},
		{"id": "unbroken", "level": 11, "name": "Unbroken", "type": "reaction", "brief": "Refuses to fall once per fight.",
			"lane": "Once each deployment, a blow that would leave Ash below {unb_hp}% health heals him {unb_heal}% and cuts the damage he takes by {unb_dr}% for {unb_t} seconds.",
			"trial": "Once per trial, a lethal blow leaves you standing on 1 health, heals {unb_heal_t}% and gives a moment of invulnerability."},
		{"id": "warlord", "level": 16, "name": "Warlord", "type": "mastery", "brief": "Finishers speed up your abilities.",
			"lane": "Every finisher shortens the Whirlwind and war banner recovery by {war_cd} seconds.",
			"trial": "Every finisher shortens the war banner recovery by {war_cd} seconds and gives {war_ink} ink."},
	],
	[  # WREN, the Sharpshot: precision from a distance
		{"id": "mark", "level": 2, "name": "Hunter's mark", "type": "passive", "brief": "Arrows mark prey for extra damage.",
			"lane": "Wren's arrows mark their target for {mark_ttl} seconds. A marked foe takes +{mark_pct}% damage from your whole army.",
			"trial": "Your arrows mark foes for {mark_ttl} seconds. Marked foes take +{mark_pct_t}% damage from everything you do."},
		{"id": "pinning", "level": 4, "name": "Pinning rain", "type": "skill", "brief": "Arrow storm slows everything it hits.",
			"lane": "Arrow storm hits {pin_pct}% harder and slows every foe it strikes for {pin_slow} seconds.",
			"trial": "Arrow storm looses {pin_arrows} arrows instead of 16, and pins struck foes for {pin_slow_t} seconds."},
		{"id": "snare", "level": 7, "name": "Snare trap", "type": "active", "brief": "A trap that roots what steps on it.",
			"lane": "Set a trap where you tap, up to {snare_max} at once. The first foe to step on it takes heavy damage, is marked and is rooted for {snare_stun} seconds. Recovers in {snare_cd_l} seconds.",
			"trial": "Set a trap ahead of you, up to {snare_max} at once. The first foe to step on it takes heavy damage, is marked and is rooted for {snare_stun_t} seconds. Recovers in {snare_cd_t} seconds."},
		{"id": "parting", "level": 11, "name": "Parting shot", "type": "reaction", "brief": "Springs away and shoots when crowded.",
			"lane": "When a foe comes within {part_range} px, Wren springs back {part_back} px and shoots it for {part_pct}% damage. Recovers in {part_cd} seconds.",
			"trial": "Every backflip also looses a free arrow at the nearest foe, and the arrow marks it."},
		{"id": "deadeye", "level": 16, "name": "Deadeye", "type": "mastery", "brief": "Marks hit harder and jump to new prey.",
			"lane": "Hunter's mark grows to +{hawk_pct}%. When a marked foe falls, the mark jumps to the nearest foe.",
			"trial": "Hunter's mark grows to +{hawk_pct_t}%. When a marked foe falls, the mark jumps to the nearest foe."},
	],
	[  # EMBER, the Spellbinder: fire that spreads
		{"id": "kindling", "level": 2, "name": "Kindling", "type": "passive", "brief": "Bolts set foes alight.",
			"lane": "Ember's bolts ignite their target for {kin_ttl} seconds. Burning foes take +{kin_taken}% damage, and fire spreads from any that fall.",
			"trial": "Burning foes take +{kin_taken_t}% damage from you and move slower."},
		{"id": "wildfire", "level": 4, "name": "Wildfire", "type": "skill", "brief": "Wider Nova that detonates fires.",
			"lane": "Nova reaches {wild_r_l} px further. Every burning foe it strikes detonates for {wild_det}% more damage.",
			"trial": "Nova reaches {wild_r_t} px further, detonates burning foes for {wild_det_t}% more and leaves fire on the floor."},
		{"id": "cinderwall", "level": 7, "name": "Cinder wall", "type": "active", "brief": "Raise a wall of fire across the lane.",
			"lane": "Raise a wall of fire where you tap for {wall_ttl_l} seconds. Ground foes crossing it ignite. Recovers in {wall_cd_l} seconds.",
			"trial": "Raise a wall of fire ahead of you for {wall_ttl_t} seconds. Foes crossing it ignite and take damage. Recovers in {wall_cd_t} seconds."},
		{"id": "pyromania", "level": 11, "name": "Pyromania", "type": "reaction", "brief": "Burning foes feed your skills.",
			"lane": "Ember's skill and cinder wall recover {pyro_cd}% faster for every burning foe, up to {pyro_max} foes.",
			"trial": "Firebolts that hit a burning foe give double ink."},
		{"id": "twinnova", "level": 16, "name": "Twin nova", "type": "mastery", "brief": "Nova echoes a moment later.",
			"lane": "Nova bursts again {twin_delay} seconds later at {twin_pct}% strength, where you cast it.",
			"trial": "Nova bursts again {twin_delay} seconds later at {twin_pct_t}% strength, from wherever you are standing then."},
	],
	[  # FLINT, the Ironheart: the immovable anchor
		{"id": "ironhide", "level": 2, "name": "Ironhide", "type": "passive", "brief": "Harder to hurt.",
			"lane": "Flint takes {iron_pct}% less damage.",
			"trial": "Guarding takes only {iron_guard}% of a hit, and the parry window is longer."},
		{"id": "wardrally", "level": 4, "name": "Warding rally", "type": "skill", "brief": "Rally also shields the army.",
			"lane": "Rally heals the army and keep more, and gives every ally a shield of {ward_hp} health.",
			"trial": "Bulwark heals {ward_heal_t}% more and cuts damage taken by {ward_dr_t}% for {ward_t} seconds."},
		{"id": "toss", "level": 7, "name": "Shield toss", "type": "active", "brief": "Hurl the shield through the line.",
			"lane": "Hurl the shield down the lane: every foe in its path takes damage and is stunned for {toss_stun_l} seconds, and Ironhide pauses while it is away. Recovers in {toss_cd_l} seconds.",
			"trial": "Hurl the shield through the line: every foe in its path takes damage and is stunned for {toss_stun_t} seconds, but you cannot guard while it is away. Recovers in {toss_cd_t} seconds."},
		{"id": "bastion", "level": 11, "name": "Bastion heart", "type": "reaction", "brief": "Protects the people beside him.",
			"lane": "Allies within {bast_r} px of Flint take {bast_pct}% less damage.",
			"trial": "Blocked damage heals you for {bast_heal}% of its size, and a parry heals {bast_parry}% of your health."},
		{"id": "lastbastion", "level": 16, "name": "Last bastion", "type": "mastery", "brief": "Rallies by himself when low.",
			"lane": "When Flint falls below {last_hp}% health he rallies the army for free. Once every {last_cd} seconds.",
			"trial": "The first time each round your health falls below {last_hp_t}%, Bulwark fires for free."},
	],
	[  # NYX, the Windblade: assassin
		{"id": "edge", "level": 2, "name": "Assassin's edge", "type": "passive", "brief": "The first cut is the deepest.",
			"lane": "Nyx's first strike on every foe deals +{edge_pct}% damage.",
			"trial": "Backstabs deal +{edge_stab}% more damage and give {edge_ink} extra ink."},
		{"id": "afterimage", "level": 4, "name": "Afterimage", "type": "skill", "brief": "Shadow step strikes twice.",
			"lane": "Shadow step leaves an afterimage that repeats the sweep {after_delay} seconds later at {after_pct}% strength.",
			"trial": "Shadow dance chains {after_targets} foes instead of 5."},
		{"id": "vanish", "level": 7, "name": "Vanish", "type": "active", "brief": "Disappear, then strike from nowhere.",
			"lane": "Vanish for {van_t_l} seconds: foes lose track of Nyx, and her next strike deals +{van_pct}% damage. Recovers in {van_cd_l} seconds.",
			"trial": "Vanish for {van_inv} seconds, untouchable. For {van_t_t} seconds every stab counts as a backstab. Recovers in {van_cd_t} seconds."},
		{"id": "phantom", "level": 11, "name": "Phantom", "type": "reaction", "brief": "Some blows simply miss.",
			"lane": "{phan_pct}% of the blows aimed at Nyx pass through her.",
			"trial": "Shadow step marks every foe you pass through. For {phan_mark} seconds your stabs on it count as backstabs."},
		{"id": "executioner", "level": 16, "name": "Executioner", "type": "mastery", "brief": "Finishes the wounded.",
			"lane": "Nyx deals +{exe_pct}% damage to foes below {exe_hp}% health, and each foe she fells shortens her recoveries by {exe_cd} seconds.",
			"trial": "A stab on a foe below {exe_hp_t}% health executes it and gives {exe_ink} ink. The Blotted King takes +{exe_boss}% from stabs."},
	],
	[  # SOL, the Skykeeper: light, mending and control
		{"id": "warmlight", "level": 2, "name": "Warm light", "type": "passive", "brief": "Radiant bolts mend the wounded.",
			"lane": "Sol's bolts mend the most wounded ally in reach for {warm_pct}% of the damage they deal.",
			"trial": "Each foe your spear strikes heals you for {warm_heal_t}% of your health, up to three per thrust."},
		{"id": "highnoon", "level": 4, "name": "High noon", "type": "skill", "brief": "Daybreak shines brighter and longer.",
			"lane": "Daybreak heals {noon_heal} more, repairs {noon_keep} of the keep and hits {noon_pct}% harder.",
			"trial": "Daybreak covers {noon_r_t} px more ground and lasts {noon_life_t} seconds longer."},
		{"id": "flare", "level": 7, "name": "Flare", "type": "active", "brief": "A flash that stuns everything near.",
			"lane": "A blinding flash stuns every foe within {flare_r_l} px for {flare_stun_l} seconds. Recovers in {flare_cd_l} seconds.",
			"trial": "A blinding flash stuns every foe within {flare_r_t} px for {flare_stun_t} seconds and cancels their attacks. Recovers in {flare_cd_t} seconds."},
		{"id": "aegis", "level": 11, "name": "Feather aegis", "type": "reaction", "brief": "Wings shield whoever needs it.",
			"lane": "Every {aegis_cd} seconds a feather shield of {aegis_hp} health settles on the most wounded ally near Sol.",
			"trial": "Every {aegis_cd_t} seconds a feather shield forms and turns the next hit aside completely."},
		{"id": "zenith", "level": 16, "name": "Zenith", "type": "mastery", "brief": "Light that lingers.",
			"lane": "Daybreak leaves a sunlit zone for {zen_ttl} seconds that heals allies {zen_heal}% of their health each second and burns foes.",
			"trial": "Landing a dive plants a sunlit zone for {zen_life_t} seconds that burns and slows foes and heals you."},
	],
]

## Balance experiments only (tests and tuning scripts): unlock ids listed here are treated as not learned.
static var off: Array = []
## ... and number overrides ({key: value}), so a tuning script can sweep N without editing this file.
static var tweak: Dictionary = {}

static func track(hid: int) -> Array:
	return TRACKS[clampi(hid, 0, TRACKS.size() - 1)]

static func entry(hid: int, id: String) -> Dictionary:
	for e in track(hid):
		if e.id == id: return e
	return {}

static func has(hid: int, level: int, id: String) -> bool:
	## True when a hero of this level knows the unlock (the one question every rule asks).
	var e = entry(hid, id)
	return not e.is_empty() and level >= int(e.level) and id not in off

static func unlocked(hid: int, level: int) -> Array:
	var out: Array = []
	for e in track(hid):
		if level >= int(e.level): out.append(e)
	return out

static func count(hid: int, level: int) -> int:
	return unlocked(hid, level).size()

static func next(hid: int, level: int) -> Dictionary:
	## The next unlock still ahead of this level ({} when the track is complete).
	for e in track(hid):
		if level < int(e.level): return e
	return {}

static func gained(hid: int, from_level: int, to_level: int) -> Array:
	## Unlocks reached by going from one level to another (a level-up announcement).
	var out: Array = []
	for e in track(hid):
		if from_level < int(e.level) and to_level >= int(e.level): out.append(e)
	return out

static func active(hid: int) -> Dictionary:
	## The hero's extra button (type "active"), regardless of level.
	for e in track(hid):
		if e.type == "active": return e
	return {}

static func has_active(hid: int, level: int) -> bool:
	var a = active(hid)
	return not a.is_empty() and level >= int(a.level) and a.id not in off

static func complete(hid: int, level: int) -> bool:
	return next(hid, level).is_empty()

static func type_word(e: Dictionary) -> String:
	return TYPE_WORDS[e.type]

static func fill(text: String) -> String:
	## Writes the N numbers into a description template.
	return text.format(N)

static func lane_text(e: Dictionary) -> String:
	return fill(e.lane)

static func trial_text(e: Dictionary) -> String:
	return fill(e.trial)

static func n(key: String) -> float:
	return float(tweak.get(key, N[key]))

static func pct(key: String) -> float:
	## N value as a multiplier fraction (20 -> 0.2).
	return float(tweak.get(key, N[key])) / 100.0
