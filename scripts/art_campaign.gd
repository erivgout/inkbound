extends "res://scripts/art_hero_foes.gd"
## Campaign foes (stages 7+), their structures, the supply wagon and the six region bosses.
## Leaf of the figure chain: art.gd instantiates THIS class as `rig`. Same local space and pose fields as every other
## figure (art_rig.gd): feet at (0,0), +x forward, ~90 tall.
## Extra pose fields written by art.gd for data-driven bosses (battle.gd / campaign_data.gd BOSSES):
##   phase   "shield" | "windup" | "exposed" | "dive" | "crystal"   (the state's icon: closed / telegraphing / vulnerable ...)
##   phase_f 0..1 progress through the state     since_slam  seconds since the last strike landed
##   bs      the state id ("flame", "horn", "slam" ...)   bp   0-based boss phase (rage level)
## ADD A FOE   func kind_<art kind>() below, then a FOES entry in campaign_data.gd.
## ADD A BOSS  func boss_<boss_kind>() below, then a BOSSES entry in campaign_data.gd (+ BOSS_SCALE / BOSS_HEIGHT in art.gd).

var bs = ""
var bp = 0

const BARK = Color("5b4636")
const BARK_L = Color("7d614a")
const THORN = Color("6f8f45")
const THORN_D = Color("3f5230")
const LAVA = Color("ff7a3d")
const ASH = Color("3a3238")
const FROST = Color("cfeaf4")
const FROST_D = Color("86b9d0")
const WARD = Color("8a6fd6")
const WARD_L = Color("cdbdf7")
const INKB = Color("2b3358")
const INKB_L = Color("4a5a92")

func _hover(amount: float) -> float:
	return sin(tm * 2.2) * amount

# =============================================================================================
# Bramble Frontier
# =============================================================================================
func kind_hog():
	var gait = sin(ph)
	var bob = absf(cos(ph)) * 2.5 * mv + sin(tm * 2.4) * 0.6
	var lunge = maxf(sw, 0.0) * 10.0 + minf(sw, 0.0) * 5.0
	var hide = fc(Color("6b4a55"))
	var hide_d = fc(PLUM_D)
	var spike = fc(BONE)
	for k in 4:
		var lx = [-24.0, -13.0, 12.0, 23.0][k]
		var sp = gait * (1.0 if k % 2 == 0 else -1.0) * 7.0 * mv
		var foot = Vector2(lx + sp, -maxf(0.0, (cos(ph) if k % 2 == 0 else -cos(ph))) * 5.0 * mv)
		limb(Vector2(lx, -20.0 - bob), foot, 6.0, hide_d if k % 2 == 1 else hide)
		c.draw_line(foot + Vector2(-3, 0), foot + Vector2(4, 0), ink, 3.0, true)
	ln(Vector2(-33, -30 - bob), Vector2(-42, -36 - bob + sin(tm * 6.0) * 2.0), hide_d, 3.5)
	pl([Vector2(-34, -26 - bob), Vector2(-26, -42 - bob), Vector2(0, -48 - bob), Vector2(22, -44 - bob), Vector2(36, -32 - bob), Vector2(30, -15 - bob), Vector2(-30, -15 - bob)], hide, 2.4)
	for i in 7:
		var x0 = -26.0 + i * 8.5
		var y0 = -45.0 - bob + absf(i - 3.0) * 1.6
		pf([Vector2(x0 - 3.5, y0 + 2), Vector2(x0 + sin(tm * 2.0 + i) * 0.6, y0 - 13.0 - (i % 2) * 4.0), Vector2(x0 + 3.5, y0 + 2)], spike if i % 2 == 0 else fc(RUST))
	for i in 3:
		ln(Vector2(-14.0 + i * 14.0, -26 - bob), Vector2(-9.0 + i * 14.0, -18 - bob), hide_d, 1.6)
	var hp = Vector2(34.0 + lunge, -30.0 - bob - hitf * 2.0)
	pl([hp + Vector2(-6, -12), hp + Vector2(8, -12), hp + Vector2(22, -2), hp + Vector2(23, 7), hp + Vector2(2, 10), hp + Vector2(-8, 4)], hide, 2.2)
	pf([hp + Vector2(2, 4), hp + Vector2(10, -4), hp + Vector2(16, 6)], spike)
	pf([hp + Vector2(10, 5), hp + Vector2(15, -6), hp + Vector2(19, 6)], spike)
	pf([hp + Vector2(-4, -12), hp + Vector2(-8, -22), hp + Vector2(2, -13)], hide_d)
	c.draw_circle(hp + Vector2(18, 2), 2.6, ink)
	ln(hp + Vector2(3, -6), hp + Vector2(10, -5), fc(EMBER), 2.8)
	a_head = hp + Vector2(0, -20)
	a_sh = Vector2(0, -44)

func kind_thorn():
	skeleton(28.0, 22.0, 10.5, 9.0)
	var r = 10.5
	var robe = fc(Color("46513a"))
	var vine = fc(THORN)
	legs(5.0, fc(Color("2d3a28")))
	arm(sh + Vector2(-2, 1), sh + Vector2(-8 - sin(ph) * 4.0 * mv, 12.0), robe)
	torso(9.0, 12.0, robe)
	for i in 4:
		var y0 = lerpf(hip.y, sh.y, 0.2 + i * 0.2)
		ln(Vector2(hip.x - 7, y0), Vector2(hip.x + 8, y0 + (4 if i % 2 == 0 else -4)), vine, 2.2)
		pf([Vector2(hip.x - 6 + i * 4, y0), Vector2(hip.x - 4 + i * 4, y0 - 5), Vector2(hip.x - 2 + i * 4, y0)], fc(BONE))
	face(r)
	pl([hd + Vector2(-r - 1, r * 0.6), hd + Vector2(-r * 1.1, -r * 0.6), hd + Vector2(-r * 0.2, -r * 1.35), hd + Vector2(r * 0.9, -r * 0.8), hd + Vector2(r * 0.1, -r * 0.3), hd + Vector2(-r * 0.4, r * 0.4)], robe, 2.0)
	ln(hd + Vector2(r * 0.1, -r * 0.2), hd + Vector2(r * 0.8, -r * 0.08), fc(EMBER), 2.6)
	var hand_p = sh + Vector2(lerp3(14.0, -4.0, 22.0), lerp3(-2.0, -30.0, -6.0))
	var h = arm(sh + Vector2(2, 1), hand_p, robe)
	var ball = h + Vector2(4.0 + maxf(sw, 0.0) * 8.0, -9.0 + minf(sw, 0.0) * -4.0)
	if sw < 0.55:
		ln(h, ball, fc(BONE), 1.6)
		c.draw_colored_polygon(star_pts(ball, 7.0, 3.4, 7, tm * 1.5), vine)
		c.draw_circle(ball, 3.0, fc(THORN_D))
	hand(h, light)
	a_head = hd + Vector2(0, -r * 1.4)

func kind_nest():
	var pulse = 1.0 - rec if rec > 0.0 else 0.0
	var br = 1.0 + 0.04 * sin(tm * 3.0) + pulse * 0.12 + hitf * 0.05
	var leaf = fc(THORN_D)
	var pod = fc(Color("55703a"))
	for i in 9:
		var a = -PI + 0.35 + i * 0.28
		ln(Vector2(cos(a) * 14.0, -2.0), Vector2(cos(a) * 44.0 * 1.0, sin(a) * 10.0 - 2.0), leaf, 4.0)
	pf([Vector2(-44, 0), Vector2(-30, -16), Vector2(30, -16), Vector2(44, 0)], fc(Color("4a3a2c")))
	c.draw_circle(Vector2(0, -42), 29.0 * br, ink)
	c.draw_circle(Vector2(0, -42), 27.0 * br, pod)
	for i in 10:
		var a2 = -PI + 0.25 + i * (PI - 0.5) / 9.0
		var p0 = Vector2(0, -42) + Vector2.from_angle(a2) * 26.0 * br
		var p1 = Vector2(0, -42) + Vector2.from_angle(a2) * (40.0 + (i % 2) * 6.0) * br
		pl([p0 + Vector2(-3, 0), p1, p0 + Vector2(3, 0)], fc(BONE), 1.4)
	for sx in [-1.0, 1.0]:
		pl([Vector2(sx * 12.0 - 5, -48), Vector2(sx * 12.0 + 5, -48), Vector2(sx * 12.0, -38)], ink, 0)
		ln(Vector2(sx * 12.0 - 4, -46), Vector2(sx * 12.0 + 4, -46), fc(EMBER), 2.4)
	c.draw_arc(Vector2(0, -28), 9.0, PI + 0.3, TAU - 0.3, 8, ink, 3.0, true)
	if pulse > 0.0 and not low_fx:
		c.draw_circle(Vector2(0, -42), 34.0 + pulse * 16.0, Color(0.62, 0.78, 0.35, 0.25 * pulse))
	a_head = Vector2(0, -88)

# =============================================================================================
# Ashen March
# =============================================================================================
func kind_ember():
	skeleton(12.0, 13.0, 9.0, 11.0, 0.0, 2.0)
	var body = fc(Color("4a2f3a"))
	var glow = fc(LAVA)
	var pulse = 0.5 + 0.5 * sin(tm * 14.0)
	c.draw_circle((hip + sh) * 0.5 + Vector2(1, -3), 17.0 + pulse * 3.0, Color(1.0, 0.45, 0.2, (0.16 + 0.1 * pulse) * ink.a))
	legs(4.4, ink)
	pl([hip + Vector2(-10, 2), hip + Vector2(-12, -10), sh + Vector2(-6, -2), sh + Vector2(8, -2), hip + Vector2(12, -10), hip + Vector2(10, 2)], body, 2.2)
	ln(hip + Vector2(-5, -6), hip + Vector2(0, -12), glow, 2.0)
	ln(hip + Vector2(0, -12), hip + Vector2(6, -5), glow, 2.0)
	dot(hd, 9.0, body)
	ln(hd + Vector2(1, -2), hd + Vector2(8, -1), fc(EMBER), 3.0)
	var top = hd + Vector2(-1, -9)
	var tip = top + Vector2(3 + sin(tm * 9.0) * 2.0, -12.0)
	ln(top, tip, ink, 2.6)
	c.draw_circle(tip, 3.6 + pulse * 1.6, fc(EMBER))
	c.draw_circle(tip, 1.8, fc(Color("fff0b8")))
	arm(sh + Vector2(2, 1), sh + Vector2(10 + sin(ph) * 3.0 * mv, 5.0 - cos(ph) * 3.0 * mv), body, 3.6, -1.0, 8.0, 8.0)
	a_head = hd + Vector2(0, -14)

