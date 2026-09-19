extends Control
const Content = preload("res://scripts/content.gd")
const Profile = preload("res://scripts/profile.gd")
const Battle = preload("res://scripts/battle.gd")
const Art = preload("res://scripts/art.gd")
const INK = Color("292f2d")
const MUTED = Color("777966")
const PAPER = Color("f1ebdc")
const LIGHT = Color("fbf7ec")
const RUST = Color("d76540")
const SAGE = Color("548879")
const BORDER = Color("c9c2ae")
var body_font = preload("res://assets/fonts/body.ttf")
var bold_font = preload("res://assets/fonts/bold.ttf")
var display_font = preload("res://assets/fonts/display.ttf")
var profile = Profile.new()
var art
var ui: Control
var overlay: Control
var screen = "home"
var tab = "UNITS"
var page = 0
var selected_role = 0
var selected_hero = 0
var chosen_stage = 1
var battle
var paused = false
var camera_x = 0.0
var follow_hero = false
var aim_x = 700.0
var accumulator = 0.0
var ui_timer = 0.0
var battle_labels: Dictionary = {}
var unit_buttons: Dictionary = {}
var skill_buttons: Dictionary = {}
var move_pointers: Dictionary = {}
var drag_start = Vector2.ZERO
var drag_camera = 0.0
var drag_id = -2
var result_paid = false
var toast_label: Label
var toast_time = 0.0
var audio_players: Array = []
var music: AudioStreamPlayer
var sounds: Dictionary = {}

func _ready():
	if "--capture" in OS.get_cmdline_user_args():
		profile.path = "user://preview_profile.json"
		profile.data = profile.defaults()
		profile.data.tutorial_seen = true
	get_tree().auto_accept_quit = false
	var theme_data = Theme.new()
	theme_data.default_font = body_font
	theme_data.default_font_size = 18
	theme = theme_data
	art = Art.new()
	add_child(art)
	ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	toast_label = Label.new()
	toast_label.position = Vector2(310, 637)
	toast_label.size = Vector2(660, 48)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast_label.add_theme_color_override("font_color", LIGHT)
	toast_label.add_theme_stylebox_override("normal", style(INK))
	toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_label.z_index = 50
	add_child(toast_label)
	toast_label.hide()
	setup_audio()
	show_home()
	if "--battle-preview" in OS.get_cmdline_user_args():
		start_battle("Quick", 1)
		for i in 4:
			battle.add_unit(Content.unit(i), 0, 370 + i * 92)
			battle.add_unit(Content.unit(i), 1, 910 + i * 58)
		battle.deploy_hero()
		battle.hero_unit().x = 650
	if "--capture" in OS.get_cmdline_user_args():
		await get_tree().create_timer(1.5).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/preview.png")
		_exit_tree()
		await get_tree().create_timer(0.2).timeout
		get_tree().quit()

func style(color: Color, border: Color = Color.TRANSPARENT, radius: int = 5) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = border
	s.set_border_width_all(1 if border.a > 0 else 0)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 12
	s.content_margin_right = 12
	return s

func panel(rect: Rect2, color: Color = LIGHT, parent: Control = null, border: Color = BORDER) -> Panel:
	var p = Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", style(color, border))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(parent if parent != null else ui).add_child(p)
	return p

func label_text(text: String, rect: Rect2, font_size: int = 18, color: Color = INK, font = null, parent: Control = null) -> Label:
	var l = Label.new()
	l.text = text
	l.position = rect.position
	l.size = rect.size
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	if font != null: l.add_theme_font_override("font", font)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(parent if parent != null else ui).add_child(l)
	return l

func button(text: String, rect: Rect2, action: Callable, color: Color = LIGHT, parent: Control = null, font_size: int = 18) -> Button:
	var b = Button.new()
	b.text = text
	b.position = rect.position
	b.size = rect.size
	b.add_theme_font_override("font", bold_font)
	b.add_theme_font_size_override("font_size", font_size)
	var dark = color == INK or color == RUST or color == SAGE
	b.add_theme_color_override("font_color", LIGHT if dark else INK)
	b.add_theme_color_override("font_hover_color", LIGHT if dark else INK)
	b.add_theme_color_override("font_pressed_color", LIGHT)
	b.add_theme_color_override("font_disabled_color", Color("aaa691"))
	b.add_theme_stylebox_override("normal", style(color, INK if dark else BORDER))
	b.add_theme_stylebox_override("hover", style(color.lightened(0.07), INK))
	b.add_theme_stylebox_override("pressed", style(SAGE, INK))
	b.add_theme_stylebox_override("disabled", style(Color("e1dccb"), BORDER))
	b.add_theme_stylebox_override("focus", style(Color(0, 0, 0, 0), RUST))
	b.focus_mode = Control.FOCUS_NONE
	if action.is_valid():
		b.pressed.connect(func():
			play_sound("click")
			action.call_deferred()
		)
	(parent if parent != null else ui).add_child(b)
	return b

func preview(pos: Vector2, kind: String, scale_value: float = 1.0, hero: bool = false, parent: Control = null):
	var a = Art.new()
	a.screen = "portraits"
	a.portraits = [{"pos": pos, "kind": kind, "scale": scale_value, "hero": hero}]
	(parent if parent != null else ui).add_child(a)

func clear_screen(next_screen: String):
	for child in ui.get_children():
		ui.remove_child(child)
		child.queue_free()
	overlay = null
	screen = next_screen
	art.screen = next_screen
	art.portraits.clear()
	move_pointers.clear()
	paused = false

