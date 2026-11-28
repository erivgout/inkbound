extends RefCounted
## ArtFx - projectiles, impacts, spell / hero-ability effects and status overlays.
## All of it is cosmetic and reads battle state only. Entry points called by art.gd:
##   draw_shot(s)        one entry of battle.shots     -> proj_<kind>(s, t, a, b) then impact_<kind>(p, f)
##   draw_effect(e)      one entry of battle.effects   -> fx_<kind>(e, t, p)
##   draw_status(u, p, s) buff / debuff overlays on a unit
## To add a projectile: write `proj_<kind>(s, t, a, b)` (a = start, b = end in screen space, t 0..1 flight
## progress) and optionally `impact_<kind>(p, f)` (f 0..1 over the 0.14 s after landing), and give the kind a
## flight time in battle.gd FLY_TIME. To add an effect: write `fx_<kind>(e, t, p)` (t 0..1 over its life, p is
## the effect position in screen space) and set its life in battle.gd FX_LIFE (or pass extra.life).

const INK = Color("272d2b")
const CREAM = Color("faf5e8")
const GOLD = Color("dba73f")
const RUST = Color("d76540")
const EMBER = Color("ff9a4d")
const SAGE = Color("4f8a7a")
const SAGE_L = Color("8fbcab")
const ICE = Color("9fd3e6")
const VENOM = Color("7fae4c")
const VIOLET = Color("8a6fd6")
const GROUND = 490.0

var c                       # ArtCanvas proxy (art_canvas.gd)
var b                     # battle
var cam = 0.0
var low = false
var clock = 0.0
var rt = 0.0
var shake = 0.0
var _fn: Dictionary = {}

func rnd(n: float) -> float:
	return fposmod(sin(n * 12.9898) * 43758.5453, 1.0)

func al(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, clampf(a, 0.0, 1.0))

func ease_out(t: float) -> float:
	return 1.0 - pow(1.0 - clampf(t, 0.0, 1.0), 3.0)

func ln(a: Vector2, b2: Vector2, col: Color, w: float = 3.0):
	c.draw_line(a, b2, col, w, true)

func flat_ring(p: Vector2, rx: float, ry: float, col: Color, w: float = 3.0, n: int = 28):
	var pts = PackedVector2Array()
	for i in n + 1:
		pts.append(p + Vector2(cos(i * TAU / n) * rx, sin(i * TAU / n) * ry))
	c.draw_polyline(pts, col, w, true)

func flat_disc(p: Vector2, rx: float, ry: float, col: Color, n: int = 20):
	var pts = PackedVector2Array()
	for i in n:
		pts.append(p + Vector2(cos(i * TAU / n) * rx, sin(i * TAU / n) * ry))
	c.draw_colored_polygon(pts, col)

func star(p: Vector2, ro: float, ri: float, n: int, rot: float, col: Color):
	var pts = PackedVector2Array()
	for i in n * 2:
		pts.append(p + Vector2.from_angle(rot + i * PI / n) * (ro if i % 2 == 0 else ri))
	c.draw_colored_polygon(pts, col)

func plus(p: Vector2, r: float, col: Color):
	ln(p + Vector2(-r, 0), p + Vector2(r, 0), col, r * 0.7)
	ln(p + Vector2(0, -r), p + Vector2(0, r), col, r * 0.7)

func bolt(a: Vector2, b2: Vector2, seed_v: float, col: Color, core: Color, w: float = 5.0, segs: int = 8, amp: float = 16.0):
	var pts = PackedVector2Array([a])
	var d = b2 - a
	var n = Vector2(-d.y, d.x).normalized()
	for i in range(1, segs):
		var k = float(i) / segs
		pts.append(a + d * k + n * (rnd(seed_v + i * 3.1) - 0.5) * 2.0 * amp)
	pts.append(b2)
	c.draw_polyline(pts, col, w * 2.0, true)
	c.draw_polyline(pts, core, w * 0.6, true)

func fn_for(prefix: String, name: String) -> Callable:
	var key = prefix + name
	if not _fn.has(key):
		_fn[key] = Callable(self, key) if has_method(key) else Callable()
	return _fn[key]

# =============================================================================================
# projectiles
# =============================================================================================
func muzzle(kind: String) -> Vector2:
	match kind:
		"bow": return Vector2(18, 0)
		"robot": return Vector2(38, -2)
		"dragon": return Vector2(28, 2)
		"staff", "star": return Vector2(18, 10)
		"bomb": return Vector2(12, 6)
		"siege": return Vector2(8, 10)
		"angel": return Vector2(22, 5)
	return Vector2(14, 0)

func draw_shot(s: Dictionary):
	var fly = s.fly
	var el = fly + 0.14 - s.life
	var dir = 1.0 if s.team == 0 else -1.0
	var kind = s.kind
	var a = s.from - Vector2(cam, 0) + muzzle(kind) * Vector2(dir, 1.0)
	var bb = s.to - Vector2(cam, 0)
	if kind == "ballista":
		a = s.from - Vector2(cam, 0)
	if el < fly:
		var f = fn_for("proj_", kind)
		if not f.is_null():
			f.call(s, clampf(el / fly, 0.0, 1.0), a, bb)
	else:
		var f2 = fn_for("impact_", kind)
		if f2.is_null():
			f2 = fn_for("impact_", "melee")
		f2.call(bb, clampf((el - fly) / 0.14, 0.0, 1.0), s)

func arc_pos(a: Vector2, bb: Vector2, t: float, h: float) -> Vector2:
	return a.lerp(bb, t) + Vector2(0, -sin(t * PI) * h)

func _tail(a: Vector2, bb: Vector2, t: float, h: float, n: int, span: float, col: Color, w: float):
	for i in n:
		var tt = maxf(0.0, t - (i + 1) * span)
		c.draw_circle(arc_pos(a, bb, tt, h), w * (1.0 - i / float(n)), al(col, 0.5 * (1.0 - i / float(n))))

func proj_bow(s, t, a, bb):
	var h = minf(46.0, a.distance_to(bb) * 0.2)
	var p = arc_pos(a, bb, t, h)
	var q = arc_pos(a, bb, minf(1.0, t + 0.03), h)
	var d = (q - p).normalized() if q != p else Vector2.RIGHT
	var n = Vector2(-d.y, d.x)
	var hero = s.get("hid", -1) == 1
	if hero and not low:
		_tail(a, bb, t, h, 4, 0.04, Color(1.0, 0.9, 0.5), 3.0)
	ln(p - d * 22.0, p, INK, 3.4)
	ln(p - d * 21.0, p, CREAM if s.team == 0 else Color("dccfb2"), 1.8)
	c.draw_colored_polygon(PackedVector2Array([p + n * 3.0, p + d * 8.0, p - n * 3.0]), Color("aab4b4") if not hero else GOLD)
	for k in 2:
		ln(p - d * (21.0 - k * 3.0), p - d * (23.0 - k * 3.0) + n * 3.0, RUST if s.team != 0 else SAGE, 1.8)
		ln(p - d * (21.0 - k * 3.0), p - d * (23.0 - k * 3.0) - n * 3.0, RUST if s.team != 0 else SAGE, 1.8)

func proj_wings(s, t, a, bb):
	var h = minf(34.0, a.distance_to(bb) * 0.25)
	var p = arc_pos(a, bb, t, h)
	var q = arc_pos(a, bb, minf(1.0, t + 0.03), h)
	var d = (q - p).normalized() if q != p else Vector2.RIGHT
	ln(p - d * 16.0, p + d * 6.0, INK, 3.2)
	ln(p - d * 15.0, p + d * 5.0, Color("a8805a"), 1.6)
	c.draw_colored_polygon(PackedVector2Array([p + d * 5.0 + Vector2(-d.y, d.x) * 3.0, p + d * 13.0, p + d * 5.0 - Vector2(-d.y, d.x) * 3.0]), Color("aab4b4"))

func proj_staff(s, t, a, bb):
	var col = SAGE_L if s.team == 0 else EMBER
	var p = a.lerp(bb, t)
	if not low:
		for i in 5:
			var tt = maxf(0.0, t - i * 0.05)
			var q = a.lerp(bb, tt) + Vector2(0, sin(tt * 18.0 + i) * 3.0)
			c.draw_circle(q, 5.0 - i * 0.8, al(col, 0.5 - i * 0.09))
	c.draw_circle(p, 8.5, al(col, 0.3))
	c.draw_circle(p, 5.4 + sin(t * 30.0) * 0.8, INK)
	c.draw_circle(p, 4.0, col)
	c.draw_circle(p + Vector2(-1, -1), 1.5, Color(1, 1, 1, 0.9))

func proj_star(s, t, a, bb):
	var col = GOLD if s.team == 0 else EMBER
	var p = arc_pos(a, bb, t, 20.0)
	if not low:
		var pts = PackedVector2Array()
		for i in 7:
			var tt = maxf(0.0, t - i * 0.045)
			pts.append(arc_pos(a, bb, tt, 20.0))
		c.draw_polyline(pts, al(col, 0.45), 6.0, true)
		c.draw_polyline(pts, al(Color(1, 1, 0.9), 0.5), 2.0, true)
	star(p, 11.0, 4.0, 5, t * 20.0, INK)
	star(p, 9.0, 3.2, 5, t * 20.0, col)

func proj_bomb(s, t, a, bb):
	var h = minf(80.0, 26.0 + a.distance_to(bb) * 0.3)
	var p = arc_pos(a, bb, t, h)
	c.draw_circle(p, 9.4, INK if s.team == 0 else Color("382431"))
	c.draw_circle(p, 7.6, Color("3b4340") if s.team == 0 else Color("5c3b4c"))
	c.draw_circle(p + Vector2(-2.5, -2.5), 2.2, Color(1, 1, 1, 0.35))
	var fuse = p + Vector2.from_angle(t * 14.0 - 1.57) * 9.0
	ln(p + Vector2.from_angle(t * 14.0 - 1.57) * 8.0, fuse + Vector2.from_angle(t * 14.0 - 1.57) * 4.0, Color("9a7650"), 2.4)
	var sp = fuse + Vector2.from_angle(t * 14.0 - 1.57) * 6.0
	star(sp, 4.4, 1.5, 4, t * 40.0, EMBER)
	if not low:
		_tail(a, bb, t, h, 3, 0.04, Color(0.6, 0.55, 0.5), 3.4)

func proj_robot(s, t, a, bb):
	var p = a.lerp(bb, t)
	if not low:
		for i in 4:
			var q = a.lerp(bb, maxf(0.0, t - i * 0.08))
			c.draw_circle(q + Vector2(0, -i * 1.2), 3.0 + i * 1.8, Color(0.82, 0.8, 0.74, 0.5 - i * 0.11))
	c.draw_circle(p, 6.4, INK)
	c.draw_circle(p + Vector2(-1.6, -1.6), 1.8, Color(1, 1, 1, 0.45))

