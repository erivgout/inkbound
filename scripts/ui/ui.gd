extends RefCounted
## UI: the factory of the Inkbound interface kit. Every screen is built from these calls; none of them draw with stock StyleBoxes.
## Parents are always passed explicitly. Rects are in the 1280x720 logical canvas. See docs/UI_DESIGN.md for the principles.
##
##   var page = UI.box(parent, rect, "page")                         paper surfaces (page, slip, plate, tag, ribbon, stamp, stars, icon, rule, seat)
##   UI.label(parent, "Text", rect, UI.T.T_BODY, UI.T.INK, "body")   plain text (roles: display, italic, body, bold)
##   UI.button(parent, "March", rect, callable, "seal", {icon = "sword"})   tappable things (looks: plain seal ink verdi kraft brass ghost tab folder)
##   UI.round_button(parent, "pause", center, 64, callable, "ink")   a round seal with an icon
##   UI.gauge(parent, rect, UI.T.VERDI, "tower")                     readout bar (see ink_gauge.gd)
##   UI.frame(game, "Armory", "armory")                              the shared screen chrome (rail, title, gold); returns the content rect
const T = preload("res://scripts/ui/tok.gd")
const Box = preload("res://scripts/ui/ink_box.gd")
const Btn = preload("res://scripts/ui/ink_button.gd")
const Gauge = preload("res://scripts/ui/ink_gauge.gd")
const Icons = preload("res://scripts/ui/ui_icons.gd")
static var game   # the main scene: owns the profile, the audio director and the navigation functions

static func reduced() -> bool:
	return game != null and is_instance_valid(game) and bool(game.profile.data.settings.low_fx)

# ---- primitives ---------------------------------------------------------------------------------------------------------------------
static func box(parent: Control, rect: Rect2, kind: String = "slip", tone: String = "vellum", props: Dictionary = {}) -> Box:
	var b = Box.new()
	b.position = rect.position
	b.size = rect.size
	b.kind = kind
	b.tone = tone
	for k in props: b.set(k, props[k])
	if parent != null: parent.add_child(b)
	return b

static func label(parent: Control, text: String, rect: Rect2, size: int = T.T_BODY, color: Color = T.INK, role: String = "body", align: int = HORIZONTAL_ALIGNMENT_LEFT, wrap: bool = false) -> Label:
	var l = Label.new()
	l.position = rect.position
	l.size = rect.size
	l.add_theme_font_override("font", T.font(role))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_constant_override("line_spacing", 2)
	l.text = text
	if parent != null: parent.add_child(l)
	return l

static func para(parent: Control, text: String, rect: Rect2, size: int = T.T_BODY, color: Color = T.INK, role: String = "body") -> Label:
	## A wrapping paragraph.
	return label(parent, text, rect, size, color, role, HORIZONTAL_ALIGNMENT_LEFT, true)

static func button(parent: Control, text: String, rect: Rect2, action: Callable, look: String = "plain", props: Dictionary = {}) -> Btn:
	var b = Btn.new()
	b.text = text
	b.position = rect.position
	b.size = rect.size
	b.look = look
	b.fsize = props.get("fsize", T.T_LEAD if rect.size.y >= 52.0 else T.T_BODY)
	for k in props:
		if k == "icon": b.glyph = props[k]
		elif k != "snd": b.set(k, props[k])
	if props.has("snd"): b.set_meta("snd", props.snd)
	if action.is_valid():
		b.pressed.connect(func():
			if game != null and is_instance_valid(game) and game.audio != null: game.audio.ui_tap(b)
			action.call_deferred()
		)
	if parent != null: parent.add_child(b)
	return b

static func round_button(parent: Control, icon_name: String, center: Vector2, dia: float, action: Callable, look: String = "ink", props: Dictionary = {}) -> Btn:
	var p = props.duplicate()
	p["icon"] = icon_name
	p["round_shape"] = true
	var b = button(parent, "", Rect2(center - Vector2(dia, dia) * 0.5, Vector2(dia, dia)), action, look, p)
	return b

