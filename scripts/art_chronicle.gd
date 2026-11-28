extends RefCounted
## Chronicle illustrations for things that are not figures: the hazards. Drawn as animated cut-paper vignettes in the same
## style as the rest of the art, through the ArtCanvas proxy `c`. art.gd calls sketch() for a portraits entry that has "hazard".
## sketch(kind, pos, s): `pos` is the middle of the vignette's ground line, `s` scales it (1.0 = about 200 x 150 px).
const INK = Color("272d2b")
const PAPER = Color("f1ebdc")
const RUST = Color("d76540")
const EMBER = Color("ff9a4d")
const ICE = Color("9fd3e6")
const THORN = Color("6f8f45")
const THORN_D = Color("3f5230")
const SAND = Color("c9b98c")
const INKB = Color("2b3358")

var c
var clock = 0.0

func al(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, clampf(a, 0.0, 1.0))

func ln(a: Vector2, b: Vector2, col: Color, w: float = 3.0):
	c.draw_line(a, b, col, w, true)

func pf(pts, col: Color):
	c.draw_colored_polygon(PackedVector2Array(pts), col)

func ground(p: Vector2, s: float, w: float = 110.0):
	w = minf(w, 140.0 / s)  # the vignette never grows wider than its 300 px portrait box
	ln(p + Vector2(-w, 0) * s, p + Vector2(w, 0) * s, INK, 3.0)
	for i in 7:
		var x = (-w + 14.0 + i * (2.0 * w - 28.0) / 6.0) * s
		ln(p + Vector2(x, 6.0 * s), p + Vector2(x + 10.0 * s, 6.0 * s), al(INK, 0.35), 2.0)

func sketch(kind: String, p: Vector2, s: float):
	match kind:
		"briar": briar(p, s)
		"vent": vent(p, s)
		"blizzard": blizzard(p, s)
		"tide": tide(p, s)
		"raid": raid(p, s)
		"marked": marked(p, s)
		"redzone": redzone(p, s)

func briar(p: Vector2, s: float):
	ground(p, s)
	c.draw_rect(Rect2(p.x - 96.0 * s, p.y - 12.0 * s, 192.0 * s, 12.0 * s), al(THORN_D, 0.55))
	for i in 13:
		var k = float(i) / 12.0
		var x = (-90.0 + k * 180.0) * s
		var h = (34.0 + fposmod(sin(i * 5.1) * 99.0, 1.0) * 34.0) * (1.0 - absf(k - 0.5) * 0.7) * s
		var sway = sin(clock * 1.4 + i) * 3.0 * s
		ln(p + Vector2(x, 0), p + Vector2(x + 9.0 * s + sway, -h), THORN_D, 4.0 * s)
		ln(p + Vector2(x + 10.0 * s, 0), p + Vector2(x + 2.0 * s + sway, -h * 0.75), THORN, 3.0 * s)
		ln(p + Vector2(x + 4.0 * s, -h * 0.45), p + Vector2(x + 18.0 * s, -h * 0.62), THORN_D, 2.5 * s)
		var tip = p + Vector2(x + 9.0 * s + sway, -h)
		pf([tip + Vector2(-4, 5) * s, tip + Vector2(0, -9) * s, tip + Vector2(4, 5) * s], SAND)

func vent(p: Vector2, s: float):
	ground(p, s)
	var cyc = fposmod(clock, 4.0)       # 0-1.6 dormant, 1.6-2.6 warning glow, 2.6-4 burning
	var warn = clampf((cyc - 1.6) / 1.0, 0.0, 1.0) * (1.0 if cyc < 2.6 else 0.0)
	var burn = clampf((cyc - 2.6) / 0.3, 0.0, 1.0) * (1.0 - clampf((cyc - 3.7) / 0.3, 0.0, 1.0)) if cyc >= 2.6 else 0.0
	c.draw_rect(Rect2(p.x - 50.0 * s, p.y - 7.0 * s, 100.0 * s, 10.0 * s), INK)
	for i in 6:
		var x = -42.0 + i * 17.0
		ln(p + Vector2(x, -6.0) * s, p + Vector2(x, 2.0) * s, al(EMBER if warn > 0.0 or burn > 0.0 else Color("55504a"), 0.5 + 0.5 * maxf(warn, burn)), 3.0 * s)
	if warn > 0.0:
		c.draw_rect(Rect2(p.x - 48.0 * s, p.y - 9.0 * s, 96.0 * s, 4.0 * s), al(EMBER, 0.4 + 0.5 * warn))
	if burn > 0.0:
		for i in 7:
			var x2 = (-44.0 + i * 14.5) * s
			var h = (70.0 + sin(clock * 11.0 + i * 2.0) * 22.0) * burn * s
			pf([p + Vector2(x2 - 8.0 * s, -8.0 * s), p + Vector2(x2 + sin(clock * 9.0 + i) * 6.0 * s, -8.0 * s - h), p + Vector2(x2 + 8.0 * s, -8.0 * s)], al(EMBER, 0.9))
			pf([p + Vector2(x2 - 4.0 * s, -8.0 * s), p + Vector2(x2, -8.0 * s - h * 0.6), p + Vector2(x2 + 4.0 * s, -8.0 * s)], al(Color("ffe29a"), 0.95))