func kind_saboteur():
	skeleton(26.0, 20.0, 10.0, 15.0, 4.0, 5.0)
	var r = 10.0
	var cloak = fc(Color("3b2f3a"))
	var keg = fc(Color("8a5a3c"))
	var band = fc(Color("c9a46a"))
	var pulse = 0.5 + 0.5 * sin(tm * 12.0)
	legs(5.0, ink)
	# powder keg strapped to the back, fuse burning
	var kc = sh + Vector2(-12, 7)
	pl([kc + Vector2(-9, -11), kc + Vector2(9, -11), kc + Vector2(11, 0), kc + Vector2(9, 11), kc + Vector2(-9, 11), kc + Vector2(-11, 0)], keg, 2.2)
	ln(kc + Vector2(-9, -4), kc + Vector2(9, -4), band, 2.0)
	ln(kc + Vector2(-9, 4), kc + Vector2(9, 4), band, 2.0)
	var fuse = kc + Vector2(2, -12)
	var tip = fuse + Vector2(-4 + sin(tm * 9.0) * 2.0, -10)
	ln(fuse, tip, ink, 2.0)
	c.draw_circle(tip, 3.4 + pulse * 1.4, fc(EMBER))
	c.draw_circle(tip, 1.6, fc(Color("fff0b8")))
	arm(sh + Vector2(-2, 1), sh + Vector2(-6 - sin(ph) * 7.0 * mv, 12.0), cloak)
	torso(7.0, 8.5, cloak)
	ln(hip + Vector2(-8, -4), hip + Vector2(8, -4), fc(RUST), 3.0)
	face(r)
	pl([hd + Vector2(-r - 2, r * 0.5), hd + Vector2(-r - 3, -r * 0.5), hd + Vector2(-r * 0.3, -r - 3.5), hd + Vector2(r * 0.9, -r * 0.65), hd + Vector2(r * 0.2, -r * 0.4), hd + Vector2(-r * 0.4, -r * 0.1)], cloak, 2.0)
	ln(hd + Vector2(r * 0.15, -r * 0.2), hd + Vector2(r * 0.85, -r * 0.12), fc(EMBER), 2.4)
	arm(sh + Vector2(2, 1), sh + Vector2(10 + sin(ph) * 7.0 * mv, 8.0 - cos(ph) * 4.0 * mv), cloak)
	a_head = hd + Vector2(0, -r * 1.5)
	a_sh = sh

func kind_slag():
	var st = sin(ph)
	var lift_a = maxf(0.0, cos(ph)) * 6.0 * mv
	var lift_b = maxf(0.0, -cos(ph)) * 6.0 * mv
	var yb = -absf(cos(ph)) * 2.0 * mv - sin(tm * 2.0) * 0.6
	var rock = fc(Color("4a4048"))
	var rock_d = fc(Color("2d262d"))
	var lava = fc(LAVA)
	var body = Vector2(st * 2.0 * mv + sw * 4.0 - hitf * 4.0, -50.0 + yb)
	pl([Vector2(-17 + st * 4 * mv, -lift_b), Vector2(-4 + st * 4 * mv, -lift_b), Vector2(-4, -30 + yb), Vector2(-17, -31 + yb)], rock_d, 2.2)
	pl([Vector2(4 - st * 4 * mv, -lift_a), Vector2(18 - st * 4 * mv, -lift_a), Vector2(17, -31 + yb), Vector2(4, -30 + yb)], rock, 2.2)
	var fist_b = Vector2(-22.0, -26.0) + Vector2(0, yb)
	var sh_b = body + Vector2(-20, -10)
	limb3(sh_b, ik(sh_b, fist_b, 18.0, 18.0, -1.0), fist_b, 10.0, rock_d)
	dot(fist_b, 8.5, rock_d)
	pl([body + Vector2(-22, 2), body + Vector2(-17, -18), body + Vector2(-4, -25), body + Vector2(12, -24), body + Vector2(22, -14), body + Vector2(22, 4), body + Vector2(14, 18), body + Vector2(-14, 18)], rock, 2.4)
	for seg in [[Vector2(-12, -12), Vector2(-4, -2)], [Vector2(-4, -2), Vector2(-10, 10)], [Vector2(8, -14), Vector2(12, -2)], [Vector2(12, -2), Vector2(6, 8)]]:
		ln(body + seg[0], body + seg[1], lava, 2.4)
	dot(sh_b, 9.0, rock_d)
	var hdp = body + Vector2(3.0 + sw * 2.0, -31.0)
	pl([hdp + Vector2(-8, 5), hdp + Vector2(-7, -5), hdp + Vector2(0, -9), hdp + Vector2(8, -5), hdp + Vector2(9, 5)], rock, 2.0)
	ln(hdp + Vector2(1, -1), hdp + Vector2(9, -1), lava, 3.0)
	var sh_f = body + Vector2(20, -10)
	var fist_f = Vector2(lerp3(24.0, 6.0, 36.0), lerp3(-28.0, -92.0, -8.0)) + Vector2(0, yb)
	dot(sh_f, 9.5, rock)
	limb3(sh_f, ik(sh_f, fist_f, 22.0, 22.0, -1.0), fist_f, 11.0, rock)
	dot(fist_f, 10.0, rock)
	c.draw_circle(fist_f, 4.0, lava)
	if not low_fx:
		for i in 3:
			var k = fposmod(tm * 1.1 + i * 0.33, 1.0)
			c.draw_circle(body + Vector2(-10 + i * 10, 18 + k * 22), 2.4 * (1.0 - k) + 0.8, Color(1.0, 0.5, 0.2, 0.85 * (1.0 - k) * ink.a))
	a_head = hdp + Vector2(0, -10)
	a_sh = sh_f

# =============================================================================================
# Frostfold Pass
# =============================================================================================
func kind_rime():
	var hov = -3.0 + sin(tm * 2.2) * 2.0
	skeleton(30.0, 22.0, 10.5, 7.0, 0.0, 0.0, 0.0)
	var shp = Vector2(lean * 0.6, -52.0 + hov)
	var hdp = shp + Vector2(1.5 - hitf * 3.0, -12.0)
	var robe = fc(Color("4b4a72"))
	var trim_c = fc(FROST)
	var cast_k = maxf(charge, 0.0)
	pl([shp + Vector2(-8, 0), shp + Vector2(8, 0), Vector2(19, -1 + hov * 0.3), Vector2(-19, -1 + hov * 0.3)], robe, 2.2)
	ln(Vector2(-19, -2 + hov * 0.3), Vector2(19, -2 + hov * 0.3), trim_c, 3.0)
	for i in 3:
		pf([Vector2(-8 + i * 7, -8 - i % 2 * 12), Vector2(-5 + i * 7, -16 - i % 2 * 12), Vector2(-2 + i * 7, -8 - i % 2 * 12)], trim_c)
	arm(shp + Vector2(-2, 1), shp + Vector2(-9, 12), robe)
	pf([shp + Vector2(-8, 0), shp + Vector2(-13, -15), shp + Vector2(-3, -4)], robe)
	pf([shp + Vector2(8, 0), shp + Vector2(11, -13), shp + Vector2(3, -4)], robe)
	var saved = hd
	hd = hdp
	face(10.5)
	hd = saved
	pl([hdp + Vector2(-11, 3), hdp + Vector2(-10, -7), hdp + Vector2(-1, -15), hdp + Vector2(9, -7), hdp + Vector2(7, -2), hdp + Vector2(-3, -5), hdp + Vector2(-7, 3)], robe, 1.8)
	for i in 3:
		pf([hdp + Vector2(-8 + i * 6, -9), hdp + Vector2(-6 + i * 6, -17 - i % 2 * 4), hdp + Vector2(-4 + i * 6, -9)], trim_c)
	var h = shp + Vector2(15, 10)
	var d = Vector2.from_angle(lerp3(-1.5, -1.9, -0.7))
	var top = h + d * 40.0
	var hh = arm(shp + Vector2(2, 1), h, robe)
	ln(h - d * 28.0, top, ink, 5.0)
	ln(h - d * 28.0, top, fc(Color("9bb5c4")), 2.6)
	var gem = top + d * 7.0
	pl([gem + Vector2(0, -12 - cast_k * 4), gem + Vector2(8, -1), gem + Vector2(0, 11), gem + Vector2(-8, -1)], fc(ICE).lerp(Color.WHITE, cast_k * 0.6), 2.0)
	ln(gem + Vector2(0, -10), gem + Vector2(0, 9), trim_c, 1.4)
	if not low_fx:
		for i in 3:
			var a = tm * 2.0 + i * TAU / 3.0
			var rr = lerpf(20.0, 9.0, cast_k)
			c.draw_colored_polygon(star_pts(gem + Vector2(cos(a) * rr, sin(a) * rr * 0.5), 3.4, 1.4, 4, a), fc(ICE))
	hand(hh, light)
	a_head = hdp + Vector2(0, -16)
	a_sh = shp

