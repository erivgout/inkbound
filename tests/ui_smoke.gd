extends SceneTree
var game
var failures = 0

func _initialize(): call_deferred("run")

func check(ok: bool, message: String):
	if not ok:
		failures += 1
		push_error(message)

func run():
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	# Isolate all test mutations from the player's real profile.
	game.profile.path = "user://ui_smoke.json"
	game.profile.data = game.profile.defaults()
	game.profile.data.tutorial_seen = true
	game.show_campaign()
	await process_frame
	game.show_briefing(1)
	await process_frame
	game.close_modal()
	for tab in ["UNITS", "HEROES", "FORTRESS", "SKILLS", "EQUIPMENT"]:
		game.tab = tab
		for page in (4 if tab == "SKILLS" else (3 if tab == "EQUIPMENT" else (2 if tab == "UNITS" else 1))):
			game.page = page
			game.show_armory()
			await process_frame
	game.show_modes()
	await process_frame
	game.show_special()
	await process_frame
	game.close_modal()
	game.show_records()
	await process_frame
	game.show_settings()
	await process_frame
	game.close_modal()
	game.show_help()
	await process_frame
	game.close_modal()
	for mode in ["Campaign", "Quick", "Hell", "Special", "Hero"]:
		game.start_battle(mode, 1)
		await process_frame
		game.refresh_battle_ui()
		if mode == "Hero":
			var right = InputEventScreenTouch.new()
			right.index = 1
			right.position = Vector2(190, 650)
			right.pressed = true
			Input.parse_input_event(right)
			var attack = InputEventScreenTouch.new()
			attack.index = 2
			attack.position = Vector2(1110, 650)
			attack.pressed = true
			Input.parse_input_event(attack)
			await process_frame
			check(game.move_pointers.get(1) == "right" and game.move_pointers.get(2) == "attack", "Simultaneous move and attack touches")
			check(not game.move_pointers.has(-1), "Emulated mouse does not duplicate a finger")
			right.pressed = false
			attack.pressed = false
			Input.parse_input_event(right)
			Input.parse_input_event(attack)
			await process_frame
			check(not game.move_pointers.has(1) and not game.move_pointers.has(2), "Touch release clears held controls")
		game.pause_battle()
		var old_time = game.battle.time
		game._process(1.0)
		check(game.battle.time == old_time, "Pause freezes simulation")
		game.resume_battle()
		game.battle.finish(true)
		game.show_result()
		await process_frame
	game.show_home()
	await process_frame
	game.queue_free()
	await process_frame
	# Let the audio mixer release voices before shutting down the headless driver.
	await create_timer(0.2).timeout
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists("user://ui_smoke.json" + suffix): DirAccess.remove_absolute("user://ui_smoke.json" + suffix)
	print("UI SMOKE: all screens, all armory pages, five modes; %d failures" % failures)
	quit(1 if failures else 0)
