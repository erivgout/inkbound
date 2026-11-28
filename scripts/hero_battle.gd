extends RefCounted
## HERO INK TRIAL - the simulation behind Hero mode. Pure data, fixed-step, deterministic under the battle seed,
## no rendering. battle.gd owns one of these when mode == "Hero" and calls update(); art_hero.gd draws it.
##
## THE RUN    Five rounds in a one-screen paper arena. Foes pour out of two gates (left and right), so you are
##            always being flanked. Between rounds you draft one boon (pick 1 of 3). Round five is the duel with
##            THE BLOTTED KING. Tier (battle.stage_index) scales foe health, damage and counts.
## THE HERO   Move, attack, DODGE and SKILL. Every hero has its own attack style, its own dodge verb and its own
##            kit mechanic (see KITS). INK fills from hitting, perfect dodges and kills; a full gauge unlocks the skill.
## THE FOES   Everything telegraphs. Red ground zones show where a strike will land and how long you have; a
##            dodge started just before the hit is a PERFECT dodge (ink, slow-motion focus, free dodge back).
## RENDER     Units live in battle.units with the usual render fields. Extra render-only fields on units:
##            face, alt, roll, guard, tele, elite, vs, bphase, bphase_f. Sim lists the artist reads: tele_zones,
##            hazards, bolts, pickups, popups, sun (see art_hero.gd).

const Content = preload("res://scripts/content.gd")
const Kit = preload("res://scripts/hero_kit.gd")
const ARENA_L = 700.0
const ARENA_R = 1740.0
const CAM_X = 580.0
const FLOOR_Y = 486.0
const ROUNDS = 5
const INK_FULL = 100.0
const PARRY_WINDOW = 0.24

const FOES = {
	"scrib": {"name": "Scrap Imp", "art": "scrib", "scale": 1.3, "hp": 55.0, "dmg": 24.0, "speed": 125.0, "start": 66.0, "wind": 0.36, "rec": 0.55, "zone": [10.0, 112.0], "turn": 0.35, "pts": 100},
	"brute": {"name": "Blot Brute", "art": "brute", "scale": 1.12, "hp": 450.0, "dmg": 78.0, "speed": 56.0, "start": 125.0, "wind": 0.9, "rec": 1.0, "zone": [20.0, 165.0], "turn": 0.6, "pts": 300},
	"quill": {"name": "Quill Sniper", "art": "quill", "scale": 1.25, "hp": 80.0, "dmg": 38.0, "speed": 88.0, "wind": 0.85, "rec": 0.6, "turn": 0.1, "pts": 150},
	"fuse": {"name": "Fuse Imp", "art": "fuse", "scale": 1.35, "hp": 50.0, "dmg": 62.0, "speed": 150.0, "wind": 1.0, "turn": 0.15, "pts": 140},
	"warden": {"name": "Tome Warden", "art": "warden", "scale": 1.2, "hp": 275.0, "dmg": 46.0, "speed": 62.0, "start": 86.0, "wind": 0.64, "rec": 0.85, "zone": [10.0, 115.0], "turn": 0.75, "pts": 260},
	"king": {"name": "The Blotted King", "art": "brute", "hp": 3200.0, "dmg": 82.0, "speed": 38.0, "pts": 3000},
}

## Per hero: name, skill, dodge verb, walking speed, ink per landed hit, and three one-line how-to-play strings.
const KITS = [
	{"name": "ASH", "skill": "WHIRLWIND", "dodge": "ROLL", "speed": 104.0, "ink": 4.0, "auto": 190.0, "tough": 1.0,
		"attack": "Hold attack for a three-hit combo. The third hit is a heavy finisher that breaks shields and staggers.",
		"dodge_help": "Roll dodges with brief invulnerability. Roll through a foe to get behind it.",
		"skill_help": "Whirlwind: a spinning sweep that hits everything around you three times."},
	{"name": "WREN", "skill": "ARROW STORM", "dodge": "BACKFLIP", "speed": 108.0, "ink": 4.0, "auto": 900.0, "tough": 0.7,
		"attack": "Tap attack for quick arrows. Hold to draw: a full draw pierces the whole line and breaks shields.",
		"dodge_help": "Backflip leaps away. A perfect dodge gives you an instant full draw.",
		"skill_help": "Arrow storm: a volley rains over the nearest crowd and pins it down."},
	{"name": "EMBER", "skill": "NOVA", "dodge": "BLINK", "speed": 100.0, "ink": 4.0, "auto": 700.0, "tough": 0.68,
		"attack": "Hold attack to hurl firebolts. Burning foes keep burning and spread fire when they die.",
		"dodge_help": "Blink teleports a short way and leaves a patch of flame behind.",
		"skill_help": "Nova: a blast that detonates every burning foe for massive bonus damage."},
	{"name": "FLINT", "skill": "BULWARK", "dodge": "GUARD", "speed": 90.0, "ink": 3.0, "auto": 160.0, "tough": 1.1,
		"attack": "Tap attack for a slow, heavy hammer slam that staggers and shatters shields.",
		"dodge_help": "Hold guard to block from the front. Raise it just before a hit to parry and stun the attacker.",
		"skill_help": "Bulwark: release every blocked hit as a shockwave and heal from it."},
	{"name": "NYX", "skill": "SHADOW DANCE", "dodge": "SHADOW STEP", "speed": 124.0, "ink": 3.0, "auto": 140.0, "tough": 0.5,
		"attack": "Hold attack for a rapid dagger flurry. Hits from behind do double damage.",
		"dodge_help": "Shadow step dashes through foes (2 charges). Land behind them, then stab.",
		"skill_help": "Shadow dance: blink between up to five foes, stabbing each from behind."},
	{"name": "SOL", "skill": "DAYBREAK", "dodge": "RISE / DIVE", "speed": 112.0, "ink": 2.5, "auto": 240.0, "tough": 0.84,
		"attack": "Hold attack to thrust the spear of daylight. It pierces every foe in a line.",
		"dodge_help": "Rise lifts you above ground attacks. Tap again to dive and crush what is below.",
		"skill_help": "Daybreak: a sunlit zone that burns foes, slows them and heals you while you stand in it."},
]

## Attack tables. dmg is a multiple of the hero's base damage.
const ATK = [
	[{"dmg": 1.0, "wind": 0.09, "rec": 0.17, "reach": 128.0, "lunge": 26.0, "knock": 30.0},
		{"dmg": 1.1, "wind": 0.09, "rec": 0.19, "reach": 132.0, "lunge": 26.0, "knock": 30.0},
		{"dmg": 2.4, "wind": 0.30, "rec": 0.40, "reach": 168.0, "lunge": 50.0, "knock": 240.0, "heavy": true, "stun": 0.7, "finisher": true}],
	[],
	[{"dmg": 1.15, "wind": 0.13, "rec": 0.40}],
	[{"dmg": 1.9, "wind": 0.36, "rec": 0.36, "reach": 115.0, "lunge": 14.0, "knock": 170.0, "heavy": true, "stun": 0.6}],
	[{"dmg": 0.5, "wind": 0.07, "rec": 0.10, "reach": 92.0, "lunge": 20.0, "stab": true},
		{"dmg": 0.5, "wind": 0.07, "rec": 0.10, "reach": 92.0, "lunge": 20.0, "stab": true},
		{"dmg": 0.5, "wind": 0.07, "rec": 0.10, "reach": 92.0, "lunge": 20.0, "stab": true},
		{"dmg": 0.85, "wind": 0.08, "rec": 0.22, "reach": 98.0, "lunge": 20.0, "knock": 60.0, "stab": true}],
	[{"dmg": 0.9, "wind": 0.12, "rec": 0.30, "reach": 200.0, "pierce": true}],
]

const BOONS = [
	{"id": "keen", "name": "Keen Nib", "desc": "+18% damage.", "max": 3, "tag": "OFFENSE"},
	{"id": "quick", "name": "Quick Hand", "desc": "+14% attack speed.", "max": 3, "tag": "OFFENSE"},
	{"id": "nimble", "name": "Nimble Ink", "desc": "+12% move speed and dodge recovers 15% faster.", "max": 3, "tag": "MOVEMENT"},
	{"id": "well", "name": "Deep Well", "desc": "+45% ink from every source.", "max": 2, "tag": "INK"},
	{"id": "paper", "name": "Thick Paper", "desc": "+20% max health and heal that much now.", "max": 3, "tag": "DEFENSE"},
	{"id": "fresh", "name": "Fresh Page", "desc": "Heal 40% of your health right now.", "max": 9, "tag": "HEAL"},
	{"id": "eater", "name": "Blot Eater", "desc": "Each defeated foe heals you for 2% max health.", "max": 2, "tag": "HEAL"},
	{"id": "echo", "name": "Echo Strike", "desc": "Every 5th hit unleashes a shockwave around you.", "max": 2, "tag": "OFFENSE"},
	{"id": "flourish", "name": "Counter Flourish", "desc": "A perfect dodge or parry bursts into a damaging nova.", "max": 2, "tag": "DODGE"},
	{"id": "bloom", "name": "Ink Bloom", "desc": "Defeated foes burst, damaging nearby foes.", "max": 2, "tag": "OFFENSE"},
	{"id": "margin", "name": "Open Margin", "desc": "A perfect dodge or parry grants +35% damage for 4s.", "max": 2, "tag": "DODGE"},
	{"id": "armor", "name": "Ink Armor", "desc": "Take 12% less damage.", "max": 3, "tag": "DEFENSE"},
	{"id": "lucky", "name": "Lucky Drops", "desc": "Foes drop hearts and ink twice as often.", "max": 1, "tag": "LUCK"},
]

## Mastery goals per hero: [win a trial, the hero feat (FEATS / FEAT_TEXT / FEAT_TARGET), earn grade A]. Gold: Profile.GOAL_GOLD.
const GOAL_TITLES = ["Win an Ink Trial", "", "Earn grade A or better"]  # goal 1 is the hero feat: FEAT_TEXT[hero]
const FEATS = ["finishers", "pierces", "detonations", "parries", "backstabs", "dive_hits"]
const FEAT_TEXT = ["Land 24 finishers in one trial", "Pierce 3+ foes with 4 full draws in one trial", "Detonate 14 burning foes in one trial", "Parry 12 attacks in one trial", "Land 60 backstabs in one trial", "Hit 20 foes with dives in one trial"]
const FEAT_TARGET = [24, 4, 14, 12, 60, 20]
const GRADES = ["C", "B", "A", "S"]

## The owning Battle holds this object, so this side keeps only a weak reference: a strong one makes a RefCounted
## cycle (Battle <-> HeroBattle) that is never freed and leaked one Battle per Ink Trial.
var _bw: WeakRef
var b:
	get: return _bw.get_ref() if _bw != null else null
	set(value): _bw = weakref(value)
var hero: Dictionary = {}
var hid = 0
var kit: Dictionary = {}
var tier = 1
var D = 30.0
var hp_scale = 1.0
var dmg_scale = 1.0
var phase = "intro"
var phase_t = 0.0
var round_no = 1
var banner = ""
var banner_t = 0.0
var hint = ""
var spawns: Array = []
var spawn_i = 0
var round_t = 0.0
var bolts: Array = []
var hazards: Array = []
var pickups: Array = []
var popups: Array = []
var tele_zones: Array = []
var sun: Dictionary = {}
var boons: Dictionary = {}
var draft: Array = []
var draft_open = false
var score = 0
var par_score = 0
var chain = 0
var chain_t = 0.0
var round_hit = false
var rounds_cleared = 0
var boss: Dictionary = {}
var boss_dead = false
var focus_t = 0.0
var margin_t = 0.0
var perfect_cd = 0.0
var end_t = 0.0
var max_hp = 1.0
var hits_total = 0
var kills_by: Dictionary = {}
var stats: Dictionary = {"kills": 0, "perfect": 0, "parries": 0, "finishers": 0, "pierces": 0, "detonations": 0, "backstabs": 0, "dive_hits": 0, "hits_taken": 0, "damage_taken": 0.0, "max_chain": 0, "skills": 0, "blocked": 0.0, "guard_breaks": 0, "full_draws": 0, "techniques": 0}
# hero action state
var st = "free"            # free wind rec dodge guard skill draw air dive
var st_t = 0.0
var a_wind = 0.0
var a_rec = 0.0
var a_spec: Dictionary = {}
var face = 1.0
var inv_dodge = 0.0
var inv_other = 0.0
var mercy = 0.0
var flinch = 0.0
var dodge_age = 9.0
var dodge_held = false
var dodge_from = 0.0
var dodge_to = 0.0
var dodge_dur = 0.25
var charges = 1
var max_charges = 1
var charge_t = 0.0
var combo = 0
var combo_t = 0.0
var draw_t = 0.0
var focus_draw = false
var ink = 0.0
var retaliate = 0.0
var guard_age = 0.0
var air_t = 0.0
var sol_cd = 0.0
var air_atk_cd = 0.0
var gate_t = [-9.0, -9.0]
var dodge_marks: Dictionary = {}   # threats that would have hit when the current dodge began (see _credit_dodge)
var hz_counter = 0
var skill_queue: Array = []
var skill_t = 0.0
var hero_vx = 0.0
var sk_dmg_mult = 1.0
var done = false
var last_hit = ""
var hit_log: Dictionary = {}
# ---- hero kit (hero_kit.gd): what the hero's level has taught them ----
var lvl = 1
var zones: Array = []          # {kind: standard|snare|wall, x, r, ttl, max, tick} drawn by art_fx.gd (draw_kit_zones)
var tech_cd = 0.0              # recovery of the extra ability (the Technique button)
var tech_max = 1.0
var unb_used = false           # Unbroken: once per trial
var aegis_t = 9.0              # Feather aegis: seconds until the next feather shield forms
var ward = false               # a feather shield is up: the next hit is turned aside
var lastb_round = 0            # Last bastion: the round it last fired
var vanish_t = 0.0             # Vanish: every stab is a backstab while this runs
var dr_t = 0.0                 # Warding rally: damage reduction timer
var away_t = 0.0               # Shield toss: the shield is away, no guard
var echo_q: Array = []         # Twin nova: delayed echoes {t}
var whirl_hits = 0             # Cyclone: distinct foes the current whirlwind has struck

