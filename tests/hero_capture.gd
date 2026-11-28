extends SceneTree
## Renders Hero Ink Trial screenshots into builds/hero-*.png (run NOT headless):
##   godot --path . --script tests/hero_capture.gd [-- menus fights moves foes boss results]
## The simulation is driven by the scripted bot (tests/hero_bot.gd) under fixed seeds, so every frame is reproducible.
const Bot = preload("res://tests/hero_bot.gd")
const HeroBattle = preload("res://scripts/hero_battle.gd")
const NAMES = ["ash", "wren", "ember", "flint", "nyx", "sol"]
var game
var bot
var which: Array = []

func _initialize(): call_deferred("run")

func wants(n: String) -> bool:
	return which.is_empty() or n in which

func shot(name_value: String):
	# modal slide-ins, rise-ins and result reveals take about a second: let them finish (a paused or non-battle screen does not advance the simulation); drop stray toasts
	if game.screen != "battle" or game.paused:
		if game.toast_box != null: game.toast_box.hide()
		await create_timer(1.3).timeout
	if game.screen == "battle":
		game.refresh_battle_ui()
		game.art.rt = maxf(game.art.rt, game.battle.time)
		game.art.camera_x = game.camera_x
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://builds/hero-" + name_value + ".png")
	print("wrote builds/hero-", name_value, ".png")

func fight(hero: int, tier: int, seed_value: int):
	game.profile.data.hero = hero
	game.start_battle("Hero", tier)
	game.paused = true  # this script advances the simulation itself
	game.battle.rng.seed = seed_value
	bot = Bot.new(game.battle, seed_value, 1.0)
	return game.battle.hero_game

func step(n: int = 1):
	for i in n:
		bot.step()
		game.battle.update(1.0 / 30)

func until(cond: Callable, max_ticks: int = 6000) -> bool:
	for i in max_ticks:
		if game.battle.ended:
			return false
		if cond.call():
			return true
		step()
	return false

func run():
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	which = Array(OS.get_cmdline_user_args())
	game = load("res://scenes/main.tscn").instantiate()
	game.profile.path = "user://hero_capture_profile.json"
	game.profile.data = game.profile.defaults()
	game.profile.data.tutorial_seen = true
	game.profile.data["hero_tutorial_seen"] = true
	root.add_child(game)
	await process_frame
	if wants("menus"): await menus()
	if wants("fights"): await fights()
	if wants("moves"): await moves()
	if wants("foes"): await foes()
	if wants("boss"): await boss()
	if wants("results"): await results()
	game.queue_free()
	await process_frame
	await create_timer(0.2).timeout
	quit()

func menus():
	game.show_modes()
	await shot("modes")
	game.profile.data.hero = 0
	game.show_hero_trial()
	await shot("trial-ash")
	game.profile.data.hero = 4
	game.profile.data.hero_trial.goals[4] = 1
	game.profile.data.hero_trial.best[4] = 12840
	game.profile.data.records["Hero"] = 3
	game.hero_tier = 3
	game.show_hero_trial()
	await shot("trial-nyx")
	game.profile.data.records.erase("Hero")
	game.profile.data.hero_trial.goals[4] = 0
	game.profile.data.hero_trial.best[4] = 0
	game.hero_tier = 1
	game.profile.data["hero_tutorial_seen"] = false
	fight(1, 1, 5)
	await shot("tutorial")
	game.profile.data["hero_tutorial_seen"] = true

func fights():
	for hero in 6:
		var g = fight(hero, 3, 11 + hero)
		until(func(): return g.round_no >= 2 and g.phase == "fight" and g.foe_count() >= 3 and g.tele_zones.size() >= 1)
		await shot("fight-" + NAMES[hero])
	# a busy late-round moment
	var g2 = fight(0, 6, 21)
	g2.round_no = 4
	g2._begin_round(4)
	until(func(): return g2.phase == "fight" and g2.foe_count() >= 7 and g2.tele_zones.size() >= 2, 3000)
	await shot("busy")

func moves():
	for hero in 6:
		var g = fight(hero, 2, 31 + hero)
		until(func(): return g.phase == "fight" and g.foe_count() >= 3 and absf(g.nearest_foe().x - g.hero.x) < 260.0)
		# a normal attack mid-strike
		game.battle.hero_move = 0.0
		game.battle.hero_fire = true
		var guard_t = 0
		while guard_t < 120 and game.battle.time - g.hero.atk_t > 0.05:
			game.battle.update(1.0 / 30)
			guard_t += 1
		await shot("attack-" + NAMES[hero])
		game.battle.hero_fire = false
		# the dodge
		g.st = "free"
		g.charges = g.max_charges
		g.sol_cd = 0.0
		game.battle.hero_move = 1.0
		g.dodge_down()
		game.battle.update(1.0 / 30)
		game.battle.update(1.0 / 30)
		game.battle.update(1.0 / 30)
		await shot("dodge-" + NAMES[hero])
		g.dodge_up()
		game.battle.hero_move = 0.0
		# the skill
		g = game.battle.hero_game
		for i in 40:
			game.battle.update(1.0 / 30)
		g.ink = 100.0
		game.battle.hero_skill()
		var wait = {0: 12, 1: 14, 2: 5, 3: 6, 4: 9, 5: 6}[hero]
		for i in wait:
			game.battle.update(1.0 / 30)
		await shot("skill-" + NAMES[hero])

