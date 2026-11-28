extends RefCounted
## BOSS RUSH: the region bosses back to back, with your army. This file holds the rules (what is in a run, how each fight
## is built, what carries over, what a run pays); battle.gd runs a fight as mode "Rush" through the ordinary boss state
## machine, main.gd + rush_screen.gd draw the menu, the rests between fights and the result.
##
## THE RUN     The lineup is the region bosses the player has already beaten in the campaign, in campaign order
##             (stage 6, 12, 18 ...). It needs at least MIN_BOSSES. A boss not yet beaten is never named: the menu
##             shows a masked "???" and the Chronicle entry stays locked, so nothing is spoiled.
## EACH FIGHT  The boss stage's own rules (hazards, weather, raids, tides) with the lead-in patrols cut: the boss arrives
##             after GATE_AT seconds. Difficulty (boss and minion health, strike damage) is the campaign stage's own,
##             raised to at least DIFFICULTY[fight]: early bosses are strengthened to Rush level and later fights are stronger still.
## CARRIES     Keep health, ink (mana), ink-well level, every spell / troop / hero / ballista cooldown, the hero, and every
##             surviving troop with the health it has. Buffs, hazards, enemy units and the field do not.
## REST        Between fights the army recovers a little: the keep +REST_KEEP, ink +REST_MANA of the reservoir, troops
##             +REST_TROOPS of their health, cooldowns -REST_COOLDOWN seconds. Not a full reset: a bad fight shows in the next.
## ENDING      Beat the last boss ("cleared"); stop between fights ("cashed": everything banked is paid); fall in a fight or
##             abandon ("fell" / "abandoned": FALL_SHARE of what was banked is paid).
## PAYS        BOUNTY_SHARE of the stage's campaign reward per boss, +BOUNTY_RAMP per fight into the run, banked as bosses fall;
##             a cleared run adds CLEAR_BONUS. About half the campaign's gold per minute: worth running, never worth skipping the campaign.
const Content = preload("res://scripts/content.gd")
const MIN_BOSSES = 2
## Difficulty of fight number i (campaign difficulty is a multiplier on boss and minion health; strikes scale with its root).
## A lineup is always a prefix of the seven bosses, so fight i is always boss i. Every fight is at least as strong as the last,
## and the early bosses are raised well above their campaign strength: the army that beat them is the finished campaign army.
const DIFFICULTY = [4.0, 3.0, 4.0, 5.0, 5.5, 6.0, 6.5]
const GATE_AT = 2.0
const REST_KEEP = 0.30
const REST_MANA = 0.35
const REST_TROOPS = 0.35
const REST_COOLDOWN = 10.0
const BOUNTY_SHARE = 0.5
const BOUNTY_RAMP = 0.08
const CLEAR_BONUS = 0.25
const FALL_SHARE = 0.6

# ---- the lineup ---------------------------------------------------------------------------------------------------------
static func boss_stages() -> Array:
	## The finale stage of every region: 6, 12, 18 ... 42.
	var out: Array = []
	for r in Content.region_count(): out.append(Content.region_first(r) + Content.region_size(r) - 1)
	return out

static func lineup(p) -> Array:
	## Boss stages the player has beaten, from the first, without gaps.
	var out: Array = []
	for s in boss_stages():
		if int(p.data.stars.get(str(s), 0)) <= 0: break
		out.append(s)
	return out

static func unlocked(p) -> bool:
	return lineup(p).size() >= MIN_BOSSES

static func boss_name(stage: int) -> String:
	return str(Content.region_info(Content.region_of(stage)).finale)

static func boss_id(stage: int) -> String:
	var key = Content.stage(stage).boss_key
	return "boss:" + (key if key != "" else "gatekeeper")

static func bounty(stage: int, fight: int) -> int:
	return int(BOUNTY_SHARE * (100 + 22 * stage) * (1.0 + BOUNTY_RAMP * fight))

static func banked(stages: Array, felled: int) -> int:
	var n = 0
	for i in mini(felled, stages.size()): n += bounty(int(stages[i]), i)
	return n

# ---- one fight ------------------------------------------------------------------------------------------------------------
static func difficulty_for(base: float, fight: int) -> float:
	return maxf(base, DIFFICULTY[mini(fight, DIFFICULTY.size() - 1)])

static func fight_stage(stage: int, fight: int) -> Dictionary:
	## Stage data for fight number `fight` (0-based) against the boss of campaign stage `stage`.
	var d = Content.stage(stage)
	var arrive = 0.0
	var arrival: Array = []
	for w in d.waves:
		if "boss" in w[2] or (w[2].is_empty() and d.boss_key == ""):
			arrive = float(w[0])
			arrival = [GATE_AT, str(w[1]), w[2].duplicate()]
			break
	var shift = arrive - GATE_AT
	var waves: Array = [arrival]
	for w in d.waves:
		if float(w[0]) > arrive: waves.append([float(w[0]) - shift, w[1], w[2].duplicate()])
	d.waves = waves
	d.name = boss_name(stage)
	d.difficulty = difficulty_for(float(d.difficulty), fight)
	d.boss_only = true
	d["gate_at"] = GATE_AT
	d.lesson = "Keep health, ink, cooldowns and survivors carry to the next fight. Stop between fights to cash out."
	d.new = []
	if not d.raid.is_empty(): d.raid.first = maxf(8.0, float(d.raid.first) - shift)
	if not d.blizzard.is_empty(): d.blizzard.first = maxf(6.0, float(d.blizzard.first) - shift)
	return d