func proj_dragon(s, t, a, bb):
	var p = a.lerp(bb, t)
	var d = (bb - a).normalized()
	var n = Vector2(-d.y, d.x)
	var fl = sin(t * 60.0) * 2.0
	c.draw_colored_polygon(PackedVector2Array([p - d * 26.0, p + n * (8.0 + fl), p + d * 8.0, p - n * (8.0 - fl)]), RUST)
	c.draw_colored_polygon(PackedVector2Array([p - d * 17.0, p + n * 5.0, p + d * 6.0, p - n * 5.0]), EMBER)
	c.draw_circle(p + d * 2.0, 3.0, Color(1, 0.95, 0.7))

func proj_angel(s, t, a, bb):
	var p = a.lerp(bb, t)
	var d = (bb - a).normalized()
	var n = Vector2(-d.y, d.x)
	var col = Color(1.0, 0.94, 0.65) if s.team == 0 else EMBER
	c.draw_circle(p, 10.0, al(col, 0.3))
	c.draw_colored_polygon(PackedVector2Array([p - d * 20.0, p + n * 4.0, p + d * 10.0, p - n * 4.0]), col)
	ln(p - d * 24.0, p - d * 8.0, al(col, 0.5), 2.0)

func proj_medic(s, t, a, bb):
	var h = minf(34.0, a.distance_to(bb) * 0.25)
	var p = arc_pos(a, bb, t, h)
	c.draw_circle(p, 6.0, INK)
	c.draw_circle(p, 4.4, Color("c8eadf") if s.team == 0 else VENOM)
	c.draw_circle(p + Vector2(0, 1.4), 3.0, SAGE_L if s.team == 0 else Color("a7d36c"))
	ln(p + Vector2(0, -6), p + Vector2(0, -9), INK, 2.4)

func proj_siege(s, t, a, bb):
	var h = minf(110.0, 40.0 + a.distance_to(bb) * 0.3)
	var p = arc_pos(a, bb, t, h)
	var rock = Color("8d8776")
	c.draw_colored_polygon(star_poly(p, 10.0, t * 9.0), INK)
	c.draw_colored_polygon(star_poly(p, 8.2, t * 9.0), rock)
	c.draw_circle(p + Vector2(-2, -2), 2.4, Color(1, 1, 1, 0.25))
	if not low:
		_tail(a, bb, t, h, 4, 0.04, Color(0.7, 0.66, 0.58), 4.0)

func star_poly(p: Vector2, r: float, rot: float) -> PackedVector2Array:
	var pts = PackedVector2Array()
	for i in 7:
		pts.append(p + Vector2.from_angle(rot + i * TAU / 7.0) * r * (0.82 + 0.18 * rnd(i * 2.3)))
	return pts

func proj_ballista(s, t, a, bb):
	var h = 36.0
	var p = arc_pos(a, bb, t, h)
	var q = arc_pos(a, bb, minf(1.0, t + 0.03), h)
	var d = (q - p).normalized() if q != p else Vector2.DOWN
	var n = Vector2(-d.y, d.x)
	if not low:
		for i in 6:
			var tt = maxf(0.0, t - i * 0.03)
			var o = arc_pos(a, bb, tt, h)
			ln(o - n * 4.0, o + n * 4.0, al(Color(1, 1, 0.9), 0.35 - i * 0.05), 2.0)
	ln(p - d * 40.0, p + d * 6.0, INK, 6.0)
	ln(p - d * 39.0, p + d * 5.0, Color("c9a07a"), 3.2)
	c.draw_colored_polygon(PackedVector2Array([p + d * 4.0 + n * 6.0, p + d * 20.0, p + d * 4.0 - n * 6.0]), INK)
	c.draw_colored_polygon(PackedVector2Array([p + d * 6.0 + n * 3.6, p + d * 16.0, p + d * 6.0 - n * 3.6]), Color("aab4b4"))
	for k in 2:
		c.draw_colored_polygon(PackedVector2Array([p - d * (38.0 - k * 6.0), p - d * (46.0 - k * 6.0) + n * 7.0, p - d * (34.0 - k * 6.0)]), RUST)
		c.draw_colored_polygon(PackedVector2Array([p - d * (38.0 - k * 6.0), p - d * (46.0 - k * 6.0) - n * 7.0, p - d * (34.0 - k * 6.0)]), RUST)

# ---- impacts -----------------------------------------------------------------------------
func impact_melee(p: Vector2, f: float, s = null):
	if low:
		return
	var col = Color(1.0, 0.95, 0.8) if s == null or s.team == 0 else Color(1.0, 0.7, 0.4)
	for i in 4:
		var a = i * 1.57 + 0.4
		ln(p + Vector2.from_angle(a) * (6.0 + 12.0 * f), p + Vector2.from_angle(a) * (12.0 + 20.0 * f), al(col, 1.0 - f), 3.0)
	c.draw_circle(p, 6.0 * (1.0 - f), al(col, 0.8))

func impact_bow(p: Vector2, f: float, s = null):
	if low:
		return
	c.draw_circle(p, 5.0 + 6.0 * f, al(Color(0.85, 0.8, 0.7), 0.5 * (1.0 - f)))
	for i in 3:
		ln(p + Vector2(i * 4.0 - 4.0, 0), p + Vector2(i * 6.0 - 6.0, -8.0 - 6.0 * f), al(INK, 1.0 - f), 2.0)

func impact_staff(p: Vector2, f: float, s = null):
	if low:
		return
	var col = SAGE_L if s == null or s.team == 0 else EMBER
	c.draw_arc(p, 8.0 + 26.0 * f, 0, TAU, 16, al(col, 1.0 - f), 3.0, true)
	for i in 5:
		var a = i * 1.26 + rnd(i) * 2.0
		c.draw_circle(p + Vector2.from_angle(a) * (6.0 + 22.0 * f), 2.0, al(col, 1.0 - f))

func impact_star(p: Vector2, f: float, s = null):
	if low:
		return
	star(p, 8.0 + 36.0 * f, 4.0 + 10.0 * f, 5, f * 2.0, al(GOLD if s == null or s.team == 0 else EMBER, 0.8 * (1.0 - f)))
	c.draw_arc(p, 12.0 + 40.0 * f, 0, TAU, 20, al(Color(1, 1, 0.9), 1.0 - f), 2.5, true)

func impact_bomb(p: Vector2, f: float, s = null):
	boom_at(p, f, 0.75)

func impact_siege(p: Vector2, f: float, s = null):
	boom_at(p, f, 1.0)
	if not low:
		for i in 5:
			var a = -0.6 - i * 0.5
			c.draw_circle(p + Vector2(cos(a) * (10.0 + 30.0 * f), sin(a) * (14.0 + 34.0 * f) + 30.0 * f * f), 3.2, al(Color("8d8776"), 1.0 - f))

func impact_ballista(p: Vector2, f: float, s = null):
	pass

func impact_robot(p: Vector2, f: float, s = null):
	if low:
		return
	c.draw_circle(p, 8.0 + 8.0 * f, al(Color(0.5, 0.48, 0.45), 0.6 * (1.0 - f)))
	star(p, 12.0 + 8.0 * f, 4.0, 6, 0.5, al(EMBER, 1.0 - f))

func impact_dragon(p: Vector2, f: float, s = null):
	if low:
		return
	c.draw_circle(p, 10.0 + 18.0 * f, al(RUST, 0.7 * (1.0 - f)))
	c.draw_circle(p, 6.0 + 10.0 * f, al(EMBER, 0.9 * (1.0 - f)))
	for i in 4:
		var a = -0.4 - i * 0.7
		ln(p + Vector2.from_angle(a) * 8.0, p + Vector2.from_angle(a) * (14.0 + 18.0 * f), al(EMBER, 1.0 - f), 3.0)

func impact_angel(p: Vector2, f: float, s = null):
	if low:
		return
	var col = Color(1.0, 0.95, 0.7) if s == null or s.team == 0 else EMBER
	for i in 6:
		var a = i * TAU / 6.0
		ln(p + Vector2.from_angle(a) * 4.0, p + Vector2.from_angle(a) * (10.0 + 24.0 * f), al(col, 1.0 - f), 3.0)
	c.draw_circle(p, 8.0 * (1.0 - f) + 2.0, al(col, 0.7))

func impact_medic(p: Vector2, f: float, s = null):
	if low:
		return
	c.draw_circle(p, 6.0 + 14.0 * f, al(Color("c8eadf") if s == null or s.team == 0 else VENOM, 0.6 * (1.0 - f)))

func boom_at(p: Vector2, f: float, size: float):
	if low:
		c.draw_circle(p, 12.0 * size * (1.0 - f) + 3.0, al(EMBER, 0.8))
		return
	var r = (14.0 + 34.0 * ease_out(f)) * size
	c.draw_circle(p, r, al(Color(0.3, 0.27, 0.25), 0.45 * (1.0 - f)))
	c.draw_circle(p, r * 0.75, al(RUST, 0.9 * (1.0 - f * 0.8)))
	c.draw_circle(p, r * 0.45, al(Color(1.0, 0.85, 0.5), 1.0 - f))
	for i in 8:
		var a = i * TAU / 8.0 + 0.2
		ln(p + Vector2.from_angle(a) * r * 0.9, p + Vector2.from_angle(a) * (r + 12.0 * size), al(EMBER, 1.0 - f), 3.0)

# =============================================================================================
# effects
# =============================================================================================
func draw_effect(e: Dictionary):
	var t = 1.0 - e.life / e.max
	var p = Vector2(e.x - cam, e.y)
	var f = fn_for("fx_", e.kind)
	if f.is_null():
		f = fn_for("fx_", "nova")
	f.call(e, t, p)

func fx_nova(e, t, p):
	var col = e.color
	col.a = 1.0 - t
	var radius = (150.0 if e.kind == "nova" else 30.0) * t + 8.0
	c.draw_arc(p, radius, 0, TAU, 28, col, 3.0, true)
	for i in 6:
		var v = Vector2.from_angle(i * TAU / 6.0 + t)
		ln(p + v * radius, p + v * (radius + 10.0), col, 3.0)

func fx_burst(e, t, p):
	## Death: the unit tears into paper scraps and an ink blot.
	var s = e.get("s", 1.0)
	var col = e.color
	flat_disc(p + Vector2(0, 26), 16.0 * s * (0.6 + 0.4 * t), 4.5 * s, al(INK, 0.35 * (1.0 - t)))
	c.draw_circle(p, (8.0 + 22.0 * ease_out(t)) * s, al(Color(0.9, 0.86, 0.78), 0.5 * (1.0 - t)))
	for i in int(7 * s):
		var a = rnd(i + e.x) * TAU
		var sp = 20.0 + rnd(i * 2.0 + e.y) * 40.0
		var q = p + Vector2(cos(a) * sp * ease_out(t) * s * 0.9, sin(a) * sp * ease_out(t) * 0.6 * s - 14.0 * t + 70.0 * t * t)
		var rot = a + t * (4.0 + i)
		var sz = (3.0 + rnd(i * 5.0) * 3.5) * (0.8 + s * 0.2)
		c.draw_colored_polygon(PackedVector2Array([q + Vector2.from_angle(rot) * sz, q + Vector2.from_angle(rot + 2.2) * sz, q + Vector2.from_angle(rot + 4.2) * sz * 0.8]), al(col if i % 2 == 0 else CREAM, 1.0 - t * t))

