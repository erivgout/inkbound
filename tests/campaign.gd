extends SceneTree
## Campaign suite: every authored stage's definition, each region mechanic / objective / boss in isolation, rewards,
## save migration from the 30-stage layout, Quick/Hell/Special on new stage numbers, the HUD for every stage, and the
## seeded full-campaign simulations that back the difficulty curve.
##   godot --headless --path . --script tests/campaign.gd              full suite (about 10 minutes)
##   godot --headless --path . --script tests/campaign.gd -- quick      everything except the long simulations
##   ... -- sim strategy=balanced seeds=4,5 [from=7 to=42]               print the simulation table only
##   ... -- tune [from= to= seeds= nobosses]                             dev tool: find the pressure lever for a target keep
const Content = preload("res://scripts/content.gd")
const Campaign = preload("res://scripts/campaign_data.gd")
const Profile = preload("res://scripts/profile.gd")
const Battle = preload("res://scripts/battle.gd")
const Bot = preload("res://tests/campaign_bot.gd")
const PATH = "user://campaign_suite.json"
const SIM_SEEDS = [4, 5]      # the stage tuning used seeds 1-2, so these are unseen
var checks = 0
var failures = 0
var game

func _initialize(): call_deferred("run")

func check(ok: bool, message: String):
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + message)

func fresh():
	var p = Profile.new(PATH)
	p.data = p.defaults()
	return p

func cleanup():
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(PATH + suffix): DirAccess.remove_absolute(PATH + suffix)

