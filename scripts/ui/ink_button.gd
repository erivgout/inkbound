extends Button
## InkButton: every tappable thing. A Button (so .text, .disabled, .pressed and test lookups all work) that draws itself as a paper
## object: hard shadow that collapses when pressed, cut corners, hatching when disabled, optional glyph, price tag, meter and cooldown sweep.
## look: plain, seal (primary), ink (dark, for use on the cloth), verdi, kraft, brass, ghost (text only, on cloth), tab (side rail), folder (page tab)
## round: a round seal with an glyph instead of a rectangle.
const T = preload("res://scripts/ui/tok.gd")
const UIDraw = preload("res://scripts/ui/ui_draw.gd")
const Icons = preload("res://scripts/ui/ui_icons.gd")
static var _theme: Theme
var look = "plain"
var round_shape = false
var glyph = ""
var sub = ""              # small second line under the label
var price = -1            # >= 0 draws a coin price tag at the right
var meter = -1.0          # 0..1 charge bar along the bottom (hero skill, dodge)
var meter_color = T.BRASS
var cool = 0.0            # 0..1 share of a cooldown still to run: a hatched sweep over the top of the face
var selected = false
var held = false          # a finger is on it (controls that take touches through main.update_hold)
var badge = ""            # a small stamp at the corner ("New")
var plates: Array = []    # Rect2s (button-local) behind labels that sit on top of this button as separate nodes; kept solid while disabled / cooling
var fsize = 19
var shape_cut = 9.0
var _down = false
var _d: UIDraw

func _init():
	if _theme == null:
		_theme = Theme.new()
		var empty = StyleBoxEmpty.new()
		for s in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
			_theme.set_stylebox(s, "Button", empty)
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color", "font_focus_color", "font_hover_pressed_color"]:
			_theme.set_color(c, "Button", Color(0, 0, 0, 0))
	theme = _theme
	focus_mode = Control.FOCUS_NONE
	_d = UIDraw.new()
	_d.item = self
	button_down.connect(func(): _down = true; queue_redraw())
	button_up.connect(func(): _down = false; queue_redraw())
	mouse_exited.connect(func(): if _down: _down = false; queue_redraw())

func upd(props: Dictionary = {}):
	for k in props: set(k, props[k])
	queue_redraw()

func _face_colors() -> Array:
	## [face, edge, text]
	var f: Array
	match look:
		"seal": f = [T.SEAL, T.INK, T.VELLUM_HI]
		"ink": f = [T.CLOTH_HI, T.MIST_LO, T.VELLUM_HI]
		"verdi": f = [T.VERDI, T.INK, T.VELLUM_HI]
		"kraft": f = [T.KRAFT, T.INK, T.INK]
		"brass": f = [T.BRASS, T.INK, T.INK]
		"ghost": f = [Color(0, 0, 0, 0), Color(0, 0, 0, 0), T.VELLUM_HI]
		"tab": f = [T.CLOTH_HI, T.MIST_LO, T.MIST]
		"folder": f = [T.KRAFT, T.INK, T.INK]
		_: f = [T.VELLUM_HI, T.INK, T.INK]
	if selected and look == "tab": f = [T.VELLUM_HI, T.INK, T.INK]
	if selected and look == "folder": f = [T.VELLUM_HI, T.INK, T.INK]
	if disabled and look != "ghost":
		var dark = look in ["ink", "tab"]
		# The hatching is the state cue; the words stay at full contrast (they sit on a solid plate, see _plate).
		f = [T.CLOTH_LO if dark else T.VELLUM_LO, Color(T.INK_SOFT, 0.8) if not dark else T.MIST_LO, T.VELLUM_HI if dark else T.INK]
	elif _down or held:
		f[0] = (f[0] as Color).darkened(0.16)
	return f

func _draw():
	var r = Rect2(Vector2.ZERO, size)
	if round_shape: _draw_round(r)
	elif look == "tab": _draw_tab(r)
	elif look == "folder": _draw_folder(r)
	elif look == "ghost": _draw_ghost(r)
	else: _draw_rect(r)

func _sh() -> float:
	return 3.0 if minf(size.x, size.y) < 46.0 else 5.0

func _busy() -> bool:
	## Disabled or cooling down: hatching / a sweep lies over the face, so words are set on a solid plate.
	return (disabled or cool > 0.0) and look != "ghost"

func _plate_style() -> Array:
	## [fill, edge, text] of the plate that holds the words while the button is busy.
	var dark_face = (disabled and look in ["ink", "tab"]) or (not disabled and look in ["seal", "ink", "verdi", "tab"])
	if dark_face: return [Color(T.CLOTH, 0.97), Color(T.MIST_LO, 0.65), T.VELLUM_HI]
	return [Color(T.VELLUM_HI, 0.98), Color(T.INK_SOFT, 0.6), T.INK]