func header(section: String):
	label_text("I / W", Rect2(38, 22, 80, 40), 24, INK, display_font)
	label_text("INKBOUND", Rect2(132, 21, 220, 25), 17, INK, bold_font)
	label_text(section, Rect2(132, 46, 450, 20), 11, MUTED, bold_font)
	label_text("●  %s" % str(int(profile.data.gold)), Rect2(998, 25, 138, 34), 21, INK, bold_font)
	button("?", Rect2(1145, 22, 48, 44), show_help, LIGHT, null, 22)
	button("≡", Rect2(1203, 22, 42, 44), show_settings, LIGHT, null, 24)
	panel(Rect2(38, 85, 1204, 1), BORDER, null, Color.TRANSPARENT)

func footer(active: String):
	panel(Rect2(0, 649, 1280, 71), PAPER, null, Color.TRANSPARENT)
	panel(Rect2(38, 648, 1204, 1), BORDER, null, Color.TRANSPARENT)
	var names = ["CAMP", "CAMPAIGN", "ARMORY", "PLAY MODES", "RECORDS"]
	var actions = [show_home, show_campaign, show_armory, show_modes, show_records]
	for i in names.size():
		button(names[i], Rect2(38 + i * 244, 661, 228, 46), actions[i], INK if active == names[i] else PAPER, null, 14)

func show_home():
	clear_screen("home")
	header("THE CHRONICLES OF A PAPER KINGDOM")
	label_text("A SMALL ARMY. A GREAT BIG WAR.", Rect2(58, 139, 580, 30), 14, RUST, bold_font)
	label_text("Every legend\nstarts with\na little ink.", Rect2(54, 179, 680, 244), 61, INK, display_font)
	label_text("Raise your army. Rally your hero.\nWrite the next chapter of the kingdom.", Rect2(60, 438, 550, 60), 20, MUTED)
	button("TO THE FRONT    →", Rect2(60, 531, 324, 68), show_campaign, RUST, null, 20)
	button("Visit armory", Rect2(400, 531, 198, 68), show_armory, LIGHT, null, 17)
	label_text("CHAPTER %02d   /   %s" % [mini(5, (int(profile.data.unlocked_stage) - 1) / 6 + 1), Content.REGIONS[mini(4, (int(profile.data.unlocked_stage) - 1) / 6)]], Rect2(668, 601, 550, 25), 12, MUTED, bold_font)
	footer("CAMP")

func show_campaign():
	clear_screen("campaign")
	header("CAMPAIGN / THE LONG WAY HOME")
	label_text("A kingdom worth fighting for.", Rect2(40, 106, 1000, 56), 36, INK, display_font)
	label_text("30 battles. Five frontiers. One very determined army.", Rect2(43, 166, 970, 30), 17, MUTED)
	for region in 5:
		var x = 110 + region * 242
		label_text("0%d / %s" % [region + 1, ["PAPER", "BRAMBLE", "ASH", "FROST", "HOLLOW"][region]], Rect2(x - 58, 210, 220, 28), 14, MUTED, bold_font)
		for n in 6:
			var id = region * 6 + n + 1
			var pos = Vector2(x + (n % 2) * 90 - 25, 235 + n * 57)
			var unlocked = id <= profile.data.unlocked_stage
			var stars = int(profile.data.stars.get(str(id), 0))
			var title = "%02d" % id
			var b = button(title, Rect2(pos, Vector2(54, 48)), func(): show_briefing(id), SAGE if stars > 0 else (RUST if id == profile.data.unlocked_stage else LIGHT), null, 17)
			b.disabled = not unlocked
			if stars > 0: label_text("★".repeat(stars), Rect2(pos.x + 59, pos.y + 11, 58, 25), 12, RUST)
	label_text("Tap a numbered outpost to prepare for battle. Replay cleared stages to earn gold and improve your stars.", Rect2(43, 601, 1190, 32), 14, MUTED)
	footer("CAMPAIGN")

func make_modal(title: String, subtitle: String = "") -> Control:
	if is_instance_valid(overlay): overlay.queue_free()
	overlay = Control.new()
	overlay.size = Vector2(1280, 720)
	ui.add_child(overlay)
	var shade = ColorRect.new()
	shade.size = Vector2(1280, 720)
	shade.color = Color(0.10, 0.13, 0.12, 0.7)
	overlay.add_child(shade)
	panel(Rect2(275, 105, 730, 510), PAPER, overlay, INK)
	label_text(title, Rect2(313, 136, 650, 55), 34, INK, display_font, overlay)
	label_text(subtitle, Rect2(315, 194, 650, 45), 16, MUTED, null, overlay)
	return overlay

func close_modal():
	if is_instance_valid(overlay):
		overlay.queue_free()
		overlay = null

func show_briefing(id: int):
	chosen_stage = id
	var data = Content.stage(id)
	var m = make_modal("%02d / %s" % [id, data.name], data.region + ("  •  BOSS ENCOUNTER" if data.boss else ""))
	label_text("YOUR MARCHING ORDERS", Rect2(315, 254, 620, 30), 13, RUST, bold_font, m)
	label_text("Destroy the enemy stronghold. Protect your keep.\nDeploy troops with mana and turn the tide with your hero.", Rect2(315, 291, 620, 64), 18, INK, null, m)
	label_text("REWARD   %d gold + hero experience\nHERO         %s  /  Level %d\nARMY        %d / 6 units equipped" % [data.reward, Content.HEROES[int(profile.data.hero)][0], profile.data.hero_levels[int(profile.data.hero)], profile.data.deck.size()], Rect2(315, 380, 640, 105), 18, MUTED, null, m)
	button("Back", Rect2(315, 525, 170, 54), close_modal, LIGHT, m)
	button("MARCH TO BATTLE   →", Rect2(504, 525, 460, 54), func(): start_battle("Campaign", id), RUST, m)