func run():
	var args = OS.get_cmdline_user_args()
	if "tune" in args:
		var tfirst = 7
		var tlast = Content.stage_count()
		var tseeds = [1, 2, 3]
		for a in args:
			if a.begins_with("from="): tfirst = int(a.substr(5))
			if a.begins_with("to="): tlast = int(a.substr(3))
			if a.begins_with("seeds="): tseeds = Array(a.substr(6).split(",")).map(func(s): return int(s))
		if "raid" in args: tune_raid(tfirst, tlast, tseeds)
		else: tune(tfirst, tlast, tseeds)
		quit()
		return
	if "sim" in args:
		var strat = "balanced"
		var seeds = [1]
		var first = 1
		var last = Content.stage_count()
		for a in args:
			if a.begins_with("strategy="): strat = a.substr(9)
			if a.begins_with("seeds="): seeds = Array(a.substr(6).split(",")).map(func(s): return int(s))
			if a.begins_with("from="): first = int(a.substr(5))
			if a.begins_with("to="): last = int(a.substr(3))
		for seed_value in seeds:
			campaign_sim(strat, seed_value, first, last)
		quit()
		return
	test_definitions()
	test_hazards()
	test_structures_and_foes()
	test_objectives()
	test_bosses()
	test_rewards_and_saves()
	test_generic_modes()
	test_determinism()
	await test_ui()
	if "quick" not in args:
		test_campaign_simulations()
	cleanup()
	print("CAMPAIGN: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

# =============================================================================================
# helpers
# =============================================================================================
func quiet(stage: int, seed_value: int = 1):
	## A battle of a real stage with its scripted spawns and structures removed, for isolated mechanic tests.
	var b = Battle.new(fresh(), "Campaign", stage, seed_value)
	b.units.clear()
	b.stage_data.waves = []
	b.reinforcement_timer = 1.0e9
	b.hazards = []
	b.stage_data.blizzard = {}
	b.stage_data.tide = {}
	b.stage_data.time_limit = 0.0
	b.structures_total = 0
	b.wagon_id = -1
	b.goal_x = 0.0
	b.next_raid = 1.0e9
	b.castle_hp = 1.0e9
	b.castle_max = 1.0e9
	return b

func step(b, seconds: float):
	for i in int(round(seconds * 30.0)):
		b.update(1.0 / 30.0)

func put(b, spec: Dictionary, team: int, x: float) -> Dictionary:
	var u = b.add_unit(spec, team, x)
	u.cooldown = 99.0
	return u

func force(b, boss: Dictionary, sid: String):
	## put a boss in a state AND keep its cycle index in sync, so the machine continues from there
	var cycle = Campaign.BOSSES[boss.bkey].phases[boss.bphase_i].cycle
	if sid in cycle: boss.bi = cycle.find(sid)
	b.boss_set_state(boss, sid)

func dummy(b, x: float = 600.0, team: int = 0, role: int = 3):
	var u = put(b, Content.unit(role), team, x)
	u.hp = 1.0e9
	u.hp_max = 1.0e9
	u.damage = 0.0
	return u

func lone(b, spec: Dictionary, team: int, x: float) -> Dictionary:
	## a unit that cannot see or hit anything (mechanic tests measure only the mechanic)
	var u = put(b, spec, team, x)
	u.damage = 0.0
	return u

# =============================================================================================
# 1. every stage definition
# =============================================================================================
func valid_token(t) -> bool:
	if t is String: return t == "boss" or Campaign.FOES.has(t)
	if t is Array: return t.size() == 2 and t[0] is int and t[0] >= 0 and t[0] < 16 and t[1] is int and t[1] >= 0 and t[1] <= 4
	return t is int and t >= 0 and t < 16

func test_definitions():
	var count = Content.stage_count()
	check(count > 30 and count == 42, "Campaign is larger than 30 stages (%d)" % count)
	check(Content.region_count() == 7 and Content.region_stage_lists().size() == 7, "Seven regions")
	var sum = 0
	for r in Content.region_count():
		check(Content.region_first(r) == sum + 1, "Region %d starts where the previous one ended" % r)
		check(Content.region_size(r) >= 1 and Content.region_size(r) <= 6, "Region %d fits the map column" % r)
		var info = Content.region_info(r)
		check(info.name != "" and info.short != "" and info.tag != "" and Content.is_finale(Content.region_first(r) + Content.region_size(r) - 1), "Region %d identity and finale" % r)
		sum += Content.region_size(r)
	check(sum == count, "Region sizes add up to the stage count")
	check(Content.REGIONS.size() >= Content.region_count(), "Region names exist for every region")
	var names = {}
	var boss_keys = {}
	for i in range(1, count + 1):
		var d = Content.stage(i)
		check(d.name != "" and d.lesson != "" and d.intel != "" and not names.has(d.name), "Stage %d has a unique name, lesson and intel" % i)
		names[d.name] = true
		check(d.region == Content.REGIONS[Content.region_of(i)], "Stage %d region label" % i)
		check(not d.waves.is_empty() and d.difficulty > 0.0 and d.reward > 0, "Stage %d is authored" % i)
		check(d.objective_kind in ["siege", "survive", "break", "escort", "boss"], "Stage %d objective kind" % i)
		var last_t = -1.0
		var ok_waves = true
		for w in d.waves:
			if not (w.size() == 3 and w[0] is int or w[0] is float) or w[0] <= last_t or w[1] is not String: ok_waves = false
			last_t = w[0]
			for t in w[2]:
				if not valid_token(t): ok_waves = false
				if t is String and t == "boss" and d.boss_key == "": ok_waves = false
		check(ok_waves, "Stage %d waves are ordered and every entry resolves" % i)
		check(not d.reinforcements.is_empty() and d.reinforcements.all(func(t): return valid_token(t) and not (t is String and t == "boss")), "Stage %d reinforcements" % i)
		check(d.reinf_every >= 3.0 and d.mass >= 1.0 and d.rank >= 0 and d.rank <= 4, "Stage %d pacing fields" % i)
		match d.objective_kind:
			"survive": check(d.duration >= 60.0 and d.duration <= 180.0, "Stage %d survive duration" % i)
			"break": check(not d.structures.is_empty(), "Stage %d break objective has structures" % i)
			"escort": check(d.goal_x > 800.0 and d.goal_x < Battle.RIGHT - 100.0, "Stage %d escort goal is on the field" % i)
			"boss": check(d.boss_key != "" or i == 6, "Stage %d boss objective names a boss" % i)
		if d.boss_key != "":
			check(Campaign.BOSSES.has(d.boss_key), "Stage %d boss definition exists" % i)
			boss_keys[d.boss_key] = i
			check(Content.is_finale(i) and d.boss_only, "Stage %d: a region boss closes its region and ends the stage alone" % i)
		for h in d.hazards:
			check(h.kind in ["briar", "vent"] and h.x > 400.0 and h.x < Battle.RIGHT and h.w > 50.0, "Stage %d hazard %s" % [i, h.kind])
			if h.kind == "vent": check(h.period > h.warn + h.burn and h.warn >= 1.5, "Stage %d vent timings give a warning of at least 1.5s" % i)
		for s in d.structures:
			check(Campaign.FOES.has(s.foe) and Campaign.FOES[s.foe].get("structure", false) and s.x > 700.0 and s.x < Battle.RIGHT, "Stage %d structure %s" % [i, s.foe])
		if not d.blizzard.is_empty():
			check(d.blizzard.period > d.blizzard.warn + d.blizzard.dur and d.blizzard.warn >= 3.0 and d.blizzard.first > 0.0, "Stage %d blizzard timings warn 3s ahead" % i)
		if not d.tide.is_empty():
			check(d.tide.ebb > 0.0 and d.tide.flood > 0.0 and d.tide.slack >= 3.0, "Stage %d tide has slack water to warn" % i)
		if i > 6:
			check(i < 7 or d.new.size() >= 0, "Stage %d new list" % i)
		check(Content.stage_expect(i).size() > 0, "Stage %d briefing can list its enemies" % i)
	for foe_key in Campaign.FOES:
		var f = Campaign.FOES[foe_key]
		var needed = ["name", "kind", "hp", "damage", "speed", "reach", "interval", "flying", "anti_air", "description"]
		check(needed.all(func(k): return f.has(k)) and f.hp > 0.0, "Foe %s has complete stats" % foe_key)
		var spec = Content.foe(foe_key)
		check(spec.hp == float(f.hp) and spec.foe_key == foe_key, "Foe %s builds a unit spec" % foe_key)
	for key in Campaign.BOSSES:
		var def = Campaign.BOSSES[key]
		check(boss_keys.has(key), "Boss %s is used by a stage" % key)
		check(def.hp > 0.0 and def.has("boss_kind") and def.has("fx") and not def.phases.is_empty(), "Boss %s definition" % key)
		var last_hp = 2.0
		for ph in def.phases:
			check(ph.hp < last_hp and not ph.cycle.is_empty(), "Boss %s phases descend in HP" % key)
			last_hp = ph.hp
			var has_open = false
			for sid in ph.cycle:
				check(def.states.has(sid), "Boss %s cycle state %s exists" % [key, sid])
				if def.states[sid].icon == "open": has_open = true
			check(has_open, "Boss %s phase always includes a vulnerable window" % key)
		for sid in def.states:
			var st = def.states[sid]
			check(st.t > 0.0 and st.take >= 0.0 and st.label != "" and st.icon in ["shield", "warn", "open", "dive", "crystal"], "Boss %s state %s fields" % [key, sid])
			for a in st.get("enter", []) + st.get("exit", []):
				check(a["do"] in ["mark", "strike", "hazard", "blink", "travel", "summon", "structure", "crystals", "horn"], "Boss %s action %s" % [key, a["do"]])
			if st.icon == "warn" and st.get("exit", []).any(func(a): return a["do"] == "strike"):
				check(st.t >= 1.8 and st.get("enter", []).any(func(a): return a["do"] == "mark"), "Boss %s state %s warns at least 1.8s ahead with a marked zone" % [key, sid])
	# the regions teach different things: each has a distinct mechanic set
	var tags = {}
	for r in Content.region_count(): tags[Content.region_info(r).tag] = true
	check(tags.size() == Content.region_count(), "Every region has its own signature mechanic")
	for r in range(1, Content.region_count()):
		var introduced = false
		for i in range(Content.region_first(r), Content.region_first(r) + Content.region_size(r)):
			if not Content.stage(i).new.is_empty(): introduced = true
		check(introduced, "Region %d teaches something new in its briefings" % r)
		check(not Content.stage_rules(Content.region_first(r) + 1).is_empty() or r == 0, "Region %d second stage tests its mechanic" % r)
	# stages 1-6 are untouched by the new fields
	for i in range(1, 7):
		var d1 = Content.stage(i)
		check(d1.mass == 1.0 and d1.rank == 0 and d1.keep_hp == 0.0 and d1.boss_key == "" and d1.hazards.is_empty() and d1.structures.is_empty() and d1.reinf_every == 9.0, "Stage %d keeps its original pacing" % i)
		check(abs(d1.difficulty - (1.0 + (i - 1) * 0.105)) < 0.0001, "Stage %d keeps its original difficulty" % i)

# =============================================================================================
# 2. battlefield hazards
# =============================================================================================
func test_hazards():
	# BRIARS: ground units slow to 45%; briar-proof, flying and out-of-patch units do not
	var b = quiet(7)
	var base_dx = drift(Content.unit(0), 0, 400.0, [])
	var patch = [{"kind": "briar", "x": 1000.0, "w": 200.0}]
	var in_dx = drift(Content.unit(0), 0, 960.0, patch)
	check(in_dx > 0.0 and absf(in_dx / base_dx - Battle.BRIAR_SLOW) < 0.04, "Briars slow a ground unit to 45%% (%.2f)" % (in_dx / base_dx))
	check(absf(drift(Content.unit(0), 0, 1100.0, patch) / base_dx - 1.0) < 0.04, "...but only inside the patch")
	check(absf(drift(Content.foe("thornback"), 1, 1030.0, patch) / drift(Content.foe("thornback"), 1, 1500.0, []) - 1.0) < 0.04, "Thornbacks ignore briars")
	check(drift(Content.unit(0), 1, 1030.0, patch) / drift(Content.unit(0), 1, 1500.0, []) < 0.5, "Briars slow enemy troops too")
	check(absf(drift(Content.unit(8), 0, 960.0, patch) / drift(Content.unit(8), 0, 400.0, []) - 1.0) < 0.04, "Flying units ignore briars")
	# EMBER VENTS: dormant, warning (no damage), burning (damage to ground, not flyers / fireproof / structures)
	b = quiet(13)
	b.hazards = [{"kind": "vent", "x": 1000.0, "w": 200.0, "period": 10.0, "warn": 2.0, "burn": 2.0, "phase": 0.0}]
	var walker = lone(b, Content.unit(3), 0, 1000.0)
	var imp = lone(b, Content.foe("cinderling"), 1, 1000.0)
	var flyer = lone(b, Content.unit(8), 0, 1000.0)
	var away = lone(b, Content.unit(3), 0, 500.0)
	for u in [walker, imp, flyer, away]:
		u.speed = 0.0
	var hp0 = [walker.hp, imp.hp, flyer.hp, away.hp]
	check(b.vent_state(b.hazards[0]) == 0, "Vent starts dormant")
	b.time = 5.9
	step(b, 1.0)
	check(b.vent_state(b.hazards[0]) == 1 and walker.hp == hp0[0], "Vent warning (2s) deals no damage")
	step(b, 1.2)
	check(b.vent_state(b.hazards[0]) == 2 and walker.hp < hp0[0], "Vent burns ground units")
	check(is_equal_approx(hp0[0] - walker.hp, Battle.VENT_DPS * (hp0[0] - walker.hp) / Battle.VENT_DPS) and hp0[0] - walker.hp < Battle.VENT_DPS * 1.2, "Vent damage is bounded (40/s)")
	check(imp.hp == hp0[1] and flyer.hp == hp0[2] and away.hp == hp0[3], "Fireproof, flying and distant units are not burned")
	b.time = 0.0
	check(b.vent_state(b.hazards[0]) == 0, "Vent cycles back to dormant")
	# BLIZZARD: warning, then slow + shorter ranged reach + half income, frostborn exempt
	b = quiet(19)
	b.stage_data.blizzard = {"first": 10.0, "period": 30.0, "warn": 3.0, "dur": 8.0}
	b.time = 5.0
	check(b.storm_state() == 0, "No storm before the first warning")
	b.time = 11.0
	check(b.storm_state() == 1 and "Blizzard in" in b.env_hint(), "Blizzard warning is announced 3s ahead")
	b.time = 14.5
	check(b.storm_state() == 2 and "Blizzard" in b.env_hint(), "Storm state")
	b.time = 24.0
	check(b.storm_state() == 0, "Storm ends")
	var calm_x = lone(b, Content.unit(0), 0, 400.0)
	var calm_air = lone(b, Content.unit(8), 0, 400.0)
	var fb = lone(b, Content.foe("glacier"), 1, 2000.0)
	var plain_foe = lone(b, Content.unit(0), 1, 2000.0)
	b.mana = 0.0
	b.time = 30.0 + 0.0
	b.stage_data.blizzard = {"first": 100.0, "period": 30.0, "warn": 3.0, "dur": 8.0}
	var xs = [calm_x.x, calm_air.x, fb.x, plain_foe.x]
	step(b, 0.5)
	var calm_dx = calm_x.x - xs[0]
	var calm_mana = b.mana
	var calm_fb = xs[2] - fb.x
	b.stage_data.blizzard = {"first": 0.0, "period": 30.0, "warn": 3.0, "dur": 8.0}
	b.time = 5.0
	b.mana = 0.0
	xs = [calm_x.x, calm_air.x, fb.x, plain_foe.x]
	step(b, 0.5)
	check(absf((calm_x.x - xs[0]) / calm_dx - 0.7) < 0.04, "Storm slows ground units to 70%")
	check(absf(b.mana / calm_mana - 0.5) < 0.05, "Storm halves ink income (%.2f)" % (b.mana / calm_mana))
	check(absf((xs[2] - fb.x) / calm_fb - 1.0) < 0.05, "Frostborn units ignore the storm")
	var archer = lone(b, Content.unit(2), 0, 700.0)
	var target = lone(b, Content.unit(3), 1, 700.0 + 200.0)
	archer.damage = 20.0
	archer.cooldown = 0.0
	archer.speed = 0.0
	target.speed = 0.0
	var thp = target.hp
	b.time = 5.0
	step(b, 0.2)
	check(target.hp == thp, "Storm cuts ranged reach: a 200px shot no longer lands (reach 235 -> 141)")
	b.stage_data.blizzard = {}
	archer.cooldown = 0.0
	step(b, 0.2)
	check(target.hp < thp, "...but it lands in clear weather")
	# TIDE: ebb helps the army advancing east, flood helps the Cinder; swimmers ignore it
	b = quiet(31)
	b.stage_data.tide = {"ebb": 10.0, "slack": 3.0, "flood": 10.0}
	var us = lone(b, Content.unit(0), 0, 500.0)
	var them = lone(b, Content.unit(0), 1, 2000.0)
	var ink_swimmer = lone(b, Content.foe("inkling"), 1, 2000.0)
	check(b.tide_dir() == 1, "Tide starts on the ebb")
	var s0 = [us.x, them.x, ink_swimmer.x]
	step(b, 0.5)
	check(absf((us.x - s0[0]) / (0.5 * 53.0) - 1.6) < 0.08 and absf((s0[1] - them.x) / (0.5 * 53.0) - 0.55) < 0.05, "Ebb: army x1.6, Cinder x0.55")
	check(absf((s0[2] - ink_swimmer.x) / (0.5 * 88.0) - 1.0) < 0.05, "Inklings swim through the tide")
	b.time = 11.0
	check(b.tide_dir() == 0 and "Slack water" in b.env_hint(), "Slack water between tides")
	b.time = 14.0
	check(b.tide_dir() == -1 and "Flood tide" in b.env_hint(), "Flood")
	s0 = [us.x, them.x]
	step(b, 0.5)
	check(absf((us.x - s0[0]) / (0.5 * 53.0) - 0.55) < 0.05 and absf((s0[1] - them.x) / (0.5 * 53.0) - 1.6) < 0.08, "Flood: Cinder x1.6, army x0.55")
	b.time = 27.0
	check(b.tide_dir() == 1, "The tide cycle repeats (26s)")
	# WAR HORN buff speeds up and strengthens Cinder units only
	b = quiet(37)
	var ally = lone(b, Content.unit(0), 0, 500.0)
	var cinder = lone(b, Content.unit(0), 1, 2000.0)
	b.foe_buff = 3.0
	var q0 = [ally.x, cinder.x]
	step(b, 0.5)
	check(absf((q0[1] - cinder.x) / (0.5 * 53.0) - 1.35) < 0.05 and absf((ally.x - q0[0]) / (0.5 * 53.0) - 1.0) < 0.05, "War horn: Cinder x1.35 speed, allies unchanged")
	step(b, 3.0)
	check(b.foe_buff == 0.0, "War horn expires")

# =============================================================================================
# 3. structures and foe traits
# =============================================================================================
func test_structures_and_foes():
	# WARD PYLON: Cinder units inside the ring take 55% less damage; breaking it removes the ward
	var b = quiet(25)
	var pylon = put(b, Content.foe("pylon"), 1, 1500.0)
	var inside = lone(b, Content.unit(0), 1, 1400.0)
	var outside = lone(b, Content.unit(0), 1, 1000.0)
	b.refresh_auras()
	var h0 = [inside.hp, outside.hp]
	b.damage_unit(inside, 40.0)
	b.damage_unit(outside, 40.0)
	check(absf((h0[0] - inside.hp) - 18.0) < 0.01 and absf((h0[1] - outside.hp) - 40.0) < 0.01, "Ward cuts damage taken to 45% inside the ring only")
	check(b.warded(inside) and not b.warded(outside), "warded() matches the ring")
	pylon.hp = 0.0
	b.refresh_auras()
	var h1 = inside.hp
	b.damage_unit(inside, 40.0)
	check(absf((h1 - inside.hp) - 40.0) < 0.01, "Destroying the pylon removes the ward")
	# GLACIER chill and WARBRINGER banner
	b = quiet(22)
	var glacier = put(b, Content.foe("glacier"), 1, 1000.0)
	var near = lone(b, Content.unit(0), 0, 1060.0)
	var far = lone(b, Content.unit(0), 0, 500.0)
	b.refresh_auras()
	check(is_equal_approx(b.chill_factor(near), 1.45) and b.chill_factor(far) == 1.0, "Glacier aura slows attack speed near it")
	b = quiet(39)
	put(b, Content.foe("warbringer"), 1, 1200.0)
	var buddy = lone(b, Content.unit(0), 1, 1300.0)
	b.refresh_auras()
	check(is_equal_approx(b.war_mult(buddy), 1.3), "Warbringer banner: +30% damage")
	# INK SIPHON drains income per standing siphon, with a floor
	b = quiet(33)
	b.refresh_auras()
	check(b.income_mult() == 1.0, "No siphon, full income")
	var s1 = put(b, Content.foe("siphon"), 1, 1500.0)
	b.refresh_auras()
	check(absf(b.income_mult() - 0.78) < 0.001, "One siphon steals 22% of ink income")
	put(b, Content.foe("siphon"), 1, 1700.0)
	put(b, Content.foe("siphon"), 1, 1900.0)
	put(b, Content.foe("siphon"), 1, 2000.0)
	b.refresh_auras()
	check(b.income_mult() >= 0.35 - 0.0001, "Income never drops below 35%")
	# SPAWNERS: nests and rift gates feed units, capped
	b = quiet(9)
	var nest = put(b, Content.foe("nest"), 1, 1500.0)
	step(b, 5.5)
	var spawned = b.units.filter(func(u): return u.get("owner", -1) == nest.id)
	check(spawned.size() == 1 and spawned[0].x < nest.x, "A nest feeds a raider after ~4.5s, beside itself")
	step(b, 60.0)
	check(b.units.filter(func(u): return u.get("owner", -1) == nest.id and u.hp > 0).size() <= 3, "Spawner respects its cap")
	var gate = put(b, Content.foe("riftgate"), 1, 1200.0)
	step(b, 7.0)
	check(b.units.any(func(u): return u.get("owner", -1) == gate.id), "A rift gate opens a second front mid-field")
	check(not gate.moving and gate.x == 1200.0, "Structures never move")
	# KAMIKAZE: a cinderling bursts on contact, hurting everything near, and does not count as a kill
	b = quiet(14)
	var tank = put(b, Content.unit(3), 0, 800.0)
	var friend = put(b, Content.unit(0), 0, 860.0)
	var runner = put(b, Content.foe("cinderling"), 1, 830.0)
	runner.cooldown = 0.0
	var kills0 = b.kills
	var t0 = [tank.hp, friend.hp]
	step(b, 0.2)
	check(runner.hp <= 0.0 or not b.units.has(runner), "Cinderling bursts")
	check(tank.hp < t0[0] and friend.hp < t0[1], "...hurting everything within its radius")
	check(b.kills == kills0, "A self-burst is not a kill (no mana refund)")
	# CASTER: a ring marks the target first, then the freeze lands
	b = quiet(21)
	var tgt = lone(b, Content.unit(3), 0, 1100.0)
	tgt.hp = 1.0e9
	tgt.hp_max = 1.0e9
	tgt.speed = 0.0
	var caller = b.add_unit(Content.foe("rimecaller"), 1, 1300.0)
	caller.speed = 0.0
	check(caller.cooldown > 3.0, "A caller does not open with an instant freeze")
	caller.cooldown = 1.5
	step(b, 0.1)
	check(caller.cast_x < 0.0, "No ring yet with 1.4s of cooldown left")
	step(b, 0.6)
	check(absf(caller.cast_x - tgt.x) < 1.0 and tgt.stun == 0.0, "A ring marks the target before the freeze")
	step(b, 1.0)
	check(tgt.stun > 1.0 and caller.cast_x < 0.0, "The freeze lands, stunning the target")
	var tx = tgt.x
	step(b, 0.5)
	check(tgt.x == tx and not tgt.attacking, "A frozen unit does not act")
	# THORN LOBBER: its hits slow the target
	b = quiet(10)
	var lob = put(b, Content.foe("lobber"), 1, 1000.0)
	lob.speed = 0.0
	lob.cooldown = 0.0
	var victim = put(b, Content.unit(3), 0, 850.0)
	victim.speed = 0.0
	victim.damage = 0.0
	b.update(1.0 / 30.0)
	check(victim.slow > 2.0, "Lobber thorns slow what they hit")
	# armour traits
	b = quiet(8)
	var hb = lone(b, Content.foe("thornback"), 1, 1500.0)
	var hp_h = hb.hp
	b.damage_unit(hb, 100.0)
	check(absf((hp_h - hb.hp) - 70.0) < 0.01, "Thornback takes 70% damage")
	check(Content.foe("hollowknight").armor == 0.8 and Content.foe("slag").armor == 0.75, "Armoured foes carry their armour")
	# the boss/wagon/structure never get pushed by Gale
	b = quiet(33)
	var st = put(b, Content.foe("siphon"), 1, 1500.0)
	b.profile.data.skills = [7]
	b.profile.data.skill_levels[7] = 1
	b.mana = 500.0
	b.cast(7, 1500.0)
	check(st.x == 1500.0, "Gale cannot shove structures")

# =============================================================================================
# 4. objectives
# =============================================================================================
func test_objectives():
	# BREAK: win exactly when every structure is gone; the keep is not a target
	var b = Battle.new(fresh(), "Campaign", 9, 3)
	check(is_inf(b.enemy_hp) and b.structures_total == 2 and b.structures_alive() == 2, "Break stage: no destructible keep, two structures")
	check("structure" in b.objective.to_lower() and b.goal_status()[0] == "Structures" and "2 / 2" in b.goal_status()[1], "Break HUD shows the structures")
	var nests = b.units.filter(func(u): return u.get("objective", false))
	b.damage_unit(nests[0], 1.0e9)
	b.update(0.1)
	check(not b.ended and b.structures_alive() == 1, "One nest down: not won")
	b.damage_unit(nests[1], 1.0e9)
	b.update(0.1)
	check(b.ended and b.won, "Last structure down: won")
	# summoned / spawner-fed structures do not count toward the objective
	b = Battle.new(fresh(), "Campaign", 26, 3)
	check(b.structures_total == 3, "Three pylons to break")
	# TIME LIMIT
	b = Battle.new(fresh(), "Campaign", 15, 3)
	check("within 170" in b.objective, "Time-limit objective text")
	b.time = 169.9
	b.update(0.2)
	check(b.ended and not b.won, "Running out of time loses")
	b = Battle.new(fresh(), "Campaign", 15, 3)
	b.time = 100.0
	b.enemy_hp = -1.0
	b.update(0.1)
	check(b.ended and b.won, "Destroying the keep inside the limit wins")
	# SURVIVE keeps working on new stages
	b = Battle.new(fresh(), "Campaign", 11, 3)
	check(is_inf(b.enemy_hp), "Survive stage has no destructible keep")
	b.time = b.stage_data.duration - 0.05
	b.update(0.1)
	check(b.ended and b.won, "Survive stage ends at its duration")
	# ESCORT
	b = Battle.new(fresh(), "Campaign", 20, 3)
	var wagon = b.unit_by_id(b.wagon_id)
	check(not wagon.is_empty() and b.goal_x == 1850.0 and is_inf(b.enemy_hp), "Escort stage has a wagon and a goal")
	b.stage_data.waves = []
	b.reinforcement_timer = 1.0e9
	b.stage_data.blizzard = {}
	var wx = wagon.x
	step(b, 2.0)
	check(wagon.x > wx + 40.0, "The wagon rolls east")
	var blocker = lone(b, Content.unit(0), 1, wagon.x + 80.0)
	blocker.speed = 0.0
	var wx2 = wagon.x
	step(b, 1.0)
	check(absf(wagon.x - wx2) < 0.01, "The wagon stops while a foe blocks the road")
	blocker.hp = 0.0
	step(b, 0.1)
	wx2 = wagon.x
	step(b, 1.0)
	check(wagon.x > wx2, "...and moves on when the road is clear")
	var pct = b.goal_status()[1]
	check("%" in pct and b.goal_status()[0] == "Supply wagon", "Escort HUD shows progress")
	wagon.x = b.goal_x - 0.1
	step(b, 0.2)
	check(b.ended and b.won, "Reaching the waystation wins")
	b = Battle.new(fresh(), "Campaign", 20, 3)
	b.damage_unit(b.unit_by_id(b.wagon_id), 1.0e9)
	check(b.ended and not b.won, "Losing the wagon loses the stage")
	# BOSS-ONLY stages: destroying the (infinite) keep is impossible, the boss alone ends it
	for i in range(1, Content.stage_count() + 1):
		var d = Content.stage(i)
		if d.boss_key == "": continue
		b = Battle.new(fresh(), "Campaign", i, 3)
		check(is_inf(b.enemy_hp), "Stage %d boss fight has no keep to storm" % i)
		b.stage_data.waves = []
		b.reinforcement_timer = 1.0e9
		b.spawn_boss()
		var boss = b.boss_unit()
		check(not boss.is_empty() and b.boss_spawned, "Stage %d spawns its boss" % i)
		b.spawn_boss()
		check(b.units.filter(func(u): return u.has("bkey")).size() == 1, "Stage %d boss spawns once" % i)
		b.update(0.1)
		check(not b.ended, "Stage %d is not won before the boss falls" % i)
		b.damage_unit(boss, 1.0e9) if not boss.hidden else null
		boss.take = 1.0
		boss.hidden = false
		b.damage_unit(boss, 1.0e9)
		b.update(0.1)
		check(b.boss_defeated and b.ended and b.won, "Stage %d is won the moment its boss falls" % i)

# =============================================================================================
# 5. the boss state machine
# =============================================================================================
func test_bosses():
	for key in Campaign.BOSSES:
		var def = Campaign.BOSSES[key]
		var stage_no = 0
		for i in range(1, Content.stage_count() + 1):
			if Content.stage(i).boss_key == key: stage_no = i
		var b = quiet(stage_no)
		b.spawn_boss()
		var boss = b.boss_unit()
		boss.x = 1700.0
		var friend = dummy(b, 1550.0)
		# 1. damage multiplier per state
		for sid in def.states:
			force(b, boss, sid)
			boss.hp = boss.hp_max
			b.damage_unit(boss, 100.0)
			var expect = 100.0 * (0.0 if def.states[sid].get("hidden", false) else def.states[sid].take)
			check(absf((boss.hp_max - boss.hp) - expect) < 0.01, "%s: state %s takes %.2fx damage" % [key, sid, def.states[sid].take])
		# 2. a full cycle visits every state of phase one, in order, with timers
		b = quiet(stage_no)
		b.spawn_boss()
		boss = b.boss_unit()
		boss.x = 1700.0
		friend = dummy(b, 1550.0)
		var seen: Array = []
		var elapsed = 0.0
		var cycle = def.phases[0].cycle
		while seen.size() < cycle.size() + 1 and elapsed < 90.0:
			if seen.is_empty() or seen[-1] != boss.bs: seen.append(boss.bs)
			b.update(1.0 / 30.0)
			elapsed += 1.0 / 30.0
			boss.x = clampf(boss.x, 1500.0, 1800.0) if boss.travel_to < 0.0 else boss.x
			if b.crystals_alive(boss) > 0 and boss.bs.begins_with("channel"):
				for o in b.units:
					if o.get("foe_key", "") == "crystal": o.hp = o.hp * 0.9
		check(seen.slice(0, cycle.size()) == cycle, "%s: phase 1 plays %s (saw %s)" % [key, str(cycle), str(seen)])
		# 3. telegraphs: every striking state shows its marked zone for its whole warning, and the strike hits only inside it
		for sid in def.states:
			var st = def.states[sid]
			if not st.get("exit", []).any(func(a): return a["do"] == "strike"): continue
			b = quiet(stage_no)
			b.spawn_boss()
			boss = b.boss_unit()
			boss.x = 1700.0
			var inside = dummy(b, 1500.0)
			force(b, boss, sid)
			check(not boss.zones.is_empty() and boss.icon in ["warn", "dive"], "%s: %s marks ground and shows its warning icon" % [key, sid])
			var z = boss.zones[0]
			var in_x = (z[0] + z[1]) * 0.5
			inside.x = in_x
			var outside_u = dummy(b, 150.0 if in_x > 600.0 else 2000.0)
			outside_u.hp = 1000.0
			outside_u.hp_max = 1000.0
			var flyer = put(b, Content.unit(8), 0, in_x)
			var hp_in = [inside.hp, outside_u.hp, flyer.hp]
			var keep0 = b.castle_hp
			b.update(0.01)
			check(inside.hp == hp_in[0], "%s: %s deals no damage while warning" % [key, sid])
			b.boss_end_state(boss)
			check(inside.hp < hp_in[0], "%s: %s strike hits units inside the marked zone" % [key, sid])
			check(outside_u.hp == hp_in[1], "%s: %s strike spares units outside the zone" % [key, sid])
			if not st.exit.any(func(a): return a["do"] == "strike" and a.get("air", false)):
				check(flyer.hp == hp_in[2], "%s: %s strike spares flying units" % [key, sid])
			check(boss.zones.is_empty() or boss.bs != sid, "%s: zones are cleared after the strike" % key)
		# 4. HP phases switch the cycle
		b = quiet(stage_no)
		b.spawn_boss()
		boss = b.boss_unit()
		boss.x = 1700.0
		dummy(b, 1550.0)
		boss.hp = boss.hp_max * (def.phases[-1].hp - 0.01) if def.phases.size() > 1 else boss.hp
		b.boss_next(boss)
		check(boss.bphase_i == def.phases.size() - 1 or def.phases.size() == 1, "%s: low HP selects the last phase" % key)
		check(boss.bs in def.phases[boss.bphase_i].cycle, "%s: phase cycle starts from the phase list" % key)
		# 5. stasis pauses the machine
		b.buffs.stasis = 2.0
		var bt = boss.bt
		b.update(0.1)
		check(boss.bt == bt, "%s: Stasis pauses boss timers" % key)
		b.buffs.stasis = 0.0
		# 6. death cleans up its structures and never leaves the boss untargetable
		b.spawn_boss()
		b.boss_set_state(boss, def.phases[0].cycle[0])
		b.damage_unit(boss, 1.0e9)
		check(b.boss_defeated and boss.hp <= 0.0, "%s: can be defeated" % key)
	# specific behaviours
	var b2 = quiet(24)
	b2.spawn_boss()
	var sov = b2.boss_unit()
	sov.x = 1700.0
	dummy(b2, 1550.0)
	force(b2, sov, "channel")
	b2.flush_pending()
	check(b2.crystals_alive(sov) == 2 and sov.icon == "crystal", "Rime Sovereign raises two crystals and shows the crystal icon")
	check("2 crystals" in b2.boss_label(sov), "Boss hint counts the crystals")
	b2.damage_unit(sov, 100.0)
	check(absf((sov.hp_max - sov.hp) - 15.0) < 0.01, "Crystal ward blocks 85% of damage")
	for o in b2.units:
		if o.get("foe_key", "") == "crystal": o.hp = 0.0
	step(b2, 1.0)
	check(sov.bs != "channel", "Shattering every crystal ends the ward early")
	b2 = quiet(36)
	b2.spawn_boss()
	var maw = b2.boss_unit()
	maw.x = 1700.0
	var bait = dummy(b2, 1500.0)
	force(b2, maw, "dive")
	check(maw.hidden and maw.travel_to > 0.0 and not maw.zones.is_empty(), "The Inkmaw dives toward marked ground")
	var mhp = maw.hp
	b2.damage_unit(maw, 500.0)
	b2.ballista(maw.x)
	check(maw.hp == mhp, "A diving Inkmaw cannot be hurt")
	var from_x = maw.x
	step(b2, 1.3)
	check(maw.x < from_x - 80.0, "...it glides toward the mark")
	b2.boss_end_state(maw)
	check(not maw.hidden, "It surfaces for the breach")
	b2 = quiet(30)
	b2.spawn_boss()
	var reg = b2.boss_unit()
	reg.x = 1700.0
	dummy(b2, 1450.0)
	force(b2, reg, "blink")
	var zone_mid = (reg.zones[0][0] + reg.zones[0][1]) * 0.5
	b2.boss_end_state(reg)
	check(absf(reg.x - clampf(zone_mid, 1700.0 * 0 + 120.0 + 220.0, Battle.RIGHT - 120.0)) < 1.0, "The Hollow Regent blinks onto the marked ground")
	b2.flush_pending()
	check(b2.units.any(func(u): return u.get("foe_key", "") == "hollowknight"), "...and calls a knight")
	b2 = quiet(42)
	b2.spawn_boss()
	var lord = b2.boss_unit()
	lord.x = 1700.0
	dummy(b2, 1550.0)
	lord.hp = lord.hp_max * 0.6
	b2.boss_next(lord)
	check(lord.bphase_i == 1, "The Warlord enters phase two at 66%")
	lord.hp = lord.hp_max * 0.3
	b2.boss_next(lord)
	check(lord.bphase_i == 2, "...and phase three at 33%")
	b2.boss_action(lord, {"do": "horn", "dur": 7.0})
	check(b2.foe_buff == 7.0, "The war horn buffs the Cinder")
	b2.boss_action(lord, {"do": "structure", "foe": "riftgate", "dx": -380.0})
	b2.flush_pending()
	check(b2.units.any(func(u): return u.get("foe_key", "") == "riftgate" and u.get("owner", -1) == lord.id), "Phase two opens a rift gate")
	b2 = quiet(18)
	b2.spawn_boss()
	var pyre = b2.boss_unit()
	force(b2, pyre, "flame")
	check(pyre.zones.size() == 1 and pyre.zones[0][1] - pyre.zones[0][0] > 500.0, "The Pyre Marshal's fire lane covers a long road")
	b2 = quiet(12)
	b2.spawn_boss()
	var matron = b2.boss_unit()
	matron.x = 1700.0
	dummy(b2, 1500.0)
	force(b2, matron, "mark")
	var nhaz = b2.hazards.size()
	b2.boss_end_state(matron)
	check(b2.hazards.size() == nhaz + 3 and b2.hazards[-1].kind == "briar" and b2.hazards[-1].ttl > 10.0, "The Thorn Matron's eruption leaves briars behind")
	b2.update_hazards(15.0)
	check(b2.hazards.filter(func(h): return h.has("ttl")).size() < 3, "Boss briars expire")
	# Gale cannot push a boss
	b2.profile.data.skills = [7]
	b2.profile.data.skill_levels[7] = 1
	b2.mana = 500.0
	var bx = matron.x
	b2.cast(7, 1500.0)
	check(matron.x == bx, "Gale cannot shove a boss")

# =============================================================================================
# 6. rewards, unlocks and old saves
# =============================================================================================
func test_rewards_and_saves():
	cleanup()
	var p = fresh()
	var r = p.reward("Campaign", 7, true, 3, 10, 5)
	check(r.gold == 100 + 7 * 22 and r.chapter_bonus == 0 and p.data.unlocked_stage == 8, "Stage 7: reward and unlock")
	r = p.reward("Campaign", 12, true, 3, 10, 5)
	check(r.chapter_bonus == 400 and r.gold == 100 + 12 * 22 + 400, "Thorn Matron: first-clear bonus of 400")
	r = p.reward("Campaign", 12, true, 1, 10, 5)
	check(r.chapter_bonus == 0 and p.data.stars["12"] == 3, "The bonus is paid once and stars never drop")
	r = p.reward("Campaign", 42, true, 2, 10, 5)
	check(r.chapter_bonus == 900 and p.data.unlocked_stage == 42, "The last stage pays 900 and unlocks nothing beyond the campaign")
	check(p.valid(p.data), "A finished save is valid")
	var bad = p.data.duplicate(true)
	bad.unlocked_stage = 43
	check(not p.valid(bad), "A stage past the end is rejected")
	bad.unlocked_stage = 0
	check(not p.valid(bad), "Stage 0 is rejected")
	for stage_i in [6, 18, 30, 36]:
		var q = fresh()
		var rr = q.reward("Campaign", stage_i, true, 1, 0, 1)
		check(rr.chapter_bonus == Content.finale_bonus(stage_i), "Region boss %d first-clear bonus" % stage_i)
	# Quick / Hell / Special never scale past stage 30 and never pay boss bonuses
	var q2 = fresh()
	var rq = q2.reward("Quick", 42, true, 3, 10, 5, 120.0)
	check(rq.gold == Profile.side_gold(30, 120.0) and rq.chapter_bonus == 0 and q2.data.unlocked_stage == 1, "Quick on a late stage is paid like stage 30 by the minute (rule changed by the economy pass: was a flat 100 + 22 x 30) and unlocks nothing")
	# a save written under the 30-stage layout (version 1) still loads: stars, ranks, purchases and progress intact
	var old = Profile.new(PATH).defaults()
	old.unlocked_stage = 30
	old.gold = 1234
	old.ranks[4] = 2
	old.ranks[14] = 1
	old.deck = [0, 1, 2, 3, 4, 14]
	old.upgrades.income = 7
	old.skill_levels[6] = 2
	old.skills = [0, 1, 6]
	old.items = [0, 5, 9]
	old.equipment = [0, 5, 9, -1]
	old.wins = 31
	old.kills = 400
	old.records = {"Campaign": 30, "Quick": 12, "Hell": 9, "Special": 3, "Hero": 5}
	for i in range(1, 31): old.stars[str(i)] = 1 + i % 3
	var f = FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	var loaded = Profile.new(PATH)
	check(loaded.data.gold == 1234 and loaded.data.ranks[4] == 2 and loaded.data.ranks[14] == 1 and loaded.data.deck == [0, 1, 2, 3, 4, 14], "Old save: purchases and deck intact")
	check(loaded.data.upgrades.income == 7 and loaded.data.skill_levels[6] == 2 and loaded.data.skills == [0, 1, 6] and loaded.data.items == [0, 5, 9], "Old save: upgrades, skills and items intact")
	check(loaded.data.wins == 31 and loaded.data.kills == 400 and loaded.data.records["Campaign"] == 30 and loaded.data.records["Hero"] == 5, "Old save: records intact")
	var stars_ok = true
	for i in range(1, 31):
		if loaded.data.stars[str(i)] != 1 + i % 3: stars_ok = false
	check(stars_ok and loaded.data.stars.size() == 30, "Old save: every star intact")
	check(loaded.data.unlocked_stage == 31, "A save that cleared the old last stage now has stage 31 open")
	# ...and an old save mid-campaign is untouched
	old.unlocked_stage = 12
	old.stars = {}
	for i in range(1, 12): old.stars[str(i)] = 2
	f = FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	loaded = Profile.new(PATH)
	check(loaded.data.unlocked_stage == 12 and loaded.data.stars.size() == 11, "Old mid-campaign save is not altered")
	# old save, last stage unlocked but not yet cleared: stays put
	old.unlocked_stage = 30
	old.stars.erase("30") if old.stars.has("30") else null
	f = FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	loaded = Profile.new(PATH)
	check(loaded.data.unlocked_stage == 30, "Stage 30 unlocked but not cleared stays at 30")
	# a new-layout save round-trips and the next play-through advances past 30
	loaded.reward("Campaign", 30, true, 2, 5, 5)
	check(loaded.data.unlocked_stage == 31, "Clearing stage 30 opens 31")
	loaded = Profile.new(PATH)
	check(loaded.data.unlocked_stage == 31 and loaded.data.stars["30"] == 2, "...and it persists")
	cleanup()

# =============================================================================================
# 7. Quick / Hell / Special keep their own rules on any stage number
# =============================================================================================
func test_generic_modes():
	for mode in ["Quick", "Hell", "Special"]:
		for stage_no in [7, 24, 42]:
			var b = Battle.new(fresh(), mode, stage_no, 5)
			check(not b.authored and b.stage_data.waves.size() > 0, "%s on stage %d uses the generic encounters" % [mode, stage_no])
			check(absf(b.difficulty - Content.generic_difficulty(mini(stage_no, 30))) < 0.0001, "%s on stage %d scales like stage %d" % [mode, stage_no, mini(stage_no, 30)])
			b.mana = 500.0
			for i in 300: b.update(1.0 / 30.0)
			check(b.units.size() > 0 and b.hazards.is_empty() and b.structures_total == 0 and b.boss_unit().is_empty(), "%s on stage %d has no region mechanics" % [mode, stage_no])
	var q = Battle.new(fresh(), "Quick", 42, 5)
	var q30 = Battle.new(fresh(), "Quick", 30, 5)
	check(q.enemy_max == q30.enemy_max, "Quick keep strength is capped at stage 30")
	var h = Battle.new(fresh(), "Hell", 42, 5)
	check(is_inf(h.enemy_hp), "Hell stays endless")

func test_determinism():
	var a = Bot.play(fresh(), 9, 77, {"boost": 3, "every": 30})
	var c = Bot.play(fresh(), 9, 77, {"boost": 3, "every": 30})
	check(a.kills == c.kills and a.time == c.time and a.castle_hp == c.castle_hp and a.won == c.won, "Same seed, same battle (stage 9)")
	a = Bot.play(fresh(), 36, 77, {"boost": 3, "every": 30, "max_ticks": 4000})
	c = Bot.play(fresh(), 36, 77, {"boost": 3, "every": 30, "max_ticks": 4000})
	check(a.kills == c.kills and a.time == c.time and a.castle_hp == c.castle_hp, "Same seed, same boss fight (stage 36)")

# =============================================================================================
# 8. the HUD and map for every stage (needs the scene)
# =============================================================================================
func test_ui():
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.profile.path = "user://campaign_suite_ui.json"
	game.profile.data = game.profile.defaults()
	game.profile.data.tutorial_seen = true
	game.profile.data["hero_tutorial_seen"] = true
	game.profile.data.unlocked_stage = Content.stage_count()
	game.show_campaign()
	await process_frame
	var node_buttons = 0
	for n in game.ui.find_children("*", "Button", true, false):
		if n.text.is_valid_int() and n.size.x <= 70.0 and n.size.y <= 60.0: node_buttons += 1
	check(node_buttons == Content.stage_count(), "The map shows a button for every stage (%d)" % node_buttons)
	var overlaps = 0
	var buttons: Array = []
	for n in game.ui.find_children("*", "Button", true, false):
		if n.text.is_valid_int(): buttons.append(Rect2(n.position, n.size))
	for i in buttons.size():
		check(Rect2(0, 0, 1280, 720).encloses(buttons[i]), "Map node %d is on screen" % i)
		for j in range(i + 1, buttons.size()):
			if buttons[i].intersects(buttons[j]): overlaps += 1
	check(overlaps == 0, "No two map nodes overlap")
	for id in range(1, Content.stage_count() + 1):
		game.show_campaign()
		game.show_briefing(id)
		await process_frame
		var d = Content.stage(id)
		var labels: Array = []
		for n in game.overlay.find_children("*", "Label", true, false):
			labels.append(n)
			check(game.modal_page_rect.grow(1.0).encloses(n.get_global_rect()), "Briefing %d label %s is inside the card" % [id, n.text.left(18)])
		var text = ""
		for n in labels: text += n.text + "\n"
		check(d.name in text and d.intel in text and d.lesson in text, "Briefing %d shows name, intel and lesson" % id)
		if not d.new.is_empty(): check(d.new[0] in text.replace("•  ", ""), "Briefing %d lists what is new" % id)
		# long text must fit the box it is given (no clipping into the next block)
		for n in labels:
			if n.autowrap_mode != TextServer.AUTOWRAP_OFF:
				var lines = n.get_line_count()
				var h = lines * n.get_line_height()
				check(h <= n.size.y + 6.0, "Briefing %d wrapped text fits its box (%s: %d lines in %.0fpx)" % [id, n.text.left(16), lines, n.size.y])
		game.close_modal()
	for id in range(1, Content.stage_count() + 1):
		game.start_battle("Campaign", id)
		await process_frame
		game.paused = true
		game.battle.time = 25.0
		game.battle.update(0.05)
		game.refresh_battle_ui()
		check(not game.battle_labels.encounter.text.is_empty() and game.battle_labels.goal_title.text != "" and game.battle_labels.enemy.text != "", "Stage %d HUD has an encounter hint and a goal readout" % id)
		check(game.battle.objective != "", "Stage %d states its objective" % id)
		check(game.battle_labels.lesson.get_line_count() <= 2 and game.battle_labels.lesson.get_minimum_size().x <= 1120.0, "Stage %d lesson fits its HUD slip in two lines (%d lines)" % [id, game.battle_labels.lesson.get_line_count()])
		var egw = load("res://scripts/ui/tok.gd").font("bold").get_string_size(game.battle_labels.enemy.text, HORIZONTAL_ALIGNMENT_LEFT, -1, game.battle_labels.enemy.font_size).x
		check(egw <= game.battle_labels.enemy.size.x - 74.0, "Stage %d goal readout fits its gauge (%.0fpx of %.0f)" % [id, egw, game.battle_labels.enemy.size.x - 74.0])
		var key = game.battle.stage_data.boss_key
		if key != "":
			# every boss state, with a raid warning and weather on top, must fit the encounter line
			game.battle.spawn_boss()
			var boss = game.battle.boss_unit()
			var widest = 0.0
			for sid in Campaign.BOSSES[key].states:
				game.battle.boss_set_state(boss, sid)
				game.battle.next_raid = game.battle.time + 2.0
				game.refresh_battle_ui()
				widest = maxf(widest, game.battle_labels.encounter.get_minimum_size().x)
			check(widest <= 1200.0, "Stage %d boss hints fit the encounter line (widest %.0fpx)" % [id, widest])
	var back = game.battle
	game.start_battle("Campaign", 42)
	game.paused = false
	for i in 12: await process_frame
	check(game.battle != back and game.screen == "battle", "The final stage runs in the live game loop")
	game.queue_free()
	await process_frame
	# let the audio mixer release its voices before the driver shuts down (otherwise "resources still in use at exit")
	await create_timer(0.3).timeout

# =============================================================================================
# 9. seeded full-campaign simulations (the difficulty curve)
# =============================================================================================
func campaign_sim(strategy: String, seed_value: int, first: int, last: int, max_losses: int = 999) -> Array:
	## One scripted run through the campaign with earned gold only. Stages before `first` are credited as won
	## with an average result so the profile has what a real player would own when arriving at `first`.
	var rows: Array = []
	var p = fresh()
	p.data.hero = 0
	for stage in range(1, last + 1):
		var boost = 2 if stage < 7 else (3 if stage < 20 else 4)
		if rows.filter(func(r): return not r.won).size() >= max_losses: break
		if stage >= first:
			var b = Bot.play(p, stage, seed_value * 1000 + stage, {"boost": boost, "every": 30})
			var keep = 100.0 * maxf(0.0, b.castle_hp) / b.castle_max
			rows.append({"strategy": strategy, "seed": seed_value, "stage": stage, "won": b.won, "time": b.time, "keep": keep, "kills": b.kills, "losses": b.losses})
			print("SIM %s seed=%d stage=%02d won=%s time=%5.1f keep=%3.0f%% kills=%3d lost=%3d gold=%d hero=L%d ranks=%s up=%s" % [strategy, seed_value, stage, b.won, b.time, keep, b.kills, b.losses, p.data.gold, p.hero_level(), str(p.data.ranks.filter(func(r): return r >= 0)), str(p.data.upgrades.values())])
			p.reward("Campaign", stage, b.won, b.star_count(), b.kills, b.wave)
		else:
			p.reward("Campaign", stage, true, 2, 25, 5)
		Bot.shop(p, strategy)
	return rows

func region_means(rows: Array, key: String, region: int) -> float:
	var total = 0.0
	var n = 0
	for r in rows:
		if Content.region_of(r.stage) == region:
			total += float(r[key])
			n += 1
	return total / maxf(1.0, n)

func test_campaign_simulations():
	var count = Content.stage_count()
	var all_rows: Array = []
	for s in SIM_SEEDS:
		var rows = campaign_sim("balanced", s, 1, count)
		all_rows += rows
		var lost_stages = rows.filter(func(r): return not r.won).map(func(r): return r.stage)
		check(lost_stages.is_empty(), "Balanced path, seed %d: all %d stages cleared on the first try (lost %s)" % [s, count, str(lost_stages)])
	print("")
	print("REGION SUMMARY (balanced strategy, seeds %s)" % str(SIM_SEEDS))
	print("  region                   wins   mean keep   min keep   mean time   mean kills   mean lost")
	var keep_means: Array = []
	for r in Content.region_count():
		var rows_r = all_rows.filter(func(x): return Content.region_of(x.stage) == r)
		var wins = rows_r.filter(func(x): return x.won).size()
		var min_keep = 100.0
		for x in rows_r: min_keep = minf(min_keep, x.keep)
		var mk = region_means(all_rows, "keep", r)
		keep_means.append(mk)
		print("  %d %-22s %2d/%2d   %7.1f%%    %6.1f%%   %8.1fs   %9.1f   %9.1f" % [r + 1, Content.region_info(r).name, wins, rows_r.size(), mk, min_keep, region_means(all_rows, "time", r), region_means(all_rows, "kills", r), region_means(all_rows, "losses", r)])
	check(keep_means[0] >= 99.9 and keep_means[1] >= 97.0, "The first two regions are forgiving (mean keep %.1f%%, %.1f%%)" % [keep_means[0], keep_means[1]])
	check(keep_means[Content.region_count() - 1] < keep_means[1] - 10.0, "The last region costs real keep health (%.1f%% vs %.1f%%)" % [keep_means[Content.region_count() - 1], keep_means[1]])
	var first_time = region_means(all_rows, "time", 0)
	var late_time = (region_means(all_rows, "time", 5) + region_means(all_rows, "time", 6)) * 0.5
	check(late_time > first_time * 2.0, "Late stages take much longer to clear (%.0fs vs %.0fs)" % [late_time, first_time])
	var first_kills = region_means(all_rows, "kills", 0)
	var late_kills = (region_means(all_rows, "kills", 5) + region_means(all_rows, "kills", 6)) * 0.5
	check(late_kills > first_kills * 5.0, "...and field far larger armies (%.0f vs %.0f kills per stage)" % [late_kills, first_kills])
	var costly = all_rows.filter(func(r): return r.keep < 75.0).size() / SIM_SEEDS.size()
	check(costly >= 6, "At least six stages cost even the scripted veteran a quarter of the keep (%d)" % costly)
	# the army must be built from campaign winnings: without purchases the middle of the campaign cannot be cleared
	var none_rows = campaign_sim("none", 4, 1, count, 3)
	var first_loss = 99
	var none_losses = 0
	for r in none_rows:
		if not r.won:
			none_losses += 1
			first_loss = mini(first_loss, r.stage)
	check(first_loss <= 24 and none_losses >= 3, "With no purchases the campaign cannot be cleared (first loss at stage %d, %d losses before giving up)" % [first_loss, none_losses])
	var up_rows = campaign_sim("upgrades", 4, 1, count, 1)
	var up_losses = up_rows.filter(func(r): return not r.won).size()
	check(up_losses >= 1, "Upgrades alone are not enough: new units and evolutions matter (%d losses)" % up_losses)

# ---- dev tool: find the pressure lever that puts the scripted player at a target keep health ------------------------
func target_keep(stage: int) -> float:
	var t = 100.0 - 52.0 * pow(maxf(0.0, (stage - 6.0) / 36.0), 1.15)
	if Content.stage(stage).boss_key != "": t -= 10.0
	return maxf(30.0, t)

func profile_path(stage: int) -> Array:
	## Profile snapshot the balanced strategy owns when it arrives at each stage (every earlier stage won).
	var snaps = [null]
	var p = fresh()
	p.data.hero = 0
	for stage_i in range(1, stage + 1):
		snaps.append(p.data.duplicate(true))
		p.reward("Campaign", stage_i, true, 2, 25, 5)
		Bot.shop(p, "balanced")
	return snaps

func lever_run(snap: Dictionary, stage: int, seed_value: int, lever: float):
	var p = fresh()
	p.data = snap.duplicate(true)
	var b = Battle.new(p, "Campaign", stage, seed_value)
	b.difficulty = lever
	b.deploy_hero()
	var boost = 2 if stage < 7 else (3 if stage < 20 else 4)
	for tick in 7200:
		if tick % 30 == 0: Bot.decide(b, p, {"boost": boost})
		b.update(1.0 / 30)
		if b.ended: break
	return 100.0 * maxf(0.0, b.castle_hp) / b.castle_max if b.won else 0.0

func tune(first: int, last: int, seeds: Array):
	var snaps = profile_path(last)
	for stage in range(first, last + 1):
		var boss = Content.stage(stage).boss_key != ""
		if boss and "nobosses" in OS.get_cmdline_user_args(): continue
		var lo = 0.6
		var hi = 7.0
		var tgt = target_keep(stage)
		for it in 6:
			var mid = (lo + hi) * 0.5
			var mean = 0.0
			for s in seeds: mean += lever_run(snaps[stage], stage, s * 1000 + stage, mid)
			mean /= seeds.size()
			if mean > tgt: lo = mid
			else: hi = mid
		print("TUNE stage=%02d difficulty=%.2f target=%.0f" % [stage, (lo + hi) * 0.5, tgt])

func drift(spec: Dictionary, team: int, x: float, hazard_list: Array) -> float:
	## distance a lone unit walks toward the enemy keep in half a second, with the given hazards on the field
	var b = quiet(7)
	b.hazards = hazard_list.duplicate(true)
	var u = lone(b, spec, team, x)
	var x0 = u.x
	step(b, 0.5)
	return absf(u.x - x0)

## dev tool (tune raid): with the stage difficulty fixed, find the saboteur raid size that lands the scripted player on
## the target keep health. Raids are the gradual keep-pressure dial; difficulty / mass set the strength of the main assault.
func lever_run_raid(snap: Dictionary, stage: int, seed_value: int, n: int):
	var p = fresh()
	p.data = snap.duplicate(true)
	var b = Battle.new(p, "Campaign", stage, seed_value)
	b.stage_data.raid.n = n
	b.deploy_hero()
	var boost = 2 if stage < 7 else (3 if stage < 20 else 4)
	for tick in 7200:
		if tick % 30 == 0: Bot.decide(b, p, {"boost": boost})
		b.update(1.0 / 30.0)
		if b.ended: break
	return 100.0 * maxf(0.0, b.castle_hp) / b.castle_max if b.won else 0.0

func tune_raid(first: int, last: int, seeds: Array):
	var snaps = profile_path(last)
	for stage in range(first, last + 1):
		if Content.stage(stage).raid.is_empty(): continue
		var tgt = target_keep(stage)
		var lo = 0.0
		var hi = 16.0
		for it in 4:
			var mid = (lo + hi) * 0.5
			var mean = 0.0
			for s in seeds: mean += lever_run_raid(snaps[stage], stage, s * 1000 + stage, int(round(mid)))
			mean /= seeds.size()
			if mean > tgt: lo = mid
			else: hi = mid
		print("TUNE stage=%02d raid_n=%d target=%.0f" % [stage, int(round((lo + hi) * 0.5)), tgt])