func _init(battle):
	b = battle

# =============================================================================================
# setup / run structure
# =============================================================================================
## Foe health and damage multipliers at a tier. The trial screen (main.gd) reads this too, so the text it shows cannot drift from the rules.
## Tiers from KIT_FROM on carry a small extra factor (KIT_PRESSURE per tier): a level-appropriate hero now also has the abilities its
## level teaches (hero_kit.gd), so the foes grow a little faster to keep the win-rate curve where it was (docs/VERIFICATION.md).
const KIT_FROM = 8
const KIT_PRESSURE = 0.025

static func tier_scales(t: int) -> Array:
	var kp = 1.0 + float(Kit.tweak.get("tp", KIT_PRESSURE)) * maxf(0.0, float(t - KIT_FROM))
	return [(1.0 + 0.16 * (t - 1)) * kp, (1.25 + 0.09 * (t - 1)) * sqrt(kp)]

func setup():
	b.difficulty = 1.0
	hid = clampi(int(b.profile.data.hero), 0, 5)
	kit = KITS[hid]
	lvl = b.profile.hero_level(hid)
	aegis_t = Kit.n("aegis_cd_t")
	tier = maxi(1, b.stage_index)
	hp_scale = tier_scales(tier)[0]
	dmg_scale = tier_scales(tier)[1]
	b.deploy_hero()
	hero = b.hero_unit()
	hero.x = ARENA_L + 440.0
	hero.y = FLOOR_Y + 3.0
	hero.speed = kit.speed
	hero["face"] = 1.0
	hero["alt"] = 0.0
	hero["roll"] = 0.0
	hero["guard"] = 0.0
	hero["tele"] = 0.0
	hero["inv"] = false
	D = hero.damage
	max_hp = hero.hp_max
	max_charges = 2 if hid == 4 else 1
	charges = max_charges
	b.objective = "Survive five rounds. Break the Blotted King."
	par_score = 0
	_begin_round(1)

func _begin_round(r: int):
	round_no = r
	b.wave = r
	phase = "intro"
	phase_t = 2.2
	banner = "ROUND %d" % r if r < ROUNDS else "THE BLOTTED KING"
	banner_t = 2.0
	spawns = _plan_round(r)
	spawn_i = 0
	round_t = 0.0
	round_hit = false
	hazards.clear()
	bolts.clear()
	b.events.append("wave")

func _plan_round(r: int) -> Array:
	var list: Array = []
	var t_extra = tier / 4
	match r:
		1:
			_pat(list, "scrib", 12 + t_extra, 0.5, 2.2, false, 2)
		2:
			_pat(list, "scrib", 8 + t_extra, 0.5, 2.6, false, 2)
			_pat(list, "quill", 2 + (1 if tier >= 6 else 0), 1.5, 4.0)
			_pat(list, "brute", 1 + (1 if tier >= 8 else 0), 5.0, 4.0)
		3:
			_pat(list, "fuse", 4 + tier / 5, 0.6, 3.0, false, 2)
			_pat(list, "warden", 2, 2.5, 4.0)
			_pat(list, "scrib", 6 + t_extra, 4.0, 2.6, false, 2)
			_pat(list, "brute", 1, 9.0, 1.0, true)
		4:
			_pat(list, "quill", 2, 0.6, 3.0)
			_pat(list, "warden", 3, 2.5, 3.6)
			_pat(list, "fuse", 4 + tier / 6, 4.0, 3.2, false, 2)
			_pat(list, "scrib", 10 + t_extra, 3.0, 2.4, false, 2)
			_pat(list, "brute", 2, 8.0, 4.0)
			_pat(list, "warden", 1, 12.0, 1.0, true)
		5:
			pass
	list.sort_custom(func(x, y): return x.t < y.t)
	for s in list:
		par_score += FOES[s.fk].pts * (2.5 if s.get("elite", false) else 1.0)
	return list

func _pat(list: Array, fk: String, count: int, start: float, gap: float, elite: bool = false, per: int = 1):
	var side0 = list.size() % 2
	for i in count:
		list.append({"t": start + (i / per) * gap, "fk": fk, "side": (i + side0) % 2, "elite": elite})

func foes() -> Array:
	var out: Array = []
	for u in b.units:
		if u.team == 1 and u.hp > 0:
			out.append(u)
	return out

func foe_count() -> int:
	var n = 0
	for u in b.units:
		if u.team == 1 and u.hp > 0: n += 1
	return n

func boon(id: String) -> int:
	return int(boons.get(id, 0))

func dmg_mult() -> float:
	return (1.0 + 0.18 * boon("keen")) * (1.35 if margin_t > 0 else 1.0) * (1.0 + Kit.pct("ban_dmg_t") if in_zone("standard") else 1.0)

func kit_has(id: String) -> bool:
	return Kit.has(hid, lvl, id)

func in_zone(kind: String) -> bool:
	for z in zones:
		if z.kind == kind and absf(hero.x - z.x) <= z.r:
			return true
	return false

func parry_window() -> float:
	return PARRY_WINDOW + (Kit.n("iron_parry") if kit_has("ironhide") else 0.0)

func aspd() -> float:
	return 1.0 + 0.14 * boon("quick")

# =============================================================================================
# main tick
# =============================================================================================
func update(delta: float):
	if b.ended:
		return
	b.hero_move = clampf(b.hero_move, -1.0, 1.0)
	if hero.is_empty() or hero.hp <= 0:
		return
	var dt = delta
	_tick_cosmetic(dt)
	if draft_open:
		return
	_tick_kit(dt)
	match phase:
		"intro":
			_tick_hero(dt)
			_tick_pickups(dt)
			phase_t -= dt
			if phase_t <= 0.0:
				phase = "fight"
				if round_no == ROUNDS:
					_spawn_boss()
		"fight":
			round_t += dt
			var fdt = dt * (0.35 if focus_t > 0.0 else 1.0)
			_tick_hero(dt)
			_tick_spawner(dt)
			_tick_foes(fdt)
			_tick_bolts(fdt)
			_tick_hazards(fdt)
			_tick_pickups(dt)
			_separate()
			_derive_zones()
			if not done:
				_check_round_clear()
		"clear":
			_tick_hero(dt)
			_tick_pickups(dt)
			_tick_bolts(dt)
			_tick_hazards(dt)
			phase_t -= dt
			if phase_t <= 0.0:
				_open_draft()
		"victory":
			_tick_hero(dt)
			phase_t -= dt
			if phase_t <= 0.0:
				b.finish(true)
	_housekeeping(dt)
	_update_hint()

func _tick_cosmetic(dt: float):
	focus_t = maxf(0.0, focus_t - dt)
	margin_t = maxf(0.0, margin_t - dt)
	chain_t -= dt
	if chain_t <= 0.0:
		chain = 0
	banner_t = maxf(0.0, banner_t - dt)
	for p in popups:
		p.t += dt
		p.y -= 26.0 * dt
	popups = popups.filter(func(p): return p.t < p.life)
	if not sun.is_empty():
		sun.t += dt
		sun.tick -= dt
		if sun.tick <= 0.0:
			sun.tick += 0.5
			for f in foes():
				if absf(f.x - sun.x) <= sun.r:
					hit_foe(f, D * 0.55, {"raw": false, "from_x": sun.x, "ink": false, "slow": 0.8, "noflinch": true})
			if absf(hero.x - sun.x) <= sun.r and st != "air":
				_heal(max_hp * 0.015)
		if sun.t >= sun.life:
			sun = {}

func _housekeeping(dt: float):
	for u in b.units:
		if u.hp <= 0 and b.corpses.size() < 40:
			b.corpses.append(u)
	b.units = b.units.filter(func(u): return u.hp > 0)
	if not b.corpses.is_empty():
		b.corpses = b.corpses.filter(func(u): return b.time - u.died_t < 1.0)
	for s in b.shots: s.life -= dt
	b.shots = b.shots.filter(func(s): return s.life > 0)
	for e in b.effects: e.life -= dt
	b.effects = b.effects.filter(func(e): return e.life > 0)

# =============================================================================================
# hero: inputs
# =============================================================================================
func dodge_down() -> bool:
	dodge_held = true
	if b.ended or hero.is_empty() or phase == "draft" or draft_open:
		return false
	if st in ["skill", "dodge", "dive"] or flinch > 0.0 and hid != 5:
		return false
	match hid:
		3:
			if st in ["free", "rec"] and away_t <= 0.0:
				_start_guard()
				return true
			return false
		5:
			if st == "air":
				_start_dive()
				return true
			if sol_cd <= 0.0 and st in ["free", "rec", "wind"]:
				_start_ascend()
				return true
			return false
	if charges <= 0 or st == "guard":
		return false
	_start_dodge()
	return true

func dodge_up():
	dodge_held = false
	if st == "guard":
		st = "free"
		st_t = 0.0

func hero_skill() -> bool:
	if b.ended or hero.is_empty() or draft_open or phase in ["draft", "victory"]:
		return false
	if ink < INK_FULL or st in ["skill", "dodge", "dive"]:
		return false
	ink = 0.0
	stats.skills += 1
	st = "skill"
	st_t = 0.0
	hero.tele = 0.0
	hero.atk_t = b.time
	match hid:
		0: _skill_whirlwind()
		1: _skill_storm()
		2: _skill_nova()
		3: _skill_bulwark()
		4: _skill_dance()
		5: _skill_daybreak()
	b.events.append("skill")
	b.actions.ability += 1
	return true

func skill_ready() -> bool:
	return ink >= INK_FULL and st not in ["skill", "dodge", "dive"] and not draft_open

## The extra ability a hero learns at level 7 (hero_kit.gd): its own button and recovery, no ink.
func technique_known() -> bool:
	return Kit.has_active(hid, lvl)

func technique_ready() -> bool:
	return technique_known() and tech_cd <= 0.0 and st not in ["skill", "dive"] and flinch <= 0.0 and not draft_open and not b.ended and phase in ["intro", "fight", "clear"]

func technique_name() -> String:
	return String(Kit.active(hid).get("name", ""))

func technique_frac() -> float:
	## 1.0 = ready
	return 1.0 if tech_cd <= 0.0 else clampf(1.0 - tech_cd / maxf(0.01, tech_max), 0.0, 1.0)

func hero_technique() -> bool:
	if hero.is_empty() or not technique_ready():
		return false
	var cd = 10.0
	match hid:
		0:
			zones = zones.filter(func(z): return z.kind != "standard")
			zones.append({"kind": "standard", "x": hero.x, "r": Kit.n("ban_r_t"), "ttl": Kit.n("ban_ttl_t"), "max": Kit.n("ban_ttl_t"), "tick": 0.0})
			b.fx(hero.x, hero.y - 40.0, "hk_banner", Color("c4492f"), {"r": Kit.n("ban_r_t"), "sfx": "spell_buff"})
			cd = Kit.n("ban_cd_t")
		1:
			var sx = clampf(hero.x + face * 230.0, ARENA_L + 30.0, ARENA_R - 30.0)
			var mine = zones.filter(func(z): return z.kind == "snare")
			if mine.size() >= int(Kit.n("snare_max")):
				zones.erase(mine[0])
			zones.append({"kind": "snare", "x": sx, "r": 55.0, "ttl": 12.0, "max": 12.0, "tick": 0.0})
			b.fx(sx, 470.0, "hk_trap", Color("dba73f"), {"set": true, "sfx": "spell_stasis"})
			cd = Kit.n("snare_cd_t")
		2:
			var wx = clampf(hero.x + face * 260.0, ARENA_L + 30.0, ARENA_R - 30.0)
			zones.append({"kind": "wall", "x": wx, "r": Kit.n("wall_w") * 0.45, "ttl": Kit.n("wall_ttl_t"), "max": Kit.n("wall_ttl_t"), "tick": 0.0})
			b.fx(wx, 470.0, "hk_wall", Color("ff9a4d"), {"w": Kit.n("wall_w"), "sfx": "spell_venom"})
			cd = Kit.n("wall_cd_t")
		3:
			if st == "guard":
				st = "free"
				st_t = 0.0
			_fire_bolt("shield", D * Kit.pct("toss_pct_t"), 760.0, {"pierce": true, "heavy": true, "stun": Kit.n("toss_stun_t"), "life": 0.7})
			away_t = Kit.n("toss_away")
			st = "rec"
			st_t = 0.0
			a_rec = 0.3
			b.fx(hero.x, hero.y - 50.0, "hk_toss", Color("8fa3b2"), {"from_x": hero.x, "to_x": hero.x + face * 530.0, "face": face, "sfx": "spell_quake"})
			cd = Kit.n("toss_cd_t")
		4:
			inv_other = maxf(inv_other, Kit.n("van_inv"))
			vanish_t = Kit.n("van_t_t")
			b.fx(hero.x, hero.y - 30.0, "hk_smoke", Color("5a4d86"), {"sfx": "spell_stasis"})
			cd = Kit.n("van_cd_t")
		5:
			for f in foes():
				if absf(f.x - hero.x) <= Kit.n("flare_r_t") and not f.get("boss", false):
					f.stun = maxf(f.stun, Kit.n("flare_stun_t"))
					f.st = "stun"
					f.tele = 0.0
			inv_other = maxf(inv_other, 0.3)
			b.fx(hero.x, hero.y - 50.0, "hk_flare", Color("ffe8a0"), {"r": Kit.n("flare_r_t"), "sfx": "spell_sunbeam"})
			cd = Kit.n("flare_cd_t")
	tech_max = cd
	tech_cd = cd
	hero.atk_t = b.time
	stats.techniques += 1
	b.events.append("skill")
	b.actions.ability += 1
	return true