func kind_glacier():
	skeleton(24.0, 28.0, 12.0, 6.0, 0.0, 2.0)
	var plate = fc(Color("4e4d6c"))
	var ice = fc(Color("a7d4e6"))
	var ice_l = fc(FROST)
	legs(8.0, fc(Color("33324a")))
	arm(sh + Vector2(-2, 1), sh + Vector2(-9, 13), plate, 6.0, -1.0, 13.0, 13.0)
	torso(13.0, 16.0, plate, 4.0)
	for sx in [-1.0, 1.0]:
		var pc = sh + Vector2(sx * 15.0, 2.0)
		dot(pc, 8.0, ice)
		pf([pc + Vector2(-4, -6), pc + Vector2(sx * 2.0, -19), pc + Vector2(4, -6)], ice_l)
	face(12.0)
	pl([hd + Vector2(-13, 6), hd + Vector2(-13, -6), hd + Vector2(-5, -15), hd + Vector2(8, -13), hd + Vector2(13, -4), hd + Vector2(4, -1), hd + Vector2(-5, 4)], plate, 2.2)
	ln(hd + Vector2(2, -3), hd + Vector2(12, -2), fc(EMBER), 2.8)
	for i in 3:
		pf([hd + Vector2(-9 + i * 7, -13), hd + Vector2(-7 + i * 7, -23 - (i % 2) * 5), hd + Vector2(-4 + i * 7, -13)], ice_l)
	var sx2 = 24.0 + maxf(sw, 0.0) * 9.0 - maxf(-sw, 0.0) * 3.0
	var sc = Vector2(sx2, -42.0)
	pl([sc + Vector2(-12, -34), sc + Vector2(12, -30), sc + Vector2(14, 22), sc + Vector2(-2, 36), sc + Vector2(-13, 20)], ice, 2.8)
	ln(sc + Vector2(-6, -26), sc + Vector2(6, -22), ice_l, 3.0)
	ln(sc + Vector2(-5, -10), sc + Vector2(6, 22), ice_l, 1.6)
	ln(sc + Vector2(0, -22), sc + Vector2(0, 26), fc(FROST_D), 1.4)
	hand(arm(sh + Vector2(3, 1), sc + Vector2(-8, -2), plate, 6.0, -1.0, 13.0, 13.0), light)
	if not low_fx:
		for i in 4:
			var a = tm * 0.9 + i * TAU / 4.0
			c.draw_circle(Vector2(cos(a) * 30.0, -36.0 + sin(a) * 26.0), 1.9, Color(0.85, 0.95, 1.0, 0.8 * ink.a))
	a_head = hd + Vector2(0, -24)

func kind_crystal():
	var glow = 0.5 + 0.5 * sin(tm * 3.0)
	var col = fc(Color("9fd3e6"))
	var col_l = fc(FROST)
	var col_d = fc(FROST_D)
	pf([Vector2(-34, 0), Vector2(-20, -9), Vector2(24, -9), Vector2(36, 0)], fc(Color("dfeef3")))
	pl([Vector2(-22, -6), Vector2(-14, -52), Vector2(-5, -8)], col_d, 2.2)
	pl([Vector2(14, -6), Vector2(22, -42), Vector2(28, -6)], col_d, 2.2)
	pl([Vector2(-12, -4), Vector2(0, -84 - glow * 3.0), Vector2(14, -4)], col, 2.6)
	pf([Vector2(-4, -8), Vector2(0, -78), Vector2(4, -8)], col_l)
	ln(Vector2(-6, -20), Vector2(1, -44), col_l, 1.6)
	if not low_fx:
		c.draw_circle(Vector2(0, -42), 30.0 + glow * 4.0, Color(0.65, 0.88, 1.0, 0.16 * ink.a))
		for i in 3:
			var a = tm * 1.4 + i * TAU / 3.0
			c.draw_colored_polygon(star_pts(Vector2(cos(a) * 30.0, -44.0 + sin(a) * 14.0), 3.4, 1.3, 4, a), col_l)
	a_head = Vector2(0, -90)

# =============================================================================================
# Hollow Citadel
# =============================================================================================
func kind_pylon():
	var glow = 0.5 + 0.5 * sin(tm * 2.6)
	var stone = fc(Color("4a4256"))
	var stone_l = fc(Color("6b6180"))
	var rune = fc(WARD_L)
	pf([Vector2(-30, 0), Vector2(-20, -12), Vector2(20, -12), Vector2(30, 0)], fc(Color("332c3d")))
	pl([Vector2(-15, -10), Vector2(-9, -92), Vector2(9, -92), Vector2(15, -10)], stone, 2.6)
	pf([Vector2(-15, -10), Vector2(-9, -92), Vector2(-2, -92), Vector2(-4, -10)], stone_l)
	for i in 4:
		var y0 = -22.0 - i * 16.0
		ln(Vector2(-6, y0), Vector2(6, y0 - 4), rune, 2.0)
		ln(Vector2(6, y0 - 4), Vector2(-2, y0 - 10), rune, 2.0)
	var top = Vector2(0, -112 + sin(tm * 2.0) * 3.0)
	var rot = tm * 1.4
	pl([top + Vector2(0, -15), top + Vector2(11, 0), top + Vector2(0, 15), top + Vector2(-11, 0)], fc(WARD), 2.2)
	ln(top + Vector2(0, -12), top + Vector2(0, 12), rune, 1.6)
	if not low_fx:
		c.draw_circle(top, 24.0 + glow * 4.0, Color(0.6, 0.45, 0.95, 0.18 * ink.a))
		for i in 3:
			var a = rot + i * TAU / 3.0
			c.draw_colored_polygon(star_pts(top + Vector2(cos(a) * 26.0, sin(a) * 9.0), 3.4, 1.4, 4, a), rune)
	a_head = Vector2(0, -128)

func kind_hknight():
	skeleton(33.0, 26.0, 11.0, 9.0, 0.0, 1.0)
	var plate = fc(Color("4d4863"))
	var plate_l = fc(Color("77709a"))
	var flame = fc(WARD_L)
	var r = 11.0
	legs(7.0, fc(Color("35314a")))
	for k in [kn_b, kn_f]:
		c.draw_circle(k, 5.4, ink)
		c.draw_circle(k, 4.0, plate_l)
	arm(sh + Vector2(-2, 1), sh + Vector2(-10 - sin(ph) * 4.0 * mv, 13.0), plate, 6.0, -1.0, 13.0, 13.0)
	torso(14.0, 15.0, plate, 4.0)
	ln((hip + sh) * 0.5 + Vector2(-8, 0), (hip + sh) * 0.5 + Vector2(8, 0), plate_l, 3.0)
	for sx in [-1.0, 1.0]:
		var pc = sh + Vector2(sx * 15.0, 1.0)
		dot(pc, 8.0, plate_l)
	pl([hd + Vector2(-r - 1, r * 0.9), hd + Vector2(-r - 1, -r * 0.4), hd + Vector2(-r * 0.5, -r * 1.3), hd + Vector2(r * 0.7, -r * 1.3), hd + Vector2(r + 1, -r * 0.3), hd + Vector2(r + 1, r * 0.9)], plate, 2.4)
	pf([hd + Vector2(-r * 0.3, -r * 1.3), hd + Vector2(-r * 0.1, -r * 2.2), hd + Vector2(r * 0.3, -r * 1.3)], plate_l)
	ln(hd + Vector2(-r * 0.2, -r * 0.1), hd + Vector2(r * 0.95, -r * 0.1), ink, 6.0)
	ln(hd + Vector2(r * 0.1, -r * 0.1), hd + Vector2(r * 0.85, -r * 0.1), flame, 3.0)
	var ang = lerp3(-0.9, -2.5, 0.75)
	var h = arm(sh + Vector2(3, 1), sh + Vector2(lerp3(12.0, -2.0, 24.0), lerp3(4.0, -18.0, 6.0)), plate, 6.0, -1.0, 13.0, 13.0)
	slash_trail(sh + Vector2(4, 0), 54.0, ang, 1.6, flame)
	sword(h, ang, 52.0, 3.6, fc(Color("9a93b8")), false, WARD)
	hand(h, plate_l)
	a_head = hd + Vector2(0, -r * 2.2)
	a_sh = sh

func kind_warbanner():
	skeleton(32.0, 26.0, 11.0, 9.0, 0.0, 1.0)
	var plate = fc(Color("4a3a46"))
	var plate_l = fc(Color("7a5f6e"))
	var r = 11.0
	var cloth = fc(RUST)
	# banner pole (behind): flag streams back
	var pole_b = Vector2(-14.0, -2.0)
	var pole_t = Vector2(-14.0, -122.0)
	ln(pole_b, pole_t, ink, 5.0)
	ln(pole_b, pole_t, fc(Color("a8805a")), 2.6)
	var fl = PackedVector2Array([pole_t + Vector2(0, 2)])
	var low = PackedVector2Array([pole_t + Vector2(0, 40)])
	for i in 5:
		var k = (i + 1) / 5.0
		fl.append(pole_t + Vector2(-56.0 * k, 2.0 + sin(tm * 4.0 + k * 4.0) * 5.0 * k - 2.0 * k))
		low.append(pole_t + Vector2(-56.0 * k * 0.9, 40.0 + sin(tm * 4.0 + k * 4.0) * 5.0 * k - 6.0 * k))
	c.draw_strip(fl, low, cloth)
	ln(fl[5], low[5], fc(Color("8a2f1c")), 2.4)
	ln(pole_t + Vector2(-22, 10), pole_t + Vector2(-38, 30), fc(Color("f1e3c2")), 3.0)
	ln(pole_t + Vector2(-38, 10), pole_t + Vector2(-22, 30), fc(Color("f1e3c2")), 3.0)
	pf([pole_t + Vector2(-4, 0), pole_t + Vector2(0, -12), pole_t + Vector2(4, 0)], fc(GOLD))
	legs(7.0, fc(Color("33263a")))
	arm(sh + Vector2(-2, 1), pole_b + Vector2(0, -42), plate, 6.0, -1.0, 13.0, 13.0)
	torso(14.0, 15.0, plate, 4.0)
	for sx in [-1.0, 1.0]:
		dot(sh + Vector2(sx * 15.0, 1.0), 8.0, plate_l)
	pl([hd + Vector2(-r - 1, r * 0.9), hd + Vector2(-r - 1, -r * 0.4), hd + Vector2(-r * 0.5, -r * 1.3), hd + Vector2(r * 0.7, -r * 1.3), hd + Vector2(r + 1, -r * 0.3), hd + Vector2(r + 1, r * 0.9)], plate, 2.4)
	horns(hd, r, 11.0)
	ln(hd + Vector2(-r * 0.2, -r * 0.1), hd + Vector2(r * 0.95, -r * 0.1), ink, 6.0)
	ln(hd + Vector2(r * 0.1, -r * 0.1), hd + Vector2(r * 0.85, -r * 0.1), fc(EMBER), 3.0)
	var ang = lerp3(-1.0, -2.4, 0.6)
	var h = arm(sh + Vector2(3, 1), sh + Vector2(lerp3(12.0, -2.0, 24.0), lerp3(4.0, -16.0, 6.0)), plate, 6.0, -1.0, 13.0, 13.0)
	sword(h, ang, 40.0, 3.0, fc(STEEL), true, RUST)
	hand(h, plate_l)
	a_head = hd + Vector2(0, -r * 1.8)
	a_sh = sh

