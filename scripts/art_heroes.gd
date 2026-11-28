extends "res://scripts/art_units2.gd"
## Hero figures. `hero_<id>()` is picked by ArtRig.draw_figure() when the unit has hero_id == id
## (Content.HEROES index). Each hero has a bespoke palette (via fc(), which applies hit-flash/fade)
## and silhouette. A hero with no hero_<id> falls back to its weapon kind (kind_<name>).

# ---- 0 ASH, the Vanguard: plate knight, tall red plume, long crimson cape, two-handed greatsword -------
func hero_0():
	skeleton(30.0, 25.0, 11.0, 12.0, 0.0, 1.5)
	var steel = fc(Color("b9c1c2"))
	var steel_d = fc(Color("7b8587"))
	var red = fc(Color("c4492f"))
	var red_d = fc(Color("8a2c20"))
	var gold = fc(GOLD)
	cape(sh + Vector2(-3, -1), 44.0, 22.0, red, red_d, 1.0)
	var d = Vector2.from_angle(lerp3(-1.15, -2.55, 0.9))
	var g = sh + Vector2(lerp3(15.0, -2.0, 25.0), lerp3(5.0, -18.0, 11.0))
	arm(sh + Vector2(-2, 1), g - d * 8.0, steel_d, 5.4)
	legs(7.0, steel_d)
	for k in [kn_b, kn_f]:
		c.draw_circle(k, 4.2, ink)
		c.draw_circle(k, 3.0, steel)
	torso(12.5, 11.0, steel)
	pf([sh + Vector2(-5, 0), sh + Vector2(5, 0), hip + Vector2(6, 4), hip + Vector2(-6, 4)], red)
	ln(sh + Vector2(0, -1), hip + Vector2(0, 4), gold, 2.4)
	c.draw_colored_polygon(star_pts((sh + hip) * 0.5 + Vector2(1, 0), 6.0, 2.6, 4, 0.0), gold)
	# helm
	var r = 11.0
	dot(hd, r, steel)
	pl([hd + Vector2(-r - 1, r * 0.6), hd + Vector2(-r - 1, -r * 0.3), hd + Vector2(-r * 0.4, -r * 1.15), hd + Vector2(r * 0.6, -r * 1.1), hd + Vector2(r + 1, -r * 0.2), hd + Vector2(r + 1, r * 0.6)], steel)
	ln(hd + Vector2(-r * 0.1, -r * 0.3), hd + Vector2(r + 0.8, -r * 0.3), ink, 3.2)
	ln(hd + Vector2(r * 0.45, -r * 0.3), hd + Vector2(r * 0.45, r * 0.65), ink, 2.2)
	ln(hd + Vector2(r * 0.9, -r * 0.1), hd + Vector2(r * 0.9, r * 0.2), fc(EMBER), 2.0)
	ribbon(hd + Vector2(-2, -r * 1.1), 30.0, 6, 3.0, 6.0, red, 0.6, -0.3)
	ln(hd + Vector2(-2, -r * 1.2), hd + Vector2(r * 0.4, -r * 1.2), gold, 3.0)
	# pauldron
	pl([sh + Vector2(-7, 3), sh + Vector2(-5, -9), sh + Vector2(9, -9), sh + Vector2(10, 3)], steel, 2.0)
	pf([sh + Vector2(2, -9), sh + Vector2(5, -17), sh + Vector2(9, -9)], steel_d)
	# greatsword
	var base = g - d * 10.0
	var tip = g + d * 62.0
	var n = Vector2(-d.y, d.x)
	slash_trail(sh + Vector2(2, 0), 56.0, atan2(d.y, d.x), 1.9, fc(Color("ffd9a0")), 7.0)
	pl([g + d * 4.0 + n * 4.4, tip - d * 10.0 + n * 4.4, tip, tip - d * 10.0 - n * 4.4, g + d * 4.0 - n * 4.4], fc(Color("e8ecec")), 2.0)
	ln(g + d * 8.0, tip - d * 12.0, steel_d, 1.8)
	ln(g - n * 8.0, g + n * 8.0, gold, 4.0)
	ln(base, g, ink, 5.0)
	ln(base, g, red_d, 3.0)
	c.draw_circle(base, 3.6, gold)
	var h2 = arm(sh + Vector2(2, 1), g + d * 2.0, steel, 5.6)
	hand(h2, steel)
	a_head = hd + Vector2(0, -r * 1.5)