func fx_boom(e, t, p):
	## Ballista impact.
	boom_at(p + Vector2(0, 24), t, 1.5)
	if not low:
		flat_ring(p + Vector2(0, 38), 90.0 * ease_out(t), 14.0 * ease_out(t), al(RUST, 1.0 - t), 3.0)
		for i in 6:
			var a = -0.5 - i * 0.45
			var q = p + Vector2(cos(a) * 60.0 * ease_out(t), sin(a) * 70.0 * ease_out(t) + 60.0 * t * t + 24.0)
			c.draw_rect(Rect2(q - Vector2(2.5, 2.5), Vector2(5, 5)), al(INK, 1.0 - t))

func fx_heal(e, t, p):
	if e.has("pts"):
		# the Mend spell (carries pts): plusses rise over the whole army and the keep
		fx_heal_all(0, t, Color("6fc2a2"))
		var kc = Vector2(120.0 - cam, 440.0)
		c.draw_arc(kc, 90.0 * ease_out(t), -1.5, 1.5, 18, al(Color("6fc2a2"), 1.0 - t), 4.0, true)
		return
	for i in 3:
		var q = p + Vector2((i - 1) * 9.0, 18.0 - 36.0 * ease_out(t) - i * 4.0)
		plus(q, 4.5, al(Color("6fc2a2"), 1.0 - t))
	c.draw_arc(p + Vector2(0, 22), 10.0 + 14.0 * t, 0, TAU, 14, al(Color("6fc2a2"), 0.6 * (1.0 - t)), 2.0, true)

# ---- spells (named after Content.SKILLS kinds) ------------------------------------------------
func fx_meteor(e, t, p):
	var land = 0.26
	var tgt = Vector2(p.x, GROUND - 14.0)
	if t < land:
		var u = t / land
		var start = tgt + Vector2(-340, -520)
		var head = start.lerp(tgt, u * u * 0.6 + u * 0.4)
		var tail = start.lerp(tgt, maxf(0.0, u * u * 0.6 + u * 0.4 - 0.2))
		c.draw_line(tail, head, al(RUST, 0.5), 22.0, true)
		c.draw_line(tail, head, al(EMBER, 0.8), 12.0, true)
		c.draw_circle(head, 19.0, INK)
		c.draw_circle(head, 15.0, Color("b0502d"))
		c.draw_circle(head + Vector2(3, 3), 6.0, EMBER)
		flat_ring(tgt + Vector2(0, 14), 250.0, 22.0, al(RUST, 0.25 + 0.4 * u), 2.0, 32)
		return
	var u2 = (t - land) / (1.0 - land)
	boom_at(tgt, u2, 3.2)
	flat_ring(tgt + Vector2(0, 14), 250.0 * ease_out(u2 * 2.0), 28.0, al(RUST, 1.0 - u2), 4.0, 32)
	if not low:
		for i in 9:
			var a = -0.3 - i * 0.28
			var q = tgt + Vector2(cos(a) * (40.0 + 150.0 * u2), sin(a) * (30.0 + 180.0 * ease_out(u2)) + 180.0 * u2 * u2 + 10.0)
			c.draw_circle(q, 4.0, al(INK, 1.0 - u2))
			c.draw_circle(q, 2.4, al(RUST, 1.0 - u2))

func fx_comet(e, t, p):
	var land = 0.3
	var tgt = Vector2(p.x, 440.0)
	if t < land:
		var u = t / land
		var start = Vector2(tgt.x - 900.0, -120.0)
		var head = start.lerp(tgt, u * u)
		var tail = start.lerp(tgt, maxf(0.0, u * u - 0.35))
		c.draw_line(tail, head, al(Color("8fd0f0"), 0.4), 44.0, true)
		c.draw_line(tail, head, al(Color(1, 1, 1), 0.85), 18.0, true)
		c.draw_circle(head, 30.0, INK)
		c.draw_circle(head, 25.0, Color("f4f1e6"))
		c.draw_circle(head + Vector2(5, 5), 11.0, Color("8fd0f0"))
		return
	var u2 = (t - land) / (1.0 - land)
	boom_at(tgt, u2, 5.0)
	c.draw_rect(Rect2(0, 0, 1280, 720), al(Color(1, 1, 0.95), 0.4 * (1.0 - u2 * 3.0) if u2 < 0.33 else 0.0))
	if not low:
		for i in 12:
			var a = i * TAU / 12.0
			ln(tgt + Vector2.from_angle(a) * 70.0 * u2, tgt + Vector2.from_angle(a) * (110.0 + 120.0 * u2), al(Color(1, 0.9, 0.6), 1.0 - u2), 4.0)

func fx_freeze(e, t, p):
	var front = 1300.0 * clampf(t / 0.55, 0.0, 1.0)
	c.draw_rect(Rect2(0, 250, front, 270), al(ICE, 0.16 * (1.0 - t)))
	for k in 26:
		var x = k * 50.0 + rnd(k) * 20.0
		if x > front:
			continue
		var age = clampf((front - x) / 260.0, 0.0, 1.0)
		var h = (30.0 + rnd(k + 3.0) * 60.0) * ease_out(age)
		var y = GROUND + 4.0 + rnd(k + 7.0) * 14.0
		c.draw_colored_polygon(PackedVector2Array([Vector2(x - 8, y), Vector2(x, y - h), Vector2(x + 8, y)]), al(Color("d5eef7"), (1.0 - t) * 0.9))
		ln(Vector2(x, y), Vector2(x, y - h), al(ICE, 1.0 - t), 2.0)
	if not low:
		for i in 18:
			var x2 = fposmod(i * 83.0 + t * 180.0, 1280.0)
			if x2 < front:
				star(Vector2(x2, 300.0 + rnd(i) * 180.0 + t * 60.0), 5.0, 1.8, 6, i, al(Color(1, 1, 1), 1.0 - t))

func fx_heal_all(units_team: int, t: float, col: Color, seedv: float = 0.0):
	for u in b.units:
		if u.team == units_team:
			var q = Vector2(u.x - cam, u.y - 30.0)
			if q.x < -60.0 or q.x > 1340.0:
				continue
			var k = fposmod(t * 1.4 + rnd(u.id + seedv), 1.0)
			plus(q + Vector2(sin(k * 6.0) * 6.0, -k * 42.0), 4.2, al(col, 1.0 - t))

func fx_rally(e, t, p):
	for u in b.units:
		if u.team == 0:
			var q = Vector2(u.x - cam, u.y - 85.0)
			if q.x < -60.0 or q.x > 1340.0:
				continue
			var k = ease_out(t)
			ln(q + Vector2(-8, -8 * k), q + Vector2(0, -16 * k - 4.0), al(GOLD, 1.0 - t), 3.0)
			ln(q + Vector2(0, -16 * k - 4.0), q + Vector2(8, -8 * k), al(GOLD, 1.0 - t), 3.0)
	for i in 3:
		var u = clampf(t * 1.6 - i * 0.2, 0.0, 1.0)
		c.draw_arc(Vector2(120.0 - cam, 380.0), 60.0 + 900.0 * u, -0.6, 0.6, 20, al(GOLD, (1.0 - u) * 0.7), 5.0, true)

func fx_chain(e, t, p):
	var pts = e.get("pts", [])
	if pts.is_empty():
		pts = [Vector2(e.x, e.y)]
	var on = t < 0.4 or (t < 0.6 and int(t * 40.0) % 2 == 0)
	for i in pts.size():
		var q = Vector2(pts[i].x - cam, pts[i].y + 30.0)
		var top = Vector2(q.x + 40.0 - i * 9.0, -20.0)
		if on:
			bolt(top, q, i * 7.0 + floor(t * 20.0), al(Color("9bd0ff"), 0.55), Color(1, 1, 0.95), 5.0, 9, 18.0)
		c.draw_circle(q, 18.0 * (1.0 - t) + 4.0, al(Color(0.9, 0.95, 1.0), 0.6 * (1.0 - t)))
		if t > 0.1:
			star(q, 14.0 * (1.0 - t), 4.0, 5, t * 6.0, al(Color("dff0ff"), 1.0 - t))
	if t < 0.1:
		c.draw_rect(Rect2(0, 0, 1280, 720), al(Color(0.9, 0.95, 1.0), 0.18 * (1.0 - t * 10.0)))

func fx_guard(e, t, p):
	for u in b.units:
		if u.team == 0:
			var q = Vector2(u.x - cam, u.y - 40.0)
			if q.x < -60.0 or q.x > 1340.0:
				continue
			c.draw_arc(q, 14.0 + 42.0 * ease_out(t), 0, TAU, 18, al(SAGE_L, 1.0 - t), 3.0, true)
	c.draw_arc(Vector2(120.0 - cam, 440.0), 100.0 + 140.0 * ease_out(t), -1.5, 1.5, 24, al(SAGE_L, 0.8 * (1.0 - t)), 6.0, true)

func fx_push(e, t, p):
	for i in 9:
		var y = 380.0 + i * 15.0 + rnd(i) * 8.0
		var x0 = p.x - 100.0 + rnd(i + 5.0) * 100.0
		var x = x0 + 700.0 * ease_out(t)
		var pts = PackedVector2Array()
		for k in 8:
			pts.append(Vector2(x - k * 11.0, y + sin(k * 0.9 + i + t * 12.0) * 6.0 * (k / 7.0)))
		c.draw_polyline(pts, al(INK, 0.5 * (1.0 - t)), 6.0, true)
		c.draw_polyline(pts, al(Color("e6f6f1"), 0.95 * (1.0 - t)), 3.4, true)
	if not low:
		for i in 7:
			var q = Vector2(p.x + 640.0 * ease_out(t) * (0.5 + rnd(i)) - 80.0, 420.0 + sin(t * 9.0 + i) * 30.0 + i * 6.0)
			c.draw_colored_polygon(PackedVector2Array([q, q + Vector2(7, 2), q + Vector2(3, 7)]), al(Color("c9bfa4"), 1.0 - t))

func fx_summon(e, t, p):
	var cx = 194.0 - cam
	flat_ring(Vector2(cx, GROUND - 6.0), 62.0 * ease_out(t * 2.0), 15.0 * ease_out(t * 2.0), al(GOLD, 1.0 - t), 3.0)
	flat_ring(Vector2(cx, GROUND - 6.0), 40.0 * ease_out(t * 2.0), 10.0 * ease_out(t * 2.0), al(SAGE, 1.0 - t), 2.0)
	for i in 6:
		var a = i * TAU / 6.0 + t * 3.0
		c.draw_circle(Vector2(cx + cos(a) * 44.0, GROUND - 6.0 + sin(a) * 11.0), 3.0, al(GOLD, 1.0 - t))
	for i in 3:
		var x = cx + (i - 1) * 24.0
		c.draw_rect(Rect2(x - 4, GROUND - 6.0 - 80.0 * ease_out(t * 1.5), 8, 80.0 * ease_out(t * 1.5)), al(INK, 0.3 * (1.0 - t)))

