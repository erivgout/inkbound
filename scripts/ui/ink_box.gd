extends Control
## InkBox: every non-interactive paper object of the interface, one node, drawn custom.
## kind: page (big sheet), slip (item card), plate (dark readout on the scene), tag (hang-tag), ribbon (banner), stamp (rubber stamp),
##       stars (row of paper stars), icon (a single icon), rule (dashed divider), seat (recessed well behind a figure)
## tone: vellum, kraft, cloth, sunk, seal, verdi, brass. Call `upd({...})` to change props and redraw; never rebuild the node.
const UIC = preload("res://scripts/ui/tok.gd")
const UIDraw = preload("res://scripts/ui/ui_draw.gd")
const Icons = preload("res://scripts/ui/ui_icons.gd")
var kind = "slip"
var tone = "vellum"
var text = ""
var icon = ""
var selected = false
var locked = false
var stitched = false
var lift = 4.0            # hard shadow offset; 0 = flat on the page
var angle = 0.0           # stamps and tags only
var color = Color.WHITE   # stamp / icon / star fill colour
var count = 0             # stars: filled
var of = 3                # stars: total
var font_size = 17
var dim = false           # drawn faded (locked silhouettes sit on a dimmed slip)
var backed = false        # stamps: a paper backing, for a stamp laid over hatching or artwork
var seed_value = 1
var _d: UIDraw

func _init():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_d = UIDraw.new()
	_d.item = self

func upd(props: Dictionary = {}):
	for k in props: set(k, props[k])
	queue_redraw()

func tone_faces() -> Array:
	## [face, edge, text]
	match tone:
		"kraft": return [UIC.KRAFT, UIC.INK, UIC.INK]
		"cloth": return [UIC.CLOTH_HI, UIC.MIST_LO, UIC.VELLUM_HI]
		"sunk": return [UIC.VELLUM_LO, UIC.INK_SOFT, UIC.INK]
		"seal": return [UIC.SEAL, UIC.INK, UIC.VELLUM_HI]
		"verdi": return [UIC.VERDI, UIC.INK, UIC.VELLUM_HI]
		"brass": return [UIC.BRASS, UIC.INK, UIC.INK]
	return [UIC.VELLUM_HI, UIC.INK, UIC.INK]

func _draw():
	var r = Rect2(Vector2.ZERO, size)
	var f = tone_faces()
	match kind:
		"page": _page(r, f)
		"slip": _slip(r, f)
		"plate": _plate(r, f)
		"tag": _tag(r, f)
		"ribbon": _ribbon(r, f)
		"stamp": _stamp(r)
		"stars": _stars(r)
		"icon": Icons.draw(_d, icon, r.get_center(), minf(r.size.x, r.size.y) * 0.5, color, UIC.INK if tone == "vellum" else f[1])
		"rule": draw_dashed_line(Vector2(0, size.y * 0.5), Vector2(size.x, size.y * 0.5), Color(UIC.INK_SOFT, 0.55), 2.0, 6.0)
		"seat": _seat(r)
		"halo": _d.snip_outline(r.grow(-2), 11.0, color, 3.0)

func _page(r: Rect2, f: Array):
	var c = 14.0
	var body = Rect2(r.position, r.size - Vector2(8, 8))
	# two loose sheets under the top one, so the page reads as a stack
	_d.snip(Rect2(body.position + Vector2(8, 8), body.size), c, Color(UIC.VELLUM_LO.r, UIC.VELLUM_LO.g, UIC.VELLUM_LO.b, 1.0))
	_d.snip_outline(Rect2(body.position + Vector2(8, 8), body.size), c, Color(UIC.INK, 0.8), 2.0)
	_d.snip(Rect2(body.position + Vector2(4, 4), body.size), c, UIC.VELLUM)
	_d.snip_outline(Rect2(body.position + Vector2(4, 4), body.size), c, Color(UIC.INK, 0.9), 2.0)
	_d.snip(body, c, f[0] if tone != "vellum" else UIC.VELLUM_HI)
	_d.grain(body.grow(-8), seed_value, Color(UIC.INK, 0.07), 26)
	_d.snip_outline(body, c, UIC.INK, 3.0)
	if stitched: _d.stitch(body.grow(-9), Color(UIC.INK_SOFT, 0.5), 1.5, 6.0)

func _slip(r: Rect2, f: Array):
	var c = 9.0
	var body = Rect2(r.position, r.size - Vector2(lift, lift * 1.1)) if lift > 0.0 else r
	if lift > 0.0: _d.shadow(body, c, lift)
	var face: Color = f[0]
	if dim: face = face.darkened(0.12)
	_d.snip(body, c, face)
	if locked:
		# Hatching is the "not yet" cue, but only as a frame: the middle stays clear paper so the labels on the slip keep full contrast.
		_d.hatch(body.grow(-3), Color(UIC.INK, 0.22), 10.0, 1.5)
		_d.snip(body.grow(-9), c * 0.5, face)
	if selected:
		_d.snip(body.grow(-5), c * 0.7, Color(UIC.BRASS, 0.22))
	_d.snip_outline(body, c, f[1], 3.0 if selected else 2.0)
	if selected: _d.stitch(body.grow(-6), UIC.SEAL, 2.0, 7.0)
	elif stitched: _d.stitch(body.grow(-6), Color(f[1], 0.45), 1.5, 6.0)

