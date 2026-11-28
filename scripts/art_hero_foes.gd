extends "res://scripts/art_bosses.gd"
## Foes of the Hero Ink Trial (scripts/hero_battle.gd): kind_scrib, kind_brute, kind_quill, kind_fuse, kind_warden
## and boss_blotking. Same local space and pose fields as every other figure (see art_rig.gd). Extra pose fields:
##   broken   warden: shield knocked aside (guard break)
## This is the class art.gd instantiates as `rig`; it sits at the end of the chain so a future engineer can keep
## adding kind_* / boss_* to the earlier files without touching this one.

var broken = false

const PAGE = Color("e9dfc4")
const PAGE_D = Color("c9bd9c")
const GRAPHITE = Color("5b6260")

func _crumple(center: Vector2, r: float, n: int, seed_v: float) -> PackedVector2Array:
	var pts = PackedVector2Array()
	for i in n:
		var a = i * TAU / n + 0.3
		var rr = r * (1.0 if i % 2 == 0 else 0.78) * (0.92 + 0.16 * fposmod(sin(seed_v + i * 12.9898) * 43758.5, 1.0))
		pts.append(center + Vector2(cos(a), sin(a)) * rr)
	return pts

# ---- Scrap Imp: a crumpled paper goblin with a pencil spear -----------------------------------------------------
func kind_scrib():
	skeleton(14.0, 15.0, 11.0, 10.0, 0.0, 1.5)
	var page = fc(PAGE)
	var crease = fc(PAGE_D)
	var r = 11.0
	var skin_c = fc(Color("2d2536"))
	ribbon(hd + Vector2(-4, 7), 22.0, 5, 3.0, 4.0, fc(RUST), 1.2)
	arm(sh + Vector2(-2, 1), sh + Vector2(-8 - sin(ph) * 4.0 * mv, 10.0), skin_c, 4.0, -1.0, 9.0, 9.0)
	legs(4.6, skin_c)
	# crumpled torso
	var c0 = (hip + sh) * 0.5 + Vector2(1, 0)
	pl(_crumple(c0, 13.0, 9, 1.0), page, 2.0)
	ln(c0 + Vector2(-6, -5), c0 + Vector2(3, 1), crease, 1.6)
	ln(c0 + Vector2(-2, 7), c0 + Vector2(6, -3), crease, 1.6)
	ln(c0 + Vector2(4, -8), c0 + Vector2(1, -1), crease, 1.4)
	# scribbled head
	dot(hd, r, page)
	pf([hd + Vector2(-r * 0.9, -r * 0.3), hd + Vector2(-r * 0.5, -r * 1.55), hd + Vector2(-r * 0.05, -r * 0.7)], page)
	ln(hd + Vector2(-r * 0.9, -r * 0.3), hd + Vector2(-r * 0.5, -r * 1.55), ink, 1.6)
	pf([hd + Vector2(r * 0.1, -r * 0.8), hd + Vector2(r * 0.7, -r * 1.6), hd + Vector2(r * 0.95, -r * 0.4)], page)
	ln(hd + Vector2(r * 0.7, -r * 1.6), hd + Vector2(r * 0.95, -r * 0.4), ink, 1.6)
	ln(hd + Vector2(-r * 0.1, -r * 0.2), hd + Vector2(r * 0.8, -r * 0.05), fc(EMBER), 3.0)
	ln(hd + Vector2(r * 0.1, r * 0.42), hd + Vector2(r * 0.35, r * 0.62), ink, 1.6)
	ln(hd + Vector2(r * 0.35, r * 0.62), hd + Vector2(r * 0.6, r * 0.4), ink, 1.6)
	ln(hd + Vector2(r * 0.6, r * 0.4), hd + Vector2(r * 0.85, r * 0.62), ink, 1.6)
	# pencil spear
	var ang = lerp3(-0.22, -0.75, 0.05)
	var d = Vector2.from_angle(ang)
	var n = Vector2(-d.y, d.x)
	var g = sh + Vector2(lerp3(11.0, -6.0, 22.0), lerp3(7.0, 2.0, 9.0))
	var h = arm(sh + Vector2(2, 1), g, skin_c, 4.2, -1.0, 9.0, 9.0)
	var tail = g - d * 16.0
	var tip = g + d * 32.0
	ln(tail, tip, ink, 6.4)
	ln(tail, tip, fc(Color("e6b94a")), 3.8)
	ln(tail + n * 1.4, tip + n * 1.4, fc(Color("f4d37a")), 1.2)
	pf([tip + n * 3.2, tip + d * 12.0, tip - n * 3.2], fc(GRAPHITE))
	pf([tail - d * 5.0 + n * 3.2, tail - d * 5.0 - n * 3.2, tail + n * 3.2, tail - n * 3.2], fc(RUST))
	if swing > 0.1 and not low_fx:
		c.draw_line(g + d * 10.0 - n * 9.0, g + d * 40.0 - n * 9.0, Color(1, 0.9, 0.7, 0.55 * swing * ink.a), 4.0, true)
	hand(h, skin_c)
	a_head = hd + Vector2(0, -r * 1.6)