## The kit's own clock: zones, recovery, shields and echoes. Runs whenever the fight does, never during the draft.
func _tick_kit(dt: float):
	if hero.is_empty():
		return
	tech_cd = maxf(0.0, tech_cd - dt)
	vanish_t = maxf(0.0, vanish_t - dt)
	dr_t = maxf(0.0, dr_t - dt)
	away_t = maxf(0.0, away_t - dt)
	if kit_has("aegis") and not ward and phase in ["fight", "intro"]:
		aegis_t -= dt
		if aegis_t <= 0.0:
			ward = true
			b.fx(hero.x, hero.y - 40.0, "hk_wing", Color("fff3b8"), {"sfx": "spell_heal"})
	for f in foes():
		if f.get("mark", 0.0) > 0.0: f["mark"] = maxf(0.0, f.mark - dt)
		if f.get("shadowed", 0.0) > 0.0: f["shadowed"] = maxf(0.0, f.shadowed - dt)
	if not echo_q.is_empty():
		for q in echo_q:
			q.t -= dt
		var due = echo_q.filter(func(q): return q.t <= 0.0)
		echo_q = echo_q.filter(func(q): return q.t > 0.0)
		for q in due:
			_nova_blast(Kit.pct("twin_pct_t"), true)
	if zones.is_empty():
		return
	var fdt = dt * (0.35 if focus_t > 0.0 else 1.0)
	for z in zones:
		z.ttl -= dt
		match z.kind:
			"snare":
				for f in foes():
					if f.get("spawn_t", 0.0) > 0.0: continue
					if absf(f.x - z.x) <= z.r:
						hit_foe(f, D * Kit.pct("snare_pct_t"), {"heavy": true, "from_x": z.x - face * 100.0, "mark": true})
						if not f.get("boss", false):
							f.stun = maxf(f.stun, Kit.n("snare_stun_t"))
							f.st = "stun"
							f.tele = 0.0
						b.fx(z.x, 470.0, "hk_trap", Color("dba73f"), {"sfx": "spell_stasis"})
						z.ttl = 0.0
						break
			"wall":
				z.tick -= fdt
				if z.tick <= 0.0:
					z.tick += 0.4
					for f in foes():
						if absf(f.x - z.x) <= z.r and f.get("spawn_t", 0.0) <= 0.0:
							f.burn = maxf(f.burn, 2.5)
							f.burn_dps = maxf(f.burn_dps, 0.22 * D)
							hit_foe(f, D * 0.25, {"from_x": z.x, "ink": false, "noflinch": true})
	zones = zones.filter(func(z): return z.ttl > 0.0)

# =============================================================================================
# hero: movement and action state machine
# =============================================================================================
func _tick_hero(dt: float):
	var h = hero
	inv_dodge = maxf(0.0, inv_dodge - dt)
	inv_other = maxf(0.0, inv_other - dt)
	mercy = maxf(0.0, mercy - dt)
	flinch = maxf(0.0, flinch - dt)
	dodge_age += dt
	combo_t = maxf(0.0, combo_t - dt)
	perfect_cd = maxf(0.0, perfect_cd - dt)
	sol_cd = maxf(0.0, sol_cd - dt)
	guard_age += dt
	if charges < max_charges:
		charge_t -= dt
		if charge_t <= 0.0:
			charges += 1
			charge_t = _dodge_cd() if charges < max_charges else 0.0
	if absf(hero_vx) > 1.0:
		h.x = clampf(h.x + hero_vx * dt, ARENA_L + 10.0, ARENA_R - 10.0)
		hero_vx = move_toward(hero_vx, 0.0, 900.0 * dt)
	var mv = b.hero_move
	var spd = kit.speed * (1.0 + 0.12 * boon("nimble"))
	h.moving = false
	h.inv = inv_dodge > 0.0 or inv_other > 0.0
	h.guard = move_toward(h.guard, 1.0 if st == "guard" else 0.0, dt * 10.0)
	if st != "wind" and st != "draw":
		h.tele = 0.0
	match st:
		"free":
			if flinch <= 0.0:
				if dodge_held and hid == 3 and away_t <= 0.0:
					_start_guard()
				elif b.hero_fire:
					_start_attack()
			if st == "free":
				_walk(mv, spd, 1.0, dt)
		"wind":
			st_t += dt
			if a_wind >= 0.25:
				h.tele = clampf(st_t / a_wind, 0.0, 1.0)
			_walk(mv, spd, 0.4, dt)
			if st_t >= a_wind:
				_strike()
				if st == "wind":
					st = "rec"
					st_t = 0.0
		"rec":
			st_t += dt
			_walk(mv, spd, 0.6, dt)
			if st_t >= a_rec:
				st = "free"
				st_t = 0.0
		"draw":
			draw_t += dt
			_auto_face(900.0)
			h.tele = clampf((draw_t - 0.12) / 0.9, 0.0, 1.0) if not focus_draw else 1.0
			_walk(mv, spd, 0.45, dt)
			if not b.hero_fire:
				_release_arrow()
		"dodge":
			st_t += dt
			var k = clampf(st_t / dodge_dur, 0.0, 1.0)
			if hid == 2:
				h.x = dodge_to
			else:
				h.x = lerpf(dodge_from, dodge_to, 1.0 - pow(1.0 - k, 2.0))
			h.roll = k if hid in [0, 1] else 0.0
			h.moving = true
			if st_t >= dodge_dur:
				st = "free"
				st_t = 0.0
				h.roll = 0.0
		"guard":
			if not dodge_held:
				st = "free"
			else:
				_walk(mv, spd, 0.45, dt)
		"skill":
			st_t += dt
			_tick_skill(dt)
		"air":
			air_t -= dt
			h.alt = move_toward(h.alt, 74.0, 420.0 * dt)
			air_atk_cd -= dt
			if flinch <= 0.0 and b.hero_fire and air_atk_cd <= 0.0:
				_auto_face(kit.auto)
				a_spec = ATK[5][0]
				_strike()
				air_atk_cd = 0.4 / aspd()
			if st == "air":
				_walk(mv, spd * 1.25, 1.0, dt)
			if air_t <= 0.0:
				_start_dive()
		"dive":
			st_t += dt
			h.alt = lerpf(74.0, 0.0, clampf(st_t / 0.16, 0.0, 1.0))
			if st_t >= 0.16:
				_land_dive()
	if st != "air" and st != "dive":
		h.alt = move_toward(h.alt, 0.0, 500.0 * dt)
	h.mv = move_toward(h.mv, 1.0 if h.moving else 0.0, dt * 8.0)
	h["face"] = face
	h.x = clampf(h.x, ARENA_L + 10.0, ARENA_R - 10.0)
	h.y = FLOOR_Y + 3.0
	h.cooldown = 0.0

func _aims() -> bool:
	## WREN and EMBER aim at the nearest foe while shooting, even when walking the other way (backpedal-kiting).
	return hid in [1, 2] and st in ["draw", "wind", "rec"]

func _walk(mv: float, spd: float, mult: float, dt: float):
	if absf(mv) < 0.1:
		return
	if not _aims():
		face = signf(mv)
	else:
		mult *= 0.8
	hero.x = clampf(hero.x + signf(mv) * spd * mult * dt, ARENA_L + 10.0, ARENA_R - 10.0)
	hero.moving = true

func _auto_face(rng: float):
	if absf(b.hero_move) > 0.1 and hid not in [1, 2]:
		face = signf(b.hero_move)
		return
	var best = null
	var bd = rng
	for f in foes():
		var d = absf(f.x - hero.x)
		if d < bd:
			bd = d
			best = f
	if best != null:
		face = signf(best.x - hero.x) if best.x != hero.x else face
	elif absf(b.hero_move) > 0.1:
		face = signf(b.hero_move)

func _start_attack():
	_auto_face(kit.auto)
	if hid == 1:
		st = "draw"
		st_t = 0.0
		draw_t = 0.0
		return
	var table = ATK[hid]
	var ci = combo if combo_t > 0.0 else 0
	if ci >= table.size():
		ci = 0
	a_spec = table[ci]
	a_wind = a_spec.wind / aspd()
	a_rec = a_spec.rec / aspd()
	st = "wind"
	st_t = 0.0
	combo = ci
	hero.cooldown = 0.0

func _strike():
	var spec = a_spec
	var h = hero
	h.atk_t = b.time
	var hit_any = false
	var table = ATK[hid]
	match hid:
		0, 3, 4:
			var reach = spec.reach
			var n = 0
			var first = INF
			for f in foes():
				var rel = (f.x - h.x) * face
				if rel >= -24.0 and rel <= reach:
					var amt = hit_foe(f, D * spec.dmg, {"heavy": spec.get("heavy", false), "knock": spec.get("knock", 0.0), "stun": spec.get("stun", 0.0), "stab": spec.get("stab", false), "from_x": h.x})
					if amt > 0.0 or f.hp <= 0:
						n += 1
					first = minf(first, absf(f.x - h.x))
			hit_any = n > 0
			h.atk_x = h.x + face * (first if first < INF else reach * 0.6)
			if hid == 0 and spec.get("finisher", false) and hit_any:
				stats.finishers += 1
				if kit_has("finisher"):
					_fire_bolt("shock", D * 0.6, 520.0, {"pierce": true, "life": 0.65, "knock": 70.0, "ink": false})
					b.fx(h.x + face * 40.0, FLOOR_Y - 8.0, "hk_finish", Color("ffd9a0"), {"r": 70.0, "sfx": "spell_quake"})
				if kit_has("warlord"):
					tech_cd = maxf(0.0, tech_cd - Kit.n("war_cd"))
					gain_ink(Kit.n("war_ink"))
			var fxk = "hs_arc"
			b.fx(h.x + face * reach * 0.45, h.y - 40.0, fxk, Color("fff0c8") if hid != 4 else Color("c8b8ff"), {"face": face, "r": reach, "big": 1.0 if spec.get("heavy", false) else 0.0, "life": 0.22 if spec.get("heavy", false) else 0.16, "hid": hid})
			if hid == 3 and hit_any:
				b.fx(h.x + face * 90.0, h.y, "slam", Color("8fa3b2"), {"life": 0.5})
			h.x = clampf(h.x + face * spec.get("lunge", 0.0), ARENA_L + 10.0, ARENA_R - 10.0)
		2:
			_fire_bolt("fire", D * spec.dmg, 560.0, {"burn": 4.0})
			h.atk_x = h.x + face * 200.0
			hit_any = true
		5:
			var n2 = 0
			for f in foes():
				var rel2 = (f.x - h.x) * face
				if rel2 >= -20.0 and rel2 <= spec.reach:
					hit_foe(f, D * spec.dmg * (1.0 if st != "air" else 0.85), {"from_x": h.x, "knock": 0.0})
					n2 += 1
			hit_any = n2 > 0
			if n2 > 0 and kit_has("warmlight"):
				_heal(max_hp * Kit.pct("warm_heal_t") * minf(float(n2), 3.0))
			h.atk_x = h.x + face * spec.reach * 0.6
			b.fx(h.x + face * spec.reach * 0.5, h.y - 44.0 - h.alt, "hs_thrust", Color("fff3b8"), {"face": face, "r": spec.reach, "life": 0.18})
	if hit_any:
		hits_total += 1
		if boon("echo") > 0 and hits_total % 5 == 0:
			_shockwave(150.0 + 30.0 * boon("echo"), 1.0 * boon("echo"), "echo")
	combo_t = 0.55
	combo = (combo + 1) % table.size()
	if spec.get("finisher", false) or (hid == 4 and combo == 0):
		combo_t = 0.0
	if hid == 4 and combo == 0:
		combo_t = 0.0

