extends RefCounted
## ArtHazards - the battlefield layer for campaign mechanics (briars, ember vents, blizzards, tides, ward / chill / war
## auras, structure beams, boss telegraphs, the waystation) and the campaign-map scenery. Reads battle state only.
## Gameplay-critical cues (boss telegraph zones, vent warnings, blizzard warning frame, caster target rings, aura rings,
## the tide direction band) are drawn even when reduced effects (`low`) is on; only decorative particles are skipped.
## ADD A HAZARD  draw it in draw_ground() keyed by hazard.kind (battle.hazards).   ADD A MAP SCENE  `map_<region>()`.

const INK = Color("272d2b")
const PAPER = Color("f1ebdc")
const RUST = Color("d76540")
const EMBER = Color("ff9a4d")
const SAGE = Color("548879")
const ICE = Color("9fd3e6")
const VIOLET = Color("8a6fd6")
const INKB = Color("2b3358")
const THORN = Color("6f8f45")
const THORN_D = Color("3f5230")
const GROUND = 500.0

var c                       # ArtCanvas proxy
var b                       # battle
var cam = 0.0
var low = false
var clock = 0.0
var rt = 0.0

func al(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, clampf(a, 0.0, 1.0))

func ln(a: Vector2, b2: Vector2, col: Color, w: float = 3.0):
	c.draw_line(a, b2, col, w, true)

func pf(pts, col: Color):
	c.draw_colored_polygon(PackedVector2Array(pts), col)

func rnd(n: float) -> float:
	return fposmod(sin(n * 12.9898) * 43758.5453, 1.0)

# =============================================================================================
# ground layer: drawn after the landscape and keeps, before the units
# =============================================================================================
func draw_ground():
	if b == null or not b.authored:
		return
	for h in b.hazards:
		var x0 = h.x - h.w * 0.5 - cam
		var x1 = h.x + h.w * 0.5 - cam
		if x1 < -40.0 or x0 > 1320.0:
			continue
		if h.kind == "briar":
			briar(x0, x1, clampf(h.ttl / 2.0, 0.0, 1.0) if h.has("ttl") else 1.0)
		elif h.kind == "vent":
			vent(h, x0, x1)
	draw_tide()
	for u in b.units:
		var x = u.x - cam
		if x < -400.0 or x > 1700.0 or u.hp <= 0:
			continue
		if u.team == 1:
			if u.has("ward"):
				aura_ring(x, u.ward.r, VIOLET, "ward")
			if u.has("chill"):
				aura_ring(x, u.chill.r, ICE, "chill")
			if u.has("war") and b.foe_buff <= 0.0:
				aura_ring(x, u.war.r, RUST, "war")
			if u.has("siphon"):
				siphon_beam(u, x)
			if u.get("cast_x", -1.0) >= 0.0:
				cast_marker(u)
		if not u.get("zones", []).is_empty():
			telegraph(u)
	if b.goal_x > 0.0:
		waystation(b.goal_x - cam)

func briar(x0: float, x1: float, fade: float):
	c.draw_rect(Rect2(x0, 484.0, x1 - x0, 16.0), al(THORN_D, 0.55 * fade))
	var n = maxi(2, int((x1 - x0) / 11.0))
	for i in n + 1:
		var k = float(i) / n
		var x = lerpf(x0, x1, k)
		var edge = 1.0 - absf(k - 0.5) * 0.9
		var hgt = (30.0 + rnd(i * 1.7 + 3.0) * 30.0) * edge * fade
		var sway = sin(clock * 1.2 + i) * 1.2
		ln(Vector2(x, GROUND - 1.0), Vector2(x + 7.0 + sway, GROUND - hgt), al(THORN_D, fade), 3.4)
		ln(Vector2(x + 9.0, GROUND - 1.0), Vector2(x + 1.0 + sway, GROUND - hgt * 0.78), al(THORN, fade), 2.8)
		ln(Vector2(x + 3.0, GROUND - hgt * 0.45), Vector2(x + 15.0, GROUND - hgt * 0.62), al(THORN_D, fade), 2.0)
		var tip = Vector2(x + 7.0 + sway, GROUND - hgt)
		pf([tip + Vector2(-3, 4), tip + Vector2(0, -7), tip + Vector2(3, 4)], al(Color("c9b98c"), fade))
	for e in [x0, x1]:
		ln(Vector2(e, GROUND + 2.0), Vector2(e, GROUND - 10.0), al(Color("c9b98c"), 0.8 * fade), 2.0)

