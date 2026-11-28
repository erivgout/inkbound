extends RefCounted
## Menu screens: camp, campaign map, stage briefing, play modes, special missions, records, settings, field guide, Ink Trial menu.
## `g` is the main scene (profile, navigation, battle start). Everything is built from the UI kit (scripts/ui/ui.gd).
const UI = preload("res://scripts/ui/ui.gd")
const T = preload("res://scripts/ui/tok.gd")
const Content = preload("res://scripts/content.gd")
const Chronicle = preload("res://scripts/chronicle.gd")
const BossRush = preload("res://scripts/boss_rush.gd")
const HeroBattle = preload("res://scripts/hero_battle.gd")
const Kit = preload("res://scripts/hero_kit.gd")
const Profile = preload("res://scripts/profile.gd")
const Art = preload("res://scripts/art.gd")
var g

func hero_name(i: int) -> String:
	return String(Content.HEROES[i][0]).capitalize()

func region_word(info: Dictionary) -> String:
	return String(info.short).capitalize()

func sentence(s: String) -> String:
	## "THE BASICS" -> "The basics"
	var l = s.to_lower()
	return l.substr(0, 1).to_upper() + l.substr(1)

func total_stars() -> int:
	var n = 0
	for v in g.profile.data.stars.values(): n += int(v)
	return n

func region_stars(region: int) -> int:
	var n = 0
	var first = Content.region_first(region)
	for k in Content.region_size(region): n += int(g.profile.data.stars.get(str(first + k), 0))
	return n

func upgrade_within_reach() -> bool:
	var gold = int(g.profile.data.gold)
	for u in Content.UPGRADES:
		if int(g.profile.data.upgrades[u[2]]) < 20 and g.profile.upgrade_price(u[2]) <= gold: return true
	return false

# ============================================================================================ camp
func camp():
	g.clear_screen("home")
	UI.game = g
	UI.rail(g, "camp")
	UI.purse(g, g.ui)
	UI.corner_buttons(g, g.ui)
	var id = mini(int(g.profile.data.unlocked_stage), Content.stage_count())
	var data = Content.stage(id)
	var info = Content.region_info(Content.region_of(id))
	UI.label(g.ui, "Inkbound", Rect2(172, 96, 480, 84), 76, T.INK, "display")
	UI.label(g.ui, "Paper Wars", Rect2(176, 178, 400, 40), 30, T.INK_SOFT, "italic")
	var card = UI.box(g.ui, Rect2(172, 262, 430, 212), "slip", "vellum", {stitched = true})
	var done = int(g.profile.data.stars.get(str(id), 0)) > 0
	UI.label(card, "Next battle" if not done else "Replay", Rect2(22, 16, 250, 24), T.T_BODY, T.INK_SOFT, "bold")
	UI.label(card, data.name, Rect2(22, 40, 390, 48), T.T_TITLE, T.INK, "display")
	var cx = 22.0
	for s in ["Stage %d" % id, sentence(info.name)]:
		var ch = UI.chip(card, Vector2(cx, 98), s, "flag" if s.begins_with("Stage") else "", "sunk")
		cx += ch.size.x + 8.0
	var c2 = UI.chip(card, Vector2(22, 138), "+%d gold" % data.reward, "coin", "sunk")
	if data.boss:
		UI.chip(card, Vector2(c2.position.x + c2.size.x + 8.0, 138), "Boss", "crown", "sunk")
	UI.button(g.ui, "March", Rect2(172, 492, 262, 84), func(): g.show_briefing(id), "seal", {icon = "sword", fsize = 28, snd = "confirm"})
	UI.button(g.ui, "Armory", Rect2(448, 492, 154, 84), g.show_armory, "plain", {icon = "shield", fsize = 20, snd = "tab"})
	if upgrade_within_reach():
		var t = UI.tag(g.ui, Rect2(172, 596, 380, 44), "Gold is ready to spend", "sparkle", "cloth", T.T_BODY)
		UI.rise(t, 0.4)

