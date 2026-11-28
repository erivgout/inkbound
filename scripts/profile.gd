extends RefCounted
const Content = preload("res://scripts/content.gd")
const Chronicle = preload("res://scripts/chronicle.gd")
const BossRush = preload("res://scripts/boss_rush.gd")
const Kit = preload("res://scripts/hero_kit.gd")
const SAVE_PATH = "user://campaign.json"
var data: Dictionary
var path: String
var save_error = ""

func _init(save_path: String = SAVE_PATH):
	path = save_path
	data = defaults()
	load_profile()

func defaults() -> Dictionary:
	return {"version": 1, "gold": 450, "unlocked_stage": 1, "stars": {}, "ranks": [0, 0, 0, 0, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1], "deck": [0, 1, 2, 3], "hero": 0, "hero_levels": [1, 1, 1, 1, 1, 1], "hero_xp": [0, 0, 0, 0, 0, 0], "hero_stats": [{}, {}, {}, {}, {}, {}], "hero_points": [3, 3, 3, 3, 3, 3], "skills": [0, 1, 2], "skill_levels": [1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], "upgrades": {"castle": 0, "income": 0, "capacity": 0, "ballista": 0, "attack": 0, "health": 0}, "items": [], "equipment": [-1, -1, -1, -1], "records": {}, "wins": 0, "kills": 0, "settings": {"sound": true, "music": true, "haptics": true, "low_fx": false}, "tutorial_seen": false, "hero_trial": {"best": [0, 0, 0, 0, 0, 0], "clears": [0, 0, 0, 0, 0, 0], "goals": [0, 0, 0, 0, 0, 0], "runs": [0, 0, 0, 0, 0, 0]}, "battle_speed": 1, "chronicle": {"seen": [], "viewed": []}, "rush": {"best": 0, "runs": 0, "clears": 0, "times": {}}, "hero_kit": {"seen": [1, 1, 1, 1, 1, 1], "coached": [1, 1, 1, 1, 1, 1]}}

func load_profile():
	for candidate in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var parser = JSON.new()
		if parser.parse(FileAccess.get_file_as_string(candidate)) != OK:
			continue
		var parsed = normalize_numbers(parser.data)
		if parsed is Dictionary and parsed.get("version") == 1 and valid(parsed):
			var had_chronicle = parsed.has("chronicle")
			data.merge(parsed, true)
			migrate()
			if not had_chronicle: Chronicle.backfill(self)  # a save from before the Chronicle: credit what it has already met
			return

func migrate():
	## The campaign grew past the 30 stages a version-1 save could reach. A save that cleared the old last stage
	## (unlocked_stage == 30, stage 30 starred) has simply not been given the next stage yet: open it.
	var u = int(data.unlocked_stage)
	if u < Content.stage_count() and int(data.stars.get(str(u), 0)) > 0:
		data.unlocked_stage = u + 1

func normalize_numbers(value):
	# JSON numbers load as floats; typed IDs must remain integer Array members.
	if value is float: return int(value)
	if value is Array:
		var output = []
		for element in value: output.append(normalize_numbers(element))
		return output
	if value is Dictionary:
		var output = {}
		for key in value: output[key] = normalize_numbers(value[key])
		return output
	return value