func _draw_plate(r: Rect2, style: Array):
	_d.snip(r, 4.0, style[0], UIDraw.TL | UIDraw.BR)
	_d.snip_outline(r, 4.0, style[1], 1.5, UIDraw.TL | UIDraw.BR)

func _content(area: Rect2, col: Color, edge: Color, center_x: bool = true):
	## glyph + label (+ sub line) + price tag, centred in `area`.
	var lines = text.split("\n") if text != "" else PackedStringArray()
	var fnt = T.font("bold")
	var plated = _busy() and text != ""
	var pstyle = _plate_style()
	if plated: col = pstyle[2]
	var avail = area.size.x - 18.0
	var icon_w = 0.0
	var icon_s = 0.0
	if glyph != "":
		icon_s = minf(area.size.y * 0.30, 15.0) if text != "" else minf(area.size.y * 0.34, 22.0)
		icon_w = icon_s * 2.0 + 7.0
	var price_w = 0.0
	var pf = null
	if price >= 0:
		pf = str(price)
		price_w = fnt.get_string_size(pf, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 44.0
	var tsz = fsize
	var widest = 0.0
	for l in lines: widest = maxf(widest, fnt.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, tsz).x)
	var room = avail - icon_w - price_w
	if widest > room:
		tsz = maxi(13, int(floor(fsize * room / widest)))
		widest = 0.0
		for l in lines: widest = maxf(widest, fnt.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, tsz).x)
	var group = icon_w + widest + price_w + (10.0 if price_w > 0.0 and widest > 0.0 else 0.0)
	var x = area.position.x + (area.size.x - group) * 0.5 if center_x else area.position.x + 12.0
	var lh = fnt.get_height(tsz)
	var block = lh * lines.size() + (fnt.get_height(15) if sub != "" else 0.0)
	var y = area.position.y + (area.size.y - block) * 0.5
	if plated:
		var sub_w = 0.0
		if sub != "":
			var ssz0 = T.fit_size(T.font("body"), sub, 15, widest + 40.0, 13)
			sub_w = T.font("body").get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, ssz0).x
		var pw = maxf(group, sub_w) + 20.0
		var pcx = area.position.x + area.size.x * 0.5 if center_x else x + group * 0.5
		var pr = Rect2(pcx - pw * 0.5, y - 4.0, pw, block + 8.0).intersection(area.grow(-4.0))
		_draw_plate(pr, pstyle)
	if glyph != "":
		var gcol = col if look in ["plain", "kraft", "brass"] else (T.BRASS if look == "ink" else col)
		if glyph == "drop":
			var on_dark = plated and pstyle[2] == T.VELLUM_HI or look in ["ink", "seal", "verdi"] and not plated
			gcol = T.INDIGO.lightened(0.35) if on_dark else T.INDIGO   # a drop always means ink, and ink is always indigo
		Icons.draw(_d, glyph, Vector2(x + icon_s, area.position.y + area.size.y * 0.5 - (fnt.get_height(15) * 0.5 if sub != "" else 0.0)), icon_s, gcol, edge if look in ["plain", "kraft", "brass"] else T.INK)
		x += icon_w
	for l in lines:
		_d.text(fnt, l, Vector2(x, y), tsz, col, HORIZONTAL_ALIGNMENT_LEFT, widest + 2.0)
		y += lh
	if sub != "":
		var ssz = T.fit_size(T.font("body"), sub, 15, widest + 40.0, 13)
		_d.text(T.font("body"), sub, Vector2(area.position.x, y - 1.0), ssz, T.alpha(col, 0.92), HORIZONTAL_ALIGNMENT_CENTER, area.size.x)
	if price >= 0:
		var px = x + widest + (10.0 if widest > 0.0 else 0.0)
		var pr = Rect2(px, area.position.y + area.size.y * 0.5 - 16.0, price_w, 32.0)
		# the price stays at full strength even when it cannot be paid yet: it is the number the player is reading for
		_d.snip(pr, 7.0, T.CLOTH, UIDraw.TL | UIDraw.BR)
		Icons.draw(_d, "coin", Vector2(pr.position.x + 16.0, pr.get_center().y), 9.0, T.BRASS, T.INK)
		_d.text(fnt, pf, Vector2(pr.position.x + 30.0, pr.position.y + (pr.size.y - fnt.get_height(17)) * 0.5), 17, T.VELLUM_HI, HORIZONTAL_ALIGNMENT_LEFT, pr.size.x - 32.0)

