extends RefCounted
## Procedural icons in the game's own language: flat cut-paper fills with an ink outline, drawn on a -1..1 box scaled by `s`.
## Usage (inside any _draw): Icons.draw(d, "coin", center, half_size, fill_colour, ink_colour)
## `d` is a UIDraw (scripts/ui/ui_draw.gd). Every icon is a handful of cheap primitives; nothing here allocates per frame beyond arrays.
const NAMES = ["coin", "drop", "tower", "sword", "shield", "bow", "star", "star_empty", "lock", "check", "chev_l", "chev_r", "chev_u", "chev_d", "plus", "close", "pause", "gear", "book", "flag", "tent", "swords", "scroll", "ballista", "crown", "flask", "blade", "armor", "charm", "hourglass", "warning", "heart", "dodge", "burst", "eye", "speed", "map", "help", "skull", "people", "bolt", "wagon", "sound", "music", "vibe", "sparkle", "back", "home", "target", "hammer"]

static func _t(c: Vector2, s: float, pts: Array) -> PackedVector2Array:
	var out = PackedVector2Array()
	for p in pts: out.append(c + Vector2(p[0], p[1]) * s)
	return out

static func _poly(d, c: Vector2, s: float, pts: Array, fill: Color, edge: Color, w: float = 2.0):
	var p = _t(c, s, pts)
	if fill.a > 0.0: d.draw_colored_polygon(p, fill)
	if edge.a > 0.0 and w > 0.0: d.draw_outline(p, edge, w)

static func _ln(d, c: Vector2, s: float, a: Array, b: Array, col: Color, w: float = 2.5):
	d.item.draw_line(c + Vector2(a[0], a[1]) * s, c + Vector2(b[0], b[1]) * s, col, w)

static func _ring(d, c: Vector2, s: float, p: Array, r: float, fill: Color, edge: Color, w: float = 2.0):
	var q = c + Vector2(p[0], p[1]) * s
	if fill.a > 0.0: d.draw_circle(q, r * s, fill)
	if edge.a > 0.0: d.item.draw_arc(q, r * s, 0.0, TAU, 18, edge, w)