func valid(d: Dictionary) -> bool:
	for key in ["tutorial_seen", "hero_tutorial_seen"]:
		if d.has(key) and not d[key] is bool: return false
	if d.has("hero_trial") and not valid_trial(d.hero_trial): return false
	if d.has("battle_speed") and (not d.battle_speed is int or d.battle_speed < 1 or d.battle_speed > 3): return false
	if d.has("chronicle") and not valid_chronicle(d.chronicle): return false
	if d.has("rush") and not valid_rush(d.rush): return false
	if d.has("hero_kit") and not valid_kit(d.hero_kit): return false
	for pair in [["ranks", 16], ["hero_levels", 6], ["hero_xp", 6], ["hero_stats", 6], ["hero_points", 6], ["skill_levels", 20], ["equipment", 4]]:
		if not d.get(pair[0]) is Array or d[pair[0]].size() != pair[1]:
			return false
	for key in ["stars", "upgrades", "records", "settings"]:
		if not d.get(key) is Dictionary:
			return false
	if not d.get("deck") is Array or d.deck.size() < 1 or d.deck.size() > 6:
		return false
	for id in d.deck:
		if not id is int or id < 0 or id > 15:
			return false
		if not d.ranks[id] is int or d.ranks[id] < 0: return false
	for spec in [["ranks", -1, 4], ["hero_levels", 1, 1000000], ["hero_xp", 0, 1000000000], ["hero_points", 0, 1000000000], ["skill_levels", 0, 5], ["equipment", -1, 23]]:
		for value in d[spec[0]]:
			if not value is int or value < spec[1] or value > spec[2]: return false
	if not d.get("skills") is Array or d.skills.size() > 3: return false
	for id in d.skills:
		if not id is int or id < 0 or id >= 20: return false
	if not d.get("items") is Array: return false
	for id in d.items:
		if not id is int or id < 0 or id >= 24: return false
	for stats in d.hero_stats:
		if not stats is Dictionary: return false
		for key in stats:
			if key not in ["power", "vitality", "agility"] or not stats[key] is int or stats[key] < 0: return false
	for key in defaults().upgrades:
		if not d.upgrades.get(key) is int or d.upgrades[key] < 0 or d.upgrades[key] > 20: return false
	for key in defaults().settings:
		if not d.settings.get(key) is bool: return false
	for key in ["gold", "hero", "unlocked_stage", "wins", "kills"]:
		if not d.get(key) is int or d[key] < 0: return false
	for value in d.stars.values():
		if not value is int or value < 0 or value > 3: return false
	for value in d.records.values():
		if not value is int or value < 0: return false
	return d.hero < 6 and d.unlocked_stage >= 1 and d.unlocked_stage <= Content.stage_count()

func save() -> bool:
	var file = FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		save_error = "Unable to write progress. Check available storage."
		return false
	file.store_string(JSON.stringify(data))
	file.close()
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
	var err = DirAccess.rename_absolute(path + ".tmp", path)
	save_error = "" if err == OK else "Unable to save progress."
	return err == OK

func spend(amount: int) -> bool:
	if data.gold < amount:
		return false
	data.gold -= amount
	return true

func unit_price(role: int) -> int:
	return 100 + role * 35 if data.ranks[role] < 0 else int(100 * pow(2.0, data.ranks[role]) + role * 20)

func buy_unit(role: int) -> bool:
	if role < 0 or role >= 16 or data.ranks[role] >= 4 or not spend(unit_price(role)):
		return false
	data.ranks[role] += 1
	if data.deck.size() < 6 and role not in data.deck:
		data.deck.append(role)
	save()
	return true

func toggle_unit(role: int) -> bool:
	if data.ranks[role] < 0:
		return false
	if role in data.deck:
		if data.deck.size() == 1:
			return false
		data.deck.erase(role)
	elif data.deck.size() < 6:
		data.deck.append(role)
	else:
		return false
	save()
	return true

func upgrade_price(key: String) -> int:
	return int(100 + data.upgrades[key] * 55)

func buy_upgrade(key: String) -> bool:
	if data.upgrades[key] >= 20 or not spend(upgrade_price(key)):
		return false
	data.upgrades[key] += 1
	save()
	return true

func buy_skill(index: int) -> bool:
	var level = data.skill_levels[index]
	if level >= 5 or not spend(120 + index * 25 + level * 100):
		return false
	data.skill_levels[index] += 1
	save()
	return true

func toggle_skill(index: int) -> bool:
	if data.skill_levels[index] == 0:
		return false
	if index in data.skills:
		data.skills.erase(index)
	elif data.skills.size() < 3:
		data.skills.append(index)
	else:
		return false
	save()
	return true

