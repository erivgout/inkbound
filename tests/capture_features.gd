extends SceneTree
## Renders the Chronicle, the modes screen, Boss Rush (menu, rest, result), the battle speed control, the Ink Trial screen and
## the help card for visual inspection (NOT headless). Writes builds/chronicle-*.png, modes.png, rush-*.png, speed-*.png ...
##   godot --path . --script tests/capture_features.gd
const Content = preload("res://scripts/content.gd")
const Chronicle = preload("res://scripts/chronicle.gd")
const BossRush = preload("res://scripts/boss_rush.gd")
var game

func _initialize(): call_deferred("run")

func capture(name_value: String, frames: int = 2):
	# modal slide-ins, rise-ins and result reveals take about a second: let them finish (a paused or non-battle screen does not advance the simulation); drop stray toasts
	if game.screen != "battle" or game.paused:
		if game.toast_box != null: game.toast_box.hide()
		await create_timer(1.3).timeout
	for i in frames: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://builds/" + name_value + ".png")

func run():
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	game = load("res://scenes/main.tscn").instantiate()
	game.profile.path = "user://capture_features_profile.json"
	game.profile.data = game.profile.defaults()
	game.profile.data.tutorial_seen = true
	game.profile.data["hero_tutorial_seen"] = true
	root.add_child(game)
	await process_frame
	game.profile.path = "user://capture_features_profile.json"
	game.profile.data = game.profile.defaults()
	game.profile.data.tutorial_seen = true
	game.profile.data["hero_tutorial_seen"] = true
	# a mid-campaign player: half the Chronicle recorded
	for id in Chronicle.all_ids():
		var stage = Chronicle.first_stage(id)
		if (stage > 0 and stage <= 20) or id.begins_with("unit:") and int(id.split(":")[1]) < 8 or id in ["hero:0", "hero:3", "trial:scrib", "boss:gatekeeper", "hazard:redzone"]:
			game.profile.chronicle_discover(id, false)
	game.profile.data.unlocked_stage = 21
	for i in range(1, 21): game.profile.data.stars[str(i)] = 2
	game.profile.data.gold = 3200
	game.profile.chronicle_discover("unit:12", false)
	game.show_chronicle("UNITS", "unit:4")
	await capture("chronicle-units")
	game.show_chronicle("HEROES", "hero:3")
	await capture("chronicle-hero")
	game.show_chronicle("FOES", "foe:rimecaller")
	await capture("chronicle-foes")
	game.show_chronicle("FOES", "foe:inkling")
	await capture("chronicle-locked")
	game.show_chronicle("STRUCTURES", "struct:pylon")
	await capture("chronicle-structures")
	game.show_chronicle("HAZARDS", "hazard:vent")
	game.chronicle_ui._clock = 0.0
	await capture("chronicle-hazards", 3)
	game.show_chronicle("HAZARDS", "hazard:briar")
	await capture("chronicle-hazard-briar", 3)
	game.show_chronicle("BOSSES", "boss:thornmatron")
	await capture("chronicle-boss", 30)
	game.show_chronicle("BOSSES", "boss:inkmaw")
	await capture("chronicle-boss-locked")
	game.show_chronicle("FOES", "trial:brute")
	await capture("chronicle-trial-foe")
	game.show_campaign()
	game.show_briefing(14)
	await capture("brief-chronicle-link")
	game.show_modes()
	await capture("modes")
	game.show_records()
	await capture("records")
	# Boss Rush
	game.show_rush_menu()
	await capture("rush-menu-locked")
	game.profile.data.stars["6"] = 1
	game.profile.data.stars["12"] = 3
	game.profile.data.stars["18"] = 2
	game.profile.data.rush = {"best": 3, "runs": 4, "clears": 0, "times": {}}
	game.show_modes()
	await capture("modes-rush-ready")
	game.show_rush_menu()
	await capture("rush-menu")
	game.start_rush()
	await process_frame
	var b = game.battle
	b.add_unit(Content.unit(3, 2), 0, 420.0)
	b.add_unit(Content.unit(1, 2), 0, 520.0)
	b.add_unit(Content.unit(2, 2), 0, 360.0)
	b.deploy_hero()
	for i in 150: b.update(1.0 / 30.0)
	game.paused = true
	game.camera_x = 500.0
	game.art.camera_x = 500.0
	game.refresh_battle_ui()
	await capture("rush-fight")
	b.damage_unit(b.gatekeeper(), 1.0e9)
	b.update(0.05)
	b.castle_hp = b.castle_max * 0.55
	game.paused = false
	game.show_result()
	await capture("rush-rest")
	game.rush_next_fight()
	await process_frame
	game.battle.time = 6.0
	game.battle.update(0.1)
	game.paused = true
	game.refresh_battle_ui()
	await capture("rush-fight-2")
	game.rush_abandon()
	await capture("rush-result")
	# speed control on the HUD
	game.profile.data.battle_speed = 2
	game.start_battle("Campaign", 12)
	game.paused = true
	game.battle.time = 25.0
	game.battle.update(0.05)
	var boss = game.battle.boss_unit()
	game.battle.boss_set_state(boss, "grow")
	game.camera_x = 600.0
	game.art.camera_x = 600.0
	game.refresh_battle_ui()
	await capture("speed-2x")
	game.battle_speed = 3
	game.battle.boss_set_state(boss, "mark")
	game.effective_speed()
	game.refresh_battle_ui()
	await capture("speed-slowed")
	# Ink Trial screen and help
	game.show_hero_trial()
	await capture("hero-trial-fixed")
	game.profile.data.records["Hero"] = 11
	game.hero_tier = 12
	game.show_hero_trial()
	await capture("hero-trial-tier12")
	game.show_help()
	await capture("help")
	game.close_modal()
	game.profile.data.tutorial_seen = false
	game.start_battle("Campaign", 1)
	await capture("tutorial-text")
	game.queue_free()
	await process_frame
	quit()
