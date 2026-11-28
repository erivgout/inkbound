extends Control
## InkGauge: a readout bar drawn as a ledger rule. A dark plate, a fill that stops at tick marks, an icon seal at one end, text on top.
## Set `frac` (0..1) and `text` through set_value(); a pale trail lags behind when the value drops so damage is seen, not just read.
## Redraws only when something changed. Used for keeps, ink, hero health, bosses, charge.
const T = preload("res://scripts/ui/tok.gd")
const UIDraw = preload("res://scripts/ui/ui_draw.gd")
const Icons = preload("res://scripts/ui/ui_icons.gd")
var frac = 1.0
var trail = 1.0
var text = ""
var sub = ""              # smaller second readout at the other end ("+14.0/s")
var icon = ""
var color = T.VERDI
var rtl = false           # fills from the right (the enemy keep)
var ticks = 5
var font_size = 17
var show_trail = true
var pulse = 0.0           # >0: a flash that fades (set by main when a value jumps)
var on_cloth = true       # plate drawn dark; false = paper track (menus)
var _d: UIDraw

func _init():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_d = UIDraw.new()
	_d.item = self
	set_process(false)

func set_value(f: float, t: String = "", s: String = ""):
	f = clampf(f, 0.0, 1.0)
	var changed = absf(f - frac) > 0.0005 or t != text or s != sub
	if f < frac - 0.002 and show_trail: trail = maxf(trail, frac)
	if f > trail: trail = f
	frac = f
	text = t
	sub = s
	if changed: queue_redraw()
	set_process(show_trail and trail > frac + 0.001)

func _process(delta):
	trail = move_toward(trail, frac, delta * 0.35)
	pulse = maxf(0.0, pulse - delta * 2.5)
	queue_redraw()
	if trail <= frac + 0.001 and pulse <= 0.0: set_process(false)

func flash():
	pulse = 1.0
	set_process(true)

func _draw():
	var r = Rect2(Vector2.ZERO, size)
	var seal_d = size.y + 8.0 if icon != "" else 0.0
	var track = Rect2(Vector2(seal_d * 0.5 if not rtl else 0.0, 3.0), Vector2(size.x - seal_d * 0.5, size.y - 6.0))
	var c = 7.0
	if on_cloth:
		_d.snip(track, c, Color(T.CLOTH.r, T.CLOTH.g, T.CLOTH.b, 0.9), UIDraw.TR | UIDraw.BL)
	else:
		_d.snip(track, c, T.VELLUM_LO, UIDraw.TR | UIDraw.BL)
	var inner = track.grow(-4.0)
	inner.position.x += (seal_d * 0.5 - 2.0) if (icon != "" and not rtl) else 0.0
	inner.size.x -= (seal_d * 0.5 - 2.0) if icon != "" else 0.0
	if rtl and icon != "": inner.size.x = track.size.x - 8.0 - (seal_d * 0.5 - 2.0)
	if rtl and icon != "": inner.position.x = track.position.x + 4.0
	var w = inner.size.x
	if show_trail and trail > frac:
		var tw = w * trail
		var tx = inner.position.x if not rtl else inner.end.x - tw
		draw_rect(Rect2(tx, inner.position.y, tw, inner.size.y), Color(T.VELLUM_HI, 0.75))
	var fw = w * frac
	if fw > 0.5:
		var fx = inner.position.x if not rtl else inner.end.x - fw
		draw_rect(Rect2(fx, inner.position.y, fw, inner.size.y), color)
		draw_rect(Rect2(fx, inner.position.y, fw, 3.0), color.lightened(0.28))
		if pulse > 0.0: draw_rect(Rect2(fx, inner.position.y, fw, inner.size.y), Color(1, 1, 1, 0.5 * pulse))
	for i in range(1, ticks):
		var tx2 = inner.position.x + w * i / ticks
		draw_line(Vector2(tx2, inner.end.y - 5.0), Vector2(tx2, inner.end.y), Color(T.CLOTH, 0.55), 1.5)
	_d.snip_outline(track, c, Color(T.VELLUM, 0.6) if on_cloth else T.INK, 1.5, UIDraw.TR | UIDraw.BL)
	if icon != "":
		var cx = (seal_d * 0.5) if not rtl else size.x - seal_d * 0.5
		var cy = size.y * 0.5
		_d.circle_ring(Vector2(cx, cy), seal_d * 0.5 - 2.0, color.darkened(0.15), T.INK, 2.5)
		Icons.draw(_d, icon, Vector2(cx, cy), seal_d * 0.24, T.VELLUM_HI, T.INK)
	var fnt = T.font("bold")
	var ty = (size.y - fnt.get_height(font_size)) * 0.5
	var pad = (seal_d if not rtl else 0.0) + 10.0
	var rpad = 10.0 + (seal_d if rtl else 0.0)
	if text != "":
		_d.text_outlined(fnt, text, Vector2(pad, ty), font_size, T.VELLUM_HI, T.CLOTH, 5, HORIZONTAL_ALIGNMENT_LEFT, size.x - pad - rpad)
	if sub != "":
		var sf = T.font("bold")
		_d.text_outlined(sf, sub, Vector2(pad, (size.y - sf.get_height(16)) * 0.5), 16, T.VELLUM, T.CLOTH, 4, HORIZONTAL_ALIGNMENT_RIGHT, size.x - pad - rpad)