static func draw(d, name: String, c: Vector2, s: float, fill: Color, ink: Color):
	var w = clampf(s * 0.13, 1.6, 3.2)
	var hi = fill.lightened(0.35)
	var lo = fill.darkened(0.3)
	match name:
		"coin":
			_ring(d, c, s, [0, 0], 0.95, fill, ink, w)
			_ring(d, c, s, [0, 0], 0.62, Color(0, 0, 0, 0), lo, w * 0.7)
			_ln(d, c, s, [0, -0.32], [0, 0.32], lo, w)
		"drop":
			_poly(d, c, s, [[0, -1.0], [0.55, -0.15], [0.72, 0.3], [0.5, 0.78], [0, 1.0], [-0.5, 0.78], [-0.72, 0.3], [-0.55, -0.15]], fill, ink, w)
			_ln(d, c, s, [-0.3, 0.2], [-0.2, 0.55], hi, w)
		"tower":
			_poly(d, c, s, [[-0.7, 1.0], [-0.7, -0.35], [-0.9, -0.35], [-0.9, -0.95], [-0.5, -0.95], [-0.5, -0.65], [-0.17, -0.65], [-0.17, -0.95], [0.17, -0.95], [0.17, -0.65], [0.5, -0.65], [0.5, -0.95], [0.9, -0.95], [0.9, -0.35], [0.7, -0.35], [0.7, 1.0]], fill, ink, w)
			_poly(d, c, s, [[-0.25, 1.0], [-0.25, 0.3], [0, 0.1], [0.25, 0.3], [0.25, 1.0]], ink, Color(0, 0, 0, 0))
		"sword":
			_poly(d, c, s, [[0.15, -1.0], [0.35, -0.8], [-0.1, 0.45], [-0.45, 0.2]], fill, ink, w)
			_ln(d, c, s, [-0.55, 0.3], [-0.05, 0.8], ink, w * 1.5)
			_ln(d, c, s, [-0.3, 0.55], [-0.75, 0.95], ink, w * 1.5)
		"swords":
			draw(d, "sword", c + Vector2(-0.12, 0) * s, s * 0.95, fill, ink)
			d.item.draw_set_transform(c + Vector2(0.12, 0) * s, 0.0, Vector2(-1, 1))
			draw(d, "sword", Vector2.ZERO, s * 0.95, fill.darkened(0.15), ink)
			d.item.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"shield":
			_poly(d, c, s, [[-0.8, -0.8], [0, -1.0], [0.8, -0.8], [0.8, 0.0], [0.5, 0.6], [0, 1.0], [-0.5, 0.6], [-0.8, 0.0]], fill, ink, w)
			_ln(d, c, s, [0, -0.85], [0, 0.85], lo, w * 0.8)
			_ln(d, c, s, [-0.7, -0.15], [0.7, -0.15], lo, w * 0.8)
		"bow":
			d.item.draw_arc(c + Vector2(0.3, 0) * s, 0.95 * s, PI * 0.55, PI * 1.45, 12, ink, w * 1.4)
			_ln(d, c, s, [0.22, -0.9], [0.22, 0.9], fill, w * 0.7)
			_ln(d, c, s, [-0.7, 0], [0.7, 0], ink, w)
			_poly(d, c, s, [[0.9, 0], [0.55, -0.22], [0.55, 0.22]], fill, ink, w * 0.7)
		"star", "star_empty":
			var pts: Array = []
			for i in 10:
				var r = 1.0 if i % 2 == 0 else 0.45
				var a = -PI / 2.0 + TAU * float(i) / 10.0
				pts.append([cos(a) * r, sin(a) * r + 0.06])
			if name == "star": _poly(d, c, s, pts, fill, ink, w)
			else: _poly(d, c, s, pts, Color(ink.r, ink.g, ink.b, 0.18), Color(ink.r, ink.g, ink.b, 0.6), w * 0.8)
		"lock":
			d.item.draw_arc(c + Vector2(0, -0.25) * s, 0.5 * s, PI, TAU, 10, ink, w * 1.4)
			_ln(d, c, s, [-0.5, -0.25], [-0.5, 0.0], ink, w * 1.4)
			_ln(d, c, s, [0.5, -0.25], [0.5, 0.0], ink, w * 1.4)
			_poly(d, c, s, [[-0.8, -0.05], [0.8, -0.05], [0.8, 0.95], [-0.8, 0.95]], fill, ink, w)
			_ring(d, c, s, [0, 0.4], 0.16, ink, Color(0, 0, 0, 0))
		"check":
			_ln(d, c, s, [-0.8, 0.05], [-0.3, 0.6], ink, w * 1.8)
			_ln(d, c, s, [-0.3, 0.6], [0.85, -0.6], ink, w * 1.8)
		"chev_l": _chev(d, c, s, -1, 0, ink, w)
		"chev_r": _chev(d, c, s, 1, 0, ink, w)
		"chev_u": _chev(d, c, s, 0, -1, ink, w)
		"chev_d": _chev(d, c, s, 0, 1, ink, w)
		"back":
			_ln(d, c, s, [0.7, 0], [-0.7, 0], ink, w * 1.6)
			_ln(d, c, s, [-0.7, 0], [-0.1, -0.6], ink, w * 1.6)
			_ln(d, c, s, [-0.7, 0], [-0.1, 0.6], ink, w * 1.6)
		"plus":
			_ln(d, c, s, [-0.7, 0], [0.7, 0], ink, w * 1.8)
			_ln(d, c, s, [0, -0.7], [0, 0.7], ink, w * 1.8)
		"close":
			_ln(d, c, s, [-0.65, -0.65], [0.65, 0.65], ink, w * 1.8)
			_ln(d, c, s, [0.65, -0.65], [-0.65, 0.65], ink, w * 1.8)
		"pause":
			_poly(d, c, s, [[-0.62, -0.75], [-0.18, -0.75], [-0.18, 0.75], [-0.62, 0.75]], ink, ink)
			_poly(d, c, s, [[0.18, -0.75], [0.62, -0.75], [0.62, 0.75], [0.18, 0.75]], ink, ink)
		"gear":
			for i in 8:
				var a = TAU * float(i) / 8.0
				d.item.draw_line(c + Vector2.from_angle(a) * 0.62 * s, c + Vector2.from_angle(a) * 0.98 * s, ink, w * 2.2)
			_ring(d, c, s, [0, 0], 0.7, fill, ink, w)
			_ring(d, c, s, [0, 0], 0.26, ink, Color(0, 0, 0, 0))
		"book":
			_poly(d, c, s, [[-0.95, -0.65], [0, -0.45], [0.95, -0.65], [0.95, 0.75], [0, 0.95], [-0.95, 0.75]], fill, ink, w)
			_ln(d, c, s, [0, -0.45], [0, 0.95], ink, w)
			_ln(d, c, s, [-0.65, -0.2], [-0.2, -0.08], lo, w * 0.8)
			_ln(d, c, s, [-0.65, 0.2], [-0.2, 0.32], lo, w * 0.8)
			_ln(d, c, s, [0.65, -0.2], [0.2, -0.08], lo, w * 0.8)
		"flag":
			_ln(d, c, s, [-0.7, -0.95], [-0.7, 1.0], ink, w * 1.3)
			_poly(d, c, s, [[-0.7, -0.9], [0.85, -0.6], [0.4, -0.25], [0.85, 0.1], [-0.7, -0.05]], fill, ink, w)
		"tent":
			_poly(d, c, s, [[0, -0.95], [0.95, 0.85], [-0.95, 0.85]], fill, ink, w)
			_poly(d, c, s, [[0, -0.05], [0.3, 0.85], [-0.3, 0.85]], ink, ink)
		"scroll":
			_poly(d, c, s, [[-0.65, -0.8], [0.7, -0.8], [0.7, 0.8], [-0.65, 0.8]], fill, ink, w)
			_ring(d, c, s, [-0.65, -0.55], 0.25, hi, ink, w)
			_ring(d, c, s, [0.7, 0.55], 0.25, hi, ink, w)
			for i in 3: _ln(d, c, s, [-0.35, -0.35 + i * 0.35], [0.4, -0.35 + i * 0.35], lo, w * 0.8)
		"map":
			_poly(d, c, s, [[-0.95, -0.7], [-0.32, -0.9], [0.32, -0.7], [0.95, -0.9], [0.95, 0.7], [0.32, 0.9], [-0.32, 0.7], [-0.95, 0.9]], fill, ink, w)
			_ln(d, c, s, [-0.32, -0.9], [-0.32, 0.7], ink, w * 0.7)
			_ln(d, c, s, [0.32, -0.7], [0.32, 0.9], ink, w * 0.7)
			_ln(d, c, s, [-0.7, 0.3], [-0.45, -0.1], seal_col(), w)
			_ln(d, c, s, [-0.05, 0.1], [0.2, -0.3], seal_col(), w)
		"ballista":
			_poly(d, c, s, [[-0.9, 0.85], [-0.45, 0.2], [0.2, 0.2], [0.7, 0.85]], fill, ink, w)
			d.item.draw_arc(c + Vector2(-0.35, -0.3) * s, 0.7 * s, -PI * 0.45, PI * 0.45, 10, ink, w * 1.3)
			_ln(d, c, s, [-0.35, -0.9], [-0.35, 0.3], ink, w * 0.7)
			_ln(d, c, s, [-0.9, -0.3], [0.95, -0.3], ink, w * 1.2)
			_poly(d, c, s, [[1.0, -0.3], [0.62, -0.5], [0.62, -0.1]], fill, ink, w * 0.7)
		"crown":
			_poly(d, c, s, [[-0.9, 0.7], [-0.9, -0.5], [-0.45, 0.05], [0, -0.8], [0.45, 0.05], [0.9, -0.5], [0.9, 0.7]], fill, ink, w)
			_ln(d, c, s, [-0.85, 0.45], [0.85, 0.45], lo, w * 0.8)
		"flask":
			_poly(d, c, s, [[-0.28, -0.95], [0.28, -0.95], [0.28, -0.35], [0.85, 0.7], [0.85, 0.95], [-0.85, 0.95], [-0.85, 0.7], [-0.28, -0.35]], fill, ink, w)
			_ln(d, c, s, [-0.5, 0.35], [0.5, 0.35], hi, w)
		"blade":
			_poly(d, c, s, [[0, -1.0], [0.28, -0.55], [0.28, 0.4], [-0.28, 0.4], [-0.28, -0.55]], fill, ink, w)
			_ln(d, c, s, [-0.6, 0.45], [0.6, 0.45], ink, w * 1.6)
			_ln(d, c, s, [0, 0.45], [0, 0.95], ink, w * 1.6)
		"armor":
			_poly(d, c, s, [[-0.95, -0.7], [-0.4, -0.9], [0, -0.55], [0.4, -0.9], [0.95, -0.7], [0.75, 0.0], [0.6, 0.95], [-0.6, 0.95], [-0.75, 0.0]], fill, ink, w)
			_ln(d, c, s, [0, -0.5], [0, 0.9], lo, w * 0.8)
		"charm":
			for p in [[0, -0.5], [0.5, 0], [0, 0.5], [-0.5, 0]]:
				_ring(d, c, s, p, 0.42, fill, ink, w * 0.8)
			_ring(d, c, s, [0, 0], 0.22, hi, ink, w * 0.6)
		"hourglass":
			_poly(d, c, s, [[-0.65, -0.9], [0.65, -0.9], [0.1, 0], [0.65, 0.9], [-0.65, 0.9], [-0.1, 0]], fill, ink, w)
			_ln(d, c, s, [-0.8, -0.9], [0.8, -0.9], ink, w * 1.5)
			_ln(d, c, s, [-0.8, 0.9], [0.8, 0.9], ink, w * 1.5)
		"warning":
			_poly(d, c, s, [[0, -0.95], [0.98, 0.8], [-0.98, 0.8]], fill, ink, w)
			_ln(d, c, s, [0, -0.3], [0, 0.25], ink, w * 1.6)
			_ring(d, c, s, [0, 0.56], 0.09, ink, Color(0, 0, 0, 0))
		"heart":
			_poly(d, c, s, [[0, 0.9], [-0.95, -0.05], [-0.8, -0.7], [-0.35, -0.8], [0, -0.4], [0.35, -0.8], [0.8, -0.7], [0.95, -0.05]], fill, ink, w)
		"dodge":
			_ln(d, c, s, [-0.8, 0.45], [0.6, 0.45], ink, w * 1.4)
			_poly(d, c, s, [[0.95, 0.45], [0.45, 0.05], [0.45, 0.85]], fill, ink, w * 0.8)
			_ln(d, c, s, [-0.8, -0.25], [0.2, -0.25], ink, w)
			_ln(d, c, s, [-0.5, -0.8], [0.0, -0.8], ink, w)
		"burst":
			var bp: Array = []
			for i in 16:
				var rr = 1.0 if i % 2 == 0 else 0.5
				var a = TAU * float(i) / 16.0
				bp.append([cos(a) * rr, sin(a) * rr])
			_poly(d, c, s, bp, fill, ink, w)
		"eye":
			_poly(d, c, s, [[-1.0, 0], [-0.5, -0.5], [0.5, -0.5], [1.0, 0], [0.5, 0.5], [-0.5, 0.5]], fill, ink, w)
			_ring(d, c, s, [0, 0], 0.3, ink, Color(0, 0, 0, 0))
		"speed":
			_poly(d, c, s, [[-0.9, -0.7], [-0.1, 0], [-0.9, 0.7]], fill, ink, w)
			_poly(d, c, s, [[0.0, -0.7], [0.8, 0], [0.0, 0.7]], fill, ink, w)
		"help":
			d.item.draw_arc(c + Vector2(0, -0.3) * s, 0.55 * s, PI * 1.05, TAU + 0.6, 12, ink, w * 1.6)
			_ln(d, c, s, [0.45, -0.1], [0, 0.35], ink, w * 1.6)
			_ln(d, c, s, [0, 0.35], [0, 0.55], ink, w * 1.6)
			_ring(d, c, s, [0, 0.88], 0.11, ink, Color(0, 0, 0, 0))
		"skull":
			_ring(d, c, s, [0, -0.15], 0.78, fill, ink, w)
			_poly(d, c, s, [[-0.45, 0.4], [0.45, 0.4], [0.4, 0.95], [-0.4, 0.95]], fill, ink, w)
			_ring(d, c, s, [-0.3, -0.15], 0.2, ink, Color(0, 0, 0, 0))
			_ring(d, c, s, [0.3, -0.15], 0.2, ink, Color(0, 0, 0, 0))
		"people":
			for p in [[-0.5, 0.0], [0.5, 0.0], [0, -0.25]]:
				_ring(d, c, s, [p[0], p[1] - 0.35], 0.28, fill, ink, w * 0.8)
				_poly(d, c, s, [[p[0] - 0.4, p[1] + 0.9], [p[0] - 0.3, p[1] - 0.05], [p[0] + 0.3, p[1] - 0.05], [p[0] + 0.4, p[1] + 0.9]], fill, ink, w * 0.8)
		"bolt":
			_poly(d, c, s, [[0.2, -1.0], [-0.65, 0.15], [-0.05, 0.15], [-0.3, 1.0], [0.7, -0.2], [0.05, -0.2]], fill, ink, w)
		"wagon":
			_poly(d, c, s, [[-0.8, -0.5], [0.8, -0.5], [0.7, 0.35], [-0.7, 0.35]], fill, ink, w)
			_ring(d, c, s, [-0.5, 0.55], 0.32, hi, ink, w)
			_ring(d, c, s, [0.5, 0.55], 0.32, hi, ink, w)
		"sound":
			_poly(d, c, s, [[-0.9, -0.3], [-0.45, -0.3], [0.1, -0.8], [0.1, 0.8], [-0.45, 0.3], [-0.9, 0.3]], fill, ink, w)
			d.item.draw_arc(c + Vector2(0.1, 0) * s, 0.5 * s, -0.9, 0.9, 8, ink, w * 1.3)
			d.item.draw_arc(c + Vector2(0.1, 0) * s, 0.85 * s, -0.9, 0.9, 8, ink, w * 1.3)
		"music":
			_ring(d, c, s, [-0.4, 0.6], 0.34, ink, Color(0, 0, 0, 0))
			_ln(d, c, s, [-0.1, 0.55], [-0.1, -0.75], ink, w * 1.3)
			_ln(d, c, s, [-0.1, -0.75], [0.75, -0.5], ink, w * 1.6)
			_ln(d, c, s, [0.75, -0.5], [0.75, 0.3], ink, w * 1.3)
			_ring(d, c, s, [0.45, 0.4], 0.3, ink, Color(0, 0, 0, 0))
		"vibe":
			_poly(d, c, s, [[-0.35, -0.9], [0.35, -0.9], [0.35, 0.9], [-0.35, 0.9]], fill, ink, w)
			_ln(d, c, s, [-0.7, -0.5], [-0.7, 0.5], ink, w * 1.2)
			_ln(d, c, s, [0.7, -0.5], [0.7, 0.5], ink, w * 1.2)
		"sparkle":
			_poly(d, c, s, [[0, -1.0], [0.22, -0.22], [1.0, 0], [0.22, 0.22], [0, 1.0], [-0.22, 0.22], [-1.0, 0], [-0.22, -0.22]], fill, ink, w * 0.8)
		"home":
			_poly(d, c, s, [[0, -0.95], [0.95, 0], [0.65, 0], [0.65, 0.9], [-0.65, 0.9], [-0.65, 0], [-0.95, 0]], fill, ink, w)
		"target":
			_ring(d, c, s, [0, 0], 0.85, Color(0, 0, 0, 0), ink, w)
			_ring(d, c, s, [0, 0], 0.4, Color(0, 0, 0, 0), ink, w)
			_ln(d, c, s, [-1.0, 0], [1.0, 0], ink, w * 0.8)
			_ln(d, c, s, [0, -1.0], [0, 1.0], ink, w * 0.8)
		"hammer":
			_poly(d, c, s, [[-0.8, -0.8], [0.2, -0.8], [0.2, -0.2], [-0.8, -0.2]], fill, ink, w)
			_ln(d, c, s, [-0.3, -0.2], [0.7, 0.9], ink, w * 1.8)
		_:
			_ring(d, c, s, [0, 0], 0.8, fill, ink, w)

static func seal_col() -> Color:
	return Color("b8332b")

static func _chev(d, c: Vector2, s: float, dx: int, dy: int, ink: Color, w: float):
	var tip = Vector2(dx, dy) * 0.6
	var perp = Vector2(-dy, dx)
	var a = tip - Vector2(dx, dy) * 1.0 + perp * 0.9
	var b = tip - Vector2(dx, dy) * 1.0 - perp * 0.9
	d.item.draw_line(c + a * s * 0.8, c + tip * s * 0.8, ink, w * 1.8)
	d.item.draw_line(c + b * s * 0.8, c + tip * s * 0.8, ink, w * 1.8)