# ---- 1 WREN, the Sharpshot: feathered cap, wren on the shoulder, tall glowing bow ---------------------
func hero_1():
	skeleton(30.0, 22.0, 10.5, 12.0, 0.0, -1.5)
	var green = fc(Color("4a8750"))
	var green_d = fc(Color("2f5f39"))
	var leaf = fc(Color("a5cf74"))
	var wood = fc(Color("9a7650"))
	var gold = fc(GOLD)
	var draw_amt = clampf(-sw, 0.0, 1.0)
	cape(sh + Vector2(-2, -1), 28.0, 14.0, green_d, leaf, 2.0)
	pl([sh + Vector2(-12, -10), sh + Vector2(-6, -12), sh + Vector2(2, 15), sh + Vector2(-5, 17)], wood, 1.6)
	for i in 4:
		ln(sh + Vector2(-10 + i * 2.2, -11 - i * 0.4), sh + Vector2(-12 + i * 2.4, -18 - i), leaf if i % 2 == 0 else gold, 1.8)
	legs(5.4)
	ln(kn_f + Vector2(0, 2), ft_f + Vector2(1, -4), green, 4.0)
	torso(7.0, 8.0, green)
	ln(sh + Vector2(-5, 3), hip + Vector2(6, 2), wood, 3.0)
	belt(8.0)
	var r = 10.5
	dot(hd, r, fc(Color("f3dfc4")))
	c.draw_circle(hd + Vector2(r * 0.38, -r * 0.05), 1.9, ink)
	c.draw_circle(hd + Vector2(r * 0.3, r * 0.4), 1.3, Color(RUST.r, RUST.g, RUST.b, 0.35 * ink.a))
	pl([hd + Vector2(-r * 1.3, -r * 0.1), hd + Vector2(-r * 0.7, -r * 1.2), hd + Vector2(r * 0.7, -r * 1.1), hd + Vector2(r * 1.5, -r * 0.2), hd + Vector2(r * 0.2, -r * 0.45)], green)
	# long feather
	var fp = PackedVector2Array()
	for i in 6:
		var k = i / 5.0
		fp.append(hd + Vector2(-r * 0.5 - 26.0 * k, -r * 1.1 - 6.0 * k + sin(tm * 4.0 + i) * 2.0 * k - 3.0 * sin(k * PI)))
	c.draw_polyline(fp, ink, 6.0, true)
	c.draw_polyline(fp, gold, 3.6, true)
	c.draw_polyline(fp, leaf, 1.4, true)
	# wren on shoulder
	var bp = sh + Vector2(-1, -12 - absf(sin(tm * 3.0)) * 1.2 - swing * 2.0)
	dot(bp, 4.6, fc(Color("a77c52")))
	dot(bp + Vector2(4.2, -2.2), 2.6, fc(Color("a77c52")))
	pf([bp + Vector2(6, -3), bp + Vector2(10, -1.8), bp + Vector2(6, -1)], gold)
	pf([bp + Vector2(-3, 1), bp + Vector2(-9, -3 - swing * 5.0 + sin(tm * 8.0) * 1.2), bp + Vector2(-5, 3)], fc(Color("8a6140")))
	c.draw_circle(bp + Vector2(5, -2.6), 0.9, ink)
	# bow
	var g = sh + Vector2(21, 3)
	var R = 29.0
	var cc = g + Vector2(-R + 3.0, 0)
	var tip_u = cc + Vector2(cos(1.05), -sin(1.05)) * R
	var tip_d = cc + Vector2(cos(1.05), sin(1.05)) * R
	var nock = Vector2(tip_u.x, g.y).lerp(sh + Vector2(5, 4), draw_amt)
	var bh = arm(sh + Vector2(-2, 1), nock if draw_amt > 0.02 else Vector2(sh.x - 4, sh.y + 14).lerp(Vector2(sh.x + 6, sh.y + 6), clampf(sw, 0.0, 1.0)), green)
	c.draw_arc(cc, R, -1.05, 1.05, 16, ink, 6.4, true)
	c.draw_arc(cc, R, -1.05, 1.05, 16, wood, 3.6, true)
	c.draw_arc(cc, R, -0.7, 0.7, 12, gold, 1.8, true)
	ln(tip_u, nock, fc(Color("fff3b8")), 1.8)
	ln(nock, tip_d, fc(Color("fff3b8")), 1.8)
	if draw_amt > 0.08:
		ln(nock, Vector2(g.x + 8, g.y), fc(Color("f1ebdc")), 2.4)
		pf([Vector2(g.x + 6, g.y - 3.4), Vector2(g.x + 15, g.y), Vector2(g.x + 6, g.y + 3.4)], gold)
		if not low_fx:
			c.draw_circle(Vector2(g.x + 12, g.y), 5.0 + draw_amt * 4.0, Color(1.0, 0.9, 0.5, 0.35 * ink.a))
	var h = arm(sh + Vector2(2, 1), g, green)
	hand(bh, fc(Color("f3dfc4")))
	hand(h, fc(Color("f3dfc4")))
	a_head = hd + Vector2(0, -r * 1.4)