func buy_item(index: int) -> bool:
	if index in data.items or not spend(160 + (index / 4) * 140):
		return false
	data.items.append(index)
	data.equipment[index % 4] = index
	save()
	return true

func item_bonus(slot: int) -> float:
	var id = data.equipment[slot]
	return 0.0 if id < 0 else 0.05 * (1 + int(id) / 4)

func allocate(stat: String) -> bool:
	var h = int(data.hero)
	if data.hero_points[h] <= 0 or stat not in ["power", "vitality", "agility"]:
		return false
	data.hero_points[h] -= 1
	data.hero_stats[h][stat] = data.hero_stats[h].get(stat, 0) + 1
	save()
	return true

# ---- economy ------------------------------------------------------------------------------------------------------
# ONE yardstick for every mode. The campaign is the main income: a stage clear pays 100 + 22 x stage, and the scripted
# player earns about gold_rate(stage) gold per minute doing it (measured: ~170/min at stage 1, ~250 at 12, ~450 at 30+).
# Every other mode is a side income that pays SIDE_SHARE of that rate for the minutes actually fought (never less than
# MIN_FIGHT, so a 15-second stomp is not a faster grind than the campaign). Nothing else can out-earn a campaign replay
# per minute, and nothing is worth ignoring: a Quick win still pays more than an evolution (100-200 at the start).
const SIDE_SHARE = 0.6
const MIN_FIGHT = 60.0
const HELL_WAVE_CAP = 30       # Hell pays 30 gold per wave survived, up to wave 30 (~12 minutes)
const HERO_RUN_MINUTES = 2.6   # an Ink Trial run takes about this long for an average player

static func gold_rate(equivalent_stage: float) -> float:
	## Gold per minute the campaign pays at this stage (or stage-equivalent for the other modes).
	return 150.0 + 7.5 * equivalent_stage

static func side_gold(equivalent_stage: float, seconds: float) -> int:
	return int(SIDE_SHARE * gold_rate(equivalent_stage) * maxf(seconds, MIN_FIGHT) / 60.0)

func reward(mode: String, stage_index: int, won: bool, stars: int, kills: int, wave: int, seconds: float = -1.0) -> Dictionary:
	var eff = stage_index if mode == "Campaign" else mini(stage_index, Content.GENERIC_CAP)  # Quick / Hell / Special do not scale past stage 30
	var win_gold = (100 + eff * 22) if mode == "Campaign" else side_gold(eff, seconds)
	var gold = int(win_gold if won else 30 + mini(kills, 80) * 2)
	# Existing stars also serve as the claim record, including version-1 saves.
	var chapter_bonus = Content.finale_bonus(stage_index) if mode == "Campaign" and Content.is_finale(stage_index) and stage_index <= Content.stage_count() and won and data.stars.get(str(stage_index), 0) == 0 else 0
	gold += chapter_bonus
	if mode == "Hell":
		gold += mini(wave, HELL_WAVE_CAP) * 30
	if won:
		data.wins += 1
		if mode == "Campaign":
			data.unlocked_stage = mini(Content.stage_count(), maxi(data.unlocked_stage, stage_index + 1))
			data.stars[str(stage_index)] = maxi(data.stars.get(str(stage_index), 0), stars)
	data.gold += gold
	data.kills += kills
	data.records[mode] = maxi(data.records.get(mode, 0), wave if mode == "Hell" else (stage_index if won else 0))
	var h = int(data.hero)
	var xp = 30 + kills * 3 + (70 if won else 0)
	var lv = grant_xp(h, xp)
	save()
	return {"gold": gold, "xp": xp, "stars": stars if won else 0, "chapter_bonus": chapter_bonus, "hero": h, "level_from": lv.from, "level_to": lv.to}