func show_armory():
	clear_screen("armory")
	header("ARMORY / PREPARE FOR WHAT COMES NEXT")
	label_text("Made of paper. Built for battle.", Rect2(40, 105, 1000, 52), 34, INK, display_font)
	var tabs = ["UNITS", "HEROES", "FORTRESS", "SKILLS", "EQUIPMENT"]
	for i in tabs.size():
		var name_value = tabs[i]
		button(name_value, Rect2(42 + i * 242, 174, 228, 45), func(): tab = name_value; page = 0; show_armory(), INK if tab == name_value else PAPER, null, 14)
	match tab:
		"UNITS": unit_shop()
		"HEROES": hero_shop()
		"FORTRESS": fortress_shop()
		"SKILLS": skill_shop()
		"EQUIPMENT": equipment_shop()
	footer("ARMORY")

func unit_shop():
	label_text("16 CLASSES × 5 TIERS  /  80 UNIT VARIANTS", Rect2(44, 232, 680, 25), 12, MUTED, bold_font)
	for i in 8:
		var role = page * 8 + i
		var rank = int(profile.data.ranks[role])
		var spec = Content.unit(role, maxi(0, rank))
		var x = 42 + (i % 4) * 204
		var y = 270 + (i / 4) * 153
		var selected = role == selected_role
		button("", Rect2(x, y, 190, 140), func(): selected_role = role; show_armory(), Color("e0e5d5") if selected else LIGHT)
		preview(Vector2(x + 35, y + 96), spec.kind, 0.85)
		label_text(spec.name, Rect2(x + 78, y + 19, 108, 27), 13, INK, bold_font)
		label_text("LOCKED" if rank < 0 else "TIER %d / 5" % (rank + 1), Rect2(x + 78, y + 51, 107, 22), 11, MUTED)
		label_text("● %d mana" % spec.cost, Rect2(x + 78, y + 77, 110, 22), 11, SAGE)
		label_text("EQUIPPED" if role in profile.data.deck else "", Rect2(x + 12, y + 112, 168, 20), 10, SAGE, bold_font)
	button("←", Rect2(42, 588, 58, 42), func(): page = 0; show_armory())
	label_text("ROSTER  %d / 2     •     %d / 6 EQUIPPED" % [page + 1, profile.data.deck.size()], Rect2(115, 593, 530, 30), 13, MUTED)
	button("→", Rect2(786, 588, 58, 42), func(): page = 1; show_armory())
	var rank = int(profile.data.ranks[selected_role])
	var spec = Content.unit(selected_role, maxi(0, rank))
	panel(Rect2(874, 239, 365, 390))
	label_text(spec.name, Rect2(896, 252, 322, 38), 25, INK, display_font)
	label_text(Content.RANKS[maxi(0, rank)] + ("  /  AIR" if spec.flying else "  /  GROUND"), Rect2(898, 292, 317, 27), 12, SAGE, bold_font)
	var desc = label_text(spec.description, Rect2(898, 331, 312, 58), 15, MUTED)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label_text("%d HP     %d ATK     %d RANGE" % [spec.hp, spec.damage, spec.reach], Rect2(898, 407, 319, 30), 12, INK, bold_font)
	var price = profile.unit_price(selected_role)
	var buy = button("MAX TIER" if rank == 4 else ("RECRUIT" if rank < 0 else "EVOLVE") + "   ● %d" % price, Rect2(895, 467, 322, 59), func(): purchase(profile.buy_unit(selected_role)), RUST)
	buy.disabled = rank == 4 or profile.data.gold < price
	var equip = button("REMOVE FROM ARMY" if selected_role in profile.data.deck else "EQUIP UNIT", Rect2(895, 545, 322, 57), func():
		if profile.toggle_unit(selected_role): show_armory()
		else: toast("Equip up to six units; keep at least one in your army.")
	)
	equip.disabled = rank < 0

func hero_shop():
	for i in 6:
		var h = Content.HEROES[i]
		var x = 42 + (i % 3) * 220
		var y = 245 + (i / 3) * 182
		button("", Rect2(x, y, 205, 167), func(): selected_hero = i; show_armory(), Color("e0e5d5") if i == selected_hero else LIGHT)
		preview(Vector2(x + 40, y + 111), h[2], 1.1, true)
		label_text(h[0], Rect2(x + 90, y + 28, 106, 28), 20, INK, bold_font)
		label_text("LEVEL %d" % profile.data.hero_levels[i], Rect2(x + 90, y + 66, 110, 25), 12, MUTED)
		label_text("SELECTED" if i == profile.data.hero else h[1], Rect2(x + 14, y + 132, 188, 24), 12, SAGE, bold_font)
	var h = Content.HEROES[selected_hero]
	panel(Rect2(728, 245, 510, 350))
	label_text(h[0] + " / " + h[1], Rect2(751, 259, 469, 42), 25, INK, display_font)
	label_text(h[6] + " — " + h[7], Rect2(753, 309, 458, 33), 14, MUTED)
	label_text("XP %d / %d  •  %d STAT POINTS" % [profile.data.hero_xp[selected_hero], profile.data.hero_levels[selected_hero] * 100, profile.data.hero_points[selected_hero]], Rect2(753, 355, 460, 28), 13, SAGE, bold_font)
	for i in 3:
		var stat = ["power", "vitality", "agility"][i]
		var x = 750 + i * 157
		label_text(stat.to_upper(), Rect2(x, 401, 145, 22), 12, MUTED, bold_font)
		var b = button("%d    +" % profile.data.hero_stats[selected_hero].get(stat, 0), Rect2(x, 435, 140, 51), func():
			profile.data.hero = selected_hero
			profile.allocate(stat)
			show_armory()
		)
		b.disabled = profile.data.hero_points[selected_hero] <= 0
	button("LEAD WITH " + h[0], Rect2(750, 518, 465, 54), func(): profile.data.hero = selected_hero; profile.save(); show_armory(), RUST)
	label_text("All six heroes are available. Earn experience in any mode to level up your selected hero.", Rect2(43, 606, 1190, 30), 14, MUTED)

