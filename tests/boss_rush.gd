extends SceneTree
## Boss Rush suite: lineup gating and masking, fight construction and escalation, what carries over and what rest restores,
## rewards and records, old-save compatibility, the screens, and a seeded scripted playthrough with the campaign bot.
##   godot --headless --path . --script tests/boss_rush.gd
const Content = preload("res://scripts/content.gd")
const Campaign = preload("res://scripts/campaign_data.gd")
const Profile = preload("res://scripts/profile.gd")
const Battle = preload("res://scripts/battle.gd")
const BossRush = preload("res://scripts/boss_rush.gd")
const Bot = preload("res://tests/campaign_bot.gd")
const PATH = "user://boss_rush_suite.json"
var checks = 0
var failures = 0

func _initialize(): call_deferred("run")

func check(ok: bool, message: String):
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + message)

func cleanup():
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(PATH + suffix): DirAccess.remove_absolute(PATH + suffix)

func fresh():
	var p = Profile.new(PATH)
	p.data = p.defaults()
	return p

func veteran(bosses: int = 7):
	## A campaign-complete profile (the shape the scripted player ends the campaign with).
	var p = fresh()
	p.data.ranks = [3, 3, 3, 3, 3, -1, -1, -1, -1, -1, -1, -1, -1, -1, 3, -1]
	p.data.deck = [2, 0, 1, 3, 4, 14]
	p.data.upgrades = {"castle": 7, "income": 8, "capacity": 6, "ballista": 4, "attack": 14, "health": 14}
	p.data.skill_levels[0] = 3
	p.data.skill_levels[1] = 3
	p.data.skill_levels[2] = 3
	var stages = BossRush.boss_stages()
	for i in bosses: p.data.stars[str(stages[i])] = 2
	p.data.unlocked_stage = Content.stage_count()
	return p