# ---- Blot Brute: an ink-blot bruiser swinging a rubber stamp ---------------------------------------------------
func kind_brute():
	skeleton(22.0, 34.0, 14.0, 7.0, 0.0, 2.0)
	var blot = fc(Color("463a52"))
	var blot_d = fc(Color("2d2536"))
	var hot = fc(EMBER)
	var wood = fc(Color("8a6140"))
	var r = 14.0
	var drip = sin(tm * 2.0) * 1.5
	# legs and a wide dripping body
	legs(10.0, blot_d)
	var mid = (hip + sh) * 0.5
	pl([hip + Vector2(-17, 6), sh + Vector2(-17, -2), sh + Vector2(-5, -9), sh + Vector2(15, -6), sh + Vector2(24, 4), hip + Vector2(22, 6)], blot, 2.6)
	for i in 4:
		var dx = -13.0 + i * 10.0
		pf([hip + Vector2(dx - 4, 6), hip + Vector2(dx + 4, 6), hip + Vector2(dx, 15 + drip + i % 2 * 5)], blot)
	c.draw_circle(mid + Vector2(5, 2), 9.0, ink)
	c.draw_circle(mid + Vector2(5, 2), 7.0, hot if charge > 0.5 else fc(Color("a0452a")))
	# the stamp: raised on the wind-up, brought down on the strike
	var ang = lerp3(-0.35, -2.05, 0.9)
	var d = Vector2.from_angle(ang)
	var n = Vector2(-d.y, d.x)
	var g = sh + Vector2(lerp3(20.0, -2.0, 36.0), lerp3(8.0, -44.0, 22.0))
	arm(sh + Vector2(-6, 0), g - d * 8.0, blot_d, 9.0, -1.0, 17.0, 17.0)
	ln(g - d * 12.0, g + d * 30.0, ink, 8.0)
	ln(g - d * 12.0, g + d * 30.0, wood, 5.0)
	var sc = g + d * 34.0
	pl([sc + n * 19.0 - d * 9.0, sc + n * 19.0 + d * 9.0, sc - n * 19.0 + d * 9.0, sc - n * 19.0 - d * 9.0], blot_d, 3.0)
	pf([sc + n * 15.0 + d * 8.0, sc + n * 15.0 + d * 12.0, sc - n * 15.0 + d * 12.0, sc - n * 15.0 + d * 8.0], hot if charge > 0.4 else fc(RUST))
	if charge > 0.6 and not low_fx:
		c.draw_circle(sc, 22.0 + charge * 8.0, Color(1.0, 0.5, 0.2, 0.18 + 0.2 * (charge - 0.6)))
	var h1 = arm(sh + Vector2(10, -2), g + d * 6.0, blot, 9.0, -1.0, 17.0, 17.0)
	hand(h1, blot_d)
	# small angry head sunk between the shoulders
	var hp = hd + Vector2(5, 7)
	dot(hp, r, blot_d)
	ln(hp + Vector2(-2, -r * 0.2), hp + Vector2(r * 0.9, -r * 0.05), hot, 4.0)
	ln(hp + Vector2(r * 0.1, r * 0.45), hp + Vector2(r * 0.75, r * 0.45), fc(PAGE), 3.0)
	pf([hp + Vector2(-r * 0.9, -r * 0.5), hp + Vector2(-r * 0.6, -r * 1.5), hp + Vector2(-r * 0.1, -r * 0.8)], fc(PAGE))
	pf([hp + Vector2(r * 0.2, -r * 0.9), hp + Vector2(r * 0.7, -r * 1.6), hp + Vector2(r * 0.9, -r * 0.5)], fc(PAGE))
	a_head = hp + Vector2(0, -r * 1.6)