# ============================================================================================ map
func map():
	g.clear_screen("campaign")
	UI.game = g
	g.art.map_unlocked = int(g.profile.data.unlocked_stage)
	UI.frame(g, "Campaign", "map", "Tap an unlocked stage to read its orders.")
	var unlocked = int(g.profile.data.unlocked_stage)
	for region in Content.region_count():
		var info = Content.region_info(region)
		var x = Art.MAP_X0 + region * Art.MAP_COL
		var first = Content.region_first(region)
		var open_r = first <= unlocked
		var plate = UI.box(g.ui, Rect2(x + 2, Art.MAP_TOP + 3, 150, 50), "plate")
		UI.label(plate, region_word(info), Rect2(10, 3, 132, 24), T.T_SMALL, T.VELLUM_HI if open_r else T.MIST_LO, "bold")
		var got = region_stars(region)
		if open_r:
			UI.icon(plate, "star", Vector2(18, 38), 7, T.BRASS)
			UI.label(plate, "%d of %d" % [got, 3 * Content.region_size(region)], Rect2(30, 27, 110, 20), T.T_MICRO, T.MIST, "body")
		else:
			UI.icon(plate, "lock", Vector2(18, 38), 7, T.MIST_LO)
			UI.label(plate, "Locked", Rect2(30, 27, 110, 20), T.T_MICRO, T.MIST_LO, "body")
		for n in Content.region_size(region):
			var id = first + n
			var pos = Art.map_node_pos(region, n)
			var is_open = id <= unlocked
			var stars = int(g.profile.data.stars.get(str(id), 0))
			var boss = n == Content.region_size(region) - 1
			var look = "verdi" if stars > 0 else ("seal" if id == unlocked else "plain")
			var b = UI.button(g.ui, "%02d" % id, Rect2(pos, Art.MAP_NODE), func(): g.show_briefing(id), look, {fsize = 21, snd = "tap"})
			b.disabled = not is_open
			if boss: b.badge = "Boss"
			if is_open and stars >= 0:
				# stars live inside the node, under the number
				b.text = "%02d" % id
				var row = UI.stars(g.ui, pos + Vector2(10, 33), stars, 3, 15.0)
				row.mouse_filter = Control.MOUSE_FILTER_IGNORE
				if look == "plain" or look == "seal":
					row.tone = "vellum"
			elif not is_open:
				b.glyph = "lock"
			if id == unlocked and not UI.reduced():
				var halo = UI.box(g.ui, Rect2(pos - Vector2(5, 5), Art.MAP_NODE + Vector2(10, 10)), "halo", "vellum", {color = T.SEAL})
				var tw = halo.create_tween().set_loops()
				tw.tween_property(halo, "modulate:a", 0.15, 0.9).set_trans(Tween.TRANS_SINE)
				tw.tween_property(halo, "modulate:a", 1.0, 0.9).set_trans(Tween.TRANS_SINE)
	# the next-step strip
	var nid = mini(unlocked, Content.stage_count())
	var nd = Content.stage(nid)
	var strip = UI.box(g.ui, Rect2(150, 612, 1094, 92), "slip", "vellum")
	UI.label(strip, "Stage %d: %s" % [nid, nd.name], Rect2(24, 12, 600, 40), T.T_LEAD + 2, T.INK, "bold")
	UI.label(strip, "Stars: 1 for a win, 2 with the keep above 40%, 3 above 75%.", Rect2(24, 52, 650, 24), T.T_SMALL, T.INK_SOFT, "body")
	UI.button(strip, "Continue", Rect2(802, 12, 252, 64), func(): g.show_briefing(nid), "seal", {icon = "sword", fsize = 24, snd = "confirm"})
	var tot = UI.tag(strip, Rect2(612, 20, 170, 44), "%d / %d" % [total_stars(), 3 * Content.stage_count()], "star", "sunk", T.T_LEAD)
	tot.name = "star_total"

# ============================================================================================ briefing
func orders(data: Dictionary) -> String:
	match data.objective_kind:
		"survive": return "Protect your keep for %d seconds." % data.duration
		"break": return "Destroy every enemy structure. There is no stronghold to storm."
		"escort": return "Escort the supply wagon to the waystation. If it falls, you lose."
		"boss":
			if data.boss_key != "":
				return "Defeat %s." % Content.boss(data.boss_key).name.replace("The ", "the ") + ("" if data.boss_only else " Then destroy its stronghold.")
			return "Defeat the Gatekeeper and destroy its stronghold."
	if data.time_limit > 0.0: return "Destroy the enemy stronghold within %d seconds." % int(data.time_limit)
	return "Destroy the enemy stronghold. Protect your keep."

