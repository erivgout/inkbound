extends RefCounted
## ArtHero - everything the Hero Ink Trial draws that is not a figure: the arena, the ground telegraphs, boss
## hazards, bolts, pickups, floating text, hero-move effects (`hs_*` effect kinds) and per-unit marks.
## Reads battle.hero_game (scripts/hero_battle.gd) and never writes it. All drawing goes through `c` (art_canvas.gd).
## Telegraphs, boss hazards and the guard / parry shield are gameplay information: they are drawn even when
## "reduced effects" is on; only decorative sparkle is skipped.
##   draw_arena(st)       backdrop: wall, crowd, gates, floor            (before units)
##   draw_ground()        sun zone, flames, telegraphs, hazard marks     (before units, on the floor)
##   draw_air()           bolts, hazard eruptions, pickups, text, focus  (after units)
##   draw_effect(e)       `hs_*` battle effects (see hero_battle.gd)
##   draw_unit_marks()    alert, burn, stun, elite crown, ink aura, guard

const BOLD = preload("res://assets/fonts/bold.ttf")
const INK = Color("272d2b")
const CREAM = Color("faf5e8")
const PAPER = Color("f1ebdc")
const GOLD = Color("dba73f")
const RUST = Color("d76540")
const EMBER = Color("ff9a4d")
const SAGE = Color("4f8a7a")
const SAGE_L = Color("8fbcab")
const PLUM = Color("5c3b4c")
const PLUM_D = Color("382431")
const VIOLET = Color("8a6fd6")
const HB = preload("res://scripts/hero_battle.gd")
const L = 700.0
const R = 1740.0

var c
var b
var g
var cam = 0.0
var clock = 0.0
var rt = 0.0
var low = false

func al(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, clampf(a, 0.0, 1.0))

func ease_out(t: float) -> float:
	return 1.0 - pow(1.0 - clampf(t, 0.0, 1.0), 3.0)

func rnd(n: float) -> float:
	return fposmod(sin(n * 12.9898) * 43758.5453, 1.0)

func ln(a: Vector2, b2: Vector2, col: Color, w: float = 3.0):
	c.draw_line(a, b2, col, w, true)

func ring(p: Vector2, rx: float, ry: float, col: Color, w: float = 3.0, n: int = 28):
	var pts = PackedVector2Array()
	for i in n + 1:
		pts.append(p + Vector2(cos(i * TAU / n) * rx, sin(i * TAU / n) * ry))
	c.draw_polyline(pts, col, w, true)

func disc(p: Vector2, rx: float, ry: float, col: Color, n: int = 20):
	var pts = PackedVector2Array()
	for i in n:
		pts.append(p + Vector2(cos(i * TAU / n) * rx, sin(i * TAU / n) * ry))
	c.draw_colored_polygon(pts, col)

func text(p: Vector2, s: String, size: int, col: Color, outline: Color = INK):
	var f = c.item
	f.draw_string_outline(BOLD, p, s, HORIZONTAL_ALIGNMENT_CENTER, 400.0, size, maxi(2, size / 6), al(outline, col.a))
	f.draw_string(BOLD, p, s, HORIZONTAL_ALIGNMENT_CENTER, 400.0, size, col)

# =============================================================================================
# arena
# =============================================================================================
func arch(x: float, base_y: float, w: float, h: float, col: Color):
	c.draw_rect(Rect2(x - w * 0.5, base_y - h + w * 0.5, w, h - w * 0.5), col)
	c.draw_circle(Vector2(x, base_y - h + w * 0.5), w * 0.5, col)