func fx_air(e, t, p):
	var pts = e.get("pts", [])
	for q0 in pts:
		var q = Vector2(q0.x - cam, q0.y)
		c.draw_rect(Rect2(q.x - 16.0 * (1.0 - t * 0.4), -10, 32.0 * (1.0 - t * 0.4), q.y + 10.0), al(Color(1.0, 0.92, 0.55), 0.35 * (1.0 - t)))
		c.draw_rect(Rect2(q.x - 6.0, -10, 12, q.y + 10.0), al(Color(1.0, 1.0, 0.9), 0.8 * (1.0 - t)))
		star(q, 22.0 * (1.0 - t), 6.0, 8, t * 3.0, al(Color(1.0, 0.95, 0.6), 1.0 - t))
	c.draw_circle(Vector2(980.0 - cam * 0.03, 90.0), 60.0 + 30.0 * sin(t * PI), al(Color(1.0, 0.9, 0.55), 0.3 * (1.0 - t)))

func fx_quake(e, t, p):
	var pts = PackedVector2Array()
	for i in 21:
		pts.append(Vector2(i * 64.0, GROUND + 12.0 + (rnd(i * 1.7) - 0.5) * 14.0))
	var reveal = clampf(t * 3.0, 0.0, 1.0)
	var n = int(pts.size() * reveal)
	if n >= 2:
		var sub = pts.slice(0, n)
		c.draw_polyline(sub, al(INK, 1.0 - t), 6.0, true)
		c.draw_polyline(sub, al(RUST, 1.0 - t), 2.5, true)
	if not low:
		for i in 14:
			var x = i * 92.0 + rnd(i) * 30.0
			var h = 40.0 * sin(clampf(t * 2.0 - rnd(i + 2.0) * 0.3, 0.0, 1.0) * PI) * (0.4 + rnd(i + 4.0))
			c.draw_rect(Rect2(x, GROUND - h, 9, 9), al(Color("8d8776"), 1.0 - t))
			c.draw_circle(Vector2(x, GROUND + 6.0), 12.0 * t + 4.0, al(Color(0.8, 0.75, 0.65), 0.35 * (1.0 - t)))

func fx_drain(e, t, p):
	var goal = Vector2(700.0, 40.0)
	for q0 in e.get("pts", []):
		var a = Vector2(q0.x - cam, q0.y)
		for k in 4:
			var u = clampf(t * 1.3 - k * 0.08 - 0.05, 0.0, 1.0)
			var m = a.lerp(goal, u) + Vector2(sin(u * PI) * 60.0, 0)
			c.draw_circle(m, 6.0 - k, al(VIOLET if k % 2 == 0 else INK, (1.0 - u) * 0.9))
	c.draw_circle(goal, 20.0 * sin(clampf(t, 0.0, 1.0) * PI), al(VIOLET, 0.3))

func fx_haste(e, t, p):
	for u in b.units:
		if u.team == 0:
			var q = Vector2(u.x - cam, u.y - 30.0)
			if q.x < -60.0 or q.x > 1340.0:
				continue
			for k in 3:
				var y = q.y - 20.0 + k * 20.0
				ln(Vector2(q.x - 14.0, y), Vector2(q.x - 14.0 - 40.0 * (1.0 - t) - 10.0, y), al(INK, 0.4 * (1.0 - t)), 5.0)
				ln(Vector2(q.x - 14.0, y), Vector2(q.x - 14.0 - 40.0 * (1.0 - t) - 10.0, y), al(Color("e8f0c8"), 0.95 * (1.0 - t)), 2.6)
	c.draw_arc(Vector2(120.0 - cam, 440.0), 120.0 * ease_out(t) + 20.0, -1.0, 1.0, 16, al(Color("e8f0c8"), 1.0 - t), 4.0, true)

func fx_poison(e, t, p):
	for u in b.units:
		if u.team == 1:
			var q = Vector2(u.x - cam, u.y - 30.0)
			if q.x < -80.0 or q.x > 1360.0:
				continue
			for k in 3:
				var o = Vector2((k - 1) * 14.0 + sin(t * 5.0 + k) * 4.0, -k * 10.0 * t * 2.0)
				c.draw_circle(q + o, (10.0 + 14.0 * sin(clampf(t, 0.0, 1.0) * PI)) * (1.0 - k * 0.15), al(VENOM, 0.35 * (1.0 - t * 0.6)))
	var q2 = Vector2(p.x, 470.0)
	c.draw_circle(q2, 30.0 * ease_out(t), al(VENOM, 0.3 * (1.0 - t)))

func fx_repair(e, t, p):
	var kc = Vector2(120.0 - cam, 440.0)
	flat_ring(Vector2(kc.x, GROUND), 90.0 * ease_out(t), 14.0, al(Color("6fc2a2"), 1.0 - t), 3.0)
	for i in 9:
		var a = i * TAU / 9.0
		var u = clampf(t * 1.4 - rnd(i) * 0.3, 0.0, 1.0)
		var q = kc + Vector2(cos(a) * (90.0 - 70.0 * u), -sin(a) * 40.0 - 50.0 + 70.0 * u)
		c.draw_rect(Rect2(q - Vector2(5, 3), Vector2(10, 6)), al(Color("c9bfa4"), 1.0 - u * 0.4))
		c.draw_rect(Rect2(q - Vector2(5, 3), Vector2(10, 6)), al(INK, 1.0 - u * 0.4), false, 1.4)
	for i in 4:
		plus(kc + Vector2((i - 1.5) * 26.0, -30.0 - 60.0 * ease_out(t) - i * 8.0), 5.0, al(Color("6fc2a2"), 1.0 - t))

func fx_bow(e, t, p):
	var kc = Vector2(120.0 - cam, 290.0)
	for i in 10:
		var a = i * TAU / 10.0 + t * 6.0
		var r = 24.0 + 22.0 * ease_out(t)
		star(kc + Vector2.from_angle(a) * r, 6.0, 2.0, 4, a, al(GOLD, 1.0 - t))
	c.draw_circle(kc, 28.0 * (1.0 - t) + 8.0, al(Color(1.0, 0.85, 0.4), 0.4 * (1.0 - t)))

func fx_power(e, t, p):
	for u in b.units:
		if u.team == 0:
			var q = Vector2(u.x - cam, u.y - 36.0)
			if q.x < -60.0 or q.x > 1340.0:
				continue
			var k = ease_out(t)
			c.draw_colored_polygon(PackedVector2Array([q + Vector2(-8, -24 * k + 6), q + Vector2(0, -24 * k - 6), q + Vector2(8, -24 * k + 6), q + Vector2(0, -24 * k + 2)]), al(RUST, 1.0 - t))
	for i in 3:
		var u2 = clampf(t * 1.5 - i * 0.15, 0.0, 1.0)
		c.draw_arc(Vector2(120.0 - cam, 400.0), 40.0 + 1000.0 * u2, -0.5, 0.5, 20, al(RUST, (1.0 - u2) * 0.8), 6.0, true)

func fx_stasis(e, t, p):
	var fade = sin(clampf(t, 0.0, 1.0) * PI)
	c.draw_rect(Rect2(0, 0, 1280, 720), al(Color("b9b6e0"), 0.16 * fade))
	for k in 12:
		var x = k * 110.0 + rnd(k) * 40.0
		ln(Vector2(x, 0), Vector2(x, GROUND + 20.0), al(Color("d8d6f4"), 0.25 * fade), 2.0)
	var hc = Vector2(640.0, 200.0)
	c.draw_arc(hc, 46.0, 0, TAU, 28, al(Color("e8e6ff"), 0.8 * fade), 4.0, true)
	ln(hc, hc + Vector2.from_angle(t * 14.0 - 1.57) * 34.0, al(Color("e8e6ff"), 0.9 * fade), 4.0)
	ln(hc, hc + Vector2.from_angle(t * 2.0 - 1.57) * 22.0, al(Color("e8e6ff"), 0.9 * fade), 4.0)

func fx_revive(e, t, p):
	var h = b.hero_unit()
	var x = (h.x - cam) if not h.is_empty() else 215.0 - cam
	c.draw_rect(Rect2(x - 22.0 * (1.0 - t), -10, 44.0 * (1.0 - t), GROUND + 12.0), al(Color(1.0, 0.92, 0.55), 0.35 * (1.0 - t)))
	c.draw_rect(Rect2(x - 8.0, -10, 16, GROUND + 12.0), al(Color(1.0, 1.0, 0.92), 0.8 * (1.0 - t)))
	for i in 6:
		var u = fposmod(t * 1.2 + rnd(i), 1.0)
		c.draw_colored_polygon(PackedVector2Array([Vector2(x + (rnd(i + 3.0) - 0.5) * 70.0, GROUND - u * 250.0), Vector2(x + (rnd(i + 3.0) - 0.5) * 70.0 + 5.0, GROUND - u * 250.0 + 7.0), Vector2(x + (rnd(i + 3.0) - 0.5) * 70.0 - 3.0, GROUND - u * 250.0 + 10.0)]), al(Color(1, 1, 1), 1.0 - t))
	flat_ring(Vector2(x, GROUND), 80.0 * ease_out(t), 14.0, al(GOLD, 1.0 - t), 4.0)

func fx_mana(e, t, p):
	var kc = Vector2(120.0 - cam, 440.0)
	var goal = Vector2(660.0, 60.0)
	for i in 10:
		var u = clampf(t * 1.4 - i * 0.05, 0.0, 1.0)
		var q = kc.lerp(goal, u) + Vector2(sin(u * PI) * 80.0 * (rnd(i) - 0.3), -sin(u * PI) * 40.0)
		c.draw_circle(q, 5.0, al(INK, (1.0 - u * 0.5)))
		c.draw_circle(q, 3.0, al(VIOLET, 1.0 - u * 0.5))
	flat_disc(Vector2(kc.x, GROUND), 40.0 * ease_out(t), 9.0, al(INK, 0.4 * (1.0 - t)))

# ---- boss ----------------------------------------------------------------------------------------
func fx_slam(e, t, p):
	var g = Vector2(p.x, GROUND - 8.0)
	flat_ring(g + Vector2(0, 8), 180.0 * ease_out(t * 1.6), 24.0 * ease_out(t * 1.6), al(RUST, 1.0 - t), 5.0, 32)
	if not low:
		flat_disc(g + Vector2(0, 8), 180.0 * ease_out(t * 1.6), 24.0 * ease_out(t * 1.6), al(Color(0.84, 0.3, 0.15), 0.18 * (1.0 - t)), 32)
		for i in 7:
			var a = i * 0.9 + 0.3
			var u = ease_out(t * 1.5)
			c.draw_circle(g + Vector2((i - 3.0) * 36.0 * (0.4 + u), -24.0 * u * (1 + rnd(i)) + 10.0), 10.0 + 12.0 * u, al(Color(0.82, 0.76, 0.66), 0.55 * (1.0 - t)))
		for i in 8:
			var xo = (i - 3.5) * 22.0
			var h = 34.0 * sin(clampf(t * 2.0, 0.0, 1.0) * PI) * (0.5 + rnd(i))
			c.draw_rect(Rect2(g.x + xo, g.y - h, 8, 8), al(INK, 1.0 - t))