func _overlays(body: Rect2, c: float, mask: int):
	if meter >= 0.0:
		var tr = Rect2(body.position.x + 10.0, body.end.y - 14.0, body.size.x - 20.0, 7.0)
		draw_rect(tr, Color(T.INK, 0.30))
		draw_rect(Rect2(tr.position, Vector2(tr.size.x * clampf(meter, 0.0, 1.0), tr.size.y)), meter_color)
		draw_rect(tr, T.INK, false, 1.5)
	if cool > 0.0:
		var ch = body.size.y * clampf(cool, 0.0, 1.0)
		var cr = Rect2(body.position + Vector2(2, 2), Vector2(body.size.x - 4, maxf(0.0, ch - 2)))
		draw_rect(cr, Color(T.CLOTH, 0.5))
		_d.hatch(cr, Color(T.VELLUM_HI, 0.35), 8.0, 1.5)
		draw_line(Vector2(cr.position.x, cr.end.y), Vector2(cr.end.x, cr.end.y), T.VELLUM_HI, 2.0)
	if selected and look not in ["tab", "folder"]:
		_d.stitch(body.grow(-5), T.SEAL if look in ["plain", "kraft"] else T.BRASS, 2.0, 6.0)
	if badge != "":
		var bf = T.font("bold")
		var bw = bf.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 14.0
		var br = Rect2(body.end.x - bw - 4.0, body.position.y - 8.0, bw, 20.0)
		_d.snip(br, 4.0, T.SEAL, UIDraw.TL | UIDraw.BR)
		_d.snip_outline(br, 4.0, T.INK, 1.5, UIDraw.TL | UIDraw.BR)
		_d.text(bf, badge, Vector2(br.position.x, br.position.y + 1.0), 13, T.VELLUM_HI, HORIZONTAL_ALIGNMENT_CENTER, br.size.x)

func _draw_rect(r: Rect2):
	var f = _face_colors()
	var sh = _sh()
	var pressed_now = (_down or held) and not disabled
	var body = Rect2(Vector2(sh - 1.5, sh - 1.5) if pressed_now else Vector2.ZERO, r.size - Vector2(sh, sh))
	var c = shape_cut if minf(r.size.x, r.size.y) > 40.0 else 6.0
	var mask = UIDraw.TL | UIDraw.BR
	if not pressed_now and not disabled:
		_d.shadow(body, c, sh, Color(0.04, 0.07, 0.11, 0.5), mask)
	elif pressed_now:
		_d.shadow(body, c, 1.5, Color(0.04, 0.07, 0.11, 0.5), mask)
	_d.snip(body, c, f[0], mask)
	_d.snip(Rect2(body.position + Vector2(c, 2), Vector2(body.size.x - c * 2.0, 2)), 0.0, Color(1, 1, 1, 0.16 if not disabled else 0.0), 0)
	_d.snip_outline(body, c, f[1], 2.5, mask)
	if disabled: _d.hatch(body.grow(-3), Color(f[1], 0.3), 10.0, 1.5)
	_overlays(body, c, mask)
	if _busy() and not plates.is_empty():
		var ps = _plate_style()
		for pr in plates: _draw_plate(pr, ps)
	_content(body, f[2], f[1])