static func icon(parent: Control, name: String, center: Vector2, half: float, fill: Color = T.BRASS, ink_tone: String = "vellum") -> Box:
	if name == "drop": fill = T.INDIGO   # a drop always means ink, and ink is always indigo
	var b = box(parent, Rect2(center - Vector2(half, half), Vector2(half, half) * 2.0), "icon", ink_tone, {icon = name, color = fill})
	return b

static func gauge(parent: Control, rect: Rect2, color: Color, icon_name: String = "", props: Dictionary = {}) -> Gauge:
	var g = Gauge.new()
	g.position = rect.position
	g.size = rect.size
	g.color = color
	g.icon = icon_name
	for k in props: g.set(k, props[k])
	if parent != null: parent.add_child(g)
	return g

static func stars(parent: Control, pos: Vector2, count: int, of: int = 3, height: float = 30.0) -> Box:
	return box(parent, Rect2(pos, Vector2(height * 1.1 * of, height)), "stars", "vellum", {count = count, of = of})

static func stamp(parent: Control, text: String, center: Vector2, size: Vector2, color: Color = T.SEAL, angle_deg: float = -4.0, icon_name: String = "", fsize: int = 17) -> Box:
	return box(parent, Rect2(center - size * 0.5, size), "stamp", "vellum", {text = text, color = color, angle = deg_to_rad(angle_deg), icon = icon_name, font_size = fsize})

static func tag(parent: Control, rect: Rect2, text: String, icon_name: String = "", tone: String = "vellum", fsize: int = T.T_BODY, angle_deg: float = 0.0) -> Box:
	return box(parent, rect, "tag", tone, {text = text, icon = icon_name, font_size = fsize, angle = deg_to_rad(angle_deg)})

static func chip_width(text: String, fsize: int, has_icon: bool) -> float:
	return T.font("bold").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x + 40.0 + (fsize * 1.3 if has_icon else 0.0)

static func chip(parent: Control, pos: Vector2, text: String, icon_name: String = "", tone: String = "sunk", fsize: int = T.T_SMALL, height: float = 32.0) -> Box:
	return tag(parent, Rect2(pos, Vector2(chip_width(text, fsize, icon_name != ""), height)), text, icon_name, tone, fsize)

static func rule(parent: Control, x: float, y: float, w: float) -> Box:
	return box(parent, Rect2(x, y - 3.0, w, 6.0), "rule")

static func spacer_label_height(size: int) -> float:
	return T.font("body").get_height(size)

# ---- motion ----------------------------------------------------------------------------------------------------------------------------
static func rise(node: CanvasItem, delay: float = 0.0, dist: float = 14.0):
	## Fade and settle for something that has just arrived on a screen (a reward, a result line). Instant when effects are reduced.
	if reduced() or not is_instance_valid(node): return
	var end_pos = node.position
	node.modulate.a = 0.0
	node.position = end_pos + Vector2(0, dist)
	var tw = node.create_tween().set_parallel(true)
	tw.tween_property(node, "modulate:a", 1.0, 0.18).set_delay(delay)
	tw.tween_property(node, "position", end_pos, 0.22).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

static func thump(node: Box, delay: float = 0.0):
	if reduced() or not is_instance_valid(node): return
	node.modulate.a = 0.0
	var tw = node.create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(func(): if is_instance_valid(node): node.thump(false))