func draw_arena(st: Dictionary):
	var boss_on = not g.boss.is_empty() and g.boss.hp > 0
	var sx = -cam * 0.0
	# sun and a few drifting clouds
	c.draw_circle(Vector2(640, 215), 74, st.sun)
	c.draw_circle(Vector2(640, 215), 60, st.sun.lightened(0.25))
	for n in 4:
		var cx = fposmod(n * 340.0 + clock * 6.0, 1500.0) - 120.0
		c.draw_circle(Vector2(cx, 160 + (n % 2) * 36), 22, CREAM)
		c.draw_circle(Vector2(cx + 28, 150 + (n % 2) * 36), 28, CREAM)
		c.draw_circle(Vector2(cx + 58, 162 + (n % 2) * 36), 20, CREAM)
	# far stand: a long wall of arches
	c.draw_rect(Rect2(0, 292, 1280, 208), st.far)
	for i in 14:
		arch(40.0 + i * 96.0, 392, 60, 84, st.near.darkened(0.06))
	c.draw_line(Vector2(0, 292), Vector2(1280, 292), al(INK, 0.35), 2.0, true)
	# crowd of paper spectators on two tiers
	var cheer = 1.0 + (2.5 if not g.popups.is_empty() else 0.0)
	for tier_i in 2:
		var y0 = 340.0 + tier_i * 54.0
		c.draw_rect(Rect2(0, y0 + 14, 1280, 6), al(INK, 0.16))
		for i in 28:
			var x = 22.0 + i * 46.0 + (tier_i * 23.0)
			var bob = sin(clock * 2.2 + i * 1.3 + tier_i) * 1.6 * cheer
			var col = [SAGE_L, Color("e8c07a"), Color("d99a86"), Color("a9a3c9"), CREAM][int(rnd(i * 3.0 + tier_i * 7.0) * 5.0) % 5]
			c.draw_rect(Rect2(x - 9, y0 - 4 + bob, 18, 20), al(col, 0.92))
			c.draw_circle(Vector2(x, y0 - 12 + bob), 7.5, CREAM)
			c.draw_rect(Rect2(x - 1.0, y0 - 14 + bob, 2.4, 2.4), INK)
			if i % 5 == 2:
				ln(Vector2(x + 8, y0 + 2 + bob), Vector2(x + 8, y0 - 34 + bob), INK, 1.6)
				c.draw_colored_polygon(PackedVector2Array([Vector2(x + 8, y0 - 34 + bob), Vector2(x + 26 + sin(clock * 5.0 + i) * 3.0, y0 - 28 + bob), Vector2(x + 8, y0 - 22 + bob)]), RUST if i % 2 == 0 else SAGE)
	# gates: where the foes come from
	for side in 2:
		var gx = (L - cam) - 18.0 if side == 0 else (R - cam) + 18.0
		var flash = clampf(1.0 - (b.time - g.gate_t[side]) / 0.7, 0.0, 1.0)
		c.draw_rect(Rect2(gx - 46, 372, 92, 130), PLUM_D)
		arch(gx, 502, 78, 128, INK)
		arch(gx, 502, 62, 112, al(Color(0.25, 0.12, 0.16), 1.0))
		var glow = Color(1.0, 0.45, 0.2, 0.25 + 0.55 * flash)
		arch(gx, 502, 46, 92, glow)
		for k in 5:
			ln(Vector2(gx - 20 + k * 10, 422 - flash * 30.0), Vector2(gx - 20 + k * 10, 500), al(INK, 0.9), 3.0)
		for k in 6:
			c.draw_colored_polygon(PackedVector2Array([Vector2(gx - 24 + k * 10, 426 - flash * 30.0), Vector2(gx - 19 + k * 10, 438 - flash * 30.0), Vector2(gx - 14 + k * 10, 426 - flash * 30.0)]), INK)
		# banner pole with round pips
		var px = gx + (-62 if side == 0 else 62)
		ln(Vector2(px, 500), Vector2(px, 300), INK, 4.0)
		var fl = sin(clock * 3.0 + side * 2.0) * 4.0
		c.draw_colored_polygon(PackedVector2Array([Vector2(px, 304), Vector2(px + (34 if side == 0 else -34), 312 + fl), Vector2(px + (30 if side == 0 else -30), 352 + fl), Vector2(px, 344)]), PLUM if boss_on else SAGE)
		for k in 5:
			var lit = k < g.round_no
			c.draw_circle(Vector2(px + (14 if side == 0 else -14), 316 + k * 7.0 + fl * 0.5), 2.4, GOLD if lit else al(CREAM, 0.6))
	# floor
	c.draw_rect(Rect2(0, 500, 1280, 220), st.ground)
	c.draw_line(Vector2(0, 500), Vector2(1280, 500), INK, 2.0, true)
	var fx0 = (L + R) * 0.5 - cam
	ring(Vector2(fx0, 548), 524.0, 40.0, al(INK, 0.20), 3.0, 36)
	ring(Vector2(fx0, 548), 470.0, 34.0, al(INK, 0.12), 2.0, 36)
	ring(Vector2(fx0, 548), 190.0, 14.0, al(RUST, 0.22), 2.0, 28)
	for i in 12:
		var a = i * TAU / 12.0
		var q = Vector2(fx0 + cos(a) * 190.0, 548 + sin(a) * 14.0)
		ln(q, Vector2(fx0 + cos(a) * 236.0, 548 + sin(a) * 18.0), al(RUST, 0.2), 2.0)
	for i in 9:
		var bx = 150.0 + rnd(i * 2.0) * 980.0
		var by = 512.0 + rnd(i * 5.0) * 48.0
		disc(Vector2(bx, by), 10.0 + rnd(i) * 16.0, 3.0 + rnd(i * 9.0) * 3.0, al(PLUM_D, 0.14), 10)
	for i in 30:
		var x2 = i * 44.0 + 14.0
		ln(Vector2(x2, 512 + (i * 17) % 40), Vector2(x2 + 12, 510 + (i * 17) % 40), st.prop.lightened(0.45), 1.5)
	# arena edge pegs (the walls of the fight)
	for side2 in 2:
		var ex = (L - cam) + 4.0 if side2 == 0 else (R - cam) - 4.0
		ln(Vector2(ex, 500), Vector2(ex, 486), al(INK, 0.35), 3.0)
	if boss_on:
		c.draw_rect(Rect2(0, 0, 1280, 500), Color(0.22, 0.1, 0.2, 0.10 + 0.04 * sin(clock * 1.5)))