func fortress_shop():
	for i in 6:
		var u = Content.UPGRADES[i]
		var level = int(profile.data.upgrades[u[2]])
		var x = 42 + (i % 3) * 406
		var y = 243 + (i / 3) * 191
		panel(Rect2(x, y, 388, 174))
		label_text(u[0], Rect2(x + 18, y + 13, 250, 37), 23, INK, display_font)
		label_text("%02d / 20" % level, Rect2(x + 276, y + 17, 101, 30), 14, SAGE, bold_font)
		label_text(u[1], Rect2(x + 18, y + 58, 355, 25), 14, MUTED)
		var b = button("MAX LEVEL" if level == 20 else "UPGRADE   ● %d" % profile.upgrade_price(u[2]), Rect2(x + 17, y + 106, 354, 50), func(): purchase(profile.buy_upgrade(u[2])), INK, null, 15)
		b.disabled = level == 20 or profile.data.gold < profile.upgrade_price(u[2])

func skill_shop():
	for i in 6:
		var id = page * 6 + i
		if id >= 20: break
		var skill = Content.SKILLS[id]
		var level = int(profile.data.skill_levels[id])
		var x = 42 + (i % 3) * 406
		var y = 242 + (i / 3) * 171
		panel(Rect2(x, y, 388, 155))
		label_text(skill[0], Rect2(x + 16, y + 9, 265, 31), 22, INK, display_font)
		label_text("LV %d / 5" % level, Rect2(x + 282, y + 15, 96, 25), 12, SAGE)
		label_text(skill[1], Rect2(x + 16, y + 45, 360, 29), 13, MUTED)
		var price = 120 + id * 25 + level * 100
		var b = button("MAX" if level >= 5 else "● %d  %s" % [price, "LEARN" if level == 0 else "UPGRADE"], Rect2(x + 15, y + 89, 202, 48), func(): purchase(profile.buy_skill(id)), INK, null, 13)
		b.disabled = level >= 5 or profile.data.gold < price
		var eq = button("EQUIPPED" if id in profile.data.skills else "EQUIP", Rect2(x + 226, y + 89, 147, 48), func():
			if profile.toggle_skill(id): show_armory()
			else: toast("Equip up to three skills. Remove one to make room.")
		, SAGE if id in profile.data.skills else LIGHT, null, 12)
		eq.disabled = level == 0
	button("←", Rect2(42, 592, 64, 41), func(): page = maxi(0, page - 1); show_armory())
	label_text("20 SKILLS  /  PAGE %d OF 4  /  %d OF 3 EQUIPPED" % [page + 1, profile.data.skills.size()], Rect2(133, 596, 970, 30), 13, MUTED)
	button("→", Rect2(1174, 592, 64, 41), func(): page = mini(3, page + 1); show_armory())

func equipment_shop():
	var slots = ["Blade", "Armor", "Charm", "Flask"]
	var effects = ["army damage", "army health", "cooldown reduction", "mana generation"]
	for i in 8:
		var id = page * 8 + i
		var slot = id % 4
		var tier = id / 4
		var x = 42 + (i % 4) * 305
		var y = 244 + (i / 4) * 166
		panel(Rect2(x, y, 288, 152))
		label_text(Content.ITEMS[tier] + " " + slots[slot], Rect2(x + 14, y + 13, 263, 30), 18, INK, bold_font)
		label_text("+%d%% %s" % [(tier + 1) * 5, effects[slot]], Rect2(x + 14, y + 48, 265, 28), 13, MUTED)
		var owned = id in profile.data.items
		var equipped = profile.data.equipment[slot] == id
		var b = button("EQUIPPED" if equipped else ("EQUIP" if owned else "BUY  ● %d" % (160 + tier * 140)), Rect2(x + 14, y + 92, 260, 45), func():
			if owned:
				profile.data.equipment[slot] = id
				profile.save()
				show_armory()
			else: purchase(profile.buy_item(id))
		, SAGE if equipped else INK, null, 14)
		b.disabled = not owned and profile.data.gold < 160 + tier * 140
	button("←", Rect2(42, 592, 64, 41), func(): page = maxi(0, page - 1); show_armory())
	label_text("24 ITEMS  /  PAGE %d OF 3  /  ONE ITEM PER SLOT" % (page + 1), Rect2(133, 595, 975, 30), 13, MUTED)
	button("→", Rect2(1174, 592, 64, 41), func(): page = mini(2, page + 1); show_armory())

func purchase(success: bool):
	if success:
		play_sound("upgrade")
		show_armory()
		toast("Ready for the next battle. Progress saved.")
	else: toast("Not enough gold. Win battles to earn more.")