func _release_arrow():
	_auto_face(900.0)
	var p = -1.0
	if focus_draw:
		p = 1.0
		focus_draw = false
	elif draw_t >= 0.25:
		p = clampf((draw_t - 0.25) / 0.7, 0.0, 1.0)
	var full = p >= 0.99
	hero.atk_t = b.time
	hero.tele = 0.0
	if p < 0.0:
		_fire_bolt("arrow", D * 0.65, 950.0, {"mark": true})
		a_rec = 0.2 / aspd()
	else:
		_fire_bolt("arrow", D * (1.0 + 2.2 * p), 1150.0, {"pierce": full, "heavy": full, "big": p, "mark": true})
		a_rec = 0.28 / aspd()
		if full:
			stats.full_draws += 1
	hero.atk_x = hero.x + face * 400.0
	st = "rec"
	st_t = 0.0
	a_wind = 0.0

func _fire_bolt(kind: String, dmg: float, speed: float, extra: Dictionary):
	var dirn = float(extra.get("dir", face))
	var bolt = {"kind": kind, "x": hero.x + dirn * 30.0, "y": hero.y - 52.0 - hero.alt, "vx": dirn * speed, "dmg": dmg, "team": 0, "life": 0.9, "hit": [], "face": dirn, "age": 0.0, "n": 0}
	bolt.merge(extra, true)
	bolts.append(bolt)

# =============================================================================================
# hero: dodge verbs
# =============================================================================================
func _dodge_cd() -> float:
	var base = [0.9, 0.85, 0.85, 0.0, 1.2, 2.2][hid]
	return base * maxf(0.4, 1.0 - 0.15 * boon("nimble"))

func _start_dodge():
	var mv = signf(b.hero_move)
	var dir = mv
	var dist = 190.0
	var dur = 0.30
	var iframes = 0.27
	match hid:
		0:
			dir = mv if mv != 0.0 else -face
			face = dir
		1:
			dir = mv if mv != 0.0 else -face
			dist = 250.0
			dur = 0.33
		2:
			dir = mv if mv != 0.0 else -face
			dist = 270.0
			dur = 0.16
			iframes = 0.28
			_blink_flames()
		4:
			dir = mv if mv != 0.0 else face
			face = dir
			dist = 310.0
			dur = 0.2
			iframes = 0.3
	_mark_threats()
	dodge_from = hero.x
	dodge_to = clampf(hero.x + dir * dist, ARENA_L + 10.0, ARENA_R - 10.0)
	dodge_dur = dur
	inv_dodge = iframes
	dodge_age = 0.0
	st = "dodge"
	st_t = 0.0
	if charges == max_charges:
		charge_t = _dodge_cd()
	charges -= 1
	hero.atk_t = -9.0
	b.fx(hero.x, hero.y - 30.0, "hs_blink", Color("c8b8ff") if hid == 4 else (Color("ffb070") if hid == 2 else Color("d8d2c0")), {"to_x": dodge_to, "hid": hid, "life": 0.35})
	if hid == 4 and kit_has("phantom"):
		# Phantom: every foe the shadow step passes through is shadowed, so the next stabs on it are backstabs
		for f in foes():
			if f.x >= minf(dodge_from, dodge_to) - 20.0 and f.x <= maxf(dodge_from, dodge_to) + 20.0:
				f["shadowed"] = Kit.n("phan_mark")
	if hid == 1 and kit_has("parting"):
		# Parting shot: the backflip looses a free, marking arrow at the nearest foe
		var tgt = nearest_foe()
		if not tgt.is_empty() and absf(tgt.x - hero.x) <= 700.0:
			_fire_bolt("arrow", D * Kit.pct("part_pct_t"), 1000.0, {"mark": true, "dir": signf(tgt.x - hero.x) if tgt.x != hero.x else face})
			b.fx(hero.x, hero.y - 40.0, "hk_leap", Color("a5cf74"), {"from_x": hero.x, "to_x": tgt.x, "sfx": "arrow_shot"})
	if hid == 2:
		hero.x = dodge_to
	b.events.append("shoot")

func _mark_threats():
	## Remember every telegraphed attack that would hit the hero where it stands right now. If one of them lands
	## while the dodge is still protecting the hero, the dodge counts as PERFECT even if the hero rolled out of the zone.
	dodge_marks.clear()
	for z in tele_zones:
		var inside = false
		match z.kind:
			"box":
				inside = hero.x >= minf(z.x0, z.x1) and hero.x <= maxf(z.x0, z.x1)
			"circle":
				inside = absf(hero.x - z.x0) <= z.r
		if inside:
			dodge_marks[z.id] = true
	for hz in hazards:
		if hz.kind in ["spike", "drop"] and hz.t < hz.warn and absf(hz.x - hero.x) <= hz.r + 30.0:
			dodge_marks["h%d" % hz.id] = true

func _credit_dodge(key) -> bool:
	if inv_dodge > 0.0 and dodge_marks.has(key) and perfect_cd <= 0.0:
		dodge_marks.erase(key)
		_perfect({})
		return true
	return false

func _blink_flames():
	hazards.append({"kind": "flame", "x": hero.x, "t": 0.0, "life": 2.6, "r": 60.0, "tick": 0.0})

func _start_guard():
	st = "guard"
	st_t = 0.0
	guard_age = 0.0
	_auto_face(420.0)
	hero.tele = 0.0

func _start_ascend():
	st = "air"
	st_t = 0.0
	air_t = 1.05
	inv_other = maxf(inv_other, 0.0)
	b.fx(hero.x, hero.y, "hs_blink", Color("fff3b8"), {"to_x": hero.x, "hid": 5, "life": 0.3})

func _start_dive():
	st = "dive"
	st_t = 0.0
	inv_other = 0.3
	hero.atk_t = b.time

func _land_dive():
	var n = 0
	for f in foes():
		if absf(f.x - hero.x) <= 150.0:
			hit_foe(f, D * (2.0 + 0.15 * n), {"heavy": true, "knock": 150.0, "stun": 0.8, "from_x": hero.x})
			n += 1
	stats.dive_hits += n
	hero.alt = 0.0
	b.fx(hero.x, hero.y - 10.0, "slam", Color("ffe08a"), {"life": 0.5})
	if kit_has("zenith") and sun.is_empty():
		sun = {"x": hero.x, "r": 200.0, "t": 0.0, "life": Kit.n("zen_life_t"), "tick": 0.25}
	sol_cd = _dodge_cd()
	st = "free"
	st_t = 0.0
	flinch = 0.0

# =============================================================================================
# hero: skills
# =============================================================================================
func _tick_skill(dt: float):
	var done_skill = false
	match hid:
		0:
			_walk(b.hero_move, kit.speed, 0.6, dt)
			var cyc = kit_has("cyclone")
			var wr = 260.0 if cyc else 195.0
			for ev in skill_queue:
				if not ev.done and st_t >= ev.t:
					ev.done = true
					for f in foes():
						if absf(f.x - hero.x) <= wr:
							if cyc and not f.get("whirled", false):
								f["whirled"] = true
								whirl_hits += 1
							hit_foe(f, D * 1.2 * sk_dmg_mult, {"heavy": ev.last, "knock": 170.0 if ev.last else 70.0, "stun": 0.9 if ev.last else 0.0, "from_x": hero.x, "ink": false})
					b.fx(hero.x, hero.y - 40.0, "hs_arc", Color("fff0c8"), {"face": face, "r": wr - 5.0, "big": 1.0, "life": 0.2, "hid": 0, "ring": true})
					if ev.last and cyc:
						if whirl_hits >= int(Kit.n("cyc_foes")):
							gain_ink(Kit.n("cyc_ink"))
						whirl_hits = 0
						for f in foes(): f["whirled"] = false
			done_skill = st_t >= (1.2 if cyc else 0.9)
		1:
			done_skill = st_t >= 0.45
		2:
			done_skill = st_t >= 0.35
		3:
			done_skill = st_t >= 0.55
		4:
			for ev in skill_queue:
				if not ev.done and st_t >= ev.t:
					ev.done = true
					_dance_hit(ev)
			done_skill = st_t >= skill_t
		5:
			done_skill = st_t >= 0.4
			_walk(b.hero_move, kit.speed, 0.7, dt)
	if done_skill:
		st = "free"
		st_t = 0.0
		skill_queue.clear()
		hero.alt = 0.0 if hid != 5 else hero.alt

func _skill_whirlwind():
	inv_other = 0.45
	skill_queue = [{"t": 0.12, "done": false, "last": false}, {"t": 0.42, "done": false, "last": false}, {"t": 0.72, "done": false, "last": true}]
	if kit_has("cyclone"):
		# Cyclone: a fourth sweep, and a longer spin
		inv_other = 0.6
		skill_queue = [{"t": 0.12, "done": false, "last": false}, {"t": 0.42, "done": false, "last": false}, {"t": 0.72, "done": false, "last": false}, {"t": 1.0, "done": false, "last": true}]
		whirl_hits = 0
	b.fx(hero.x, hero.y - 40.0, "hero0", Color("d76540"), {"from_x": hero.x, "pts": []})

func _skill_storm():
	inv_other = 0.4
	var cx = clampf(hero.x + face * 360.0, ARENA_L + 40.0, ARENA_R - 40.0)
	var best = null
	var bd = 800.0
	for f in foes():
		var rel = (f.x - hero.x) * face
		if rel > 0.0 and rel < bd:
			bd = rel
			best = f
	if best != null:
		cx = clampf(best.x + face * 90.0, ARENA_L + 40.0, ARENA_R - 40.0)
	var pts: Array = []
	var arrows = int(Kit.n("pin_arrows")) if kit_has("pinning") else 16
	for i in arrows:
		var ax = clampf(cx + b.rng.randf_range(-300.0, 300.0), ARENA_L, ARENA_R)
		hazards.append({"kind": "arrowfall", "x": ax, "t": 0.0, "warn": 0.25 + i * 0.075, "life": 0.25 + i * 0.075 + 0.3, "r": 62.0, "done": false, "dmg": D * 0.8 * sk_dmg_mult, "slow": 2.4 if kit_has("pinning") else 1.2})
		if pts.size() < 10:
			pts.append(Vector2(ax, FLOOR_Y - 10.0))
	b.fx(hero.x, hero.y - 40.0, "hero1", Color("dba73f"), {"pts": pts, "life": 1.5})

func _skill_nova():
	inv_other = 0.35
	_nova_blast(1.0, false)
	if kit_has("twinnova"):
		echo_q.append({"t": Kit.n("twin_delay")})

func _nova_blast(scale: float, echo: bool):
	## Nova (and its Twin nova echo at `scale` strength). Wildfire reaches further and detonates burns harder.
	var wild = kit_has("wildfire")
	var radius = 340.0 + (Kit.n("wild_r_t") if wild else 0.0)
	var pts: Array = []
	var det = 0
	for f in foes():
		if absf(f.x - hero.x) <= radius:
			var extra = 0.0
			if f.burn > 0.0:
				extra = f.burn * f.burn_dps * 1.8 + D * 0.8
				if wild: extra *= 1.0 + Kit.pct("wild_det_t")
				f.burn = 0.0
				det += 1
				stats.detonations += 1
			hit_foe(f, (D * 1.3 * sk_dmg_mult + extra) * scale, {"heavy": true, "knock": 90.0, "from_x": hero.x, "raw": false, "ink": false, "burn": 3.0 if extra <= 0.0 else 0.0, "stun": 0.4})
			if pts.size() < 12: pts.append(Vector2(f.x, f.y))
	if det > 0:
		_popup(hero.x, hero.y - 130.0, "DETONATE x%d" % det, Color("ff9a4d"), 1.1)
	if wild and not echo:
		for sx in [-140.0, 140.0]:
			hazards.append({"kind": "flame", "x": clampf(hero.x + sx, ARENA_L, ARENA_R), "t": 0.0, "life": 2.6, "r": 60.0, "tick": 0.0})
	if echo:
		b.fx(hero.x, hero.y - 40.0, "hs_nova", Color("ff9a4d"), {"r": radius, "life": 0.4, "sfx": "magic_burst"})
	else:
		b.fx(hero.x, hero.y - 40.0, "hero2", Color("d76540"), {"pts": pts, "r": radius})

func _skill_bulwark():
	inv_other = 0.55
	var stored = retaliate
	var dmg = D * 1.2 + stored * 0.9
	for f in foes():
		if absf(f.x - hero.x) <= 320.0:
			hit_foe(f, dmg, {"heavy": true, "knock": 260.0, "stun": 1.0, "from_x": hero.x, "ink": false})
	_heal((minf(stored * 0.25, max_hp * 0.35) + max_hp * 0.05) * (1.0 + Kit.pct("ward_heal_t") if kit_has("wardrally") else 1.0))
	if kit_has("wardrally"):
		dr_t = Kit.n("ward_t")
	if stored > 10.0:
		_popup(hero.x, hero.y - 130.0, "RELEASED %d" % int(stored), Color("ffe08a"), 1.1)
	retaliate = 0.0
	b.fx(hero.x, hero.y - 40.0, "hero3", Color("dba73f"), {"life": 0.9})