# =============================================================================================
# ground layer: sun zone, flames, telegraphs, hazard marks
# =============================================================================================
func draw_ground():
	if not g.sun.is_empty():
		var s = g.sun
		var p = Vector2(s.x - cam, 494)
		var fade = clampf((s.life - s.t) / 0.8, 0.0, 1.0)
		disc(p, s.r, s.r * 0.17, al(Color(1.0, 0.9, 0.5), 0.22 * fade), 28)
		ring(p, s.r, s.r * 0.17, al(GOLD, 0.9 * fade), 3.0, 28)
		for i in 12:
			var a = i * TAU / 12.0 + clock * 0.5
			ln(p + Vector2(cos(a) * s.r * 0.3, sin(a) * s.r * 0.05), p + Vector2(cos(a) * s.r * 0.95, sin(a) * s.r * 0.16), al(Color(1.0, 0.95, 0.6), 0.5 * fade), 2.0)
		if not low:
			for i in 6:
				var u = fposmod(clock * 0.7 + i * 0.17, 1.0)
				c.draw_circle(p + Vector2((rnd(i + 3.0) - 0.5) * s.r * 1.6, -u * 70.0), 2.6, al(Color(1, 0.95, 0.6), 0.8 * (1.0 - u) * fade))
	for hz in g.hazards:
		match hz.kind:
			"flame":
				var p2 = Vector2(hz.x - cam, 496)
				var fade2 = clampf((hz.life - hz.t) / 0.6, 0.0, 1.0)
				disc(p2, hz.r, hz.r * 0.15, al(EMBER, 0.2 * fade2), 18)
				for i in 7:
					var fx = p2.x + (i - 3.0) * hz.r * 0.28
					var h = (16.0 + 14.0 * rnd(i + 1.0)) * (0.7 + 0.3 * sin(clock * 9.0 + i * 2.0)) * fade2
					c.draw_colored_polygon(PackedVector2Array([Vector2(fx - 6, 496), Vector2(fx + sin(clock * 7.0 + i) * 3.0, 496 - h), Vector2(fx + 6, 496)]), al(RUST if i % 2 == 0 else EMBER, 0.95 * fade2))
			"spike", "drop":
				var left = hz.warn - hz.t
				if left > 0.0:
					var p3 = Vector2(hz.x - cam, 494)
					var urgency = clampf(1.0 - left / 0.9, 0.0, 1.0)
					var pulse = 0.5 + 0.5 * sin(clock * (10.0 + 20.0 * urgency))
					disc(p3, hz.r, hz.r * 0.17, al(RUST, 0.14 + 0.28 * urgency + 0.1 * pulse * urgency), 24)
					ring(p3, hz.r, hz.r * 0.17, al(RUST, 0.95), 4.0, 24)
					ring(p3, hz.r * (1.0 - urgency), hz.r * 0.17 * (1.0 - urgency), al(Color(1.0, 0.85, 0.5), 0.8), 2.0, 20)
					for k in 5:
						var kx = p3.x + (k - 2.0) * hz.r * 0.38
						ln(Vector2(kx - 6, 502), Vector2(kx + 6, 487), al(RUST, 0.8), 2.0)
	for z in g.tele_zones:
		_zone(z)

func _zone(z: Dictionary):
	var p = clampf(z.p, 0.0, 1.0)
	var pulse = 0.5 + 0.5 * sin(clock * (8.0 + 26.0 * p))
	var col = RUST if not z.get("wide", false) else Color("c4423a")
	match z.kind:
		"box":
			var x0 = minf(z.x0, z.x1) - cam
			var x1 = maxf(z.x0, z.x1) - cam
			c.draw_rect(Rect2(x0, 464, x1 - x0, 36), al(col, 0.10 + 0.22 * p + 0.10 * pulse * p))
			var wipe_x = lerpf(z.x0 - cam, z.x1 - cam, p)
			c.draw_rect(Rect2(minf(z.x0 - cam, wipe_x), 464, absf(wipe_x - (z.x0 - cam)), 36), al(col, 0.22 + 0.25 * p))
			for m in range(0, int(x1 - x0), 22):
				ln(Vector2(x0 + m, 498), Vector2(x0 + m + 16, 466), al(col, 0.9), 2.4)
			ln(Vector2(x0, 500), Vector2(x1, 500), col, 4.0)
			ln(Vector2(x0, 464), Vector2(x1, 464), col, 2.0)
		"lane":
			var x0b = minf(z.x0, z.x1) - cam
			var x1b = maxf(z.x0, z.x1) - cam
			var wide = z.get("wide", false)
			var hh = 28.0 if wide else 12.0
			c.draw_rect(Rect2(x0b, 488 - hh, x1b - x0b, hh + 8.0), al(col, 0.08 + 0.20 * p + 0.08 * pulse * p))
			ln(Vector2(x0b, 496), Vector2(x1b, 496), al(col, 0.9), 3.0 if wide else 2.0)
			var dirn = 1.0 if z.x1 > z.x0 else -1.0
			var spacing = 64.0
			var shift = fposmod(clock * 180.0 * (0.4 + p), spacing)
			var n = int((x1b - x0b) / spacing) + 1
			for k in n:
				var ax = (x0b if dirn > 0 else x1b) + dirn * (k * spacing + shift)
				if ax < x0b or ax > x1b:
					continue
				ln(Vector2(ax, 496 - hh * 0.5), Vector2(ax + dirn * 12, 490 - hh * 0.2), al(col, 0.9), 2.4)
				ln(Vector2(ax, 496 + 4), Vector2(ax + dirn * 12, 490 - hh * 0.2), al(col, 0.9), 2.4)
		"circle":
			var p0 = Vector2(z.x0 - cam, 494)
			disc(p0, z.r, z.r * 0.17, al(col, 0.10 + 0.26 * p + 0.10 * pulse * p), 28)
			ring(p0, z.r, z.r * 0.17, al(col, 0.95), 4.0, 28)
			ring(p0, z.r * (1.0 - p), z.r * 0.17 * (1.0 - p), al(Color(1.0, 0.9, 0.55), 0.9), 3.0, 24)
			for k in 8:
				var a = k * TAU / 8.0 + clock * 0.4
				ln(p0 + Vector2(cos(a) * z.r * 0.93, sin(a) * z.r * 0.16), p0 + Vector2(cos(a) * z.r * 1.04, sin(a) * z.r * 0.18), al(col, 0.9), 3.0)