func vent(h: Dictionary, x0: float, x1: float):
	var st = b.vent_state(h)
	var cyc = fposmod(b.time + h.get("phase", 0.0), h.period)
	var f = 0.0
	if st == 1:
		f = clampf((cyc - (h.period - h.warn - h.burn)) / h.warn, 0.0, 1.0)
	elif st == 2:
		f = clampf((cyc - (h.period - h.burn)) / h.burn, 0.0, 1.0)
	var cx = (x0 + x1) * 0.5
	# grate (always visible)
	c.draw_rect(Rect2(x0 + 6.0, GROUND - 4.0, x1 - x0 - 12.0, 9.0), INK)
	for i in 4:
		var sx = lerpf(x0 + 14.0, x1 - 14.0, i / 3.0)
		var glow = [0.25, 0.35 + 0.65 * f, 1.0][st]
		c.draw_rect(Rect2(sx - 5.0, GROUND - 2.0, 10.0, 4.0), al(RUST if st == 0 else EMBER, glow))
	if st == 1:
		# warning: hatched burn zone that fills in, plus a flashing frame (never removed by reduced effects)
		var pulse = 0.5 + 0.5 * sin(clock * (10.0 + 14.0 * f))
		c.draw_rect(Rect2(x0, 458.0, x1 - x0, 40.0), al(RUST, (0.10 + 0.28 * f) * (0.6 + 0.4 * pulse)))
		for m in range(0, int(x1 - x0), 22):
			ln(Vector2(x0 + m, 498.0), Vector2(x0 + m + 16.0, 462.0), al(RUST, 0.55 + 0.4 * f), 3.0)
		ln(Vector2(x0, 498.0), Vector2(x1, 498.0), RUST, 4.0)
		ln(Vector2(x0, 458.0), Vector2(x1, 458.0), al(RUST, 0.6 + 0.4 * pulse), 2.0)
		var q = Vector2(cx, 412.0 - 6.0 * f + 3.0 * sin(clock * 12.0))
		pf([q + Vector2(0, -19), q + Vector2(19, 15), q + Vector2(-19, 15)], INK)
		pf([q + Vector2(0, -14), q + Vector2(14, 12), q + Vector2(-14, 12)], RUST)
		ln(q + Vector2(0, -4), q + Vector2(0, 4), PAPER, 3.4)
	elif st == 2:
		c.draw_rect(Rect2(x0, 440.0, x1 - x0, 58.0), al(Color(1.0, 0.45, 0.15), 0.22 * (1.0 - f * 0.4)))
		var nfl = 6
		for i in nfl:
			var fx0 = lerpf(x0 + 12.0, x1 - 12.0, i / float(nfl - 1))
			var hgt = (74.0 + rnd(i + 2.0) * 34.0) * (1.0 - f * 0.25)
			var wob = 0.0 if low else sin(clock * 14.0 + i * 2.0) * 5.0
			pf([Vector2(fx0 - 13.0, GROUND - 2.0), Vector2(fx0 - 9.0 + wob, GROUND - hgt * 0.55), Vector2(fx0 + wob * 1.4, GROUND - hgt), Vector2(fx0 + 9.0 + wob, GROUND - hgt * 0.5), Vector2(fx0 + 13.0, GROUND - 2.0)], RUST)
			pf([Vector2(fx0 - 8.0, GROUND - 2.0), Vector2(fx0 + wob, GROUND - hgt * 0.72), Vector2(fx0 + 8.0, GROUND - 2.0)], EMBER)
			pf([Vector2(fx0 - 4.0, GROUND - 2.0), Vector2(fx0 + wob * 0.6, GROUND - hgt * 0.4), Vector2(fx0 + 4.0, GROUND - 2.0)], Color("fff0b8"))
		if not low:
			for i in 7:
				var k = fposmod(clock * 1.6 + i * 0.15, 1.0)
				c.draw_circle(Vector2(lerpf(x0, x1, rnd(i + 1.0)) + sin(clock * 3.0 + i) * 6.0, GROUND - 40.0 - k * 120.0), 2.4 * (1.0 - k) + 0.8, al(EMBER, 0.9 * (1.0 - k)))
	elif not low:
		for i in 3:
			var k = fposmod(clock * 0.5 + i * 0.33, 1.0)
			c.draw_circle(Vector2(cx + (i - 1) * 24.0, GROUND - 4.0 - k * 22.0), 2.0 * (1.0 - k) + 0.6, al(EMBER, 0.5 * (1.0 - k)))