func _skill_dance():
	var targets = foes()
	targets.sort_custom(func(x, y): return absf(x.x - hero.x) < absf(y.x - hero.x))
	skill_queue.clear()
	var n = mini(int(Kit.n("after_targets")) if kit_has("afterimage") else 5, targets.size())
	for i in n:
		skill_queue.append({"t": 0.08 + i * 0.16, "done": false, "f": targets[i]})
	skill_t = 0.08 + n * 0.16 + 0.22
	if n == 0:
		skill_t = 0.3
	inv_other = skill_t + 0.1
	b.fx(hero.x, hero.y - 40.0, "hs_blink", Color("c8b8ff"), {"to_x": hero.x, "hid": 4, "life": 0.3})

func _dance_hit(ev: Dictionary):
	var f = ev.f
	if f.hp <= 0:
		return
	var from_x = hero.x
	hero.x = clampf(f.x - f.face * 46.0, ARENA_L + 10.0, ARENA_R - 10.0)
	face = signf(f.x - hero.x) if f.x != hero.x else face
	hero.atk_t = b.time
	hit_foe(f, D * 1.7 * sk_dmg_mult, {"stab": true, "force_stab": true, "heavy": ev.t > skill_t - 0.4, "from_x": hero.x, "ink": false, "knock": 0.0})
	b.fx(f.x, f.y - 40.0, "hs_blink", Color("c8b8ff"), {"to_x": from_x, "hid": 4, "life": 0.3})

func _skill_daybreak():
	inv_other = 0.4
	var noon = kit_has("highnoon")
	sun = {"x": hero.x, "r": 230.0 + (Kit.n("noon_r_t") if noon else 0.0), "t": 0.0, "life": 5.0 + (Kit.n("noon_life_t") if noon else 0.0), "tick": 0.25}
	b.fx(hero.x, hero.y - 40.0, "hero5", Color("ffd36b"), {})

func _shockwave(radius: float, mult: float, tag: String):
	for f in foes():
		if absf(f.x - hero.x) <= radius:
			hit_foe(f, D * mult, {"from_x": hero.x, "knock": 60.0, "ink": false, "raw": false})
	b.fx(hero.x, hero.y - 10.0, "hs_nova", Color("ffe08a") if tag == "echo" else Color("ff9a4d"), {"r": radius, "life": 0.35})

# =============================================================================================
# damage in and out
# =============================================================================================
func gain_ink(amount: float):
	var was_full = ink >= INK_FULL
	ink = minf(INK_FULL, ink + amount * (1.0 + 0.45 * boon("well")) * (1.0 + 2.0 * b.profile.item_bonus(2)))
	if ink >= INK_FULL and not was_full:
		_popup(hero.x, hero.y - 120.0, "INK FULL", Color("f2b630"), 1.0)

func hit_foe(f: Dictionary, amount: float, o: Dictionary = {}) -> float:
	if f.hp <= 0 or f.get("spawn_t", 0.0) > 0.0 and not f.get("boss", false):
		return 0.0
	if f.get("invuln", 0.0) > 0.0:
		return 0.0
	var from_x = o.get("from_x", hero.x)
	if not o.get("raw", false):
		amount *= dmg_mult()
	var fk = f.fk
	var front = (from_x - f.x) * f.face > 0.0
	var heavy = o.get("heavy", false)
	if fk == "warden":
		if front and f.gbreak <= 0.0:
			if heavy:
				f.gbreak = 3.2
				f.stun = maxf(f.stun, 1.1)
				f.st = "stun"
				f.tele = 0.0
				stats.guard_breaks += 1
				_popup(f.x, f.y - 120.0, "GUARD BREAK", Color("ffe08a"), 0.9)
				b.fx(f.x + f.face * 24.0, f.y - 50.0, "hs_hit", Color("ffe08a"), {"big": 1.0, "life": 0.3})
			else:
				amount *= 0.15
				if f.get("blocked_pop", 0.0) <= b.time:
					f["blocked_pop"] = b.time + 0.5
					_popup(f.x + f.face * 20.0, f.y - 100.0, "BLOCKED", Color("777966"), 0.5)
					b.fx(f.x + f.face * 24.0, f.y - 50.0, "hs_hit", Color("c8c0b0"), {"life": 0.2})
		elif not front:
			amount *= 1.3
	var stabbed = false
	if o.get("stab", false) and (not front or o.get("force_stab", false) or vanish_t > 0.0 or f.get("shadowed", 0.0) > 0.0):
		amount *= 2.0 + (Kit.pct("edge_stab") if kit_has("edge") else 0.0)
		stabbed = true
		stats.backstabs += 1
		_popup(f.x, f.y - 112.0, "BACKSTAB", Color("a58cf0"), 0.7)
		if kit_has("edge"):
			gain_ink(Kit.n("edge_ink"))
		if f.get("boss", false) and kit_has("executioner"):
			amount *= 1.0 + Kit.pct("exe_boss")
	if f.get("mark", 0.0) > 0.0:
		amount *= 1.0 + (Kit.pct("hawk_pct_t") if kit_has("deadeye") else Kit.pct("mark_pct_t"))
	if f.burn > 0.0 and kit_has("kindling"):
		amount *= 1.0 + Kit.pct("kin_taken_t")
	if f.get("boss", false):
		if f.bst == "expose":
			amount *= 1.6
		if heavy:
			f.poise += 1
			if f.poise >= 3 and f.bst in ["idle", "tele", "rec"]:
				_boss_expose(f, 2.2, true)
	amount = maxf(1.0, amount)
	var was_burning = f.burn > 0.0
	f.hp -= amount
	f.hit = 0.12
	f.hit_t = b.time
	if o.get("mark", false) and kit_has("mark"):
		f["mark"] = Kit.n("mark_ttl")
	if stabbed and f.hp > 0.0 and kit_has("executioner") and not f.get("boss", false) and f.hp <= f.hp_max * Kit.pct("exe_hp_t"):
		f.hp = 0.0
		gain_ink(Kit.n("exe_ink"))
		_popup(f.x, f.y - 128.0, "EXECUTED", Color("a58cf0"), 0.8)
	if o.has("burn") and o.burn > 0.0:
		f.burn = maxf(f.burn, o.burn)
		f.burn_dps = 0.22 * D
	if o.has("slow"):
		f.slow = maxf(f.slow, o.slow)
	var kb = o.get("knock", 0.0)
	if kb > 0.0 and not f.get("boss", false):
		var dirn = signf(f.x - from_x) if f.x != from_x else face
		f.vx += dirn * kb * (0.4 if fk == "brute" else 1.0) * 4.0
	var st_dur = o.get("stun", 0.0)
	if st_dur > 0.0 and fk != "fuse" and not f.get("boss", false):
		if fk == "brute":
			st_dur *= 0.6
		if f.st != "fuse":
			f.stun = maxf(f.stun, st_dur)
			f.st = "stun"
			f.tele = 0.0
	if o.get("ink", true):
		gain_ink(kit.ink * (2.0 if was_burning and kit_has("pyromania") else 1.0))
	chain += 1
	chain_t = 2.5
	stats.max_chain = maxi(stats.max_chain, chain)
	if not o.get("noflinch", false):
		b.fx(f.x, f.y - 42.0, "hs_hit", Color("fff0c8"), {"life": 0.18, "big": 1.0 if heavy or stabbed else 0.0})
	if f.hp <= 0:
		_kill_foe(f)
	return amount

func _kill_foe(f: Dictionary):
	if f.get("dead_done", false):
		return
	f["dead_done"] = true
	f.hp = minf(f.hp, 0.0)
	f.died_t = b.time
	f.tele = 0.0
	b.kills += 1
	stats.kills += 1
	kills_by[f.fk] = int(kills_by.get(f.fk, 0)) + 1
	var pts = FOES[f.fk].pts * (2.5 if f.get("elite", false) else 1.0)
	# the King's 3000 is awarded here once, flat (no chain multiplier); _boss_down adds no second copy
	score += int(pts) if f.get("boss", false) else int(pts * (1.0 + minf(0.5, chain * 0.01)))
	gain_ink(kit.ink * 2.0)
	if boon("eater") > 0:
		_heal(max_hp * 0.02 * boon("eater"))
	b.fx(f.x, f.y - 25.0, "burst", Color("d76540"), {"s": 1.9 if f.get("boss", false) else (1.3 if f.get("elite", false) else 1.0)})
	if f.fk == "fuse" and f.st == "fuse" and not f.get("exploded", false):
		_explode(f)
	if f.get("mark", 0.0) > 0.0 and kit_has("deadeye"):
		# Deadeye: the mark jumps to the nearest foe
		var heir: Dictionary = {}
		var hd = 320.0
		for g in foes():
			if g.id != f.id and g.get("mark", 0.0) <= 0.0 and absf(g.x - f.x) < hd:
				hd = absf(g.x - f.x)
				heir = g
		if not heir.is_empty():
			heir["mark"] = Kit.n("mark_ttl")
			b.fx(heir.x, heir.y - 50.0, "hk_mark", Color("dba73f"), {"sfx": ""})
	if f.burn > 0.0:
		for g in foes():
			if g.id != f.id and absf(g.x - f.x) <= 130.0:
				g.burn = maxf(g.burn, 3.0)
				g.burn_dps = maxf(g.burn_dps, 0.22 * D)
	if boon("bloom") > 0:
		for g in foes():
			if g.id != f.id and absf(g.x - f.x) <= 110.0:
				hit_foe(g, D * 0.8 * boon("bloom"), {"from_x": f.x, "ink": false, "knock": 40.0, "raw": false})
		b.fx(f.x, f.y - 20.0, "hs_nova", Color("d76540"), {"r": 110.0, "life": 0.3})
	var rate = 0.12 * (2.0 if boon("lucky") > 0 else 1.0)
	if f.get("elite", false):
		pickups.append({"x": f.x, "kind": "heart", "t": 0.0})
	elif not f.get("boss", false) and b.rng.randf() < rate:
		pickups.append({"x": f.x, "kind": "heart" if b.rng.randf() < 0.4 else "ink", "t": 0.0})
	if f.get("boss", false):
		_boss_down(f)

func _heal(amount: float):
	var h = hero
	var before = h.hp
	h.hp = minf(h.hp_max, h.hp + amount)
	if h.hp - before >= 1.0:
		_popup(h.x, h.y - 120.0, "+%d" % int(h.hp - before), Color("548879"), 0.7)

func hurt_hero(amount: float, src_x: float, o: Dictionary = {}) -> bool:
	var h = hero
	if h.hp <= 0 or b.ended:
		return false
	var airborne = st == "air" or (st == "dive" and h.alt > 8.0)
	if airborne and not o.get("hits_air", false):
		return false
	if inv_dodge > 0.0:
		if perfect_cd <= 0.0 and not o.get("no_perfect", false):
			_perfect(o)
		return false
	if inv_other > 0.0 or mercy > 0.0:
		return false
	if ward:
		# Feather aegis: the hit is turned aside completely
		ward = false
		aegis_t = Kit.n("aegis_cd_t")
		mercy = 0.4
		_popup(h.x, h.y - 130.0, "WARDED", Color("d8a63c"), 0.8)
		b.fx(h.x, h.y - 40.0, "hk_wing", Color("fff3b8"), {"sfx": "", "hit": true})
		return false
	amount *= dmg_scale_hero() * kit.tough
	if st == "guard":
		var in_front = (src_x - h.x) * face >= -6.0
		if in_front and not o.get("unblockable", false):
			if guard_age <= parry_window():
				_parry(o)
				return false
			var taken = amount * (Kit.pct("iron_guard") if kit_has("ironhide") else 0.4)
			if kit_has("bastion"):
				_heal((amount - taken) * Kit.pct("bast_heal"))
			retaliate = minf(400.0, retaliate + amount * 0.85)
			stats.blocked += amount * 0.85
			gain_ink(amount * 0.3)
			hero_vx += -face * 120.0
			b.fx(h.x + face * 30.0, h.y - 50.0, "hs_guard", Color("8fa3b2"), {"life": 0.25})
			_popup(h.x + face * 20.0, h.y - 110.0, "BLOCK", Color("5a6c7a"), 0.5)
			amount = taken
	if kit_has("unbroken") and not unb_used and h.hp - amount <= 0.0:
		# Unbroken: once per trial a blow that would finish the hero leaves them standing
		unb_used = true
		amount = minf(amount, h.hp - 1.0)
		_popup(h.x, h.y - 150.0, "UNBROKEN", Color("d8a63c"), 1.1)
		b.fx(h.x, h.y - 40.0, "hk_rise", Color("ffd36b"), {"sfx": "spell_revive"})
		inv_other = maxf(inv_other, 1.2)
		h.hp -= amount
		_heal(max_hp * Kit.pct("unb_heal_t"))
		amount = 0.0
	h.hp -= amount
	h.hit = 0.15
	h.hit_t = b.time
	stats.hits_taken += 1
	score = maxi(0, score - 80)
	last_hit = o.get("tag", "?")
	hit_log[last_hit] = hit_log.get(last_hit, 0.0) + amount
	stats.damage_taken += amount
	round_hit = true
	chain = 0
	if amount >= 1.0:
		flinch = 0.18 if not o.get("heavy", false) else 0.3
		mercy = 0.5
		if st in ["wind", "draw", "rec"] and not (hid == 0 and st == "wind" and a_spec.get("finisher", false)):
			st = "free"
			st_t = 0.0
			hero.tele = 0.0
		if o.has("knock"):
			hero_vx += signf(h.x - src_x) * o.knock * 4.0
	b.fx(h.x, h.y - 40.0, "hs_hit", Color("d76540"), {"life": 0.22, "big": 1.0})
	if h.hp > 0.0 and kit_has("lastbastion") and lastb_round != round_no and h.hp / max_hp < Kit.pct("last_hp_t"):
		lastb_round = round_no
		_popup(h.x, h.y - 150.0, "LAST BASTION", Color("8fa3b2"), 1.1)
		_skill_bulwark()
	if h.hp <= 0:
		h.hp = 0.0
		h.died_t = b.time
		b.fx(h.x, h.y - 25.0, "burst", Color("448577"), {"s": 1.3})
		b.finish(false)
	return true

