extends SceneTree
## Battle speed suite: 1x / 2x / 3x run more fixed steps per frame, never a bigger step, so the same seed and the same inputs
## give identical battles; telegraphs hold the speed at 1x; the Ink Trial never speeds up; the choice is saved.
##   godot --headless --path . --script tests/speed.gd
const Content = preload("res://scripts/content.gd")
const Profile = preload("res://scripts/profile.gd")
const Battle = preload("res://scripts/battle.gd")
const Bot = preload("res://tests/campaign_bot.gd")
var game
var checks = 0
var failures = 0

func _initialize(): call_deferred("run")

func check(ok: bool, message: String):
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + message)

func fingerprint(b) -> String:
	var xs = 0.0
	var hp = 0.0
	for u in b.units:
		xs += u.x * (1 + u.team)
		hp += u.hp
	return "t=%.4f kills=%d keep=%.3f mana=%.3f enemy=%.3f units=%d x=%.3f hp=%.3f wave=%d ended=%s won=%s" % [b.time, b.kills, b.castle_hp, b.mana, b.enemy_hp if not is_inf(b.enemy_hp) else -1.0, b.units.size(), xs, hp, b.wave, b.ended, b.won]

func play(mode: String, stage: int, seed_value: int, speed: int, seconds: float, delta: float = 1.0 / 30.0) -> String:
	## Drives the real frame loop (main.gd _process) at a given speed, with the scripted player acting on whole seconds.
	game.profile.data = game.profile.defaults()
	game.profile.data.tutorial_seen = true
	game.profile.data.battle_speed = speed
	game.profile.data.upgrades.income = 3
	game.start_battle(mode, stage)
	game.battle = Battle.new(game.profile, mode, stage, seed_value)
	game.art.battle = game.battle
	game.paused = false
	game.auto_slow = false
	game.accumulator = 0.0
	game.battle.deploy_hero()
	var frames = 0
	while game.battle.time < seconds - 0.001 and not game.battle.ended and frames < 20000:
		var tick = int(round(game.battle.time * 30.0))
		if tick % 30 == 0 and absf(game.battle.time * 30.0 - tick) < 0.001:
			Bot.decide(game.battle, game.profile, {"boost": 2, "every": 30})
		game._process(delta)
		frames += 1
	return fingerprint(game.battle)

