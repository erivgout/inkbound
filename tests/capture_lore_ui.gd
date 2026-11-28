extends SceneTree
## Captures the Chronicle and Boss Rush screens of the redesigned interface into builds/ui-after/ (NOT headless):
##   godot --path . --script tests/capture_lore_ui.gd [-- only=name,name]
const Chronicle = preload("res://scripts/chronicle.gd")
const BossRush = preload("res://scripts/boss_rush.gd")
var game
var only: Array = []

func _initialize(): call_deferred("run")

func shot(name_value: String, wait: float = 0.5):
	if not only.is_empty() and name_value not in only: return
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://builds/ui-after/" + name_value + ".png")

func run():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="): only = a.substr(5).split(",")
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	game = load("res://scenes/main.tscn").instantiate()
	game.profile.path = "user://capture_lore_profile.json"
	game.profile.data = game.profile.defaults()
	game.profile.data.tutorial_seen = true
	game.profile.data["hero_tutorial_seen"] = true
	root.add_child(game)
	await process_frame
	var p = game.profile
	for id in Chronicle.all_ids():
		if hash(id) % 3 != 0: p.chronicle_discover(id, false)
	p.chronicle_discover("unit:12", false)
	p.chronicle_discover("boss:thornmatron", false)
	p.chronicle_discover("hazard:briar", false)
	p.data.chronicle.viewed = []
	p.chronicle_discover("foe:thornback", false)
	game.show_chronicle("UNITS", "unit:4")
	await shot("lore-units")
	game.show_chronicle("HEROES", "hero:3")
	await shot("lore-hero")
	game.show_chronicle("FOES")
	await shot("lore-foes")
	game.show_chronicle("FOES", "foe:inkling")
	await shot("lore-locked")
	game.show_chronicle("STRUCTURES")
	await shot("lore-structures")
	game.show_chronicle("HAZARDS", "hazard:briar")
	await shot("lore-hazard", 1.5)
	for hz in Chronicle.HAZARDS:
		p.chronicle_discover("hazard:" + hz, false)
		game.show_chronicle("HAZARDS", "hazard:" + hz)
		await shot("lore-hazard-" + hz, 1.0)
	game.show_chronicle("BOSSES", "boss:thornmatron")
	await shot("lore-boss", 1.5)
	game.show_chronicle("BOSSES", "boss:rimesovereign")
	await shot("lore-boss-long")
	p.data.unlocked_stage = 12
	game.show_campaign()
	game.show_chronicle("", Chronicle.first_foe_of_stage(9), 9)
	await shot("lore-from-briefing")
	# Boss Rush
	p.data.stars = {}
	game.show_rush_menu()
	await shot("rush-menu-locked")
	for st in [6, 12, 18]: p.data.stars[str(st)] = 1
	game.show_rush_menu()
	await shot("rush-menu")
	game.start_rush()
	await process_frame
	game.battle.finish(true)
	game.show_result()
	await shot("rush-rest")
	game.rush_cash_out()
	await shot("rush-result-cashed", 1.0)
	game.start_rush()
	await process_frame
	game.battle.finish(false)
	game.show_result()
	await shot("rush-result-fell", 1.0)
	game.start_rush()
	await process_frame
	game.rush_run.felled = game.rush_run.stages.size()
	game.rush_run.end_run("cleared")
	game.finish_rush()
	await shot("rush-result-cleared", 1.0)
	quit()