# =============================================================================================
# Drowned Archive / Cinder Throne
# =============================================================================================
func kind_inkling():
	var sq = 1.0 + 0.14 * sin(ph * 2.0) * mv + 0.04 * sin(tm * 5.0)
	var bounce = absf(cos(ph)) * 4.0 * mv
	var body = fc(INKB)
	var shine = fc(INKB_L)
	var by = -13.0 - bounce
	for i in 3:
		var dx = -8.0 + i * 8.0
		ln(Vector2(dx, by + 8), Vector2(dx + sin(ph + i) * 3.0 * mv, 0), body, 3.6)
	pl([Vector2(-14, by + 5), Vector2(-15 * sq, by - 6), Vector2(-7, by - 17 / sq), Vector2(6, by - 18 / sq), Vector2(16 * sq, by - 7), Vector2(14, by + 6), Vector2(2, by + 10)], body, 2.0)
	pf([Vector2(-8, by - 10), Vector2(-3, by - 14), Vector2(-5, by - 6)], shine)
	for sx in [4.0, 11.0]:
		c.draw_circle(Vector2(sx, by - 6.0), 3.4, fc(Color("f3ecdb")))
		c.draw_circle(Vector2(sx + 1.0, by - 6.0), 1.6, fc(EMBER))
	pf([Vector2(-3, by - 17), Vector2(-5, by - 26 - sin(tm * 6.0) * 2.0), Vector2(1, by - 17)], body)
	if sw > 0.2 or swing > 0.2:
		ln(Vector2(14, by - 2), Vector2(25 + sw * 6.0, by - 4), body, 4.0)
	a_head = Vector2(0, by - 26)

func kind_siphon():
	var glow = 0.5 + 0.5 * sin(tm * 3.4)
	var stone = fc(Color("46405a"))
	var stone_l = fc(Color("6d6890"))
	pf([Vector2(-34, 0), Vector2(-22, -10), Vector2(22, -10), Vector2(34, 0)], fc(Color("2f2a3e")))
	pl([Vector2(-20, -8), Vector2(-12, -70), Vector2(12, -70), Vector2(20, -8)], stone, 2.6)
	pl([Vector2(-14, -70), Vector2(0, -126), Vector2(14, -70)], stone_l, 2.4)
	# glass vial holding drained ink
	pl([Vector2(-9, -26), Vector2(-9, -62), Vector2(9, -62), Vector2(9, -26)], fc(Color("c7cfe0")), 2.0)
	var lvl = -26.0 - 28.0 * (0.55 + 0.35 * glow)
	pf([Vector2(-8, -27), Vector2(-8, lvl), Vector2(8, lvl), Vector2(8, -27)], fc(INKB))
	ln(Vector2(-5, -30), Vector2(-5, -56), fc(Color("e7ecf7")), 1.6)
	for sx in [-1.0, 1.0]:
		ln(Vector2(sx * 20.0, -30), Vector2(sx * 34.0, -14 + sin(tm * 2.0 + sx) * 2.0), ink, 5.0)
		ln(Vector2(sx * 20.0, -30), Vector2(sx * 34.0, -14 + sin(tm * 2.0 + sx) * 2.0), fc(INKB_L), 2.4)
	c.draw_circle(Vector2(0, -128), 5.0, ink)
	c.draw_circle(Vector2(0, -128), 3.6, fc(INKB_L))
	if not low_fx:
		for i in 4:
			var k = fposmod(tm * 0.8 + i * 0.25, 1.0)
			c.draw_circle(Vector2(-38.0 * k - 12.0, -128.0 + 96.0 * k * k), 2.4 * (1.0 - k) + 0.8, Color(0.3, 0.38, 0.65, 0.9 * (1.0 - k) * ink.a))
	a_head = Vector2(0, -134)

func kind_rift():
	var pulse = 1.0 - rec if rec > 0.0 else 0.0
	var vio = fc(WARD)
	var vio_l = fc(WARD_L)
	var cy = -52.0
	var rx = 30.0 + pulse * 5.0
	var ry = 54.0 + pulse * 5.0
	var pts = PackedVector2Array()
	for i in 20:
		var a = i * TAU / 20.0
		var j = 1.0 + (0.18 if i % 2 == 0 else -0.05) * (1.0 + 0.3 * sin(tm * 3.0 + i))
		pts.append(Vector2(cos(a) * rx * j, cy + sin(a) * ry * j))
	c.draw_colored_polygon(pts, fc(Color("17121f")))
	for k in 3:
		var rr = 1.0 - k * 0.28
		var sp = PackedVector2Array()
		for i in 14:
			var a2 = i * TAU / 14.0 + tm * (1.2 + k * 0.5) * (1.0 if k % 2 == 0 else -1.0)
			sp.append(Vector2(cy * 0.0 + cos(a2) * rx * rr * 0.8, cy + sin(a2) * ry * rr * 0.8))
		c.draw_polyline(sp, Color(vio.r, vio.g, vio.b, (0.8 - k * 0.2) * ink.a), 2.0, true)
	pts.append(pts[0])
	c.draw_polyline(pts, ink, 7.0, true)
	c.draw_polyline(pts, vio, 4.0, true)
	for i in 8:
		var a3 = i * TAU / 8.0 + 0.4
		var p0 = Vector2(cos(a3) * rx, cy + sin(a3) * ry)
		pf([p0 + Vector2.from_angle(a3 + 1.5) * 4.0, p0 + Vector2.from_angle(a3) * (11.0 + (i % 3) * 4.0), p0 + Vector2.from_angle(a3 - 1.5) * 4.0], vio_l)
	pf([Vector2(-26, 0), Vector2(-16, -9), Vector2(16, -9), Vector2(26, 0)], fc(Color("2d2536")))
	if not low_fx:
		c.draw_circle(Vector2(0, cy), 26.0 + pulse * 14.0, Color(0.55, 0.4, 0.9, 0.2 * ink.a))
	a_head = Vector2(0, cy - ry - 6.0)

func kind_wagon():
	var roll = ph * 0.9
	var wood = fc(Color("a8805a"))
	var wood_d = fc(Color("7d5c3f"))
	var canvas = fc(Color("e6dec9"))
	var bounce = absf(sin(ph)) * 1.4 * mv
	pl([Vector2(-34, -24 - bounce), Vector2(-34, -46 - bounce), Vector2(30, -46 - bounce), Vector2(34, -30 - bounce), Vector2(30, -24 - bounce)], wood, 2.6)
	ln(Vector2(-34, -35 - bounce), Vector2(32, -35 - bounce), wood_d, 2.0)
	# canvas arch with a sage ribbon
	c.draw_arc(Vector2(-2, -46 - bounce), 30.0, PI, TAU, 12, ink, 5.0, true)
	var arch = PackedVector2Array()
	for i in 9:
		var a = PI + i * PI / 8.0
		arch.append(Vector2(-2 + cos(a) * 30.0, -46 - bounce + sin(a) * 26.0))
	c.draw_polyline(arch, canvas, 3.0, true)
	for i in 4:
		var x0 = -22.0 + i * 14.0
		ln(Vector2(x0, -46 - bounce), Vector2(x0 * 0.8 - 2.0, -46 - bounce - 22.0 * (1.0 - absf(x0) / 36.0)), wood_d, 1.6)
	pf([Vector2(-30, -54 - bounce), Vector2(-2, -76 - bounce), Vector2(26, -54 - bounce), Vector2(-2, -50 - bounce)], canvas)
	ln(Vector2(-30, -54 - bounce), Vector2(-2, -76 - bounce), ink, 2.0)
	ln(Vector2(-2, -76 - bounce), Vector2(26, -54 - bounce), ink, 2.0)
	c.draw_circle(Vector2(-2, -63 - bounce), 6.0, fc(SAGE))
	c.draw_circle(Vector2(-2, -63 - bounce), 2.6, fc(CREAM))
	ln(Vector2(34, -28 - bounce), Vector2(58, -22), ink, 5.0)
	ln(Vector2(34, -28 - bounce), Vector2(58, -22), wood, 2.4)
	for wx in [-20.0, 20.0]:
		var p = Vector2(wx, -15.0 - bounce * 0.5)
		c.draw_circle(p, 16.0, ink)
		c.draw_circle(p, 13.0, wood)
		c.draw_circle(p, 5.0, wood_d)
		for k in 6:
			var a2 = roll + k * TAU / 6.0
			ln(p, p + Vector2.from_angle(a2) * 12.5, ink, 1.8)
	a_head = Vector2(0, -80)