func show_modes():
	clear_screen("modes")
	header("PLAY MODES / A DIFFERENT KIND OF FIGHT")
	label_text("Pick your battle.", Rect2(42, 108, 1050, 60), 42, INK, display_font)
	label_text("Every mode earns gold and experience for your selected hero.", Rect2(44, 178, 1100, 32), 18, MUTED)
	var modes = ["Quick", "Hell", "Special", "Hero"]
	var subtitles = ["A SHORT, SHARP SIEGE", "THE ENDLESS FRONT", "RULES ARE MADE TO BREAK", "ONE HERO. YOUR HANDS."]
	var descs = ["Faster mana. A weaker stronghold.\nGet straight into the action.", "The waves never stop.\nHow long can your army hold?", "Sky raids, a lightning rush,\nor a timed last stand.", "Move and fight with touch controls.\nDefeat your target to win."]
	for i in 4:
		var x = 42 + i * 306
		panel(Rect2(x, 243, 287, 344))
		label_text("0%d" % (i + 1), Rect2(x + 20, 256, 245, 44), 33, RUST, display_font)
		label_text(modes[i], Rect2(x + 20, 313, 245, 50), 33, INK, display_font)
		label_text(subtitles[i], Rect2(x + 20, 377, 255, 30), 11, SAGE, bold_font)
		label_text(descs[i], Rect2(x + 20, 419, 257, 72), 13, MUTED)
		button("PLAY   →", Rect2(x + 18, 515, 251, 51), func():
			if modes[i] == "Special": show_special()
			else: start_battle(modes[i], int(profile.data.unlocked_stage))
		, RUST if i == 0 else INK)
	footer("PLAY MODES")

func show_special():
	var m = make_modal("A twist in the tale.", "Choose a special mission.")
	for i in 3:
		button(["SKY RAID  /  Bring archers and anti-air", "RUSH  /  Double movement and mana", "LAST STAND  /  Survive for two minutes"][i], Rect2(315, 255 + i * 78, 649, 62), func(): start_battle("Special", i + 1), INK, m, 17)
	button("Back", Rect2(315, 523, 649, 54), close_modal, LIGHT, m)

func show_records():
	clear_screen("records")
	header("CHRONICLE / YOUR CAMPAIGN IN INK")
	label_text("Leave your mark.", Rect2(42, 112, 1080, 66), 42, INK, display_font)
	var total_stars = 0
	for v in profile.data.stars.values(): total_stars += int(v)
	var stats = [["BATTLES WON", str(profile.data.wins)], ["ENEMIES DEFEATED", str(profile.data.kills)], ["CAMPAIGN STARS", "%d / 90" % total_stars]]
	for i in 3:
		var x = 42 + i * 405
		panel(Rect2(x, 222, 386, 144))
		label_text(stats[i][0], Rect2(x + 23, 244, 340, 28), 13, MUTED, bold_font)
		label_text(stats[i][1], Rect2(x + 23, 285, 341, 58), 39, INK, display_font)
	label_text("PERSONAL BESTS", Rect2(44, 404, 1150, 30), 13, RUST, bold_font)
	for i in 5:
		var mode = ["Campaign", "Quick", "Hell", "Special", "Hero"][i]
		var x = 42 + i * 244
		panel(Rect2(x, 456, 227, 126))
		label_text(mode, Rect2(x + 18, 470, 190, 33), 20, INK, bold_font)
		label_text(("Wave " if mode == "Hell" else "Stage ") + str(int(profile.data.records.get(mode, 0))), Rect2(x + 18, 525, 189, 30), 18, MUTED)
	label_text("Saved on this device. No account or connection required.", Rect2(44, 606, 1160, 26), 14, MUTED)
	footer("RECORDS")