func dmg_scale_hero() -> float:
	var s = maxf(0.3, 1.0 - 0.12 * boon("armor"))
	if in_zone("standard"): s *= 1.0 - Kit.pct("ban_dr_t")
	if dr_t > 0.0: s *= 1.0 - Kit.pct("ward_dr_t")
	return s

func _perfect(o: Dictionary):
	perfect_cd = 0.2
	stats.perfect += 1
	score += 150
	gain_ink(25.0)
	focus_t = 0.8
	charges = max_charges
	charge_t = 0.0
	if hid == 1:
		focus_draw = true
	_popup(hero.x, hero.y - 135.0, "PERFECT!", Color("548879"), 0.9)
	b.fx(hero.x, hero.y - 40.0, "hs_perfect", Color("8fbcab"), {"life": 0.5})
	b.events.append("upgrade")
	_perfect_boons()

func _parry(o: Dictionary):
	perfect_cd = 0.2
	stats.parries += 1
	stats.perfect += 1
	score += 200
	gain_ink(22.0)
	focus_t = 0.5
	var src = o.get("src", {})
	if not src.is_empty() and src.hp > 0:
		src.stun = maxf(src.stun, 1.5 if not src.get("boss", false) else 0.0)
		if not src.get("boss", false):
			src.st = "stun"
			src.tele = 0.0
	if kit_has("bastion"):
		_heal(max_hp * Kit.pct("bast_parry"))
	_popup(hero.x, hero.y - 135.0, "PARRY!", Color("dba73f"), 0.9)
	b.fx(hero.x + face * 34.0, hero.y - 50.0, "hs_perfect", Color("ffe08a"), {"life": 0.5})
	b.events.append("upgrade")
	_perfect_boons()

func _perfect_boons():
	if boon("flourish") > 0:
		_shockwave(210.0, 1.8 * boon("flourish"), "flourish")
	if boon("margin") > 0:
		margin_t = 4.0

func _popup(x: float, y: float, text: String, col: Color, life: float):
	if popups.size() < 8:
		popups.append({"x": x, "y": y, "text": text, "color": col, "t": 0.0, "life": life})

# =============================================================================================
# foes
# =============================================================================================
func _tick_spawner(dt: float):
	var cap = 7 + tier / 6
	while spawn_i < spawns.size() and round_t >= spawns[spawn_i].t:
		if foe_count() >= cap:
			break
		var s = spawns[spawn_i]
		_add_foe(s.fk, ARENA_L + 6.0 if s.side == 0 else ARENA_R - 6.0, s.get("elite", false))
		gate_t[s.side] = b.time
		spawn_i += 1

func _add_foe(fk: String, x: float, elite: bool = false) -> Dictionary:
	var d = FOES[fk]
	var hpv = d.hp * hp_scale * (2.4 if elite else 1.0)
	var dmg = d.dmg * dmg_scale * (1.2 if elite else 1.0)
	var spec = {"role": -1, "rank": 0, "name": d.name, "kind": d.art, "cost": 0, "hp": hpv, "damage": dmg, "speed": d.speed * (1.05 if elite else 1.0), "reach": d.get("start", 400.0), "interval": 1.0, "flying": false, "anti_air": false, "hero": false}
	var u = b.add_unit(spec, 1, x)
	u.hp = hpv
	u.hp_max = hpv
	u.damage = dmg
	u.y = FLOOR_Y + float(u.id % 3) * 2.0
	u["fk"] = fk
	u["st"] = "walk"
	u["st_t"] = 0.0
	u["cd"] = b.rng.randf_range(0.3, 1.0)
	u["face"] = 1.0 if x < (ARENA_L + ARENA_R) * 0.5 else -1.0
	u["turn_t"] = 0.0
	u["vx"] = 0.0
	u["stun"] = 0.0
	u["burn"] = 0.0
	u["burn_dps"] = 0.0
	u["gbreak"] = 0.0
	u["spawn_t"] = 0.5
	u["tele"] = 0.0
	u["elite"] = elite
	u["vs"] = (1.25 if elite else 1.0) * d.get("scale", 1.0)
	u["fuse_t"] = 0.0
	u["moving"] = false
	u["slow"] = 0.0
	u.kind = d.art
	return u

func _tick_foes(dt: float):
	var h = hero
	for f in foes():
		if f.get("boss", false):
			_boss_tick(f, dt)
			continue
		f.hit = maxf(0.0, f.hit - dt)
		f.slow = maxf(0.0, f.slow - dt)
		f.cd -= dt
		if f.burn > 0.0:
			f.burn -= dt
			var ht = f.hit_t
			var dmg = f.burn_dps * dt
			f.hp -= dmg
			f.hit_t = ht
			if f.hp <= 0.0:
				_kill_foe(f)
				continue
		if absf(f.vx) > 1.0:
			f.x = clampf(f.x + f.vx * dt, ARENA_L - 20.0, ARENA_R + 20.0)
			f.vx = move_toward(f.vx, 0.0, 900.0 * dt)
		if f.gbreak > 0.0:
			f.gbreak -= dt
		if f.spawn_t > 0.0:
			f.spawn_t -= dt
			f.moving = false
			continue
		if f.stun > 0.0:
			f.stun -= dt
			f.moving = false
			f.st = "stun"
			f.tele = 0.0
			if f.stun <= 0.0:
				f.st = "walk"
				f.cd = 0.5
			continue
		var toward = signf(h.x - f.x) if h.x != f.x else f.face
		# facing: foes turn to the hero after a short delay, so slipping behind them opens a window
		if f.st == "walk":
			if toward != f.face:
				f.turn_t += dt
				if f.turn_t >= FOES[f.fk].turn:
					f.face = toward
					f.turn_t = 0.0
			else:
				f.turn_t = 0.0
		match f.fk:
			"scrib", "brute", "warden":
				_ai_melee(f, dt)
			"quill":
				_ai_quill(f, dt)
			"fuse":
				_ai_fuse(f, dt)
		f.mv = move_toward(f.mv, 1.0 if f.moving else 0.0, dt * 8.0)

func _move_foe(f: Dictionary, dirn: float, speed: float, dt: float):
	var sp = speed * (0.55 if f.slow > 0.0 else 1.0) * (0.8 if f.burn > 0.0 and kit_has("kindling") else 1.0)
	f.x = clampf(f.x + dirn * sp * dt, ARENA_L - 20.0, ARENA_R + 20.0)
	f.moving = true

func _winding_count() -> int:
	var n = 0
	for u in b.units:
		if u.team == 1 and u.hp > 0 and u.get("st", "") in ["wind", "fuse"] and not u.get("boss", false):
			n += 1
	return n

func _token_ok(f: Dictionary) -> bool:
	return _winding_count() < 3 + tier / 8

func _ai_melee(f: Dictionary, dt: float):
	var d = FOES[f.fk]
	var h = hero
	var dist = absf(h.x - f.x)
	match f.st:
		"walk":
			f.moving = false
			var in_front = (h.x - f.x) * f.face > 0.0
			if in_front and dist <= d.start:
				if f.cd <= 0.0 and _token_ok(f):
					f.st = "wind"
					f.st_t = 0.0
					f.attacking = true
				else:
					f.moving = false
			elif in_front or f.turn_t > 0.0 or dist > d.start:
				# walk along its facing; it only turns after a delay
				_move_foe(f, f.face, d.speed, dt)
		"wind":
			f.st_t += dt
			var wt = d.wind * (0.9 if f.elite else 1.0)
			f.tele = clampf(f.st_t / wt, 0.0, 1.0)
			f.moving = false
			if f.st_t >= wt:
				_melee_strike(f)
				f.st = "rec"
				f.st_t = 0.0
				f.tele = 0.0
				f.atk_t = b.time
				f.attacking = false
		"rec":
			f.st_t += dt
			f.moving = false
			if f.st_t >= d.rec:
				f.st = "walk"
				f.cd = b.rng.randf_range(0.2, 0.7)

func _melee_strike(f: Dictionary):
	var d = FOES[f.fk]
	var zone = d.zone
	if f.fk == "scrib":
		f.x = clampf(f.x + f.face * 42.0, ARENA_L - 20.0, ARENA_R + 20.0)
	var x0 = f.x - f.face * zone[0]
	var x1 = f.x + f.face * (zone[1] - (42.0 if f.fk == "scrib" else 0.0))
	f.atk_x = f.x + f.face * zone[1] * 0.5
	if hero.x >= minf(x0, x1) and hero.x <= maxf(x0, x1):
		hurt_hero(f.damage, f.x, {"src": f, "tag": f.fk, "knock": 22.0 if f.fk == "warden" else (30.0 if f.fk == "brute" else 8.0), "heavy": f.fk == "brute"})
	else:
		_credit_dodge(f.id)
	if f.fk == "brute":
		b.fx(f.x + f.face * 100.0, f.y - 8.0, "slam", Color("5c3b4c"), {"life": 0.55})
	elif f.fk == "warden":
		b.fx(f.x + f.face * 70.0, f.y - 50.0, "hs_hit", Color("ffe08a"), {"life": 0.2, "big": 1.0})

func _ai_quill(f: Dictionary, dt: float):
	var h = hero
	var dist = absf(h.x - f.x)
	var toward = signf(h.x - f.x) if h.x != f.x else f.face
	match f.st:
		"walk":
			f.moving = false
			f.face = toward
			var wall_back = (f.x <= ARENA_L + 30.0 and toward > 0.0) or (f.x >= ARENA_R - 30.0 and toward < 0.0)
			if dist < 300.0 and not wall_back:
				_move_foe(f, -toward, 100.0, dt)
			elif dist > 560.0:
				_move_foe(f, toward, FOES.quill.speed, dt)
			if f.cd <= 0.0 and dist >= 140.0 and dist <= 700.0 and _token_ok(f):
				f.st = "wind"
				f.st_t = 0.0
				f.attacking = true
		"wind":
			f.st_t += dt
			f.moving = false
			f.tele = clampf(f.st_t / FOES.quill.wind, 0.0, 1.0)
			if f.st_t >= FOES.quill.wind:
				bolts.append({"kind": "quill", "x": f.x + f.face * 34.0, "y": f.y - 56.0, "vx": f.face * 640.0, "dmg": f.damage, "team": 1, "life": 2.0, "hit": [], "face": f.face, "age": 0.0, "src": f.id})
				f.st = "rec"
				f.st_t = 0.0
				f.tele = 0.0
				f.atk_t = b.time
				f.attacking = false
		"rec":
			f.st_t += dt
			f.moving = false
			if f.st_t >= FOES.quill.rec:
				f.st = "walk"
				f.cd = b.rng.randf_range(1.3, 2.2)

func _ai_fuse(f: Dictionary, dt: float):
	var h = hero
	var dist = absf(h.x - f.x)
	var toward = signf(h.x - f.x) if h.x != f.x else f.face
	match f.st:
		"walk":
			f.face = toward
			if dist <= 105.0 and _token_ok(f):
				f.st = "fuse"
				f.fuse_t = 0.0
				f.attacking = true
			else:
				_move_foe(f, toward, FOES.fuse.speed, dt)
		"fuse":
			f.fuse_t += dt
			f.face = toward
			f.tele = clampf(f.fuse_t / FOES.fuse.wind, 0.0, 1.0)
			if dist > 40.0:
				_move_foe(f, toward, FOES.fuse.speed * 0.45, dt)
			if f.fuse_t >= FOES.fuse.wind:
				_explode(f)
				f.hp = 0.0
				_kill_foe(f)

func _explode(f: Dictionary):
	if f.get("exploded", false):
		return
	f["exploded"] = true
	var r = 128.0
	var hd = absf(hero.x - f.x)
	if hd > r:
		_credit_dodge(f.id)
	if hd <= r:
		hurt_hero(f.damage * (1.0 - 0.45 * hd / r), f.x, {"src": f, "tag": "fuse", "knock": 40.0, "heavy": true, "unblockable": false})
	for g in foes():
		if g.id != f.id and absf(g.x - f.x) <= r:
			hit_foe(g, f.damage * 0.8, {"raw": true, "ink": false, "from_x": f.x, "knock": 40.0})
	b.fx(f.x, f.y - 30.0, "boom", Color("da6b43"), {})
	b.events.append("shoot")

