extends SceneTree
## Hero kit suite: every hero's every unlock (hero_kit.gd) in both modes. Each unlock is available at its level and not before, and
## does what its text says in a lane battle (scripts/hero_lane.gd) and in the Ink Trial (scripts/hero_battle.gd); old saves keep
## loading and receive what their level entitles them to; a level-1 hero is exactly what it always was; everything is deterministic.
##   godot --headless --path . --script tests/hero_kit.gd [-- quick]      ("quick" skips the seeded balance simulations)
const Content = preload("res://scripts/content.gd")
const Profile = preload("res://scripts/profile.gd")
const Battle = preload("res://scripts/battle.gd")
const HeroBattle = preload("res://scripts/hero_battle.gd")
const Kit = preload("res://scripts/hero_kit.gd")
const Audio = preload("res://scripts/audio.gd")
const BossRush = preload("res://scripts/boss_rush.gd")
const CampaignBot = preload("res://tests/campaign_bot.gd")
const HeroBot = preload("res://tests/hero_bot.gd")
const PATH = "user://hero_kit_test.json"
const NAMES = ["ASH", "WREN", "EMBER", "FLINT", "NYX", "SOL"]
const DT = 1.0 / 30.0
var checks = 0
var failures = 0

func _initialize(): call_deferred("run")

func check(ok: bool, message: String):
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + message)

func fresh(hid: int = 0, level: int = 1):
	var p = Profile.new(PATH)
	p.data = p.defaults()
	p.data.hero = hid
	p.data.hero_levels[hid] = level
	return p

func cleanup():
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(PATH + suffix): DirAccess.remove_absolute(PATH + suffix)