func start_battle(mode: String, stage_index: int):
	clear_screen("battle")
	battle = Battle.new(profile, mode, stage_index)
	art.battle = battle
	art.low_fx = profile.data.settings.low_fx
	camera_x = 0
	aim_x = 700
	follow_hero = mode == "Hero"
	accumulator = 0
	result_paid = false
	unit_buttons.clear()
	skill_buttons.clear()
	battle_labels.clear()
	panel(Rect2(0, 0, 1280, 107), PAPER, null, Color.TRANSPARENT)
	button("Ⅱ", Rect2(24, 23, 56, 57), pause_battle, INK, null, 24)
	label_text(mode.to_upper() + " / %02d" % stage_index, Rect2(101, 18, 260, 28), 15, INK, bold_font)
	battle_labels["time"] = label_text("00:00", Rect2(101, 51, 160, 26), 15, MUTED)
	label_text("YOUR KEEP", Rect2(290, 18, 260, 22), 11, SAGE, bold_font)
	battle_labels["hp"] = label_text("", Rect2(290, 49, 260, 26), 17, INK, bold_font)
	label_text("INK / MANA", Rect2(585, 18, 260, 22), 11, SAGE, bold_font)
	battle_labels["mana"] = label_text("", Rect2(585, 49, 285, 26), 18, INK, bold_font)
	label_text("ENEMY STRONGHOLD", Rect2(940, 18, 312, 22), 11, RUST, bold_font)
	battle_labels["enemy"] = label_text("", Rect2(940, 49, 310, 26), 17, INK, bold_font)
	panel(Rect2(26, 106, 1228, 1), BORDER, null, Color.TRANSPARENT)
	battle_labels["objective"] = label_text(battle.objective, Rect2(28, 119, 1100, 28), 14, MUTED, bold_font)
	button("‹", Rect2(22, 287, 52, 75), func(): camera_x = maxf(0, camera_x - 320); follow_hero = false, PAPER, null, 32)
	button("›", Rect2(1206, 287, 52, 75), func(): camera_x = minf(1080, camera_x + 320); follow_hero = false, PAPER, null, 32)
	button("HERO CAM", Rect2(1085, 113, 170, 42), func(): follow_hero = not follow_hero; toast("Following hero" if follow_hero else "Swipe the field to pan"), PAPER, null, 12)
	panel(Rect2(0, 565, 1280, 155), INK, null, Color.TRANSPARENT)
	if mode == "Hero":
		label_text("MOVE", Rect2(36, 575, 225, 23), 11, PAPER, bold_font)
		var left = button("◀", Rect2(27, 611, 103, 84), Callable(), PAPER, null, 30)
		left.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var right = button("▶", Rect2(143, 611, 103, 84), Callable(), PAPER, null, 30)
		right.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label_text("Hold to move. Hold ATTACK to strike.\nTap your ability when enemies are close.", Rect2(284, 620, 380, 65), 15, PAPER)
		battle_labels["ability"] = button(Content.HEROES[int(profile.data.hero)][6], Rect2(744, 603, 226, 91), use_hero_skill, SAGE)
		var attack = button("ATTACK", Rect2(992, 603, 260, 91), Callable(), RUST, null, 24)
		attack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	else:
		label_text("DEPLOY TROOPS", Rect2(27, 575, 620, 22), 11, PAPER, bold_font)
		for i in profile.data.deck.size():
			var role = int(profile.data.deck[i])
			var spec = Content.unit(role, int(profile.data.ranks[role]))
			var x = 26 + i * 119
			var b = button("", Rect2(x, 604, 110, 96), func():
				if not battle.summon(role): toast("Need more mana, or this unit is still preparing.")
			, LIGHT)
			unit_buttons[role] = b
			preview(Vector2(x + 23, 661), spec.kind, 0.58)
			label_text(spec.name.substr(0, 10), Rect2(x + 7, 669, 99, 22), 11, INK, bold_font)
			label_text(str(spec.cost), Rect2(x + 57, 620, 50, 28), 19, INK, bold_font)
		battle_labels["hero"] = button("HERO", Rect2(753, 604, 137, 96), func():
			if not battle.deploy_hero(): toast("Your hero is already deployed or recovering.")
		, SAGE, null, 15)
		battle_labels["ability"] = button("ABILITY", Rect2(902, 604, 153, 96), use_hero_skill, SAGE, null, 15)
		battle_labels["ballista"] = button("FIRE\nBALLISTA", Rect2(1067, 604, 187, 96), func(): battle.ballista(aim_x), RUST, null, 16)
		battle_labels["boost"] = button("", Rect2(26, 507, 230, 45), func():
			if not battle.boost_mana(): toast("Save mana for the next income upgrade.")
		, INK, null, 13)
		for i in profile.data.skills.size():
			var id = int(profile.data.skills[i])
			skill_buttons[id] = button("", Rect2(681 + i * 194, 507, 182, 45), func():
				if not battle.cast(id, aim_x): toast("This skill needs mana or more recovery time.")
			, LIGHT, null, 13)
		label_text("Tap the field to aim  •  Swipe to scout", Rect2(279, 515, 389, 26), 12, MUTED)
	refresh_battle_ui()
	if not profile.data.tutorial_seen:
		paused = true
		show_tutorial()

func use_hero_skill():
	if not battle.hero_skill(): toast("Deploy your hero and wait for their ability to be ready.")

func refresh_battle_ui():
	if battle == null or screen != "battle": return
	battle_labels.time.text = "%02d:%02d  /  WAVE %d" % [int(battle.time) / 60, int(battle.time) % 60, battle.wave]
	battle_labels.hp.text = "%d / %d" % [maxf(0, battle.castle_hp), battle.castle_max]
	battle_labels.mana.text = "%d / %d   +%.1f/s" % [battle.mana, battle.mana_max, battle.income]
	battle_labels.enemy.text = "ENDLESS" if is_inf(battle.enemy_hp) else "%d / %d" % [maxf(0, battle.enemy_hp), battle.enemy_max]
	if battle.mode == "Hero":
		var h = battle.hero_unit()
		battle_labels.hp.text = "%d / %d HERO HP" % [maxf(0, h.get("hp", 0)), h.get("hp_max", 0)]
		battle_labels.enemy.text = "%d / %d DEFEATED" % [battle.kills, battle.hero_goal]
	else:
		for role in unit_buttons:
			var b = unit_buttons[role]
			var spec = Content.unit(role, int(profile.data.ranks[role]))
			b.disabled = battle.mana < spec.cost or battle.spawn_cds.get(role, 0.0) > 0 or battle.count_team(0) >= 45
		var deployed = not battle.hero_unit().is_empty()
		battle_labels.hero.text = "IN BATTLE" if deployed else ("HERO\n%ds" % ceil(battle.hero_cooldown) if battle.hero_cooldown > 0 else "DEPLOY\nHERO")
		battle_labels.hero.disabled = deployed or battle.hero_cooldown > 0
		battle_labels.ballista.text = "BALLISTA\n%ds" % ceil(battle.ballista_cd) if battle.ballista_cd > 0 else "FIRE\nBALLISTA"
		battle_labels.ballista.disabled = battle.ballista_cd > 0
		battle_labels.boost.text = "INK WELL MAX" if battle.boost == 5 else "INK WELL +   %d MANA" % (90 + battle.boost * 65)
		battle_labels.boost.disabled = battle.boost == 5 or battle.mana < 90 + battle.boost * 65
		for id in skill_buttons:
			var cd = battle.skill_cds.get(id, 0.0)
			skill_buttons[id].text = Content.SKILLS[id][0] + ("  %ds" % ceil(cd) if cd > 0 else "  / %d" % Content.SKILLS[id][2])
			skill_buttons[id].disabled = cd > 0 or battle.mana < Content.SKILLS[id][2]
	battle_labels.ability.text = "ABILITY\n%ds" % ceil(battle.hero_skill_cd) if battle.hero_skill_cd > 0 else Content.HEROES[int(profile.data.hero)][6].to_upper()
	battle_labels.ability.disabled = battle.hero_skill_cd > 0 or battle.hero_unit().is_empty()