# ---- hero abilities (fx_hero<id>) -------------------------------------------------------------
func fx_hero0(e, t, p):
	## ASH Whirlwind: spinning blade crescents + dust ring.
	var g = Vector2(p.x, GROUND - 4.0)
	flat_ring(g, e.get("r", 300.0) * ease_out(t), 34.0 * ease_out(t), al(Color(1.0, 0.82, 0.55), 1.0 - t), 5.0, 32)
	for i in 3:
		var a0 = t * 16.0 + i * TAU / 3.0
		var r = 60.0 + 70.0 * ease_out(t)
		var pts = PackedVector2Array()
		for k in 12:
			var a = a0 + k * 0.09
			pts.append(Vector2(p.x + cos(a) * r, p.y + 20.0 + sin(a) * r * 0.45))
		c.draw_polyline(pts, al(INK, 0.5 * (1.0 - t)), 11.0, true)
		c.draw_polyline(pts, al(Color(1.0, 0.95, 0.85), 1.0 - t), 6.0, true)
	if not low:
		for i in 8:
			var a = i * TAU / 8.0 + t * 3.0
			c.draw_circle(Vector2(p.x + cos(a) * 200.0 * ease_out(t), g.y - 6.0 - rnd(i) * 20.0 * t), 5.0, al(Color(0.8, 0.75, 0.65), 0.5 * (1.0 - t)))

func fx_hero1(e, t, p):
	## WREN Arrow storm: a volley falls from the sky onto every struck enemy.
	var pts = e.get("pts", [])
	if pts.is_empty():
		pts = [Vector2(e.x + 200.0, 470.0)]
	for i in pts.size():
		var q = Vector2(pts[i].x - cam, pts[i].y)
		for k in 3:
			var delay = rnd(i * 3.0 + k) * 0.3 + k * 0.05
			var u = clampf((t - delay) / 0.22, 0.0, 1.0)
			var top = Vector2(q.x + 80.0 + k * 10.0, -40.0)
			var tip = top.lerp(q + Vector2((k - 1) * 9.0, 8.0), u)
			var d = (q - top).normalized()
			if u > 0.0 and u < 1.0:
				ln(tip - d * 26.0, tip, INK, 3.2)
				ln(tip - d * 25.0, tip, Color(1.0, 0.9, 0.5), 1.8)
				c.draw_colored_polygon(PackedVector2Array([tip + Vector2(-d.y, d.x) * 3.0, tip + d * 8.0, tip - Vector2(-d.y, d.x) * 3.0]), GOLD)
			elif u >= 1.0:
				var f = clampf((t - delay - 0.22) / 0.2, 0.0, 1.0)
				ln(q + Vector2((k - 1) * 9.0, 8.0), q + Vector2((k - 1) * 9.0 + 3.0, -14.0), al(INK, 1.0 - f), 3.0)
				c.draw_circle(q + Vector2((k - 1) * 9.0, 8.0), 4.0 + 12.0 * f, al(Color(1.0, 0.9, 0.5), 0.5 * (1.0 - f)))

func fx_hero2(e, t, p):
	## EMBER Nova: fire ring that leaves frost on survivors.
	var g = Vector2(p.x, GROUND - 6.0)
	boom_at(p + Vector2(0, 10), t * 1.4, 2.0)
	var r = e.get("r", 300.0) * ease_out(t)
	flat_ring(g, r, 40.0 * ease_out(t), al(RUST, 1.0 - t), 6.0, 36)
	flat_ring(g, r * 0.9, 34.0 * ease_out(t), al(EMBER, 1.0 - t), 3.0, 36)
	for i in 14:
		var a = i * TAU / 14.0
		var q = g + Vector2(cos(a) * r, sin(a) * r * 0.13)
		c.draw_colored_polygon(PackedVector2Array([q + Vector2(-6, 0), q + Vector2(sin(t * 20.0 + i) * 3.0, -22.0 * (1.0 - t) - 6.0), q + Vector2(6, 0)]), al(RUST if i % 2 == 0 else EMBER, 1.0 - t))
	if t > 0.5:
		for q0 in e.get("pts", []):
			var q = Vector2(q0.x - cam, q0.y)
			star(q + Vector2(0, -20), 9.0, 3.0, 6, 0.3, al(ICE, (t - 0.5) * 2.0 * (1.0 - t) * 2.0))

func fx_hero3(e, t, p):
	## FLINT Rally: golden shockwave, heal-plusses over the whole army.
	var g = Vector2(p.x, GROUND - 4.0)
	flat_ring(g, 280.0 * ease_out(t), 30.0 * ease_out(t), al(GOLD, 1.0 - t), 6.0, 32)
	c.draw_arc(p + Vector2(0, 8), 30.0 + 90.0 * ease_out(t), 0, TAU, 24, al(Color(1.0, 0.9, 0.55), 1.0 - t), 4.0, true)
	fx_heal_all(0, t, Color("6fc2a2"), 3.0)
	var kc = Vector2(120.0 - cam, 440.0)
	c.draw_arc(kc, 90.0 * ease_out(t), -1.5, 1.5, 18, al(Color("6fc2a2"), 1.0 - t), 4.0, true)

func fx_hero4(e, t, p):
	## NYX Shadow step: a dark smear from the origin to the landing point, afterimages, crescent slashes.
	var x0 = e.get("from_x", e.x) - cam
	var x1 = p.x
	var f = 1.0 - t
	c.draw_colored_polygon(PackedVector2Array([Vector2(x0, 430.0), Vector2(x1, 400.0 + 20.0 * t), Vector2(x1, 484.0), Vector2(x0, 484.0)]), al(Color("3a3566"), 0.5 * f))
	for i in 4:
		var u = i / 3.0
		var q = Vector2(lerpf(x0, x1, u), 470.0)
		c.draw_circle(q + Vector2(0, -52), 10.0, al(VIOLET, 0.35 * f * (0.3 + u)))
		c.draw_rect(Rect2(q.x - 6.0, 430.0, 12.0, 46.0), al(VIOLET, 0.3 * f * (0.3 + u)))
	for q0 in e.get("pts", []):
		var q = Vector2(q0.x - cam, q0.y - 36.0)
		c.draw_arc(q, 26.0, -2.2 + t * 1.5, -0.3 + t * 1.5, 10, al(Color(0.95, 0.92, 1.0), f), 6.0, true)
		c.draw_arc(q, 26.0, -2.2 + t * 1.5, -0.3 + t * 1.5, 10, al(VIOLET, f * 0.5), 12.0, true)
	flat_ring(Vector2(x1, GROUND - 6.0), 60.0 * ease_out(t), 12.0, al(VIOLET, f), 4.0)

func fx_hero5(e, t, p):
	## SOL Daybreak: column of sunlight, radiant ring, feathers, healing sparks on allies.
	var g = Vector2(p.x, GROUND - 4.0)
	c.draw_rect(Rect2(p.x - 36.0 * (1.0 - t * 0.5), -10, 72.0 * (1.0 - t * 0.5), g.y + 10.0), al(Color(1.0, 0.92, 0.55), 0.35 * (1.0 - t)))
	c.draw_rect(Rect2(p.x - 12.0, -10, 24, g.y + 10.0), al(Color(1.0, 1.0, 0.92), 0.85 * (1.0 - t)))
	flat_ring(g, 300.0 * ease_out(t), 36.0 * ease_out(t), al(Color(1.0, 0.85, 0.4), 1.0 - t), 6.0, 32)
	for i in 14:
		var a = i * TAU / 14.0 + 0.2
		var r = 40.0 + 260.0 * ease_out(t)
		ln(Vector2(p.x, p.y) + Vector2(cos(a) * 30.0, sin(a) * 18.0), Vector2(p.x, p.y) + Vector2(cos(a) * r, sin(a) * r * 0.4), al(Color(1.0, 0.95, 0.65), 0.7 * (1.0 - t)), 3.0)
	fx_heal_all(0, t, GOLD, 5.0)
	if not low:
		for i in 6:
			var u = fposmod(t * 1.3 + rnd(i), 1.0)
			var q = Vector2(p.x + (rnd(i + 9.0) - 0.5) * 120.0, 120.0 + u * 330.0)
			c.draw_colored_polygon(PackedVector2Array([q, q + Vector2(5, 3), q + Vector2(-2, 12)]), al(Color(1, 1, 1), 1.0 - t))

# =============================================================================================
# status overlays on units
# =============================================================================================
func draw_status(u: Dictionary, p: Vector2, s: float):
	## p = unit ground position in screen space, s = draw scale. Decorative; skipped under low_fx.
	var buffs = b.buffs
	var air = u.flying
	var mid = p + Vector2(0, -42.0 * s)
	var friendly = u.team == 0
	if u.slow > 0.0:
		for i in 3:
			var a = i * 2.1 + clock * 0.6
			var q = p + Vector2(cos(a) * 16.0 * s, -4.0 + sin(a) * 4.0)
			c.draw_colored_polygon(PackedVector2Array([q + Vector2(-3, 0), q + Vector2(0, -9), q + Vector2(3, 0)]), al(ICE, 0.9))
		c.draw_arc(mid, 26.0 * s, 0.4, 2.7, 8, al(ICE, 0.5), 2.0, true)
	if u.poison > 0.0:
		for i in 3:
			var k = fposmod(clock * 0.9 + i * 0.33, 1.0)
			c.draw_circle(mid + Vector2((i - 1) * 11.0 * s + sin(clock * 4.0 + i) * 2.0, 14.0 * s - k * 46.0 * s), 2.6 + (1.0 - k) * 1.8, al(VENOM, 1.0 - k))
	if friendly:
		if buffs.get("guard", 0) > 0:
			c.draw_circle(mid, 31.0 * s, al(SAGE_L, 0.10))
			c.draw_arc(mid, 31.0 * s, 0, TAU, 20, al(SAGE_L, 0.55 + 0.2 * sin(clock * 4.0 + u.id)), 2.4, true)
			c.draw_arc(mid, 31.0 * s, -0.6, 0.2, 8, al(Color(1, 1, 1), 0.7), 2.4, true)
		if buffs.get("rally", 0) > 0:
			var q = p + Vector2(8.0 * s, -88.0 * s)
			var fl = sin(clock * 12.0 + u.id) * 1.6
			c.draw_colored_polygon(PackedVector2Array([q + Vector2(-3, 0), q + Vector2(fl, -10), q + Vector2(3, 0)]), al(GOLD, 0.95))
		if buffs.get("power", 0) > 0:
			var q2 = p + Vector2(-10.0 * s, -86.0 * s - absf(sin(clock * 5.0 + u.id)) * 3.0)
			c.draw_colored_polygon(PackedVector2Array([q2 + Vector2(-5, 3), q2 + Vector2(0, -4), q2 + Vector2(5, 3), q2 + Vector2(0, 0)]), al(RUST, 0.95))
			flat_ring(p + Vector2(0, -2), 14.0 * s, 4.0 * s, al(RUST, 0.7), 2.0, 12)
		if buffs.get("haste", 0) > 0 and u.mv > 0.2:
			for k in 2:
				var y = p.y - 24.0 * s - k * 16.0 * s
				ln(Vector2(p.x - 18.0 * s, y), Vector2(p.x - 34.0 * s - sin(clock * 20.0 + k) * 4.0, y), al(Color(1, 1, 1), 0.7), 2.2)
	elif buffs.get("stasis", 0) > 0:
		var q3 = p + Vector2(0, -96.0 * s)
		c.draw_arc(q3, 7.0, 0, TAU, 12, al(Color("e8e6ff"), 0.9), 2.4, true)
		ln(q3, q3 + Vector2(0, -5), al(Color("e8e6ff"), 0.9), 2.0)
		ln(q3, q3 + Vector2(3.5, 1), al(Color("e8e6ff"), 0.9), 2.0)
		c.draw_rect(Rect2(p.x - 18.0 * s, p.y - 84.0 * s, 36.0 * s, 86.0 * s), al(Color("c9c6ee"), 0.22))