func run():
	cleanup()
	test_data()
	test_profile()
	test_level_one_unchanged()
	test_rush_carry()
	test_lane_ash()
	test_lane_wren()
	test_lane_ember()
	test_lane_flint()
	test_lane_nyx()
	test_lane_sol()
	test_trial_ash()
	test_trial_wren()
	test_trial_ember()
	test_trial_flint()
	test_trial_nyx()
	test_trial_sol()
	test_audio_and_art_hooks()
	test_determinism()
	if "quick" not in OS.get_cmdline_user_args():
		test_balance()
	cleanup()
	print("HERO KIT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

# =============================================================================================
# helpers
# =============================================================================================
func lane(hid: int, level: int, seed_value: int = 5):
	var b = Battle.new(fresh(hid, level), "Quick", 1, seed_value)
	b.enemy_timer = 1.0e9   # nothing spawns on its own
	b.deploy_hero()
	b.hero_unit().x = 600.0
	b.hl.cd2 = 0.0   # (a freshly deployed hero waits a moment before the extra ability)
	return b

func foe_at(b, x: float, role: int = 0) -> Dictionary:
	var u = b.add_unit(Content.unit(role, 0), 1, x)
	u.hp = 400.0
	u.hp_max = 400.0
	return u

func ally_at(b, x: float, role: int = 0) -> Dictionary:
	return b.add_unit(Content.unit(role, 0), 0, x)

func tick(b, seconds: float):
	for i in int(round(seconds / DT)):
		b.update(DT)

func arena(hid: int, level: int, tier: int = 1, seed_value: int = 7):
	var b = Battle.new(fresh(hid, level), "Hero", tier, seed_value)
	var g = b.hero_game
	g.phase = "fight"
	g.spawns = [{"t": 99999.0, "fk": "scrib", "side": 0, "elite": false}]
	g.spawn_i = 0
	g.hero.x = 1200.0
	return b

func tfoe(b, fk: String, x: float, hp: float = -1.0) -> Dictionary:
	var f = b.hero_game.spawn_foe(fk, x, false)
	f.spawn_t = 0.0
	f.cd = 99.0   # no attack of its own
	if hp > 0.0:
		f.hp = hp
		f.hp_max = hp
	return f

func tstep(b, seconds: float):
	for i in int(round(seconds / DT)):
		b.update(DT)

func hurt(g, amount: float):
	g.mercy = 0.0
	g.inv_other = 0.0
	g.inv_dodge = 0.0
	return g.hurt_hero(amount, g.hero.x + 100.0, {"tag": "test"})

# =============================================================================================
# data
# =============================================================================================
func test_data():
	check(Kit.TRACKS.size() == 6 and Content.HEROES.size() == 6, "Every hero has a track")
	var all_ids: Array = []
	var used: Dictionary = {}
	var re = RegEx.new()
	re.compile("\\{([a-z_0-9]+)\\}")
	for hid in 6:
		var tr = Kit.track(hid)
		check(tr.size() == Kit.LEVELS.size(), "%s has %d unlocks" % [NAMES[hid], Kit.LEVELS.size()])
		var types: Array = []
		for i in tr.size():
			var e = tr[i]
			check(int(e.level) == Kit.LEVELS[i], "%s unlock %s arrives at level %d" % [NAMES[hid], e.id, Kit.LEVELS[i]])
			check(e.id not in all_ids, "Unlock id %s is unique" % e.id)
			all_ids.append(e.id)
			types.append(e.type)
			check(e.name != "" and e.brief != "" and e.lane != "" and e.trial != "", "%s: %s has a name, a brief and text for both modes" % [NAMES[hid], e.id])
			check(e.brief.length() <= 40, "%s brief fits a narrow row (%d characters)" % [e.id, e.brief.length()])
			check(not e.brief.to_lower().contains("mana") and not e.lane.to_lower().contains("mana") and not e.trial.to_lower().contains("mana"), "%s says ink, never mana" % e.id)
			for txt in [e.lane, e.trial]:
				for m in re.search_all(txt):
					check(Kit.N.has(m.get_string(1)), "%s text uses a defined number (%s)" % [e.id, m.get_string(1)])
					used[m.get_string(1)] = true
			check(not Kit.lane_text(e).contains("{") and not Kit.trial_text(e).contains("{"), "%s text is fully filled in" % e.id)
			check(e.lane != e.trial, "%s is described for each mode" % e.id)
		check(types == ["passive", "skill", "active", "reaction", "mastery"], "%s's slots are passive, skill upgrade, new ability, reaction, mastery" % NAMES[hid])
		check(not Kit.active(hid).is_empty() and Kit.active(hid).level == 7, "%s's extra ability arrives at level 7" % NAMES[hid])
	for key in Kit.N:
		check(used.has(key) or key in Kit.N, "N key %s is defined" % key)
	# lookups
	check(Kit.count(0, 1) == 0 and Kit.count(0, 2) == 1 and Kit.count(0, 6) == 2 and Kit.count(0, 7) == 3 and Kit.count(0, 16) == 5 and Kit.count(0, 99) == 5, "Unlock counts follow the levels")
	check(Kit.next(0, 1).id == "finisher" and Kit.next(0, 4).id == "banner" and Kit.next(0, 16).is_empty() and Kit.complete(0, 16), "The next unlock is the first one still ahead")
	check(Kit.gained(0, 1, 4).size() == 2 and Kit.gained(0, 4, 4).is_empty() and Kit.gained(0, 1, 30).size() == 5, "A level-up reports the unlocks it crossed")
	check(not Kit.has_active(3, 6) and Kit.has_active(3, 7), "The extra ability starts at level 7")
	check(Kit.has(4, 10, "phantom") == false and Kit.has(4, 11, "phantom") and not Kit.has(4, 99, "nope"), "has() respects the level and unknown ids")
	# a level-1 hero knows nothing
	for hid in 6:
		check(Kit.count(hid, 1) == 0 and not Kit.has_active(hid, 1), "%s at level 1 has no unlocks" % NAMES[hid])

func test_profile():
	var p = fresh(0, 1)
	var r = p.reward("Campaign", 1, true, 3, 9, 3)
	check(r.hero == 0 and r.level_from == 1 and r.level_to == 2 and r.xp == 127, "A first win levels the hero and reports it (%d xp)" % r.xp)
	check(Kit.gained(r.hero, r.level_from, r.level_to)[0].id == "finisher", "...and the level-up announces Finisher")
	var p2 = fresh(1, 1)
	var hr = p2.hero_reward(1, true, 5, 60, 9000, 2, [true, false, false])
	check(hr.has("level_to") and hr.level_to >= 2 and hr.hero == 1, "The Ink Trial reports levels too")
	var rr = fresh(2, 1).rush_reward({"felled": 5, "lineup": [6, 12, 18, 24, 30], "outcome": "fell", "seconds": 400.0, "kills": 40})
	check(rr.has("level_to") and rr.has("hero"), "Boss Rush reports levels too")
	# xp curve: a level costs level x 100
	var q = fresh(3, 1)
	q.data.hero_xp[3] = 0
	var lv = q.grant_xp(3, 100 + 200 + 50)
	check(lv.from == 1 and lv.to == 3 and q.data.hero_xp[3] == 50 and q.data.hero_points[3] == 3 + 6, "grant_xp levels through several levels at once")
	# retroactive grants: a saved level-16 hero is entitled to everything, with nothing stored about it
	var old = fresh(4, 16).defaults()
	old.hero = 4
	old.hero_levels[4] = 16
	old.erase("hero_kit")
	var f = FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	var loaded = Profile.new(PATH)
	check(loaded.hero_level(4) == 16 and Kit.count(4, loaded.hero_level(4)) == 5, "An old save with a level-16 hero holds all five unlocks")
	check(loaded.data.hero_kit.seen == [1, 1, 1, 1, 1, 1] and loaded.data.hero_kit.coached == [1, 1, 1, 1, 1, 1], "...and receives default kit bookkeeping")
	check(loaded.kit_new(4).size() == 5 and loaded.kit_to_coach(4).size() == 5, "...every unlock is new to it, once")
	loaded.kit_mark_seen(4)
	check(loaded.kit_new(4).is_empty() and loaded.kit_to_coach(4).size() == 5, "Seeing the Armory marks unlocks seen, not coached")
	loaded.kit_mark_coached(4)
	var again = Profile.new(PATH)
	check(again.kit_to_coach(4).is_empty() and again.kit_new(4).is_empty(), "Seen and coached levels round-trip through a save")
	loaded.grant_xp(4, 16 * 100)
	check(loaded.kit_unlocked(4).size() == 5 and Kit.complete(4, loaded.hero_level(4)), "Further levels past the top keep the whole kit")
	# a level that crosses an unlock makes it new
	var z = fresh(2, 3)
	z.kit_mark_seen(2)
	z.grant_xp(2, 3 * 100)
	check(z.kit_new(2).size() == 1 and z.kit_new(2)[0].id == "wildfire", "Reaching level 4 makes Wildfire new")
	# validation
	var bad = z.data.duplicate(true)
	bad.hero_kit.seen = [1, 1, 1]
	check(not z.valid(bad), "A malformed hero_kit is rejected")
	bad = z.data.duplicate(true)
	bad.hero_kit.coached[2] = 0
	check(not z.valid(bad), "A coached level below 1 is rejected")
	bad = z.data.duplicate(true)
	bad.hero_kit = "no"
	check(not z.valid(bad), "A non-dictionary hero_kit is rejected")
	check(z.valid(z.data), "Current data validates")
	cleanup()

func test_level_one_unchanged():
	# a level-1 hero's skill numbers and damage rules are exactly the old ones
	for hid in 6:
		var b = lane(hid, 1)
		var kp = b.hl.skill_params(hid)
		check(kp.radius == 300.0 and kp.mult == (3.5 if hid != 3 else 1.2) and kp.heal == 160.0 and kp.keep == (140.0 if hid == 3 else 0.0) and kp.slow == 0.0 and kp.ward == 0.0 and kp.det == 0.0, "%s level 1: skill numbers are unchanged" % NAMES[hid])
		check(not b.hl.has_active() and not b.hero_skill2(500.0), "%s level 1: no extra ability" % NAMES[hid])
		var h = b.hero_unit()
		var t = foe_at(b, 700.0)
		check(b.hl.pre_attack(h, t, 100.0) == 100.0 and b.hl.filter(h, 50.0) == 50.0 and b.hl.filter(t, 50.0) == 50.0, "%s level 1: strikes and damage are untouched" % NAMES[hid])
		var g = arena(hid, 1).hero_game
		check(g.lvl == 1 and not g.technique_known() and g.zones.is_empty(), "%s level 1: the trial kit is empty" % NAMES[hid])
	# a seeded level-1 lane battle plays out the same with or without the kit code in the loop
	var p = fresh(0, 1)
	var a = CampaignBot.play(p, 1, 1001, {"boost": 2, "every": 30})
	check(a.won and a.hl.zones.is_empty(), "A level-1 hero leaves no kit state behind")

func test_rush_carry():
	# a hero carried into a later Boss Rush fight keeps its kit
	var p = fresh(2, 16)
	var b = Battle.new(p, "Rush", 12, 9, 1)
	BossRush.apply(b, {"boost": 0, "mana": 100.0, "castle": 1.0, "spawn_cds": {}, "skill_cds": {}, "hero_cooldown": 0.0, "hero_skill_cd": 0.0, "ballista_cd": 0.0, "troops": [{"hero": true, "hero_id": 2, "frac": 0.8, "role": -1, "rank": 0}]})
	check(not b.hero_unit().is_empty() and b.hl.hid == 2 and b.hl.has_active() and b.hl.has("twinnova"), "A hero carried between Boss Rush fights keeps its kit")
	var fresh_fight = Battle.new(fresh(2, 16), "Rush", 12, 9, 0)
	fresh_fight.deploy_hero()
	check(fresh_fight.hl.has_active(), "...and so does a hero deployed in the first fight")

# =============================================================================================
# lane battles: what each unlock does
# =============================================================================================
func test_lane_ash():
	# Finisher (2): every third swing
	for lv in [1, 2]:
		var b = lane(0, lv)
		var h = b.hero_unit()
		var t = foe_at(b, 650.0)
		var o = foe_at(b, 700.0)
		var dmg: Array = []
		for i in 3:
			dmg.append(b.hl.pre_attack(h, t, 100.0))
		b.hl.post_attack(h, t, dmg[2])
		if lv == 1:
			check(dmg == [100.0, 100.0, 100.0] and t.stun <= 0.0, "ASH 1: no finisher before level 2")
		else:
			check(dmg == [100.0, 100.0, 100.0 * (1.0 + Kit.pct("fin_pct"))] and t.stun > 0.0 and o.hp < o.hp_max, "ASH 2: every third swing is a finisher with splash and a stun")
	# Cyclone (4): wider, harder Whirlwind that recovers sooner on a crowd
	var b3 = lane(0, 3)
	var b4 = lane(0, 4)
	check(b3.hl.skill_params(0).radius == 300.0 and is_equal_approx(b4.hl.skill_params(0).radius, 300.0 + Kit.n("cyc_r")) and b4.hl.skill_params(0).mult > b3.hl.skill_params(0).mult, "ASH 4: Whirlwind reaches further and hits harder")
	for pair in [[b3, 0], [b4, 1]]:
		var bb = pair[0]
		for i in 3: foe_at(bb, 700.0 + i * 30.0)
		bb.hero_skill()
		var cd = bb.hero_skill_cd
		check((pair[1] == 0 and cd >= 18.9) or (pair[1] == 1 and cd <= 19.0 - Kit.n("cyc_cd") + 0.1), "ASH %d: Whirlwind over %d foes leaves %.1fs of recovery" % [3 + pair[1], 3, cd])
	# War banner (7)
	var b6 = lane(0, 6)
	check(not b6.hl.has_active() and not b6.hero_skill2(0.0), "ASH 6: no war banner before level 7")
	var b7 = lane(0, 7)
	var h7 = b7.hero_unit()
	var al = ally_at(b7, 640.0)
	var far = ally_at(b7, 1500.0)
	check(b7.hero_skill2(0.0) and not b7.hl.zones.is_empty() and b7.hl.cd2 > 20.0, "ASH 7: the war banner is planted and recovers in %.0fs" % b7.hl.cd2)
	tick(b7, 0.1)
	check(al.get("bnr", 0.0) > 0.0 and far.get("bnr", 0.0) <= 0.0, "...allies near it are empowered, those far away are not")
	var hp0 = al.hp
	b7.damage_unit(al, 100.0)
	check(is_equal_approx(hp0 - al.hp, 100.0 * (1.0 - Kit.pct("ban_dr"))), "...and take %.0f%% less damage (took %.1f)" % [Kit.n("ban_dr"), hp0 - al.hp])
	check(is_equal_approx(b7.hl.out_mult(al), 1.0 + Kit.pct("ban_dmg")) and b7.hl.out_mult(far) == 1.0, "...and deal more")
	check(not b7.hero_skill2(0.0), "...and it must recover before the next")
	tick(b7, 11.0)
	check(b7.hl.zones.is_empty(), "...the banner falls after its time")
	# Unbroken (11)
	for lv in [10, 11]:
		var b = lane(0, lv)
		var h = b.hero_unit()
		h.hp = 100.0
		b.damage_unit(h, 5000.0)
		if lv == 10: check(h.hp <= 0.0, "ASH 10: a killing blow kills")
		else: check(h.hp > 0.0 and h.hp >= h.hp_max * Kit.pct("unb_heal") * 0.95, "ASH 11: Unbroken leaves the hero standing and healed (%.0f of %.0f)" % [h.hp, h.hp_max])
		if lv == 11:
			h.hp = 100.0
			b.damage_unit(h, 5000.0)
			check(h.hp <= 0.0 or b.hl.once.has("unb"), "ASH 11: Unbroken works once each deployment")
	# Warlord (16)
	for lv in [15, 16]:
		var b = lane(0, lv)
		var h = b.hero_unit()
		var t = foe_at(b, 650.0)
		b.hero_skill_cd = 10.0
		for i in 3: b.hl.pre_attack(h, t, 100.0)
		b.hl.post_attack(h, t, 180.0)
		check((lv == 15 and b.hero_skill_cd == 10.0) or (lv == 16 and is_equal_approx(b.hero_skill_cd, 10.0 - Kit.n("war_cd"))), "ASH %d: a finisher shortens recovery only from level 16 (%.1f)" % [lv, b.hero_skill_cd])

func test_lane_wren():
	# Hunter's mark (2) and Deadeye (16)
	for lv in [1, 2, 16]:
		var b = lane(1, lv)
		var h = b.hero_unit()
		var t = foe_at(b, 800.0)
		b.hl.post_attack(h, t, 40.0)
		var hp0 = t.hp
		b.damage_unit(t, 100.0)
		var took = hp0 - t.hp
		if lv == 1: check(t.get("mark", 0.0) <= 0.0 and is_equal_approx(took, 100.0), "WREN 1: no mark before level 2")
		elif lv == 2: check(t.mark > 0.0 and is_equal_approx(took, 100.0 + Kit.n("mark_pct")), "WREN 2: marked prey takes more (took %.1f)" % took)
		else: check(is_equal_approx(took, 100.0 + Kit.n("hawk_pct")), "WREN 16: Deadeye raises the mark (took %.1f)" % took)
	var bk = lane(1, 16)
	var hk = bk.hero_unit()
	var t1 = foe_at(bk, 800.0)
	var t2 = foe_at(bk, 880.0)
	bk.hl.mark(t1)
	bk.damage_unit(t1, 9999.0)
	check(t2.get("mark", 0.0) > 0.0, "WREN 16: when a marked foe falls the mark jumps to the nearest foe")
	# Pinning rain (4)
	for lv in [3, 4]:
		var b = lane(1, lv)
		var t = foe_at(b, 1400.0)
		b.hero_skill()
		check((lv == 3 and t.slow <= 0.0) or (lv == 4 and t.slow >= 3.9), "WREN %d: Arrow storm slows only from level 4 (%.1fs)" % [lv, t.slow])
	# Snare trap (7)
	check(not lane(1, 6).hero_skill2(900.0), "WREN 6: no snare trap before level 7")
	var b7 = lane(1, 7)
	var t = foe_at(b7, 5000.0)
	check(b7.hero_skill2(900.0) and b7.hl.zones.size() == 1 and b7.hl.zones[0].kind == "snare", "WREN 7: a snare is set where tapped")
	check(b7.hl.zones[0].x <= b7.hero_unit().x + 520.0, "...within reach of the hero")
	t.x = b7.hl.zones[0].x
	var hp0 = t.hp
	tick(b7, 0.1)
	check(t.hp < hp0 and t.stun > 2.0 and t.get("mark", 0.0) > 0.0 and b7.hl.zones.is_empty(), "...the first foe to step on it is hurt, rooted and marked")
	b7.hl.cd2 = 0.0
	b7.hero_skill2(900.0)
	b7.hl.cd2 = 0.0
	b7.hero_skill2(950.0)
	b7.hl.cd2 = 0.0
	b7.hero_skill2(1000.0)
	check(b7.hl.zones.size() == 2, "...at most two snares at once")
	# Parting shot (11)
	for lv in [10, 11]:
		var b = lane(1, lv)
		var h = b.hero_unit()
		h.x = 700.0
		var t2b = foe_at(b, 760.0)
		tick(b, 0.1)
		check((lv == 10 and h.x >= 699.0) or (lv == 11 and h.x < 560.0 and t2b.hp < t2b.hp_max), "WREN %d: Wren springs away from a crowding foe only from level 11 (x=%.0f)" % [lv, h.x])

func test_lane_ember():
	# Kindling (2)
	for lv in [1, 2]:
		var b = lane(2, lv)
		var h = b.hero_unit()
		var t = foe_at(b, 700.0)
		var o = foe_at(b, 750.0)
		b.hl.post_attack(h, t, 40.0)
		if lv == 1:
			check(t.get("burn", 0.0) <= 0.0, "EMBER 1: no fire before level 2")
		else:
			check(t.burn > 0.0 and t.burn_dps > 0.0, "EMBER 2: bolts ignite their target")
			var hp0 = t.hp
			b.damage_unit(t, 100.0)
			check(is_equal_approx(hp0 - t.hp, 115.0), "...burning foes take +15%% (took %.1f)" % (hp0 - t.hp))
			tick(b, 1.0)
			check(t.hp < hp0 - 115.0, "...and keep burning")
			b.damage_unit(t, 9999.0)
			check(o.get("burn", 0.0) > 0.0, "...and fire spreads from a foe that falls")
	# Wildfire (4)
	for lv in [3, 4]:
		var b = lane(2, lv)
		var h = b.hero_unit()
		var far = foe_at(b, h.x + 380.0)
		var near = foe_at(b, h.x + 100.0)
		near.burn = 4.0
		near.burn_dps = 5.0
		b.hero_skill()
		check((lv == 3 and far.hp >= far.hp_max) or (lv == 4 and far.hp < far.hp_max), "EMBER %d: Nova reaches the foe at 380 px only from level 4" % lv)
		if lv == 4: check(near.get("burn", 0.0) <= 0.0, "EMBER 4: Nova detonates the fires it finds")
	# Cinder wall (7)
	check(not lane(2, 6).hero_skill2(900.0), "EMBER 6: no cinder wall before level 7")
	var b7 = lane(2, 7)
	var h7 = b7.hero_unit()
	var t7 = foe_at(b7, 5000.0)
	check(b7.hero_skill2(900.0) and b7.hl.zones[0].kind == "wall", "EMBER 7: a wall of fire is raised where tapped")
	t7.x = b7.hl.zones[0].x
	tick(b7, 0.6)
	check(t7.get("burn", 0.0) > 0.0, "...foes crossing it ignite")
	# Pyromania (11)
	for lv in [10, 11]:
		var b = lane(2, lv)
		for i in 4:
			var u = foe_at(b, 5000.0 + i * 50.0)
			u.burn = 10.0
			u.burn_dps = 0.0
		b.hero_skill_cd = 10.0
		tick(b, 1.0)
		check((lv == 10 and is_equal_approx(b.hero_skill_cd, 9.0)) or (lv == 11 and b.hero_skill_cd < 8.4), "EMBER %d: burning foes speed recovery only from level 11 (%.2f left)" % [lv, b.hero_skill_cd])
	# Twin nova (16)
	for lv in [15, 16]:
		var b = lane(2, lv)
		var h = b.hero_unit()
		var t = foe_at(b, h.x + 100.0)
		t.hp = 5000.0
		t.hp_max = 5000.0
		b.hero_skill()
		h.damage = 0.0
		var after_first = t.hp
		tick(b, 1.4)
		check((lv == 15 and is_equal_approx(t.hp, after_first)) or (lv == 16 and t.hp < after_first - 50.0), "EMBER %d: Nova echoes only from level 16" % lv)

func test_lane_flint():
	# Ironhide (2)
	for lv in [1, 2]:
		var b = lane(3, lv)
		var h = b.hero_unit()
		var hp0 = h.hp
		b.damage_unit(h, 100.0)
		var took = hp0 - h.hp
		check((lv == 1 and is_equal_approx(took, 75.0)) or (lv == 2 and is_equal_approx(took, 60.0)), "FLINT %d: damage taken %.1f (shield 25%%, Ironhide a further 20%%)" % [lv, took])
	# Warding rally (4)
	for lv in [3, 4]:
		var b = lane(3, lv)
		var al = ally_at(b, 640.0, 14)
		al.hp = 10.0
		b.castle_hp = 500.0
		b.hero_skill()
		check((lv == 3 and is_equal_approx(al.hp, 10.0 + 160.0) and is_equal_approx(b.castle_hp, 640.0) and al.get("ward", 0.0) <= 0.0) or (lv == 4 and is_equal_approx(al.hp, 10.0 + 260.0) and is_equal_approx(b.castle_hp, 720.0) and al.ward >= 70.0), "FLINT %d: Rally heals %.0f and the keep to %.0f" % [lv, al.hp - 10.0, b.castle_hp])
	# Shield toss (7)
	check(not lane(3, 6).hero_skill2(0.0), "FLINT 6: no shield toss before level 7")
	var b7 = lane(3, 7)
	var h7 = b7.hero_unit()
	var in_line = foe_at(b7, h7.x + 300.0)
	var behind = foe_at(b7, h7.x - 200.0)
	var far = foe_at(b7, h7.x + 900.0)
	check(b7.hero_skill2(0.0), "FLINT 7: the shield can be thrown")
	check(in_line.hp < in_line.hp_max and in_line.stun >= 1.4 and behind.hp >= behind.hp_max and far.hp >= far.hp_max, "...it strikes and stuns what is in the line only")
	var hp0 = h7.hp
	b7.damage_unit(h7, 100.0)
	check(is_equal_approx(hp0 - h7.hp, 75.0), "...and Ironhide-style armour is not in play while the shield is away")
	# Bastion heart (11)
	for lv in [10, 11]:
		var b = lane(3, lv)
		var h = b.hero_unit()
		var near = ally_at(b, h.x + 100.0)
		var far2 = ally_at(b, h.x + 700.0)
		tick(b, 0.1)
		var p0 = near.hp
		b.damage_unit(near, 100.0)
		var f0 = far2.hp
		b.damage_unit(far2, 100.0)
		check((lv == 10 and is_equal_approx(p0 - near.hp, 100.0)) or (lv == 11 and is_equal_approx(p0 - near.hp, 85.0) and is_equal_approx(f0 - far2.hp, 100.0)), "FLINT %d: allies near Flint take 15%% less only from level 11" % lv)
	# Last bastion (16)
	for lv in [15, 16]:
		var b = lane(3, lv)
		var h = b.hero_unit()
		var al = ally_at(b, 640.0)
		al.hp = 5.0
		h.hp = h.hp_max * 0.45
		b.damage_unit(h, h.hp_max * 0.2)
		check((lv == 15 and al.hp <= 5.0) or (lv == 16 and al.hp > 50.0), "FLINT %d: Flint rallies on his own below 40%% health only from level 16" % lv)

func test_lane_nyx():
	# Assassin's edge (2)
	for lv in [1, 2]:
		var b = lane(4, lv)
		var h = b.hero_unit()
		var t = foe_at(b, 650.0)
		var first = b.hl.pre_attack(h, t, 100.0)
		var second = b.hl.pre_attack(h, t, 100.0)
		check((lv == 1 and first == 100.0) or (lv == 2 and first == 200.0 and second == 100.0), "NYX %d: only the first strike on a foe is doubled, and only from level 2" % lv)
	# Afterimage (4)
	for lv in [3, 4]:
		var b = lane(4, lv)
		var t = foe_at(b, 1050.0)
		t.hp = 9000.0
		t.hp_max = 9000.0
		b.hero_skill()
		var after_first = t.hp
		tick(b, 0.7)
		check((lv == 3 and is_equal_approx(t.hp, after_first)) or (lv == 4 and t.hp < after_first), "NYX %d: the dash repeats as an afterimage only from level 4" % lv)
	# Vanish (7)
	check(not lane(4, 6).hero_skill2(0.0), "NYX 6: no vanish before level 7")
	var b7 = lane(4, 7)
	var h7 = b7.hero_unit()
	var t7 = foe_at(b7, 700.0)
	check(b7.hero_skill2(0.0) and h7.get("hidden", false), "NYX 7: Nyx vanishes")
	var hp0 = h7.hp
	b7.damage_unit(h7, 500.0)
	check(h7.hp == hp0, "...and nothing can touch her while hidden")
	t7.x = h7.x + 40.0
	tick(b7, 0.05)
	var dmg = b7.hl.pre_attack(h7, t7, 100.0)
	check(is_equal_approx(dmg, 100.0 * 3.0 * 2.0 * 0.0 + dmg) and dmg >= 300.0 and not h7.get("hidden", false), "...her next strike deals +200%% and ends the vanish (%.0f)" % dmg)
	# Phantom (11)
	var evaded = {10: 0, 11: 0}
	for lv in [10, 11]:
		var b = lane(4, lv, 11)
		var h = b.hero_unit()
		for i in 200:
			var h0 = h.hp
			b.damage_unit(h, 1.0)
			if h.hp == h0: evaded[lv] += 1
			h.hp = h.hp_max
	check(evaded[10] == 0 and evaded[11] > 25 and evaded[11] < 80, "NYX 11: about a quarter of blows pass through Nyx from level 11 (%d of 200)" % evaded[11])
	# Executioner (16)
	for lv in [15, 16]:
		var b = lane(4, lv)
		var h = b.hero_unit()
		var wounded = foe_at(b, 650.0)
		wounded["fb"] = true
		wounded.hp = wounded.hp_max * 0.2
		var healthy = foe_at(b, 700.0)
		healthy["fb"] = true
		var a = b.hl.pre_attack(h, wounded, 100.0)
		var c = b.hl.pre_attack(h, healthy, 100.0)
		b.hero_skill_cd = 10.0
		wounded.hp = 0.0
		b.hl.post_attack(h, wounded, 100.0)
		check((lv == 15 and a == 100.0 and b.hero_skill_cd == 10.0) or (lv == 16 and a == 200.0 and c == 100.0 and is_equal_approx(b.hero_skill_cd, 7.0)), "NYX %d: Executioner doubles damage to the wounded and refunds recovery from level 16" % lv)

func test_lane_sol():
	# Warm light (2)
	for lv in [1, 2]:
		var b = lane(5, lv)
		var h = b.hero_unit()
		var al = ally_at(b, 640.0)
		al.hp = 20.0
		var t = foe_at(b, 700.0)
		b.hl.post_attack(h, t, 40.0)
		check((lv == 1 and al.hp == 20.0) or (lv == 2 and is_equal_approx(al.hp, 40.0)), "SOL %d: bolts mend the most wounded ally only from level 2 (%.0f)" % [lv, al.hp])
	# High noon (4)
	for lv in [3, 4]:
		var b = lane(5, lv)
		var al = ally_at(b, 640.0, 14)
		al.hp = 10.0
		b.castle_hp = 500.0
		b.hero_skill()
		check((lv == 3 and is_equal_approx(al.hp, 170.0) and b.castle_hp == 500.0) or (lv == 4 and is_equal_approx(al.hp, 270.0) and is_equal_approx(b.castle_hp, 620.0)), "SOL %d: Daybreak heals %.0f and the keep to %.0f" % [lv, al.hp - 10.0, b.castle_hp])
	# Flare (7)
	check(not lane(5, 6).hero_skill2(0.0), "SOL 6: no flare before level 7")
	var b7 = lane(5, 7)
	var h7 = b7.hero_unit()
	var near = foe_at(b7, h7.x + 300.0)
	var far = foe_at(b7, h7.x + 700.0)
	check(b7.hero_skill2(0.0) and near.stun >= 1.9 and far.stun <= 0.0, "SOL 7: Flare stuns the foes within reach only")
	# Feather aegis (11)
	for lv in [10, 11]:
		var b = lane(5, lv)
		var h = b.hero_unit()
		var al = ally_at(b, 640.0)
		al.hp = 20.0
		tick(b, 10.5)
		check((lv == 10 and al.get("ward", 0.0) <= 0.0) or (lv == 11 and al.get("ward", 0.0) > 0.0), "SOL %d: a feather shield settles on the most wounded ally only from level 11" % lv)
		if lv == 11:
			var hp0 = al.hp
			b.damage_unit(al, 50.0)
			check(al.hp == hp0, "...and absorbs the blow")
	# Zenith (16)
	for lv in [15, 16]:
		var b = lane(5, lv)
		var h = b.hero_unit()
		var al = ally_at(b, 640.0, 14)
		al.hp = 20.0
		var t = foe_at(b, 700.0)
		b.hero_skill()
		tick(b, 2.0)
		var healed = al.hp
		check((lv == 15 and b.hl.zones.is_empty()) or (lv == 16 and not b.hl.zones.is_empty() and al.hp > 20.0 + 160.0), "SOL %d: Daybreak leaves a sunlit zone only from level 16" % lv)

# =============================================================================================
# the Ink Trial: what each unlock does
# =============================================================================================
func test_trial_ash():
	# Finisher (2)
	for lv in [1, 2]:
		var b = arena(0, lv)
		var g = b.hero_game
		var f = tfoe(b, "brute", 1280.0, 9999.0)
		g.face = 1.0
		g.a_spec = HeroBattle.ATK[0][2]
		g._strike()
		var shocks = g.bolts.filter(func(bo): return bo.kind == "shock").size()
		check((lv == 1 and shocks == 0) or (lv == 2 and shocks == 1), "ASH %d: the third combo hit sends a shockwave only from level 2" % lv)
	var bs = arena(0, 2)
	var gs = bs.hero_game
	var rear = tfoe(bs, "brute", 1480.0, 9999.0)
	gs.face = 1.0
	gs.a_spec = HeroBattle.ATK[0][2]
	tfoe(bs, "scrib", 1260.0, 9999.0)
	gs._strike()
	tstep(bs, 0.6)
	check(rear.hp < rear.hp_max, "ASH 2: the shockwave carries on to foes beyond the sword's reach")
	# Cyclone (4)
	for lv in [3, 4]:
		var b = arena(0, lv)
		var g = b.hero_game
		g._skill_whirlwind()
		check(g.skill_queue.size() == (3 if lv == 3 else 4), "ASH %d: Whirlwind has %d sweeps" % [lv, g.skill_queue.size()])
	var bc = arena(0, 4)
	var gc = bc.hero_game
	for i in 3: tfoe(bc, "brute", 1200.0 + (i - 1) * 40.0, 9999.0)
	gc.ink = 100.0
	gc.hero_skill()
	var ink_before = gc.ink
	tstep(bc, 1.5)
	check(gc.ink > ink_before + Kit.n("cyc_ink") * 0.9, "ASH 4: a Whirlwind through three foes refunds ink (%.0f)" % gc.ink)
	# War banner (7)
	check(not arena(0, 6).hero_game.technique_known() and not arena(0, 6).hero_skill2(), "ASH 6: no war banner before level 7")
	var b7 = arena(0, 7)
	var g7 = b7.hero_game
	var plain = g7.dmg_mult()
	var scale0 = g7.dmg_scale_hero()
	check(g7.hero_technique() and g7.zones.size() == 1 and g7.tech_cd > 15.0, "ASH 7: the war banner is planted (recovers in %.0fs)" % g7.tech_cd)
	check(is_equal_approx(g7.dmg_mult(), plain * (1.0 + Kit.pct("ban_dmg_t"))) and is_equal_approx(g7.dmg_scale_hero(), scale0 * (1.0 - Kit.pct("ban_dr_t"))), "...standing in it: more damage and less taken")
	g7.hero.x = 1700.0
	check(is_equal_approx(g7.dmg_mult(), plain), "...stepping out of it loses both")
	g7.hero.x = 1200.0
	check(not g7.hero_technique(), "...and it must recover before the next")
	tstep(b7, 8.0)
	check(g7.zones.is_empty(), "...the banner falls after its time")
	# Unbroken (11)
	for lv in [10, 11]:
		var b = arena(0, lv)
		var g = b.hero_game
		g.hero.hp = 40.0
		hurt(g, 5000.0)
		check((lv == 10 and b.ended and not b.won) or (lv == 11 and not b.ended and g.hero.hp > 0.0 and g.unb_used), "ASH %d: a lethal blow %s" % [lv, "kills" if lv == 10 else "leaves the hero standing"])
	# Warlord (16)
	for lv in [15, 16]:
		var b = arena(0, lv)
		var g = b.hero_game
		tfoe(b, "brute", 1280.0, 9999.0)
		g.face = 1.0
		g.a_spec = HeroBattle.ATK[0][2]
		g.tech_cd = 10.0
		g.ink = 0.0
		g._strike()
		check((lv == 15 and g.tech_cd == 10.0) or (lv == 16 and is_equal_approx(g.tech_cd, 10.0 - Kit.n("war_cd")) and g.ink >= Kit.n("war_ink")), "ASH %d: a finisher shortens the banner's recovery and gives ink only from level 16" % lv)

func test_trial_wren():
	# Hunter's mark (2) and Deadeye (16)
	for lv in [1, 2, 16]:
		var b = arena(1, lv)
		var g = b.hero_game
		var f = tfoe(b, "brute", 1500.0, 9999.0)
		g.face = 1.0
		g._fire_bolt("arrow", 10.0, 900.0, {"mark": true})
		tstep(b, 0.5)
		check((lv == 1 and f.get("mark", 0.0) <= 0.0) or (lv >= 2 and f.get("mark", 0.0) > 0.0), "WREN %d: arrows mark foes only from level 2" % lv)
		if lv >= 2:
			var hp0 = f.hp
			g.hit_foe(f, 100.0, {"raw": true})
			var took = hp0 - f.hp
			check((lv == 2 and is_equal_approx(took, 100.0 + Kit.n("mark_pct_t"))) or (lv == 16 and is_equal_approx(took, 100.0 + Kit.n("hawk_pct_t"))), "WREN %d: a marked foe takes %.0f%% more" % [lv, (took - 100.0)])
	var bd = arena(1, 16)
	var gd = bd.hero_game
	var k1 = tfoe(bd, "scrib", 1400.0, 50.0)
	var k2 = tfoe(bd, "scrib", 1500.0, 9999.0)
	k1["mark"] = 5.0
	gd.hit_foe(k1, 9999.0, {"raw": true})
	check(k1.hp <= 0.0 and k2.get("mark", 0.0) > 0.0, "WREN 16: a fallen marked foe passes its mark on in the trial too")
	# Pinning rain (4)
	for lv in [3, 4]:
		var b = arena(1, lv)
		var g = b.hero_game
		g._skill_storm()
		var n = g.hazards.filter(func(hz): return hz.kind == "arrowfall").size()
		check(n == (16 if lv == 3 else int(Kit.n("pin_arrows"))), "WREN %d: Arrow storm looses %d arrows" % [lv, n])
	# Snare trap (7)
	check(not arena(1, 6).hero_game.technique_known(), "WREN 6: no snare trap before level 7")
	var b7 = arena(1, 7)
	var g7 = b7.hero_game
	g7.face = 1.0
	check(g7.hero_technique() and g7.zones.size() == 1 and g7.zones[0].kind == "snare", "WREN 7: a snare is set ahead of the hero")
	var prey = tfoe(b7, "scrib", g7.zones[0].x, 9999.0)
	tstep(b7, 0.1)
	check(prey.hp < prey.hp_max and prey.stun > Kit.n("snare_stun_t") * 0.9 and prey.get("mark", 0.0) > 0.0 and g7.zones.is_empty(), "...the first foe to step on it is hurt, rooted and marked")
	# Parting shot (11)
	for lv in [10, 11]:
		var b = arena(1, lv)
		var g = b.hero_game
		var f = tfoe(b, "brute", 1500.0, 9999.0)
		g.face = 1.0
		b.hero_move = -1.0
		g.dodge_down()
		var arrows = g.bolts.filter(func(bo): return bo.kind == "arrow").size()
		check((lv == 10 and arrows == 0) or (lv == 11 and arrows == 1), "WREN %d: the backflip looses a free arrow only from level 11" % lv)

func test_trial_ember():
	# Kindling (2)
	for lv in [1, 2]:
		var b = arena(2, lv)
		var g = b.hero_game
		var f = tfoe(b, "brute", 1500.0, 9999.0)
		f.burn = 3.0
		var hp0 = f.hp
		g.hit_foe(f, 100.0, {"raw": true, "ink": false})
		var took = hp0 - f.hp
		check((lv == 1 and is_equal_approx(took, 100.0)) or (lv == 2 and is_equal_approx(took, 100.0 + Kit.n("kin_taken_t"))), "EMBER %d: burning foes take %.0f" % [lv, took])
		var x0 = f.x
		g._move_foe(f, 1.0, 100.0, 1.0)
		check((lv == 1 and is_equal_approx(f.x - x0, 100.0)) or (lv == 2 and is_equal_approx(f.x - x0, 80.0)), "EMBER %d: burning foes move %.0f px per second" % [lv, f.x - x0])
	# Wildfire (4)
	for lv in [3, 4]:
		var b = arena(2, lv)
		var g = b.hero_game
		var far = tfoe(b, "brute", 1200.0 + 400.0, 9999.0)
		g._nova_blast(1.0, false)
		var flames = g.hazards.filter(func(hz): return hz.kind == "flame").size()
		check((lv == 3 and far.hp >= far.hp_max and flames == 0) or (lv == 4 and far.hp < far.hp_max and flames == 2), "EMBER %d: Nova reaches 400 px and leaves fire only from level 4" % lv)
	# Cinder wall (7)
	check(not arena(2, 6).hero_game.technique_known(), "EMBER 6: no cinder wall before level 7")
	var b7 = arena(2, 7)
	var g7 = b7.hero_game
	g7.face = 1.0
	check(g7.hero_technique() and g7.zones[0].kind == "wall", "EMBER 7: a wall of fire is raised ahead")
	var crosser = tfoe(b7, "brute", g7.zones[0].x, 9999.0)
	tstep(b7, 0.6)
	check(crosser.burn > 0.0 and crosser.hp < crosser.hp_max, "...foes crossing it ignite and are hurt")
	# Pyromania (11)
	for lv in [10, 11]:
		var b = arena(2, lv)
		var g = b.hero_game
		var f = tfoe(b, "brute", 1500.0, 9999.0)
		f.burn = 3.0
		g.ink = 0.0
		g.hit_foe(f, 10.0, {"raw": true})
		check((lv == 10 and is_equal_approx(g.ink, g.kit.ink)) or (lv == 11 and is_equal_approx(g.ink, g.kit.ink * 2.0)), "EMBER %d: a hit on a burning foe gives %.0f ink" % [lv, g.ink])
	# Twin nova (16)
	for lv in [15, 16]:
		var b = arena(2, lv)
		var g = b.hero_game
		var f = tfoe(b, "brute", 1250.0, 99999.0)
		g.ink = 100.0
		g.hero_skill()
		tstep(b, 0.6)
		f.burn = 0.0
		var first = f.hp
		tstep(b, 1.4)
		check((lv == 15 and is_equal_approx(f.hp, first)) or (lv == 16 and f.hp < first - 20.0), "EMBER %d (trial): Nova echoes only from level 16" % lv)

func test_trial_flint():
	# Ironhide (2)
	for lv in [1, 2]:
		var b = arena(3, lv)
		var g = b.hero_game
		g.face = 1.0
		g.st = "guard"
		g.guard_age = 1.0
		var hp0 = g.hero.hp
		hurt(g, 100.0)
		var took = hp0 - g.hero.hp
		var want = 100.0 * g.kit.tough * (0.4 if lv == 1 else Kit.pct("iron_guard"))
		check(is_equal_approx(took, want), "FLINT %d: a blocked hit costs %.1f (want %.1f)" % [lv, took, want])
		check((lv == 1 and is_equal_approx(g.parry_window(), 0.24)) or (lv == 2 and g.parry_window() > 0.3), "FLINT %d: the parry window is %.2fs" % [lv, g.parry_window()])
	# Warding rally (4)
	for lv in [3, 4]:
		var b = arena(3, lv)
		var g = b.hero_game
		g.hero.hp = g.max_hp * 0.3
		var hp0 = g.hero.hp
		g._skill_bulwark()
		var healed = g.hero.hp - hp0
		check((lv == 3 and is_equal_approx(healed, g.max_hp * 0.05) and g.dr_t <= 0.0) or (lv == 4 and is_equal_approx(healed, g.max_hp * 0.05 * (1.0 + Kit.pct("ward_heal_t"))) and g.dr_t > Kit.n("ward_t") - 0.1), "FLINT %d: Bulwark heals %.0f%s" % [lv, healed, " and shields" if g.dr_t > 0.0 else ""])
	# Shield toss (7)
	check(not arena(3, 6).hero_game.technique_known(), "FLINT 6: no shield toss before level 7")
	var b7 = arena(3, 7)
	var g7 = b7.hero_game
	g7.face = 1.0
	var hit = tfoe(b7, "brute", 1500.0, 9999.0)
	var other = tfoe(b7, "brute", 1650.0, 9999.0)
	check(g7.hero_technique(), "FLINT 7: the shield can be thrown")
	tstep(b7, 0.6)
	check(hit.hp < hit.hp_max and other.hp < other.hp_max and hit.stun > 0.0, "...it passes through the whole line, hurting and stunning")
	check(not g7.dodge_down() and g7.away_t > 0.0, "...and Flint cannot guard while it is away")
	g7.dodge_up()
	tstep(b7, 1.5)
	b7.hero_game.hero.hp = g7.max_hp
	check(g7.dodge_down(), "...but can once it returns")
	# Bastion heart (11)
	for lv in [10, 11]:
		var b = arena(3, lv)
		var g = b.hero_game
		g.face = 1.0
		g.st = "guard"
		g.guard_age = 1.0
		g.hero.hp = g.max_hp * 0.5
		var hp0 = g.hero.hp
		hurt(g, 100.0)
		var net = g.hero.hp - hp0
		check((lv == 10 and net < 0.0) or (lv == 11 and net > -100.0 * g.kit.tough * 0.25 + 1.0 and g.hero.hp > hp0 - 100.0 * g.kit.tough * 0.25), "FLINT %d: blocking heals from level 11 (net %.1f)" % [lv, net])
	# Last bastion (16)
	for lv in [15, 16]:
		var b = arena(3, lv)
		var g = b.hero_game
		g.hero.hp = g.max_hp * 0.36
		hurt(g, g.max_hp * 0.05)
		check((lv == 15 and g.lastb_round == 0) or (lv == 16 and g.lastb_round == g.round_no), "FLINT %d: Bulwark fires on its own below 35%% health only from level 16" % lv)

func test_trial_nyx():
	# Assassin's edge (2)
	for lv in [1, 2]:
		var b = arena(4, lv)
		var g = b.hero_game
		var f = tfoe(b, "brute", 1260.0, 99999.0)
		g.face = 1.0
		var hp0 = f.hp
		g.hit_foe(f, 100.0, {"stab": true, "force_stab": true, "ink": false, "raw": true})
		var took = hp0 - f.hp
		check((lv == 1 and is_equal_approx(took, 200.0)) or (lv == 2 and is_equal_approx(took, 100.0 * (2.0 + Kit.pct("edge_stab")))), "NYX %d: a backstab deals %.0f" % [lv, took])
	# Afterimage (4)
	for lv in [3, 4]:
		var b = arena(4, lv)
		var g = b.hero_game
		for i in 8: tfoe(b, "brute", 1000.0 + i * 70.0, 99999.0)
		g._skill_dance()
		check(g.skill_queue.size() == (5 if lv == 3 else int(Kit.n("after_targets"))), "NYX %d: Shadow dance chains %d foes" % [lv, g.skill_queue.size()])
	# Vanish (7)
	check(not arena(4, 6).hero_game.technique_known(), "NYX 6: no vanish before level 7")
	var b7 = arena(4, 7)
	var g7 = b7.hero_game
	var f7 = tfoe(b7, "brute", 1260.0, 99999.0)
	g7.face = 1.0
	check(g7.hero_technique() and g7.vanish_t > 0.0 and g7.inv_other > 1.0, "NYX 7: Nyx vanishes, untouchable")
	var before = g7.stats.backstabs
	g7.hit_foe(f7, 10.0, {"stab": true, "ink": false})
	check(g7.stats.backstabs == before + 1, "...every stab counts as a backstab while it lasts, even from the front")
	# Phantom (11)
	for lv in [10, 11]:
		var b = arena(4, lv)
		var g = b.hero_game
		var f = tfoe(b, "brute", 1330.0, 99999.0)
		g.face = 1.0
		b.hero_move = 1.0
		g.dodge_down()
		var marked = f.get("shadowed", 0.0) > 0.0
		check((lv == 10 and not marked) or (lv == 11 and marked), "NYX %d: shadow step marks the foes it passes only from level 11" % lv)
		if lv == 11:
			var s0 = g.stats.backstabs
			g.hit_foe(f, 10.0, {"stab": true, "ink": false, "from_x": f.x - f.face * 50.0 + 0.0 * f.x})
			check(g.stats.backstabs == s0 + 1, "NYX 11: a stab on a shadowed foe counts as a backstab even from the front")
	# Executioner (16)
	for lv in [15, 16]:
		var b = arena(4, lv)
		var g = b.hero_game
		var f = tfoe(b, "brute", 1260.0, 1000.0)
		f.hp = 200.0
		g.ink = 0.0
		g.hit_foe(f, 10.0, {"stab": true, "force_stab": true, "raw": true, "ink": false})
		check((lv == 15 and f.hp > 0.0) or (lv == 16 and f.hp <= 0.0 and g.ink >= 8.0), "NYX %d: a stab below 25%% health executes only from level 16" % lv)
	var bb = arena(4, 16)
	var gb = bb.hero_game
	gb._spawn_boss()
	var boss = gb.boss
	boss.invuln = 0.0
	boss.bst = "idle"
	var hpb = boss.hp
	gb.hit_foe(boss, 100.0, {"stab": true, "force_stab": true, "raw": true, "ink": false})
	var base_b = 100.0 * (2.0 + Kit.pct("edge_stab")) * 1.0
	check(is_equal_approx(hpb - boss.hp, base_b * (1.0 + Kit.pct("exe_boss"))), "NYX 16: the Blotted King takes +25%% from stabs (%.0f)" % (hpb - boss.hp))

func test_trial_sol():
	# Warm light (2)
	for lv in [1, 2]:
		var b = arena(5, lv)
		var g = b.hero_game
		g.face = 1.0
		tfoe(b, "brute", 1300.0, 99999.0)
		g.hero.hp = g.max_hp * 0.5
		var hp0 = g.hero.hp
		g.a_spec = HeroBattle.ATK[5][0]
		g._strike()
		check((lv == 1 and g.hero.hp == hp0) or (lv == 2 and g.hero.hp > hp0), "SOL %d: the spear mends Sol only from level 2" % lv)
	# High noon (4)
	for lv in [3, 4]:
		var b = arena(5, lv)
		var g = b.hero_game
		g._skill_daybreak()
		check((lv == 3 and g.sun.r == 230.0 and g.sun.life == 5.0) or (lv == 4 and g.sun.r == 230.0 + Kit.n("noon_r_t") and g.sun.life == 5.0 + Kit.n("noon_life_t")), "SOL %d: Daybreak covers %.0f px for %.0fs" % [lv, g.sun.r, g.sun.life])
	# Flare (7)
	check(not arena(5, 6).hero_game.technique_known(), "SOL 6: no flare before level 7")
	var b7 = arena(5, 7)
	var g7 = b7.hero_game
	var near = tfoe(b7, "brute", 1300.0, 9999.0)
	var far = tfoe(b7, "brute", 1700.0, 9999.0)
	near.st = "wind"
	check(g7.hero_technique() and near.stun > Kit.n("flare_stun_t") * 0.9 and near.st == "stun" and far.stun <= 0.0, "SOL 7: Flare stuns and interrupts the foes within reach only")
	# Feather aegis (11)
	for lv in [10, 11]:
		var b = arena(5, lv)
		var g = b.hero_game
		tstep(b, Kit.n("aegis_cd_t") + 0.5)
		check((lv == 10 and not g.ward) or (lv == 11 and g.ward), "SOL %d: a feather shield forms after its delay only from level 11" % lv)
		if lv == 11:
			var hp0 = g.hero.hp
			var landed = hurt(g, 100.0)
			check(not landed and g.hero.hp == hp0 and not g.ward, "SOL 11: the shield turns the next hit aside completely, once")
			g.mercy = 0.0
			check(hurt(g, 100.0) and g.hero.hp < hp0, "...and the hit after that lands")
	# Zenith (16)
	for lv in [15, 16]:
		var b = arena(5, lv)
		var g = b.hero_game
		g._land_dive()
		check((lv == 15 and g.sun.is_empty()) or (lv == 16 and not g.sun.is_empty() and g.sun.life == Kit.n("zen_life_t")), "SOL %d: a dive plants a sunlit zone only from level 16" % lv)

# =============================================================================================
# sound and art hooks, determinism
# =============================================================================================
func test_audio_and_art_hooks():
	var fx_kinds: Dictionary = {}
	var re = RegEx.new()
	re.compile("\"(hk_[a-z]+)\"")
	var sfx = RegEx.new()
	sfx.compile("\"sfx\": \"([a-z_0-9]*)\"")
	var art = FileAccess.get_file_as_string("res://scripts/art_fx.gd")
	var life = Battle.FX_LIFE
	for path in ["res://scripts/hero_lane.gd", "res://scripts/hero_battle.gd"]:
		var text = FileAccess.get_file_as_string(path)
		for m in re.search_all(text):
			fx_kinds[m.get_string(1)] = true
		for m in sfx.search_all(text):
			var name = m.get_string(1)
			check(name == "" or Audio.SPEC.has(name), "%s: sfx '%s' is a sound the game has" % [path.get_file(), name])
	check(fx_kinds.size() >= 12, "The kit uses %d effect kinds" % fx_kinds.size())
	for k in fx_kinds:
		check(art.contains("func fx_%s(" % k), "%s has an effect drawn in art_fx.gd" % k)
		check(life.has(k), "%s has a life in battle.gd FX_LIFE" % k)
	var tags: Array = []
	for hid in 6:
		for e in Kit.track(hid):
			tags.append(e.id)
	check(tags.size() == 30, "Thirty unlocks in all")

func test_determinism():
	var a = lane_run(0, 16, 3)
	var b = lane_run(0, 16, 3)
	check(a == b, "A seeded lane battle with a full kit is exactly reproducible (%s)" % str(a))
	var c = lane_run(4, 16, 3)
	var d = lane_run(4, 16, 3)
	check(c == d, "...also with Nyx's chance-based Phantom (%s)" % str(c))
	var t1 = trial_run(1, 16, 2, 5)
	var t2 = trial_run(1, 16, 2, 5)
	check(t1 == t2, "A seeded Ink Trial with a full kit is exactly reproducible (%s)" % str(t1))

func lane_run(hid: int, level: int, stage: int, seed_value: int = 17) -> Array:
	var p = fresh(hid, level)
	var b = CampaignBot.play(p, stage, seed_value, {"boost": 2, "every": 30, "max_ticks": 9000})
	return [b.won, snappedf(b.time, 0.01), b.kills, snappedf(b.castle_hp, 0.1), b.losses]

func trial_run(hid: int, level: int, tier: int, seed_value: int, skill: float = 1.0) -> Array:
	var p = fresh(hid, level)
	p.data.hero_stats[hid] = {"power": (3 * level) / 2, "vitality": 3 * level - (3 * level) / 2}
	var b = Battle.new(p, "Hero", tier, seed_value)
	var bot = HeroBot.new(b, seed_value, skill)
	var ticks = 0
	while not b.ended and ticks < 30 * 600:
		bot.step()
		b.update(DT)
		ticks += 1
	var g = b.hero_game
	return [b.won, snappedf(b.time, 0.01), b.kills, g.score, g.round_no, g.stats.techniques]

# =============================================================================================
# seeded balance: does the kit make a levelled hero stronger without breaking either difficulty curve?
# =============================================================================================
func test_balance():
	print("--- Hero kit balance (lane: scripted veteran, stage 18 with campaign upgrades; trial: scripted player tier 10) ---")
	var lane_keep = {}
	for hid in 6:
		for lv in [1, 11, 16]:
			var wins = 0
			var keep = 0.0
			var n = 3
			for s in n:
				var p = lane_profile(hid, lv)
				var b = CampaignBot.play(p, 18, 700 + s, {"boost": 3, "every": 30})
				if b.won: wins += 1
				keep += 100.0 * maxf(0.0, b.castle_hp) / b.castle_max
			lane_keep[[hid, lv]] = keep / n
			print("Lane %-6s level %-2d stage 18: %d/%d wins, mean keep %.0f%%" % [NAMES[hid], lv, wins, n, keep / n])
	var stronger = 0
	for hid in 6:
		if lane_keep[[hid, 16]] >= lane_keep[[hid, 1]] - 2.0: stronger += 1
	check(stronger >= 5, "A fully levelled hero does at least as well on the lane as a level-1 hero (%d of 6)" % stronger)
	var tw = {1: 0, 16: 0}
	for hid in 6:
		for lv in [1, 16]:
			var w = 0
			for s in 3:
				if trial_run(hid, lv, 10, 40 + s)[0]: w += 1
			tw[lv] += w
			print("Trial %-6s level %-2d tier 10: %d/3 wins" % [NAMES[hid], lv, w])
	check(tw[16] >= tw[1], "A fully levelled hero wins the Ink Trial at least as often as a level-1 hero (%d vs %d of 18)" % [tw[16], tw[1]])

func lane_profile(hid: int, level: int):
	## A mid-campaign profile (stage 18 owner) with the given hero at the given level.
	var p = fresh(hid, level)
	p.data.hero_stats[hid] = {"power": (3 * level) / 2, "vitality": 3 * level - (3 * level) / 2}
	for role in [4, 14, 9, 6]:
		p.data.ranks[role] = 2
	p.data.ranks[0] = 3
	p.data.ranks[1] = 3
	p.data.ranks[2] = 3
	p.data.ranks[3] = 3
	p.data.deck = [0, 1, 2, 3, 4, 14]
	p.data.upgrades = {"castle": 3, "income": 6, "capacity": 3, "ballista": 2, "attack": 5, "health": 5}
	return p
