extends SceneTree
## Captures the hero kit (hero_kit.gd) into builds/hero-kit/ (run NOT headless):
##   godot --audio-driver Dummy --path . --script tests/capture_hero_kit.gd [-- only=a,b]
## Screens: the Heroes tab track in several states, the level-up strips, the Ink Trial coaching, the briefing / trial menu / Chronicle
## text, and every hero's abilities in action in both modes (lane battle and Ink Trial) with a fully unlocked hero.
const Bot = preload("res://tests/hero_bot.gd")
const Kit = preload("res://scripts/hero_kit.gd")
const NAMES = ["ash", "wren", "ember", "flint", "nyx", "sol"]
var game
var bot
var only: Array = []

func _initialize(): call_deferred("run")

func shot(name_value: String, wait: float = 0.0):
	if not only.is_empty() and name_value not in only: return
	if game.screen != "battle" or game.paused:
		if game.toast_box != null: game.toast_box.hide()
		await create_timer(maxf(wait, 1.3)).timeout
	if game.screen == "battle":
		game.refresh_battle_ui()
		game.art.rt = maxf(game.art.rt, game.battle.time)
		game.art.camera_x = game.camera_x
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://builds/hero-kit/" + name_value + ".png")
	print("wrote builds/hero-kit/", name_value, ".png")

func levels(lv: int, hero: int):
	var d = game.profile.data
	d.hero = hero
	for i in 6: d.hero_levels[i] = lv

func tick(n: int):
	for i in n: game.battle.update(1.0 / 30)
	game.art.rt = game.battle.time

func lane_scene(h: int, lv: int = 16):
	levels(lv, h)
	game.start_battle("Quick", 1)
	game.paused = true
	var b = game.battle
	b.enemy_timer = 1.0e9
	b.deploy_hero()
	b.hl.cd2 = 0.0
	b.hero_unit().x = 760.0
	b.mana = 150.0
	for i in 5:
		b.add_unit(game.Content.unit([0, 3, 1, 2, 4][i], 1), 0, 380 + i * 70)
	for i in 7:
		var u = b.add_unit(game.Content.unit([0, 0, 1, 3, 0, 1, 2][i], 1), 1, 1010 + i * 58)
		u.hp = 380.0
		u.hp_max = 380.0
	game.camera_x = 420.0
	game.follow_hero = false
	return b

func trial_scene(h: int, lv: int = 16):
	levels(lv, h)
	game.profile.data.hero_kit.coached = [99, 99, 99, 99, 99, 99]
	game.start_battle("Hero", 4)
	game.paused = true
	game.battle.rng.seed = 100 + h
	bot = Bot.new(game.battle, 100 + h, 1.0)
	return game.battle.hero_game

func step(n: int):
	for i in n:
		bot.step()
		game.battle.update(1.0 / 30)
	game.art.rt = game.battle.time