# =============================================================================================
# BOSSES
# =============================================================================================
func _boss_state() -> Dictionary:
	var f = clampf(phase_f, 0.0, 1.0)
	return {"shield": phase == "shield", "wind": phase == "windup", "open": phase == "exposed", "dive": phase == "dive", "chan": phase == "crystal", "f": f}

# ---- Thorn Matron: a bark-skinned hedge-witch. Plates closed = armoured; roots rise while she telegraphs; her chest
# blooms (and she slumps) when she is vulnerable.
func boss_thornmatron():
	var s = _boss_state()
	var wp = s.f if s.wind else (1.0 if s.open else 0.0)
	var slam_p = clampf(since_slam / 0.16, 0.0, 1.0) if s.open else 0.0
	var slump = (clampf(since_slam * 3.0, 0.0, 1.0) * 8.0) if s.open else 0.0
	var bark = fc(BARK)
	var bark_l = fc(BARK_L)
	var leaf = fc(THORN)
	var leaf_d = fc(THORN_D)
	skeleton(34.0, 36.0, 15.0, 9.0, slump, -wp * 6.0 * (1.0 - slam_p) + slump * 0.4)
	for k in 2:
		var ft = ft_b if k == 0 else ft_f
		var kn = kn_b if k == 0 else kn_f
		limb3(hip, kn, ft, 12.0, bark)
		for r in 3:
			ln(ft + Vector2(r * 4 - 4, 0), ft + Vector2(r * 7 - 10, 4), bark, 3.0)
	# bark torso
	var mid = (hip + sh) * 0.5
	pl([hip + Vector2(-15, 4), hip + Vector2(-19, -12), sh + Vector2(-20, 0), sh + Vector2(-8, -8), sh + Vector2(10, -8), sh + Vector2(22, 0), hip + Vector2(20, -12), hip + Vector2(14, 6)], bark, 3.0)
	for i in 4:
		ln(mid + Vector2(-12 + i * 8, -16), mid + Vector2(-9 + i * 8, 14), fc(Color("3f3024")), 1.8)
	# thorny back vines
	for i in 4:
		var bx = sh + Vector2(-16 + i * 3, -2 + i * 7)
		pf([bx, bx + Vector2(-14 - i * 2, -6 - sin(tm * 2.0 + i) * 2.0), bx + Vector2(-2, 6)], leaf_d)
	# chest: closed bark plates when armoured, a great bloom when vulnerable
	if s.open:
		var open = clampf(since_slam * 3.0, 0.0, 1.0) if since_slam < 8.0 else 1.0
		c.draw_circle(mid + Vector2(0, -2), 6.0, fc(GOLD))
	else:
		pl([mid + Vector2(-13, -14), mid + Vector2(0, -22), mid + Vector2(13, -14), mid + Vector2(11, 12), mid + Vector2(-11, 12)], bark_l, 2.4)
		ln(mid + Vector2(0, -22), mid + Vector2(0, 12), ink, 1.8)
		ln(mid + Vector2(-12, -2), mid + Vector2(12, -2), ink, 1.4)
		c.draw_circle(mid + Vector2(0, -2), 4.0, ink)
		c.draw_circle(mid + Vector2(0, -2), 2.6, fc(RUST) if s.wind else fc(Color("a0452a")))
	# arms: vine whips. Down when armoured; raised while the roots are telegraphed; slammed when they erupt.
	var ang_up = lerpf(-0.2, -2.2, 1.0 - slam_p) if (s.wind or s.open) else -0.2
	for k in 2:
		var sp = sh + Vector2(-8 + k * 18, -2)
		var tgt = sp + Vector2.from_angle(ang_up + k * 0.45) * 46.0
		if not (s.wind or s.open):
			tgt = sp + Vector2(10 + k * 10 + sin(tm * 2.0 + k) * 2.0, 40)
		elif s.open:
			tgt = sp + Vector2(18 + k * 10, 36 + slump * 0.5)
		var elbow = ik(sp, tgt, 26.0, 26.0, -1.0 if k == 0 else 1.0)
		limb3(sp, elbow, tgt, 9.0, leaf)
		for t in 3:
			var q = sp.lerp(elbow, 0.3 + t * 0.3)
			pf([q + Vector2(-2, 0), q + Vector2(0, -7), q + Vector2(2, 0)], fc(BONE))
		c.draw_circle(tgt, 7.0, ink)
		c.draw_circle(tgt, 5.4, leaf_d)
	# armour plates (hide when the bloom opens)
	if s.shield or s.wind:
		for sx in [-1.0, 1.0]:
			var pc = sh + Vector2(sx * 20.0, 0.0)
			pl([pc + Vector2(-9, 7), pc + Vector2(-8, -9), pc + Vector2(6, -13), pc + Vector2(10, 5)], bark_l, 2.2)
			pf([pc + Vector2(-3, -9), pc + Vector2(0, -22), pc + Vector2(4, -11)], leaf_d)
	# head: mask of bark, bramble crown, amber eyes
	var hp = hd + Vector2(2.0 + slump * 0.3, 2.0 + slump * 0.4)
	pl([hp + Vector2(-13, 12), hp + Vector2(-15, -4), hp + Vector2(-8, -13), hp + Vector2(8, -13), hp + Vector2(15, -4), hp + Vector2(12, 12), hp + Vector2(0, 17)], bark_l, 3.0)
	for i in 7:
		var cx = -12.0 + i * 4.0
		var h2 = 12.0 + (i % 2) * 8.0 + (4.0 if s.wind else 0.0)
		pf([hp + Vector2(cx - 3, -11), hp + Vector2(cx + sin(tm * 3.0 + i), -11 - h2), hp + Vector2(cx + 3, -11)], leaf if i % 2 == 0 else fc(Color("c15a6a")))
	for ex in [-5.0, 6.0]:
		c.draw_circle(hp + Vector2(ex, 0), 3.6, ink)
		c.draw_circle(hp + Vector2(ex + 0.6, 0), 2.2, fc(GOLD) if not s.open else fc(Color("e8d8a0")))
	ln(hp + Vector2(-6, 9), hp + Vector2(6, 9), ink, 2.0)
	if s.open:
		# the great bloom: a ring of petals over her chest, drawn last so it reads at a glance
		var bl = clampf(since_slam * 3.0, 0.35, 1.0)
		var cc = mid + Vector2(2, 0)
		for i in 10:
			var pa = i * TAU / 10.0 + 0.2
			var pd = Vector2.from_angle(pa)
			var pn = Vector2(-pd.y, pd.x)
			pl([cc + pd * 7.0, cc + pd * 17.0 * bl + pn * 9.0, cc + pd * (32.0 * bl + 4.0), cc + pd * 17.0 * bl - pn * 9.0], fc(Color("f08aa0")) if i % 2 == 0 else fc(Color("f8d4d8")), 2.0)
		c.draw_circle(cc, 10.0, ink)
		c.draw_circle(cc, 8.4, fc(GOLD))
		c.draw_circle(cc, 3.6, fc(Color("fff3b0")))
	if s.wind and not low_fx:
		for i in 5:
			var rx = slam_dx + (i - 2.0) * 14.0
			var h3 = (6.0 + s.f * 22.0) * (0.6 + 0.4 * sin(tm * 14.0 + i))
			pf([Vector2(rx - 4, 0), Vector2(rx, -h3), Vector2(rx + 4, 0)], leaf_d)
	a_head = hp + Vector2(0, -34)
	a_sh = sh
	a_back = sh + Vector2(-20, 0)

