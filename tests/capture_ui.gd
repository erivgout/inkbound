extends SceneTree
## Captures every menu screen and overlay of the redesigned interface into builds/ui-after/. Not headless:
##   godot --path . --script tests/capture_ui.gd [-- only=name,name]
var game
var only: Array = []

func _initialize(): call_deferred("run")

func shot(name_value: String, wait: float = 0.45):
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
	game.profile.path = "user://capture_ui_profile.json"
	game.profile.data = game.profile.defaults()
	game.profile.data.tutorial_seen = true
	game.profile.data["hero_tutorial_seen"] = true
	root.add_child(game)
	await process_frame
	var d = game.profile.data
	# a mid-game save: some stars, gold, ranks
	d.gold = 640
	d.unlocked_stage = 13
	for i in range(1, 13): d.stars[str(i)] = 1 + (i % 3)
	d.wins = 31
	d.kills = 412
	d.records = {"Campaign": 12, "Quick": 6, "Hell": 9, "Special": 3, "Hero": 4, "Rush": 0}
	d.ranks[4] = 1
	d.ranks[5] = 0
	d.hero_points[0] = 2
	await shot("home", 1.4)   # the "gold is ready" tag fades in after 0.4 s: wait for it to finish
	game.show_campaign()
	await shot("map")
	game.show_briefing(12)
	await shot("briefing-boss")
	game.show_briefing(9)
	await shot("briefing")
	game.tab = "UNITS"; game.page = 0; game.selected_role = 1
	game.show_armory()
	await shot("army-units")
	game.page = 1; game.selected_role = 9
	game.show_armory()
	await shot("army-units-2-locked")
	game.tab = "HEROES"; game.page = 0
	game.show_armory()
	await shot("army-heroes")
	game.tab = "FORTRESS"
	game.show_armory()
	await shot("army-fortress")
	game.tab = "SKILLS"
	game.show_armory()
	await shot("army-skills")
	game.tab = "EQUIPMENT"
	game.show_armory()
	await shot("army-equipment")
	game.show_modes()
	await shot("modes")
	game.show_special()
	await shot("special")
	game.close_modal()
	game.profile.data.hero = 3
	game.show_hero_trial()
	await shot("trial")
	game.show_records()
	await shot("records")
	game.show_settings()
	await shot("settings")
	game.show_help()
	await shot("help")
	game.close_modal()
	game.toast("Not enough gold. Win battles to earn more.")
	game.show_armory()
	await shot("toast")
	# Chronicle unit entry with its tier picker, the Evolve reveal at its swap and at rest, and the reveal under Reduced effects
	d.ranks[11] = 3
	game.profile.chronicle_discover("unit:11", false)
	game.show_chronicle("UNITS", "unit:11")
	await shot("chronicle-unit-tiers")
	d.gold = 5000
	d.ranks[2] = 1
	game.tab = "UNITS"; game.page = 0; game.selected_role = 2
	game.show_armory()
	await shot("army-units-evolve-preview", 0.2)
	game.army.evolve(2)
	await shot("evolve-reveal-flash", 0.95)
	await shot("evolve-reveal-rest", 1.2)
	game.close_modal()
	d.settings.low_fx = true
	d.ranks[2] = 2
	game.show_armory()
	game.army.evolve(2)
	await shot("evolve-reveal-reduced", 0.4)
	d.settings.low_fx = false
	quit()
