extends SceneTree
var game
var failures = 0

func _initialize(): call_deferred("run")

func check(ok: bool, message: String):
	if not ok:
		failures += 1
		push_error(message)

func press_button(title: String):
	for node in game.ui.find_children("*", "Button", true, false):
		if node.text == title:
			node.pressed.emit()
			# UI actions are deliberately deferred until input dispatch completes.
			await process_frame
			await process_frame
			return
	check(false, "Missing button: " + title)

func press_named(node_name: String):
	var node = game.overlay.find_child(node_name, true, false) if is_instance_valid(game.overlay) else game.ui.find_child(node_name, true, false)
	if node == null:
		check(false, "Missing node: " + node_name)
		return
	node.pressed.emit()
	await process_frame
	await process_frame

func battle_hud_checks(mode: String):
	## Legibility and layout of the in-battle interface: readable text, thumb-sized controls, nothing overlapping, the middle band clear.
	for n in game.ui.find_children("*", "Label", true, false):
		if n.text == "" or not n.is_visible_in_tree(): continue
		check(n.get_theme_font_size("font_size") >= 16, "%s HUD: text '%s' is at least 16 px (%d)" % [mode, n.text.left(14), n.get_theme_font_size("font_size")])
		if n.autowrap_mode == TextServer.AUTOWRAP_OFF and not n.clip_text:
			check(n.get_minimum_size().x <= n.size.x + 2.0, "%s HUD: label '%s' fits its box" % [mode, n.text.left(14)])
	var rects: Dictionary = {}
	if mode == "Hero":
		for k in ["skill", "dodge", "attack", "move_left", "move_right"]:
			rects[k] = Rect2(game.hud[k].global_position, game.hud[k].size)
			check(rects[k].size.y >= 96.0, "Hero control %s is at least 96 px tall" % k)
	else:
		for role in game.unit_buttons: rects["card%d" % role] = Rect2(game.unit_buttons[role].global_position, game.unit_buttons[role].size)
		for id in game.skill_buttons: rects["skill%d" % id] = Rect2(game.skill_buttons[id].global_position, game.skill_buttons[id].size)
		for k in ["hero", "ability", "ballista", "boost", "mana", "population"]:
			var node = game.battle_labels[k]
			rects[k] = Rect2(node.global_position, node.size)
		for role in game.unit_buttons: check(rects["card%d" % role].size.y >= 96.0, "Troop card %d is at least 96 px tall" % role)
		for k in ["hero", "ability", "ballista"]: check(rects[k].size.y >= 96.0, "Primary control %s is at least 96 px tall" % k)
		for k in ["boost"] + rects.keys().filter(func(x): return x.begins_with("skill")): check(rects[k].size.y >= 56.0, "Control %s is at least 56 px tall" % k)
		check(game.speed_button.size.y >= 56.0 and game.speed_button.global_position.x + game.speed_button.size.x <= 1244.0, "Speed button is thumb-sized and clear of the right margin")
	for a in rects:
		check(rects[a].position.x >= 24.0 and rects[a].end.x <= 1256.0 and rects[a].end.y <= 720.0 and rects[a].position.y >= 540.0, "%s HUD: %s sits in the bottom control band inside the side margins" % [mode, a])
		for b in rects:
			if a < b: check(not rects[a].intersects(rects[b]), "%s HUD: %s and %s do not overlap" % [mode, a, b])