func aura_ring(cx: float, r: float, col: Color, kind: String):
	# flat ground ellipse; gameplay information (ward / chill / war range), so it stays under reduced effects
	var pts = PackedVector2Array()
	var rot = clock * 0.35 if not low else 0.0
	for i in 33:
		pts.append(Vector2(cx + cos(i * TAU / 32.0) * r, 494.0 + sin(i * TAU / 32.0) * r * 0.075))
	if kind == "ward":
		var fill = PackedVector2Array()
		for i in 32:
			fill.append(Vector2(cx + cos(i * TAU / 32.0) * r, 494.0 + sin(i * TAU / 32.0) * r * 0.075))
		c.draw_colored_polygon(fill, al(col, 0.10))
		c.draw_polyline(pts, al(col, 0.85), 2.4, true)
		for i in 10:
			var a = rot + i * TAU / 10.0
			var p = Vector2(cx + cos(a) * r, 494.0 + sin(a) * r * 0.075)
			ln(p + Vector2(0, -1), p + Vector2(0, -14 - 4 * sin(clock * 2.0 + i)), al(col, 0.75), 2.0)
	else:
		for i in 32:
			if i % 2 == 0:
				ln(pts[i], pts[i + 1], al(col, 0.8), 2.2)

func siphon_beam(u: Dictionary, x: float):
	var a = Vector2(x, 400.0)
	var keep = Vector2(120.0 - cam, 330.0)
	var prev = a
	for i in 1 + 16:
		var k = i / 16.0
		var p = a.lerp(keep, k) + Vector2(0, -sin(k * PI) * 70.0)
		if i % 2 == 0:
			ln(prev, p, al(INKB, 0.55), 2.0)
		prev = p
	if not low:
		for i in 3:
			var k2 = fposmod(clock * 0.45 + i * 0.33, 1.0)
			var q = keep.lerp(a, k2) + Vector2(0, -sin(k2 * PI) * 70.0)
			c.draw_circle(q, 3.6, al(Color("6f86d6"), 0.9))

func cast_marker(u: Dictionary):
	var p = Vector2(u.cast_x - cam, 486.0)
	var pulse = 0.5 + 0.5 * sin(clock * 16.0)
	var col = ICE.lerp(Color.WHITE, pulse * 0.5)
	for i in 2:
		var pts = PackedVector2Array()
		var rr = 24.0 + i * 8.0
		for k in 25:
			pts.append(p + Vector2(cos(k * TAU / 24.0) * rr, -34.0 + sin(k * TAU / 24.0) * rr * 0.55))
		c.draw_polyline(pts, al(col, 0.9 - i * 0.3), 3.0 - i, true)
	pf([p + Vector2(0, -78), p + Vector2(8, -66), p + Vector2(-8, -66)], INK)
	pf([p + Vector2(0, -75), p + Vector2(5, -68), p + Vector2(-5, -68)], col)
	ln(Vector2(u.x - cam, u.y - 40.0), p + Vector2(0, -34.0), al(ICE, 0.35), 2.0)

func tele_color(kind: String) -> Color:
	match kind:
		"thorns": return Color("6fa043")
		"flame": return Color("f0662c")
		"frost": return Color("5fb8e6")
		"blink": return VIOLET
		"breach": return Color("4a64c0")
		_: return RUST

func telegraph(u: Dictionary):
	## Boss ground warning (marked zones). Gameplay-critical: never removed by reduced effects.
	var col = tele_color(u.get("bfx", "slam"))
	var pulse = 0.25 + 0.12 * sin(clock * 12.0)
	var f = 1.0 - clampf(u.bt / maxf(u.bt_max, 0.01), 0.0, 1.0)
	for z in u.zones:
		var x0 = z[0] - cam
		var w = z[1] - z[0]
		c.draw_rect(Rect2(x0, 456.0, w, 42.0), al(col, pulse + 0.18 * f))
		for mark in range(0, int(w), 24):
			ln(Vector2(x0 + mark, 496.0), Vector2(x0 + mark + 20.0, 460.0), al(col.darkened(0.15), 0.95), 3.0)
		ln(Vector2(x0, 498.0), Vector2(x0 + w, 498.0), col, 4.0)
		ln(Vector2(x0, 456.0), Vector2(x0 + w, 456.0), col, 2.0)
		for e in [x0, x0 + w]:
			ln(Vector2(e, 440.0), Vector2(e, 498.0), col, 3.0)
		var cx = x0 + w * 0.5
		pf([Vector2(cx, 420.0 - 4.0 * f), Vector2(cx + 13.0, 444.0 - 4.0 * f), Vector2(cx - 13.0, 444.0 - 4.0 * f)], INK)
		pf([Vector2(cx, 424.0 - 4.0 * f), Vector2(cx + 9.0, 441.0 - 4.0 * f), Vector2(cx - 9.0, 441.0 - 4.0 * f)], col)
		ln(Vector2(cx, 430.0 - 4.0 * f), Vector2(cx, 435.0 - 4.0 * f), PAPER, 2.6)