# ---- 2 EMBER, the Spellbinder: living flame hair, violet robe, floating fire orb -------------------------
func hero_2():
	skeleton(28.0, 22.0, 10.5, 8.0)
	var violet = fc(Color("6d4a8f"))
	var violet_d = fc(Color("46305f"))
	var orange = fc(Color("f2823a"))
	var gold = fc(GOLD)
	var sway = sin(ph) * 2.0 * mv
	# flame hair behind
	var hb = hd + Vector2(-3, -4)
	for i in 5:
		var k = i / 4.0
		var h = 20.0 + 9.0 * sin(k * PI) + sin(tm * 8.0 + i * 1.7) * 3.0 + charge * 5.0
		var base = hb + Vector2(-7 - k * 9.0 + sway, 5 - k * 3.0 + (1.0 - k) * -6.0)
		var tip = base + Vector2(-9 - mv * 8.0 - (1.0 - k) * 3.0, -h * 0.6 + sin(tm * 6.0 + i) * 3.0)
		pf([base + Vector2(0, 5), base + Vector2(-2, -5), tip, base + Vector2(6, -4)], fc(RUST) if i % 2 == 0 else orange)
	arm(sh + Vector2(-2, 1), sh + Vector2(-10, 12), violet)
	pl([sh + Vector2(-8, 0), sh + Vector2(8, 0), Vector2(16 + sway, -2), Vector2(-15 + sway, -2)], violet)
	pf([sh + Vector2(0, 1), Vector2(sway + 7, -2), Vector2(sway - 6, -2)], orange)
	ln(sh + Vector2(0, 2), Vector2(sway, -2), ink, 1.4)
	ln(Vector2(-15 + sway, -3), Vector2(16 + sway, -3), gold, 3.0)
	ln(sh + Vector2(-8, 3), hip + Vector2(8, 4), orange, 4.0)
	c.draw_circle(hip + Vector2(8, 4), 3.2, gold)
	var r = 10.5
	dot(hd, r, fc(Color("f4dcc4")))
	c.draw_circle(hd + Vector2(r * 0.38, -r * 0.05), 1.9, ink)
	c.draw_circle(hd + Vector2(r * 0.3, r * 0.4), 1.3, Color(RUST.r, RUST.g, RUST.b, 0.4 * ink.a))
	# fringe + front flame
	pf([hd + Vector2(-r - 1, 2), hd + Vector2(-r, -r * 0.9), hd + Vector2(-r * 0.2, -r - 2), hd + Vector2(r * 0.8, -r * 0.8), hd + Vector2(r * 0.4, -r * 0.35), hd + Vector2(-r * 0.4, -r * 0.2)], orange)
	flame(hd + Vector2(-1, -r - 1), 13.0 + charge * 6.0, 10.0, fc(RUST), 0.5)
	flame(hd + Vector2(-1, -r - 1), 9.0 + charge * 4.0, 6.0, fc(Color("ffd36b")), 1.5)
	# crystal staff + orbiting fire orb
	var h = sh + Vector2(15, 9)
	var d = Vector2.from_angle(lerp3(-1.5, -2.0, -0.55))
	var top = h + d * 46.0
	var bot = h - d * 28.0
	var hh = arm(sh + Vector2(2, 1), h, violet)
	ln(bot, top, ink, 5.0)
	ln(bot, top, fc(Color("8a5f3f")), 2.8)
	var cr = top + d * 4.0
	var nn = Vector2(-d.y, d.x)
	pl([cr + d * 9.0, cr + nn * 5.0, cr - d * 4.0, cr - nn * 5.0], orange, 1.8)
	if not low_fx:
		c.draw_circle(cr, 8.0 + charge * 8.0 + swing * 8.0, Color(1.0, 0.65, 0.25, 0.28 * ink.a))
	var oc = sh + Vector2(-16, -12) + Vector2(cos(tm * 2.4) * 4.0, sin(tm * 3.3) * 4.0)
	if not low_fx:
		c.draw_circle(oc, 8.0, Color(1.0, 0.6, 0.2, 0.25 * ink.a))
	flame(oc + Vector2(0, 5), 11.0, 10.0, fc(RUST), 0.2)
	flame(oc + Vector2(0, 5), 7.0, 6.0, fc(Color("ffd36b")), 1.0)
	hand(hh, fc(Color("f4dcc4")))
	a_head = hd + Vector2(0, -r * 2.0)