func menu_sweep(name_value: String, buttons: bool = true):
	var bold = game.T.font("bold")
	for n in game.ui.find_children("*", "Label", true, false):
		if n.text == "" or not n.is_visible_in_tree(): continue
		var fs = n.get_theme_font_size("font_size")
		check(fs >= 13, "%s: text is at least 13 px (%s, %d)" % [name_value, n.text.left(16), fs])
		var gr = n.get_global_rect()
		check(gr.position.x >= -1.0 and gr.end.x <= 1281.0, "%s: label stays on the canvas (%s)" % [name_value, n.text.left(16)])
		if n.clip_text: continue
		if n.autowrap_mode != TextServer.AUTOWRAP_OFF:
			check(n.get_line_count() * n.get_line_height() <= n.size.y + 6.0, "%s: wrapped text fits (%s)" % [name_value, n.text.left(16)])
		else:
			var w = n.get_minimum_size().x
			check(w <= n.size.x + 2.0, "%s: label fits its box (%s: %.0f of %.0f px)" % [name_value, n.text.left(16).replace("\n", " "), w, n.size.x])
	for b in game.ui.find_children("*", "Button", true, false):
		if not buttons or not b.is_visible_in_tree(): continue
		var gr2 = b.get_global_rect()
		if b.size.x < 40.0 or b.size.y < 40.0: continue
		check(gr2.end.x <= 1281.0 and gr2.end.y <= 721.0 and gr2.position.x >= 0.0, "%s: button stays on the canvas (%s)" % [name_value, b.text.left(16)])
		check(b.size.y >= 56.0 or b.text == "" and b.size.y >= 40.0, "%s: button is thumb-sized (%s, %.0f px)" % [name_value, b.text.left(16), b.size.y])
		for line in b.text.split("\n"):
			var avail = b.size.x - 18.0 - (80.0 if b.price >= 0 else 0.0) - (36.0 if b.glyph != "" else 0.0)
			check(line == "" or bold.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x <= avail, "%s: button text fits at the 13 px floor (%s)" % [name_value, line.left(18)])