func _plate(r: Rect2, f: Array):
	## Dark readout laid over the scene: cloth at 86 % with a thin vellum rule on top, so it never fights the artwork.
	var c = 8.0
	_d.snip(r, c, Color(UIC.CLOTH.r, UIC.CLOTH.g, UIC.CLOTH.b, 0.88), UIDraw.TR | UIDraw.BL)
	_d.snip_outline(r, c, Color(UIC.VELLUM.r, UIC.VELLUM.g, UIC.VELLUM.b, 0.55), 1.5, UIDraw.TR | UIDraw.BL)

func _tag(r: Rect2, f: Array):
	var face = f[0]
	draw_set_transform(r.get_center(), angle, Vector2.ONE)
	var rr = Rect2(-r.size * 0.5, r.size)
	_d.tag(rr, face, f[1], Color(UIC.CLOTH, 0.9))
	var pad = 28.0
	var fnt = UIC.font("bold")
	var tw = fnt.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var tx = rr.position.x + pad
	if icon != "":
		Icons.draw(_d, icon, Vector2(tx + font_size * 0.5, 0), font_size * 0.62, color if color != Color.WHITE else (UIC.INDIGO if icon == "drop" else UIC.BRASS), UIC.INK)
		tx += font_size * 1.3
	_d.text(fnt, text, Vector2(tx, -font_size * 0.62), font_size, f[2], HORIZONTAL_ALIGNMENT_LEFT, rr.end.x - tx - 8.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if tw < 0.0: pass

func _ribbon(r: Rect2, f: Array):
	var body = Rect2(r.position, r.size - Vector2(0, 4))
	_d.ribbon(Rect2(body.position + Vector2(3, 4), body.size), Color(UIC.CLOTH, 0.45), Color(0, 0, 0, 0), 14.0)
	_d.ribbon(body, f[0], f[1], 14.0)
	var fnt = UIC.font("display")
	_d.text(fnt, text, Vector2(14, (body.size.y - font_size * 1.15) * 0.5), font_size, f[2], HORIZONTAL_ALIGNMENT_LEFT, body.size.x - 40.0)

func _stamp(r: Rect2):
	## A rubber stamp: double rule, ink-bleed ring, slightly crooked. Always carries a word so the state never rests on colour alone.
	draw_set_transform(r.get_center(), angle, Vector2.ONE)
	var rr = Rect2(-r.size * 0.5, r.size)
	if backed: _d.snip(rr, 6.0, Color(UIC.VELLUM_HI, 0.97), UIDraw.TL | UIDraw.TR | UIDraw.BR | UIDraw.BL)
	_d.snip_outline(rr, 6.0, Color(color, 0.95), 3.0, UIDraw.TL | UIDraw.TR | UIDraw.BR | UIDraw.BL)
	_d.snip_outline(rr.grow(-5), 4.0, Color(color, 0.7), 1.5, UIDraw.TL | UIDraw.TR | UIDraw.BR | UIDraw.BL)
	var fnt = UIC.font("bold")
	var tsz = UIC.fit_size(fnt, text, font_size, r.size.x - 22.0, 13)
	var tw = fnt.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, tsz).x
	var h = fnt.get_height(tsz)
	var tx = -tw * 0.5
	if icon != "":
		Icons.draw(_d, icon, Vector2(-tw * 0.5 - tsz * 0.2, 0), tsz * 0.6, color, color)
		tx += tsz * 0.55
	draw_string(fnt, Vector2(tx, -h * 0.5 + fnt.get_ascent(tsz)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, tsz, color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _stars(r: Rect2):
	var s = minf(r.size.y * 0.5, r.size.x / (of * 2.0))
	for i in of:
		var c = Vector2(s + i * (s * 2.2), r.size.y * 0.5)
		Icons.draw(_d, "star" if i < count else "star_empty", c, s * 0.92, UIC.BRASS, UIC.INK)

func _seat(r: Rect2):
	## A recessed well a figure stands in: darker paper with an inner shadow along the top and left.
	_d.snip(r, 8.0, UIC.VELLUM_LO, UIDraw.TL | UIDraw.BR)
	draw_rect(Rect2(r.position + Vector2(3, 3), Vector2(r.size.x - 6, 4)), Color(UIC.INK, 0.14))
	draw_rect(Rect2(r.position + Vector2(3, 3), Vector2(4, r.size.y - 6)), Color(UIC.INK, 0.10))
	_d.snip_outline(r, 8.0, Color(UIC.INK, 0.6), 1.5, UIDraw.TL | UIDraw.BR)
	if locked: _d.hatch(r.grow(-3), Color(UIC.INK, 0.12), 10.0, 1.5)

## Stamp it down: scale in with a thud, then settle. Skipped (set instantly) when decorative motion is off.
func thump(reduced: bool = false):
	if reduced:
		modulate.a = 1.0
		return
	pivot_offset = size * 0.5
	scale = Vector2(1.7, 1.7)
	modulate.a = 0.0
	var tw = create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "modulate:a", 1.0, 0.1)