# ---- Pyre Marshal: a furnace on legs. The belly door stays shut while armoured, opens to throw a fire lane, and
# stands wide open and steaming when he is overheated.
func boss_pyremarshal():
	var s = _boss_state()
	var iron = fc(Color("453b46"))
	var iron_l = fc(Color("6b5c6a"))
	var plate = fc(Color("85748a"))
	var hot = fc(LAVA).lerp(fc(Color("ffe08a")), 0.5 + 0.5 * sin(tm * 8.0))
	var wp = s.f if s.wind else (1.0 if s.open else 0.0)
	var slump = (clampf(since_slam * 3.0, 0.0, 1.0) * 8.0) if s.open else 0.0
	skeleton(34.0, 36.0, 14.0, 8.0, slump, -wp * 5.0 + slump * 0.3)
	legs(15.0, iron)
	for k in [kn_b, kn_f]:
		c.draw_circle(k, 8.0, ink)
		c.draw_circle(k, 6.4, plate)
	# chimney stack + smoke on his back
	var mid = (hip + sh) * 0.5
	pl([mid + Vector2(-26, -26), mid + Vector2(-26, -58), mid + Vector2(-14, -58), mid + Vector2(-14, -26)], iron_l, 2.4)
	pl([mid + Vector2(-29, -58), mid + Vector2(-29, -64), mid + Vector2(-11, -64), mid + Vector2(-11, -58)], plate, 2.0)
	if not low_fx:
		smoke(mid + Vector2(-20, -66), 4, 0.9 if not s.shield else 0.6, Color(0.4, 0.38, 0.38))
	if (s.open or s.wind) and not low_fx:
		c.draw_circle(mid + Vector2(0, -4), 46.0 + 4.0 * sin(tm * 9.0), Color(1.0, 0.4, 0.15, (0.20 if s.open else 0.12 + 0.12 * s.f) * ink.a))
	# torso: riveted iron barrel
	pl([hip + Vector2(-17, 6), hip + Vector2(-21, -10), sh + Vector2(-20, 2), sh + Vector2(-8, -9), sh + Vector2(12, -9), sh + Vector2(24, 2), hip + Vector2(22, -10), hip + Vector2(16, 8)], iron, 3.0)
	for i in 3:
		ln(mid + Vector2(-22, -14 + i * 14), mid + Vector2(24, -14 + i * 14), iron_l, 2.0)
	# furnace door
	var open = 0.0
	if s.wind: open = clampf(s.f * 3.0, 0.0, 1.0)
	elif s.open: open = 1.0
	pl([mid + Vector2(-12, -18), mid + Vector2(12, -18), mid + Vector2(12, 16), mid + Vector2(-12, 16)], ink, 0)
	c.draw_rect(Rect2(mid.x - 10, mid.y - 16, 20, 30), hot.lerp(fc(Color("a0452a")), 1.0 - maxf(open, 0.25)))
	if s.shield:
		var gl = fc(Color("a0452a"))
		for i in 4:
			ln(mid + Vector2(-10, -12 + i * 8), mid + Vector2(10, -12 + i * 8), gl, 2.6)
		pl([mid + Vector2(-12, -18), mid + Vector2(12, -18), mid + Vector2(12, 16), mid + Vector2(-12, 16)], iron_l, 0)
		for i in 4:
			ln(mid + Vector2(-12, -12 + i * 9), mid + Vector2(12, -12 + i * 9), iron, 3.0)
		c.draw_circle(mid + Vector2(0, 0), 4.0, ink)
		c.draw_circle(mid + Vector2(0, 0), 2.6, gl)
	else:
		pl([mid + Vector2(-12, -18), mid + Vector2(-20 - open * 4, -14), mid + Vector2(-20 - open * 4, 18), mid + Vector2(-12, 16)], iron_l, 2.0)
		if not low_fx:
			var gout = 40.0 + open * 100.0 if s.wind else 22.0
			for i in 3:
				var w = 12.0 - i * 3.5
				pf([mid + Vector2(12, -w), mid + Vector2(12 + gout * (1.0 - i * 0.22), -w * 0.3 + sin(tm * 18.0 + i) * 3.0), mid + Vector2(12, w)], [fc(RUST), fc(EMBER), fc(Color("fff0b8"))][i])
	# steam when overheated
	if s.open and not low_fx:
		smoke(sh + Vector2(-16, -6), 3, 1.4, Color(0.95, 0.95, 0.95))
		smoke(sh + Vector2(18, -6), 3, 1.2, Color(0.95, 0.95, 0.95))
	# pauldron furnaces and arms
	for sx in [-1.0, 1.0]:
		var pc = sh + Vector2(sx * 24.0, 2.0)
		c.draw_circle(pc, 13.0, ink)
		c.draw_circle(pc, 11.0, iron_l)
		c.draw_circle(pc, 4.0, hot)
	var f_end = sh + Vector2(26 + wp * 18.0, 22 - wp * 22.0 + slump * 0.5)
	var h1 = arm(sh + Vector2(8, -2), f_end, iron_l, 11.0, -1.0, 20.0, 20.0)
	dot(h1, 9.0, plate)
	var b_end = sh + Vector2(-14, 36 + slump * 0.4)
	var h2 = arm(sh + Vector2(-8, -2), b_end, iron, 11.0, 1.0, 20.0, 20.0)
	dot(h2, 8.0, plate)
	# helm: a boiler with a face-plate
	var hp = hd + Vector2(2.0 + slump * 0.3, 2.0 + slump * 0.4)
	pl([hp + Vector2(-14, 12), hp + Vector2(-14, -7), hp + Vector2(-7, -15), hp + Vector2(8, -15), hp + Vector2(14, -7), hp + Vector2(14, 12)], iron_l, 3.0)
	pl([hp + Vector2(-5, -15), hp + Vector2(-3, -28), hp + Vector2(3, -28), hp + Vector2(5, -15)], plate, 2.0)
	ln(hp + Vector2(-8, -2), hp + Vector2(12, -2), ink, 7.0)
	ln(hp + Vector2(-6, -2), hp + Vector2(11, -2), hot, 3.6 * (1.0 + 0.4 * wp))
	a_head = hp + Vector2(0, -34)
	a_sh = sh
	a_back = sh + Vector2(-20, 0)

# ---- Rime Sovereign: an ice-crowned winter king. Frost mantle = armoured; arms raised around floating shards =
# crystal ward; staff driven into the ground = frost nova; cracked and kneeling = shattered.
func boss_rimesovereign():
	var s = _boss_state()
	var robe = fc(Color("4b4a72"))
	var robe_d = fc(Color("34335a"))
	var ice = fc(Color("a7d4e6"))
	var ice_l = fc(FROST)
	var ice_d = fc(FROST_D)
	var slump = (clampf(since_slam * 3.0, 0.0, 1.0) * 7.0) if s.open else 0.0
	var wp = s.f if s.wind else 0.0
	skeleton(36.0, 36.0, 14.0, 6.0, slump, -wp * 4.0 + slump * 0.3, 0.0)
	# long robe instead of legs
	var mid = (hip + sh) * 0.5
	pl([hip + Vector2(-20, 4), sh + Vector2(-16, 2), sh + Vector2(16, 2), hip + Vector2(30, 4), Vector2(34, 0), Vector2(-30, 0)], robe, 3.0)
	for i in 5:
		ln(Vector2(-24 + i * 12, -2), hip + Vector2(-14 + i * 7, 2), robe_d, 2.0)
	ln(Vector2(-30, -3), Vector2(34, -3), ice_l, 3.4)
	for i in 6:
		pf([Vector2(-28 + i * 11, -3), Vector2(-24 + i * 11, 8 + (i % 2) * 5), Vector2(-20 + i * 11, -3)], ice)
	# ice-armour mantle (cracked + dropped when shattered)
	if not s.open:
		pl([sh + Vector2(-24, 6), sh + Vector2(-16, -10), sh + Vector2(0, -14), sh + Vector2(16, -10), sh + Vector2(24, 6), sh + Vector2(12, 14), sh + Vector2(-12, 14)], ice, 3.0)
		for i in 5:
			pf([sh + Vector2(-20 + i * 10, -8 + abs(i - 2.0) * 2.0), sh + Vector2(-18 + i * 10, -20 - (i % 2) * 8), sh + Vector2(-14 + i * 10, -8 + abs(i - 2.0) * 2.0)], ice_l)
	else:
		pl([sh + Vector2(-18, 6), sh + Vector2(-10, -4), sh + Vector2(-2, 2), sh + Vector2(6, -6), sh + Vector2(18, 6), sh + Vector2(8, 14), sh + Vector2(-8, 12)], ice_d, 2.4)
		ln(sh + Vector2(-8, -3), sh + Vector2(-2, 10), ink, 2.0)
		ln(sh + Vector2(6, -5), sh + Vector2(2, 8), ink, 2.0)
		c.draw_circle(mid + Vector2(0, -2), 11.0, ink)
		c.draw_circle(mid + Vector2(0, -2), 9.0, fc(Color("fff0b8")))
		for k in 5:
			ln(mid + Vector2(0, -2), mid + Vector2.from_angle(k * 1.3 + 0.4) * 22.0, fc(Color("fff0b8")), 2.4)
		# fallen pieces of the shattered mantle
		for k in 6:
			var sx2 = -34.0 + k * 14.0
			pl([Vector2(sx2, 0), Vector2(sx2 + 5.0, -11.0 - (k % 3) * 4.0), Vector2(sx2 + 10.0, 0)], ice_l, 1.6)
	# arms
	var arm_up = s.chan or s.wind
	var tgt_a = sh + Vector2(12, -30 - (6 if s.chan else 0)) if arm_up else Vector2(40, -52 + slump * 0.6)
	var tgt_b = sh + Vector2(-12, -34) if s.chan else sh + Vector2(-20, 20)
	var ha = arm(sh + Vector2(10, -2), tgt_a, robe, 10.0, -1.0, 20.0, 20.0)
	var hb = arm(sh + Vector2(-10, -2), tgt_b, robe, 10.0, 1.0, 20.0, 20.0)
	dot(ha, 6.0, ice_l)
	dot(hb, 6.0, ice_l)
	# staff
	var sbase = Vector2(40, 0) if not arm_up else Vector2(36, -2)
	var stop = Vector2(40, -118) if not s.wind else Vector2(36 + wp * 4.0, -122 + wp * 30.0)
	ln(sbase, stop, ink, 7.0)
	ln(sbase, stop, fc(Color("a9c3d0")), 4.0)
	var gem = stop + Vector2(0, -12)
	pl([gem + Vector2(0, -16), gem + Vector2(11, 0), gem + Vector2(0, 14), gem + Vector2(-11, 0)], ice.lerp(Color.WHITE, 0.4 if s.wind else 0.0), 2.4)
	# crown + face
	var hp = hd + Vector2(2.0 + slump * 0.3, 2.0 + slump * 0.4)
	pl([hp + Vector2(-13, 12), hp + Vector2(-14, -4), hp + Vector2(-6, -14), hp + Vector2(8, -14), hp + Vector2(14, -4), hp + Vector2(12, 12), hp + Vector2(0, 17)], fc(Color("d9e6ee")) if not s.open else fc(Color("aabcc8")), 3.0)
	for i in 5:
		pf([hp + Vector2(-12 + i * 6, -12), hp + Vector2(-10 + i * 6, -28 - (i % 2) * 9 - (5 if s.wind else 0) + (14 if s.open and i % 2 == 1 else 0)), hp + Vector2(-6 + i * 6, -12)], ice_l)
	ln(hp + Vector2(-8, -1), hp + Vector2(12, -1), ink, 6.0)
	ln(hp + Vector2(-6, -1), hp + Vector2(11, -1), fc(Color("7fe3ff")), 3.0 * (1.0 + wp * 0.5))
	# shards: orbiting while the ward is up, a ring that expands while the nova charges
	if s.chan and not low_fx:
		for i in 6:
			var a = tm * 1.6 + i * TAU / 6.0
			c.draw_colored_polygon(star_pts(Vector2(cos(a) * 44.0, -62.0 + sin(a) * 18.0), 6.0, 2.4, 4, a), ice_l)
	if s.wind:
		var rr = 20.0 + s.f * 250.0
		c.draw_arc(Vector2(0, -3), rr, PI, TAU, 14, Color(0.6, 0.9, 1.0, 0.8 * ink.a), 4.0, true)
	a_head = hp + Vector2(0, -34)
	a_sh = sh
	a_back = sh + Vector2(-18, 0)