func briefing(id: int):
	g.chosen_stage = id
	var data = Content.stage(id)
	var m = g.make_modal("%s" % data.name, "Stage %d, %s" % [id, String(data.region).capitalize()] + (", boss stage" if data.boss else ""), Vector2(1040, 664), "flag")
	var s = m.sheet
	var r: Rect2 = m.rect
	var lw = 590.0
	var y = r.position.y + 84.0
	UI.label(s, "Orders", Rect2(r.position.x, y, 300, 24), T.T_BODY, T.SEAL, "bold")
	var o = UI.para(s, orders(data), Rect2(r.position.x, y + 24, lw, 52), T.T_LEAD, T.INK, "bold")
	var intel = UI.para(s, data.intel, Rect2(r.position.x, y + 76, lw, 44), T.T_BODY, T.INK_SOFT, "body")
	y += 128.0
	UI.label(s, "Expect", Rect2(r.position.x, y, 200, 24), T.T_BODY, T.SEAL, "bold")
	var cx = r.position.x
	var cy = y + 28.0
	for nm in Content.stage_expect(id):
		var word = String(nm).capitalize() if String(nm) == String(nm).to_upper() else String(nm)
		var w = UI.chip_width(word, T.T_SMALL, false)
		if cx + w > r.position.x + lw:
			cx = r.position.x
			cy += 38.0
		UI.chip(s, Vector2(cx, cy), word, "", "sunk")
		cx += w + 8.0
	y = cy + 46.0
	if not data.new.is_empty():
		UI.label(s, "New this stage", Rect2(r.position.x, y, 300, 24), T.T_BODY, T.SEAL, "bold")
		var text = ""
		for line in data.new: text += (" " if text == "" else "\n") + line
		var np = UI.para(s, text.strip_edges(), Rect2(r.position.x, y + 24, lw, 20 * data.new.size() + 8), T.T_SMALL, T.INK, "body")
		y += 28.0 + (np.get_line_count() * 21.0) + 8.0
	var rules = Content.stage_rules(id)
	if not rules.is_empty():
		var rx = r.position.x
		for rule in rules:
			var rw = UI.chip_width(rule, T.T_SMALL, true)
			UI.chip(s, Vector2(rx, y), rule, "warning", "sunk")
			rx += rw + 8.0
		y += 42.0
	UI.para(s, data.lesson, Rect2(r.position.x, y, lw, 56), T.T_SMALL, T.INK_SOFT, "body")
	# right column: reward, stars, army
	var rcx = r.position.x + lw + 28.0
	var rw2 = r.end.x - rcx
	var side = UI.box(s, Rect2(rcx, r.position.y + 84, rw2, 380), "slip", "sunk", {lift = 0.0})
	UI.label(side, "Reward", Rect2(18, 12, 200, 24), T.T_BODY, T.INK_SOFT, "bold")
	var bonus = Content.finale_bonus(id) if Content.is_finale(id) and g.profile.data.stars.get(str(id), 0) == 0 else 0
	UI.tag(side, Rect2(14, 40, 190, 44), "%d gold" % data.reward, "coin", "vellum", T.T_LEAD)
	if bonus > 0: UI.chip(side, Vector2(14, 92), "+%d first clear" % bonus, "sparkle", "vellum")
	var rows = [["Win", 1], ["Keep above 40%", 2], ["Keep above 75%", 3]]
	var best = int(g.profile.data.stars.get(str(id), 0))
	for i in 3:
		var yy = 140.0 + i * 36.0
		UI.stars(side, Vector2(18, yy), i + 1, i + 1, 24.0)
		UI.label(side, rows[i][0], Rect2(112, yy + 1, rw2 - 130, 26), T.T_SMALL, T.INK, "body")
	UI.label(side, "Best so far: %d of 3" % best, Rect2(18, 252, rw2 - 30, 24), T.T_SMALL, T.INK_SOFT, "body")
	var hid = int(g.profile.data.hero)
	var seat = UI.box(side, Rect2(14, 282, 92, 88), "seat")
	g.preview(Vector2(60, 362), Content.HEROES[hid][2], 0.55, true, side, hid)
	UI.label(side, hero_name(hid), Rect2(114, 292, rw2 - 124, 28), T.T_LEAD, T.INK, "bold")
	var hlv = int(g.profile.data.hero_levels[hid])
	UI.label(side, "Level %d   Army %d of 6
%d of %d abilities" % [hlv, g.profile.data.deck.size(), Kit.count(hid, hlv), Kit.LEVELS.size()], Rect2(114, 322, rw2 - 124, 44), T.T_SMALL, T.INK_SOFT, "body", HORIZONTAL_ALIGNMENT_LEFT, true).name = "briefing_hero"
	var by = r.end.y - 68.0
	UI.button(s, "Back", Rect2(r.position.x, by, 130, 64), g.close_modal, "plain", {snd = "back"})
	UI.button(s, "Army", Rect2(r.position.x + 146, by, 150, 64), func(): g.tab = "UNITS"; g.page = 0; g.show_armory(), "plain", {icon = "shield", snd = "tab"})
	UI.button(s, "Chronicle", Rect2(r.position.x + 312, by, 180, 64), func(): g.show_chronicle("", Chronicle.first_foe_of_stage(id), id), "plain", {icon = "book", snd = "tab"})
	UI.button(s, "March", Rect2(rcx, by, rw2, 64), func(): g.start_battle("Campaign", id), "seal", {icon = "sword", fsize = 26, snd = "confirm"})

# ============================================================================================ modes
func modes():
	g.clear_screen("modes")
	UI.frame(g, "Modes", "modes", "Every mode pays gold and experience to your lead hero. The campaign pays best.")
	var rush_open = BossRush.unlocked(g.profile)
	var items = [
		{"key": "Quick", "name": "Quick", "icon": "bolt", "text": "Faster ink, a weaker keep. Straight into the fight.", "kind": 0, "hero": false, "best": "Best: stage %d", "act": func(): g.start_battle("Quick", mini(int(g.profile.data.unlocked_stage), Content.GENERIC_CAP))},
		{"key": "Hell", "name": "Hell", "icon": "skull", "text": "The waves never stop. How long can the army hold?", "kind": 3, "hero": false, "best": "Best: wave %d", "act": func(): g.start_battle("Hell", mini(int(g.profile.data.unlocked_stage), Content.GENERIC_CAP))},
		{"key": "Special", "name": "Special", "icon": "burst", "text": "Sky raids, a lightning rush or a timed last stand.", "kind": 8, "hero": false, "best": "Best: stage %d", "act": show_special},
		{"key": "Hero", "name": "Ink Trial", "icon": "crown", "text": "One hero, five rounds and a duel with the Blotted King.", "kind": 0, "hero": true, "best": "Best: tier %d", "act": hero_trial},
		{"key": "Rush", "name": "Boss Rush", "icon": "hammer", "text": "Every boss you have beaten, back to back.", "kind": 14, "hero": false, "best": "Best: %d bosses", "act": g.show_rush_menu},
	]
	var cw = 206.0
	for i in items.size():
		var it = items[i]
		var x = T.CONTENT.position.x + i * (cw + 16.0)
		var y = 100.0
		var locked = it.key == "Rush" and not rush_open
		var card = UI.box(g.ui, Rect2(x, y, cw, 590), "slip", "vellum", {locked = locked})
		var seat = UI.box(card, Rect2(12, 12, cw - 28, 214), "seat", "vellum", {locked = locked})
		var hid = int(g.profile.data.hero)
		if it.key == "Hero":
			g.preview(Vector2(x + cw * 0.5 - 8, y + 200), Content.HEROES[hid][2], 1.55, true, g.ui, hid)
		elif it.key == "Rush":
			g.rush_ui.boss_portrait(int(BossRush.boss_stages()[0]), Vector2(x + cw * 0.5 - 8, y + 204), 136.0, locked)
		else:
			g.preview(Vector2(x + cw * 0.5 - 8, y + 190), Content.unit(it.kind).kind, 1.35, false, g.ui, -1, 2)
		UI.label(card, it.name, Rect2(14, 236, cw - 30, 42), T.T_HEAD, T.INK, "display")
		UI.para(card, it.text, Rect2(14, 284, cw - 34, 110), T.T_BODY, T.INK_SOFT, "body")
		var rec_key = "Rush" if it.key == "Rush" else it.key
		var best = int(g.profile.data.records.get(rec_key, 0))
		if locked:
			UI.chip(card, Vector2(14, 410), "Beat %d bosses" % BossRush.MIN_BOSSES, "lock", "sunk")
		elif it.key == "Rush":
			UI.chip(card, Vector2(14, 410), "%d bosses ready" % BossRush.lineup(g.profile).size(), "check", "sunk")
		else:
			UI.chip(card, Vector2(14, 410), (it.best % best) if best > 0 else "No record yet", "star" if best > 0 else "", "sunk")
		var open_label = "Play"
		if it.key == "Rush": open_label = "Open" if not rush_open else "Play"
		if it.key == "Special": open_label = "Choose"
		var act: Callable = it.act
		var pb = UI.button(card, open_label, Rect2(14, 500, cw - 34, 72), act, "seal" if i == 0 else "ink", {icon = it.icon, fsize = 22, snd = "confirm"})
		pb.name = "play_" + String(it.key).to_lower()

func show_special():
	var m = g.make_modal("A twist in the tale", "Choose a special mission.", Vector2(860, 560), "burst")
	var rows = [["Sky raid", "Fliers attack. Bring archers and anti-air.", "wings"], ["Rush", "Double movement and ink for everyone.", "bolt"], ["Last stand", "Survive for two minutes.", "hourglass"]]
	var r: Rect2 = m.rect
	for i in 3:
		var y = r.position.y + 92.0 + i * 96.0
		var b = UI.button(m.sheet, rows[i][0], Rect2(r.position.x, y, r.size.x, 84), func(): g.start_battle("Special", i + 1), "ink", {icon = rows[i][2], sub = rows[i][1], fsize = 24, snd = "confirm"})
		b.name = "special_%d" % (i + 1)
	UI.button(m.sheet, "Back", Rect2(r.position.x, r.end.y - 60, 160, 60), g.close_modal, "plain", {snd = "back"})

# ============================================================================================ records
func records():
	g.clear_screen("records")
	var rect = UI.frame(g, "Records", "records", "Saved on this device. No account needed.")
	var chron = Chronicle.progress(g.profile)
	var stats = [["Battles won", str(g.profile.data.wins), "flag", -1.0], ["Enemies defeated", str(g.profile.data.kills), "skull", -1.0], ["Campaign stars", "%d / %d" % [total_stars(), 3 * Content.stage_count()], "star", float(total_stars()) / (3 * Content.stage_count())], ["Chronicle entries", "%d / %d" % [chron[0], chron[1]], "book", float(chron[0]) / maxf(1.0, float(chron[1]))]]
	var page = UI.box(g.ui, rect, "page")
	var cw = (rect.size.x - 60 - 3 * 14) / 4.0
	for i in 4:
		var x = rect.position.x + 28 + i * (cw + 14)
		var card = UI.box(g.ui, Rect2(x, rect.position.y + 28, cw, 156), "slip", "vellum")
		UI.icon(card, stats[i][2], Vector2(34, 36), 18, T.BRASS if stats[i][2] == "star" else T.VERDI)
		UI.label(card, stats[i][0], Rect2(62, 20, cw - 70, 30), T.T_BODY, T.INK_SOFT, "bold")
		UI.label(card, stats[i][1], Rect2(18, 58, cw - 30, 54), T.T_DISPLAY - 4, T.INK, "bold")
		if stats[i][3] >= 0.0:
			var gg = UI.gauge(card, Rect2(18, 118, cw - 44, 24), T.VERDI, "", {on_cloth = true, show_trail = false, ticks = 10})
			gg.set_value(stats[i][3])
	UI.label(g.ui, "Personal bests", Rect2(rect.position.x + 30, rect.position.y + 212, 400, 36), T.T_HEAD, T.INK, "display")
	var modes = ["Campaign", "Quick", "Hell", "Special", "Hero", "Rush"]
	var icons = ["flag", "bolt", "skull", "burst", "crown", "hammer"]
	var bw = (rect.size.x - 60 - 5 * 14) / 6.0
	for i in 6:
		var mode = modes[i]
		var x = rect.position.x + 28 + i * (bw + 14)
		var card = UI.box(g.ui, Rect2(x, rect.position.y + 262, bw, 150), "slip", "vellum")
		UI.icon(card, icons[i], Vector2(bw * 0.5, 30), 16, T.VERDI)
		UI.label(card, "Boss Rush" if mode == "Rush" else ("Ink Trial" if mode == "Hero" else mode), Rect2(8, 50, bw - 16, 28), T.T_BODY, T.INK, "bold", HORIZONTAL_ALIGNMENT_CENTER)
		var unit_word = "Wave" if mode == "Hell" else ("Tier" if mode == "Hero" else ("Bosses" if mode == "Rush" else "Stage"))
		var v = int(g.profile.data.records.get(mode, 0))
		UI.label(card, str(v) if v > 0 else "None yet", Rect2(8, 76, bw - 16, 36), T.T_HEAD if v > 0 else T.T_BODY, T.INK if v > 0 else T.INK_SOFT, "bold", HORIZONTAL_ALIGNMENT_CENTER)
		if v > 0: UI.label(card, unit_word.to_lower(), Rect2(8, 114, bw - 16, 24), T.T_SMALL, T.INK_SOFT, "body", HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(g.ui, "Ink Trial bests", Rect2(rect.position.x + 30, rect.position.y + 424, 400, 36), T.T_HEAD, T.INK, "display")
	for i in 6:
		var hx = rect.position.x + 28 + i * (bw + 14)
		var hc = UI.box(g.ui, Rect2(hx, rect.position.y + 464, bw, 70), "slip", "vellum")
		UI.label(hc, hero_name(i), Rect2(10, 6, bw - 20, 26), T.T_BODY, T.INK, "bold")
		UI.label(hc, "Best %s" % g.fmt_num(int(g.profile.data.hero_trial.best[i])), Rect2(10, 34, bw - 20, 26), T.T_SMALL, T.INK_SOFT, "body")
	UI.para(g.ui, "Replay cleared stages for gold and better stars. Records only count finished battles.", Rect2(rect.position.x + 30, rect.end.y - 56, 900, 36), T.T_BODY, T.INK_SOFT, "italic")

# ============================================================================================ settings and help
func settings():
	var m = g.make_modal("Settings", "Works offline. Saved on this device.", Vector2(860, 500), "gear")
	var r: Rect2 = m.rect
	var keys = ["sound", "music", "haptics", "low_fx"]
	var names = ["Sound effects", "Music", "Vibration", "Reduced effects"]
	var icons = ["sound", "music", "vibe", "sparkle"]
	var hints = ["Taps, battle and alerts", "Camp and battle themes", "Feel hits and results", "Calmer screens and less motion"]
	for i in 4:
		var key = keys[i]
		var on = bool(g.profile.data.settings[key])
		var b = UI.button(m.sheet, names[i], Rect2(r.position.x + (i % 2) * (r.size.x / 2.0 + 6.0), r.position.y + 92 + (i / 2) * 112, r.size.x / 2.0 - 6.0, 98), func():
			g.profile.data.settings[key] = not g.profile.data.settings[key]
			g.profile.save()
			g.apply_audio_settings()
			g.show_settings()
		, "verdi" if on else "plain", {icon = icons[i], sub = ("On: " if on else "Off: ") + hints[i], fsize = 21, snd = "tap"})
		b.name = "setting_" + key
	UI.para(m.sheet, "Inkbound: Paper Wars, version %s. Original art, music and sound. Built with Godot." % str(ProjectSettings.get_setting("application/config/version", "")), Rect2(r.position.x, r.position.y + 326, r.size.x, 40), T.T_BODY, T.INK_SOFT, "body")
	UI.button(m.sheet, "Done", Rect2(r.end.x - 250, r.end.y - 64, 250, 64), g.close_modal, "seal", {snd = "back"})

func help():
	var m = g.make_modal("Field guide", "The short version.", Vector2(1120, 640), "help")
	var r: Rect2 = m.rect
	var cols = [
		["Battle", "swords", ["Ink buys troops and spells. Gold buys permanent upgrades.", "Tap the field to aim the ballista and area spells. Swipe to scout.", "Archers, mages and flyers can hit air units.", "Speed runs 1x to 3x and slows to 1x when a warning appears."]],
		["Campaign", "map", ["42 stages in 7 regions, each with its own hazard.", "Goals vary: destroy the keep, survive, break structures, escort the wagon or beat the clock.", "Bosses mark the ground first. Step out, then hit them while exposed.", "Replay stages for gold and a better star rating."]],
		["Modes", "crown", ["Quick, Hell and Special pay a share of campaign gold.", "Ink Trial: one hero, five rounds, the Blotted King. Dodge red zones and fill ink.", "Boss Rush: beaten bosses back to back. Cash out between fights.", "The Chronicle explains everything you meet."]],
	]
	var cw = (r.size.x - 2 * 18) / 3.0
	for i in 3:
		var col = UI.box(m.sheet, Rect2(r.position.x + i * (cw + 18), r.position.y + 84, cw, 404), "slip", "vellum", {lift = 0.0, stitched = true})
		UI.icon(col, cols[i][1], Vector2(34, 34), 18, T.VERDI)
		UI.label(col, cols[i][0], Rect2(62, 12, cw - 70, 40), T.T_HEAD, T.INK, "display")
		var y = 66.0
		for line in cols[i][2]:
			var p = UI.para(col, line, Rect2(16, y, cw - 32, 90), T.T_BODY, T.INK, "body")
			y += maxf(2, p.get_line_count()) * 22.0 + 12.0
	UI.button(m.sheet, "Replay first-battle guide", Rect2(r.position.x, r.end.y - 62, 330, 62), func(): g.profile.data.tutorial_seen = false; g.profile.data["hero_tutorial_seen"] = false; g.profile.save(); g.close_modal(); g.toast("The guide returns in your next battle."), "plain", {icon = "help", fsize = 18, snd = "tap"})
	UI.button(m.sheet, "Got it", Rect2(r.end.x - 250, r.end.y - 62, 250, 62), g.close_modal, "seal", {snd = "back"})

# ============================================================================================ Ink Trial menu
func hero_trial():
	g.clear_screen("hero_trial")
	var rect = UI.frame(g, "Ink Trial", "modes", "One hero, five rounds and the Blotted King.")
	var h = int(g.profile.data.hero)
	var kit = HeroBattle.KITS[h]
	var trial = g.profile.data.hero_trial
	g.hero_tier = clampi(g.hero_tier, 1, g.profile.hero_tier_unlocked())
	var page = UI.box(g.ui, rect, "page")
	var px = rect.position.x + 24
	# hero picker
	var hw = (rect.size.x - 48 - 5 * 10) / 6.0
	for i in 6:
		var x = px + i * (hw + 10)
		var sel = i == h
		var b = UI.button(g.ui, "", Rect2(x, rect.position.y + 20, hw, 88), func():
			g.profile.data.hero = i
			g.profile.save()
			g.show_hero_trial()
		, "plain", {selected = sel, snd = "tap"})
		b.name = "pick_hero_%d" % i
		g.preview(Vector2(x + 30, rect.position.y + 98), Content.HEROES[i][2], 0.46, true, g.ui, i)
		UI.label(g.ui, hero_name(i), Rect2(x + 58, rect.position.y + 28, hw - 62, 26), T.T_BODY, T.INK, "bold")
		UI.label(g.ui, "Level %d" % g.profile.data.hero_levels[i], Rect2(x + 58, rect.position.y + 54, hw - 62, 22), T.T_SMALL, T.INK_SOFT, "body")
		UI.label(g.ui, "Best %s" % g.fmt_num(int(trial.best[i])), Rect2(x + 58, rect.position.y + 76, hw - 62, 22), T.T_SMALL, T.VERDI_LO, "bold")
	var top = rect.position.y + 124
	var hgt = rect.size.y - 124 - 22
	# left: the hero
	var left = UI.box(g.ui, Rect2(px, top, 286, hgt), "seat")
	g.preview(Vector2(px + 143, top + hgt - 34), Content.HEROES[h][2], 2.3, true, g.ui, h)
	UI.label(g.ui, kit.name.capitalize(), Rect2(px + 16, top + 10, 260, 50), T.T_TITLE, T.INK, "display")
	UI.label(g.ui, Content.HEROES[h][1], Rect2(px + 18, top + 56, 260, 24), T.T_BODY, T.INK_SOFT, "italic")
	UI.label(g.ui, "Level %d, %d clears" % [g.profile.data.hero_levels[h], trial.clears[h]], Rect2(px + 18, top + 82, 260, 24), T.T_SMALL, T.INK_SOFT, "body")
	var hlv = int(g.profile.data.hero_levels[h])
	var learned = Kit.unlocked(h, hlv)
	var names: Array = []
	for e in learned: names.append(e.name)
	var nxt = Kit.next(h, hlv)
	var ab_text = (", ".join(names) if not names.is_empty() else "None yet") + ("." if not names.is_empty() else ".")
	UI.label(g.ui, "Abilities %d of %d" % [learned.size(), Kit.LEVELS.size()], Rect2(px + 18, top + 110, 260, 24), T.T_SMALL, T.VERDI_LO, "bold")
	UI.para(g.ui, ab_text, Rect2(px + 18, top + 132, 256, 44), T.T_SMALL, T.INK, "body").name = "trial_abilities"
	if not nxt.is_empty():
		UI.label(g.ui, "Next at level %d: %s" % [nxt.level, nxt.name], Rect2(px + 18, top + 178, 260, 22), T.T_SMALL, T.INK_SOFT, "body")
	# middle: how it fights
	var mx = px + 300
	var rows = [["sword", "Attack", kit.attack], ["dodge", "Dodge: " + kit.dodge.capitalize(), kit.dodge_help], ["burst", "Skill: " + kit.skill.capitalize(), kit.skill_help + " Fill the ink gauge by landing hits and dodging at the last moment."], ((["sparkle", "Ability: " + Kit.active(h).name, Kit.trial_text(Kit.active(h)) + " Button beside Skill."] if Kit.has_active(h, int(g.profile.data.hero_levels[h])) else ["warning", "The trial", "Foes pour from both gates and every attack shows a red zone first. Take a boon between rounds. Defeat the Blotted King in round five."]))]
	var ry = top
	for i in rows.size():
		UI.icon(g.ui, rows[i][0], Vector2(mx + 18, ry + 20), 15, T.VERDI)
		UI.label(g.ui, rows[i][1], Rect2(mx + 44, ry + 2, 330, 28), T.T_LEAD, T.INK, "bold")
		var p = UI.para(g.ui, rows[i][2], Rect2(mx + 44, ry + 32, 332, 90), T.T_SMALL, T.INK_SOFT, "body")
		ry += 32 + maxf(1, p.get_line_count()) * 20.0 + 16
	# right: mastery, tier, enter
	var rx = mx + 396
	var rw = rect.end.x - 24 - rx
	var texts = [HeroBattle.GOAL_TITLES[0], HeroBattle.FEAT_TEXT[h], HeroBattle.GOAL_TITLES[2]]
	var goals = UI.box(g.ui, Rect2(rx, top, rw, 188), "slip", "vellum", {lift = 0.0, stitched = true})
	UI.label(goals, "Mastery", Rect2(16, 8, 200, 28), T.T_LEAD, T.INK, "display")
	for i in 3:
		var y2 = 42.0 + i * 46.0
		var done = (int(trial.goals[h]) & (1 << i)) != 0
		UI.icon(goals, "check" if done else "target", Vector2(26, y2 + 14), 11, T.VERDI if done else T.INK_SOFT)
		UI.label(goals, texts[i], Rect2(46, y2, rw - 160, 44), T.T_SMALL, T.INK_SOFT if done else T.INK, "body", HORIZONTAL_ALIGNMENT_LEFT, true)
		UI.tag(goals, Rect2(rw - 106, y2 + 2, 96, 30), "+%d" % Profile.GOAL_GOLD[i], "coin", "sunk", T.T_SMALL)
	var unlocked = g.profile.hero_tier_unlocked()
	UI.label(g.ui, "Tier", Rect2(rx + 4, top + 202, 80, 30), T.T_LEAD, T.INK, "display")
	var tb = UI.round_button(g.ui, "chev_l", Vector2(rx + 34, top + 266), 60, func(): g.hero_tier = maxi(1, g.hero_tier - 1); g.show_hero_trial(), "plain", {snd = "page"})
	tb.disabled = g.hero_tier <= 1
	UI.label(g.ui, "%d" % g.hero_tier, Rect2(rx + 68, top + 232, 80, 70), T.T_DISPLAY, T.INK, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	var tn = UI.round_button(g.ui, "chev_r", Vector2(rx + 182, top + 266), 60, func(): g.hero_tier = mini(unlocked, g.hero_tier + 1); g.show_hero_trial(), "plain", {snd = "page"})
	tn.disabled = g.hero_tier >= unlocked
	var scales = HeroBattle.tier_scales(g.hero_tier)
	UI.label(g.ui, "Foes +%d%% health, +%d%% damage" % [roundi((scales[0] - 1.0) * 100.0), roundi((scales[1] - 1.0) * 100.0)], Rect2(rx + 4, top + 306, rw, 24), T.T_SMALL, T.INK, "bold")
	UI.label(g.ui, "Win a tier to open the next (%d of 30)." % unlocked, Rect2(rx + 4, top + 330, rw, 24), T.T_SMALL, T.INK_SOFT, "body")
	UI.label(g.ui, "Best score %s" % g.fmt_num(int(trial.best[h])), Rect2(rx + 4, top + 358, rw, 28), T.T_BODY, T.INK, "bold")
	UI.button(g.ui, "Enter the arena", Rect2(rx, top + hgt - 78, rw, 78), func(): g.start_battle("Hero", g.hero_tier), "seal", {icon = "crown", fsize = 24, snd = "confirm"}).name = "enter_arena"
