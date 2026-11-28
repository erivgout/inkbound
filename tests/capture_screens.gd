extends SceneTree
var game

func _initialize(): call_deferred("run")

func capture(name_value: String):
	# modal slide-ins, rise-ins and result reveals take about a second: let them finish (a paused or non-battle screen does not advance the simulation); drop stray toasts
	if game.screen != "battle" or game.paused:
		if game.toast_box != null: game.toast_box.hide()
		await create_timer(1.3).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://builds/" + name_value + ".png")

func run():
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	game = load("res://scenes/main.tscn").instantiate()
	game.profile.path = "user://capture_profile.json"
	game.profile.data = game.profile.defaults()
	game.profile.data.tutorial_seen = true
	game.profile.data["hero_tutorial_seen"] = true
	root.add_child(game)
	await capture("home")
	game.show_campaign()
	await capture("campaign")
	game.show_armory()
	await capture("armory")
	game.tab = "HEROES"
	game.show_armory()
	await capture("heroes")
	game.start_battle("Quick", 1)
	for i in 4:
		game.battle.add_unit(game.Content.unit(i), 0, 370 + i * 92)
		game.battle.add_unit(game.Content.unit(i), 1, 910 + i * 58)
	game.battle.deploy_hero()
	game.battle.hero_unit().x = 650
	await capture("battle")
	game.start_battle("Campaign", 6)
	game.paused = true
	game.battle.time = 28
	game.battle.spawn_gatekeeper()
	var boss = game.battle.gatekeeper()
	boss.x = 1030
	boss.phase = "windup"
	boss.attacking = true
	boss.phase_time = 1.4
	boss.slam_x = 960
	game.battle.deploy_hero()
	game.battle.hero_unit().x = 845
	for i in 4:
		game.battle.add_unit(game.Content.unit(i, 1), 0, 615 + i * 63)
	game.battle.summon(0)
	game.battle.mana = 35
	game.battle.add_unit(game.Content.unit(2), 1, 1150)
	game.refresh_battle_ui()
	game.art.low_fx = true
	await capture("gatekeeper")
	boss.phase = "shield"
	boss.attacking = false
	game.refresh_battle_ui()
	await capture("gatekeeper-shield")
	game.show_campaign()
	game.show_briefing(6)
	await capture("chapter-briefing")
	game.start_battle("Campaign", 1)
	game.guide_step = 0
	game.guide_baseline = game.battle.actions.duplicate()
	game.refresh_battle_ui()
	await capture("guided-battle")
	game.start_battle("Hero", 1)
	await capture("hero-mode")
	game.queue_free()
	await process_frame
	await create_timer(0.2).timeout
	quit()