static func pulse(node: Control):
	## A small acknowledgement of a purchase or an equip: the object presses down and springs back.
	if reduced() or not is_instance_valid(node): return
	node.pivot_offset = node.size * 0.5
	var tw = node.create_tween()
	tw.tween_property(node, "scale", Vector2(1.06, 1.06), 0.07)
	tw.tween_property(node, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# ---- screen chrome ----------------------------------------------------------------------------------------------------------------------
const RAIL = [["camp", "Camp", "tent"], ["map", "Campaign", "map"], ["armory", "Armory", "shield"], ["modes", "Modes", "swords"], ["chronicle", "Chronicle", "book"], ["records", "Records", "scroll"]]

static func nav_action(g, key: String) -> Callable:
	match key:
		"camp": return g.show_home
		"map": return g.show_campaign
		"armory": return g.show_armory
		"modes": return g.show_modes
		"chronicle": return func(): g.show_chronicle()
		"records": return g.show_records
	return Callable()

static func rail(g, active: String):
	for i in RAIL.size():
		var e = RAIL[i]
		var b = button(g.ui, e[1], Rect2(18, 92 + i * 96, 118, 86), nav_action(g, e[0]) if e[0] != active else Callable(), "tab", {icon = e[2], selected = e[0] == active, fsize = T.T_SMALL, snd = "tab"})
		b.name = "tab_" + e[0]
		if e[0] == "chronicle" and g.chronicle_unseen() > 0: b.badge = "new"
		if e[0] == active: b.set_meta("snd", "none")

static func purse(g, parent: Control, right_x: float = 1100.0) -> Box:
	var t = tag(parent, Rect2(right_x - 168.0, 24, 168, 44), str(int(g.profile.data.gold)), "coin", "cloth", T.T_LEAD)
	t.name = "purse"
	return t

static func corner_buttons(g, parent: Control):
	round_button(parent, "help", Vector2(1146, 46), 60, g.show_help, "ink", {snd = "tap"}).tooltip_text = "Field guide"
	round_button(parent, "gear", Vector2(1214, 46), 60, g.show_settings, "ink", {snd = "tap"}).tooltip_text = "Settings"

## Standard chrome for a destination screen: the side rail, the title in the corner, gold and the help / settings seals.
## Returns the content rect (where the page goes).
static func frame(g, title: String, active: String, subtitle: String = "") -> Rect2:
	game = g
	rail(g, active)
	label(g.ui, title, Rect2(T.CONTENT.position.x, 12, 700, 48), T.T_TITLE, T.VELLUM_HI, "display")
	if subtitle != "": label(g.ui, subtitle, Rect2(T.CONTENT.position.x + 2, 56, 740, 24), T.T_SMALL, T.MIST, "body")
	purse(g, g.ui)
	corner_buttons(g, g.ui)
	return T.CONTENT

## A modal sheet over the current screen: a dimmed cloth veil and a page. Returns {overlay, rect}; build the contents inside `rect`
## (global logical coordinates, since the overlay sits at the origin).
static func modal(g, title: String, subtitle: String, size: Vector2, icon_name: String = "") -> Dictionary:
	var ov = Control.new()
	ov.size = Vector2(1280, 720)
	ov.mouse_filter = Control.MOUSE_FILTER_STOP
	g.ui.add_child(ov)
	var veil = ColorRect.new()
	veil.size = Vector2(1280, 720)
	veil.color = Color(T.CLOTH_LO.r, T.CLOTH_LO.g, T.CLOTH_LO.b, 0.82)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.add_child(veil)
	var pos = Vector2((1280.0 - size.x) * 0.5, (720.0 - size.y) * 0.5)
	var sheet = Control.new()
	sheet.position = Vector2.ZERO
	sheet.size = Vector2(1280, 720)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.add_child(sheet)
	box(sheet, Rect2(pos, size), "page")
	var rect = Rect2(pos + Vector2(30, 24), size - Vector2(68, 56))
	if icon_name != "": icon(sheet, icon_name, Vector2(rect.position.x + 24, rect.position.y + 28), 22, T.SEAL)
	var tx = rect.position.x + (58 if icon_name != "" else 0)
	label(sheet, title, Rect2(tx, rect.position.y, rect.size.x - (tx - rect.position.x), 50), T.T_TITLE, T.INK, "display")
	if subtitle != "": label(sheet, subtitle, Rect2(tx, rect.position.y + 48, rect.size.x - (tx - rect.position.x), 24), T.T_SMALL, T.INK_SOFT, "body")
	if not reduced():
		sheet.position = Vector2(0, 22)
		sheet.modulate.a = 0.0
		var tw = sheet.create_tween().set_parallel(true)
		tw.tween_property(sheet, "position", Vector2.ZERO, 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(sheet, "modulate:a", 1.0, 0.14)
	return {"overlay": ov, "sheet": sheet, "rect": rect, "page": Rect2(pos, size)}