# ---- Hollow Regent: a floating suit of dark armour with a violet flame for a face. Guarded = sword raised in front;
# telegraphing a blink = ghosted with after-images; hollowed = helm split open, armour plates drifting apart.
func boss_hollowregent():
	var s = _boss_state()
	var plate = fc(Color("3d3752"))
	var plate_l = fc(Color("5c5478"))
	var flame = fc(WARD_L)
	var core = fc(WARD)
	var hover = 8.0 + _hover(3.0)
	var wp = s.f if s.wind else 0.0
	var gap = 6.0 if s.open else 0.0
	var ghost = 0.45 + 0.35 * sin(tm * 20.0) if s.wind else 1.0
	skeleton(30.0, 38.0, 14.0, 0.0, 0.0, 0.0, hover)
	if s.wind and not low_fx:
		for k in 3:
			c.draw_circle(hip + Vector2(-(k + 1) * 16.0 * s.f, -20), 16.0, Color(0.5, 0.4, 0.8, 0.14 * ink.a))
	# floating hem instead of legs
	var mid = (hip + sh) * 0.5
	pl([hip + Vector2(-12, 2), hip + Vector2(-24, 28 + gap), hip + Vector2(-8, 22 + gap), hip + Vector2(0, 38 + gap), hip + Vector2(10, 22 + gap), hip + Vector2(24, 30 + gap), hip + Vector2(14, 2)], core.lerp(plate, 0.6), 2.4)
	# wisp cape
	if not low_fx:
		for i in 5:
			var k = fposmod(tm * 0.8 + i * 0.2, 1.0)
			c.draw_circle(sh + Vector2(-18 - 22.0 * k, 10.0 + i * 8.0 - 12.0 * k), 5.0 * (1.0 - k) + 1.5, Color(0.55, 0.45, 0.9, 0.6 * (1.0 - k) * ink.a))
	pl([hip + Vector2(-14, 4 - gap), hip + Vector2(-18, -14), sh + Vector2(-18, 2), sh + Vector2(-6, -8), sh + Vector2(10, -8), sh + Vector2(22, 2), hip + Vector2(18, -14), hip + Vector2(14, 4 - gap)], plate, 3.0)
	ln(mid + Vector2(-14, 0), mid + Vector2(14, 0), plate_l, 3.0)
	c.draw_circle(mid + Vector2(0, -2), 6.0, ink)
	c.draw_circle(mid + Vector2(0, -2), 4.4, flame.lerp(Color.WHITE, 0.5 if s.open else 0.0))
	for sx in [-1.0, 1.0]:
		var pc = sh + Vector2(sx * (22.0 + gap), 2.0 - gap)
		pl([pc + Vector2(-9, 6), pc + Vector2(-8, -8), pc + Vector2(8, -12), pc + Vector2(11, 6)], plate_l, 2.4)
		pf([pc + Vector2(-2, -10), pc + Vector2(2, -24), pc + Vector2(6, -10)], plate_l)
	# helm
	var hp = hd + Vector2(2.0, 2.0 - gap)
	pl([hp + Vector2(-13, 12), hp + Vector2(-14, -6), hp + Vector2(-6, -16), hp + Vector2(8, -16), hp + Vector2(14, -6), hp + Vector2(12, 12)], plate_l, 3.0)
	if s.open:
		pl([hp + Vector2(-2, -16), hp + Vector2(3, -2), hp + Vector2(-1, 12), hp + Vector2(4, 12), hp + Vector2(8, -2), hp + Vector2(6, -16)], ink, 0)
	for i in 5:
		pf([hp + Vector2(-10 + i * 5, -15), hp + Vector2(-8 + i * 5, -26 - (i % 2) * 6), hp + Vector2(-5 + i * 5, -15)], plate)
	var fh = 12.0 + (10.0 if s.open else 0.0) + (4.0 if s.wind else 0.0)
	pf([hp + Vector2(-5, 4), hp + Vector2(-2 + sin(tm * 9.0) * 2.0, 4 - fh), hp + Vector2(2, 4 - fh * 0.5), hp + Vector2(5 + sin(tm * 7.0), 4 - fh * 0.8), hp + Vector2(7, 4)], flame)
	pf([hp + Vector2(-3, 4), hp + Vector2(0, 4 - fh * 0.6), hp + Vector2(4, 4)], Color(1, 1, 1, 0.8 * ink.a))
	# sword: held up in a guard, lifted for the blink, dropped when hollowed
	var sang = -2.2 if s.shield else (-1.5 - wp * 0.4 if s.wind else -0.9)
	var hh = arm(sh + Vector2(8, -2), sh + Vector2(26, -8) if not s.open else sh + Vector2(24, 20), plate, 10.0, -1.0, 20.0, 20.0)
	var sd = Vector2.from_angle(sang)
	ln(hh - sd * 14.0, hh + sd * 78.0, ink, 7.0)
	ln(hh - sd * 14.0, hh + sd * 78.0, fc(Color("b3a8d6")), 3.6)
	ln(hh + Vector2(-sd.y, sd.x) * -9.0, hh + Vector2(-sd.y, sd.x) * 9.0, flame, 3.6)
	dot(hh, 6.0, plate_l)
	arm(sh + Vector2(-8, -2), sh + Vector2(-22, 24), plate, 10.0, 1.0, 20.0, 20.0)
	a_head = hp + Vector2(0, -30)
	a_sh = sh
	a_back = sh + Vector2(-20, 0)

# ---- The Inkmaw: a leviathan of living ink. Surfaced = serpent neck and jaws above the page; dived = only a fin, eyes and
# a ripple (drawn translucent: it cannot be hit); breach = it erupts; beached = on its side, jaws wide, eyes crossed.
func boss_inkmaw():
	var s = _boss_state()
	var body = fc(INKB)
	var body_l = fc(INKB_L)
	var tooth = fc(Color("f3ecdb"))
	var gape = 0.3 + 0.1 * sin(tm * 3.0)
	var rise = 1.0
	var slump = 0.0
	if s.dive:
		rise = 0.18 if s.f < 0.85 else 0.18 + (s.f - 0.85) / 0.15 * 0.8
	elif s.open:
		slump = clampf(since_slam * 4.0, 0.0, 1.0)
		gape = 0.95
	var breach = clampf(1.0 - since_slam / 0.25, 0.0, 1.0) if (s.open and since_slam < 0.25) else 0.0
	var a = 0.4 if s.dive else 1.0
	var col = Color(body.r, body.g, body.b, body.a * a)
	var colb = Color(body_l.r, body_l.g, body_l.b, body_l.a * a)
	var ink_c = Color(ink.r, ink.g, ink.b, ink.a * a)
	var y0 = -4.0 - 74.0 * rise + slump * 30.0 - breach * 22.0
	var H = Vector2(26.0 + slump * 12.0, y0 - 26.0 + slump * 10.0)
	# ink pool + ripples (flat ellipses built from polygons)
	var pool = PackedVector2Array()
	for i in 16:
		pool.append(Vector2(cos(i * TAU / 16.0) * 70.0, 2.0 + sin(i * TAU / 16.0) * 13.0))
	c.draw_colored_polygon(pool, Color(0.17, 0.2, 0.36, 0.6 * ink.a))
	for k in 3:
		var rr = 40.0 + fposmod(tm * 30.0 + k * 22.0, 70.0)
		var ring = PackedVector2Array()
		for i in 15:
			ring.append(Vector2(cos(i * TAU / 14.0) * rr, 2.0 + sin(i * TAU / 14.0) * rr * 0.2))
		c.draw_polyline(ring, Color(0.4, 0.5, 0.8, (1.0 - (rr - 40.0) / 70.0) * 0.55 * ink.a), 2.0, true)
	# tail fin beneath the surface
	pf([Vector2(-72, 2), Vector2(-56, -26 - 10.0 * rise), Vector2(-40, 0)], col)
	# serpent neck: a chain of discs along a curve from the pool to the head
	var p0 = Vector2(-50.0, 0.0)
	var p1 = Vector2(-66.0, y0 * 0.7)
	var p2 = Vector2(-18.0, y0 * 1.15)
	var p3 = H + Vector2(-16.0, 12.0)
	var pts: Array = []
	for i in 9:
		var t = i / 8.0
		var q = p0.lerp(p1, t).lerp(p1.lerp(p2, t), t).lerp(p1.lerp(p2, t).lerp(p2.lerp(p3, t), t), t)
		pts.append(q)
	for i in 9:
		c.draw_circle(pts[i], 22.0 - i * 0.9 + 3.0, ink_c)
	for i in 9:
		c.draw_circle(pts[i], 22.0 - i * 0.9, col)
	for i in range(1, 8):
		var q = pts[i]
		pf([q + Vector2(-9, -16), q + Vector2(-14, -34 - (i % 2) * 6), q + Vector2(-2, -20)], colb)
	pf([pts[3] + Vector2(-6, -6), pts[4] + Vector2(2, -10), pts[4] + Vector2(10, 4)], colb)
	# jaws
	var up = [H + Vector2(-26, -2), H + Vector2(-20, -26), H + Vector2(8, -34), H + Vector2(40, -14 - gape * 8.0), H + Vector2(62, -6 - gape * 12.0), H + Vector2(56, 3 - gape * 8.0), H + Vector2(0, 4)]
	var dn = [H + Vector2(-22, 10), H + Vector2(2, 6), H + Vector2(54, 6 + gape * 18.0), H + Vector2(60, 16 + gape * 22.0), H + Vector2(32, 24 + gape * 14.0), H + Vector2(-14, 24)]
	var mouth = Color(0.27, 0.12, 0.23, a)
	pf([H + Vector2(0, 4), H + Vector2(56, 3 - gape * 8.0), H + Vector2(54, 6 + gape * 18.0), H + Vector2(2, 6)], mouth)
	pl(dn, col, 3.0)
	pl(up, col, 3.0)
	pf([up[2], up[3], H + Vector2(30, -4), H + Vector2(0, -12)], colb)
	for i in 6:
		var t = i / 5.0
		var ux = lerpf(6.0, 56.0, t)
		var uy = lerpf(4.0, 2.0 - gape * 8.0, t)
		pf([H + Vector2(ux - 3, uy), H + Vector2(ux, uy + 10.0), H + Vector2(ux + 3, uy)], tooth)
		var ly = lerpf(6.0, 8.0 + gape * 18.0, t)
		pf([H + Vector2(ux - 3, ly), H + Vector2(ux, ly - 10.0), H + Vector2(ux + 3, ly)], tooth)
	if s.open and not low_fx:
		pf([H + Vector2(30, 8 + gape * 6.0), H + Vector2(58, 16 + gape * 14.0), H + Vector2(44, 24 + gape * 12.0)], Color(0.84, 0.42, 0.48, a))
	# eyes
	for ex in [[2.0, -18.0], [20.0, -16.0]]:
		var ep = H + Vector2(ex[0], ex[1])
		c.draw_circle(ep, 7.0, ink_c)
		c.draw_circle(ep, 5.4, Color(1.0, 0.6, 0.3, a))
		if s.open:
			ln(ep + Vector2(-3, -3), ep + Vector2(3, 3), ink_c, 2.0)
			ln(ep + Vector2(3, -3), ep + Vector2(-3, 3), ink_c, 2.0)
		else:
			c.draw_circle(ep + Vector2(1.5, 0), 2.4, ink_c)
	if not low_fx:
		for i in 5:
			var k = fposmod(tm * 0.9 + i * 0.2, 1.0)
			c.draw_circle(pts[2 + i] + Vector2(10, 14.0 + k * 26.0), 2.4 * (1.0 - k) + 0.8, Color(0.3, 0.38, 0.65, 0.8 * (1.0 - k) * ink.a * a))
	a_head = H + Vector2(0, -40)
	a_sh = Vector2(0, y0 - 10.0)