# ---- 3 FLINT, the Ironheart: stocky, huge tower shield with a gold heart, warhammer, tattered banner ------
func hero_3():
	skeleton(22.0, 26.0, 12.5, 8.0, 0.0, 1.5)
	var steel = fc(Color("8fa3b2"))
	var steel_d = fc(Color("5a6c7a"))
	var navy = fc(Color("3f5d78"))
	var gold = fc(GOLD)
	var r = 12.5
	# banner pole
	ln(sh + Vector2(-14, 14), sh + Vector2(-14, -48), ink, 3.4)
	pf([sh + Vector2(-14, -48), sh + Vector2(-14, -22), sh + Vector2(-14 - 14 - sin(tm * 5.0) * 3.0, -25), sh + Vector2(-27, -32 + sin(tm * 4.0)), sh + Vector2(-14 - 14, -45)], navy)
	c.draw_colored_polygon(star_pts(sh + Vector2(-21, -35), 4.4, 3.0, 4, PI * 0.25), gold)
	# hammer on the back hand
	var hd_ang = lerp3(-1.3, -2.1, 0.7)
	var hv = Vector2.from_angle(hd_ang)
	var hg = sh + Vector2(lerp3(-6.0, -8.0, 14.0), lerp3(-8.0, -18.0, 4.0))
	var hhd = hg + hv * 34.0
	arm(sh + Vector2(-2, 1), hg, steel_d, 6.0)
	ln(hg - hv * 6.0, hhd, ink, 5.6)
	ln(hg - hv * 6.0, hhd, fc(Color("8a6140")), 3.2)
	var hn = Vector2(-hv.y, hv.x)
	pl([hhd + hn * 9.0 - hv * 6.0, hhd + hn * 9.0 + hv * 9.0, hhd - hn * 9.0 + hv * 9.0, hhd - hn * 9.0 - hv * 6.0], steel, 2.2)
	slash_trail(sh, 44.0, hd_ang, 1.5, fc(Color("d8e4ee")), 7.0)
	legs(8.0, steel_d)
	torso(15.0, 16.0, steel)
	pl([sh + Vector2(-7, 0), sh + Vector2(7, 0), hip + Vector2(8, 2), hip + Vector2(-8, 2)], navy, 1.6)
	dot(hd + Vector2(0, 0), r, fc(Color("f0d8be")))
	pl([hd + Vector2(-r - 1, r * 0.7), hd + Vector2(-r - 2, -r * 0.2), hd + Vector2(-r * 0.6, -r * 1.2), hd + Vector2(r * 0.6, -r * 1.2), hd + Vector2(r + 2, -r * 0.2), hd + Vector2(r + 1, r * 0.7)], steel, 2.4)
	ln(hd + Vector2(-r * 0.1, -r * 0.05), hd + Vector2(r + 1.5, -r * 0.05), ink, 3.2)
	ln(hd + Vector2(r * 0.55, -r * 0.05), hd + Vector2(r * 0.55, r * 0.7), ink, 2.0)
	ln(hd + Vector2(-r * 0.2, -r * 1.2), hd + Vector2(-r * 0.2, -r * 1.7), gold, 4.0)
	ln(hd + Vector2(-r * 0.9, -r * 0.8), hd + Vector2(r * 0.9, -r * 0.8), gold, 2.4)
	# shield
	var sc = sh + Vector2(17.0 + maxf(sw, 0.0) * 9.0 + minf(sw, 0.0) * 3.0 - hitf * 3.0 + guard * 14.0, 14.0 - guard * 6.0)
	arm(sh + Vector2(2, 1), sc + Vector2(-5, -6), steel, 6.0)
	pl([sc + Vector2(-15, -33), sc + Vector2(15, -33), sc + Vector2(17, 8), sc + Vector2(0, 38), sc + Vector2(-17, 8)], steel_d, 3.0)
	pl([sc + Vector2(-11, -28), sc + Vector2(11, -28), sc + Vector2(13, 6), sc + Vector2(0, 31), sc + Vector2(-13, 6)], navy, 1.6)
	# gold heart
	var hp = sc + Vector2(0, -5)
	c.draw_circle(hp + Vector2(-4.5, -3), 5.8, ink)
	c.draw_circle(hp + Vector2(4.5, -3), 5.8, ink)
	pf([hp + Vector2(-10.5, -1), hp + Vector2(10.5, -1), hp + Vector2(0, 12)], ink)
	c.draw_circle(hp + Vector2(-4.5, -3), 4.4, gold)
	c.draw_circle(hp + Vector2(4.5, -3), 4.4, gold)
	pf([hp + Vector2(-8.6, -1), hp + Vector2(8.6, -1), hp + Vector2(0, 9.6)], gold)
	for yy in [-26.0, 18.0]:
		c.draw_circle(sc + Vector2(-9, yy), 1.7, gold)
		c.draw_circle(sc + Vector2(9, yy), 1.7, gold)
	a_head = hd + Vector2(0, -r * 1.7)