# ---- Quill Sniper: a hooded archer-scribe aiming a giant quill ---------------------------------------------------
func kind_quill():
	skeleton(32.0, 22.0, 9.5, 9.0, 0.0, -1.5)
	var robe = fc(Color("3b2f45"))
	var robe_l = fc(Color("5c3b4c"))
	var feather = fc(Color("f0e6cf"))
	var hot = fc(EMBER)
	cape(sh + Vector2(-2, -1), 36.0, 18.0, robe, robe_l, 3.0)
	legs(4.6, fc(Color("272d2b")))
	torso(7.5, 9.0, robe)
	ln(sh + Vector2(-4, 2), hip + Vector2(6, 2), robe_l, 3.0)
	dot(hd, 9.5, ink)
	ln(hd + Vector2(1, -2), hd + Vector2(9, -1), hot, 3.0)
	pf([hd + Vector2(-12, 4), hd + Vector2(-12, -5), hd + Vector2(-3, -13), hd + Vector2(7, -11), hd + Vector2(3, -4), hd + Vector2(-3, 1)], robe_l)
	# tall feather plume
	var pts = PackedVector2Array([hd + Vector2(-4, -11), hd + Vector2(-16, -30 + sin(tm * 3.0) * 1.5), hd + Vector2(-3, -24), hd + Vector2(-1, -36 + sin(tm * 3.0 + 1.0) * 1.5), hd + Vector2(3, -20)])
	pl(pts, feather, 1.6)
	# the quill-lance
	var ang = lerp3(-0.1, -0.22, -0.04)
	var d = Vector2.from_angle(ang)
	var n = Vector2(-d.y, d.x)
	var kick = maxf(0.0, sw) * 5.0
	var g = sh + Vector2(15.0 - kick - maxf(0.0, -sw) * 4.0, 9.0)
	var back = g - d * 26.0
	var tip = g + d * 44.0
	var bh = arm(sh + Vector2(-2, 1), g + d * 18.0, robe_l, 4.6)
	ln(back, tip, ink, 6.0)
	ln(back, tip, feather, 3.2)
	pf([back + n * 7.0 + d * 4.0, back - d * 9.0 - n * 1.0, back - n * 7.0 + d * 4.0, back + d * 14.0], feather)
	ln(back + n * 7.0 + d * 4.0, back - d * 9.0, ink, 1.4)
	ln(back - n * 7.0 + d * 4.0, back - d * 9.0, ink, 1.4)
	pf([tip + n * 2.6, tip + d * 11.0, tip - n * 2.6], ink)
	if charge > 0.05:
		c.draw_circle(tip + d * 10.0, 3.0 + charge * 6.0, Color(1.0, 0.6, 0.25, (0.35 + 0.5 * charge) * ink.a))
	hand(bh, robe_l)
	var h = arm(sh + Vector2(3, 1), g, robe, 4.6)
	hand(h, robe_l)
	a_head = hd + Vector2(0, -36)

