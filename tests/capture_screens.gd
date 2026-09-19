extends SceneTree
var game

func _initialize(): call_deferred("run")

func capture(name_value: String):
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
	game.start_battle("Hero", 1)
	await capture("hero-mode")
	game.queue_free()
	await process_frame
	await create_timer(0.2).timeout
	quit()