func _separate():
	var list: Array = []
	for f in foes():
		if f.get("spawn_t", 0.0) <= 0.0 and f.stun <= 0.0 and not f.get("boss", false) and f.fk != "quill":
			list.append(f)
	list.sort_custom(func(x, y): return x.x < y.x)
	for i in range(1, list.size()):
		var a = list[i - 1]
		var c = list[i]
		var gap = c.x - a.x
		if gap < 36.0:
			var push = (36.0 - gap) * 0.5
			a.x -= push
			c.x += push
		a.x = clampf(a.x, ARENA_L - 20.0, ARENA_R + 20.0)
		c.x = clampf(c.x, ARENA_L - 20.0, ARENA_R + 20.0)

func _derive_zones():
	tele_zones.clear()
	for f in foes():
		var st_f = f.get("st", "")
		if f.get("boss", false):
			continue
		match f.fk:
			"scrib", "brute", "warden":
				if st_f == "wind":
					var zn = FOES[f.fk].zone
					tele_zones.append({"kind": "box", "x0": f.x - f.face * zn[0], "x1": f.x + f.face * zn[1], "p": f.tele, "id": f.id, "total": zn_total(f)})
			"quill":
				if st_f == "wind":
					tele_zones.append({"kind": "lane", "x0": f.x, "x1": f.x + f.face * 900.0, "p": f.tele, "id": f.id, "total": FOES.quill.wind, "speed": 640.0})
			"fuse":
				if st_f == "fuse":
					tele_zones.append({"kind": "circle", "x0": f.x, "r": 128.0, "p": f.tele, "id": f.id, "total": FOES.fuse.wind})
	if not boss.is_empty() and boss.hp > 0 and boss.bst == "tele":
		if boss.batk == "tide" and not boss.bfired:
			tele_zones.append({"kind": "lane", "x0": boss.x, "x1": boss.x + boss.face * 1100.0, "p": clampf(boss.st_t / 1.0, 0.0, 1.0), "id": boss.id, "wide": true, "total": 1.0, "speed": 500.0})
		elif boss.batk == "stomp":
			tele_zones.append({"kind": "circle", "x0": boss.x, "r": 215.0, "p": clampf(boss.st_t / 0.85, 0.0, 1.0), "id": boss.id, "total": 0.85})

# =============================================================================================
# projectiles, hazards, pickups
# =============================================================================================
func _tick_bolts(dt: float):
	for bo in bolts:
		bo.age += dt
		bo.life -= dt
		var nx = bo.x + bo.vx * dt
		if bo.team == 0:
			var lo = minf(bo.x, nx) - 16.0
			var hi = maxf(bo.x, nx) + 16.0
			var stop = false
			for f in foes():
				if f.id in bo.hit or f.get("spawn_t", 0.0) > 0.0:
					continue
				if f.x >= lo and f.x <= hi:
					bo.hit.append(f.id)
					bo.n += 1
					if bo.kind == "fire":
						_fire_burst(bo, f)
						stop = true
						break
					var amt = hit_foe(f, bo.dmg, {"heavy": bo.get("heavy", false), "from_x": bo.x - bo.face * 200.0 if bo.face != 0 else bo.x, "knock": bo.get("knock", 40.0 if bo.get("heavy", false) else 0.0), "stun": bo.get("stun", 0.6 if bo.get("heavy", false) else 0.0), "ink": bo.get("ink", true), "mark": bo.get("mark", false)})
					if not bo.get("pierce", false):
						stop = true
						break
			if bo.get("pierce", false) and bo.n >= 3 and not bo.get("counted", false):
				bo["counted"] = true
				stats.pierces += 1
			if stop:
				bo.life = 0.0
			elif nx < ARENA_L - 40.0 or nx > ARENA_R + 40.0:
				bo.life = 0.0
				if bo.kind == "fire":
					b.fx(bo.x, FLOOR_Y - 20.0, "hs_hit", Color("ff9a4d"), {"life": 0.25, "big": 1.0})
		else:
			# enemy bolt: hits the hero once. A dodge lets it pass through (perfect dodge); a guard stops it.
			var crossed = (bo.x - hero.x) * (nx - hero.x) <= 0.0 and absf(bo.x - hero.x) < 60.0
			if (absf(nx - hero.x) <= 26.0 or crossed) and not bo.get("spent", false):
				var tide = bo.kind == "tide"
				var landed = hurt_hero(bo.dmg, bo.x, {"tag": bo.kind, "heavy": tide})
				if landed or st == "guard":
					bo["spent"] = true
					if not tide:
						bo.life = 0.0
			if nx < ARENA_L - 60.0 or nx > ARENA_R + 60.0:
				bo.life = 0.0
		bo.x = nx
	bolts = bolts.filter(func(bo): return bo.life > 0.0)

func _fire_burst(bo: Dictionary, f: Dictionary):
	var splash = 85.0
	hit_foe(f, bo.dmg, {"burn": bo.get("burn", 4.0), "from_x": bo.x - bo.face * 100.0})
	for g in foes():
		if g.id != f.id and absf(g.x - f.x) <= splash:
			hit_foe(g, bo.dmg * 0.5, {"burn": bo.get("burn", 4.0), "from_x": f.x, "ink": false})
	b.fx(f.x, f.y - 20.0, "hs_nova", Color("ff9a4d"), {"r": splash, "life": 0.28})

func _tick_hazards(dt: float):
	for hz in hazards:
		hz.t += dt
		match hz.kind:
			"flame":
				hz.tick -= dt
				if hz.tick <= 0.0:
					hz.tick += 0.4
					for f in foes():
						if absf(f.x - hz.x) <= hz.r:
							f.burn = maxf(f.burn, 2.5)
							f.burn_dps = maxf(f.burn_dps, 0.22 * D)
			"arrowfall":
				if hz.t >= hz.warn and not hz.done:
					hz.done = true
					for f in foes():
						if absf(f.x - hz.x) <= hz.r:
							hit_foe(f, hz.dmg, {"raw": true, "from_x": hz.x - 100.0, "slow": hz.get("slow", 1.2), "ink": true})
			"spike", "drop":
				if hz.get("track", false) and hz.t < hz.lock:
					hz.x = move_toward(hz.x, clampf(hero.x, ARENA_L + 20.0, ARENA_R - 20.0), 520.0 * dt)
				if hz.t >= hz.warn and not hz.done:
					hz.done = true
					if absf(hero.x - hz.x) <= hz.r:
						hurt_hero(hz.dmg, hz.x, {"tag": hz.kind, "heavy": true})
					else:
						_credit_dodge("h%d" % hz.id)
					if hz.kind == "drop":
						b.fx(hz.x, FLOOR_Y - 10.0, "hs_nova", Color("382431"), {"r": hz.r, "life": 0.35})
		if hz.t >= hz.life:
			hz["gone"] = true
	hazards = hazards.filter(func(hz): return not hz.get("gone", false))

func _tick_pickups(dt: float):
	for p in pickups:
		p.t += dt
		if absf(p.x - hero.x) <= 46.0 and st != "air":
			p["got"] = true
			if p.kind == "heart":
				_heal(max_hp * 0.14 * (1.5 if boon("lucky") > 0 else 1.0))
			else:
				gain_ink(30.0)
				_popup(hero.x, hero.y - 120.0, "+INK", Color("548879"), 0.6)
			b.events.append("summon")
	pickups = pickups.filter(func(p): return not p.get("got", false) and p.t < 10.0)

# =============================================================================================
# boss: THE BLOTTED KING
# =============================================================================================
func _spawn_boss():
	var f = _add_foe("king", ARENA_R - 90.0, false)
	f.hp = FOES.king.hp * hp_scale
	f.hp_max = f.hp
	f.damage = FOES.king.dmg * dmg_scale
	f["boss"] = true
	f["boss_kind"] = "blotking"
	f["bst"] = "enter"
	f["bt"] = 1.5
	f["bphase"] = "idle"
	f["bphase_f"] = 0.0
	f["bn"] = 1
	f["atk_i"] = 0
	f["atk_n"] = 0
	f["poise"] = 0
	f["invuln"] = 1.5
	f["batk"] = ""
	f["stomp_cd"] = 3.0
	f["spawn_t"] = 0.0
	f["face"] = -1.0
	f.speed = FOES.king.speed
	f.kind = "brute"
	boss = f
	banner = "THE BLOTTED KING"
	banner_t = 2.2

func _boss_tick(f: Dictionary, dt: float):
	f.hit = maxf(0.0, f.hit - dt)
	f.stomp_cd -= dt
	f.invuln = maxf(0.0, f.invuln - dt)
	f.face = signf(hero.x - f.x) if hero.x != f.x else f.face
	f.bt -= dt
	var total_pct = f.hp / f.hp_max
	if f.bn == 1 and total_pct <= 0.66 and f.bst not in ["enter", "trans"]:
		_boss_transition(f, 2)
	elif f.bn == 2 and total_pct <= 0.33 and f.bst not in ["enter", "trans"]:
		_boss_transition(f, 3)
	f.moving = false
	match f.bst:
		"enter":
			f.bphase = "idle"
			if f.bt <= 0.0:
				f.bst = "idle"
				f.bt = 0.9
		"idle":
			f.bphase = "idle"
			var d = absf(hero.x - f.x)
			if d > 330.0:
				_move_foe(f, signf(hero.x - f.x), f.speed, dt)
			if f.bt <= 0.0:
				_boss_pick(f)
		"tele":
			_boss_tele(f, dt)
		"rec":
			f.bphase = "rec"
			f.bphase_f = 0.0
			if f.bt <= 0.0:
				f.atk_n += 1
				if f.atk_n % 2 == 0:
					_boss_expose(f, 2.4, false)
				else:
					f.bst = "idle"
					f.bt = 0.6
		"expose":
			f.bphase = "exposed"
			f.bphase_f = clampf(1.0 - f.bt / f.get("exp_len", 2.4), 0.0, 1.0)
			if f.bt <= 0.0:
				f.bst = "idle"
				f.bt = 0.5
		"trans":
			f.bphase = "roar"
			f.bphase_f = clampf(1.0 - f.bt / 1.5, 0.0, 1.0)
			if f.bt <= 0.0:
				f.bst = "idle"
				f.bt = 0.6
	f.mv = move_toward(f.mv, 1.0 if f.moving else 0.0, dt * 8.0)

func _boss_transition(f: Dictionary, n: int):
	f.bn = n
	f.bst = "trans"
	f.bt = 1.5
	f.invuln = 1.5
	f.atk_i = 0
	f.tele = 0.0
	hazards = hazards.filter(func(hz): return hz.kind in ["flame", "arrowfall"])
	bolts = bolts.filter(func(bo): return bo.team == 0)
	_boss_summon(f, 2 if n == 2 else 3)
	banner = "THE KING RAGES" if n == 3 else "THE KING STIRS"
	banner_t = 1.4
	b.events.append("wave")

func _boss_expose(f: Dictionary, length: float, forced: bool):
	f.bst = "expose"
	f.bt = length
	f["exp_len"] = length
	f.poise = 0
	f.tele = 0.0
	if forced:
		hazards = hazards.filter(func(hz): return hz.kind in ["flame", "arrowfall"])
		_popup(f.x, f.y - 190.0, "STAGGERED!", Color("ffe08a"), 1.0)
		b.fx(f.x, f.y - 60.0, "slam", Color("dba73f"), {"life": 0.6})

func _boss_pick(f: Dictionary):
	var seqs = [["spear", "tide", "summon", "spear"], ["rain", "spear", "tide", "summon", "rain"], ["tide", "rain", "spear", "summon", "rain", "tide"]]
	var seq = seqs[f.bn - 1]
	var name = seq[f.atk_i % seq.size()]
	f.atk_i += 1
	if absf(hero.x - f.x) < 190.0 and f.stomp_cd <= 0.0:
		name = "stomp"
		f.atk_i -= 1
	if name == "summon" and foe_count() > 5:
		name = "rain" if f.bn >= 2 else "spear"
	f.batk = name
	f.bst = "tele"
	f.bt = 0.0
	f.st_t = 0.0
	f["bfired"] = false
	match name:
		"spear":
			var n = f.bn
			for i in n:
				var warn = 0.95 + i * 0.6
				hz_counter += 1
				hazards.append({"id": hz_counter, "kind": "spike", "x": hero.x + (0.0 if i == 0 else (170.0 if i % 2 == 1 else -170.0)), "t": -0.0, "warn": warn, "lock": warn - 0.4, "life": warn + 0.45, "r": 60.0, "dmg": f.damage * 1.25, "done": false, "track": i == 0, "delay0": 0.0})
				if i > 0:
					hazards[hazards.size() - 1].track = true
			f.bt = 0.95 + (n - 1) * 0.6 + 0.5
			f["bt_total"] = f.bt
		"tide":
			f.bt = 1.0 + (0.8 if f.bn == 3 else 0.0) + 0.7
			f["bt_total"] = f.bt
		"rain":
			var n2 = 4 if f.bn == 2 else 6
			for i in n2:
				var ox = 0.0 if i == 0 else b.rng.randf_range(-280.0, 280.0)
				hz_counter += 1
				hazards.append({"id": hz_counter, "kind": "drop", "x": clampf(hero.x + ox, ARENA_L + 30.0, ARENA_R - 30.0), "t": 0.0, "warn": 0.9 + i * 0.27, "lock": 0.0, "life": 0.9 + i * 0.27 + 0.4, "r": 78.0, "dmg": f.damage * 0.85, "done": false, "track": false})
			f.bt = 0.9 + n2 * 0.27 + 0.3
			f["bt_total"] = f.bt
		"stomp":
			f.bt = 0.85
			f["bt_total"] = 0.85
			f.stomp_cd = 6.0
		"summon":
			f.bt = 1.2
			f["bt_total"] = 1.2

