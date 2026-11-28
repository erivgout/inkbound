extends SceneTree
## Renders the campaign content for visual inspection (NOT headless): the full map, one briefing per region, a mid-battle
## scene per region mechanic, every boss in every state (sheets + live telegraph shots), and sheets of every new foe.
## Writes PNGs to builds/ (campaign-*.png, brief-*.png, region-*.png, boss-*.png, foes-*.png, telegraph-*.png).
## Run:  godot --path . --script tests/capture_campaign.gd [-- only=map|briefs|regions|bosses|foes|telegraphs]
const Content = preload("res://scripts/content.gd")
var game
var only = ""

func _initialize(): call_deferred("run")

func capture(name_value: String):
	# modal slide-ins, rise-ins and result reveals take about a second: let them finish (a paused or non-battle screen does not advance the simulation); drop stray toasts
	if game.screen != "battle" or game.paused:
		if game.toast_box != null: game.toast_box.hide()
		await create_timer(1.3).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://builds/" + name_value + ".png")

func want(group: String) -> bool:
	return only == "" or only == group

func run():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="): only = a.substr(5)
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	game = load("res://scenes/main.tscn").instantiate()
	game.profile.path = "user://capture_campaign_profile.json"
	game.profile.data = game.profile.defaults()
	game.profile.data.tutorial_seen = true
	game.profile.data["hero_tutorial_seen"] = true
	root.add_child(game)
	await process_frame
	if want("map"):
		game.show_campaign()
		await capture("campaign-new")
		game.profile.data.unlocked_stage = Content.stage_count()
		for i in range(1, Content.stage_count() + 1):
			game.profile.data.stars[str(i)] = 1 + (i % 3)
		game.show_campaign()
		await capture("campaign-all")
		game.profile.data.unlocked_stage = 21
		game.profile.data.stars = {}
		for i in range(1, 21):
			game.profile.data.stars[str(i)] = 1 + (i % 3)
		game.show_campaign()
		await capture("campaign-mid")
	if want("briefs"):
		for id in [7, 9, 12, 14, 20, 24, 26, 33, 34, 38, 42, 6]:
			game.profile.data.unlocked_stage = Content.stage_count()
			game.show_campaign()
			game.show_briefing(id)
			await capture("brief-%02d" % id)
	if want("regions"):
		await regions()
	if want("bosses"):
		await boss_sheets()
	if want("foes"):
		await foe_sheets()
	if want("strikes"):
		await strikes()
	if want("telegraphs"):
		await telegraphs()
	game.queue_free()
	await process_frame
	quit()

# ---- battle scene helpers -----------------------------------------------------------------------------------------
func scene(stage: int, t: float, cam: float = 0.0, low: bool = false):
	game.profile.data.tutorial_seen = true
	game.start_battle("Campaign", stage)
	game.paused = true
	game.battle.time = t
	game.battle.mana = 120.0
	game.camera_x = cam
	game.art.camera_x = cam
	game.art.low_fx = low
	game.battle.update(0.0001)
	return game.battle

func friend(role: int, x: float, rank: int = 1):
	return game.battle.add_unit(game.Content.unit(role, rank), 0, x)

func foe_at(token, x: float):
	var spec = game.Content.foe(token) if token is String else game.Content.unit(int(token), 1)
	return game.battle.add_unit(spec, 1, x)

func shoot(name_value: String):
	game.refresh_battle_ui()
	game.art.manual_time = true
	game.art.rt = game.battle.time + 1.0
	await capture(name_value)
	game.art.manual_time = false

