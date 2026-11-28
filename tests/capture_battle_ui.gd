extends SceneTree
## Captures the in-battle interface into builds/ui-after/ (run NOT headless):
##   godot --path . --script tests/capture_battle_ui.gd [-- only=a,b]
const Bot = preload("res://tests/hero_bot.gd")
var game
var bot
var only: Array = []

func _initialize(): call_deferred("run")

func shot(name_value: String, wait: float = 0.9):
	if not only.is_empty() and name_value not in only: return
	if game.screen == "battle":
		game.refresh_battle_ui()
		# a paused battle never runs main._process, so the art would keep the previous camera: put it where the player would have it
		game.art.camera_x = game.camera_x
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://builds/ui-after/" + name_value + ".png")

func fight_hero(hero: int, tier: int, seed_value: int):
	game.profile.data.hero = hero
	game.start_battle("Hero", tier)
	game.paused = true
	game.battle.rng.seed = seed_value
	bot = Bot.new(game.battle, seed_value, 1.0)
	return game.battle.hero_game

func until(cond: Callable, max_ticks: int = 6000):
	for i in max_ticks:
		if game.battle.ended or cond.call(): return
		bot.step()
		game.battle.update(1.0 / 30)

func run():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="): only = a.substr(5).split(",")
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	game = load("res://scenes/main.tscn").instantiate()
	game.profile.path = "user://capture_battle_profile.json"
	game.profile.data = game.profile.defaults()
	game.profile.data.tutorial_seen = true
	game.profile.data["hero_tutorial_seen"] = true
	root.add_child(game)
	await process_frame
	var d = game.profile.data
	d.gold = 900
	d.unlocked_stage = 20
	d.skills = [0, 1, 2]
	d.skill_levels[0] = 1
	d.skill_levels[1] = 1
	d.skill_levels[2] = 1
	d.deck = [0, 1, 2, 3, 4, 6]
	# --- lane: idle
	game.start_battle("Quick", 1)
	game.paused = true
	await shot("hud-idle")
	# --- lane: busy, cooldowns and blockers
	game.start_battle("Quick", 1)
	game.paused = true
	var b = game.battle
	for i in 5:
		b.add_unit(game.Content.unit(i % 4), 0, 330 + i * 80)
		b.add_unit(game.Content.unit(i % 4), 1, 880 + i * 52)
	b.deploy_hero()
	b.hero_unit().x = 640
	b.mana = 75
	b.summon(1)
	b.cast(0, 900)
	b.ballista(900)
	b.update(0.2)
	game.aim_x = 900
	await shot("hud-busy")
	# army full
	for i in 42: b.add_unit(game.Content.unit(0), 0, 500)
	b.mana = b.mana_max
	await shot("hud-army-full")
	# --- speed 2x and forced slow
	game.start_battle("Campaign", 6)
	game.paused = true
	game.battle_speed = 2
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
	for i in 4: game.battle.add_unit(game.Content.unit(i, 1), 0, 615 + i * 63)
	game.effective_speed()
	game.refresh_battle_ui()
	await shot("hud-boss-telegraph")
	game.battle_speed = 3
	game.effective_speed()
	game.refresh_battle_ui()
	await shot("hud-speed-slowed")
	game.speed_forced = false
	game.battle_speed = 2
	boss.phase = "shield"
	boss.attacking = false
	game.refresh_battle_ui()
	await shot("hud-speed-2x")
	# --- hazard warning: blizzard region
	game.start_battle("Campaign", 19)
	game.paused = true
	game.battle.time = game.battle.stage_data.blizzard.first + 1.0
	game.battle.update(0.001)
	await shot("hud-hazard")
	# --- guided battle and tutorial
	d.tutorial_seen = false
	game.start_battle("Campaign", 1)
	await shot("tutorial")
	game.profile.data.tutorial_seen = true
	game.close_modal()
	game.paused = true
	game.guide_step = 0
	game.guide_baseline = game.battle.actions.duplicate()
	game.refresh_battle_ui()
	await shot("hud-guided")
	# --- pause
	game.pause_battle()
	await shot("pause")
	game.close_modal()
	# --- toast in battle
	game.toast("Need more ink, or this unit is still preparing.")
	await shot("hud-toast")
	# --- results
	game.start_battle("Campaign", 6)
	game.battle.kills = 31
	game.battle.time = 214
	game.battle.finish(true)
	game.paused = false
	game.show_result()
	await shot("result-win")
	game.start_battle("Campaign", 6)
	game.battle.finish(false)
	game.show_result()
	await shot("result-defeat")
	game.start_battle("Hell", 1)
	game.battle.wave = 9
	game.battle.finish(false)
	game.show_result()
	await shot("result-hell")
	# --- Ink Trial
	var g = fight_hero(3, 4, 21)
	until(func(): return g.round_no >= 2 and g.phase == "fight" and g.foe_count() > 2, 6000)
	game.paused = true
	g.ink = 100.0
	await shot("trial-fight")
	g.hint = "Red zone: tap Dodge just before it lands!"
	await shot("trial-hint")
	var g2 = fight_hero(0, 4, 77)
	g2.round_no = 5
	g2._begin_round(5)
	for i in 400:
		g2.hero.hp = g2.max_hp
		bot.step()
		game.battle.update(1.0 / 30)
	await shot("trial-duel")
	var g3 = fight_hero(2, 1, 9)
	until(func(): return g3.draft_open, 6000)
	game.show_draft()
	await shot("trial-draft")
	game.close_modal()
	game.paused = false
	var g4 = fight_hero(0, 1, 100)
	until(func(): return game.battle.ended, 30 * 600)
	game.paused = false
	game.show_result()
	await shot("trial-result-win")
	var g5 = fight_hero(4, 2, 3)
	until(func(): return g5.round_no >= 3 and g5.phase == "fight" and g5.foe_count() > 2, 6000)
	g5.hero.hp = 1.0
	g5.hurt_hero(500.0, g5.hero.x, {})
	game.battle.update(1.0 / 30)
	game.show_result()
	await shot("trial-result-loss")
	d["hero_tutorial_seen"] = false
	game.start_battle("Hero", 1)
	await shot("trial-tutorial")
	game.queue_free()
	await process_frame
	await create_timer(0.2).timeout
	quit()