func run():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="): only = a.substr(5).split(",")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://builds/hero-kit"))
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	game = load("res://scenes/main.tscn").instantiate()
	game.profile.path = "user://capture_kit_profile.json"
	game.profile.data = game.profile.defaults()
	game.profile.data.tutorial_seen = true
	game.profile.data["hero_tutorial_seen"] = true
	root.add_child(game)
	await process_frame
	var d = game.profile.data
	d.gold = 640
	d.unlocked_stage = 20
	d.deck = [0, 1, 2, 3, 4, 6]
	d.settings.low_fx = false
	d.hero_kit.coached = [99, 99, 99, 99, 99, 99]
	# ---- the Heroes tab
	for case in [["heroes-ash-lvl1", 0, 1, "ABILITIES"], ["heroes-ash-lvl7", 0, 7, "ABILITIES"], ["heroes-wren-lvl16", 1, 16, "ABILITIES"], ["heroes-nyx-lvl11", 4, 11, "ABILITIES"], ["heroes-sol-lvl3", 5, 3, "ABILITIES"], ["heroes-flint-stats", 3, 7, "STATS"]]:
		levels(case[2], int(case[1]))
		d.hero_kit.seen = [1, 1, 1, 1, 1, 1]
		game.tab = "HEROES"
		game.selected_hero = case[1]
		game.army.hero_page = case[3]
		game.show_armory()
		await shot(case[0])
	levels(7, 2)
	game.selected_hero = 2
	game.army.hero_page = "ABILITIES"
	game.show_armory()
	await process_frame
	game.army.show_ability(2, Kit.track(2)[2])
	await shot("ability-sheet")
	game.close_modal()
	# ---- briefing, trial menu, Chronicle
	levels(11, 4)
	game.show_campaign()
	game.show_briefing(9)
	await shot("briefing")
	game.close_modal()
	levels(16, 0)
	game.hero_tier = 1
	game.show_hero_trial()
	await shot("trial-menu-ash16")
	levels(7, 1)
	game.show_hero_trial()
	await shot("trial-menu-wren7")
	for h in [0, 5]:
		levels(11, h)
		game.profile.chronicle_discover("hero:%d" % h, false)
		game.show_chronicle("HEROES", "hero:%d" % h)
		await shot("chronicle-%s" % NAMES[h])
	# ---- level-up announcements
	levels(3, 0)
	d.hero_xp[0] = 290
	game.start_battle("Campaign", 7)
	game.battle.finish(true)
	game.show_result()
	game.paused = true
	await shot("levelup-lane")
	game.close_modal()
	levels(6, 4)
	d.hero_xp[4] = 590
	game.start_battle("Hero", 1)
	game.battle.won = true
	game.battle.hero_game.stats.kills = 30
	game.battle.hero_game.rounds_cleared = 5
	game.battle.finish(true)
	game.show_result()
	game.paused = true
	await shot("levelup-trial")
	game.close_modal()
	# ---- Ink Trial coaching
	levels(11, 1)
	d.hero_kit.coached = [1, 1, 1, 1, 1, 1]
	game.start_battle("Hero", 1)
	game.paused = true
	await shot("coaching")
	game.close_modal()
	d.hero_kit.coached = [99, 99, 99, 99, 99, 99]
	# ---- every hero's abilities in action: lane battle
	for h in 6:
		var b = lane_scene(h)
		b.hl.cd2 = 0.0
		var hu = b.hero_unit()
		b.hero_skill2(hu.x + 260.0)
		tick(8)
		await shot("lane-%s-ability" % NAMES[h])
		b = lane_scene(h)
		b.hero_skill()
		tick(9)
		await shot("lane-%s-skill" % NAMES[h])
		b = lane_scene(h)
		b.hero_skill2(b.hero_unit().x + 260.0)
		tick(30 * 3)
		await shot("lane-%s-fight" % NAMES[h])
	# a fully unlocked hero in a busy lane HUD
	var bb = lane_scene(0)
	for i in 14: bb.add_unit(game.Content.unit(i % 4, 1), 0, 300 + i * 30)
	bb.hero_skill2(0.0)
	bb.cast(0, 1200.0)
	bb.ballista(1200.0)
	tick(45)
	await shot("lane-hud-busy")
	# ---- Ink Trial
	for h in 6:
		var g = trial_scene(h)
		step(1)
		g.phase = "fight"
		g.phase_t = 0.0
		g.banner_t = 0.0
		for i in 3: g.spawn_foe("scrib", 1500.0 + i * 70.0)
		g.spawn_foe("brute", 900.0 - 120.0)
		g.ink = 100.0
		g.hero_technique()
		step(7)
		await shot("trial-%s-ability" % NAMES[h])
		g = trial_scene(h)
		for i in 600:
			if game.battle.ended or g.round_no >= 3: break
			step(1)
		await shot("trial-%s-fight" % NAMES[h])
	game.queue_free()
	await process_frame
	quit()
