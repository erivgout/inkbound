extends RefCounted
## Everything the player sees on top of a battle: the lane HUD, the Ink Trial HUD, the first-run tutorial and guidance line, the pause sheet,
## the boon draft and the result sheets. Built from the UI kit (scripts/ui/ui.gd). main.gd owns the game loop and calls in here; nothing in this
## file changes simulation state except through the same battle functions the old HUD called (summon, deploy_hero, cast, ballista, boost_mana).
##
## Layout principle: no full-width slabs. The battlefield stays visible edge to edge; the HUD is a thin row of readouts along the top,
## a row of ink and spell controls and a row of troop cards along the bottom. Gameplay telegraphs live in the middle band and are never covered.
const UI = preload("res://scripts/ui/ui.gd")
const T = preload("res://scripts/ui/tok.gd")
const Reveal = preload("res://scripts/ui/evolve_reveal.gd")
const Content = preload("res://scripts/content.gd")
const Profile = preload("res://scripts/profile.gd")
const HeroBattle = preload("res://scripts/hero_battle.gd")
const BossRush = preload("res://scripts/boss_rush.gd")
const Chronicle = preload("res://scripts/chronicle.gd")
var g
var cards: Dictionary = {}        # role -> {button, status_icon, cost}
var maxes: Dictionary = {}        # cooldown key -> longest value seen, so a sweep can show the share remaining
var cam_button: Button
var banner_box: Control
var lesson_box: Control
var hint_box: Control
var hero_ui: Dictionary = {}
var tips_shown: Dictionary = {}   # hero id -> true once this session's lane tip for the extra ability has been shown
var _last: Dictionary = {}        # last values pushed to widgets, to redraw only on change

const Kit = preload("res://scripts/hero_kit.gd")
const ABILITY_GLYPH = ["flag", "target", "bolt", "shield", "dodge", "sparkle"]  # the extra hero ability's icon, by hero
const ATTACK_SUB = ["Hold: combo", "Tap or hold", "Hold: fire", "Slam", "Hold: flurry", "Hold: thrust"]

static func banner_words(s: String) -> String:
	## "ROUND 3" -> "Round 3", "THE BLOTTED KING" -> "The Blotted King" (the simulation keeps its constants; this is display only)
	var l = s.to_lower()
	l = l.substr(0, 1).to_upper() + l.substr(1)
	return l.replace("blotted king", "Blotted King").replace("The king", "The King")

static func sent(s: String) -> String:
	var l = s.to_lower()
	return l.substr(0, 1).to_upper() + l.substr(1)

func track(key: String, value: float) -> float:
	## Remembers the largest value of a cooldown so remaining / max gives a sweep fraction.
	if value <= 0.0:
		maxes[key] = 0.0
		return 0.0
	maxes[key] = maxf(float(maxes.get(key, 0.0)), value)
	return clampf(value / float(maxes[key]), 0.0, 1.0)

func set_text(node, text: String):
	## Writes text to a Label / Box / Button only when it changed.
	if node.text != text:
		node.text = text
		if node is Control and not node is Label: node.queue_redraw()