# =============================================================================================
# campaign effects (stages 7+): boss strikes, foe abilities
# =============================================================================================
func proj_thorn(s, t, a, bb):
	var h = minf(50.0, a.distance_to(bb) * 0.22)
	var p = arc_pos(a, bb, t, h)
	star(p, 7.0, 3.4, 7, t * 9.0, Color("6f8f45"))
	c.draw_circle(p, 2.8, Color("3f5230"))
	if not low:
		_tail(a, bb, t, h, 3, 0.05, Color("9bbf6b"), 3.0)

func proj_rime(s, t, a, bb):
	var p = a.lerp(bb, t)
	var d = (bb - a).normalized() if bb != a else Vector2.RIGHT
	var n = Vector2(-d.y, d.x)
	c.draw_colored_polygon(PackedVector2Array([p + d * 14.0, p + n * 5.0, p - d * 12.0, p - n * 5.0]), ICE)
	ln(p - d * 10.0, p + d * 10.0, CREAM, 1.6)
	if not low:
		c.draw_circle(p, 12.0, al(ICE, 0.22))

func fx_thorns(e, t, p):
	## Roots erupt across the marked ground: a row of thorn spikes that spring up and sink back.
	var w = e.get("w", 190.0)
	var g = Vector2(p.x, GROUND - 2.0)
	var k = ease_out(minf(1.0, t * 4.0)) * (1.0 - clampf((t - 0.55) / 0.45, 0.0, 1.0))
	for i in 11:
		var xo = (i / 10.0 - 0.5) * w * 0.92
		var h = (44.0 + rnd(i + e.x * 0.01) * 52.0) * k
		var lean = (rnd(i * 3.0) - 0.5) * 16.0
		c.draw_colored_polygon(PackedVector2Array([g + Vector2(xo - 8.0, 0), g + Vector2(xo + lean, -h), g + Vector2(xo + 8.0, 0)]), Color("5a7a3a"))
		ln(g + Vector2(xo, 0), g + Vector2(xo + lean, -h), INK, 2.0)
	flat_ring(g + Vector2(0, 2), w * 0.5 * ease_out(t * 1.6), 10.0, al(Color("6fa043"), 1.0 - t), 4.0, 24)
	if not low:
		for i in 6:
			c.draw_circle(g + Vector2((i - 2.5) * w * 0.16, -10.0 - 30.0 * t * (1.0 + rnd(i))), 5.0 + 6.0 * t, al(Color(0.82, 0.76, 0.66), 0.5 * (1.0 - t)))

func fx_flame(e, t, p):
	## A fire lane: columns of flame sweep the whole marked road.
	var w = e.get("w", 190.0)
	var g = Vector2(p.x, GROUND - 2.0)
	var n = maxi(3, int(w / 46.0))
	var k = sin(clampf(t * 1.25, 0.0, 1.0) * PI)
	c.draw_rect(Rect2(p.x - w * 0.5, GROUND - 60.0 * k, w, 60.0 * k), al(Color(1.0, 0.45, 0.15), 0.18 * (1.0 - t)))
	for i in n:
		var xo = (i / float(n - 1) - 0.5) * w
		var h = (70.0 + rnd(i * 1.3 + e.x * 0.01) * 70.0) * k
		var wob = 0.0 if low else sin(clock * 16.0 + i) * 5.0
		c.draw_colored_polygon(PackedVector2Array([g + Vector2(xo - 17.0, 0), g + Vector2(xo - 10.0 + wob, -h * 0.55), g + Vector2(xo + wob * 1.3, -h), g + Vector2(xo + 10.0 + wob, -h * 0.5), g + Vector2(xo + 17.0, 0)]), RUST)
		c.draw_colored_polygon(PackedVector2Array([g + Vector2(xo - 9.0, 0), g + Vector2(xo + wob, -h * 0.72), g + Vector2(xo + 9.0, 0)]), EMBER)
	if not low:
		for i in 10:
			var u = fposmod(t * 1.6 + i * 0.11, 1.0)
			c.draw_circle(g + Vector2((rnd(i + 4.0) - 0.5) * w, -30.0 - u * 140.0), 3.0 * (1.0 - u) + 0.8, al(EMBER, 0.9 * (1.0 - t)))

func fx_frost(e, t, p):
	## Frost nova / frost lane: an expanding ring of ice shards.
	var w = e.get("w", 300.0)
	var g = Vector2(p.x, GROUND - 2.0)
	var k = ease_out(minf(1.0, t * 3.0))
	flat_ring(g + Vector2(0, 2), w * 0.5 * k, 16.0 * k, al(Color("9fd3e6"), 1.0 - t), 5.0, 36)
	flat_disc(g + Vector2(0, 2), w * 0.5 * k, 16.0 * k, al(Color("cfeaf4"), 0.25 * (1.0 - t)), 36)
	for i in 14:
		var xo = (i / 13.0 - 0.5) * w * 0.95 * k
		var h = (34.0 + rnd(i + 2.0) * 50.0) * k * (1.0 - clampf((t - 0.6) / 0.4, 0.0, 1.0))
		c.draw_colored_polygon(PackedVector2Array([g + Vector2(xo - 7.0, 0), g + Vector2(xo, -h), g + Vector2(xo + 7.0, 0)]), al(Color("bfe3f0"), 0.95))
		ln(g + Vector2(xo, 0), g + Vector2(xo, -h), al(CREAM, 0.9), 1.4)

func fx_blink(e, t, p):
	## The Regent vanishes in a violet streak.
	var k = 1.0 - t
	c.draw_rect(Rect2(p.x - 14.0 * k, 300.0, 28.0 * k, 200.0), al(VIOLET, 0.55 * k))
	flat_ring(Vector2(p.x, GROUND), 70.0 * ease_out(t), 12.0 * ease_out(t), al(Color("cdbdf7"), k), 3.0, 24)
	if not low:
		for i in 8:
			c.draw_circle(Vector2(p.x + (rnd(i) - 0.5) * 60.0, GROUND - 20.0 - 150.0 * t * (0.4 + rnd(i + 3.0))), 3.0 * k + 0.8, al(Color("cdbdf7"), k))

func fx_breach(e, t, p):
	## The Inkmaw erupts: a column of ink and a ring of spray.
	var w = e.get("w", 250.0)
	var g = Vector2(p.x, GROUND - 2.0)
	var k = ease_out(minf(1.0, t * 3.0))
	flat_ring(g + Vector2(0, 2), w * 0.5 * k, 14.0 * k, al(Color("4a64c0"), 1.0 - t), 5.0, 32)
	flat_disc(g + Vector2(0, 2), w * 0.5 * k, 14.0 * k, al(Color("2b3358"), 0.35 * (1.0 - t)), 32)
	for i in 12:
		var a = -PI * (0.1 + 0.8 * i / 11.0)
		var r = (50.0 + rnd(i + 1.0) * 90.0) * k
		var q = g + Vector2(cos(a) * r * 1.3, sin(a) * r + 90.0 * t * t)
		c.draw_circle(q, (9.0 + rnd(i) * 9.0) * (1.0 - t * 0.6), al(Color("2b3358"), 0.9 * (1.0 - t)))

func fx_horn(e, t, p):
	## War horn: sound-rings travel out across the field.
	for i in 4:
		var u = clampf(t * 1.4 - i * 0.12, 0.0, 1.0)
		if u <= 0.0:
			continue
		c.draw_arc(p + Vector2(-20.0, 0.0), 40.0 + u * 700.0, PI - 0.55, PI + 0.55, 12, al(RUST, 0.85 * (1.0 - u)), 5.0, true)
	if not low:
		flat_ring(Vector2(p.x, GROUND), 120.0 * ease_out(t), 14.0, al(RUST, 1.0 - t), 3.0, 24)

func fx_frostbind(e, t, p):
	## A Rimecaller's freeze closes around its target.
	var k = ease_out(minf(1.0, t * 5.0))
	var a = 0.85 * (1.0 - clampf((t - 0.7) / 0.3, 0.0, 1.0))
	c.draw_rect(Rect2(p.x - 20.0 * k, p.y - 52.0 * k, 40.0 * k, 96.0 * k), al(Color("cfeaf4"), 0.35 * a))
	c.draw_rect(Rect2(p.x - 20.0 * k, p.y - 52.0 * k, 40.0 * k, 96.0 * k), al(Color("7fb4cc"), a), false, 3.0)
	for i in 5:
		var xo = (i - 2.0) * 9.0
		c.draw_colored_polygon(PackedVector2Array([Vector2(p.x + xo - 4.0, p.y + 44.0), Vector2(p.x + xo, p.y + 44.0 - 22.0 * k - rnd(i) * 10.0), Vector2(p.x + xo + 4.0, p.y + 44.0)]), al(Color("e8f6fb"), a))

func fx_kaboom(e, t, p):
	## Cinderling / saboteur burst.
	boom_at(p + Vector2(0, 14), t, 1.5)
	flat_ring(Vector2(p.x, GROUND), 105.0 * ease_out(t), 14.0 * ease_out(t), al(EMBER, 1.0 - t), 3.0, 24)

func fx_spawn(e, t, p):
	## A structure or boss feeds a unit onto the field.
	flat_ring(Vector2(p.x, GROUND - 2.0), 34.0 * ease_out(t) + 6.0, 7.0, al(VIOLET, 1.0 - t), 3.0, 20)
	if not low:
		for i in 5:
			c.draw_circle(Vector2(p.x + (i - 2.0) * 8.0, GROUND - 10.0 - 36.0 * ease_out(t) * (0.5 + rnd(i))), 2.4 * (1.0 - t) + 0.8, al(Color("cdbdf7"), 1.0 - t))