func waystation(x: float):
	if x < -80.0 or x > 1360.0:
		return
	ln(Vector2(x - 34.0, GROUND), Vector2(x - 34.0, 380.0), INK, 5.0)
	ln(Vector2(x + 34.0, GROUND), Vector2(x + 34.0, 380.0), INK, 5.0)
	ln(Vector2(x - 38.0, 384.0), Vector2(x + 38.0, 384.0), INK, 6.0)
	for i in 6:
		var k = i / 5.0
		pf([Vector2(x - 34.0 + k * 68.0 - 5.0, 386.0), Vector2(x - 34.0 + k * 68.0 + 5.0, 386.0), Vector2(x - 34.0 + k * 68.0, 404.0 + sin(clock * 3.0 + i) * 2.0)], SAGE if i % 2 == 0 else PAPER)
	var fl = PackedVector2Array([Vector2(x, 380.0)])
	for i in 5:
		fl.append(Vector2(x + 44.0 * (i + 1) / 5.0, 350.0 + sin(clock * 4.0 + i) * 4.0))
	for i in range(4, -1, -1):
		fl.append(Vector2(x + 44.0 * (i + 1) / 5.0 * 0.9, 368.0 + sin(clock * 4.0 + i) * 4.0))
	ln(Vector2(x, 380.0), Vector2(x, 330.0), INK, 3.0)
	c.draw_colored_polygon(PackedVector2Array([Vector2(x, 332.0), Vector2(x + 46.0, 340.0 + sin(clock * 4.0) * 3.0), Vector2(x, 356.0)]), SAGE)
	c.draw_circle(Vector2(x + 12.0, 343.0), 3.0, PAPER)

func draw_tide():
	if b.stage_data.tide.is_empty():
		return
	var dirn = b.tide_dir()
	var col = INKB if dirn != 0 else Color("6f86d6")
	c.draw_rect(Rect2(0, 503.0, 1280, 62.0), al(col, 0.20 if dirn != 0 else 0.12))
	ln(Vector2(0, 503.0), Vector2(1280, 503.0), al(Color("4a64c0"), 0.8), 3.0)
	for i in 9:
		var y = 512.0 + (i % 3) * 18.0
		var base = i * 160.0
		if dirn != 0:
			var off = fposmod(clock * 90.0 * dirn + base, 1440.0) - 80.0
			var tip = Vector2(off + 14.0 * dirn, y)
			ln(tip, tip + Vector2(-14.0 * dirn, -8.0), al(Color("8fa4ec"), 0.9), 3.0)
			ln(tip, tip + Vector2(-14.0 * dirn, 8.0), al(Color("8fa4ec"), 0.9), 3.0)
			ln(tip - Vector2(10.0 * dirn, 0), tip - Vector2(34.0 * dirn, 0), al(Color("8fa4ec"), 0.5), 2.0)
		else:
			c.draw_circle(Vector2(fposmod(base + clock * 6.0, 1300.0), y), 2.4, al(Color("8fa4ec"), 0.6))