# =============================================================================================
# air layer: bolts, eruptions, pickups, text, focus
# =============================================================================================
func draw_air():
	for hz in g.hazards:
		match hz.kind:
			"spike":
				if hz.t >= hz.warn:
					var u = clampf((hz.t - hz.warn) / (hz.life - hz.warn), 0.0, 1.0)
					var h = 150.0 * minf(1.0, u * 7.0) * (1.0 - clampf((u - 0.55) / 0.45, 0.0, 1.0))
					for k in 3:
						var kx = hz.x - cam + (k - 1.0) * 32.0
						var hk = h * (1.0 if k == 1 else 0.7)
						c.draw_colored_polygon(PackedVector2Array([Vector2(kx - 15, 500), Vector2(kx, 500 - hk), Vector2(kx + 15, 500)]), INK)
						c.draw_colored_polygon(PackedVector2Array([Vector2(kx - 8, 498), Vector2(kx, 500 - hk * 0.9), Vector2(kx + 8, 498)]), Color("fff0d6") if k == 1 else PAPER)
					ring(Vector2(hz.x - cam, 496), hz.r * (0.6 + 0.6 * u), hz.r * 0.12 * (0.6 + 0.6 * u), al(PLUM_D, 0.7 * (1.0 - u)), 4.0, 20)
			"drop":
				if hz.t < hz.warn:
					var k2 = clampf(hz.t / hz.warn, 0.0, 1.0)
					var py = lerpf(-40.0, 488.0, k2 * k2)
					var dx = hz.x - cam
					ln(Vector2(dx, py - 36), Vector2(dx, py), al(PLUM_D, 0.5), 5.0)
					c.draw_circle(Vector2(dx, py), 17.0, INK)
					c.draw_circle(Vector2(dx, py), 14.0, PLUM_D)
					c.draw_circle(Vector2(dx - 4, py - 5), 4.0, al(PLUM, 1.0))
				elif hz.t - hz.warn < 0.35:
					var u2 = (hz.t - hz.warn) / 0.35
					ring(Vector2(hz.x - cam, 494), hz.r * ease_out(u2), hz.r * 0.17 * ease_out(u2), al(PLUM_D, 1.0 - u2), 5.0, 24)
					for k3 in 6:
						var a = -0.4 - k3 * 0.45
						c.draw_circle(Vector2(hz.x - cam + cos(a) * 60.0 * ease_out(u2), 494 + sin(a) * 60.0 * ease_out(u2) + 40.0 * u2 * u2), 5.0 * (1.0 - u2), PLUM_D)
			"arrowfall":
				var left2 = hz.warn - hz.t
				var tx = hz.x - cam
				if left2 > 0.0 and left2 < 0.22:
					var k4 = 1.0 - left2 / 0.22
					var tip = Vector2(tx + 40.0 * (1.0 - k4), lerpf(-30.0, 490.0, k4))
					ln(tip - Vector2(10, -26) * 1.0, tip, INK, 3.4)
					ln(tip - Vector2(10, -26) * 0.96, tip, Color(1.0, 0.9, 0.5), 1.8)
				elif hz.done and hz.t - hz.warn < 0.3:
					var u3 = (hz.t - hz.warn) / 0.3
					ln(Vector2(tx, 492), Vector2(tx + 3, 462), al(INK, 1.0 - u3), 3.0)
					c.draw_circle(Vector2(tx, 494), 6.0 + 14.0 * u3, al(Color(1.0, 0.9, 0.5), 0.5 * (1.0 - u3)))
	for bo in g.bolts:
		_bolt(bo)
	for p in g.pickups:
		var px = p.x - cam
		var bob = sin(clock * 4.0 + p.x) * 3.0
		var blink = 1.0 if p.t < 7.5 else (0.4 + 0.6 * absf(sin(clock * 14.0)))
		var py2 = 470.0 + bob
		disc(Vector2(px, 497), 14.0, 3.0, al(INK, 0.22), 12)
		if p.kind == "heart":
			c.draw_circle(Vector2(px - 5, py2 - 4), 7.4, INK)
			c.draw_circle(Vector2(px + 5, py2 - 4), 7.4, INK)
			c.draw_colored_polygon(PackedVector2Array([Vector2(px - 12.5, py2 - 1), Vector2(px + 12.5, py2 - 1), Vector2(px, py2 + 14)]), INK)
			c.draw_circle(Vector2(px - 5, py2 - 4), 5.8, al(RUST, blink))
			c.draw_circle(Vector2(px + 5, py2 - 4), 5.8, al(RUST, blink))
			c.draw_colored_polygon(PackedVector2Array([Vector2(px - 10.5, py2 - 2), Vector2(px + 10.5, py2 - 2), Vector2(px, py2 + 11.5)]), al(RUST, blink))
			c.draw_circle(Vector2(px - 6, py2 - 6), 1.8, al(CREAM, blink))
		else:
			c.draw_colored_polygon(PackedVector2Array([Vector2(px, py2 - 17), Vector2(px + 9, py2 + 2), Vector2(px, py2 + 8), Vector2(px - 9, py2 + 2)]), INK)
			c.draw_circle(Vector2(px, py2 + 1), 8.0, INK)
			c.draw_circle(Vector2(px, py2 + 1), 6.4, al(SAGE, blink))
			c.draw_circle(Vector2(px - 2, py2 - 2), 2.0, al(CREAM, blink))
			ring(Vector2(px, py2 + 1), 11.0 + 3.0 * sin(clock * 5.0), 11.0 + 3.0 * sin(clock * 5.0), al(SAGE_L, 0.5 * blink), 2.0, 14)
	if g.focus_t > 0.0 and not low:
		var f = clampf(g.focus_t / 0.8, 0.0, 1.0)
		for i in 16:
			var a = i * TAU / 16.0 + 0.2
			var from = Vector2(640, 400) + Vector2(cos(a) * 680.0, sin(a) * 380.0)
			var to = Vector2(640, 400) + Vector2(cos(a) * (520.0 - 40.0 * rnd(i)), sin(a) * (290.0 - 30.0 * rnd(i)))
			ln(from, to, al(Color(0.9, 1.0, 0.95), 0.32 * f), 3.0)
	for p2 in g.popups:
		var k5 = p2.t / p2.life
		var a2 = 1.0 - clampf((k5 - 0.6) / 0.4, 0.0, 1.0)
		var sc = 1.0 + 0.5 * (1.0 - clampf(k5 * 5.0, 0.0, 1.0))
		text(Vector2(p2.x - cam - 200.0, p2.y), p2.text, int(22.0 * sc), al(p2.color, a2))