# ---- Cinder Warlord: black plate, a crown of flame and a cleaver. Phase 1 plain iron, phase 2 rune-lit, phase 3 afire.
# The state id selects the pose: horn (raised war-horn), slam (cleaver overhead), flame (cleaver dragged low and lit),
# gates (arms spread), exposed (cracked, kneeling).
func boss_cinderwarlord():
	var s = _boss_state()
	var iron = fc(Color("3a323e"))
	var iron_l = fc(Color("5f5266"))
	var trim_c = fc(GOLD) if bp < 2 else fc(LAVA)
	var hot = fc(LAVA).lerp(fc(Color("ffe08a")), 0.5 + 0.5 * sin(tm * 9.0))
	var wp = s.f if s.wind else 0.0
	var slump = (clampf(since_slam * 3.0, 0.0, 1.0) * 9.0) if s.open else 0.0
	skeleton(36.0, 38.0, 15.0, 8.0, slump, -wp * 3.0 + slump * 0.3)
	legs(16.0, iron)
	for k in [kn_b, kn_f]:
		c.draw_circle(k, 8.0, ink)
		c.draw_circle(k, 6.4, iron_l)
	var mid = (hip + sh) * 0.5
	# war cloak
	var up = PackedVector2Array()
	var lw = PackedVector2Array()
	for i in 6:
		var k = i / 5.0
		up.append(sh + Vector2(-14.0 - 22.0 * k, 6.0 + 70.0 * k + sin(tm * 3.0 + i) * 3.0 * k))
		lw.append(sh + Vector2(-4.0 - 12.0 * k, 4.0 + 70.0 * k + sin(tm * 3.0 + i) * 3.0 * k))
	c.draw_strip(up, lw, fc(Color("5c2a2f")))
	c.draw_polyline(up, ink, 2.0, true)
	pl([hip + Vector2(-18, 6), hip + Vector2(-22, -12), sh + Vector2(-22, 2), sh + Vector2(-8, -10), sh + Vector2(12, -10), sh + Vector2(26, 2), hip + Vector2(24, -12), hip + Vector2(18, 8)], iron, 3.0)
	for i in 3:
		ln(mid + Vector2(-20, -14 + i * 13), mid + Vector2(22, -14 + i * 13), iron_l, 2.2)
	if bp >= 1 or s.open:
		for seg in [[Vector2(-10, -14), Vector2(-4, -2)], [Vector2(-4, -2), Vector2(-12, 12)], [Vector2(10, -14), Vector2(6, 0)], [Vector2(6, 0), Vector2(12, 12)]]:
			ln(mid + seg[0], mid + seg[1], hot if not s.open else fc(Color("fff0b8")), 2.6)
	c.draw_circle(mid + Vector2(0, -3), 7.0, ink)
	c.draw_circle(mid + Vector2(0, -3), 5.2, trim_c)
	for sx in [-1.0, 1.0]:
		var pc = sh + Vector2(sx * 26.0, 0.0)
		c.draw_circle(pc, 14.0, ink)
		c.draw_circle(pc, 12.0, iron_l)
		for i in 3:
			pf([pc + Vector2(-5 + i * 5, -8), pc + Vector2(-3 + i * 5, -22 - (i % 2) * 6), pc + Vector2(i * 5, -8)], iron)
	# cleaver arm
	var weapon_a = -0.7
	var grip = sh + Vector2(26, 18)
	if bs == "slam":
		weapon_a = lerpf(-0.9, -2.0, s.f) if s.wind else -0.2
		grip = sh + Vector2(lerpf(22.0, 8.0, s.f) if s.wind else 26.0, lerpf(14.0, -34.0, s.f) if s.wind else 22.0)
	elif bs == "flame":
		weapon_a = lerpf(0.9, 0.35, s.f)
		grip = sh + Vector2(30, 22)
	elif bs == "gates":
		weapon_a = -1.0
		grip = sh + Vector2(34, -8)
	elif s.open:
		weapon_a = 0.6
		grip = sh + Vector2(26, 28 + slump * 0.5)
	var hh = arm(sh + Vector2(10, -2), grip, iron_l, 12.0, -1.0, 22.0, 22.0)
	var wd = Vector2.from_angle(weapon_a)
	var wn = Vector2(-wd.y, wd.x)
	var base = hh - wd * 14.0
	var tip = hh + wd * 62.0
	ln(base, tip, ink, 8.0)
	ln(base, tip, fc(Color("6b5a48")), 4.6)
	var blade = [hh + wd * 36.0 + wn * 4.0, hh + wd * 36.0 - wn * 20.0, hh + wd * 78.0 - wn * 24.0, hh + wd * 86.0 - wn * 4.0, hh + wd * 70.0 + wn * 4.0]
	pl(blade, fc(Color("9a9097")), 3.0)
	ln(blade[1], blade[2], hot if (bs == "flame" or bp >= 2) else fc(Color("d9d2d6")), 3.4)
	dot(hh, 7.0, iron_l)
	# horn arm
	var hh2 = arm(sh + Vector2(-8, -2), (hd + Vector2(8, 4)) if bs == "horn" and s.wind else (sh + Vector2(-16, 34 + slump * 0.4)), iron, 12.0, 1.0, 22.0, 22.0)
	dot(hh2, 7.0, iron_l)
	if bs == "horn" and s.wind:
		var hp0 = hh2
		pl([hp0 + Vector2(0, -4), hp0 + Vector2(26, -14), hp0 + Vector2(30, 2), hp0 + Vector2(0, 6)], fc(BONE), 2.4)
		for i in 3:
			c.draw_arc(hp0 + Vector2(34, -4), 10.0 + i * 9.0 + fposmod(tm * 40.0, 9.0), -0.9, 0.9, 6, Color(1.0, 0.55, 0.3, 0.7 - i * 0.2), 3.0, true)
	if bs == "gates" and s.wind and not low_fx:
		for i in 3:
			c.draw_arc(sh + Vector2(40, -20), 12.0 + i * 8.0, -1.2, 1.2, 8, Color(0.6, 0.45, 0.95, 0.7 - i * 0.2), 3.0, true)
	# helm and flame crown
	var hp = hd + Vector2(2.0 + slump * 0.3, 2.0 + slump * 0.4)
	pl([hp + Vector2(-14, 12), hp + Vector2(-14, -6), hp + Vector2(-7, -15), hp + Vector2(8, -15), hp + Vector2(15, -6), hp + Vector2(14, 12)], iron_l, 3.0)
	ln(hp + Vector2(-8, -2), hp + Vector2(13, -2), ink, 7.0)
	ln(hp + Vector2(-6, -2), hp + Vector2(12, -2), hot, 3.6 * (1.0 + 0.3 * bp))
	var fh = 14.0 + bp * 7.0 + (6.0 if s.wind else 0.0)
	for i in 5:
		var fx0 = -11.0 + i * 5.5
		pf([hp + Vector2(fx0 - 3.5, -14), hp + Vector2(fx0 + sin(tm * 8.0 + i) * 2.0, -14 - fh - (i % 2) * 7.0), hp + Vector2(fx0 + 3.5, -14)], fc(RUST) if i % 2 == 0 else fc(EMBER))
	if bp >= 2 and not low_fx:
		for i in 6:
			var k = fposmod(tm * 1.2 + i * 0.17, 1.0)
			c.draw_circle(sh + Vector2(-30 + i * 12, 20 - k * 80), 3.4 * (1.0 - k) + 1.0, Color(1.0, 0.5, 0.2, 0.7 * (1.0 - k) * ink.a))
	if s.open and not low_fx:
		smoke(sh + Vector2(-10, -12), 3, 1.2, Color(0.9, 0.9, 0.9))
	a_head = hp + Vector2(0, -42)
	a_sh = sh
	a_back = sh + Vector2(-22, 0)