# ---- hero levels and kits -----------------------------------------------------------------------------------------
# A level costs level x 100 experience (no cap) and grants 3 stat points. Every level that reaches a hero_kit.gd unlock
# teaches the hero something: unlocks are derived from the level, so there is nothing to migrate for old saves.
# data.hero_kit = {"seen": [6 levels], "coached": [6 levels]}: how far each hero's unlocks have been shown in the Armory
# (NEW marks) and explained in the Ink Trial. Optional in saves: the defaults make every unlock of a levelled hero "new" once.
func grant_xp(h: int, xp: int) -> Dictionary:
	## Adds experience to a hero and levels them. Returns {from, to} (the level before and after).
	var from_level = int(data.hero_levels[h])
	data.hero_xp[h] += xp
	while data.hero_xp[h] >= data.hero_levels[h] * 100:
		data.hero_xp[h] -= data.hero_levels[h] * 100
		data.hero_levels[h] += 1
		data.hero_points[h] += 3
	return {"from": from_level, "to": int(data.hero_levels[h])}

func hero_level(h: int = -1) -> int:
	return int(data.hero_levels[int(data.hero) if h < 0 else h])

func kit_unlocked(h: int = -1) -> Array:
	var i = int(data.hero) if h < 0 else h
	return Kit.unlocked(i, hero_level(i))

func kit_new(h: int) -> Array:
	## Unlocks the player has not yet been shown in the Armory.
	return Kit.gained(h, int(data.hero_kit.seen[h]), hero_level(h))

func kit_to_coach(h: int) -> Array:
	## Unlocks not yet explained in the Ink Trial.
	return Kit.gained(h, int(data.hero_kit.coached[h]), hero_level(h))

func kit_mark_seen(h: int):
	if int(data.hero_kit.seen[h]) < hero_level(h):
		data.hero_kit.seen[h] = hero_level(h)
		save()

func kit_mark_coached(h: int):
	if int(data.hero_kit.coached[h]) < hero_level(h):
		data.hero_kit.coached[h] = hero_level(h)
		save()

func valid_kit(k) -> bool:
	if not k is Dictionary: return false
	for key in ["seen", "coached"]:
		if not k.get(key) is Array or k[key].size() != 6: return false
		for v in k[key]:
			if not v is int or v < 1 or v > 1000000: return false
	return true

# ---- Hero Ink Trial (Hero mode) ------------------------------------------------------------------------------
# data.hero_trial is optional in saves: version-1 files written before Hero mode was redesigned simply lack it
# and keep the defaults() value after load_profile() merges them.
const GOAL_GOLD = [60, 100, 160]  # one-time mastery gold per hero (was 150 / 250 / 400: 4,800 across the six heroes)

func valid_trial(t) -> bool:
	if not t is Dictionary: return false
	for key in ["best", "clears", "goals", "runs"]:
		if not t.get(key) is Array or t[key].size() != 6: return false
		for v in t[key]:
			if not v is int or v < 0 or v > (7 if key == "goals" else 1000000000): return false
	return true

static func hero_run_gold(tier: int) -> float:
	## What a full Ink Trial run at this tier is worth under the shared yardstick (tier t ~ campaign stage 1 + 1.3 t).
	## A clean win pays 84-100% of it (rounds 44%, the win 40%, grade up to 16%); a loss pays only the rounds cleared.
	return SIDE_SHARE * gold_rate(1.0 + 1.3 * tier) * HERO_RUN_MINUTES

func hero_tier_unlocked() -> int:
	return clampi(int(data.records.get("Hero", 0)) + 1, 1, 30)