func foes():
	game.clear_screen("portraits")
	game.art.manual_time = true
	game.art.screen = "portraits"
	var kinds = ["scrib", "brute", "quill", "fuse", "warden"]
	var poses = [{}, {"sw": -1.0, "charge": 1.0}, {"sw": 0.85, "swing": 1.0}, {"hitf": 1.0, "flash": 0.7}]
	var list: Array = []
	for i in kinds.size():
		for j in poses.size():
			var scl = 1.8 if kinds[i] not in ["brute"] else 1.4
			list.append({"pos": Vector2(120 + j * 150 + (i % 2) * 0, 140 + i * 140), "kind": kinds[i], "scale": scl, "team": 1, "pose": poses[j], "dir": 1.0})
	# fuse heat stages and a broken-shield warden
	list.append({"pos": Vector2(840, 450), "kind": "fuse", "scale": 1.8, "team": 1, "pose": {"charge": 1.0}, "dir": 1.0})
	list.append({"pos": Vector2(980, 590), "kind": "warden", "scale": 1.8, "team": 1, "pose": {"broken": true}, "dir": 1.0})
	list.append({"pos": Vector2(840, 590), "kind": "warden", "scale": 1.8, "team": 1, "pose": {}, "dir": -1.0})
	game.art.portraits = list
	game.art.clock = 1.3
	await shot("foes")
	game.art.manual_time = false
	# the boss, one pose per phase
	game.art.portraits = []
	var phases = [["idle", 0.0], ["spear", 0.5], ["spear", 0.95], ["tide", 0.4], ["rain", 0.5], ["stomp", 0.6], ["summon", 0.6], ["exposed", 0.5], ["roar", 0.5]]
	var bl: Array = []
	for i in phases.size():
		bl.append({"pos": Vector2(140 + (i % 5) * 245, 270 + (i / 5) * 270), "kind": "brute", "scale": 1.35, "team": 1, "boss_kind": "blotking", "boss": true, "dir": 1.0, "pose": {"phase": phases[i][0], "phase_f": phases[i][1], "since_slam": 0.6}})
	game.art.portraits = bl
	game.art.manual_time = true
	await shot("king-poses")
	game.art.manual_time = false
	game.art.portraits = []

func boss():
	var g = fight(0, 4, 77)
	g.round_no = 5
	g._begin_round(5)
	var keep = func():
		# the capture is about the picture, not the fight: keep both sides alive
		g.hero.hp = g.max_hp
		if not g.boss.is_empty() and g.boss.hp < g.boss.hp_max * 0.8:
			g.boss.hp = g.boss.hp_max
		return true
	var kinds = {"spear": 1, "tide": 1, "summon": 1, "rain": 2, "stomp": 2}
	for k in kinds:
		if not g.boss.is_empty():
			g.boss.bn = kinds[k]
		until(func(): return keep.call() and g.phase == "fight" and not g.boss.is_empty() and g.boss.bst == "tele" and g.boss.batk == k and g.boss.st_t > (0.9 if k == "tide" else 0.6), 4000)
		await shot("boss-" + k)
	until(func(): return keep.call() and g.boss.bst == "expose", 4000)
	step(12)
	await shot("boss-exposed")
	g.boss.bn = 3
	until(func(): return keep.call() and g.boss.bst == "tele" and g.boss.batk == "rain", 4000)
	step(25)
	await shot("boss-phase3")

func results():
	# a full bot run for a believable result card (win), then a loss
	var g = fight(0, 1, 100)
	until(func(): return game.battle.ended, 30 * 600)
	game.paused = false
	game.show_result()
	await shot("result-win")
	var g2 = fight(4, 2, 3)
	until(func(): return g2.round_no >= 3 and g2.phase == "fight" and g2.foe_count() > 2, 6000)
	g2.hero.hp = 1.0
	g2.hurt_hero(500.0, g2.hero.x, {})
	game.battle.update(1.0 / 30)
	await shot("defeat-moment")
	game.show_result()
	await shot("result-loss")
	# the boon draft
	var g3 = fight(2, 1, 9)
	until(func(): return g3.draft_open, 6000)
	game.show_draft()
	await shot("draft")