func _bolt(bo: Dictionary):
	var x = bo.x - cam
	var y = bo.y
	var f = bo.face
	match bo.kind:
		"shock":
			# ASH Finisher: a low wave of dust and light rolling along the floor
			var hh = 34.0 * (1.0 - clampf(bo.age / 0.65, 0.0, 1.0) * 0.6)
			var wave = PackedVector2Array([Vector2(x - f * 46.0, 500), Vector2(x - f * 16.0, 500.0 - hh * 0.55), Vector2(x + f * 6.0, 500.0 - hh), Vector2(x + f * 22.0, 500.0 - hh * 0.45), Vector2(x + f * 30.0, 500)])
			c.draw_colored_polygon(wave, al(INK, 0.45))
			c.draw_polyline(wave, Color("ffd9a0"), 4.0, true)
			c.draw_arc(Vector2(x + f * 8.0, 494), hh * 0.9, -1.2 if f > 0 else PI - 1.2, 1.2 if f > 0 else PI + 1.2, 8, al(CREAM, 0.9), 4.0, true)
			for i in 4:
				c.draw_circle(Vector2(x - f * (30.0 + i * 20.0), 492 - i * 2.0), 6.0 - i, al(Color(0.82, 0.76, 0.66), 0.5 - i * 0.1))
		"shield":
			# FLINT Shield toss: the flying shield is the fx_hk_toss effect; this is its trail
			ln(Vector2(x - f * 60.0, y), Vector2(x, y), al(Color("8fa3b2"), 0.35), 14.0)
		"quill":
			ln(Vector2(x - f * 44, y), Vector2(x, y), INK, 5.0)
			ln(Vector2(x - f * 43, y), Vector2(x - f * 2, y), Color("f0e6cf"), 2.6)
			c.draw_colored_polygon(PackedVector2Array([Vector2(x - f * 44, y), Vector2(x - f * 56, y - 9), Vector2(x - f * 36, y - 1)]), Color("f0e6cf"))
			c.draw_colored_polygon(PackedVector2Array([Vector2(x - f * 44, y), Vector2(x - f * 56, y + 9), Vector2(x - f * 36, y + 1)]), Color("d8cdb3"))
			c.draw_colored_polygon(PackedVector2Array([Vector2(x, y - 4), Vector2(x + f * 13, y), Vector2(x, y + 4)]), INK)
			c.draw_circle(Vector2(x + f * 9, y), 4.0, al(EMBER, 0.8))
		"arrow":
			var big = bo.get("big", 0.0)
			var len = 28.0 + 22.0 * big
			if bo.get("pierce", false) and not low:
				c.draw_line(Vector2(x - f * (len + 70), y), Vector2(x - f * len, y), al(Color(1.0, 0.9, 0.5), 0.45), 9.0, true)
			ln(Vector2(x - f * len, y), Vector2(x, y), INK, 4.6)
			ln(Vector2(x - f * (len - 1), y), Vector2(x, y), Color("fff3b8") if bo.get("pierce", false) else CREAM, 2.4)
			c.draw_colored_polygon(PackedVector2Array([Vector2(x, y - 4.5), Vector2(x + f * 12, y), Vector2(x, y + 4.5)]), GOLD)
		"fire":
			for i in 5:
				c.draw_circle(Vector2(x - f * i * 9.0, y + sin(clock * 20.0 + i) * 2.0), 11.0 - i * 1.8, al(RUST if i % 2 == 0 else EMBER, 0.7 - i * 0.12))
			c.draw_circle(Vector2(x, y), 12.5, INK)
			c.draw_circle(Vector2(x, y), 10.0, RUST)
			c.draw_circle(Vector2(x + f * 2, y - 1), 5.4, Color("ffd36b"))
		"tide":
			var h = 66.0
			var pts = PackedVector2Array()
			pts.append(Vector2(x - f * 40, 500))
			for i in 8:
				var k = i / 7.0
				var wx = x - f * 40 + f * k * 86.0
				var wy = 500.0 - h * sin(pow(k, 0.7) * PI * 0.62) * (1.0 - k * 0.1) - 6.0 * sin(clock * 12.0 + i)
				pts.append(Vector2(wx, wy))
			pts.append(Vector2(x + f * 54, 500))
			c.draw_colored_polygon(pts, PLUM_D)
			c.draw_polyline(pts, INK, 3.0, true)
			var crest = pts[6]
			for i in 4:
				c.draw_circle(crest + Vector2(f * (6 + i * 5), -4 + i * 6 + sin(clock * 14.0 + i) * 2.0), 5.0 - i * 0.8, Color("c9bdd6"))
			for i in 5:
				c.draw_circle(Vector2(x - f * (50.0 + i * 16.0), 494 - i * 3.0), 6.0 - i, al(PLUM_D, 0.6 - i * 0.1))