func run():
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.profile.path = "user://speed_suite.json"
	for spec in [["Campaign", 9], ["Quick", 4], ["Hell", 3], ["Special", 2], ["Campaign", 12]]:
		var a = play(spec[0], spec[1], 123, 1, 60.0)
		var b = play(spec[0], spec[1], 123, 2, 60.0)
		var c = play(spec[0], spec[1], 123, 3, 60.0)
		check(a == b, "%s %d: 2x equals 1x\n  1x %s\n  2x %s" % [spec[0], spec[1], a, b])
		check(a == c, "%s %d: 3x equals 1x\n  1x %s\n  3x %s" % [spec[0], spec[1], a, c])
		check(not a.contains("units=0 "), "%s %d: something happened" % [spec[0], spec[1]])
	# the step is never scaled: 2x at 60 fps runs two 1/30 s steps per 1/30 s of real time
	play("Campaign", 9, 1, 1, 0.1)
	game.battle_speed = 2
	game.profile.data.battle_speed = 2
	var t0 = game.battle.time
	for i in 60: game._process(1.0 / 60.0)
	check(absf((game.battle.time - t0) - 2.0) < 0.05, "One real second at 2x is two simulated seconds (%.3f)" % (game.battle.time - t0))
	check(game.art.time_scale == 2.0, "Animation and effect clocks run at the simulation pace (time_scale %.1f)" % game.art.time_scale)
	game.battle_speed = 3
	t0 = game.battle.time
	for i in 60: game._process(1.0 / 60.0)
	check(absf((game.battle.time - t0) - 3.0) < 0.05 and game.art.time_scale == 3.0, "...and at 3x it is three")
	# a very slow frame never builds a backlog (at most MAX_STEPS_PER_FRAME steps)
	t0 = game.battle.time
	game._process(5.0)
	check(game.battle.time - t0 <= (game.MAX_STEPS_PER_FRAME + 0.5) / 30.0, "A hitch is capped at %d steps (%.3f s)" % [game.MAX_STEPS_PER_FRAME, game.battle.time - t0])
	# telegraphs hold the speed at 1x
	game.auto_slow = true
	game.start_battle("Campaign", 12)
	game.paused = false
	game.battle_speed = 3
	game.battle.time = 25.0
	game.battle.update(0.05)
	var boss = game.battle.boss_unit()
	check(not boss.is_empty(), "The Thorn Matron is on the field")
	game.battle.boss_set_state(boss, "grow")
	check(not game.battle.telegraph_active() and game.effective_speed() == 3, "No telegraph: 3x runs at 3x")
	game.battle.boss_set_state(boss, "mark")
	check(game.battle.telegraph_active() and game.effective_speed() == 1 and game.speed_forced, "A marked boss strike holds the speed at 1x")
	var t1 = game.battle.time
	for i in 30: game._process(1.0 / 60.0)
	check(absf((game.battle.time - t1) - 0.5) < 0.05, "During the telegraph half a real second is half a simulated second (%.3f)" % (game.battle.time - t1))
	game.refresh_battle_ui()
	check(game.speed_button.text.begins_with("Slowed"), "The HUD says the speed was slowed: " + game.speed_button.text)
	game.battle.boss_set_state(boss, "bloom")
	check(game.effective_speed() == 3, "When the strike has landed, speed returns")
	game.battle.next_raid = game.battle.time + 3.0
	check(game.battle.telegraph_active(), "A saboteur raid warning is a telegraph")
	game.battle.next_raid = 1.0e9
	game.start_battle("Campaign", 19)
	game.battle.time = game.battle.stage_data.blizzard.first + 1.0
	game.battle.update(0.001)
	check(game.battle.storm_state() == 1 and game.battle.telegraph_active(), "A blizzard warning is a telegraph")
	var gk = Battle.new(game.profile, "Campaign", 6, 1)
	gk.spawn_gatekeeper()
	gk.gatekeeper().phase = "windup"
	check(gk.telegraph_active(), "The Gatekeeper slam wind-up is a telegraph")
	# the Ink Trial never speeds up
	game.profile.data.battle_speed = 3
	game.start_battle("Hero", 1)
	game.paused = false
	game.battle_speed = 3
	check(game.effective_speed() == 1 and game.speed_button == null, "The Ink Trial runs at 1x and has no speed control")
	# the control cycles 1 -> 2 -> 3 -> 1 and is remembered across battles and saves
	game.profile.data.battle_speed = 1
	game.start_battle("Campaign", 1)
	game.paused = false
	check(game.speed_button != null and game.speed_button.size.x >= 120 and game.speed_button.size.y >= 56, "The battle HUD has a thumb-sized speed button")
	var seq: Array = []
	for i in 4:
		game.speed_button.pressed.emit()
		await process_frame
		await process_frame
		seq.append(game.battle_speed)
	check(seq == [2, 3, 1, 2], "The speed button cycles 1x, 2x, 3x (%s)" % str(seq))
	check(game.profile.data.battle_speed == 2, "The choice is stored in the profile")
	game.start_battle("Quick", 3)
	check(game.battle_speed == 2, "The speed is remembered in the next battle")
	game.profile.save()
	var q = Profile.new("user://speed_suite.json")
	check(q.data.battle_speed == 2 and q.valid(q.data), "The speed survives a save and reload")
	var bad = q.data.duplicate(true)
	bad.battle_speed = 7
	check(not q.valid(bad), "An out-of-range speed is rejected")
	game.queue_free()
	await process_frame
	await create_timer(0.2).timeout
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists("user://speed_suite.json" + suffix): DirAccess.remove_absolute("user://speed_suite.json" + suffix)
	print("SPEED: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