# ---- 4 NYX, the Windblade: indigo shadow, crescent mask, streaming scarves, curved twin blades, afterimage ---
func _curve_blade(h: Vector2, ang: float, length: float, col: Color, glow_col: Color):
	var pts = PackedVector2Array()
	var d = Vector2.from_angle(ang)
	var n = Vector2(-d.y, d.x)
	for i in 8:
		var k = i / 7.0
		pts.append(h + d * length * k + n * sin(k * PI * 0.5) * 6.0)
	c.draw_polyline(pts, ink, 5.2, true)
	c.draw_polyline(pts, col, 3.0, true)
	if not low_fx:
		var gcol = glow_col
		gcol.a = 0.4 * ink.a
		c.draw_polyline(pts, gcol, 6.0, true)

func hero_4():
	skeleton(28.0, 18.0, 11.5, 14.0, 4.0, 5.0)
	var indigo = fc(Color("4a4486"))
	var indigo_d = fc(Color("2c2754"))
	var violet = fc(Color("a58cf0"))
	var moon = fc(Color("f3ecdb"))
	var r = 11.5
	if mv > 0.3 and not low_fx:
		for gi in 2:
			var o = Vector2(-9.0 * (gi + 1), 0)
			var al = 0.18 - gi * 0.06
			c.draw_colored_polygon(PackedVector2Array([hip + o + Vector2(-6, 0), hip + o + Vector2(6, 0), sh + o + Vector2(6, 0), sh + o + Vector2(-6, 0)]), Color(violet.r, violet.g, violet.b, al * ink.a))
			c.draw_circle(hd + o, r, Color(violet.r, violet.g, violet.b, al * ink.a))
	ribbon(hd + Vector2(-5, 8), 50.0, 8, 5.0, 5.4, violet, 0.5)
	ribbon(hd + Vector2(-4, 4), 40.0, 7, 4.0, 4.4, indigo, 2.0, 0.1)
	var bh = arm(sh + Vector2(-2, 1), sh + Vector2(lerp3(-6.0, -13.0, 17.0), lerp3(13.0, 3.0, 13.0)), indigo)
	_curve_blade(bh, lerp3(0.3, -2.2, 0.55), 21.0, fc(Color("d8dde8")), violet)
	hand(bh, moon)
	legs(5.0)
	torso(6.5, 7.5, indigo)
	ln(sh + Vector2(-5, 0), hip + Vector2(6, 3), violet, 3.0)
	belt(7.5)
	# hood with a long tip, crescent mask
	dot(hd, r, indigo_d)
	pf([hd + Vector2(-r - 3, r * 0.6), hd + Vector2(-r - 4, -r * 0.5), hd + Vector2(-r * 0.2, -r - 4), hd + Vector2(r * 0.95, -r * 0.7), hd + Vector2(r * 0.3, -r * 0.3), hd + Vector2(-r * 0.4, -r * 0.1)], indigo)
	pf([hd + Vector2(-r - 4, -r * 0.4), hd + Vector2(-r - 17, -r * 0.3 + sin(tm * 5.0) * 3.0), hd + Vector2(-r - 2, -r * 0.9)], indigo)
	c.draw_arc(hd + Vector2(r * 0.15, r * 0.2), r * 0.72, -0.6, 2.2, 10, moon, 4.6, true)
	c.draw_circle(hd + Vector2(r * 0.55, -r * 0.12), 2.2, fc(Color("d8c8ff")))
	ln(hd + Vector2(r * 0.15, -r * 0.2), hd + Vector2(r * 0.85, -r * 0.12), violet, 2.8)
	var ang = lerp3(-0.3, -2.2, 0.2)
	var h = arm(sh + Vector2(2, 1), sh + Vector2(lerp3(13.0, -2.0, 26.0), lerp3(8.0, 0.0, 5.0)), indigo)
	slash_trail(sh + Vector2(4, 0), 32.0, ang, 2.0, violet, 6.0)
	_curve_blade(h, ang, 23.0, fc(Color("d8dde8")), violet)
	hand(h, moon)
	a_head = hd + Vector2(0, -r * 1.3)