# ---- carry-over and rest ------------------------------------------------------------------------------------------------
static func capture(b) -> Dictionary:
	## The state of a won fight that the next fight inherits (before the rest).
	var troops: Array = []
	for u in b.units:
		if u.team != 0 or u.hp <= 0 or u.get("wagon", false): continue
		troops.append({"role": int(u.role), "rank": int(u.rank), "hero": bool(u.hero), "hero_id": int(u.get("hero_id", -1)), "frac": clampf(u.hp / u.hp_max, 0.0, 1.0)})
	return {"castle": clampf(b.castle_hp / b.castle_max, 0.0, 1.0), "mana": b.mana, "boost": b.boost, "spawn_cds": b.spawn_cds.duplicate(), "skill_cds": b.skill_cds.duplicate(), "hero_cooldown": b.hero_cooldown, "hero_skill_cd": b.hero_skill_cd, "ballista_cd": b.ballista_cd, "troops": troops}

static func rested(c: Dictionary, mana_max: float) -> Dictionary:
	## The carried state after the rest between fights (a copy).
	var r = c.duplicate(true)
	r.castle = minf(1.0, float(c.castle) + REST_KEEP)
	r.mana = minf(mana_max, float(c.mana) + REST_MANA * mana_max)
	for key in ["spawn_cds", "skill_cds"]:
		for k in r[key]: r[key][k] = maxf(0.0, float(r[key][k]) - REST_COOLDOWN)
	for key in ["hero_cooldown", "hero_skill_cd", "ballista_cd"]:
		r[key] = maxf(0.0, float(c[key]) - REST_COOLDOWN)
	for t in r.troops: t.frac = minf(1.0, float(t.frac) + REST_TROOPS)
	return r

static func apply(b, c: Dictionary):
	## Put a carried (already rested) state into a fresh Rush battle.
	b.boost = int(c.boost)
	b.income += 3.5 * b.boost
	b.mana_max += 65.0 * b.boost
	b.mana = minf(b.mana_max, float(c.mana))
	b.castle_hp = b.castle_max * float(c.castle)
	b.spawn_cds = c.spawn_cds.duplicate()
	b.skill_cds = c.skill_cds.duplicate()
	b.hero_cooldown = float(c.hero_cooldown)
	b.hero_skill_cd = float(c.hero_skill_cd)
	b.ballista_cd = float(c.ballista_cd)
	var i = 0
	for t in c.troops:
		if b.count_team(0) >= b.LIMIT / 2: break
		var spec = Content.hero(int(t.hero_id), int(b.profile.data.hero_levels[int(t.hero_id)]), b.profile.data.hero_stats[int(t.hero_id)]) if t.hero else Content.unit(int(t.role), int(t.rank))
		var u = b.add_unit(spec, 0, b.LEFT + 70.0 + i * 24.0)
		u.hp = u.hp_max * float(t.frac)
		if t.hero:
			b.hero_id = u.id
			if b.hl != null: b.hl.on_deploy(u)  # a carried hero keeps what its level has taught it (hero_kit.gd)
		i += 1

# ---- a run ----------------------------------------------------------------------------------------------------------------
## A run in progress. State only; main.gd drives the fights (see main.gd rush_* functions).
var stages: Array = []       # campaign stage numbers of the lineup
var fight = 0                # index of the current / next fight
var felled = 0
var seconds = 0.0            # simulated seconds spent fighting (the "time" of the run's record)
var kills = 0
var seed_value = 1
var carry: Dictionary = {}   # captured state waiting for the next fight (empty before the first)
var outcome = ""             # "" while running, then cleared / cashed / fell / abandoned

static func start(p, seed_in: int = 0) -> Object:
	var run = load("res://scripts/boss_rush.gd").new()
	run.stages = lineup(p)
	run.seed_value = seed_in if seed_in != 0 else int(Time.get_ticks_usec() % 100000) + 1
	return run

func stage() -> int:
	return int(stages[mini(fight, stages.size() - 1)])

func fight_seed() -> int:
	return seed_value * 100 + fight + 1

func more() -> bool:
	return fight < stages.size()

func finish_fight(b):
	## Call when a Rush battle has ended. Returns true when the run goes on (the player won and there is another boss).
	seconds += b.time
	kills += b.kills
	if not b.won:
		outcome = "fell"
		return false
	felled += 1
	fight += 1
	carry = capture(b)
	if not more():
		outcome = "cleared"
		return false
	return true

func end_run(kind: String):
	outcome = kind

func summary() -> Dictionary:
	return {"felled": felled, "lineup": stages, "outcome": outcome, "seconds": seconds, "kills": kills}

func next_state(mana_max: float) -> Dictionary:
	return rested(carry, mana_max)