func hero_reward(tier: int, won: bool, rounds: int, kills: int, score: int, grade: int, goals: Array) -> Dictionary:
	## Rewards for one Ink Trial. `rounds` = rounds fully cleared (5 only when the boss fell); `grade` 0..3 (C..S);
	## `goals` = [clear, feat, grade-A] booleans from HeroBattle.goals_met().
	var h = int(data.hero)
	var t = data.hero_trial
	var base = hero_run_gold(tier)
	var gold = mini(rounds, 4) * int(base * 0.11)
	if won:
		gold += int(base * (0.40 + [0.0, 0.05, 0.10, 0.16][clampi(grade, 0, 3)]))
		data.wins += 1
	var claimed: Array = []
	for i in 3:
		if i < goals.size() and goals[i] and (int(t.goals[h]) & (1 << i)) == 0:
			t.goals[h] = int(t.goals[h]) | (1 << i)
			gold += GOAL_GOLD[i]
			claimed.append(i)
	data.gold += gold
	data.kills += kills
	data.records["Hero"] = maxi(int(data.records.get("Hero", 0)), tier if won else 0)
	t.best[h] = maxi(int(t.best[h]), score)
	t.runs[h] = int(t.runs[h]) + 1
	if won: t.clears[h] = int(t.clears[h]) + 1
	var xp = 30 + kills * 2 + rounds * 12 + (60 if won else 0)
	var lv = grant_xp(h, xp)
	save()
	return {"gold": gold, "xp": xp, "stars": (1 + int(grade >= 1) + int(grade >= 2)) if won else 0, "chapter_bonus": 0, "goals": claimed, "hero": h, "level_from": lv.from, "level_to": lv.to}

# ---- Chronicle (the in-game codex) ------------------------------------------------------------------------------
# data.chronicle = {"seen": [entry ids], "viewed": [entry ids]}. "seen" = met in battle (or owned); "viewed" = opened in the
# Chronicle (so a NEW badge can be shown). Optional in saves: a save without it is credited by Chronicle.backfill().
func valid_chronicle(c) -> bool:
	if not c is Dictionary: return false
	for key in ["seen", "viewed"]:
		if not c.get(key) is Array or c[key].size() > 500: return false
		for id in c[key]:
			if not id is String or id.length() > 48 or id == "": return false
	return true

func chronicle_seen(id: String) -> bool:
	return id in data.chronicle.seen

func chronicle_discover(id: String, autosave: bool = true) -> bool:
	## True when this entry was not recorded before.
	if id in data.chronicle.seen: return false
	data.chronicle.seen.append(id)
	if autosave: save()
	return true

func chronicle_view(id: String):
	if id not in data.chronicle.viewed:
		data.chronicle.viewed.append(id)

# ---- Boss Rush -----------------------------------------------------------------------------------------------------
# data.rush = {"best": most bosses felled in one run, "runs", "clears", "times": {"<lineup size>": best full-run seconds}}
func valid_rush(r) -> bool:
	if not r is Dictionary: return false
	for key in ["best", "runs", "clears"]:
		if not r.get(key) is int or r[key] < 0 or r[key] > 1000000: return false
	if not r.get("times") is Dictionary: return false
	for key in r.times:
		if not key is String or not r.times[key] is int or r.times[key] < 0: return false
	return true

func rush_reward(run: Dictionary) -> Dictionary:
	## `run` = BossRush summary: {felled, lineup (stage numbers), outcome, seconds, kills}. Pays the banked bounties: all of
	## it (plus the clear bonus) when the run is cleared or cashed out, a share of it when the army falls or the run is abandoned.
	var felled = int(run.felled)
	var banked = BossRush.banked(run.lineup, felled)
	var cleared = run.outcome == "cleared"
	var gold = int(banked * (1.0 if cleared or run.outcome == "cashed" else BossRush.FALL_SHARE))
	if cleared: gold += int(banked * BossRush.CLEAR_BONUS)
	var h = int(data.hero)
	var xp = 40 * felled + 2 * int(run.get("kills", 0))
	data.gold += gold
	data.kills += int(run.get("kills", 0))
	if cleared: data.wins += 1
	var r = data.rush
	r.runs += 1
	r.best = maxi(r.best, felled)
	var is_record = false
	if cleared:
		r.clears += 1
		var key = str(run.lineup.size())
		var secs = int(ceil(run.seconds))
		if not r.times.has(key) or secs < r.times[key]:
			r.times[key] = secs
			is_record = true
	data.records["Rush"] = maxi(int(data.records.get("Rush", 0)), felled)
	var lv = grant_xp(h, xp)
	save()
	return {"gold": gold, "xp": xp, "banked": banked, "record_time": is_record, "hero": h, "level_from": lv.from, "level_to": lv.to}