# =============================================================================================
# hero-move effects (battle.fx kinds starting with hs_)
# =============================================================================================
func draw_effect(e: Dictionary):
	var t = 1.0 - e.life / e.max
	var p = Vector2(e.x - cam, e.y)
	var col = e.color
	match e.kind:
		"hs_arc":
			var f = e.get("face", 1.0)
			var r = e.get("r", 120.0)
			var big = e.get("big", 0.0)
			if e.get("ring", false):
				ring(Vector2(p.x, 490), r * ease_out(t * 1.4), r * 0.2 * ease_out(t * 1.4), al(col, 1.0 - t), 6.0, 30)
				for i in 3:
					var a0 = t * 14.0 + i * TAU / 3.0
					var pts = PackedVector2Array()
					for k in 12:
						var a = a0 + k * 0.1
						pts.append(Vector2(p.x + cos(a) * r * 0.7, p.y + 20.0 + sin(a) * r * 0.3))
					c.draw_polyline(pts, al(INK, 0.45 * (1.0 - t)), 10.0, true)
					c.draw_polyline(pts, al(CREAM, 1.0 - t), 5.0, true)
				return
			var pts2 = PackedVector2Array()
			var a_start = -1.25
			var sweep = 2.2 + big * 0.5
			var a_cur = a_start + sweep * ease_out(t * 1.6)
			for k in 11:
				var a = lerpf(a_start, a_cur, k / 10.0)
				var rr = r * 0.62
				pts2.append(Vector2(p.x - f * 20.0 + f * cos(a) * rr * 0.95, p.y + 14.0 + sin(a) * rr * 0.78))
			c.draw_polyline(pts2, al(INK, 0.35 * (1.0 - t)), 9.0 + 4.0 * big, true)
			c.draw_polyline(pts2, al(col, 1.0 - t * t), 5.0 + 3.0 * big, true)
			if big > 0.0 and not low:
				for i in 5:
					var q = Vector2(p.x + f * (30.0 + i * 24.0) * ease_out(t), 486.0 - rnd(i + e.x) * 18.0 * t)
					c.draw_circle(q, 4.0 * (1.0 - t), al(Color(0.8, 0.75, 0.65), 0.6))
		"hs_thrust":
			var f2 = e.get("face", 1.0)
			var r2 = e.get("r", 180.0)
			var x1 = p.x - f2 * r2 * 0.5 + f2 * r2 * ease_out(t * 2.0)
			var x0 = p.x - f2 * r2 * 0.5 + f2 * 14.0
			ln(Vector2(x0, p.y), Vector2(x1, p.y), al(INK, 0.4 * (1.0 - t)), 12.0)
			ln(Vector2(x0, p.y), Vector2(x1, p.y), al(col, 1.0 - t), 6.0)
			c.draw_colored_polygon(PackedVector2Array([Vector2(x1, p.y - 8), Vector2(x1 + f2 * 18, p.y), Vector2(x1, p.y + 8)]), al(Color("fff3b8"), 1.0 - t))
		"hs_hit":
			var big2 = e.get("big", 0.0)
			var r3 = (10.0 + 10.0 * big2) * (0.4 + ease_out(t))
			for i in 6:
				var a3 = i * TAU / 6.0 + 0.4 + e.x * 0.01
				ln(p + Vector2.from_angle(a3) * r3 * 0.5, p + Vector2.from_angle(a3) * r3 * 1.5, al(col, 1.0 - t), 3.0 + big2)
			c.draw_circle(p, r3 * 0.5 * (1.0 - t) + 2.0, al(CREAM, 0.9 * (1.0 - t)))
		"hs_blink":
			var to_x = e.get("to_x", e.x) - cam
			var hid = e.get("hid", 0)
			var f3 = 1.0 - t
			var n = 4
			for i in n:
				var u = i / float(n - 1)
				var qx = lerpf(p.x, to_x, u)
				var a4 = f3 * (0.25 + 0.4 * u)
				c.draw_circle(Vector2(qx, 436), 10.0, al(col, a4))
				c.draw_rect(Rect2(qx - 7, 440, 14, 44), al(col, a4 * 0.8))
			ring(Vector2(to_x, 492), 46.0 * ease_out(t), 9.0 * ease_out(t), al(col, f3), 4.0, 18)
			if hid == 2 and not low:
				for i in 6:
					c.draw_colored_polygon(PackedVector2Array([Vector2(p.x - 8 + i * 3.0, 492), Vector2(p.x - 4 + i * 3.0 + sin(clock * 10 + i) * 2, 492 - 26 * f3 - i * 3), Vector2(p.x + 2 + i * 3.0, 492)]), al(EMBER, f3))
			if hid == 5 and not low:
				for i in 5:
					var fx = p.x + (i - 2.0) * 12.0
					ln(Vector2(fx, 480 - 70 * t), Vector2(fx + 4, 480 - 70 * t + 18), al(Color("fff3b8"), f3), 2.4)
		"hs_guard":
			var a5 = 1.0 - t
			c.draw_arc(p + Vector2(0, 0), 38.0, -1.2, 1.2, 10, al(Color("d8e4ee"), a5), 6.0, true)
			c.draw_arc(p + Vector2(0, 0), 44.0 + 10.0 * t, -1.0, 1.0, 10, al(Color("8fa3b2"), a5 * 0.7), 3.0, true)
		"hs_perfect":
			var a6 = 1.0 - t
			ring(p + Vector2(0, 12), 20.0 + 90.0 * ease_out(t), 20.0 + 90.0 * ease_out(t), al(col, a6), 5.0, 26)
			ring(p + Vector2(0, 12), 10.0 + 54.0 * ease_out(t), 10.0 + 54.0 * ease_out(t), al(Color("fff0b8"), a6), 3.0, 22)
			if not low:
				for i in 8:
					var a7 = i * TAU / 8.0
					ln(p + Vector2(0, 12) + Vector2.from_angle(a7) * (30.0 + 70.0 * ease_out(t)), p + Vector2(0, 12) + Vector2.from_angle(a7) * (44.0 + 90.0 * ease_out(t)), al(col, a6), 3.0)
		"hs_nova":
			var r4 = e.get("r", 120.0)
			ring(Vector2(p.x, 492), r4 * ease_out(t), r4 * 0.18 * ease_out(t), al(col, 1.0 - t), 5.0, 28)
			disc(Vector2(p.x, 492), r4 * ease_out(t), r4 * 0.18 * ease_out(t), al(col, 0.18 * (1.0 - t)), 24)