func _boss_tele(f: Dictionary, dt: float):
	f.st_t += dt
	var total = f.bt_total
	var prog = clampf(f.st_t / total, 0.0, 1.0)
	f.bphase = f.batk
	f.bphase_f = prog
	f.tele = prog
	match f.batk:
		"tide":
			if not f.bfired and f.st_t >= 1.0:
				f.bfired = true
				bolts.append({"kind": "tide", "x": f.x + f.face * 40.0, "y": FLOOR_Y, "vx": f.face * 500.0, "dmg": f.damage * 1.05, "team": 1, "life": 3.0, "hit": [], "face": f.face, "age": 0.0, "src": f.id})
				f.atk_x = f.x + f.face * 200.0
				f.atk_t = b.time
				b.fx(f.x + f.face * 60.0, FLOOR_Y - 10.0, "slam", Color("382431"), {"life": 0.5})
			if f.bn == 3 and f.bfired and not f.get("bfired2", false) and f.st_t >= 1.8:
				f["bfired2"] = true
				bolts.append({"kind": "tide", "x": f.x + f.face * 40.0, "y": FLOOR_Y, "vx": f.face * 560.0, "dmg": f.damage * 1.05, "team": 1, "life": 3.0, "hit": [], "face": f.face, "age": 0.0, "src": f.id})
				f.atk_t = b.time
		"stomp":
			if not f.bfired and f.st_t >= 0.85:
				f.bfired = true
				f.atk_t = b.time
				if absf(hero.x - f.x) <= 215.0:
					hurt_hero(f.damage * 1.1, f.x, {"tag": "stomp", "heavy": true, "knock": 50.0})
				else:
					_credit_dodge(f.id)
				b.fx(f.x, FLOOR_Y - 10.0, "slam", Color("d76540"), {"life": 0.7})
		"summon":
			if not f.bfired and f.st_t >= 1.0:
				f.bfired = true
				_boss_summon(f, 2 if f.bn == 1 else 3)
		"spear", "rain":
			if not f.bfired and f.st_t >= 0.9:
				f.bfired = true
				f.atk_t = b.time
	if f.bt <= 0.0:
		f.bst = "rec"
		f.bt = 0.5
		f.tele = 0.0
		f.batk = ""

func _boss_summon(f: Dictionary, n: int):
	for i in n:
		var fk = "scrib"
		if f.bn == 3 and i == n - 1:
			fk = "fuse"
		if foe_count() >= 8:
			break
		var x = clampf(hero.x + (i - (n - 1) * 0.5) * 220.0 + b.rng.randf_range(-40.0, 40.0), ARENA_L + 20.0, ARENA_R - 20.0)
		if absf(x - hero.x) < 140.0:
			x = clampf(hero.x + 200.0 * (1.0 if i % 2 == 0 else -1.0), ARENA_L + 20.0, ARENA_R - 20.0)
		_add_foe(fk, x, false)
		b.fx(x, FLOOR_Y - 10.0, "hs_nova", Color("382431"), {"r": 70.0, "life": 0.4})

func _boss_down(f: Dictionary):
	boss_dead = true
	hazards.clear()
	bolts = bolts.filter(func(bo): return bo.team == 0)
	for g in foes():
		g.hp = 0.0
		g.died_t = b.time
		if not g.get("dead_done", false):
			# summons that fall with the King still count as kills (XP, kill stats)
			b.kills += 1
			stats.kills += 1
			kills_by[g.fk] = int(kills_by.get(g.fk, 0)) + 1
		g["dead_done"] = true
		b.fx(g.x, g.y - 25.0, "burst", Color("d76540"), {})
	round_clear_bonus()
	# finishing touches: a fast, clean victory scores far more than a slow, bloody one
	score += int(maxf(0.0, 300.0 - b.time) * 8.0) + int(clampf(hero.hp / max_hp, 0.0, 1.0) * 1500.0)
	phase = "victory"
	phase_t = 1.6
	banner = "VICTORY"
	banner_t = 1.6
	rounds_cleared = ROUNDS
	b.fx(f.x, f.y - 60.0, "comet", Color("dba73f"), {"life": 0.8})

# =============================================================================================
# round flow, draft, score
# =============================================================================================
func _check_round_clear():
	if round_no == ROUNDS:
		return
	if spawn_i >= spawns.size() and foe_count() == 0:
		round_clear_bonus()
		rounds_cleared = round_no
		phase = "clear"
		phase_t = 1.3
		banner = "ROUND CLEAR"
		banner_t = 1.2
		_heal(max_hp * 0.08)
		b.events.append("victory")
		pickups.clear()

func round_clear_bonus():
	if not round_hit:
		score += 500
		_popup(hero.x, hero.y - 150.0, "FLAWLESS +500", Color("dba73f"), 1.2)

func _open_draft():
	draft = _roll_draft()
	draft_open = true
	phase = "draft"

func _roll_draft() -> Array:
	var pool: Array = []
	for i in BOONS.size():
		var bn = BOONS[i]
		if boon(bn.id) < bn.max:
			pool.append(i)
	# shuffle deterministically
	for i in range(pool.size() - 1, 0, -1):
		var j = b.rng.randi_range(0, i)
		var tmp = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	var out = pool.slice(0, 3)
	var fresh_i = 5
	if hero.hp / max_hp < 0.5 and fresh_i in pool and fresh_i not in out:
		out[0] = fresh_i
	return out

func pick_boon(slot: int) -> bool:
	if not draft_open or slot < 0 or slot >= draft.size():
		return false
	var bn = BOONS[draft[slot]]
	boons[bn.id] = boon(bn.id) + 1
	match bn.id:
		"paper":
			var add = hero.hp_max * 0.2
			hero.hp_max += add
			hero.hp += add
			max_hp = hero.hp_max
		"fresh":
			_heal(max_hp * 0.4)
	draft_open = false
	draft = []
	_begin_round(round_no + 1)
	return true

func grade() -> String:
	if par_score <= 0:
		return "C"
	var ratio = float(score) / float(par_score + 3000)
	if ratio >= 1.9: return "S"
	if ratio >= 1.65: return "A"
	if ratio >= 1.4: return "B"
	return "C"

func grade_index() -> int:
	return GRADES.find(grade())

func stars() -> int:
	if not b.won:
		return 0
	return 1 + (1 if grade_index() >= 1 else 0) + (1 if grade_index() >= 2 else 0)

## Which of the three mastery goals this run satisfied: [clear, feat, grade].
func goals_met() -> Array:
	var feat = stats[FEATS[hid]] >= FEAT_TARGET[hid]
	return [b.won, b.won and feat, b.won and grade_index() >= 2]

# =============================================================================================
# HUD helpers and bot-facing queries
# =============================================================================================
func threat_eta() -> float:
	## Seconds until the soonest thing that can hurt the hero from where it stands (999 = safe).
	var best = 999.0
	var hx = hero.x
	for z in tele_zones:
		var f = _unit_by_id(z.id)
		if f.is_empty():
			continue
		var total = z.total
		var left = (1.0 - z.p) * total / (0.35 if focus_t > 0.0 else 1.0)
		var inside = false
		match z.kind:
			"box", "lane":
				inside = hx >= minf(z.x0, z.x1) and hx <= maxf(z.x0, z.x1)
			"circle":
				inside = absf(hx - z.x0) <= z.r
		if inside:
			if z.kind == "lane":
				left += absf(hx - f.x) / z.get("speed", 640.0)
			best = minf(best, left)
	for bo in bolts:
		if bo.team == 1:
			var d = (hx - bo.x) * bo.vx
			if d > 0.0:
				best = minf(best, absf(hx - bo.x) / absf(bo.vx))
	for hz in hazards:
		if hz.kind in ["spike", "drop"] and absf(hz.x - hx) <= hz.r + 20.0 and hz.t < hz.warn:
			best = minf(best, hz.warn - hz.t)
	if not boss.is_empty() and boss.hp > 0 and boss.bst == "tele" and boss.batk == "stomp" and absf(hx - boss.x) <= 215.0:
		best = minf(best, maxf(0.0, 0.85 - boss.st_t))
	return best

func _unit_by_id(id: int) -> Dictionary:
	for u in b.units:
		if u.id == id:
			return u
	return {}

func nearest_foe() -> Dictionary:
	var best: Dictionary = {}
	var bd = INF
	for f in foes():
		var d = absf(f.x - hero.x)
		if d < bd:
			bd = d
			best = f
	return best

func kit_line() -> String:
	match hid:
		0: return "Combo %d of 3, the third is heavy" % (combo + 1 if combo_t > 0.0 else 1)
		1: return "Draw %d%%, release to fire" % int(clampf((draw_t - 0.25) / 0.7, 0.0, 1.0) * 100.0) if st == "draw" else "Tap to shoot, hold to draw"
		2:
			var n = 0
			for f in foes():
				if f.burn > 0.0: n += 1
			return "Burning %d: Nova detonates them" % n
		3: return "Stored %d: Bulwark releases it" % int(retaliate)
		4: return "Steps %d of 2: stab from behind" % charges
		5: return ("Airborne: tap dive to land" if st == "air" else "Rise dodges ground attacks")
	return ""

func kit_frac() -> float:
	match hid:
		0: return combo_t / 0.55 if combo_t > 0.0 else 0.0
		1: return clampf((draw_t - 0.25) / 0.7, 0.0, 1.0) if st == "draw" else 0.0
		2:
			var n = 0
			for f in foes():
				if f.burn > 0.0: n += 1
			return minf(1.0, n / 5.0)
		3: return retaliate / 400.0
		4: return float(charges) / 2.0
		5: return clampf(air_t / 1.05, 0.0, 1.0) if st == "air" else 0.0
	return 0.0

func dodge_label() -> String:
	match hid:
		3: return "GUARD"
		5: return "DIVE" if st == "air" else "RISE"
	return "DODGE" if charges > 0 else "DODGE"

func dodge_frac() -> float:
	## 1.0 = ready.
	match hid:
		3: return 1.0
		5: return 1.0 if sol_cd <= 0.0 or st == "air" else 1.0 - sol_cd / maxf(0.01, _dodge_cd())
	if charges >= 1:
		return 1.0
	return 1.0 - charge_t / maxf(0.01, _dodge_cd())

func _update_hint():
	hint = ""
	if banner_t > 0.0 or draft_open:
		return
	var f = nearest_foe()
	if phase == "fight" and not boss.is_empty() and boss.hp > 0:
		match boss.bst:
			"expose": hint = "The King is exposed: hit it now! (+60% damage)"
			"tele":
				match boss.batk:
					"spear": hint = "Quill strike: keep moving, then dodge when the mark locks!"
					"tide": hint = "Ink tide: dodge through the wave%s" % (" or rise over it!" if hid == 5 else "!")
					"rain": hint = "Ink rain: leave the red circles!"
					"stomp": hint = "Stomp: get out of the ring!"
					"summon": hint = "The King calls reinforcements."
			_: hint = "Heavy hits stagger the King. Three of them expose it." if boss.poise > 0 else ""
		return
	if tele_zones.size() > 0:
		hint = "Red zone: %s" % ("raise your guard just before the hit to parry!" if hid == 3 else "tap Dodge just before it lands!")
	elif skill_ready():
		hint = "Ink full: tap %s!" % kit.skill.capitalize()
	elif not f.is_empty() and f.fk == "warden" and f.gbreak <= 0.0:
		hint = "Tome warden: its shield blocks the front. Hit it from behind or with a heavy hit."
	elif not f.is_empty() and f.fk == "fuse" and f.st == "fuse":
		hint = "Fuse imp: kill it far away or get out of the circle!"
	elif round_no == 1 and stats.kills == 0 and phase == "fight":
		hint = "Imps come from both gates. Hold attack to fight, and watch for red zones."

func zn_total(f: Dictionary) -> float:
	return FOES[f.fk].wind * (0.9 if f.get("elite", false) else 1.0)

func spawn_foe(fk: String, x: float, elite: bool = false) -> Dictionary:
	## Public entry for tests and tools: put one foe in the arena right now.
	return _add_foe(fk, x, elite)

func goal_text(hero_index: int, i: int) -> String:
	return FEAT_TEXT[hero_index] if i == 1 else GOAL_TITLES[i]