func regions():
	# Bramble: briars with a column bogged down inside them
	var b = scene(8, 20.0, 560.0)
	for i in 3: friend([0, 1, 3][i], 760 + i * 70)
	friend(2, 700)
	foe_at("thornback", 1050)
	foe_at(0, 1120)
	foe_at("lobber", 1380)
	foe_at(1, 1250)
	await shoot("region-2-bramble")
	# Ashen March: vent warning, then eruption (stage 14 vents at x=850 / 1350, phases 3 / 10)
	b = scene(14, 8.0, 500.0)
	for i in 3: friend([0, 1, 3][i], 700 + i * 70)
	foe_at("cinderling", 1000)
	foe_at("slag", 1300)
	foe_at(1, 1180)
	await shoot("region-3-ash-warning")
	b = scene(14, 9.6, 500.0)
	for i in 3: friend([0, 1, 3][i], 760 + i * 60)
	foe_at("cinderling", 1000)
	foe_at("slag", 1300)
	await shoot("region-3-ash-burning")
	# Frostfold: warning frame, then the storm
	b = scene(21, 21.5, 400.0)
	for i in 3: friend([0, 1, 3][i], 600 + i * 70)
	foe_at("rimecaller", 1000)
	foe_at("glacier", 900)
	await shoot("region-4-frost-warning")
	b = scene(21, 25.0, 400.0)
	for i in 3: friend([0, 1, 3][i], 600 + i * 70)
	foe_at("rimecaller", 1000)
	foe_at("glacier", 900)
	b.units[-1].cast_x = b.units[-3].x
	await shoot("region-4-frost-storm")
	game.art.low_fx = true
	await shoot("region-4-frost-storm-lowfx")
	# Hollow Citadel: ward pylon ring
	b = scene(26, 30.0, 900.0)
	for i in 3: friend([0, 1, 3][i], 1150 + i * 70)
	foe_at("pylon", 1350)
	foe_at("hollowknight", 1450)
	foe_at(2, 1520)
	await shoot("region-5-hollow")
	# Drowned Archive: tide band and siphon beam
	b = scene(33, 14.0, 700.0)
	for i in 3: friend([0, 1, 3][i], 900 + i * 70)
	foe_at("inkling", 1250)
	foe_at("inkling", 1290)
	foe_at("inkling", 1330)
	foe_at(2, 1500)
	await shoot("region-6-archive-flood")
	b = scene(33, 5.0, 700.0)
	for i in 3: friend([0, 1, 3][i], 900 + i * 70)
	foe_at("inkling", 1250)
	foe_at("inkling", 1290)
	await shoot("region-6-archive-ebb")
	# Cinder Throne: rift gate feeding units mid-field
	b = scene(37, 40.0, 900.0)
	for i in 3: friend([0, 1, 3][i], 1150 + i * 70)
	foe_at("warbringer", 1500)
	foe_at("hollowknight", 1580)
	await shoot("region-7-throne")
	# escort
	b = scene(20, 30.0, 700.0)
	for i in 3: friend([0, 1, 3][i], 1050 + i * 70)
	foe_at(1, 1500)
	await shoot("region-4-escort")

func boss_state(sheet: Array, kind: String, label_i: int, phase: String, f: float, since: float, bs: String, bp: int):
	pass

func boss_sheets():
	var sets = {
		"thornmatron": [["shield", 0.4, 9.0, "grow", 0], ["windup", 0.3, 9.0, "mark", 0], ["windup", 0.95, 9.0, "mark", 0], ["exposed", 0.15, 0.4, "bloom", 0], ["exposed", 0.6, 3.0, "bloom", 0], ["shield", 0.4, 9.0, "grow_fast", 1]],
		"pyremarshal": [["shield", 0.4, 9.0, "stoke", 0], ["windup", 0.3, 9.0, "flame", 0], ["windup", 0.9, 9.0, "flame", 0], ["exposed", 0.15, 0.4, "vent", 0], ["exposed", 0.6, 3.0, "vent", 0], ["windup", 0.6, 9.0, "flame_far", 1]],
		"rimesovereign": [["shield", 0.4, 9.0, "advance", 0], ["crystal", 0.4, 9.0, "channel", 0], ["windup", 0.3, 9.0, "nova", 0], ["windup", 0.95, 9.0, "nova", 0], ["exposed", 0.15, 0.4, "shatter", 0], ["exposed", 0.6, 3.0, "shatter", 0]],
		"hollowregent": [["shield", 0.4, 9.0, "stalk", 0], ["windup", 0.3, 9.0, "blink", 0], ["windup", 0.9, 9.0, "blink", 0], ["windup", 0.5, 9.0, "ward", 1], ["exposed", 0.15, 0.4, "hollow", 0], ["exposed", 0.6, 3.0, "hollow", 0]],
		"inkmaw": [["shield", 0.4, 9.0, "surface", 0], ["dive", 0.2, 9.0, "dive", 0], ["dive", 0.95, 9.0, "dive", 0], ["exposed", 0.05, 0.1, "gasp", 0], ["exposed", 0.2, 0.6, "gasp", 0], ["exposed", 0.7, 3.5, "gasp", 1]],
		"cinderwarlord": [["shield", 0.4, 9.0, "march", 0], ["windup", 0.8, 9.0, "horn", 0], ["windup", 0.8, 9.0, "slam", 0], ["windup", 0.8, 9.0, "flame", 1], ["windup", 0.8, 9.0, "gates", 1], ["exposed", 0.5, 3.0, "exposed_short", 2]],
	}
	game.clear_screen("sheet")
	for key in sets:
		var def = Content.boss(key)
		var arr = []
		var n = sets[key].size()
		for i in n:
			var st = sets[key][i]
			var col = i % 3
			var row = i / 3
			arr.append({"pos": Vector2(230 + col * 410, 345 + row * 335), "kind": def.kind, "boss_kind": def.boss_kind, "boss": true, "scale": 1.85, "team": 1, "shadow": true, "pose": {"phase": st[0], "phase_f": st[1], "since_slam": st[2], "bs": st[3], "bp": st[4], "mv": 0.0, "slam_dx": 70.0, "tm": 3.0 + i}})
		game.art.screen = "portraits"
		game.art.portraits = arr
		game.art.manual_time = true
		game.art.low_fx = false
		await capture("boss-" + key)
		game.art.manual_time = false