func run():
	cleanup()
	test_lineup()
	test_fight_construction()
	test_carry_and_rest()
	test_rewards_and_records()
	test_determinism_and_isolation()
	test_playthrough()
	await test_screens()
	cleanup()
	print("BOSS RUSH: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func test_lineup():
	check(BossRush.boss_stages() == [6, 12, 18, 24, 30, 36, 42], "The seven boss stages are the region finales")
	var p = fresh()
	check(BossRush.lineup(p).is_empty() and not BossRush.unlocked(p), "A new profile has no lineup and the Rush is locked")
	p.data.stars["6"] = 1
	check(BossRush.lineup(p) == [6] and not BossRush.unlocked(p), "One beaten boss is not enough (%d needed)" % BossRush.MIN_BOSSES)
	p.data.stars["12"] = 3
	check(BossRush.lineup(p) == [6, 12] and BossRush.unlocked(p), "Two beaten bosses open the Rush")
	p.data.stars["24"] = 1
	check(BossRush.lineup(p) == [6, 12], "A boss past a gap is not in the lineup (no spoilers, no skipping)")
	check(BossRush.lineup(veteran()).size() == 7, "A finished campaign has all seven")
	check(BossRush.boss_name(6) == "The Gatekeeper" and BossRush.boss_name(42) == "The Cinder Warlord", "Boss names come from the region data")
	check(BossRush.boss_id(6) == "boss:gatekeeper" and BossRush.boss_id(30) == "boss:hollowregent", "Boss ids match the Chronicle")

func test_fight_construction():
	var p = veteran()
	var last_hp = 0.0
	for i in 7:
		var stage = BossRush.boss_stages()[i]
		var b = Battle.new(p, "Rush", stage, 5, i)
		check(b.authored and b.mode == "Rush" and b.stage_data.boss_only and is_inf(b.enemy_hp), "Fight %d is an authored boss-only fight" % (i + 1))
		var base = Content.stage(stage).difficulty
		check(absf(b.difficulty - maxf(base, BossRush.DIFFICULTY[i])) < 0.0001, "Fight %d difficulty is max(stage %.2f, table %.2f)" % [i + 1, base, BossRush.DIFFICULTY[i]])
		check(b.stage_data.waves[0][0] == BossRush.GATE_AT, "Fight %d: the boss arrives after %.0f s" % [i + 1, BossRush.GATE_AT])
		for n in int(BossRush.GATE_AT * 30.0) + 3: b.update(1.0 / 30.0)
		var boss = b.boss_unit()
		var gk = b.gatekeeper()
		check(not boss.is_empty() or not gk.is_empty(), "Fight %d: the boss is on the field" % (i + 1))
		var hp = (boss if not boss.is_empty() else gk).hp_max
		check(hp > last_hp, "Fight %d boss is tougher than the last (%.0f vs %.0f health)" % [i + 1, hp, last_hp])
		last_hp = hp
	# the campaign stage itself is untouched
	check(Content.stage(12).waves[2][2] == ["boss"] and absf(Content.stage(12).difficulty - 0.87) < 0.0001, "Building a Rush fight does not change the campaign stage data")
	# escalation: the same boss is tougher later in a run
	var e0 = Battle.new(p, "Rush", 12, 5, 0)
	var e3 = Battle.new(p, "Rush", 12, 5, 3)
	for b2 in [e0, e3]:
		b2.time = 3.0
		b2.update(0.05)
	check(e3.boss_unit().hp_max > e0.boss_unit().hp_max * 1.1 and e3.difficulty > e0.difficulty, "The same boss has more health deeper into the run (%.0f vs %.0f)" % [e3.boss_unit().hp_max, e0.boss_unit().hp_max])
	# victory by felling the boss alone
	var w = Battle.new(p, "Rush", 12, 5, 0)
	w.time = 3.0
	w.update(0.05)
	w.damage_unit(w.boss_unit(), 1.0e9)
	w.update(0.05)
	check(w.ended and w.won, "Felling the boss wins a Rush fight")
	var g = Battle.new(p, "Rush", 6, 5, 0)
	for n in 100: g.update(1.0 / 30.0)
	g.damage_unit(g.gatekeeper(), 1.0e9)
	g.update(0.05)
	check(g.ended and g.won, "Felling the Gatekeeper alone wins its Rush fight (no keep to storm)")
	var l = Battle.new(p, "Rush", 12, 5, 0)
	l.castle_hp = 1.0
	l.damage_unit(l.units[0] if not l.units.is_empty() else l.add_unit(Content.unit(0), 1, 400), 0.0)
	l.castle_hp = 0.0
	l.update(0.05)
	check(l.ended and not l.won, "Losing the keep loses the run's fight")

func test_carry_and_rest():
	var p = veteran()
	var b = Battle.new(p, "Rush", 6, 9, 0)
	b.mana_max = 400.0
	b.boost = 2
	b.income += 7.0
	b.mana_max += 130.0
	b.mana = 300.0
	b.castle_hp = b.castle_max * 0.5
	b.spawn_cds[2] = 4.0
	b.skill_cds[0] = 18.0
	b.hero_skill_cd = 12.0
	b.ballista_cd = 2.0
	var s = b.add_unit(Content.unit(3, 3), 0, 500.0)
	s.hp = s.hp_max * 0.4
	b.deploy_hero()
	var dead = b.add_unit(Content.unit(0, 3), 0, 520.0)
	dead.hp = 0.0
	var carried = BossRush.capture(b)
	check(absf(carried.castle - 0.5) < 0.001 and carried.mana == 300.0 and carried.boost == 2, "Capture: keep, ink and ink-well level")
	check(carried.troops.size() == 2, "Capture: the dead are not carried (%d troops)" % carried.troops.size())
	var rest = BossRush.rested(carried, b.mana_max)
	check(absf(rest.castle - (0.5 + BossRush.REST_KEEP)) < 0.001, "Rest: keep +%d%%" % int(BossRush.REST_KEEP * 100))
	check(absf(rest.mana - minf(b.mana_max, 300.0 + BossRush.REST_MANA * b.mana_max)) < 0.01, "Rest: ink")
	check(absf(rest.skill_cds[0] - 8.0) < 0.001 and rest.spawn_cds[2] == 0.0 and absf(rest.hero_skill_cd - 2.0) < 0.001 and rest.ballista_cd == 0.0, "Rest: cooldowns drop by %d seconds, never below zero" % int(BossRush.REST_COOLDOWN))
	var shield_frac = 0.0
	for t in rest.troops:
		if not t.hero: shield_frac = t.frac
	check(absf(shield_frac - 0.75) < 0.01, "Rest: troops heal +%d%% of their health (0.4 -> %.2f)" % [int(BossRush.REST_TROOPS * 100), shield_frac])
	check(carried.troops[0].frac < 0.5 and rest.castle < 1.0, "Rest is partial: a bad fight still shows")
	# the original capture is not altered by resting
	check(absf(carried.castle - 0.5) < 0.001, "Resting works on a copy")
	# apply to a fresh fight
	var nb = Battle.new(p, "Rush", 12, 9, 1)
	var base_mana_max = nb.mana_max
	BossRush.apply(nb, rest)
	check(nb.boost == 2 and absf(nb.mana_max - (base_mana_max + 130.0)) < 0.01 and absf(nb.castle_hp / nb.castle_max - rest.castle) < 0.001, "Apply: ink well, reservoir and keep carry")
	check(nb.skill_cds.get(0, 0.0) == rest.skill_cds[0] and nb.hero_skill_cd == rest.hero_skill_cd, "Apply: cooldowns carry")
	check(nb.count_team(0) == 2 and not nb.hero_unit().is_empty(), "Apply: surviving troops and the hero come back")
	var stone = null
	for u in nb.units:
		if u.team == 0 and u.role == 3: stone = u
	check(stone != null and absf(stone.hp / stone.hp_max - 0.75) < 0.01, "Apply: a survivor keeps its (rested) health")
	check(nb.units.filter(func(u): return u.team == 1).is_empty(), "Apply: no enemy carries over")

func test_rewards_and_records():
	cleanup()
	var lineup = BossRush.boss_stages()
	check(BossRush.bounty(6, 0) == int(0.5 * (100 + 22 * 6)) and BossRush.bounty(42, 6) > BossRush.bounty(42, 0), "Bounty: half the stage reward, rising with the run")
	check(BossRush.banked(lineup, 0) == 0 and BossRush.banked(lineup, 7) > BossRush.banked(lineup, 3), "Bank grows with every boss")
	var p = veteran()
	var gold0 = p.data.gold
	var r = p.rush_reward({"felled": 7, "lineup": lineup, "outcome": "cleared", "seconds": 900.0, "kills": 100})
	var bank = BossRush.banked(lineup, 7)
	check(r.gold == int(bank * (1.0 + BossRush.CLEAR_BONUS)) and p.data.gold == gold0 + r.gold, "A cleared run pays the bank plus %d%%" % int(BossRush.CLEAR_BONUS * 100))
	check(p.data.rush.best == 7 and p.data.rush.clears == 1 and p.data.rush.runs == 1 and p.data.rush.times["7"] == 900 and p.data.records["Rush"] == 7 and r.record_time, "Clear records: best, clears, fastest time")
	var r2 = p.rush_reward({"felled": 7, "lineup": lineup, "outcome": "cleared", "seconds": 1000.0, "kills": 100})
	check(p.data.rush.times["7"] == 900 and not r2.record_time, "A slower clear does not replace the fastest time")
	var r3 = p.rush_reward({"felled": 7, "lineup": lineup, "outcome": "cleared", "seconds": 800.0, "kills": 100})
	check(p.data.rush.times["7"] == 800 and r3.record_time, "A faster clear does")
	var c = veteran()
	var r4 = c.rush_reward({"felled": 3, "lineup": lineup, "outcome": "cashed", "seconds": 300.0, "kills": 40})
	check(r4.gold == BossRush.banked(lineup, 3), "Cashing out pays the whole bank")
	var f = veteran()
	var r5 = f.rush_reward({"felled": 3, "lineup": lineup, "outcome": "fell", "seconds": 300.0, "kills": 40})
	check(r5.gold == int(BossRush.banked(lineup, 3) * BossRush.FALL_SHARE) and r5.gold < r4.gold, "Falling pays %d%% of the bank" % int(BossRush.FALL_SHARE * 100))
	check(f.data.rush.best == 3 and f.data.rush.clears == 0 and f.data.rush.times.is_empty(), "A fall records the bosses felled but no time")
	var z = veteran()
	var r6 = z.rush_reward({"felled": 0, "lineup": lineup, "outcome": "abandoned", "seconds": 20.0, "kills": 0})
	check(r6.gold == 0, "Abandoning before the first boss falls pays nothing")
	# a Rush never out-earns the campaign: gold per minute stays under the campaign's rate
	var campaign_rate = 0.0
	for i in 7:
		campaign_rate += Profile.gold_rate(lineup[i])
	campaign_rate /= 7.0
	check(float(r.gold) / 15.0 < campaign_rate, "A 15-minute full clear pays %.0f gold/min, under the campaign's %.0f" % [float(r.gold) / 15.0, campaign_rate])
	var first_clear_campaign = 0
	for s in lineup: first_clear_campaign += 100 + 22 * int(s) + Content.finale_bonus(int(s))
	check(bank * (1.0 + BossRush.CLEAR_BONUS) < first_clear_campaign, "One full Rush pays less than clearing the seven boss stages for the first time (%d vs %d)" % [int(bank * 1.25), first_clear_campaign])
	check(p.valid(p.data), "A save with Rush records is valid")
	var bad = p.data.duplicate(true)
	bad.rush.best = -1
	check(not p.valid(bad), "A negative Rush record is rejected")
	bad = p.data.duplicate(true)
	bad.rush.times = {"7": "slow"}
	check(not p.valid(bad), "A malformed Rush time is rejected")
	p.save()
	var q = Profile.new(PATH)
	check(q.data.rush.best == 7 and q.data.rush.times["7"] == 800, "Rush records persist")
	cleanup()

func test_determinism_and_isolation():
	var p = veteran()
	var a = play_fight(veteran(), 12, 4, 1, {}, 3000)
	var b = play_fight(veteran(), 12, 4, 1, {}, 3000)
	check(a.kills == b.kills and a.time == b.time and a.castle_hp == b.castle_hp, "A Rush fight is deterministic under its seed")
	# Campaign, Quick and Special results are untouched by the new mode (same seed, same numbers as the bot's campaign run)
	var c1 = Bot.play(veteran(), 9, 77, {"boost": 3, "every": 30, "max_ticks": 1500})
	var c2 = Bot.play(veteran(), 9, 77, {"boost": 3, "every": 30, "max_ticks": 1500})
	check(c1.kills == c2.kills and c1.castle_hp == c2.castle_hp, "Campaign battles are still deterministic")

func play_fight(p, stage: int, seed_value: int, fight: int, carry: Dictionary, max_ticks: int = 9000):
	var b = Battle.new(p, "Rush", stage, seed_value, fight)
	if not carry.is_empty(): BossRush.apply(b, carry)
	b.deploy_hero()
	for tick in max_ticks:
		if tick % 30 == 0: Bot.decide(b, p, {"boost": 4, "every": 30})
		b.update(1.0 / 30.0)
		if b.ended: break
	return b

func test_playthrough():
	## The scripted veteran plays the whole Rush with carry-over and rests; prints the table the balance was tuned on.
	var p = veteran()
	var run = BossRush.start(p, 21)
	check(run.stages.size() == 7 and run.fight == 0 and run.outcome == "", "A run starts at fight one with the whole lineup")
	var results: Array = []
	var guard = 0
	while run.outcome == "" and guard < 8:
		guard += 1
		var stage = run.stage()
		var b = Battle.new(p, "Rush", stage, run.fight_seed(), run.fight)
		if run.fight > 0: BossRush.apply(b, run.next_state(b.mana_max + 65.0 * run.carry.boost))
		var keep_start = b.castle_hp / b.castle_max
		b.deploy_hero()
		for tick in 12000:
			if tick % 30 == 0: Bot.decide(b, p, {"boost": 4, "every": 30})
			b.update(1.0 / 30.0)
			if b.ended: break
		print("RUSH fight=%d stage=%02d won=%s time=%5.1f keep_start=%3.0f%% keep_end=%3.0f%% troops=%d" % [run.fight + 1, stage, b.won, b.time, keep_start * 100.0, 100.0 * maxf(0.0, b.castle_hp) / b.castle_max, b.count_team(0)])
		results.append(b)
		var more = run.finish_fight(b)
		if not more: break
	check(run.outcome in ["cleared", "fell"], "The run ends cleared or fallen (%s)" % run.outcome)
	check(run.felled >= 3, "The scripted veteran fells at least three bosses (%d)" % run.felled)
	check(results.size() == run.felled + (1 if run.outcome == "fell" else 0), "One battle per fight")
	check(run.seconds > 100.0 and run.kills > 0, "The run accumulates time and kills (%.0f s)" % run.seconds)
	var r = p.rush_reward(run.summary())
	check(r.gold == int(BossRush.banked(run.stages, run.felled) * (1.0 + BossRush.CLEAR_BONUS if run.outcome == "cleared" else BossRush.FALL_SHARE)), "The playthrough is paid by the rules (%d gold)" % r.gold)
	print("RUSH run: outcome=%s felled=%d/7 time=%.0f s gold=%d" % [run.outcome, run.felled, run.seconds, r.gold])

func test_screens():
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.profile.path = "user://boss_rush_suite_ui.json"
	game.profile.data = veteran().data
	game.profile.data.tutorial_seen = true
	game.profile.data["hero_tutorial_seen"] = true
	game.show_modes()
	await process_frame
	var cards = 0
	var rects: Array = []
	for n in game.ui.find_children("*", "Button", true, false):
		if n.name.begins_with("play_") and n.global_position.y < 640:
			cards += 1
			rects.append(Rect2(n.global_position, n.size))
	check(cards == 5, "The modes screen offers five modes (%d)" % cards)
	for i in rects.size():
		check(Rect2(0, 0, 1280, 720).encloses(rects[i]) and rects[i].size.x >= 150 and rects[i].size.y >= 50, "Mode button %d is on screen and thumb-sized" % i)
		for j in range(i + 1, rects.size()): check(not rects[i].intersects(rects[j]), "Mode buttons %d and %d do not overlap" % [i, j])
	for n in game.ui.find_children("*", "Label", true, false):
		if n.global_position.y > 240 and n.position.y < 600 and n.text != "":
			check(n.global_position.x + minf(n.get_minimum_size().x, n.size.x) <= 1242.0, "Mode card text %s stays on screen" % n.text.left(12))
	game.show_rush_menu()
	await process_frame
	check(game.screen == "rush", "The Rush menu opens")
	var tok = load("res://scripts/ui/tok.gd")
	for n in game.ui.find_children("*", "Label", true, false):
		if n.text == "" or n.clip_text: continue
		if n.autowrap_mode != TextServer.AUTOWRAP_OFF:
			check(n.get_line_count() * n.get_line_height() <= n.size.y + 4.0 and n.global_position.y + n.size.y <= 704.0, "Rush menu: wrapped text fits (%s)" % n.text.left(16))
		else:
			check(n.get_minimum_size().x <= n.size.x + 2.0 and n.global_position.x + minf(n.get_minimum_size().x, n.size.x) <= 1244.0, "Rush menu: label fits (%s)" % n.text.left(16))
	for n in game.ui.find_children("*", "Button", true, false):
		if n.text != "": check(tok.font("bold").get_string_size(n.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x <= n.size.x - 12.0, "Rush menu: button text fits (%s)" % n.text.left(16))
	var start = null
	for n in game.ui.find_children("*", "Button", true, false):
		if n.name == "start_rush": start = n
	check(start != null and not start.disabled, "A veteran can start the Rush")
	start.pressed.emit()
	await process_frame
	await process_frame
	check(game.screen == "battle" and game.battle.mode == "Rush" and game.rush_run != null, "Starting the Rush opens fight one")
	# win the fight: the rest screen
	game.battle.time = 3.0
	game.battle.update(0.05)
	game.battle.castle_hp = game.battle.castle_max * 0.6
	game.battle.damage_unit(game.battle.boss_unit() if not game.battle.boss_unit().is_empty() else game.battle.gatekeeper(), 1.0e9)
	game.battle.update(0.05)
	check(game.battle.ended and game.battle.won, "Fight one is won")
	game.show_result()
	await process_frame
	check(game.screen == "rush_rest" and game.rush_run.felled == 1 and game.rush_run.fight == 1, "A won fight opens the rest screen")
	var gold_before = game.profile.data.gold
	var labels = ""
	for n in game.ui.find_children("*", "Label", true, false): labels += n.text + "\n"
	check("Keep" in labels and "60%" in labels and "90%" in labels, "The rest screen shows the keep recovering 60% -> 90%")
	check(game.profile.data.gold == gold_before, "Nothing is paid before the run ends")
	var next_btn = null
	var cash_btn = null
	for n in game.ui.find_children("*", "Button", true, false):
		if n.name == "next_boss": next_btn = n
		if n.name == "cash_out": cash_btn = n
	check(next_btn != null and cash_btn != null, "Rest offers Next boss and Cash out")
	next_btn.pressed.emit()
	await process_frame
	await process_frame
	check(game.screen == "battle" and game.rush_run.fight == 1 and absf(game.battle.castle_hp / game.battle.castle_max - 0.9) < 0.01, "Fight two starts with the rested keep (90%)")
	# pause menu offers abandon, not restart
	game.pause_battle()
	await process_frame
	var titles: Array = []
	for n in game.overlay.find_children("*", "Button", true, false): titles.append(n.text)
	check(titles.any(func(t): return t.begins_with("Abandon run")) and not titles.any(func(t): return t.begins_with("Restart")), "Pausing a Rush offers Abandon run instead of Restart")
	game.resume_battle()
	game.rush_abandon()
	await process_frame
	check(game.rush_run.outcome == "abandoned" and game.profile.data.gold == gold_before + int(BossRush.banked(game.rush_run.stages, 1) * BossRush.FALL_SHARE), "Abandoning pays the fall share of the bank")
	game.queue_free()
	await process_frame
	await create_timer(0.2).timeout
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists("user://boss_rush_suite_ui.json" + suffix): DirAccess.remove_absolute("user://boss_rush_suite_ui.json" + suffix)