# =============================================================================================
# overlay layer: drawn above units and effects
# =============================================================================================
func draw_overlay():
	if b == null or not b.authored:
		return
	var storm = b.storm_state()
	if storm == 1:
		# warning: pulsing frost frame + icicle row (stays under reduced effects)
		var pulse = 0.5 + 0.5 * sin(clock * 9.0)
		var col = al(ICE, 0.45 + 0.35 * pulse)
		c.draw_rect(Rect2(0, 107, 1280, 458), col, false, 8.0)
		for i in 20:
			var x = 30.0 + i * 64.0
			pf([Vector2(x - 12.0, 109.0), Vector2(x, 109.0 + 24.0 + (i % 3) * 8.0), Vector2(x + 12.0, 109.0)], al(Color("dff3fa"), 0.85))
		if not low:
			snow(14, 0.5)
	elif storm == 2:
		c.draw_rect(Rect2(0, 107, 1280, 458), al(Color("eef7fa"), 0.26))
		c.draw_rect(Rect2(0, 107, 1280, 458), al(ICE, 0.7), false, 6.0)
		snow(10 if low else 70, 1.0)
	if b.foe_buff > 0.0:
		for u in b.units:
			if u.team == 1 and u.hp > 0 and not u.get("structure", false):
				var x = u.x - cam
				if x < -60.0 or x > 1340.0:
					continue
				var p = Vector2(x, u.y - 108.0 + sin(clock * 12.0 + u.id) * 2.0)
				pf([p + Vector2(-7, 4), p + Vector2(0, -9), p + Vector2(7, 4), p + Vector2(0, 0)], RUST)

func snow(n: int, density: float):
	for i in n:
		var sp = 260.0 + (i % 5) * 50.0
		var x = fposmod(i * 97.0 - clock * sp * 0.5, 1360.0) - 40.0
		var y = fposmod(i * 53.0 + clock * sp * 0.38, 470.0) + 107.0
		ln(Vector2(x, y), Vector2(x - 22.0, y + 12.0), al(Color(1, 1, 1), 0.8 * density), 2.0)

# =============================================================================================
# campaign map scenery
# =============================================================================================
var map_top = 200.0

func map_region(i: int, x: float, st: Dictionary, unlocked: bool, locked_all: bool):
	var top = map_top
	var bot = 596.0
	var w = 152.0
	c.draw_rect(Rect2(x, top, w, bot - top), al(st.sky, 0.55))
	var m = "map_%d" % i
	if has_method(m):
		call(m, x, top, bot, w, st)
	c.draw_rect(Rect2(x, top, w, bot - top), al(INK, 0.10), false, 1.5)
	if locked_all:
		c.draw_rect(Rect2(x, top, w, bot - top), al(PAPER, 0.5))

func _hill(x: float, bot: float, w: float, h: float, col: Color, phase: float):
	var pts = PackedVector2Array([Vector2(x, bot)])
	for k in 9:
		var t = k / 8.0
		pts.append(Vector2(x + w * t, bot - h * (0.55 + 0.45 * sin(t * 5.0 + phase)) * sin(t * PI)))
	pts.append(Vector2(x + w, bot))
	c.draw_colored_polygon(pts, col)

func map_0(x, top, bot, w, st):
	pf([Vector2(x - 6, bot), Vector2(x + 90, top + 30), Vector2(x + 172, bot)], al(st.far, 0.9))
	pf([Vector2(x + 90, top + 30), Vector2(x + 106, top + 80), Vector2(x + 88, top + 72), Vector2(x + 76, top + 84)], Color("faf6ec"))
	_hill(x, bot, w, 70.0, al(st.near, 0.8), 0.5)

func map_1(x, top, bot, w, st):
	_hill(x, bot, w, 90.0, al(st.far, 0.8), 1.0)
	for k in 5:
		var bx = x + 14.0 + k * 34.0
		var h = 60.0 + (k * 29) % 40
		ln(Vector2(bx, bot), Vector2(bx + 6, bot - h), al(THORN_D, 0.75), 4.0)
		ln(Vector2(bx + 6, bot - h), Vector2(bx - 8, bot - h - 16), al(THORN_D, 0.75), 3.0)
		ln(Vector2(bx + 3, bot - h * 0.5), Vector2(bx + 22, bot - h * 0.6), al(THORN, 0.75), 3.0)
		pf([Vector2(bx + 2, bot - h - 4), Vector2(bx + 8, bot - h - 20), Vector2(bx + 12, bot - h - 2)], al(Color("c9b98c"), 0.9))

func map_2(x, top, bot, w, st):
	_hill(x, bot, w, 60.0, al(st.far, 0.85), 2.0)
	for k in 3:
		var cx = x + 24.0 + k * 52.0
		var h = 90.0 + k * 22.0
		pf([Vector2(cx - 12, bot), Vector2(cx - 9, bot - h), Vector2(cx + 9, bot - h), Vector2(cx + 12, bot)], al(Color("6a5f58"), 0.9))
		for sm in 3:
			c.draw_circle(Vector2(cx + sin(clock * 0.5 + sm + k) * 5.0, bot - h - 14.0 - sm * 16.0), 8.0 + sm * 3.0, al(Color("8a7f78"), 0.5 - sm * 0.12))
	for k in 3:
		ln(Vector2(x + 10.0 + k * 60.0, bot - 4.0), Vector2(x + 34.0 + k * 60.0, bot - 14.0), al(RUST, 0.8), 3.0)
	c.draw_circle(Vector2(x + 126, top + 56), 24.0, al(Color("e49b6e"), 0.8))