# =============================================================================================
# hero kit effects (hero_kit.gd): fx_hk_* are shared by lane battles and the Ink Trial. Cosmetic, read-only.
# Standing kit objects (banner, fire wall, snare, sunlit zone) are drawn by draw_kit_zones(); marks on units by draw_kit_marks().
# =============================================================================================
func fx_hk_finish(e, t, p):
	## ASH Finisher: a ground shockwave, crescents flung outward and dust.
	var g = Vector2(p.x, GROUND - 6.0)
	var r = e.get("r", 100.0)
	var u = ease_out(t)
	flat_ring(g, r * 1.5 * u + 10.0, 16.0 * u + 4.0, al(Color(1.0, 0.82, 0.55), 1.0 - t), 5.0, 28)
	for side in [-1.0, 1.0]:
		for i in 3:
			var q = g + Vector2(side * (30.0 + i * 34.0) * (0.4 + u), -8.0 - i * 6.0 * u)
			var a0 = -1.1 if side > 0.0 else PI - 1.1
			var a1 = 1.1 if side > 0.0 else PI + 1.1
			c.draw_arc(q, 20.0 - i * 4.0, a0, a1, 8, al(INK, 0.5 * (1.0 - t)), 8.0, true)
			c.draw_arc(q, 20.0 - i * 4.0, a0, a1, 8, al(Color(1.0, 0.95, 0.85), 1.0 - t), 4.0, true)
	if not low:
		for i in 6:
			c.draw_circle(g + Vector2((i - 2.5) * 30.0 * (0.5 + u), -10.0 - 22.0 * u * (0.5 + rnd(i))), 6.0 + 6.0 * u, al(Color(0.82, 0.76, 0.66), 0.5 * (1.0 - t)))

func fx_hk_banner(e, t, p):
	## ASH War banner: a pole slams into the ground and unfurls; a ring marks the reach.
	var r = e.get("r", 240.0)
	var g = Vector2(p.x, GROUND - 4.0)
	var u = ease_out(minf(1.0, t * 2.2))
	flat_ring(g, r * ease_out(t * 1.3), 18.0 * ease_out(t * 1.3), al(Color(0.85, 0.3, 0.2), 1.0 - t), 5.0, 32)
	var top = g + Vector2(0, -150.0 * u)
	ln(g, top, INK, 6.0)
	ln(g, top, Color("8a6a3a"), 3.0)
	var w = 56.0 * u
	var fl = sin(rt * 9.0) * 5.0
	c.draw_colored_polygon(PackedVector2Array([top + Vector2(2, 2), top + Vector2(w, 8.0 + fl), top + Vector2(w * 0.8, 24.0), top + Vector2(w, 40.0 - fl), top + Vector2(2, 38.0)]), Color("c4492f"))
	ln(top + Vector2(2, 2), top + Vector2(2, 38.0), INK, 3.0)
	star(top + Vector2(w * 0.38, 20.0), 8.0, 3.2, 4, 0.0, GOLD)

func fx_hk_rise(e, t, p):
	## ASH Unbroken / FLINT Last bastion: a column of light and a ring of feathers.
	var col = e.color
	var f = 1.0 - t
	c.draw_rect(Rect2(p.x - 26.0 * f, p.y - 150.0, 52.0 * f, 190.0), al(Color(1.0, 0.95, 0.7), 0.35 * f))
	c.draw_rect(Rect2(p.x - 9.0, p.y - 160.0 * ease_out(t * 2.0), 18.0, 200.0), al(col, 0.7 * f))
	flat_ring(Vector2(p.x, GROUND - 4.0), 20.0 + 100.0 * ease_out(t), 14.0 * ease_out(t) + 3.0, al(col, f), 5.0, 24)
	if not low:
		for i in 7:
			var q = Vector2(p.x + (rnd(i + 1.0) - 0.5) * 90.0, p.y + 30.0 - 160.0 * ease_out(t) * (0.5 + rnd(i)))
			c.draw_colored_polygon(PackedVector2Array([q, q + Vector2(4, 4), q + Vector2(-1, 12)]), al(Color(1, 1, 1), f))

func fx_hk_mark(e, t, p):
	## WREN Hunter's mark: a reticle snaps shut on the prey.
	var f = 1.0 - t
	var r = 40.0 - 24.0 * ease_out(minf(1.0, t * 2.5))
	c.draw_arc(p, r, 0, TAU, 20, al(GOLD, f), 3.5, true)
	c.draw_arc(p, r + 6.0, 0, TAU, 20, al(INK, 0.35 * f), 2.0, true)
	for i in 4:
		var a = i * PI * 0.5 + 0.8 * t
		ln(p + Vector2.from_angle(a) * (r - 4.0), p + Vector2.from_angle(a) * (r + 12.0), al(GOLD, f), 3.0)

func fx_hk_trap(e, t, p):
	## WREN Snare trap: set (spikes unfold) or sprung (jaws snap shut with a ring of dust).
	var g = Vector2(p.x, GROUND - 6.0)
	var f = 1.0 - t
	if e.get("set", false):
		var u = ease_out(minf(1.0, t * 2.0))
		for i in 5:
			var xo = (i - 2.0) * 11.0
			c.draw_colored_polygon(PackedVector2Array([g + Vector2(xo - 5.0, 0), g + Vector2(xo, -16.0 * u), g + Vector2(xo + 5.0, 0)]), INK)
		flat_ring(g, 62.0 * u, 9.0, al(GOLD, f), 3.0, 18)
		return
	var jaw = 1.0 - ease_out(minf(1.0, t * 5.0))
	for side in [-1.0, 1.0]:
		for i in 4:
			var xo = side * (4.0 + i * 11.0) * (0.5 + 0.5 * jaw)
			c.draw_colored_polygon(PackedVector2Array([g + Vector2(xo - 4.0, 0), g + Vector2(xo + side * 2.0, -34.0 - i * 4.0), g + Vector2(xo + 5.0, 0)]), al(INK, f))
	flat_ring(g, 20.0 + 70.0 * ease_out(t), 9.0 + 6.0 * t, al(GOLD, f), 4.0, 22)
	star(g + Vector2(0, -30.0), 16.0 * f + 4.0, 5.0, 6, t * 3.0, al(CREAM, f))

func fx_hk_leap(e, t, p):
	## WREN Parting shot: a streak where she sprang from and an arrow line to the prey.
	var f = 1.0 - t
	var x0 = e.get("from_x", e.x) - cam
	var x1 = e.get("to_x", e.x) - cam
	ln(Vector2(x0, p.y + 10.0), Vector2(p.x, p.y + 10.0), al(Color("a5cf74"), 0.6 * f), 12.0)
	ln(Vector2(x0, p.y + 10.0), Vector2(p.x, p.y + 10.0), al(CREAM, f), 4.0)
	var tip = Vector2(lerpf(p.x, x1, ease_out(minf(1.0, t * 2.4))), p.y - 4.0)
	var d = signf(x1 - p.x) if x1 != p.x else 1.0
	ln(tip - Vector2(d * 30.0, 0), tip, al(INK, f), 4.0)
	ln(tip - Vector2(d * 29.0, 0), tip, al(Color("fff3b8"), f), 2.0)
	flat_ring(Vector2(x0, GROUND - 4.0), 40.0 * ease_out(t), 8.0, al(Color("a5cf74"), f), 3.0, 16)

func fx_hk_wall(e, t, p):
	## EMBER Cinder wall: fire erupts along the line (the standing wall is drawn by draw_kit_zones).
	var w = e.get("w", 140.0)
	var g = Vector2(p.x, GROUND - 2.0)
	var k = ease_out(minf(1.0, t * 3.0)) * (1.0 - clampf((t - 0.7) / 0.3, 0.0, 1.0))
	for i in 7:
		var xo = (i / 6.0 - 0.5) * w
		var h = (60.0 + rnd(i + e.x * 0.01) * 60.0) * k
		c.draw_colored_polygon(PackedVector2Array([g + Vector2(xo - 14.0, 0), g + Vector2(xo - 6.0, -h * 0.55), g + Vector2(xo, -h), g + Vector2(xo + 7.0, -h * 0.5), g + Vector2(xo + 14.0, 0)]), RUST)
		c.draw_colored_polygon(PackedVector2Array([g + Vector2(xo - 7.0, 0), g + Vector2(xo, -h * 0.72), g + Vector2(xo + 7.0, 0)]), EMBER)
	flat_ring(g, w * 0.5 * ease_out(t * 1.4), 10.0, al(EMBER, 1.0 - t), 3.0, 20)

func fx_hk_toss(e, t, p):
	## FLINT Shield toss: the shield spins out through the line and comes back.
	var x0 = e.get("from_x", e.x) - cam
	var x1 = e.get("to_x", e.x + 500.0) - cam
	var out = clampf(t * 2.0, 0.0, 1.0)
	var back = clampf(t * 2.0 - 1.0, 0.0, 1.0)
	var u = ease_out(out) if t < 0.5 else 1.0 - ease_out(back)
	var q = Vector2(lerpf(x0, x1, u), p.y)
	var f = 1.0 - clampf((t - 0.85) / 0.15, 0.0, 1.0)
	for i in 4:
		var k = clampf(u - i * 0.06, 0.0, 1.0)
		c.draw_circle(Vector2(lerpf(x0, x1, k), p.y), 14.0 - i * 3.0, al(Color("8fa3b2"), 0.35 * f))
	var sq = absf(cos(rt * 22.0))
	var pts = PackedVector2Array([q + Vector2(-17.0 * sq, -22.0), q + Vector2(17.0 * sq, -22.0), q + Vector2(17.0 * sq, 6.0), q + Vector2(0, 24.0), q + Vector2(-17.0 * sq, 6.0)])
	c.draw_colored_polygon(pts, al(INK, f))
	var inner = PackedVector2Array([q + Vector2(-13.0 * sq, -18.0), q + Vector2(13.0 * sq, -18.0), q + Vector2(13.0 * sq, 4.0), q + Vector2(0, 19.0), q + Vector2(-13.0 * sq, 4.0)])
	c.draw_colored_polygon(inner, al(Color("5a8fb8"), f))
	if sq > 0.4:
		star(q + Vector2(0, -2.0), 7.0 * sq, 2.8 * sq, 5, 0.0, al(GOLD, f))
	flat_ring(Vector2(x1, GROUND - 4.0), 36.0 * out, 8.0, al(Color("8fa3b2"), (1.0 - out) * f), 3.0, 16)

func fx_hk_smoke(e, t, p):
	## NYX Vanish: a puff of violet smoke the hero steps out of.
	var f = 1.0 - t
	for i in 9:
		var a = rnd(i + 2.0) * TAU
		var d = (14.0 + rnd(i * 3.0) * 36.0) * ease_out(t)
		c.draw_circle(Vector2(p.x + cos(a) * d, p.y + 14.0 + sin(a) * d * 0.7 - 20.0 * t), 12.0 + 12.0 * t, al(Color(0.36, 0.3, 0.52), 0.5 * f))
	flat_ring(Vector2(p.x, GROUND - 4.0), 60.0 * ease_out(t), 11.0, al(Color("c8b8ff"), f), 3.0, 20)
	for i in 3:
		ln(p + Vector2(-16.0 + i * 16.0, 10.0), p + Vector2(-16.0 + i * 16.0, 10.0 - 40.0 * ease_out(t)), al(Color("cdbdf7"), f), 2.0)