func _process(delta):
	if toast_time > 0:
		toast_time -= delta
		if toast_time <= 0: toast_label.hide()
	if screen != "battle" or battle == null or paused: return
	if not battle.ended:
		var movement = 0.0
		var firing = false
		for action in move_pointers.values():
			if action == "left": movement -= 1
			if action == "right": movement += 1
			if action == "attack": firing = true
		if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): movement -= 1
		if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): movement += 1
		battle.hero_move = clampf(movement, -1, 1)
		battle.hero_fire = firing or Input.is_physical_key_pressed(KEY_SPACE)
		accumulator += minf(delta, 0.15)
		while accumulator >= 1.0 / 30:
			battle.update(1.0 / 30)
			accumulator -= 1.0 / 30
		if follow_hero:
			var hero = battle.hero_unit()
			if not hero.is_empty(): camera_x = lerpf(camera_x, clampf(hero.x - 530, 0, 1080), minf(1, delta * 5))
		art.camera_x = camera_x
		art.aim_x = aim_x
		for event in battle.events: play_sound(event)
		battle.events.clear()
		ui_timer += delta
		if ui_timer > 0.1:
			ui_timer = 0
			refresh_battle_ui()
	if battle.ended and not result_paid: show_result()

func _input(event):
	# GUI still receives emulated mouse events; gameplay handles each finger once.
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == -1:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if screen == "battle":
				if paused: resume_battle()
				else: pause_battle()
			elif is_instance_valid(overlay): close_modal()
			else: show_home()
		if screen == "battle" and not paused and not battle.ended:
			if event.keycode >= KEY_1 and event.keycode <= KEY_6:
				var slot = event.keycode - KEY_1
				if slot < profile.data.deck.size(): battle.summon(int(profile.data.deck[slot]))
			if event.keycode == KEY_H: battle.deploy_hero()
			if event.keycode == KEY_Q: use_hero_skill()
			if event.keycode == KEY_B: battle.ballista(aim_x)
	if screen != "battle" or paused or battle == null or battle.ended: return
	if event is InputEventScreenTouch:
		if battle.mode == "Hero": update_hold(event.index, event.position, event.pressed)
		if event.pressed and field_contains(event.position):
			drag_start = event.position
			drag_camera = camera_x
			drag_id = event.index
			aim_x = event.position.x + camera_x
		elif not event.pressed and drag_id == event.index: drag_id = -2
	elif event is InputEventScreenDrag:
		if move_pointers.has(event.index): update_hold(event.index, event.position, true)
		elif event.index == drag_id:
			camera_x = clampf(drag_camera - (event.position.x - drag_start.x), 0, 1080)
			follow_hero = false
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if battle.mode == "Hero": update_hold(-1, event.position, event.pressed)
		if event.pressed and field_contains(event.position):
			drag_start = event.position
			drag_camera = camera_x
			drag_id = -1
			aim_x = event.position.x + camera_x
		elif not event.pressed: drag_id = -2
	elif event is InputEventMouseMotion and drag_id == -1 and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		camera_x = clampf(drag_camera - (event.position.x - drag_start.x), 0, 1080)
		follow_hero = false

func field_contains(pos: Vector2) -> bool:
	return Rect2(80, 163, 1120, 334).has_point(pos)

func update_hold(id: int, pos: Vector2, pressed: bool):
	move_pointers.erase(id)
	if not pressed: return
	if Rect2(27, 611, 103, 84).has_point(pos): move_pointers[id] = "left"
	elif Rect2(143, 611, 103, 84).has_point(pos): move_pointers[id] = "right"
	elif Rect2(992, 603, 260, 91).has_point(pos): move_pointers[id] = "attack"

func show_tutorial():
	var m = make_modal("Your first march.", "A few things every paper commander should know.")
	label_text("01  DEPLOY   Tap troop cards. Mana replenishes over time.\n\n02  GROW      Upgrade the ink well during battle for more mana.\n\n03  RALLY     Deploy your hero, then tap their special ability.\n\n04  AIM         Tap the field, then fire the ballista or a spell.\n\n05  EXPLORE  Swipe the battlefield. Hero mode has move / attack.", Rect2(315, 252, 660, 237), 16, INK, null, m)
	button("LET'S MAKE HISTORY   →", Rect2(315, 525, 649, 54), func(): profile.data.tutorial_seen = true; profile.save(); resume_battle(), RUST, m)