# ---- Fuse Imp: a lit ink-pot bomb on legs --------------------------------------------------------------------------
func kind_fuse():
	skeleton(9.0, 12.0, 8.0, 9.0, 0.0, 1.0)
	var pot = fc(Color("2d2536"))
	var shine = fc(Color("5c4a68"))
	var heat = clampf(charge, 0.0, 1.0)
	var pulse = 0.5 + 0.5 * sin(tm * (10.0 + heat * 34.0))
	var body = pot.lerp(fc(RUST), heat * (0.35 + 0.65 * pulse))
	var shake = Vector2(sin(tm * 60.0), cos(tm * 53.0)) * heat * 1.6
	legs(4.4, fc(Color("272d2b")))
	var cc = (hip + sh) * 0.5 + Vector2(2, -9) + shake
	c.draw_circle(cc, 18.5, ink)
	c.draw_circle(cc, 16.6, body)
	c.draw_circle(cc + Vector2(-5, -6), 5.0, shine)
	# face
	ln(cc + Vector2(2, -4), cc + Vector2(10, -3), fc(EMBER), 3.4)
	ln(cc + Vector2(-5, -3), cc + Vector2(-1, -4), fc(EMBER), 2.8)
	for i in 3:
		ln(cc + Vector2(1 + i * 4.2, 6), cc + Vector2(3 + i * 4.2, 9), fc(PAGE), 2.2)
	# flailing arms
	var fl = sin(tm * 14.0) * (2.0 + heat * 5.0)
	arm(cc + Vector2(-12, -2), cc + Vector2(-19, -14 + fl), pot, 3.6, -1.0, 7.0, 7.0)
	arm(cc + Vector2(12, -2), cc + Vector2(19, -14 - fl), pot, 3.6, -1.0, 7.0, 7.0)
	# the fuse burns down
	var fl_len = lerpf(22.0, 5.0, heat)
	var base = cc + Vector2(-1, -17)
	var f0 = base + Vector2(-2, -3)
	var f1 = base + Vector2(3, -fl_len * 0.55)
	var f2 = base + Vector2(-2 + sin(tm * 3.0) * 1.5, -fl_len)
	c.draw_polyline(PackedVector2Array([f0, f1, f2]), ink, 4.6, true)
	c.draw_polyline(PackedVector2Array([f0, f1, f2]), fc(Color("d9c08a")), 2.4, true)
	flame(f2 + Vector2(0, 2), 9.0 + heat * 8.0, 7.0 + heat * 4.0, fc(RUST), 0.3)
	flame(f2 + Vector2(0, 2), 6.0 + heat * 5.0, 4.0 + heat * 3.0, fc(Color("ffd36b")), 1.3)
	if heat > 0.2 and not low_fx:
		for i in 4:
			var a = tm * 8.0 + i * 1.6
			c.draw_circle(f2 + Vector2(cos(a), sin(a)) * (7.0 + heat * 8.0), 1.6, Color(1.0, 0.8, 0.3, 0.8 * ink.a))
	a_head = f2 + Vector2(0, -12)