## Hero kits (scripts/hero_kit.gd) on screen: the Heroes tab track, the level-up announcement, Ink Trial coaching, the extra ability's
## buttons in both HUDs, and the briefing / trial / Chronicle text. Every screen goes through the same legibility sweeps.
func kit_ui_checks():
	var Kit = load("res://scripts/hero_kit.gd")
	var d = game.profile.data
	d.gold = 1000
	d.settings.low_fx = true
	# the Heroes tab: the track of every hero at several levels, both pages, the ability sheet
	for lv in [1, 4, 7, 11, 16]:
		for h in 6:
			for i in 6: d.hero_levels[i] = lv
			d.hero_kit.seen = [1, 1, 1, 1, 1, 1]
			game.tab = "HEROES"
			game.selected_hero = h
			game.army.hero_page = "ABILITIES"
			game.show_armory()
			await process_frame
			await process_frame
			for i in 6: check(game.ui.find_child("ability_%d" % i, true, false) != null, "Heroes tab (hero %d, level %d) lists ability row %d" % [h, lv, i])
			check(game.ui.find_child("pips_%d" % h, true, false) != null, "Heroes tab shows the ability pips of hero %d" % h)
			check((game.ui.find_child("new_%d" % h, true, false) != null) == (lv >= 2), "Hero %d card carries a New mark exactly when it has unseen unlocks (level %d)" % [h, lv])
			menu_sweep("heroes:%d:%d" % [h, lv])
			check(game.profile.kit_new(h).is_empty(), "Opening the tab marks hero %d's unlocks seen" % h)
	for lv in [1, 16]:
		for h in [0, 3, 5]:
			for i in 6: d.hero_levels[i] = lv
			game.selected_hero = h
			game.army.hero_page = "STATS"
			game.show_armory()
			await process_frame
			await process_frame
			check(game.ui.find_child("stat_power", true, false) != null and game.ui.find_child("lead_hero", true, false) != null, "The Stats page keeps the stat buttons and the Lead button")
			menu_sweep("heroes-stats:%d:%d" % [h, lv])
	game.army.hero_page = "ABILITIES"
	for i in 6: d.hero_levels[i] = 7
	game.selected_hero = 1
	game.show_armory()
	await process_frame
	await press_named("ability_3")
	await process_frame
	check(is_instance_valid(game.overlay) and game.overlay.find_child("ability_close", true, false) != null, "Tapping an ability opens its sheet")
	menu_sweep("ability-sheet")
	await press_named("ability_close")
	for case in [["hero_page_stats", "STATS"], ["hero_page_abilities", "ABILITIES"]]:
		await press_named(case[0])
		check(game.army.hero_page == case[1], "The page toggle switches to %s" % case[1])
	# the level-up announcement on both result sheets
	d.hero = 0
	for i in 6: d.hero_levels[i] = 3
	d.hero_xp[0] = 290
	d.tutorial_seen = true
	game.start_battle("Campaign", 7)
	await process_frame
	game.battle.finish(true)
	game.show_result()
	await process_frame
	await process_frame
	var strip = game.overlay.find_child("level_up", true, false) if is_instance_valid(game.overlay) else null
	check(strip != null and d.hero_levels[0] == 4, "A lane win that levels the hero shows the level-up strip")
	if strip != null:
		var texts: Array = []
		for n in strip.find_children("*", "Label", true, false): texts.append(n.text)
		check(" ".join(texts).contains("level 4") and " ".join(texts).contains("Cyclone"), "...it says the new level and the ability learned (%s)" % " ".join(texts))
		for nm in ["to_armory", "next_battle"]:
			var btn = game.overlay.find_child(nm, true, false)
			check(btn != null and not Rect2(strip.global_position, strip.size).intersects(Rect2(btn.global_position, btn.size)), "...and it does not cover the %s button" % nm)
	menu_sweep("result-levelup")
	game.close_modal()
	d.hero = 2
	for i in 6: d.hero_levels[i] = 5
	d.hero_xp[2] = 480
	game.start_battle("Hero", 1)
	await process_frame
	game.battle.won = true
	game.battle.hero_game.stats.kills = 20
	game.battle.hero_game.rounds_cleared = 5
	game.battle.finish(true)
	game.show_result()
	await process_frame
	await process_frame
	var strip2 = game.overlay.find_child("level_up", true, false) if is_instance_valid(game.overlay) else null
	check(strip2 != null and d.hero_levels[2] >= 6, "An Ink Trial win that levels the hero shows the level-up strip too")
	menu_sweep("trial-result-levelup")
	game.close_modal()
	# ...and on the Boss Rush result
	d.stars["6"] = 1
	d.stars["12"] = 1
	d.hero = 0
	for i in 6: d.hero_levels[i] = 3
	d.hero_xp[0] = 280
	game.start_rush()
	await process_frame
	var rr = game.rush_run
	rr.felled = 2
	rr.outcome = "cashed"
	rr.kills = 60
	game.rush_ui.result(game.profile.rush_reward(rr.summary()))
	await process_frame
	await process_frame
	check(is_instance_valid(game.overlay) and game.overlay.find_child("level_up", true, false) != null and d.hero_levels[0] >= 4, "A Boss Rush result that levels the hero shows the level-up strip too")
	menu_sweep("rush-result-levelup")
	game.close_modal()
	# Ink Trial coaching for newly learned abilities: shown once, explains each, then play starts
	d.hero = 0
	for i in 6: d.hero_levels[i] = 16
	d.hero_kit.coached = [1, 1, 1, 1, 1, 1]
	d["hero_tutorial_seen"] = true
	game.start_battle("Hero", 1)
	await process_frame
	check(game.paused and game.overlay != null and game.overlay.find_child("coach_ok", true, false) != null, "A trial with unexplained abilities opens with coaching")
	menu_sweep("coaching")
	await press_named("coach_ok")
	check(not game.paused and d.hero_kit.coached[0] == 16, "Closing the coaching starts play and remembers it")
	game.start_battle("Hero", 1)
	await process_frame
	check(not game.paused and (game.overlay == null or not is_instance_valid(game.overlay) or game.overlay.find_child("coach_ok", true, false) == null), "...and it is not shown again")
	# the extra ability's button in the Ink Trial HUD
	for h in 6:
		for lv in [6, 7, 16]:
			d.hero = h
			for i in 6: d.hero_levels[i] = lv
			d.hero_kit.coached = [99, 99, 99, 99, 99, 99]
			game.start_battle("Hero", 1)
			await process_frame
			game.paused = false
			game.refresh_battle_ui()
			var has_tech = lv >= 7
			check(game.hud.has("tech") == has_tech, "Trial HUD (hero %d, level %d): the Technique button exists only from level 7" % [h, lv])
			check((game.hero_action_at(game.HERO_BUTTONS.tech.get_center()) == "tech") == has_tech, "...and only then takes touches")
			if has_tech:
				var tb = game.hud.tech
				var r_tech = Rect2(tb.global_position, tb.size)
				for k in ["skill", "dodge", "attack", "move_left", "move_right"]:
					check(not r_tech.intersects(Rect2(game.hud[k].global_position, game.hud[k].size)), "...the Technique button does not overlap %s" % k)
				check(tb.text == Kit.active(h).name and tb.size.y >= 96.0, "...it carries the ability's name (%s)" % tb.text)
				var kit_box = game.hud.kit_line.get_parent()
				check(kit_box.global_position.x + kit_box.size.x <= r_tech.position.x, "...and the kit readout stops before it")
				if lv == 16:
					battle_hud_checks("Hero")
					game.update_hold(7, game.HERO_BUTTONS.tech.get_center(), true)
					check(game.battle.hero_game.tech_cd > 0.0 and game.battle.hero_game.stats.techniques == 1, "...touching it uses the ability")
					game.update_hold(7, game.HERO_BUTTONS.tech.get_center(), false)
	# the extra ability on the lane HUD: the hero card becomes its button once the hero is deployed
	for h in 6:
		d.hero = h
		for i in 6: d.hero_levels[i] = 16
		game.start_battle("Campaign", 12)
		await process_frame
		game.battle.deploy_hero()
		game.battle.hl.cd2 = 0.0
		for n in 14: game.battle.add_unit(game.Content.unit(n % 4), 0, 400 + n * 40)
		for n in 6: game.battle.add_unit(game.Content.unit(0), 1, 900 + n * 40)
		game.refresh_battle_ui()
		var hb = game.battle_labels.hero
		check(hb.text == Kit.active(h).name and hb.sub == "Ready" and hb.meter >= 0.0, "Lane HUD (hero %d): the hero card is the %s button, showing health on its bar" % [h, Kit.active(h).name])
		battle_hud_checks("Campaign")
		hb.pressed.emit()
		await process_frame
		await process_frame
		check(game.battle.hl.cd2 > 0.0, "...tapping it uses the ability (hero %d)" % h)
		game.refresh_battle_ui()
		check(hb.sub != "Ready", "...and the button shows its recovery")
	d.hero = 0
	for i in 6: d.hero_levels[i] = 6
	game.start_battle("Campaign", 12)
	await process_frame
	game.battle.deploy_hero()
	game.refresh_battle_ui()
	check(game.battle_labels.hero.text == "In battle" and game.battle_labels.hero.meter < 0.0, "Below level 7 the hero card still says In battle")
	# briefing, trial menu and Chronicle show the current kit
	for lv in [1, 7, 16]:
		for i in 6: d.hero_levels[i] = lv
		d.hero = 4
		game.show_campaign()
		game.show_briefing(5)
		await process_frame
		var bh = game.overlay.find_child("briefing_hero", true, false)
		check(bh != null and bh.text.contains("%d of 5 abilities" % Kit.count(4, lv)), "The briefing says how many abilities the hero has (level %d)" % lv)
		menu_sweep("briefing-kit:%d" % lv)
		game.close_modal()
		for h in 6:
			d.hero = h
			game.hero_tier = 1
			game.show_hero_trial()
			await process_frame
			var ta = game.ui.find_child("trial_abilities", true, false)
			check(ta != null and (lv == 1 or ta.text.contains(Kit.track(h)[0].name)), "The trial menu lists the abilities learned (hero %d, level %d)" % [h, lv])
			menu_sweep("trial-kit:%d:%d" % [h, lv])
		for h in 6:
			game.profile.chronicle_discover("hero:%d" % h, false)
			game.show_chronicle("HEROES", "hero:%d" % h)
			await process_frame
			check(game.ui.find_child("kit_title", true, false) != null, "The Chronicle entry of hero %d shows the kit (level %d)" % [h, lv])
			menu_sweep("chronicle-kit:%d:%d" % [h, lv], false)  # (the Chronicle's folder tabs are 48 px tall by design; only its text is swept)
	d.settings.low_fx = false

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
	game.profile.data["hero_tutorial_seen"] = true
	game.profile.data.hero_kit.coached = [99, 99, 99, 99, 99, 99]  # coaching for new abilities is exercised in kit_ui_checks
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
	for cat in ["UNITS", "HEROES", "FOES", "STRUCTURES", "HAZARDS", "BOSSES"]:
		game.show_chronicle(cat)
		await process_frame
		check(game.screen == "chronicle", "Chronicle opens on " + cat)
	game.show_rush_menu()
	await process_frame
	check(game.screen == "rush", "Boss Rush menu opens")
	for st in [6, 12]: game.profile.data.stars[str(st)] = 1
	game.show_rush_menu()
	await process_frame
	game.start_rush()
	await process_frame
	check(game.screen == "battle" and game.battle.mode == "Rush", "A Boss Rush fight starts")
	game.refresh_battle_ui()
	game._process(0.1)
	game.battle.finish(true)
	game.show_result()
	await process_frame
	check(game.screen == "rush_rest", "The Rush rest screen opens after a won fight")
	game.rush_cash_out()
	await process_frame
	check(is_instance_valid(game.overlay), "The Rush result card opens")
	game.profile.data.stars = {}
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
		battle_hud_checks(mode)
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
	# Guidance responds to real actions and remains replayable from pause.
	game.profile.data.tutorial_seen = false
	game.start_battle("Campaign", 1)
	check(game.paused and is_instance_valid(game.overlay), "First battle opens guide")
	await press_button("Guide me")
	check(not game.paused and game.profile.data.tutorial_seen, "Guide starts play and saves its seen state")
	game.battle.summon(0)
	game.refresh_battle_ui()
	check(game.guide_step == 1, "Guidance advances after actual troop deployment")
	check("Wait" in game.troop_status_labels[0].text, "Troop cooldown is visible")
	game.battle.mana = 0
	game.refresh_battle_ui()
	check("Need" in game.troop_status_labels[2].text, "Missing ink is visible")
	game.battle.deploy_hero()
	game.battle.boost = 5
	for n in 43: game.battle.add_unit(game.Content.unit(0), 0, 500)
	game.pause_battle()
	await press_button("Replay guide")
	check(game.paused and is_instance_valid(game.overlay), "Guide can be replayed from pause")
	# Queued old modals must leave before the next button lookup.
	await process_frame
	await press_button("Guide me")
	game.refresh_battle_ui()
	check(game.guide_step == 2, "Replay skips a full army and already-deployed hero")
	check(game.troop_status_labels[0].text == "Army full", "Population blocker is visible")
	game.profile.data.hero_tutorial_seen = false
	game.start_battle("Hero", 1)
	check(game.paused and is_instance_valid(game.overlay), "Hero controls get their own introduction")
	await press_button("Start")
	check(not game.paused and game.profile.data.hero_tutorial_seen, "Hero tutorial starts play and saves its seen state")
	# Hero Ink Trial: trial screen, HUD, touch targets, dodge hold, boon draft
	game.show_hero_trial()
	await process_frame
	check(game.screen == "hero_trial", "Hero trial screen opens")
	var labels: Array = []
	for node in game.ui.find_children("*", "Button", true, false): labels.append(node.text)
	check("Enter the arena" in labels, "Hero trial screen offers the arena")
	game.profile.data.hero = 3
	game.start_battle("Hero", 1)
	await process_frame
	game.paused = false
	for key in ["skill", "dodge", "attack", "move_left", "move_right", "hp", "ink", "boss_fill", "kit_line", "kit_fill", "hint", "banner", "boss_name"]:
		check(game.hud.has(key), "Hero HUD has " + key)
	var rects = game.HERO_BUTTONS
	for key in rects:
		check(rects[key].size.x >= 100 and rects[key].size.y >= 80, "Hero button %s is thumb-sized" % key)
		check(rects[key].position.y >= 565 and rects[key].end.y <= 720 and rects[key].end.x <= 1280, "Hero button %s sits in the control strip below the arena" % key)
		for other in rects:
			if other != key: check(not rects[key].intersects(rects[other]), "Hero buttons %s and %s do not overlap" % [key, other])
	check(rects.attack.size.x * rects.attack.size.y > rects.dodge.size.x * rects.dodge.size.y, "ATTACK is the largest button")
	var dodge_touch = InputEventScreenTouch.new()
	dodge_touch.index = 3
	dodge_touch.position = rects.dodge.get_center()
	dodge_touch.pressed = true
	Input.parse_input_event(dodge_touch)
	await process_frame
	check(game.battle.hero_game.dodge_held and game.move_pointers.get(3) == "dodge", "Touching DODGE holds it (FLINT guards while held)")
	check(game.battle.hero_game.st == "guard", "FLINT raises his guard on touch-down")
	dodge_touch.pressed = false
	Input.parse_input_event(dodge_touch)
	await process_frame
	check(not game.battle.hero_game.dodge_held and game.battle.hero_game.st != "guard", "Releasing DODGE lowers the guard")
	game.battle.hero_game.ink = 100.0
	var skill_touch = InputEventScreenTouch.new()
	skill_touch.index = 4
	skill_touch.position = rects.skill.get_center()
	skill_touch.pressed = true
	Input.parse_input_event(skill_touch)
	await process_frame
	check(game.battle.hero_game.ink == 0.0 and game.battle.hero_game.stats.skills == 1, "Touching SKILL fires it on touch-down")
	skill_touch.pressed = false
	Input.parse_input_event(skill_touch)
	await process_frame
	game.refresh_battle_ui()
	check("SKILL" not in game.hud.skill.text.to_upper() and game.hud.skill.text.to_upper().begins_with("BULWARK") and game.hud.skill.sub != "", "HUD shows the skill name and its charge")
	game.battle.hero_game.draft = [0, 1, 2]
	game.battle.hero_game.draft_open = true
	game.battle.hero_game.phase = "draft"
	game._process(0.05)
	check(game.draft_shown and is_instance_valid(game.overlay), "A finished round opens the boon draft")
	var round_before = game.battle.hero_game.round_no
	await press_named("take_2")
	check(not game.draft_shown and game.battle.hero_game.round_no == round_before + 1 and game.battle.hero_game.boon("quick") == 1, "Picking a boon applies it and starts the next round")
	game.pause_battle()
	check(not game.battle.hero_game.dodge_held and game.move_pointers.is_empty(), "Pausing releases held controls")
	game.resume_battle()
	for stage in [3, 5, 6]:
		game.start_battle("Campaign", stage)
		if stage == 6:
			game.battle.spawn_gatekeeper()
			game.battle.gatekeeper().phase = "windup"
		game.refresh_battle_ui()
		check(not game.battle_labels.encounter.text.is_empty(), "Authored encounter HUD has a warning")
		await process_frame
	game.start_battle("Campaign", 6)
	var before_result = game.profile.data.gold
	game.show_result()
	check(game.profile.data.gold == before_result and not game.result_paid, "Unfinished battles cannot pay rewards")
	game.battle.finish(true)
	game.show_result()
	var gold = game.profile.data.gold
	game.show_result()
	check(game.profile.data.gold == gold, "Repeated result display cannot pay twice")
	# No label may run past its box or off the 1280-wide screen on the screens added or fixed in this pass
	for screen_name in ["hero_trial", "records", "modes", "rush", "campaign"]:
		match screen_name:
			"hero_trial": game.hero_tier = 1; game.show_hero_trial()
			"records": game.show_records()
			"modes": game.show_modes()
			"rush": game.show_rush_menu()
			"campaign": game.show_campaign()
		await process_frame
		for n in game.ui.find_children("*", "Label", true, false):
			if n.text == "" or n.clip_text: continue
			if n.autowrap_mode != TextServer.AUTOWRAP_OFF:
				check(n.get_line_count() * n.get_line_height() <= n.size.y + 6.0, "%s: wrapped text fits (%s)" % [screen_name, n.text.left(16)])
			else:
				var lines = n.text.count("\n") + 1
				var w = n.get_minimum_size().x
				check(w <= n.size.x + 2.0 and n.position.x + minf(w, n.size.x) <= 1280.0, "%s: label fits its box (%s: %.0f of %.0f px)" % [screen_name, n.text.left(16).replace("\n", " "), w, n.size.x])
	# Menu sweep: every redesigned screen and modal, with long-text and locked/affordable states. Labels fit and stay on the canvas,
	# nothing is printed below 13 px, button text fits its face, and tappable controls are thumb-sized.
	game.profile.data.gold = 100000
	game.profile.data.unlocked_stage = 42
	for sid in 42: game.profile.data.stars[str(sid + 1)] = 1 + sid % 3
	var menu_cases: Array = []
	for t in [["UNITS", 2], ["HEROES", 1], ["FORTRESS", 1], ["SKILLS", 4], ["EQUIPMENT", 3]]:
		for p in t[1]: menu_cases.append(["armory:%s:%d" % [t[0], p], func(): game.tab = t[0]; game.page = p; game.selected_role = mini(15, p * 8 + 1); game.show_armory()])
	for sid in [1, 6, 12, 24, 36, 42]: menu_cases.append(["briefing:%d" % sid, func(): game.show_campaign(); game.show_briefing(sid)])
	menu_cases.append(["camp", func(): game.show_home()])
	menu_cases.append(["settings", func(): game.show_modes(); game.show_settings()])
	menu_cases.append(["help", func(): game.show_modes(); game.show_help()])
	menu_cases.append(["special", func(): game.show_modes(); game.show_special()])
	for h in 6: menu_cases.append(["trial:%d" % h, func(): game.profile.data.hero = h; game.hero_tier = 1; game.show_hero_trial()])
	menu_cases.append(["records", func(): game.show_records()])
	menu_cases.append(["modes", func(): game.show_modes()])
	for case in menu_cases:
		case[1].call()
		await process_frame
		await process_frame
		menu_sweep(case[0])
	game.profile.data.gold = 0
	game.tab = "UNITS"; game.page = 0; game.show_armory()
	await process_frame
	for bn in ["buy_unit", "equip_unit"]:
		var node = game.ui.find_child(bn, true, false)
		check(node != null, "Armory has " + bn)
	check(game.ui.find_child("buy_unit", true, false).disabled, "An unaffordable purchase is disabled (and hatched), not hidden")
	menu_sweep("armory-broke")
	await kit_ui_checks()
	# Crowd level of detail counts figures the player can tell apart, not a spawn pile at the screen edge (region-7 capture bug)
	var crowd: Array = []
	for i in 9: crowd.append({"hp": 10.0, "x": 300.0 + i * 90.0, "flying": false})
	for i in 30: crowd.append({"hp": 10.0, "x": 2174.0, "flying": false})
	var load_n = game.art.lod_load(crowd, 900.0)
	check(load_n <= 12 and game.art.lod_for(load_n, 2) == 0, "A 30-unit pile at the edge plus 9 figures is a light scene (load %d, level %d)" % [load_n, game.art.lod_for(load_n, 2)])
	var spread: Array = []
	for i in 45: spread.append({"hp": 10.0, "x": 100.0 + i * 26.0, "flying": false})
	check(game.art.lod_for(game.art.lod_load(spread, 0.0), 0) == 2, "A genuinely crowded screen still drops to the crowd silhouettes")
	check(game.art.lod_for(10, 2) == 0 and game.art.lod_for(30, 2) == 1 and game.art.lod_for(20, 1) == 1 and game.art.lod_for(25, 0) == 1, "Level of detail falls several steps at once and keeps its hysteresis")
	# Evolution looks: every class shows its next look in the armory, evolving plays a skippable reveal (a static before / after under
	# Reduced effects), and the Chronicle lets the player page through the tiers they have reached.
	var Reveal = load("res://scripts/ui/evolve_reveal.gd")
	game.profile.data.gold = 999999
	game.profile.data.settings.low_fx = false
	for role in 16:
		game.profile.data.ranks[role] = 1
		game.tab = "UNITS"; game.page = role / 8; game.selected_role = role
		game.show_armory()
		await process_frame
		check(game.ui.find_child("look_strip", true, false) != null, "Armory slip shows the next look of class %d" % role)
		game.army.evolve(role)
		await process_frame
		await process_frame
		var rv = game.ui.find_child("evolve_reveal", true, false)
		check(rv != null and int(game.profile.data.ranks[role]) == 2, "Evolving class %d opens the reveal" % role)
		if rv == null: continue
		check(game.ui.find_child("evolve_skip_hint", true, false) != null, "The reveal says it can be skipped (class %d)" % role)
		var tap = InputEventMouseButton.new()
		tap.pressed = true
		tap.button_index = MOUSE_BUTTON_LEFT
		rv.gui_input.emit(tap)
		await process_frame
		check(is_instance_valid(game.overlay), "The first tap skips to the end of the animation, it does not close it (class %d)" % role)
		rv.gui_input.emit(tap)
		await process_frame
		await process_frame
		check(game.ui.find_child("evolve_reveal", true, false) == null, "The second tap closes the reveal (class %d)" % role)
	game.profile.data.settings.low_fx = true
	for role in [0, 8, 14]:
		game.profile.data.ranks[role] = 2
		game.tab = "UNITS"; game.page = role / 8; game.selected_role = role
		game.show_armory()
		await process_frame
		game.army.evolve(role)
		await process_frame
		await process_frame
		check(game.ui.find_child("evolve_reveal", true, false) != null and game.ui.find_child("evolve_skip_hint", true, false) == null, "Reduced effects: the reveal is a static before / after (class %d)" % role)
		await press_named("evolve_continue")
		check(game.ui.find_child("evolve_reveal", true, false) == null, "Continue closes the reveal (class %d)" % role)
	game.profile.data.settings.low_fx = false
	game.profile.data.ranks[0] = 4
	game.tab = "UNITS"; game.page = 0; game.selected_role = 0
	game.show_armory()
	await process_frame
	check(game.ui.find_child("buy_unit", true, false).disabled and game.ui.find_child("look_strip", true, false) != null, "A max tier class shows its look and cannot evolve")
	game.profile.data.ranks[5] = -1
	game.army.evolve(5)
	await process_frame
	check(game.ui.find_child("evolve_reveal", true, false) == null, "Recruiting a class is not an evolution: no reveal")
	for role in [0, 9]:
		game.profile.data.ranks[role] = 3
		game.profile.chronicle_discover("unit:%d" % role, false)
		game.show_chronicle("UNITS", "unit:%d" % role)
		await process_frame
		var nm = game.ui.find_child("tier_name", true, false)
		check(nm != null and nm.text == "Royal", "Chronicle shows the highest tier reached first (class %d)" % role)
		check(game.ui.find_child("tier_next", true, false).disabled and not game.ui.find_child("tier_prev", true, false).disabled, "Chronicle tier picker: no tier beyond the one reached")
		game.ui.find_child("tier_prev", true, false).pressed.emit()
		await process_frame
		await process_frame
		check(game.ui.find_child("tier_name", true, false).text == "Elite" and not game.ui.find_child("tier_next", true, false).disabled, "Chronicle tier picker steps back to Elite (class %d)" % role)
		menu_sweep("chronicle-tiers:%d" % role)
	game.show_home()
	await process_frame
	game.queue_free()
	await process_frame
	# Let the audio mixer release voices before shutting down the headless driver.
	await create_timer(0.2).timeout
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists("user://ui_smoke.json" + suffix): DirAccess.remove_absolute("user://ui_smoke.json" + suffix)
	print("UI SMOKE: all screens (Chronicle, Boss Rush included), all armory pages, five battle modes; %d failures" % failures)
	quit(1 if failures else 0)