# ============================================================================================ lane HUD
func build_lane(mode: String, stage_index: int):
	var ui = g.ui
	var b = g.battle
	var d = g.profile.data
	var bl = g.battle_labels
	cards.clear()
	maxes.clear()
	_last.clear()
	# ---- top row: pause, keep, time, enemy, hero camera, speed
	var pause = UI.round_button(ui, "pause", Vector2(62, 40), 60, g.pause_battle, "ink", {snd = "none"})
	pause.name = "pause"
	pause.tooltip_text = "Pause"
	bl["hp"] = UI.gauge(ui, Rect2(104, 10, 292, 46), T.VERDI, "tower", {ticks = 10})
	var tp = UI.box(ui, Rect2(406, 12, 196, 42), "plate")
	bl["time"] = UI.label(tp, "0:00", Rect2(8, 0, 180, 42), T.T_LEAD - 2, T.VELLUM_HI, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	bl["time"].vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bl["enemy"] = UI.gauge(ui, Rect2(612, 10, 292, 46), T.SEAL, "skull", {rtl = true, ticks = 10})
	var gp = UI.box(ui, Rect2(612, 60, 292, 26), "plate")
	bl["goal_title"] = UI.label(gp, "", Rect2(10, 0, 272, 26), T.T_PLAY, T.VELLUM, "bold", HORIZONTAL_ALIGNMENT_RIGHT)
	bl["goal_title"].vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var op = UI.box(ui, Rect2(104, 60, 492, 26), "plate")
	bl["objective"] = UI.label(op, ("Boss %d of %d. " % [g.rush_run.fight + 1, g.rush_run.stages.size()] if mode == "Rush" else "") + b.objective, Rect2(10, 0, 472, 26), T.T_PLAY, T.VELLUM, "bold")
	bl["objective"].vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bl["objective"].clip_text = true
	cam_button = UI.round_button(ui, "eye", Vector2(1066, 40), 60, func():
		g.follow_hero = not g.follow_hero
		cam_button.selected = g.follow_hero
		cam_button.queue_redraw()
		g.toast("Following your hero" if g.follow_hero else "Swipe the field to pan")
	, "ink", {snd = "tap", selected = g.follow_hero})
	cam_button.name = "hero_cam"
	cam_button.tooltip_text = "Follow hero"
	g.speed_button = UI.button(ui, "", Rect2(1124, 10, 120, 60), g.cycle_speed, "ink", {glyph = "speed", fsize = T.T_PLAY + 2, snd = "tap"})
	g.speed_button.name = "speed"
	# ---- warning banner, guidance line
	banner_box = UI.box(ui, Rect2(40, 96, 1200, 46), "slip", "seal", {lift = 3.0})
	UI.icon(banner_box, "warning", Vector2(26, 22), 14, T.BRASS)
	bl["encounter"] = UI.label(banner_box, "", Rect2(52, 0, 1130, 46), T.T_PLAY + 1, T.VELLUM_HI, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	bl["encounter"].vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	banner_box.hide()
	lesson_box = UI.box(ui, Rect2(50, 150, 1180, 40), "slip", "vellum", {lift = 3.0})
	UI.icon(lesson_box, "flag", Vector2(24, 20), 11, T.SEAL)
	bl["lesson"] = UI.label(lesson_box, "", Rect2(44, 0, 1120, 40), T.T_PLAY + 1, T.INK, "bold", HORIZONTAL_ALIGNMENT_LEFT, true)
	bl["lesson"].vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lesson_box.hide()
	# ---- camera paddles (swiping the field also pans)
	var pl = UI.button(ui, "", Rect2(24, 300, 56, 96), func(): g.camera_x = maxf(0, g.camera_x - 320); g.follow_hero = false; _sync_cam(), "ink", {glyph = "chev_l", snd = "tap"})
	var pr = UI.button(ui, "", Rect2(1200, 300, 56, 96), func(): g.camera_x = minf(1080, g.camera_x + 320); g.follow_hero = false; _sync_cam(), "ink", {glyph = "chev_r", snd = "tap"})
	pl.modulate.a = 0.72
	pr.modulate.a = 0.72
	pl.name = "pan_left"
	pr.name = "pan_right"
	# ---- ink and spells
	bl["mana"] = UI.gauge(ui, Rect2(28, 550, 380, 50), T.INDIGO, "drop", {ticks = 10})
	bl["boost"] = UI.button(ui, "", Rect2(418, 548, 208, 56), func():
		if not b.boost_mana(): g.toast("Save ink for the next income upgrade.")
	, "ink", {glyph = "drop", fsize = T.T_PLAY + 1, snd = "none"})
	bl["boost"].name = "ink_well"
	for i in d.skills.size():
		var id = int(d.skills[i])
		var sb = UI.button(ui, "", Rect2(640 + i * 158, 548, 150, 56), func():
			if not b.cast(id, g.aim_x): g.toast("This skill needs more ink or more recovery time.")
		, "plain", {fsize = T.T_PLAY + 1, snd = "none"})
		sb.name = "skill_%d" % id
		g.skill_buttons[id] = sb
	bl["population"] = UI.tag(ui, Rect2(1110, 554, 142, 44), "", "people", "cloth", T.T_PLAY)
	# ---- troop cards
	for i in d.deck.size():
		var role = int(d.deck[i])
		var spec = Content.unit(role, int(d.ranks[role]))
		var x = 28 + i * 124
		var btn = UI.button(ui, "", Rect2(x, 612, 118, 100), func():
			if not b.summon(role): g.toast("Need more ink, or this unit is still preparing.")
		, "plain", {snd = "none"})
		btn.name = "card_%d" % role
		# the name, status and cost are separate labels laid over the card: while it is busy they sit on solid plates, not on the hatching
		btn.plates = [Rect2(5, 52, 104, 42), Rect2(56, 3, 54, 28)]
		g.unit_buttons[role] = btn
		g.preview(Vector2(x + 31, 664), spec.kind, Reveal.fit(spec.kind, 0.62, 100.0, 60.0, spec.rank), false, ui, -1, spec.rank)
		UI.icon(ui, "drop", Vector2(x + 70, 626), 8, T.INDIGO)
		var cost = UI.label(ui, str(spec.cost), Rect2(x + 80, 612, 36, 28), T.T_LEAD, T.INK, "bold")
		var nm = UI.label(ui, spec.name, Rect2(x + 6, 666, 104, 22), T.T_PLAY, T.INK, "bold", HORIZONTAL_ALIGNMENT_CENTER)
		nm.clip_text = true
		var ic = UI.icon(ui, "check", Vector2(x + 18, 696), 8, T.VERDI)
		var st = UI.label(ui, "", Rect2(x + 30, 686, 84, 22), T.T_PLAY, T.VERDI_LO, "bold")
		st.clip_text = true
		g.troop_status_labels[role] = st
		cards[role] = {"button": btn, "icon": ic, "label": st}
	# ---- hero, ability, ballista
	# The hero card deploys the hero; once deployed and the hero has learned an extra ability (level 7) it becomes that ability's button,
	# so a fully levelled hero never needs more than two hero buttons: the skill and this one.
	bl["hero"] = UI.button(ui, "", Rect2(780, 612, 140, 100), func():
		if b.hero_unit().is_empty():
			if not b.deploy_hero(): g.toast("Your hero is already deployed or recovering.")
		elif b.hl != null and b.hl.has_active(): g.use_hero_skill2()
		else: g.toast("Your hero is already deployed or recovering.")
	, "verdi", {glyph = "crown", fsize = T.T_PLAY + 2, snd = "none"})
	bl["ability"] = UI.button(ui, "", Rect2(930, 612, 150, 100), g.use_hero_skill, "verdi", {glyph = "burst", fsize = T.T_PLAY + 2, snd = "none"})
	bl["ballista"] = UI.button(ui, "", Rect2(1090, 612, 162, 100), func(): b.ballista(g.aim_x), "seal", {glyph = "ballista", fsize = T.T_LEAD, snd = "none"})
	bl["hero"].name = "hero_deploy"
	bl["ability"].name = "hero_ability"
	bl["ballista"].name = "ballista"
	refresh_lane()
	if not d.tutorial_seen:
		g.paused = true
		show_tutorial()
	else:
		lane_tip()

func _sync_cam():
	if cam_button != null and is_instance_valid(cam_button):
		cam_button.selected = g.follow_hero
		cam_button.queue_redraw()

func refresh_lane():
	var b = g.battle
	var d = g.profile.data
	var bl = g.battle_labels
	var t = int(b.time)
	set_text(bl.time, "%d:%02d   Wave %d" % [t / 60, t % 60, b.wave])
	if g.speed_button != null:
		var sp = g.speed_button
		var forced = g.speed_forced
		var txt = "Slowed 1x" if forced else "Speed %dx" % g.battle_speed
		if sp.text != txt or sp.look != ("seal" if forced else ("verdi" if g.battle_speed > 1 else "ink")):
			sp.text = txt
			sp.look = "seal" if forced else ("verdi" if g.battle_speed > 1 else "ink")
			sp.glyph = "warning" if forced else "speed"
			sp.queue_redraw()
	bl.hp.set_value(clampf(b.castle_hp / b.castle_max, 0.0, 1.0), "%d / %d" % [maxf(0, b.castle_hp), b.castle_max])
	var goal = b.goal_status()
	set_text(bl.goal_title, goal[0])
	var egoal_frac = 1.0
	if not is_inf(b.enemy_max) and b.enemy_max > 0.0: egoal_frac = clampf(b.enemy_hp / b.enemy_max, 0.0, 1.0)
	bl.enemy.set_value(egoal_frac, goal[1])
	bl.mana.set_value(clampf(b.mana / b.mana_max, 0.0, 1.0), "%d / %d" % [b.mana, b.mana_max], "+%.1f/s" % b.income_rate())
	var hint = b.encounter_hint()
	set_text(bl.encounter, hint)
	banner_box.visible = hint != ""
	fit_label(bl.encounter, 1130.0)
	var lesson = b.stage_data.lesson if b.authored else ""
	if g.guide_step >= 0 and lesson == "": lesson = bl.lesson.text
	if g.guide_step < 0: set_text(bl.lesson, lesson)
	update_guide()
	place_lesson()
	lesson_box.visible = bl.lesson.text != ""
	set_text(bl.population, "%d / 45" % b.count_team(0))
	var hero = b.hero_unit()
	var deployed = not hero.is_empty()
	for role in g.unit_buttons:
		var btn = g.unit_buttons[role]
		var spec = Content.unit(role, int(d.ranks[role]))
		var cd = b.spawn_cds.get(role, 0.0)
		var dis = b.mana < spec.cost or cd > 0 or b.count_team(0) >= 45
		if btn.disabled != dis: btn.disabled = dis
		var status = b.summon_status(role)
		var lab = g.troop_status_labels[role]
		set_text(lab, status)
		var ic = cards[role].icon
		var kind = "check" if status == "Ready" else ("hourglass" if status.begins_with("Wait") else ("people" if status.begins_with("Army") else "drop"))
		var col = T.VERDI_LO if status == "Ready" else T.SEAL_LO
		if ic.icon != kind or ic.color != col:
			ic.upd({"icon": kind, "color": T.VERDI if status == "Ready" else T.SEAL})
		lab.add_theme_color_override("font_color", col)
		var sweep = clampf(cd / (1.2 + spec.cost * 0.003), 0.0, 1.0)
		if absf(btn.cool - sweep) > 0.01:
			btn.cool = sweep
			btn.queue_redraw()
	# hero
	var hb = bl.hero
	var htxt = "In battle" if deployed else ("Back in %ds" % ceili(b.hero_cooldown) if b.hero_cooldown > 0 else "Deploy hero")
	var hsub = "%d / %d" % [maxf(0, hero.hp), hero.hp_max] if deployed else ""
	var hcool = 0.0 if deployed else track("hero", b.hero_cooldown)
	var extra = deployed and b.hl != null and b.hl.has_active()
	if extra:
		# the hero's health moves to the bar along the bottom of the button
		var cd2 = b.hl.cd2
		_btn(hb, b.hl.active_name(), "Ready" if cd2 <= 0.0 else "%ds" % ceili(cd2), cd2 > 0.0, track("ability2", cd2), "verdi")
		var hpf = clampf(hero.hp / hero.hp_max, 0.0, 1.0)
		if absf(hb.meter - hpf) > 0.005 or hb.meter_color != (T.VERDI if hpf > 0.35 else T.SEAL):
			hb.meter = hpf
			hb.meter_color = T.VERDI if hpf > 0.35 else T.SEAL
			hb.queue_redraw()
	else:
		_btn(hb, htxt, hsub, deployed or b.hero_cooldown > 0, hcool, "verdi")
		if hb.meter >= 0.0:
			hb.meter = -1.0
			hb.queue_redraw()
	var gl = ABILITY_GLYPH[int(d.hero)] if extra else "crown"
	if hb.glyph != gl:
		hb.glyph = gl
		hb.queue_redraw()
	var skill_name = Content.HEROES[int(d.hero)][6]
	var acd = b.hero_skill_cd
	var atxt = "%s" % skill_name if acd <= 0 else "%s" % skill_name
	var asub = "Ready" if acd <= 0 and deployed else ("%ds" % ceili(acd) if acd > 0 else "Deploy first")
	_btn(bl.ability, atxt, asub, acd > 0 or not deployed, track("ability", acd), "verdi")
	var bcd = b.ballista_cd
	_btn(bl.ballista, "Fire" if bcd <= 0 else "Reloading", "Ballista" if bcd <= 0 else "%ds" % ceili(bcd), bcd > 0, track("ballista", bcd), "seal")
	var well = "Ink well maxed" if b.boost == 5 else "Grow ink"
	var wsub = "" if b.boost == 5 else "Costs %d ink" % (90 + b.boost * 65)
	_btn(bl.boost, well, wsub, b.boost == 5 or b.mana < 90 + b.boost * 65, 0.0, "ink")
	for id in g.skill_buttons:
		var cd = b.skill_cds.get(id, 0.0)
		var sk = Content.SKILLS[id]
		_btn(g.skill_buttons[id], sk[0], ("%ds" % ceili(cd)) if cd > 0 else "%d ink" % sk[2], cd > 0 or b.mana < sk[2], track("skill%d" % id, cd), "plain")

func _btn(btn: Button, text: String, sub: String, disabled: bool, cool: float, look: String):
	var changed = false
	if btn.text != text:
		btn.text = text
		changed = true
	if btn.sub != sub:
		btn.sub = sub
		changed = true
	if btn.disabled != disabled:
		btn.disabled = disabled
		changed = true
	if absf(btn.cool - cool) > 0.01:
		btn.cool = cool
		changed = true
	if btn.look != look:
		btn.look = look
		changed = true
	if changed: btn.queue_redraw()

func fit_label(l: Label, width: float):
	## Banner text shrinks from 17 to the 16 px floor before it would run past the banner.
	var size = T.T_PLAY + 1
	l.add_theme_font_size_override("font_size", size)
	if l.get_minimum_size().x > width:
		l.add_theme_font_size_override("font_size", T.T_PLAY)

# ============================================================================================ guidance and tutorial
func update_guide():
	if g.guide_step < 0 or g.battle.mode == "Hero": return
	var b = g.battle
	var keys = ["summon", "hero", "aim", "boost", "ability"]
	var hints = ["1 of 5. Deploy: tap a ready troop card below.", "2 of 5. Hero: tap Deploy hero to lead your army.", "3 of 5. Aim: tap an enemy, then Fire ballista. Solid marks show its reach.", "4 of 5. Income: save %d ink, then tap Grow ink." % (90 + b.boost * 65), "5 of 5. Ability: tap your hero's ability when enemies are close."]
	while g.guide_step < keys.size() and b.actions[keys[g.guide_step]] > g.guide_baseline.get(keys[g.guide_step], 0):
		g.guide_step += 1
	if g.guide_step >= keys.size():
		g.guide_step = -1
		g.toast("Ready to command. Replay the guide from Pause.")
		set_text(g.battle_labels.lesson, b.stage_data.lesson if b.authored else "")
	else:
		set_text(g.battle_labels.lesson, hints[g.guide_step])

func hero_tutorial_rows() -> Array:
	var k = g.battle.hero_game.kit
	return [["chev_r", "Move", "Hold the arrows (A and D on a keyboard). Both thumbs work at once."], ["sword", "Attack", k.attack], ["dodge", "Dodge", k.dodge_help + "  (Shift or E)"], ["burst", "Skill", "Fills with ink from hits, kills and perfect dodges. " + k.skill_help + "  (Q)"]]

func show_tutorial():
	var manual = g.battle.mode == "Hero"
	var title = "Lead from the front" if manual else "Your first march"
	var sub = ("Five rounds and a duel. Controls for %s. Replay this guide from Pause." % g.battle.hero_game.kit.name.capitalize()) if manual else "Learn on the battlefield. Replay this guide from Pause."
	var m = modal(title, sub, Vector2(980, 520 if manual else 440), "flag")
	var s = m.sheet
	var r: Rect2 = m.rect
	var y = r.position.y + 86.0
	if manual:
		for row in hero_tutorial_rows():
			UI.icon(s, row[0], Vector2(r.position.x + 20, y + 20), 15, T.VERDI)
			UI.label(s, row[1], Rect2(r.position.x + 48, y, 120, 30), T.T_LEAD, T.INK, "bold")
			var p = UI.para(s, row[2], Rect2(r.position.x + 170, y + 2, r.size.x - 180, 60), T.T_BODY, T.INK, "body")
			y += maxf(46.0, p.get_line_count() * 22.0 + 12.0)
		UI.para(s, "Red zones show where a hit will land. Dodge just before impact for a perfect dodge: free ink, a moment of slow motion and a fresh dodge. Pick a boon between rounds. Defeat the Blotted King in round five to win.", Rect2(r.position.x, y + 6, r.size.x, 90), T.T_BODY, T.INK_SOFT, "italic")
	else:
		var rows = [["drop", "Ink pays for troops and spells. It refills as you fight. Gold buys permanent upgrades between battles."], ["target", "Tap the field to aim the ballista and area spells. Swipe the field to see the front."], ["warning", "Later regions add hazards, structures, escorts and bosses. The briefing says what to expect and the Chronicle explains every foe."]]
		for row in rows:
			UI.icon(s, row[0], Vector2(r.position.x + 22, y + 22), 17, T.VERDI)
			var p2 = UI.para(s, row[1], Rect2(r.position.x + 58, y, r.size.x - 70, 70), T.T_LEAD - 1, T.INK, "body")
			y += maxf(52.0, p2.get_line_count() * 25.0 + 16.0)
		UI.para(s, "Short prompts will guide your first five actions.", Rect2(r.position.x, y + 8, r.size.x, 34), T.T_BODY, T.INK_SOFT, "italic")
	var by = r.end.y - 64.0
	var start = UI.button(s, "Start" if manual else "Guide me", Rect2(r.end.x - 300, by, 300, 64), func():
		g.profile.data.tutorial_seen = true
		if manual: g.profile.data["hero_tutorial_seen"] = true
		else:
			g.guide_step = 0
			g.guide_baseline = g.battle.actions.duplicate()
			# Replaying the guide must not ask for actions that are already capped.
			if not g.battle.hero_unit().is_empty(): g.guide_baseline.hero -= 1
			if g.battle.boost >= 5: g.guide_baseline.boost -= 1
			if g.battle.count_team(0) >= 45: g.guide_baseline.summon -= 1
		g.profile.save()
		g.resume_battle()
		if manual: maybe_coach()
	, "seal", {fsize = 24, snd = "confirm"})
	start.name = "tutorial_start"
	var skip = UI.button(s, "Skip", Rect2(r.position.x, by, 170, 64), func():
		g.guide_step = -1
		g.profile.data.tutorial_seen = true
		if manual: g.profile.data["hero_tutorial_seen"] = true
		g.profile.save()
		g.resume_battle()
		if manual: maybe_coach()
	, "plain", {snd = "back"})
	skip.name = "tutorial_skip"

# ============================================================================================ coaching for new abilities (hero_kit.gd)
func lane_tip():
	## Once per session and hero: the extra ability exists and where it lives.
	var h = int(g.profile.data.hero)
	if tips_shown.has(h) or not Kit.has_active(h, g.profile.hero_level(h)): return
	tips_shown[h] = true
	g.toast("%s is ready. Once your hero is deployed, tap the hero card to use it." % Kit.active(h).name)

func maybe_coach() -> bool:
	## Ink Trial coaching: explains the abilities this hero has learned since the player was last shown (profile.hero_kit.coached).
	var h = int(g.profile.data.hero)
	var fresh = g.profile.kit_to_coach(h)
	if fresh.is_empty(): return false
	g.paused = true
	var shown = fresh.slice(maxi(0, fresh.size() - 3))
	var m = modal("New abilities", "", Vector2(1000, 270 + shown.size() * 96), "sparkle")
	var sh = m.sheet
	var r: Rect2 = m.rect
	UI.label(sh, "%s has learned something new. Here is how it plays in the Ink Trial." % String(Content.HEROES[h][0]).capitalize(), Rect2(r.position.x, r.position.y + 62.0, r.size.x, 28), T.T_BODY, T.INK_SOFT, "body")
	var y = r.position.y + 108.0
	for e in shown:
		UI.icon(sh, "sparkle", Vector2(r.position.x + 20, y + 20), 14, T.BRASS)
		var tw = UI.chip_width(Kit.type_word(e), T.T_SMALL, false)
		var nw = T.font("bold").get_string_size(e.name, HORIZONTAL_ALIGNMENT_LEFT, -1, T.T_LEAD).x
		UI.label(sh, e.name, Rect2(r.position.x + 48, y, nw + 8.0, 32), T.T_LEAD, T.INK, "bold")
		UI.chip(sh, Vector2(r.position.x + 48 + nw + 20.0, y + 2), Kit.type_word(e), "", "sunk", T.T_SMALL, 28.0)
		var text = Kit.trial_text(e)
		if e.type == "active": text += " Use the button beside Skill (R on a keyboard)."
		UI.para(sh, text, Rect2(r.position.x + 48, y + 34, r.size.x - 60, 60), T.T_BODY, T.INK_SOFT, "body")
		y += 96.0
	if fresh.size() > shown.size():
		UI.label(sh, ("%d more is listed on the Heroes tab of the Armory." if fresh.size() - shown.size() == 1 else "%d more are listed on the Heroes tab of the Armory.") % (fresh.size() - shown.size()), Rect2(r.position.x, y, r.size.x, 26), T.T_BODY, T.INK_SOFT, "italic")
	var ok = UI.button(sh, "Got it", Rect2(r.end.x - 250, r.end.y - 64, 250, 64), func():
		g.profile.kit_mark_coached(h)
		g.resume_battle()
	, "seal", {fsize = 22, snd = "confirm"})
	ok.name = "coach_ok"
	return true

# ============================================================================================ pause
func show_pause():
	var rush = g.battle.mode == "Rush"
	var m = modal("Paused", "The battle waits for you.", Vector2(720, 460), "pause")
	var s = m.sheet
	var r: Rect2 = m.rect
	var y = r.position.y + 84.0
	var resume = UI.button(s, "Resume", Rect2(r.position.x, y, r.size.x, 76), g.resume_battle, "seal", {glyph = "chev_r", fsize = 26, snd = "back"})
	resume.name = "resume"
	y += 90.0
	if rush:
		UI.button(s, "Abandon run (keep %d%% of the bank)" % roundi(BossRush.FALL_SHARE * 100.0), Rect2(r.position.x, y, r.size.x, 64), g.rush_abandon, "ink", {fsize = 19, snd = "tap"}).name = "abandon"
		y += 76.0
		UI.button(s, "Return to camp", Rect2(r.position.x, y, r.size.x, 64), func(): g.rush_abandon(); g.show_home(), "plain", {glyph = "home", snd = "back"}).name = "to_camp"
	else:
		UI.button(s, "Restart battle", Rect2(r.position.x, y, r.size.x, 64), func(): g.start_battle(g.battle.mode, g.battle.stage_index), "ink", {glyph = "hourglass", snd = "tap"}).name = "restart"
		y += 76.0
		UI.button(s, "Return to camp", Rect2(r.position.x, y, r.size.x, 64), g.show_home, "plain", {glyph = "home", snd = "back"}).name = "to_camp"
	y += 76.0
	UI.button(s, "Replay guide", Rect2(r.position.x, y, r.size.x, 56), func(): g.close_modal(); show_tutorial(), "plain", {glyph = "help", fsize = 18, snd = "tap"}).name = "replay_guide"

# ============================================================================================ level-ups
func level_strip(s: Control, r: Rect2, y: float, reward: Dictionary) -> float:
	## "Ash reaches level 4" and what the level taught, on a slip at the foot of a result sheet. Returns the height used (0 = no level-up).
	var from_level = int(reward.get("level_from", 1))
	var to_level = int(reward.get("level_to", 1))
	if to_level <= from_level: return 0.0
	var h = int(reward.hero)
	var gained = Kit.gained(h, from_level, to_level)
	var rows = maxi(1, mini(gained.size(), 2))
	var hh = 46.0 + rows * 38.0 + (4.0 if gained.size() > 2 else 0.0)
	var box = UI.box(s, Rect2(r.position.x, y, r.size.x, hh), "slip", "vellum", {lift = 0.0, stitched = true})
	box.name = "level_up"
	UI.icon(box, "sparkle", Vector2(28, 24), 13, T.BRASS)
	var who = String(Content.HEROES[h][0]).capitalize()
	UI.label(box, "%s reaches level %d" % [who, to_level], Rect2(52, 6, r.size.x - 66, 32), T.T_LEAD, T.INK, "bold")
	var yy = 42.0
	if gained.is_empty():
		var nxt = Kit.next(h, to_level)
		var line = "Next ability at level %d: %s." % [nxt.level, nxt.name] if not nxt.is_empty() else "Every ability is unlocked."
		UI.label(box, line + "  3 stat points to spend.", Rect2(16, yy, r.size.x - 30, 30), T.T_BODY, T.INK_SOFT, "body")
	for i in rows:
		if i >= gained.size(): break
		var e = gained[i]
		var tw = UI.chip_width(Kit.type_word(e), T.T_SMALL, false)
		UI.chip(box, Vector2(14, yy), Kit.type_word(e), "", "sunk", T.T_SMALL, 28.0)
		var l = UI.label(box, "%s. %s" % [e.name, e.brief], Rect2(14 + tw + 10, yy, r.size.x - tw - 40, 28), T.T_BODY, T.INK, "bold")
		l.clip_text = true
		yy += 38.0
	UI.rise(box, 0.6)
	return hh + 8.0

# ============================================================================================ lane result
func star_reveal(parent: Control, center: Vector2, n: int, size: float):
	## Three paper stars stamped down one after another; earned ones are brass, the rest outlined.
	var row = UI.stars(parent, center - Vector2(size * 1.65, size * 0.5), n, 3, size)
	row.name = "result_stars"
	return row

func result_lane(reward: Dictionary):
	var b = g.battle
	var won = b.won
	var title = ("The war is won" if b.mode == "Campaign" and b.stage_index == Content.stage_count() else "A chapter won") if won else "The ink will rise again"
	var sub = "Victory" if won else ("The endless front: wave %d" % b.wave if b.mode == "Hell" else "Defeat. Regroup and return.")
	var lvl_extra = 92.0 if int(reward.get("level_to", 1)) > int(reward.get("level_from", 1)) else 0.0  # the level-up strip needs its own room
	var m = modal(title, sub, Vector2(900, 580 + lvl_extra), "flag" if won else "skull")
	var s = m.sheet
	var r: Rect2 = m.rect
	var mid = r.position.x + r.size.x * 0.5
	if won:
		var row = star_reveal(s, Vector2(mid, r.position.y + 130), int(reward.stars), 64.0)
		if not UI.reduced():
			row.modulate.a = 0.0
			var tw = row.create_tween()
			tw.tween_interval(0.25)
			tw.tween_property(row, "modulate:a", 1.0, 0.2)
	else:
		UI.icon(s, "skull", Vector2(mid, r.position.y + 124), 38, T.INK_SOFT)
	var ty = r.position.y + 206.0
	var gt = UI.tag(s, Rect2(mid - 250, ty, 230, 52), "+%d gold" % reward.gold, "coin", "vellum", T.T_LEAD + 2)
	var xt = UI.tag(s, Rect2(mid + 20, ty, 230, 52), "+%d hero xp" % reward.xp, "sparkle", "vellum", T.T_LEAD + 2)
	UI.rise(gt, 0.3)
	UI.rise(xt, 0.45)
	var cx = r.position.x
	var chips = [["%d defeated" % b.kills, "skull"], ["%d:%02d" % [int(b.time) / 60, int(b.time) % 60], "hourglass"], ["Keep %d%%" % maxi(0, roundi(b.castle_hp / b.castle_max * 100)), "tower"]]
	var total = 0.0
	for c in chips: total += UI.chip_width(c[0], T.T_BODY, true) + 10.0
	cx = mid - total * 0.5
	for c in chips:
		UI.chip(s, Vector2(cx, ty + 76), c[0], c[1], "sunk", T.T_BODY, 36.0)
		cx += UI.chip_width(c[0], T.T_BODY, true) + 10.0
	var note = ""
	if reward.chapter_bonus > 0: note = "%s cleared! Includes %d bonus gold." % [Content.region_info(Content.region_of(b.stage_index)).name.capitalize(), reward.chapter_bonus]
	else: note = "Progress saved." if g.profile.save_error.is_empty() else g.profile.save_error
	UI.label(s, note, Rect2(r.position.x, ty + 130, r.size.x, 28), T.T_BODY, T.INK_SOFT, "body", HORIZONTAL_ALIGNMENT_CENTER)
	if b.mode == "Campaign" and won: UI.label(s, "Stars: 1 for a win, 2 with the keep above 40%, 3 above 75%.", Rect2(r.position.x, ty + 160, r.size.x, 26), T.T_SMALL, T.INK_SOFT, "body", HORIZONTAL_ALIGNMENT_CENTER)
	level_strip(s, r, ty + 192.0, reward)
	var by = r.end.y - 68.0
	UI.button(s, "To the armory", Rect2(r.position.x, by, 280, 68), g.show_armory, "plain", {glyph = "shield", snd = "tab"}).name = "to_armory"
	var next = b.stage_index + 1 if won and b.mode == "Campaign" and b.stage_index < Content.stage_count() else b.stage_index
	var label = "Next battle" if next != b.stage_index else "Battle again"
	UI.button(s, label, Rect2(r.end.x - 360, by, 360, 68), func(): g.start_battle(b.mode, next), "seal", {glyph = "sword", fsize = 24, snd = "confirm"}).name = "next_battle"

# ============================================================================================ Ink Trial HUD
func build_hero(tier: int):
	var ui = g.ui
	var gm = g.battle.hero_game
	var kit = gm.kit
	var hud = g.hud
	var bl = g.battle_labels
	hud.clear()
	_last.clear()
	var pause = UI.round_button(ui, "pause", Vector2(62, 40), 60, g.pause_battle, "ink", {snd = "none"})
	pause.name = "pause"
	pause.tooltip_text = "Pause"
	hud["hp"] = UI.gauge(ui, Rect2(104, 10, 300, 46), T.VERDI, "heart", {ticks = 10})
	hud["ink"] = UI.gauge(ui, Rect2(416, 10, 300, 46), T.BRASS_LO, "burst", {ticks = 5, show_trail = false})
	hud["hp_fill"] = hud["hp"]
	hud["ink_fill"] = hud["ink"]
	bl["hp"] = hud["hp"]
	bl["mana"] = hud["ink"]
	var rp = UI.box(ui, Rect2(728, 12, 330, 42), "plate")
	bl["enemy"] = UI.label(rp, "", Rect2(10, 0, 310, 42), T.T_LEAD - 2, T.VELLUM_HI, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	bl["enemy"].vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var tp = UI.box(ui, Rect2(1070, 12, 174, 42), "plate")
	bl["time"] = UI.label(tp, "0:00", Rect2(8, 0, 158, 42), T.T_LEAD - 2, T.VELLUM_HI, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	bl["time"].vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var sp = UI.box(ui, Rect2(104, 60, 612, 26), "plate")
	bl["score"] = UI.label(sp, "", Rect2(10, 0, 592, 26), T.T_PLAY, T.VELLUM, "bold")
	bl["score"].vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hero_ui["tier_text"] = "Tier %d" % tier
	# boss bar (duel only)
	var bp = UI.box(ui, Rect2(340, 92, 600, 52), "plate")
	hud["boss_name"] = UI.label(bp, "The Blotted King", Rect2(10, 2, 580, 24), T.T_PLAY, T.VELLUM_HI, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	hud["boss_fill"] = UI.gauge(bp, Rect2(10, 26, 580, 22), Color("8a4f75"), "", {ticks = 10})
	hud["boss_track"] = bp
	bp.hide()
	hint_box = UI.box(ui, Rect2(150, 150, 980, 44), "slip", "vellum", {lift = 3.0})
	var hint = UI.label(hint_box, "", Rect2(14, 0, 952, 44), T.T_LEAD - 1, T.SEAL_LO, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint_box.hide()
	hud["hint"] = hint
	bl["encounter"] = hint
	var banner = UI.label(ui, "", Rect2(140, 236, 1000, 96), 62, T.INK, "display", HORIZONTAL_ALIGNMENT_CENTER)
	banner.add_theme_color_override("font_outline_color", T.VELLUM_HI)
	banner.add_theme_constant_override("outline_size", 14)
	hud["banner"] = banner
	# ---- controls: move (left thumb), kit readout, skill / dodge / attack (right thumb)
	var H = g.HERO_BUTTONS
	var left = UI.button(ui, "", H.left, Callable(), "plain", {glyph = "chev_l", snd = "none"})
	var right = UI.button(ui, "", H.right, Callable(), "plain", {glyph = "chev_r", snd = "none"})
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud["move_left"] = left
	hud["move_right"] = right
	# The extra ability (hero_kit.gd, level 7) takes the strip beside the skill button; the kit readout narrows to make room for it.
	var has_tech = gm.technique_known()
	var kw = 304.0 if has_tech else 436.0
	var kp = UI.box(ui, Rect2(268, 606, kw, 106), "plate")
	hud["kit_line"] = UI.label(kp, "", Rect2(14, 6, kw - 28.0, 26), T.T_BODY, T.BRASS, "bold")
	hud["kit_line"].clip_text = true
	hud["kit_fill"] = UI.gauge(kp, Rect2(12, 34, kw - 24.0, 20), T.BRASS, "", {ticks = 10, show_trail = false})
	UI.para(kp, (Kit.active(gm.hid).name + ". " + Kit.active(gm.hid).brief) if has_tech else kit.attack, Rect2(14, 58, kw - 26.0, 46), T.T_PLAY, T.VELLUM, "body")
	if has_tech:
		var tech = UI.button(ui, "", H.tech, Callable(), "plain", {glyph = ABILITY_GLYPH[gm.hid], fsize = T.T_PLAY, snd = "none", meter_color = T.VERDI})
		tech.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tech.name = "technique"
		hud["tech"] = tech
	var skill = UI.button(ui, "", H.skill, Callable(), "ink", {glyph = "burst", fsize = T.T_PLAY + 2, snd = "none", meter_color = T.BRASS})
	skill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud["skill"] = skill
	var dodge = UI.button(ui, "", H.dodge, Callable(), "plain", {glyph = "dodge", fsize = T.T_PLAY + 2, snd = "none", meter_color = T.VERDI})
	dodge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud["dodge"] = dodge
	var attack = UI.button(ui, "Attack", H.attack, Callable(), "seal", {glyph = "sword", sub = ATTACK_SUB[int(g.profile.data.hero)], fsize = 26, snd = "none"})
	attack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud["attack"] = attack
	hud["skill_state"] = ""
	hud["dodge_state"] = ""
	refresh_hero()
	if not g.profile.data.get("hero_tutorial_seen", false):
		g.paused = true
		show_tutorial()
	else:
		maybe_coach()


func sync_held():
	## Shows which controls a finger is on (called whenever a touch is added or released).
	var hud = g.hud
	if hud.is_empty() or not hud.has("move_left"): return
	var acts = g.move_pointers.values()
	var map = {"move_left": "left", "move_right": "right", "skill": "skill", "dodge": "dodge", "attack": "attack", "tech": "tech"}
	for k in map:
		if not hud.has(k): continue
		var held = map[k] in acts
		var btn = hud[k]
		if btn.held != held:
			btn.held = held
			btn.queue_redraw()

func refresh_hero():
	var gm = g.battle.hero_game
	var h = gm.hero
	var hud = g.hud
	var bl = g.battle_labels
	if h.is_empty() or hud.is_empty(): return
	var t = int(g.battle.time)
	set_text(bl.time, "%d:%02d" % [t / 60, t % 60])
	var frac = clampf(h.hp / h.hp_max, 0.0, 1.0)
	hud.hp.color = T.VERDI if frac > 0.35 else T.SEAL
	hud.hp.set_value(frac, "%d / %d" % [maxf(0, h.hp), h.hp_max])
	var full = gm.ink >= 100.0
	hud.ink.set_value(clampf(gm.ink / 100.0, 0.0, 1.0), "Ready: tap %s" % gm.kit.skill.capitalize() if full else "Ink %d%%" % int(gm.ink))
	var duel = not gm.boss.is_empty() and gm.boss.hp > 0
	set_text(bl.enemy, ("Round %d of %d   %d foes" % [mini(gm.round_no, HeroBattle.ROUNDS), HeroBattle.ROUNDS, gm.foe_count()]) if not duel else "Round %d of %d   The duel" % [HeroBattle.ROUNDS, HeroBattle.ROUNDS])
	set_text(bl.score, "%s   Score %s   Perfect %d" % [hero_ui.get("tier_text", ""), g.fmt_num(gm.score), gm.stats.perfect])
	set_text(hud.kit_line, gm.kit_line())
	hud.kit_fill.set_value(clampf(gm.kit_frac(), 0.0, 1.0))
	var ready = gm.skill_ready()
	var sk = hud.skill
	var skname = gm.kit.skill.capitalize()
	_btn(sk, skname, "Ready" if ready else "%d%%" % int(gm.ink), false, 0.0, "verdi" if ready else "ink")
	var m = clampf(gm.ink / 100.0, 0.0, 1.0)
	if absf(sk.meter - m) > 0.005:
		sk.meter = m
		sk.queue_redraw()
	if hud.has("tech"):
		var tready = gm.technique_ready()
		_btn(hud.tech, gm.technique_name(), "Ready" if gm.tech_cd <= 0.0 else "%.0fs" % ceilf(gm.tech_cd), false, 0.0, "verdi" if tready else "plain")
		var tm = gm.technique_frac()
		if absf(hud.tech.meter - tm) > 0.005:
			hud.tech.meter = tm
			hud.tech.queue_redraw()
	var df = gm.dodge_frac()
	var sub = gm.kit.dodge.capitalize()
	match gm.hid:
		3: sub = "Hold"
		4: sub = "%d of %d" % [gm.charges, gm.max_charges]
		5: sub = "Tap to land" if gm.st == "air" else ("Ready" if gm.sol_cd <= 0.0 else "%.1fs" % gm.sol_cd)
	_btn(hud.dodge, gm.dodge_label().capitalize(), sub, false, 0.0, "plain")
	var dm = clampf(df, 0.0, 1.0)
	if absf(hud.dodge.meter - dm) > 0.005:
		hud.dodge.meter = dm
		hud.dodge.queue_redraw()
	var hint_text = gm.hint
	set_text(hud.hint, hint_text)
	hint_box.visible = hint_text != ""
	hud.boss_track.visible = duel
	if duel:
		hud.boss_fill.set_value(clampf(gm.boss.hp / gm.boss.hp_max, 0.0, 1.0))
		set_text(hud.boss_name, "The Blotted King   Phase %d" % gm.boss.bn)
	var btxt = banner_words(gm.banner) if gm.banner_t > 0.0 else ""
	if hud.banner.text != btxt:
		hud.banner.text = btxt
		# Fell's 1 reads as a capital I (docs/UI_DESIGN.md): a banner with a number is set in the bold sans instead
		var has_digit = false
		for ch in btxt:
			if ch >= "0" and ch <= "9": has_digit = true
		hud.banner.add_theme_font_override("font", T.font("bold" if has_digit else "display"))
	hud.banner.modulate = Color(1, 1, 1, clampf(gm.banner_t / 0.5, 0.0, 1.0))
	hud["boss_name"].visible = duel
	sync_held()

# ============================================================================================ boon draft
func show_draft():
	g.draft_shown = true
	g.release_hero_dodge()
	g.move_pointers.clear()
	var gm = g.battle.hero_game
	var m = modal("Choose a boon", "Round %d cleared. Pick one; it lasts for the rest of the trial." % gm.round_no, Vector2(1000, 560), "sparkle")
	var s = m.sheet
	var r: Rect2 = m.rect
	var cw = (r.size.x - 2 * 16.0) / 3.0
	for i in gm.draft.size():
		var bn = HeroBattle.BOONS[gm.draft[i]]
		var x = r.position.x + i * (cw + 16.0)
		var card = UI.box(s, Rect2(x, r.position.y + 84, cw, 340), "slip", "vellum")
		UI.chip(card, Vector2(14, 14), sent(bn.tag), "", "sunk", T.T_SMALL, 28.0)
		UI.label(card, bn.name, Rect2(14, 52, cw - 28, 40), T.T_HEAD, T.INK, "display")
		UI.para(card, bn.desc, Rect2(14, 100, cw - 30, 110), T.T_BODY, T.INK, "body")
		var owned = gm.boon(bn.id)
		if owned > 0: UI.chip(card, Vector2(14, 214), "Owned x%d" % owned, "check", "sunk", T.T_SMALL, 28.0)
		var tk = UI.button(card, "Take", Rect2(12, 250, cw - 30, 72), func(): g.pick_boon(i), "seal", {glyph = "plus", fsize = 22, snd = "confirm"})
		tk.name = "take_%d" % (i + 1)
	var owned_text = ""
	for bn in HeroBattle.BOONS:
		if gm.boon(bn.id) > 0: owned_text += "%s x%d    " % [bn.name, gm.boon(bn.id)]
	UI.label(s, "Boons so far: " + (owned_text if owned_text != "" else "none yet"), Rect2(r.position.x, r.position.y + 440, r.size.x, 26), T.T_BODY, T.INK_SOFT, "body")
	UI.label(s, "Health %d / %d" % [gm.hero.hp, gm.hero.hp_max], Rect2(r.position.x, r.position.y + 470, r.size.x, 26), T.T_BODY, T.VERDI_LO, "bold")

# ============================================================================================ Ink Trial result
func result_hero(reward: Dictionary):
	var b = g.battle
	var gm = b.hero_game
	var won = b.won
	var lvl_extra = 30.0 if int(reward.get("level_to", 1)) > int(reward.get("level_from", 1)) else 0.0
	var m = modal("The King is felled" if won else "The ink will rise again", ("Victory. Grade %s" % gm.grade()) if won else ("Felled in round %d of %d" % [mini(gm.round_no, HeroBattle.ROUNDS), HeroBattle.ROUNDS]), Vector2(960, 640 + lvl_extra), "crown" if won else "skull")
	var s = m.sheet
	var r: Rect2 = m.rect
	var mid = r.position.x + r.size.x * 0.5
	if won:
		var row = star_reveal(s, Vector2(mid - 250, r.position.y + 126), int(reward.stars), 56.0)
		if not UI.reduced():
			row.modulate.a = 0.0
			var tw = row.create_tween()
			tw.tween_interval(0.25)
			tw.tween_property(row, "modulate:a", 1.0, 0.2)
		var st = UI.stamp(s, "Grade " + gm.grade(), Vector2(mid + 230, r.position.y + 126), Vector2(220, 64), T.SEAL, -5.0, "", T.T_HEAD)
		UI.thump(st, 0.5)
	else:
		UI.para(s, "Learn the telegraphs. Come back stronger.", Rect2(r.position.x, r.position.y + 100, r.size.x, 60), T.T_LEAD, T.INK_SOFT, "italic")
	var ty = r.position.y + 196.0
	var gt = UI.tag(s, Rect2(mid - 250, ty, 230, 52), "+%d gold" % reward.gold, "coin", "vellum", T.T_LEAD + 2)
	var xt = UI.tag(s, Rect2(mid + 20, ty, 230, 52), "+%d hero xp" % reward.xp, "sparkle", "vellum", T.T_LEAD + 2)
	UI.rise(gt, 0.3)
	UI.rise(xt, 0.45)
	var best = int(g.profile.data.hero_trial.best[int(g.profile.data.hero)])
	var chips = [["Rounds %d of %d" % [gm.rounds_cleared, HeroBattle.ROUNDS], "flag"], ["%d foes" % b.kills, "skull"], ["%d:%02d" % [int(b.time) / 60, int(b.time) % 60], "hourglass"], ["Perfect dodges %d" % gm.stats.perfect, "dodge"], ["Hits taken %d" % gm.stats.hits_taken, "heart"]]
	var cx = r.position.x
	var cy = ty + 72.0
	for c in chips:
		var w = UI.chip_width(c[0], T.T_BODY, true)
		if cx + w > r.end.x:
			cx = r.position.x
			cy += 44.0
		UI.chip(s, Vector2(cx, cy), c[0], c[1], "sunk", T.T_BODY, 36.0)
		cx += w + 10.0
	cy += 48.0
	UI.label(s, "Score %s   Best %s" % [g.fmt_num(gm.score), g.fmt_num(best)], Rect2(r.position.x, cy, r.size.x, 32), T.T_LEAD, T.INK, "bold")
	cy += 38.0
	var texts = [HeroBattle.GOAL_TITLES[0], HeroBattle.FEAT_TEXT[gm.hid], HeroBattle.GOAL_TITLES[2]]
	for i in reward.goals:
		UI.icon(s, "check", Vector2(r.position.x + 14, cy + 14), 11, T.VERDI)
		UI.label(s, "Mastery: %s   +%d gold" % [texts[i], Profile.GOAL_GOLD[i]], Rect2(r.position.x + 34, cy, r.size.x - 40, 28), T.T_BODY, T.INK, "bold")
		cy += 30.0
	var lvh = level_strip(s, r, cy + 4.0, reward)
	UI.label(s, "Progress saved." if g.profile.save_error.is_empty() else g.profile.save_error, Rect2(r.position.x, r.end.y - 112, r.size.x, 26), T.T_BODY, T.INK_SOFT, "italic")
	var next = mini(30, b.stage_index + 1) if won else b.stage_index
	var by = r.end.y - 68.0
	UI.button(s, "Trial menu", Rect2(r.position.x, by, 200, 68), g.show_hero_trial, "plain", {snd = "tab"}).name = "trial_menu"
	UI.button(s, "Armory", Rect2(r.position.x + 214, by, 170, 68), g.show_armory, "plain", {glyph = "shield", snd = "tab"}).name = "to_armory"
	UI.button(s, "Next tier" if next != b.stage_index else "Again", Rect2(r.end.x - 330, by, 330, 68), func():
		g.hero_tier = next
		g.start_battle("Hero", next)
	, "seal", {glyph = "crown", fsize = 24, snd = "confirm"}).name = "next_battle"

func modal(title: String, subtitle: String, size: Vector2, icon_name: String = "") -> Dictionary:
	## Battle sheets cover any toast still on screen, so the two never fight over the same pixels.
	g.toast_box.hide()
	g.toast_time = 0.0
	return g.make_modal(title, subtitle, size, icon_name)

func place_lesson():
	## The guidance line wraps to at most two lines; the slip grows to fit rather than the text running off the screen.
	var l = g.battle_labels.lesson
	var w = T.font("bold").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, T.T_PLAY + 1).x
	var lines = 2 if w > 1100.0 else 1
	lesson_box.size = Vector2(1180, 18 + lines * 22)
	l.size = Vector2(1120, 18 + lines * 22)
	lesson_box.position = Vector2(50, 150)