# =============================================================================================
# per-unit marks
# =============================================================================================
func draw_unit_marks(u: Dictionary, x: float, s: float, top: float):
	## x = screen x, s = figure scale, top = height of the figure in px (for icons above the head).
	var y = u.y
	var hy = y - top * s - 22.0
	if u.hero:
		_hero_marks(u, x, y, s)
		return
	if u.get("elite", false):
		ring(Vector2(x, y + 2), 34.0 * s, 8.0 * s, al(GOLD, 0.9), 3.0, 18)
		var cp = Vector2(x, hy + 4)
		c.draw_colored_polygon(PackedVector2Array([cp + Vector2(-12, 6), cp + Vector2(-12, -6), cp + Vector2(-6, 0), cp + Vector2(0, -10), cp + Vector2(6, 0), cp + Vector2(12, -6), cp + Vector2(12, 6)]), INK)
		c.draw_colored_polygon(PackedVector2Array([cp + Vector2(-9, 4), cp + Vector2(-9, -2), cp + Vector2(-5, 1), cp + Vector2(0, -6), cp + Vector2(5, 1), cp + Vector2(9, -2), cp + Vector2(9, 4)]), GOLD)
		hy -= 16.0
	if u.get("stun", 0.0) > 0.0 and not low:
		for i in 3:
			var a = clock * 5.0 + i * TAU / 3.0
			c.draw_colored_polygon(star_pts(Vector2(x + cos(a) * 18.0, hy + 14.0 + sin(a) * 5.0), 5.0, 2.0, 4, a), GOLD)
	if u.get("burn", 0.0) > 0.0:
		for i in 3:
			var fx = x + (i - 1.0) * 11.0 * s
			var h = (14.0 + 6.0 * sin(clock * 11.0 + i * 2.0)) * s
			var by = y - (28.0 + (i % 2) * 14.0) * s
			c.draw_colored_polygon(PackedVector2Array([Vector2(fx - 6, by), Vector2(fx + sin(clock * 8.0 + i) * 2.0, by - h), Vector2(fx + 6, by)]), RUST)
			c.draw_colored_polygon(PackedVector2Array([Vector2(fx - 3, by), Vector2(fx, by - h * 0.6), Vector2(fx + 3, by)]), Color("ffd36b"))
	var tele = u.get("tele", 0.0)
	if tele > 0.0 and u.get("st", "") in ["wind", "fuse"] or u.get("batk", "") != "" and u.get("bst", "") == "tele":
		var pulse = 1.0 + 0.18 * sin(clock * 22.0)
		var ap = Vector2(x, hy - (10.0 if u.get("elite", false) else 0.0))
		c.draw_colored_polygon(PackedVector2Array([ap + Vector2(0, -15) * pulse, ap + Vector2(15, 11) * pulse, ap + Vector2(-15, 11) * pulse]), INK)
		c.draw_colored_polygon(PackedVector2Array([ap + Vector2(0, -10) * pulse, ap + Vector2(10, 8) * pulse, ap + Vector2(-10, 8) * pulse]), RUST if tele < 0.7 else Color("ffd36b"))
		ln(ap + Vector2(0, -4), ap + Vector2(0, 2), INK, 2.6)
		c.draw_circle(ap + Vector2(0, 5.5), 1.8, INK)