func fx_hk_flare(e, t, p):
	## SOL Flare: a flash that blanches everything within reach.
	var r = e.get("r", 340.0)
	var f = 1.0 - t
	c.draw_circle(p, 30.0 + 60.0 * ease_out(t * 1.6), al(Color(1.0, 1.0, 0.9), 0.8 * f))
	flat_ring(Vector2(p.x, GROUND - 4.0), r * ease_out(t * 1.5), 34.0 * ease_out(t), al(Color(1.0, 0.9, 0.5), f), 6.0, 32)
	for i in 12:
		var a = i * TAU / 12.0 + 0.3
		ln(p + Vector2.from_angle(a) * (30.0 + 40.0 * t), p + Vector2.from_angle(a) * (60.0 + r * 0.7 * ease_out(t)), al(Color(1.0, 0.96, 0.7), 0.7 * f), 3.0)
	if not low:
		for i in 5:
			star(p + Vector2((rnd(i) - 0.5) * r * 1.2 * ease_out(t), -20.0 - rnd(i + 4.0) * 60.0), 7.0, 2.8, 4, t * 4.0, al(GOLD, f))

func fx_hk_wing(e, t, p):
	## SOL Feather aegis: wings fold into a feather shield around the ward.
	var f = 1.0 - clampf((t - 0.5) / 0.5, 0.0, 1.0)
	var k = ease_out(minf(1.0, t * 2.0))
	for side in [-1.0, 1.0]:
		for i in 4:
			var q0 = p + Vector2(side * 10.0, 0)
			var q1 = q0 + Vector2(side * (46.0 - i * 5.0) * k, -30.0 * k * (1.0 - i * 0.2) - i * 6.0 * k)
			ln(q0, q1, al(INK, 0.4 * f), 7.0)
			ln(q0, q1, al(Color("fff3b8"), f), 4.0)
	c.draw_arc(p, 34.0 * k, 0, TAU, 20, al(Color("fff3b8"), 0.8 * f), 3.0, true)
	if not low:
		for i in 6:
			var q = p + Vector2((rnd(i) - 0.5) * 80.0, 20.0 - 60.0 * ease_out(t) * (0.4 + rnd(i + 3.0)))
			c.draw_colored_polygon(PackedVector2Array([q, q + Vector2(3, 4), q + Vector2(-1, 11)]), al(Color(1, 1, 1), f))

func fx_hk_flicker(e, t, p):
	## NYX Phantom: the blow passes through a violet afterimage.
	var f = 1.0 - t
	for k in 2:
		var xo = (k - 0.5) * 20.0 * ease_out(t)
		c.draw_rect(Rect2(p.x - 9.0 + xo, p.y - 30.0, 18.0, 62.0), al(VIOLET, 0.4 * f))
		c.draw_circle(Vector2(p.x + xo, p.y - 40.0), 10.0, al(VIOLET, 0.4 * f))
	flat_ring(Vector2(p.x, GROUND - 4.0), 24.0 + 22.0 * t, 6.0, al(Color("c8b8ff"), f), 2.0, 14)

## ---- standing kit objects ----------------------------------------------------------------------------------------------
func draw_kit_zones(zones: Array):
	for z in zones:
		var x = z.x - cam
		if x < -400.0 or x > 1700.0: continue
		var ttl = float(z.ttl)
		var fade = clampf(ttl / 1.0, 0.0, 1.0) * clampf((float(z.max) - ttl) / 0.25, 0.0, 1.0)
		var g = Vector2(x, GROUND - 2.0)
		match z.kind:
			"banner", "standard":
				var pulse = 0.5 + 0.5 * sin(clock * 3.0)
				flat_disc(g, z.r, z.r * 0.1, al(Color(0.85, 0.3, 0.2), (0.06 + 0.04 * pulse) * fade), 28)
				flat_ring(g, z.r, z.r * 0.1, al(Color(0.85, 0.3, 0.2), (0.55 + 0.2 * pulse) * fade), 3.0, 32)
				var top = g + Vector2(0, -118.0)
				ln(g, top, al(INK, fade), 6.0)
				ln(g, top, al(Color("8a6a3a"), fade), 3.0)
				var fl = sin(clock * 6.0) * 4.0
				c.draw_colored_polygon(PackedVector2Array([top + Vector2(2, 2), top + Vector2(46, 7.0 + fl), top + Vector2(37, 20.0), top + Vector2(46, 33.0 - fl), top + Vector2(2, 32.0)]), al(Color("c4492f"), fade))
				star(top + Vector2(18, 17.0), 6.5, 2.6, 4, 0.0, al(GOLD, fade))
			"wall":
				var w = float(z.r) * 2.0
				var n = maxi(3, int(w / 24.0))
				c.draw_rect(Rect2(x - w * 0.5, GROUND - 40.0, w, 40.0), al(Color(1.0, 0.45, 0.15), 0.14 * fade))
				for i in n:
					var xo = (i / float(n - 1) - 0.5) * w
					var h = (42.0 + rnd(i * 1.7 + z.x * 0.01) * 38.0 + (0.0 if low else sin(clock * 11.0 + i * 1.3) * 7.0)) * fade
					c.draw_colored_polygon(PackedVector2Array([g + Vector2(xo - 11.0, 0), g + Vector2(xo - 5.0, -h * 0.55), g + Vector2(xo + sin(clock * 9.0 + i) * 3.0, -h), g + Vector2(xo + 6.0, -h * 0.5), g + Vector2(xo + 11.0, 0)]), RUST)
					c.draw_colored_polygon(PackedVector2Array([g + Vector2(xo - 5.0, 0), g + Vector2(xo, -h * 0.7), g + Vector2(xo + 5.0, 0)]), EMBER)
			"snare":
				var gl = 0.5 + 0.5 * sin(clock * 4.0)
				for i in 5:
					var xo = (i - 2.0) * 10.0
					c.draw_colored_polygon(PackedVector2Array([g + Vector2(xo - 4.5, 0), g + Vector2(xo, -13.0), g + Vector2(xo + 4.5, 0)]), al(INK, 0.9 * fade))
				flat_ring(g + Vector2(0, 2), z.r * 0.9, 8.0, al(GOLD, (0.4 + 0.3 * gl) * fade), 2.0, 18)
			"sun":
				var pr = 0.5 + 0.5 * sin(clock * 3.5)
				flat_disc(g, z.r, z.r * 0.12, al(Color(1.0, 0.9, 0.5), (0.12 + 0.05 * pr) * fade), 28)
				flat_ring(g, z.r, z.r * 0.12, al(Color(1.0, 0.85, 0.4), (0.7 + 0.2 * pr) * fade), 4.0, 32)
				if not low:
					for i in 7:
						var u = fposmod(clock * 0.6 + rnd(i), 1.0)
						var q = Vector2(x + (rnd(i + 5.0) - 0.5) * z.r * 1.6, GROUND - 6.0 - u * 90.0)
						c.draw_circle(q, 2.4 * (1.0 - u) + 0.8, al(Color(1.0, 0.95, 0.65), 0.9 * (1.0 - u) * fade))

## ---- marks on units (both modes) ---------------------------------------------------------------------------------------
func draw_kit_marks(u: Dictionary, x: float, s: float):
	var mid = Vector2(x, u.y - 46.0 * s)
	if u.team == 1:
		var m = u.get("mark", 0.0)
		if m > 0.0:
			var f = clampf(m / 1.0, 0.0, 1.0)
			var r = 24.0 * s + 4.0 * sin(clock * 6.0)
			c.draw_arc(mid, r, 0, TAU, 18, al(GOLD, 0.9 * f), 3.0, true)
			for i in 4:
				var a = i * PI * 0.5 + clock * 0.8
				ln(mid + Vector2.from_angle(a) * (r - 3.0), mid + Vector2.from_angle(a) * (r + 7.0), al(GOLD, f), 2.6)
		if u.get("shadowed", 0.0) > 0.0:
			var q = Vector2(x, u.y - 96.0 * s)
			ln(q + Vector2(-6, -6), q + Vector2(6, 6), al(VIOLET, 0.95), 3.0)
			ln(q + Vector2(6, -6), q + Vector2(-6, 6), al(VIOLET, 0.95), 3.0)
		if b != null and b.mode != "Hero" and u.get("burn", 0.0) > 0.0 and not low:
			for i in 3:
				var fx = x + (i - 1.0) * 10.0 * s
				var h = (13.0 + 6.0 * sin(clock * 11.0 + i * 2.0)) * s
				var by = u.y - (24.0 + (i % 2) * 14.0) * s
				c.draw_colored_polygon(PackedVector2Array([Vector2(fx - 5.0, by), Vector2(fx + sin(clock * 8.0 + i) * 2.0, by - h), Vector2(fx + 5.0, by)]), RUST)
				c.draw_colored_polygon(PackedVector2Array([Vector2(fx - 2.5, by), Vector2(fx, by - h * 0.6), Vector2(fx + 2.5, by)]), Color("ffd36b"))
		return
	if b != null and b.mode == "Hero":
		return  # the hero's own marks (feather shield) are drawn by art_hero.gd
	var w = u.get("ward", 0.0)
	if w > 0.0:
		var pr = 0.6 + 0.4 * sin(clock * 5.0 + u.id)
		c.draw_circle(mid, 30.0 * s, al(Color("fff3b8"), 0.12))
		c.draw_arc(mid, 30.0 * s, 0, TAU, 20, al(Color("e8d28a"), 0.7 * pr), 2.6, true)
		c.draw_arc(mid, 30.0 * s, -0.9, 0.1, 8, al(Color(1, 1, 1), 0.8), 2.6, true)
	if u.get("bnr", 0.0) > 0.0 and not low:
		for k in 2:
			var yy = u.y - 8.0 - fposmod(clock * 30.0 + k * 14.0, 28.0)
			ln(Vector2(x - 6.0, yy), Vector2(x, yy - 6.0), al(Color(0.85, 0.3, 0.2), 0.8), 2.4)
			ln(Vector2(x + 6.0, yy), Vector2(x, yy - 6.0), al(Color(0.85, 0.3, 0.2), 0.8), 2.4)
	if u.get("aura", 0.0) > 0.0 and not low:
		flat_ring(Vector2(x, u.y + 2.0), 22.0 * s, 5.0, al(Color("8fa3b2"), 0.7), 2.0, 14)
	if u.hero and u.get("hidden", false) and not low:
		for i in 4:
			var q = Vector2(x + sin(clock * 3.0 + i * 1.6) * 18.0, u.y - 20.0 - fposmod(clock * 24.0 + i * 20.0, 70.0))
			c.draw_circle(q, 4.0, al(Color(0.5, 0.45, 0.7), 0.5))