# ---- 5 SOL, the Skykeeper: hovering golden guardian, rotating sun halo, white wings, spear of daylight ------
func hero_5():
	skeleton(28.0, 23.0, 11.0, 9.0, 0.0, 0.0, 9.0 + sin(tm * 2.6) * 1.5)
	var white = fc(Color("f6f1e4"))
	var gold = fc(GOLD)
	var gold_d = fc(Color("b8801f"))
	var r = 11.0
	var flap = sin(tm * 3.2) * 0.25 + lerp3(0.0, -0.5, 0.45)
	_feathers(sh + Vector2(-1, 0), -1.45 + flap, -0.36, 5, 48.0, white.darkened(0.12), ink)
	_feathers(sh + Vector2(-3, 3), -1.95 + flap, -0.36, 5, 54.0, white, ink)
	# sun halo
	var sp = hd + Vector2(-2, 0)
	if not low_fx:
		c.draw_circle(sp, 25.0, Color(1.0, 0.9, 0.5, 0.18 * ink.a))
	for i in 12:
		var a = tm * 0.8 + i * TAU / 12.0
		pf([sp + Vector2.from_angle(a - 0.1) * 17.0, sp + Vector2.from_angle(a) * (24.0 if i % 2 == 0 else 20.0), sp + Vector2.from_angle(a + 0.1) * 17.0], gold)
	c.draw_circle(sp, 17.0, ink)
	c.draw_circle(sp, 15.2, gold)
	arm(sh + Vector2(-2, 1), sh + Vector2(-9, 12), white)
	# robe tail
	pl([sh + Vector2(-9, 0), sh + Vector2(9, 0), Vector2(15 + sin(tm * 3.0) * 2.0, -9), Vector2(4, -2), Vector2(-5, -10), Vector2(-15 + sin(tm * 3.0 + 1.0) * 2.0, -9)], white)
	ln(Vector2(-14, -10), Vector2(14, -9), gold, 3.0)
	torso(9.0, 9.5, gold)
	pf([sh + Vector2(-4, 1), sh + Vector2(4, 1), hip + Vector2(5, 3), hip + Vector2(-5, 3)], white)
	c.draw_colored_polygon(star_pts((sh + hip) * 0.5 + Vector2(1, 0), 5.0, 2.2, 4, 0.0), gold)
	dot(hd, r, fc(Color("f8e8cf")))
	c.draw_circle(hd + Vector2(r * 0.38, -r * 0.05), 1.9, ink)
	c.draw_circle(hd + Vector2(r * 0.3, r * 0.4), 1.3, Color(RUST.r, RUST.g, RUST.b, 0.35 * ink.a))
	pf([hd + Vector2(-r - 1, 3), hd + Vector2(-r, -r * 0.8), hd + Vector2(-r * 0.1, -r - 1.5), hd + Vector2(r * 0.7, -r * 0.8), hd + Vector2(r * 0.4, -r * 0.4), hd + Vector2(-r * 0.4, -r * 0.1)], gold)
	# spear of daylight
	var d = Vector2.from_angle(lerp3(-1.2, -1.9, -0.4))
	var g = sh + Vector2(15, 11)
	var top = g + d * 56.0
	var bot = g - d * 26.0
	var hh = arm(sh + Vector2(2, 1), g, white)
	ln(bot, top, ink, 5.2)
	ln(bot, top, gold, 3.0)
	var nn = Vector2(-d.y, d.x)
	pf([top + nn * 5.0, top + d * 15.0, top - nn * 5.0, top - d * 2.0], fc(Color("fff3b8")))
	if not low_fx:
		c.draw_circle(top, 8.0 + charge * 9.0 + swing * 9.0, Color(1.0, 0.95, 0.65, 0.3 * ink.a))
	hand(hh, fc(Color("f8e8cf")))
	a_head = hd + Vector2(0, -26)