# ---- Tome Warden: a scribe walking behind a book that works as a shield ------------------------------------
func kind_warden():
	skeleton(24.0, 24.0, 10.5, 8.0, 0.0, 1.0)
	var robe = fc(Color("4a3a56"))
	var robe_l = fc(Color("5c3b4c"))
	var leather = fc(Color("7a3d36"))
	var leather_d = fc(Color("4f2724"))
	var gold = fc(GOLD)
	var page = fc(PAGE)
	var r = 10.5
	var bash = maxf(0.0, sw) * 12.0 - maxf(0.0, -sw) * 5.0
	# glowing weak-point glyph on the unprotected back
	var back_c = (hip + sh) * 0.5 + Vector2(-9, 0)
	legs(5.6, fc(Color("272d2b")))
	pl([sh + Vector2(-10, 1), sh + Vector2(9, 1), hip + Vector2(13, 6), hip + Vector2(-14, 6)], robe, 2.4)
	ln(sh + Vector2(-8, 4), hip + Vector2(-10, 6), robe_l, 3.0)
	c.draw_circle(back_c, 5.6, ink)
	c.draw_circle(back_c, 4.2, fc(EMBER) if not broken else fc(Color("ffe08a")))
	ln(back_c + Vector2(-2.4, 0), back_c + Vector2(2.4, 0), ink, 1.2)
	ln(back_c + Vector2(0, -2.4), back_c + Vector2(0, 2.4), ink, 1.2)
	# page-hat head
	dot(hd, r, ink)
	ln(hd + Vector2(1, -2), hd + Vector2(r * 0.9, -1), fc(EMBER), 3.0)
	pl([hd + Vector2(-r - 2, -r * 0.3), hd + Vector2(-2, -r - 15), hd + Vector2(r + 2, -r * 0.3)], page, 1.8)
	ln(hd + Vector2(-r * 0.7, -r * 0.5), hd + Vector2(r * 0.7, -r * 0.5), crease_col(), 1.6)
	# the tome
	var tp = sh + Vector2(21.0 + bash, 10.0)
	var tilt = 0.0
	if broken:
		tilt = 0.55
		tp += Vector2(-6, 12)
	var up = Vector2(sin(tilt), -cos(tilt))
	var side = Vector2(cos(tilt), sin(tilt))
	var hw = 17.0
	var hh = 31.0
	var ar = arm(sh + Vector2(3, 1), tp + Vector2(-6, 2), robe, 5.0)
	pl([tp + side * -hw + up * -hh, tp + side * hw + up * -hh, tp + side * hw + up * hh, tp + side * -hw + up * hh], leather, 3.0)
	pf([tp + side * (hw - 3) + up * (-hh + 3), tp + side * (hw + 4) + up * (-hh + 5), tp + side * (hw + 4) + up * (hh - 3), tp + side * (hw - 3) + up * (hh - 3)], page)
	ln(tp + side * -hw + up * -hh, tp + side * -hw + up * hh, leather_d, 4.0)
	for k in [-1.0, 1.0]:
		for m in [-1.0, 1.0]:
			c.draw_circle(tp + side * hw * k * 0.92 + up * hh * m * 0.92, 2.4, gold)
	c.draw_circle(tp + up * -3.0, 9.0, ink)
	c.draw_circle(tp + up * -3.0, 7.4, gold if not broken else fc(Color("6d5a3a")))
	c.draw_circle(tp + up * -3.0 + side * 1.5, 3.2, ink if not broken else fc(Color("8a7a60")))
	ln(tp + side * -10.0 + up * 16.0, tp + side * 10.0 + up * 16.0, gold, 2.2)
	if broken and not low_fx:
		for i in 3:
			c.draw_circle(tp + Vector2(sin(tm * 6.0 + i * 2.0) * 14.0, -hh - 8.0 + cos(tm * 6.0 + i) * 3.0), 2.4, Color(1.0, 0.9, 0.4, 0.9 * ink.a))
	hand(ar, robe)
	a_head = hd + Vector2(0, -r - 18)

func crease_col() -> Color:
	return fc(PAGE_D)