func _hero_marks(u: Dictionary, x: float, y: float, s: float):
	var gg = g
	if gg.ink >= HB.INK_FULL and not low:
		var pulse = 0.5 + 0.5 * sin(clock * 6.0)
		ring(Vector2(x, y + 3), 36.0, 8.0, al(GOLD, 0.6 + 0.4 * pulse), 4.0, 20)
		for i in 4:
			var a = clock * 2.0 + i * TAU / 4.0
			c.draw_circle(Vector2(x + cos(a) * 30.0, y - 40.0 + sin(a) * 24.0 - 10.0), 2.2, al(Color("fff3b8"), 0.9))
	if gg.margin_t > 0.0 and not low:
		ring(Vector2(x, y + 3), 28.0, 6.0, al(RUST, 0.9), 3.0, 16)
	if gg.st == "guard" or u.guard > 0.3:
		var f = u.face
		var window = gg.guard_age < gg.parry_window()
		var cx = x + f * 30.0
		c.draw_arc(Vector2(cx, y - 52), 40.0, -1.15 if f > 0 else PI - 1.15, 1.15 if f > 0 else PI + 1.15, 12, al(Color("fff0b8") if window else Color("8fa3b2"), 0.95), 6.0 if window else 4.0, true)
		c.draw_arc(Vector2(cx, y - 52), 46.0, -1.0 if f > 0 else PI - 1.0, 1.0 if f > 0 else PI + 1.0, 12, al(Color("d8e4ee"), 0.4), 3.0, true)
	if gg.st == "air":
		disc(Vector2(x, y + 2), 28.0 * (1.0 - u.alt / 220.0), 6.0, al(GOLD, 0.25), 14)
	if gg.ward:
		# Feather aegis: the next hit is turned aside
		var pw = 0.6 + 0.4 * sin(clock * 5.0)
		c.draw_circle(Vector2(x, y - 48.0), 34.0, al(Color("fff3b8"), 0.12))
		c.draw_arc(Vector2(x, y - 48.0), 34.0, 0, TAU, 22, al(Color("e8d28a"), 0.75 * pw), 3.0, true)
		c.draw_arc(Vector2(x, y - 48.0), 34.0, -0.9, 0.1, 8, al(Color(1, 1, 1), 0.85), 3.0, true)
	if gg.vanish_t > 0.0 and not low:
		for i in 4:
			c.draw_circle(Vector2(x + sin(clock * 3.0 + i * 1.6) * 18.0, y - 20.0 - fposmod(clock * 24.0 + i * 20.0, 70.0)), 4.0, al(Color(0.5, 0.45, 0.7), 0.5))
	if gg.dr_t > 0.0 and not low:
		c.draw_arc(Vector2(x, y - 48.0), 38.0, 0, TAU, 22, al(Color("8fa3b2"), 0.6), 3.0, true)

func star_pts(center: Vector2, r_out: float, r_in: float, n: int, rot: float) -> PackedVector2Array:
	var p = PackedVector2Array()
	for i in n * 2:
		p.append(center + Vector2.from_angle(rot + i * PI / n) * (r_out if i % 2 == 0 else r_in))
	return p