func map_3(x, top, bot, w, st):
	_hill(x, bot, w, 80.0, al(st.far, 0.9), 0.3)
	for k in 4:
		var px = x + 22.0 + k * 38.0
		var h = 70.0 + (k * 17) % 30
		for t in 3:
			var ww = h * (0.30 - t * 0.07)
			pf([Vector2(px - ww, bot - h * 0.28 * t - 4), Vector2(px, bot - h * 0.28 * t - h * 0.42), Vector2(px + ww, bot - h * 0.28 * t - 4)], al(Color("6f8c85"), 0.95))
			pf([Vector2(px - ww * 0.5, bot - h * 0.28 * t - h * 0.2), Vector2(px, bot - h * 0.28 * t - h * 0.42), Vector2(px + ww * 0.5, bot - h * 0.28 * t - h * 0.2)], Color("fbfdfd"))
	for k in 8:
		c.draw_circle(Vector2(x + 10.0 + (k * 41) % 150, top + 20.0 + (k * 67) % 300), 1.8, Color(1, 1, 1, 0.9))

func map_4(x, top, bot, w, st):
	c.draw_circle(Vector2(x + 120, top + 50), 22.0, al(Color("2d2536"), 0.85))
	_hill(x, bot, w, 50.0, al(st.far, 0.85), 4.0)
	for k in 3:
		var tx = x + 18.0 + k * 52.0
		var h = 150.0 - k * 20.0
		pf([Vector2(tx, bot), Vector2(tx, bot - h), Vector2(tx + 8, bot - h), Vector2(tx + 8, bot - h - 12), Vector2(tx + 20, bot - h - 12), Vector2(tx + 20, bot - h), Vector2(tx + 30, bot - h), Vector2(tx + 30, bot)], al(Color("7c6f89"), 0.95))
		pf([Vector2(tx + 6, bot - h - 12), Vector2(tx + 14, bot - h - 44), Vector2(tx + 22, bot - h - 12)], al(Color("5e5069"), 0.95))
		c.draw_rect(Rect2(tx + 11, bot - h * 0.6, 9, 20), al(Color("3b2f45"), 0.9))

func map_5(x, top, bot, w, st):
	for r in 4:
		var y0 = top + 96.0 + r * 50.0
		c.draw_rect(Rect2(x + 10, y0, w - 20, 5), al(Color("6b5c7a"), 0.7))
		for k in 9:
			var bx = x + 14.0 + k * 16.0
			var bh = 22.0 + (k * 7 + r * 5) % 14
			c.draw_rect(Rect2(bx, y0 - bh, 11, bh), al([Color("4a5a92"), Color("7a6a9c"), Color("8a4f5a"), Color("4f7a6a")][(k + r) % 4], 0.7))
	var wave = PackedVector2Array()
	var lowp = PackedVector2Array()
	for k in 14:
		wave.append(Vector2(x + k * 12.8, bot - 70.0 + sin(clock * 1.2 + k * 0.7) * 6.0))
		lowp.append(Vector2(x + k * 12.8, bot))
	c.draw_strip(wave, lowp, al(INKB, 0.55))
	c.draw_polyline(wave, al(Color("8fa4ec"), 0.9), 2.0, true)

func map_6(x, top, bot, w, st):
	c.draw_circle(Vector2(x + 84, top + 70), 36.0, al(Color("c78a8a"), 0.8))
	for k in 7:
		var sx = x + 6.0 + k * 24.0
		var h = 70.0 + (k * 37) % 70
		pf([Vector2(sx, bot), Vector2(sx + 12, bot - h), Vector2(sx + 24, bot)], al(Color("3b2f45"), 0.95))
	ln(Vector2(x + 84, top + 20), Vector2(x + 70, top + 110), al(VIOLET, 0.9), 3.0)
	ln(Vector2(x + 70, top + 110), Vector2(x + 98, top + 150), al(VIOLET, 0.9), 3.0)
	ln(Vector2(x + 98, top + 150), Vector2(x + 82, top + 210), al(VIOLET, 0.9), 3.0)