func _draw_round(r: Rect2):
	var f = _face_colors()
	var sh = _sh()
	var pressed_now = (_down or held) and not disabled
	var dia = minf(r.size.x, r.size.y) - sh
	var ctr = Vector2(dia * 0.5, dia * 0.5) + (Vector2(sh - 1.5, sh - 1.5) if pressed_now else Vector2.ZERO)
	if not pressed_now and not disabled:
		_d.draw_circle(ctr + Vector2(sh, sh * 1.1), dia * 0.5, Color(0.04, 0.07, 0.11, 0.5))
	if look == "seal": _d.seal(ctr, dia * 0.5, f[0], f[1])
	else: _d.circle_ring(ctr, dia * 0.5, f[0], f[1], 2.5)
	if disabled:
		_d.item.draw_arc(ctr, dia * 0.5, 0.0, TAU, 20, Color(T.INK_SOFT, 0.7), 2.0)
	if glyph != "":
		Icons.draw(_d, glyph, ctr, dia * 0.26, T.BRASS if look in ["ink", "seal"] else f[0].lightened(0.3), f[2] if look != "seal" else T.INK)
	if text != "":
		var fnt = T.font("bold")
		var tsz = T.fit_size(fnt, text, fsize, dia * 0.8, 13)
		_d.text(fnt, text, Vector2(ctr.x - dia * 0.5, ctr.y - fnt.get_height(tsz) * 0.5), tsz, f[2], HORIZONTAL_ALIGNMENT_CENTER, dia)
	if sub != "":
		_d.text(T.font("bold"), sub, Vector2(0, r.size.y - 18), 13, T.VELLUM_HI, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	if meter >= 0.0:
		_d.item.draw_arc(ctr, dia * 0.5 + 4.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(meter, 0.0, 1.0), 24, meter_color, 4.0)

func _draw_tab(r: Rect2):
	## Side rail index tab: sits against the left edge; the active one is pulled out and joined to the page.
	var f = _face_colors()
	var pull = 12.0 if selected else 0.0
	var body = Rect2(Vector2(-14.0 + pull, 0), Vector2(r.size.x - pull * 0.0 + 14.0 - 6.0, r.size.y - 4.0))
	if _down and not disabled: body.position.x += 3.0
	var mask = UIDraw.TR | UIDraw.BR
	_d.shadow(body, 12.0, 4.0, Color(0.03, 0.05, 0.08, 0.55), mask)
	_d.snip(body, 12.0, f[0], mask)
	_d.snip_outline(body, 12.0, f[1], 2.5, mask)
	if selected:
		# a ribbon marker in the tab and a brass pin
		_d.snip(Rect2(body.end.x - 22.0, body.position.y + 6.0, 10.0, body.size.y - 12.0), 0.0, T.SEAL, 0)
	var cx = body.position.x + 14.0 + (r.size.x - 20.0) * 0.5
	var col = f[2]
	if glyph != "":
		Icons.draw(_d, glyph, Vector2(cx, body.position.y + body.size.y * 0.38), 16.0, T.SEAL if selected else T.BRASS, T.INK if selected else T.MIST_LO)
	var fnt = T.font("bold")
	var tsz = T.fit_size(fnt, text, 15, r.size.x - 18.0, 13)
	_d.text(fnt, text, Vector2(body.position.x + 14.0, body.position.y + body.size.y * 0.62), tsz, col, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 20.0)
	if badge != "":
		_d.circle_ring(Vector2(body.end.x - 30.0, body.position.y + 12.0), 6.0, T.SEAL, T.INK, 1.5)

func _draw_folder(r: Rect2):
	## In-page tab: a kraft folder tab; the selected one is the page's own paper, taller, with no seam under it.
	var f = _face_colors()
	var body = Rect2(Vector2(0, 0 if selected else 6.0), Vector2(r.size.x - 4.0, r.size.y - (0 if selected else 6.0)))
	if _down and not disabled: body.position.y += 2.0
	var mask = UIDraw.TL | UIDraw.TR
	_d.snip(body, 10.0, f[0], mask)
	_d.snip_outline(body, 10.0, f[1], 2.5, mask)
	if selected:
		draw_rect(Rect2(body.position.x + 2.5, body.end.y - 3.0, body.size.x - 5.0, 6.0), f[0])
	else:
		_d.hatch(Rect2(body.position + Vector2(3, 3), body.size - Vector2(6, 8)), Color(T.KRAFT_LO, 0.3), 11.0, 1.5)
		# keep the hatching out from behind the label: a hatched frame around a clear middle
		_d.snip(Rect2(body.position + Vector2(12, 7), body.size - Vector2(24, 17)), 0.0, f[0], 0)
	var tr = Rect2(body.position.x, body.position.y + 2.0, body.size.x, body.size.y - 6.0)
	var save_icon = glyph
	_content(tr, f[2], f[1])

func _draw_ghost(r: Rect2):
	var col = T.VELLUM_HI if not disabled else T.MIST_LO
	if _down: col = T.BRASS
	var fnt = T.font("bold")
	var tsz = T.fit_size(fnt, text, fsize, r.size.x - 24.0, 13)
	var tw = fnt.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, tsz).x
	var x = 0.0
	if glyph != "":
		Icons.draw(_d, glyph, Vector2(r.size.x * 0.5 - tw * 0.5 - 12.0, r.size.y * 0.5), 10.0, T.BRASS, T.VELLUM_HI)
		x = 8.0
	_d.text(fnt, text, Vector2(x, (r.size.y - fnt.get_height(tsz)) * 0.5), tsz, col, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	var uy = (r.size.y + fnt.get_height(tsz)) * 0.5 + 1.0
	draw_dashed_line(Vector2(r.size.x * 0.5 - tw * 0.5 + x, uy), Vector2(r.size.x * 0.5 + tw * 0.5 + x, uy), T.alpha(col, 0.7), 1.5, 5.0)