func pause_battle():
	if battle == null or battle.ended: return
	paused = true
	move_pointers.clear()
	profile.save()
	var m = make_modal("A moment of peace.", "The battle is paused.")
	button("RESUME BATTLE", Rect2(315, 261, 649, 60), resume_battle, RUST, m)
	button("RESTART BATTLE", Rect2(315, 343, 649, 60), func(): start_battle(battle.mode, battle.stage_index), INK, m)
	button("RETURN TO CAMP", Rect2(315, 425, 649, 60), show_home, LIGHT, m)
	label_text("Unfinished battles do not award victory rewards.", Rect2(315, 530, 650, 35), 16, MUTED, null, m)

func resume_battle():
	close_modal()
	paused = false
	accumulator = 0
	move_pointers.clear()

func show_result():
	if result_paid: return
	result_paid = true
	var reward = profile.reward(battle.mode, battle.stage_index, battle.won, battle.star_count(), battle.kills, battle.wave)
	play_sound("victory" if battle.won else "defeat")
	if profile.data.settings.haptics and OS.has_feature("mobile"): Input.vibrate_handheld(110)
	var m = make_modal("A chapter won." if battle.won else "The ink will rise again.", "VICTORY" if battle.won else ("THE ENDLESS FRONT / WAVE %d" % battle.wave if battle.mode == "Hell" else "DEFEAT / REGROUP AND RETURN"))
	label_text("★".repeat(int(reward.stars)) if battle.won else "Keep fighting. Keep growing.", Rect2(315, 251, 650, 65), 40 if battle.won else 25, RUST, display_font, m)
	label_text("+%d GOLD     +%d HERO XP" % [reward.gold, reward.xp], Rect2(315, 339, 650, 42), 25, INK, bold_font, m)
	label_text("%d enemies defeated  /  %02d:%02d on the field\nYour progress has been saved." % [battle.kills, int(battle.time) / 60, int(battle.time) % 60], Rect2(315, 399, 650, 73), 17, MUTED, null, m)
	button("TO THE ARMORY", Rect2(315, 525, 275, 54), show_armory, LIGHT, m)
	var next = battle.stage_index + 1 if battle.won and battle.mode == "Campaign" and battle.stage_index < 30 else battle.stage_index
	button("NEXT BATTLE   →" if next != battle.stage_index else "BATTLE AGAIN   →", Rect2(608, 525, 356, 54), func(): start_battle(battle.mode, next), RUST, m)

func show_help():
	var m = make_modal("A field guide.", "Destroy the rival keep. Keep yours standing.")
	label_text("• Mana buys troops and skills; gold buys permanent upgrades.\n• Equip up to 6 units and 3 spells in the armory.\n• Archers, mages, and sky units can fight airborne enemies.\n• Tap the battlefield to aim your ballista and area spells.\n• Heroes gain experience and stat points in every mode.\n• In Hero mode, hold movement and attack together.\n• Hell mode ends when your keep falls; each wave earns gold.\n• Pause before switching apps. Progress saves after battles.", Rect2(315, 252, 660, 243), 16, INK, null, m)
	button("GOT IT", Rect2(315, 525, 649, 54), close_modal, RUST, m)

func show_settings():
	var m = make_modal("Make yourself at home.", "ANDROID / OFFLINE / LANDSCAPE")
	var keys = ["sound", "music", "haptics", "low_fx"]
	var names = ["Sound effects", "Music", "Vibration", "Reduced effects"]
	for i in 4:
		var key = keys[i]
		button(names[i] + "   " + ("ON" if profile.data.settings[key] else "OFF"), Rect2(315 + (i % 2) * 332, 258 + (i / 2) * 81, 315, 61), func():
			profile.data.settings[key] = not profile.data.settings[key]
			profile.save()
			apply_audio_settings()
			show_settings()
		, SAGE if profile.data.settings[key] else LIGHT, m, 16)
	label_text("Original game, art, and sound. Built with Godot.\nInkbound: Paper Wars  /  version 0.1", Rect2(315, 439, 650, 61), 15, MUTED, null, m)
	button("BACK TO CAMP", Rect2(315, 525, 649, 54), close_modal, INK, m)

func toast(message: String):
	toast_label.text = message
	toast_label.show()
	toast_time = 3

func setup_audio():
	for name_value in ["click", "summon", "shoot", "skill", "upgrade", "victory", "defeat", "hero", "wave"]:
		var resource_path = "res://assets/audio/" + name_value + ".wav"
		if ResourceLoader.exists(resource_path): sounds[name_value] = load(resource_path)
	for i in 8:
		var p = AudioStreamPlayer.new()
		p.volume_db = -15
		add_child(p)
		audio_players.append(p)
	music = AudioStreamPlayer.new()
	if ResourceLoader.exists("res://assets/audio/theme.wav"):
		music.stream = load("res://assets/audio/theme.wav")
		music.volume_db = -25
		music.finished.connect(func(): music.play())
		add_child(music)
		music.play()
	apply_audio_settings()

func apply_audio_settings():
	if is_instance_valid(music): music.stream_paused = not profile.data.settings.music
	if is_instance_valid(art): art.low_fx = profile.data.settings.low_fx

func play_sound(name_value: String):
	if not profile.data.settings.sound or not sounds.has(name_value): return
	for p in audio_players:
		if not p.playing:
			p.stream = sounds[name_value]
			p.play()
			return

func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		profile.save()
		get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if is_instance_valid(ui) and screen == "battle" and not paused and not battle.ended:
			pause_battle()
		profile.save()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if screen == "battle": pause_battle()
		elif is_instance_valid(overlay): close_modal()
		else: show_home()

func _exit_tree():
	for player in audio_players:
		if is_instance_valid(player): player.stop()
	if is_instance_valid(music): music.stop()