func foe_sheets():
	game.clear_screen("sheet")
	var kinds = []
	for key in game.Content.Campaign.FOES:
		kinds.append(key)
	var per = 8
	for page in (kinds.size() + per - 1) / per:
		var arr = []
		for i in per:
			var idx = page * per + i
			if idx >= kinds.size(): break
			var key = kinds[idx]
			var f = game.Content.Campaign.FOES[key]
			var col = i % 4
			var row = i / 4
			var s = 1.7 if not f.get("structure", false) else 1.25
			arr.append({"pos": Vector2(190 + col * 300, 300 + row * 300), "kind": f.kind, "team": 0 if key == "wagon" else 1, "scale": s, "shadow": true, "pose": {"mv": 0.0}})
		game.art.screen = "portraits"
		game.art.portraits = arr
		await capture("foes-%d" % (page + 1))

func telegraphs():
	# Live boss fights: marked zones, HUD hint, state icon (also with reduced effects)
	var plan = [
		["thornmatron", 12, "mark", 1.0, 1],
		["pyremarshal", 18, "flame", 0.8, 1],
		["rimesovereign", 24, "nova", 1.0, 1],
		["rimesovereign", 24, "channel", 0.4, 1],
		["hollowregent", 30, "blink", 1.0, 1],
		["inkmaw", 36, "dive", 0.4, 1],
		["inkmaw", 36, "gasp", 1.0, 0],
		["cinderwarlord", 42, "slam", 1.0, 0],
		["cinderwarlord", 42, "horn", 0.8, 1],
	]
	for p in plan:
		var key = p[0]
		var b = scene(p[1], 30.0, 560.0, p[4] == 1)
		for i in 4: friend([0, 1, 3, 2][i], 700 + i * 70, 2)
		friend(4, 640, 2)
		b.deploy_hero()
		b.hero_unit().x = 880
		b.spawn_boss()
		var boss = b.boss_unit()
		boss.x = 1180
		b.boss_set_state(boss, p[2])
		boss.bt = boss.bt_max * (1.0 - p[3])
		b.flush_pending()
		b.update(0.0001)
		await shoot("telegraph-%s-%s%s" % [key, p[2], "-lowfx" if p[4] == 1 else ""])

func strikes():
	# the moment each boss strike lands (effects are decorative and are skipped under reduced effects)
	for p in [["thornmatron", 12, "mark"], ["pyremarshal", 18, "flame"], ["rimesovereign", 24, "nova"], ["hollowregent", 30, "blink"], ["inkmaw", 36, "dive"], ["cinderwarlord", 42, "slam"]]:
		var b = scene(p[1], 30.0, 560.0, false)
		for i in 4: friend([0, 1, 3, 2][i], 700 + i * 70, 2)
		b.deploy_hero()
		b.hero_unit().x = 880
		b.spawn_boss()
		var boss = b.boss_unit()
		boss.x = 1180
		force(boss, p[2])
		b.boss_end_state(boss)
		b.flush_pending()
		b.update(0.25)
		await shoot("strike-%s-%s" % [p[0], p[2]])

func force(boss, sid: String):
	var cycle = game.Content.Campaign.BOSSES[boss.bkey].phases[boss.bphase_i].cycle
	if sid in cycle: boss.bi = cycle.find(sid)
	game.battle.boss_set_state(boss, sid)