func blizzard(p: Vector2, s: float):
	ground(p, s)
	c.draw_rect(Rect2(p.x - 100.0 * s, p.y - 130.0 * s, 200.0 * s, 130.0 * s), al(Color("dff0f6"), 0.55))
	for i in 34:
		var sp = 90.0 + (i % 5) * 28.0
		var x = fposmod(i * 61.0 - clock * sp, 200.0) - 100.0
		var y = fposmod(i * 37.0 + clock * sp * 0.6, 130.0) - 130.0
		ln(p + Vector2(x, y) * s, p + Vector2(x - 14.0, y + 8.0) * s, al(Color(1, 1, 1), 0.95), 2.5 * s)
	for i in 3:
		var fx = p + Vector2(-60.0 + i * 60.0, -78.0 - (i % 2) * 18.0) * s
		for a in 3:
			var ang = a * PI / 3.0 + clock * 0.4
			ln(fx - Vector2(cos(ang), sin(ang)) * 15.0 * s, fx + Vector2(cos(ang), sin(ang)) * 15.0 * s, ICE, 2.5 * s)

func tide(p: Vector2, s: float):
	ground(p, s)
	for row in 3:
		var y = -22.0 - row * 22.0
		var pts: Array = []
		for i in 21:
			var x = -100.0 + i * 10.0
			pts.append(p + Vector2(x, y + sin(x * 0.07 + clock * (2.0 + row * 0.5) * (1.0 if row % 2 == 0 else -1.0)) * 6.0) * s)
		c.draw_polyline(pts, al(INKB, 0.9 - row * 0.2), 3.5 * s, true)
	var dir = 1.0 if fposmod(clock, 6.0) < 3.0 else -1.0
	for i in 2:
		var ax = p + Vector2(-30.0 + i * 70.0 + dir * 14.0 * sin(clock * 3.0), -88.0) * s
		ln(ax - Vector2(18, 0) * s * dir, ax + Vector2(18, 0) * s * dir, RUST, 4.0 * s)
		pf([ax + Vector2(18, 0) * s * dir, ax + Vector2(8, -8) * s * dir, ax + Vector2(8, 8) * s * dir], RUST)

func raid(p: Vector2, s: float):
	ground(p, s)
	var x = fposmod(clock * 90.0, 240.0) - 120.0
	var q = p + Vector2(x, 0)
	for i in 3:
		ln(q + Vector2(-20.0 - i * 16.0, -10.0 - i * 6.0) * s, q + Vector2(-36.0 - i * 16.0, -10.0 - i * 6.0) * s, al(INK, 0.3), 3.0 * s)
	pf([q + Vector2(-16, -2) * s, q + Vector2(-18, -34) * s, q + Vector2(18, -34) * s, q + Vector2(16, -2) * s], Color("8a5a36"))
	ln(q + Vector2(-17, -12) * s, q + Vector2(17, -12) * s, INK, 3.0 * s)
	ln(q + Vector2(-17, -24) * s, q + Vector2(17, -24) * s, INK, 3.0 * s)
	ln(q + Vector2(0, -34) * s, q + Vector2(8, -46) * s, INK, 2.5 * s)
	c.draw_circle(q + Vector2(9, -47) * s, (4.0 + 2.0 * sin(clock * 30.0)) * s, EMBER)
	pf([p + Vector2(-8, -118) * s, p + Vector2(8, -118) * s, p + Vector2(3, -84) * s, p + Vector2(-3, -84) * s], al(RUST, 0.5 + 0.5 * sin(clock * 6.0)))
	c.draw_circle(p + Vector2(0, -74) * s, 4.0 * s, al(RUST, 0.5 + 0.5 * sin(clock * 6.0)))

func marked(p: Vector2, s: float):
	ground(p, s)
	var pulse = 0.5 + 0.5 * sin(clock * 5.0)
	var r = Rect2(p.x - 64.0 * s, p.y - 10.0 * s, 128.0 * s, 10.0 * s)
	c.draw_rect(r, al(RUST, 0.25 + 0.35 * pulse))
	c.draw_rect(r, al(RUST, 0.95), false, 3.0 * s)
	for i in 9:
		var x = (-60.0 + i * 15.0) * s
		ln(p + Vector2(x, 0), p + Vector2(x + 10.0 * s, -10.0 * s), al(RUST, 0.8), 2.0 * s)
	var fall = fposmod(clock, 2.0) / 2.0
	var fy = -150.0 + fall * fall * 140.0
	pf([p + Vector2(-28, fy - 36) * s, p + Vector2(28, fy - 36) * s, p + Vector2(34, fy) * s, p + Vector2(-34, fy) * s], al(Color("4a2f3a"), 0.9))
	ln(p + Vector2(-34, fy) * s, p + Vector2(34, fy) * s, INK, 3.0 * s)
	if fall > 0.94: c.draw_circle(p + Vector2(0, -6) * s, 40.0 * s, al(RUST, 0.5))

func redzone(p: Vector2, s: float):
	ground(p, s)
	var pulse = 0.5 + 0.5 * sin(clock * 6.0)
	c.draw_set_transform(p + Vector2(0, -6.0 * s), 0.0, Vector2(1.0, 0.28))
	c.draw_circle(Vector2.ZERO, 84.0 * s, al(RUST, 0.30 + 0.25 * pulse))
	c.draw_arc(Vector2.ZERO, 84.0 * s, 0.0, TAU, 28, al(RUST, 1.0), 3.5 * s, true)
	c.draw_arc(Vector2.ZERO, (84.0 * (1.0 - fposmod(clock, 1.6) / 1.6)) * s, 0.0, TAU, 24, al(RUST, 0.9), 2.5 * s, true)
	c.draw_set_transform(Vector2.ZERO)
	pf([p + Vector2(-9, -126) * s, p + Vector2(9, -126) * s, p + Vector2(4, -66) * s, p + Vector2(-4, -66) * s], al(RUST, 0.55 + 0.45 * pulse))
	c.draw_circle(p + Vector2(0, -52) * s, 6.0 * s, al(RUST, 0.55 + 0.45 * pulse))