# =============================================================================================================
# THE BLOTTED KING - a crowned colossus of living ink. Pose comes from `phase` (a string, see hero_battle.gd:
# idle / spear / tide / rain / stomp / summon / exposed / roar / rec) and `phase_f` (0..1 through that phase).
# =============================================================================================================
func boss_blotking():
	var ink_c = fc(Color("2d2536"))
	var ink_l = fc(Color("4a3d57"))
	var plum = fc(Color("5c3b4c"))
	var page = fc(PAGE)
	var gold = fc(GOLD)
	var hot = fc(Color("ff7a3d"))
	var pf_ = phase_f
	var exposed = phase == "exposed"
	var roar = phase == "roar"
	var wind = pf_ if phase in ["spear", "tide", "rain", "stomp", "summon"] else 0.0
	var sway = sin(tm * 1.6) * 2.0
	var slump = 0.0
	if exposed:
		slump = clampf(since_slam * 4.0, 0.0, 1.0) * 8.0 + 8.0
	var rise = 0.0
	var squash = 1.0
	if phase == "stomp":
		rise = sin(clampf(pf_ / 0.85, 0.0, 1.0) * PI * 0.5) * 18.0 if pf_ < 0.85 else 0.0
	if phase == "stomp" and since_slam < 0.25:
		squash = 1.0 - sin(since_slam / 0.25 * PI) * 0.16
	var base = Vector2(sway * 0.5, -rise)
	# ---- melting lower body: a dome with drips along the hem
	var hem = PackedVector2Array()
	var top = PackedVector2Array()
	var n = 9
	for i in n + 1:
		var k = float(i) / n
		var x = lerpf(-44.0, 46.0, k)
		var drip = 6.0 + 9.0 * absf(sin(k * 9.0 + tm * 1.2)) + (6.0 if i % 3 == 1 else 0.0)
		hem.append(base + Vector2(x, -2.0 + drip * 0.0))
		top.append(base + Vector2(x * 0.9, -46.0 * squash - 8.0 * sin(k * PI) + slump * 0.2))
	c.draw_strip(top, hem, ink_c)
	c.draw_polyline(top, ink, 3.0, true)
	for i in 6:
		var dx = -36.0 + i * 15.0
		var dl = 8.0 + 8.0 * absf(sin(tm * 1.1 + i * 1.7))
		pf([base + Vector2(dx - 5, -3), base + Vector2(dx + 5, -3), base + Vector2(dx + 1, dl * 0.5 + 2)], ink_c)
		c.draw_circle(base + Vector2(dx + 1, dl * 0.5 + 3), 2.6, ink_c)
	# ---- torso
	var tc = base + Vector2(2 + sway * 0.5, -66.0 * squash + slump * 0.5)
	var torso_pts = [tc + Vector2(-36, 26), tc + Vector2(-40, -6), tc + Vector2(-26, -30), tc + Vector2(0, -38), tc + Vector2(28, -30), tc + Vector2(42, -4), tc + Vector2(36, 26)]
	pl(torso_pts, ink_c, 3.0)
	pf([tc + Vector2(-20, -20), tc + Vector2(0, -30), tc + Vector2(18, -20), tc + Vector2(0, -8)], ink_l)
	# glowing core, dims when exposed shows a cracked page
	var core = tc + Vector2(2, 6)
	c.draw_circle(core, 13.0, ink)
	c.draw_circle(core, 10.5, hot if not exposed else fc(Color("ffe08a")))
	c.draw_circle(core, 5.0, fc(Color("fff0b8")))
	if exposed and not low_fx:
		for i in 8:
			var a = i * TAU / 8.0 + tm * 1.4
			ln(core + Vector2.from_angle(a) * 14.0, core + Vector2.from_angle(a) * (20.0 + 4.0 * sin(tm * 6.0 + i)), hot, 2.6)
	# ---- head with a crown of quills
	var hp = tc + Vector2(8 + (4.0 if exposed else 0.0), -50.0 + (10.0 if exposed else 0.0) - (4.0 if roar else 0.0))
	var hr = 17.0
	dot(hp, hr, ink_c)
	pf([hp + Vector2(-hr, 2), hp + Vector2(-hr * 0.7, -hr * 0.9), hp + Vector2(hr * 0.7, -hr * 0.9), hp + Vector2(hr, 2)], ink_l)
	var eye_hot = fc(Color("ff9a4d")) if not exposed else fc(Color("8a6a4a"))
	ln(hp + Vector2(-2, -4), hp + Vector2(hr * 0.95, -2), ink, 7.0)
	ln(hp + Vector2(0, -4), hp + Vector2(hr * 0.9, -2), eye_hot, 3.8)
	# jagged paper grin
	var mouth_open = 5.0 if roar else (2.0 + wind * 3.0)
	pf([hp + Vector2(-2, 7), hp + Vector2(hr * 0.9, 6), hp + Vector2(hr * 0.7, 8 + mouth_open), hp + Vector2(1, 9 + mouth_open)], ink)
	for i in 4:
		var tx = 1.0 + i * 3.6
		pf([hp + Vector2(tx, 7), hp + Vector2(tx + 3, 7), hp + Vector2(tx + 1.5, 11.0)], page)
	if not exposed:
		for i in 5:
			var a = -2.55 + i * 0.42
			var tipq = hp + Vector2(cos(a), sin(a)) * (30.0 + (6.0 if i % 2 == 0 else 0.0)) + Vector2(0, -4.0 + sin(tm * 2.0 + i) * 1.5)
			pf([hp + Vector2.from_angle(a - 0.22) * 15.0, tipq, hp + Vector2.from_angle(a + 0.22) * 15.0], page)
			ln(hp + Vector2.from_angle(a) * 15.0, tipq, ink, 1.6)
		ln(hp + Vector2(-16, -12), hp + Vector2(16, -12), gold, 4.0)
	else:
		# the crown has slipped off and spins on the floor; dizzy stars circle the head
		var cp = Vector2(-60, -6)
		ln(cp + Vector2(-14, 0), cp + Vector2(14, 0), gold, 4.0)
		for i in 4:
			pf([cp + Vector2(-12 + i * 8, 0), cp + Vector2(-8 + i * 8, -14), cp + Vector2(-4 + i * 8, 0)], page)
		if not low_fx:
			for i in 3:
				var a2 = tm * 4.0 + i * TAU / 3.0
				c.draw_colored_polygon(star_pts(hp + Vector2(cos(a2) * 24.0, -26.0 + sin(a2) * 6.0), 5.0, 2.0, 4, a2), gold)
	# ---- the quill-scepter arm (front) and the casting arm (back)
	var sh_f = tc + Vector2(24, -18)
	var sh_b = tc + Vector2(-26, -18)
	var sc_ang = -1.25
	var hand_f = sh_f + Vector2(38, 10)
	var hand_b = sh_b + Vector2(-18, 12)
	match phase:
		"spear":
			var up = clampf(pf_ / 0.7, 0.0, 1.0)
			sc_ang = lerpf(-1.25, -1.9, up)
			hand_f = sh_f + Vector2(lerpf(38, 16, up), lerpf(10, -46, up))
			if pf_ > 0.78:
				var dn = clampf((pf_ - 0.78) / 0.12, 0.0, 1.0)
				sc_ang = lerpf(-1.9, 0.9, dn)
				hand_f = sh_f + Vector2(lerpf(16, 72, dn), lerpf(-46, 18, dn))
			hand_b = sh_b + Vector2(-12, -14 * up)
		"tide":
			var pull = clampf(pf_ / 0.5, 0.0, 1.0)
			sc_ang = lerpf(-1.25, -2.4, pull)
			hand_f = sh_f + Vector2(lerpf(38, -30, pull), lerpf(10, -40, pull))
			hand_b = sh_b + Vector2(lerpf(-18, -44, pull), lerpf(12, -34, pull))
			if since_slam < 0.4:
				var th = 1.0 - since_slam / 0.4
				hand_f = sh_f + Vector2(lerpf(46, -30, th), lerpf(18, -40, th))
				hand_b = sh_b + Vector2(lerpf(52, -44, th), lerpf(18, -34, th))
				sc_ang = lerpf(0.2, -2.4, th)
		"rain":
			var raise = clampf(pf_ / 0.35, 0.0, 1.0)
			hand_f = sh_f + Vector2(14, lerpf(10, -58, raise) + sin(tm * 9.0) * 3.0 * raise)
			hand_b = sh_b + Vector2(-14, lerpf(12, -58, raise) + sin(tm * 9.0 + 1.0) * 3.0 * raise)
			sc_ang = -1.7
		"summon":
			var up2 = clampf(pf_ / 0.5, 0.0, 1.0)
			hand_f = sh_f + Vector2(10, lerpf(10, -56, up2))
			hand_b = sh_b + Vector2(-10, lerpf(12, -56, up2))
			sc_ang = -1.6
		"stomp":
			var lift = clampf(pf_ / 0.85, 0.0, 1.0)
			hand_f = sh_f + Vector2(12, lerpf(10, -64, lift))
			hand_b = sh_b + Vector2(-12, lerpf(12, -64, lift))
			sc_ang = -1.65
			if since_slam < 0.3:
				hand_f = sh_f + Vector2(40, 30)
				hand_b = sh_b + Vector2(-28, 30)
				sc_ang = 0.8
		"exposed":
			hand_f = sh_f + Vector2(24, 36)
			hand_b = sh_b + Vector2(-22, 38)
			sc_ang = 1.0
		"roar":
			hand_f = sh_f + Vector2(36, -28 + sin(tm * 30.0) * 2.0)
			hand_b = sh_b + Vector2(-36, -28 + cos(tm * 30.0) * 2.0)
			sc_ang = -0.8
	arm(sh_b, hand_b, ink_l, 13.0, 1.0, 26.0, 26.0)
	hand(hand_b, ink_l)
	var d = Vector2.from_angle(sc_ang)
	var nn = Vector2(-d.y, d.x)
	var staff_a = hand_f - d * 28.0
	var staff_b = hand_f + d * 52.0
	arm(sh_f, hand_f, plum, 13.0, 1.0, 26.0, 26.0)
	ln(staff_a, staff_b, ink, 9.0)
	ln(staff_a, staff_b, page, 5.0)
	var tip = staff_b + d * 22.0
	pf([staff_b + nn * 7.0, tip, staff_b - nn * 7.0], ink)
	pf([staff_b + nn * 4.0, tip - d * 3.0, staff_b - nn * 4.0], hot if phase in ["spear", "roar"] and wind > 0.3 or phase == "roar" else fc(Color("c9bd9c")))
	for i in 3:
		pf([staff_a + d * (6.0 + i * 7.0), staff_a + d * (6.0 + i * 7.0) + nn * 11.0 - d * 5.0, staff_a + d * (10.0 + i * 7.0)], page)
	hand(hand_f, plum)
	# charge-up glows
	if not low_fx and not exposed:
		if phase in ["tide", "rain", "summon", "stomp"] and wind > 0.05:
			c.draw_circle(tc + Vector2(0, -20), 34.0 + wind * 26.0, Color(0.55, 0.3, 0.8, 0.10 + 0.14 * wind))
		if phase == "spear" and wind > 0.05:
			c.draw_circle(tip, 10.0 + wind * 10.0, Color(1.0, 0.55, 0.25, 0.25 + 0.35 * wind))
	# stomp / tide dust at the feet
	if phase in ["stomp", "tide"] and since_slam < 0.5 and not low_fx:
		var f = since_slam / 0.5
		for i in 6:
			c.draw_circle(Vector2(slam_dx * 0.4 + (i - 2.5) * 20.0 * (0.5 + f), -4.0 - f * (6 + i * 3)), 6.0 + f * 9.0, Color(0.16, 0.14, 0.2, (1.0 - f) * 0.5))
	a_head = hp + Vector2(0, -42)
	a_sh = sh_f
	a_back = sh_b
