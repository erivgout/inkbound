extends "res://scripts/art_units_b.gd"
## Machine / mount / flier classes: Ironwalker, Lancer, Kite Rider, Stormwing. Five-tier evolutions per class (see art_rig.gd TIERS).


func smoke(p: Vector2, n: int = 3, speed: float = 0.8, col: Color = Color(0.85, 0.82, 0.74)):
	if low_fx:
		return
	for i in n:
		var t = fposmod(tm * speed + i / float(n), 1.0)
		var cc = col
		cc.a = (1.0 - t) * 0.7 * ink.a
		c.draw_circle(p + Vector2(-8.0 * t - 1.0, -22.0 * t), 3.0 + 6.0 * t, cc)

# ---- Ironwalker: tin-can walker, smokestack, recoiling anti-air cannon ----------------------------------
# League : 1 tin can, one stack, single cannon | 2 bronze-riveted plates, twin stacks, brow band, shoulder plate
#          3 steel war-walker, finned helm, twin-barrel cannon, tall stacks | 4 gold-and-crimson, plumed crown, banner, rocket pods
#          5 clockwork colossus: taller, spinning gear halo, glowing core, triple cannon, pearl-gold plate
# Cinder : 1 scavenged scrap can with horns | 2 rusted, spiked shoulders, furnace grate, taller horns | 3 smoking furnace-walker,
#          horn crown, back vents, twin-barrel | 4 molten crown, back spikes fan, belching stacks, cracked core | 5 obsidian siege engine:
#          flame crown, flame jets, white-hot core, iron ring, triple cannon
const ROBOT_LEG = [24.0, 24.5, 25.5, 26.5, 30.0]
const ROBOT_TORSO = [30.0, 30.5, 31.5, 32.5, 34.0]
const ROBOT_TW = [17.0, 17.5, 18.5, 19.5, 21.0]
const ROBOT_BARRELS = [1, 1, 2, 2, 3]
const ROBOT_LEN = [29.0, 31.0, 33.0, 36.0, 40.0]

func _robot_stack(off: Vector2, h: float, col: Color, cap: Color, puff: Color, n: int = 3):
	var a = sh + off
	pl([a + Vector2(-3.5, 6), a + Vector2(-3.5, -h), a + Vector2(3.5, -h), a + Vector2(3.5, 6)], col, 1.8)
	ln(a + Vector2(-4.8, -h), a + Vector2(4.8, -h), cap, 3.0)
	if n > 0:
		smoke(a + Vector2(0, -h - 2), n, 0.9, puff)

func _robot_back(k: int, e: bool):
	var sc = STEEL_D if k == 0 else mt_d
	if not e:
		match k:
			0:
				_robot_stack(Vector2(-11.5, 0), 10.0, sc, sc, Color(0.85, 0.82, 0.74))
			1:
				_robot_stack(Vector2(-11.5, 0), 12.0, sc, trim, Color(0.85, 0.82, 0.74))
				_robot_stack(Vector2(-19, 3), 7.0, sc, trim, Color(0.85, 0.82, 0.74), 2)
			2:
				_robot_stack(Vector2(-11.5, 0), 16.0, sc, trim, Color(0.9, 0.9, 0.88))
				_robot_stack(Vector2(-19, 3), 10.0, sc, trim, Color(0.9, 0.9, 0.88), 2)
			3:
				_robot_stack(Vector2(-12, 0), 14.0, sc, trim, Color(0.95, 0.92, 0.85), 2)
				banner(sh + Vector2(-20, 6), 38.0, 15.0, accent, trim)
			4:
				_gear_halo(sh + Vector2(-9, -6), 24.0, hot, mt_d)
				_robot_stack(Vector2(-12, 0), 14.0, sc, trim, Color(1, 0.96, 0.8), 2)
	else:
		var puff = Color(0.4, 0.36, 0.36)
		match k:
			0:
				_robot_stack(Vector2(-11.5, 0), 10.0, sc, sc, Color(0.4, 0.38, 0.38))
			1:
				_robot_stack(Vector2(-11.5, 0), 13.0, sc, trim, puff)
				pf([sh + Vector2(-15, -13), sh + Vector2(-11.5, -22), sh + Vector2(-8, -13)], BONE)
			2:
				_robot_stack(Vector2(-11.5, 0), 17.0, sc, trim, puff)
				_robot_stack(Vector2(-19, 3), 10.0, sc, trim, puff, 2)
				motes(sh + Vector2(-12, -22), 6.0, 20.0, 4, hot, 1.0, 1.4)
			3:
				for i in 3:
					var a = -2.55 + i * 0.5
					var d = Vector2.from_angle(a)
					pl([sh + Vector2(-6, 0) + d * 6.0 + Vector2(-d.y, d.x) * 3.5, sh + Vector2(-6, 0) + d * 24.0, sh + Vector2(-6, 0) + d * 6.0 - Vector2(-d.y, d.x) * 3.5], mt_d, 1.4)
				_robot_stack(Vector2(-12, 2), 16.0, sc, trim, puff)
				motes(sh + Vector2(-12, -20), 7.0, 22.0, 5, hot, 1.1, 1.5)
			4:
				_iron_ring(sh + Vector2(-9, -6), 25.0, mt, hot)
				_robot_stack(Vector2(-12, 2), 16.0, sc, hot, puff, 0)
				flame(sh + Vector2(-12, -14), 16.0, 9.0, hot, 1.0)
				flame(sh + Vector2(-12, -14), 10.0, 5.0, trim, 2.5)
				motes(sh + Vector2(-12, -26), 9.0, 26.0, 6, hot, 1.2, 1.5)

func _gear_halo(cen: Vector2, r: float, col: Color, rim: Color):
	## Mythic League: a slowly turning clockwork ring behind the walker.
	var rot = tm * 0.7
	c.draw_arc(cen, r, 0.0, TAU, 10, ink, 6.0, true)
	c.draw_arc(cen, r, 0.0, TAU, 10, rim, 3.6, true)
	if lod == 0:
		for i in 6:
			var d = Vector2.from_angle(rot + i * TAU / 6.0)
			var n = Vector2(-d.y, d.x)
			pf([cen + d * (r - 1.0) + n * 3.4, cen + d * (r + 5.0) + n * 2.0, cen + d * (r + 5.0) - n * 2.0, cen + d * (r - 1.0) - n * 3.4], rim)
		for i in 3:
			var d = Vector2.from_angle(rot + i * TAU / 3.0)
			ln(cen, cen + d * (r - 2.0), col, 1.8)
	dot(cen, 3.4, col)

func _iron_ring(cen: Vector2, r: float, rim: Color, col: Color):
	## Mythic Cinder: a rim of black iron with embers racing round it.
	c.draw_arc(cen, r, 0.0, TAU, 10, ink, 6.0, true)
	c.draw_arc(cen, r, 0.0, TAU, 10, rim, 3.2, true)
	for i in 3:
		var a = tm * 1.4 + i * TAU / 3.0
		var q = cen + Vector2.from_angle(a) * r
		pf([q + Vector2(-2.5, 3.5), q + Vector2(0, -6.0), q + Vector2(2.5, 3.5)], col)

func _robot_chest(k: int, e: bool, mid: Vector2, panel: Color):
	var hw = 9.0 + k * 0.5
	pl([mid + Vector2(-hw, -9), mid + Vector2(hw, -9), mid + Vector2(hw, 9), mid + Vector2(-hw, 9)], panel, 1.6)
	for yy in [-12.0, 12.0]:
		c.draw_circle(mid + Vector2(-hw - 4, yy), 1.6, ink)
		c.draw_circle(mid + Vector2(hw + 4, yy), 1.6, ink)
	var core = mid + Vector2(2, 0)
	if not e:
		if k >= 1:
			ln(mid + Vector2(-hw, -9), mid + Vector2(hw, -9), trim, 2.6)
			ln(mid + Vector2(-hw, 9), mid + Vector2(hw, 9), trim, 2.6)
		if k >= 2:
			ln(mid + Vector2(-hw - 3, -14), mid + Vector2(hw + 3, 14), accent, 2.6)
		if k >= 3:
			ln(mid + Vector2(-hw - 3, 14), mid + Vector2(hw + 3, -14), trim, 2.6)
		if k == 4:
			glow_disc(core, 14.0, hot, 0.28)
		gem(core, 4.6 + k * 0.7, glow)
		var rr = 3.0 + k * 0.4
		ln(core, core + Vector2(cos(tm * 3.0) * rr, sin(tm * 3.0) * rr), ink, 1.4)
		if k == 4:
			c.draw_arc(core, 9.0, tm * 2.0, tm * 2.0 + 4.4, 8, hot, 2.0, true)
			c.draw_arc(core, 9.0, tm * 2.0 + PI, tm * 2.0 + PI + 4.4, 8, hot, 2.0, true)
	else:
		if k >= 1:
			for i in k + 1:
				var gx = lerpf(-hw + 3.0, hw - 1.0, (i + 0.5) / (k + 1.0))
				ember_seam(mid + Vector2(gx, -8), mid + Vector2(gx, 8), 1.8 + k * 0.4, hot)
		if k >= 3:
			ember_seam(mid + Vector2(-hw, -4), mid + Vector2(-3, 2), 2.2, hot)
			ember_seam(mid + Vector2(-3, 2), mid + Vector2(hw, -2), 2.2, hot)
		if k == 4:
			glow_disc(core, 15.0, hot, 0.3)
		dot(core, 4.2 + k * 0.6, hot if k < 4 else trim)
		ln(core, core + Vector2(cos(tm * 3.0) * 3.0, sin(tm * 3.0) * 3.0), ink, 1.4)

func _robot_head(k: int, e: bool, body: Color):
	pl([hd + Vector2(-10, 6), hd + Vector2(-10, -3), hd + Vector2(-5, -9), hd + Vector2(5, -9), hd + Vector2(10, -3), hd + Vector2(10, 6)], body)
	var vis = (EMBER if e else CREAM) if k < 3 else hot
	pl([hd + Vector2(0, -4), hd + Vector2(11, -4), hd + Vector2(11, 1), hd + Vector2(0, 1)], vis.lerp(Color(1, 1, 0.8), charge), 1.4)
	var sway = sin(tm * 3.0 + ph) * 2.0
	if not e:
		match k:
			0:
				ln(hd + Vector2(-3, -9), hd + Vector2(-5 + sway, -19), ink, 2.0)
				c.draw_circle(hd + Vector2(-5 + sway, -20), 2.8, accent)
			1:
				ln(hd + Vector2(-10, -2), hd + Vector2(10, -2), trim, 2.6)
				ln(hd + Vector2(-3, -9), hd + Vector2(-5 + sway, -20), ink, 2.0)
				c.draw_circle(hd + Vector2(-5 + sway, -21), 2.8, trim)
			2:
				ln(hd + Vector2(-10, -2), hd + Vector2(10, -2), trim, 2.6)
				pl([hd + Vector2(-8, -8), hd + Vector2(8, -8), hd + Vector2(-2, -17 - sway * 0.3)], accent, 1.6)
				ln(hd + Vector2(-2, -8), hd + Vector2(-2, -16), ink, 1.2)
			3:
				ln(hd + Vector2(-10, -2), hd + Vector2(10, -2), trim, 2.6)
				ln(hd + Vector2(-10, 4), hd + Vector2(-3, 4), trim, 2.0)
				plume(hd + Vector2(-2, -9), 17.0, accent, 4.4, 1.0)
				pl([hd + Vector2(-8, -8), hd + Vector2(8, -8), hd + Vector2(7, -11), hd + Vector2(-7, -11)], trim, 1.4)
			4:
				glow_disc(hd + Vector2(0, -12), 15.0, hot, 0.2)
				crown_pts(hd + Vector2(0, -8), 8.0, 11.0, 5, trim)
				gem(hd + Vector2(0, -10), 2.4, hot)
				ln(hd + Vector2(-10, -2), hd + Vector2(10, -2), trim, 2.6)
				c.draw_arc(hd + Vector2(0, -19), 10.0, 0.4, PI - 0.4, 8, hot, 2.0, true)
	else:
		match k:
			0:
				horns(hd, 9.5, 8.0)
			1:
				horns(hd, 9.5, 10.0)
				ln(hd + Vector2(-10, -2), hd + Vector2(10, -2), trim, 2.4)
			2:
				horns(hd, 9.5, 12.0)
				pf([hd + Vector2(-2, -9), hd + Vector2(1, -22), hd + Vector2(4, -9)], mt)
			3:
				horns(hd, 9.5, 13.0)
				crown_pts(hd + Vector2(0, -8), 7.0, 8.0, 4, mt_d)
				ember_seam(hd + Vector2(-7, -10), hd + Vector2(7, -10), 2.0, hot)
			4:
				horns(hd, 10.0, 15.0)
				glow_disc(hd + Vector2(0, -14), 15.0, hot, 0.28)
				flame(hd + Vector2(-4, -9), 16.0, 7.0, hot, 0.5)
				flame(hd + Vector2(3, -9), 20.0, 8.0, trim, 1.7)
				flame(hd + Vector2(9, -8), 12.0, 5.0, hot, 3.0)

func _robot_pauld(p: Vector2, r: float, k: int, e: bool):
	## Shoulder plate: a flat dome on the shoulder corner; Cinder plates grow thorns.
	var plate = mt if not e else mt_d
	if e:
		for i in k:
			var x = p.x + (i - (k - 1) * 0.5) * 5.0
			pf([Vector2(x - 2.2, p.y - r * 0.7), Vector2(x + 0.5, p.y - r - 4.0 - k * 1.6), Vector2(x + 2.4, p.y - r * 0.7)], BONE if k < 4 else hot)
	pl([p + Vector2(-r, 3), p + Vector2(-r * 0.8, -r * 0.6), p + Vector2(0, -r), p + Vector2(r * 0.8, -r * 0.6), p + Vector2(r, 3)], plate, 1.8)
	ln(p + Vector2(-r * 0.8, -1), p + Vector2(r * 0.8, -1), trim if not e else hot, 2.0)

func kind_robot():
	var e = is_enemy()
	var k = clampi(rank, 0, 4)
	skeleton(ROBOT_LEG[k], ROBOT_TORSO[k], 9.0, 8.0, 0.0, 0.5)
	var body = (PLUM_D if e else STEEL) if k == 0 else mt
	if k == 4 and not e:
		body = Color("e6cd85")
	var limb_c = STEEL_D if k == 0 else mt_d
	var panel = (RUST if e else main) if k == 0 else (accent if e else main)
	var mid = (hip + sh) * 0.5
	_robot_back(k, e)
	arm(sh + Vector2(-3, 1), sh + Vector2(-10, 13), limb_c, 6.0 + (1.0 if k >= 3 else 0.0))
	legs(8.5 + (1.0 if k >= 3 else 0.0), limb_c)
	torso(ROBOT_TW[k], 15.0 + k * 0.8, body)
	_robot_chest(k, e, mid, panel)
	if k >= 2:
		dot(kn_f, 3.6 + k * 0.4, mt_d if not e else mt)
		dot(kn_b, 3.6 + k * 0.4, mt_d if not e else mt)
	if k >= 3:
		pl([hip + Vector2(-ROBOT_TW[k] + 2.0, 4), hip + Vector2(ROBOT_TW[k] - 2.0, 4), hip + Vector2(ROBOT_TW[k] - 5.0, 12), hip + Vector2(-ROBOT_TW[k] + 5.0, 12)], mt_d, 1.6)
		ln(hip + Vector2(-ROBOT_TW[k] + 3.0, 5), hip + Vector2(ROBOT_TW[k] - 3.0, 5), trim, 2.2)
	if k >= 1:
		_robot_pauld(sh + Vector2(ROBOT_TW[k] - 3.0, 1.0), 4.5 + k * 0.9, k, e)
		if k >= 2:
			_robot_pauld(sh + Vector2(-ROBOT_TW[k] + 3.0, 1.0), 4.5 + k * 0.9, k, e)
	_robot_head(k, e, body)
	if e and k >= 1:
		for sx in [0.0, 1.0]:
			pf([sh + Vector2(-2 + sx * 8, -1), sh + Vector2(2 + sx * 8, -10 - k * 1.5), sh + Vector2(6 + sx * 8, -1)], BONE if k < 4 else mt_d)
	elif e:
		for sx in [0.0, 1.0]:
			pf([sh + Vector2(-2 + sx * 8, -1), sh + Vector2(2 + sx * 8, -10), sh + Vector2(6 + sx * 8, -1)], BONE)
	# shoulder rocket pods (League royal+) / vents (Cinder)
	if k >= 3 and not e:
		pl([sh + Vector2(-1, -6), sh + Vector2(9, -9), sh + Vector2(10, -4), sh + Vector2(0, -1)], mt_d, 1.4)
		for i in 3:
			c.draw_circle(sh + Vector2(2 + i * 3.0, -6.5 - i * 0.8), 1.5, hot)
	# cannon
	var mount = sh + Vector2(8, 7)
	var d = Vector2.from_angle(lerp3(-0.35, -0.5, -0.22))
	var nrm = Vector2(-d.y, d.x)
	var recoil = 7.0 * (1.0 - rec) if rec > 0.0 else charge * 3.0
	var nb = ROBOT_BARRELS[k]
	var blen = ROBOT_LEN[k]
	var bcol = STEEL_D if k == 0 else mt_d
	var tip = mount
	for i in nb:
		var off = nrm * (i - (nb - 1) * 0.5) * 5.4
		var a = mount + off + d * (3.0 - recoil)
		var b = mount + off + d * (blen - 2.0 - recoil - (i % 2) * 3.0)
		limb(a, b, 8.0 if nb < 3 else 7.0, bcol)
		ln(b - d * 3.0, b + d * 2.0, ink, 11.0 if nb < 3 else 9.5)
		if k >= 2 and not e:
			ln(a + d * 8.0, a + d * 10.0, trim, 9.0)
		elif k >= 1 and e:
			ln(a + d * 8.0, a + d * 10.0, hot, 8.0)
		tip = b
	c.draw_circle(mount, 5.0 + (1.0 if k >= 3 else 0.0), bcol)
	if charge > 0.1 and not low_fx:
		c.draw_circle(tip + d * 3.0, 3.0 + charge * 5.0, Color(1.0, 0.8, 0.4, 0.6 * ink.a))
	if rec > 0.0 and rec < 0.3 and not low_fx:
		c.draw_colored_polygon(star_pts(tip + d * 8.0, (13.0 + k * 1.5) * (1.0 - rec * 2.0), 4.0, 5, tm), EMBER if k < 4 or not e else trim)
	if k == 4 and not e:
		motes(mid + Vector2(-4, -6), 22.0, 62.0, 6, hot, 0.5, 1.6)
# ---- Lancer: galloping paper horse and rider with a couched lance --------------------------------------
# League : 1 plough horse, cloth-capped rider, short pennon lance | 2 bronze chamfron, steel helm, longer lance, small pennon
#          3 steel crinet and breastplate, helm plume, horse plume, swallow-tail pennon | 4 crimson-and-gold caparison, crowned helm,
#          cape, banner lance | 5 pearl-gold winged charger: feathered wings, halo, light lance, sparkling hooves
# Cinder : 1 scavenged black nag, horned rider | 2 bone horn on the chamfron, bone strips, spiked helm | 3 bone ribs, spiked crinet,
#          skull chamfron, tattered cloth, chain | 4 flaming mane, tattered caparison, flame lance tip, horn-crown rider | 5 hellsteed:
#          fire wings, burning hooves and tail, white-hot lance, flame crown
const HORSE_LANCE = [58.0, 62.0, 66.0, 70.0, 77.0]

func _hleg(attach: Vector2, p: float, stride: float, rest_x: float, bend: float, col: Color):
	var sx = rest_x + sin(p) * stride * mv
	var lift = maxf(0.0, cos(p)) * 11.0 * mv
	var foot = Vector2(attach.x + sx, -lift)
	var knee = ik(attach, foot, 13.5, 13.5, bend)
	limb3(attach, knee, foot, 5.0, col)
	c.draw_line(foot + Vector2(-1, 0), foot + Vector2(4, 0), ink, 4.5, true)

func _hoof_glow(attach_x: float, p: float, stride: float, rest_x: float, k: int, e: bool):
	## Mythic / late Cinder hooves leave sparks and flames.
	var sx = rest_x + sin(p) * stride * mv
	var lift = maxf(0.0, cos(p)) * 11.0 * mv
	var foot = Vector2(attach_x + sx + 1.5, -lift)
	if e:
		flame(foot + Vector2(0, 1), 9.0 + k * 1.5, 7.0, hot, attach_x)
	else:
		star4(foot + Vector2(0, -2), 4.0 + sin(tm * 6.0 + attach_x), hot, tm * 3.0)
	motes(foot + Vector2(0, -2), 5.0, 14.0, 2, hot, 1.4, 1.3)

func _horse_wings(k: int, e: bool, push: float, bobv: float, near: bool):
	var flap = sin(tm * 4.2 + (0.0 if near else 1.2)) * 0.32 + lerp3(0.0, -0.4, 0.3)
	var P = Vector2(-3 + push, -50 + bobv)
	if not near:
		_wing(P + Vector2(-2, 1), -2.2 + flap, 50.0, main if not e else deep.darkened(0.1), ink)
	else:
		if e:
			_wing(P, -2.75 + flap, 74.0, deep.lerp(hot, 0.22), hot)
		else:
			_wing(P, -2.75 + flap, 80.0, Color("f0cf78"), mt_d)

func _horse_cloth(k: int, e: bool, push: float, bobv: float):
	## Barding cloth hanging from the saddle: scalloped (League) or tattered (Cinder).
	var drop = 15.0 + k * 1.5
	var pts = [Vector2(-17 + push, -31 + bobv), Vector2(19 + push, -31 + bobv)]
	var n = 7
	for i in n:
		var x = lerpf(19.0, -17.0, float(i) / (n - 1))
		var y = -31.0 + drop + bobv + ((i % 2) * (5.0 if e else 3.0)) + sin(tm * 5.0 + i * 1.3) * 1.5 * (0.4 + mv)
		pts.append(Vector2(x + push, y))
	var fill = main
	if not e:
		fill = accent if k == 3 else main
	pl(pts, fill, 1.8)
	var hem = PackedVector2Array()
	for i in range(2, n + 2):
		hem.append(pts[i] + Vector2(0, -1.0))
	c.draw_polyline(hem, trim if not e else hot, 2.2, true)
	if k == 4 and not e:
		ln(Vector2(-12 + push, -26 + bobv), Vector2(14 + push, -26 + bobv), trim, 2.0)

func kind_horse():
	var e = is_enemy()
	var k = clampi(rank, 0, 4)
	var coat = (light if k < 4 else Color("fffaf0")) if not e else deep
	var gp = ph * 0.75
	var bobv = sin(gp * 2.0) * 2.2 * mv + sin(tm * 2.0) * 0.6 * (1.0 - mv)
	var push = maxf(sw, 0.0) * 4.0 + minf(sw, 0.0) * 2.0 - hitf * 4.0
	var plate = mt if not e else mt_d
	# wings first (behind everything)
	if k == 4:
		_horse_wings(k, e, push, bobv, false)
	# far legs
	_hleg(Vector2(19 + push, -27 + bobv), gp + 0.4, 15.0, 3.0, 1.0, coat.darkened(0.2))
	_hleg(Vector2(-19 + push, -28 + bobv), gp + 3.5, 15.0, -4.0, -1.0, coat.darkened(0.2))
	# tail
	var tb = Vector2(-27 + push, -41 + bobv)
	var tail_col = accent if not e else (RUST if k < 3 else hot)
	var tl = 14.0 + k * 3.0
	var tp = PackedVector2Array([tb, tb + Vector2(-9, 5 + sin(tm * 5.0) * 2), tb + Vector2(-17 - mv * 6, 14 + sin(tm * 5.0 + 1.0) * 3), tb + Vector2(-20 - mv * 9 - k * 2.0, 12.0 + tl + sin(tm * 5.0 + 2.0) * 4)])
	c.draw_polyline(tp, ink, 8.0, true)
	c.draw_polyline(tp, tail_col, 5.0, true)
	if e and k >= 3:
		flame(tp[3] + Vector2(0, 2), 12.0 + k * 3.0, 9.0, hot, 4.0)
	if k == 4 and not e:
		c.draw_polyline(tp, Color(1, 1, 1, 0.5 * ink.a), 1.6, true)
	if k == 4:
		_horse_wings(k, e, push, bobv, true)
	# barrel, neck, head
	pl([Vector2(-27 + push, -42 + bobv), Vector2(-18 + push, -48 + bobv), Vector2(14 + push, -49 + bobv), Vector2(27 + push, -44 + bobv), Vector2(30 + push, -32 + bobv), Vector2(20 + push, -23 + bobv), Vector2(-14 + push, -23 + bobv), Vector2(-27 + push, -29 + bobv)], coat)
	pl([Vector2(-14 + push, -44 + bobv), Vector2(14 + push, -45 + bobv), Vector2(13 + push, -28 + bobv), Vector2(-13 + push, -27 + bobv)], main if not e else PLUM, 1.6)
	ln(Vector2(-14 + push, -28 + bobv), Vector2(13 + push, -29 + bobv), accent, 3.0)
	var H = Vector2(45 + push + sw * 2.0, -67 + bobv + sin(gp * 2.0) * 1.5 * mv + sin(tm * 1.6) * 1.2 * (1.0 - mv) + hitf * 3.0)
	pl([Vector2(15 + push, -46 + bobv), Vector2(27 + push, -50 + bobv), H + Vector2(5, 6), H + Vector2(-9, 5)], coat)
	pl([H + Vector2(-7, -5), H + Vector2(4, -8), H + Vector2(16, 0), H + Vector2(17, 6), H + Vector2(5, 7), H + Vector2(-6, 5)], coat)
	pf([H + Vector2(-5, -6), H + Vector2(-2, -15), H + Vector2(2, -7)], coat)
	c.draw_circle(H + Vector2(3, -1), 1.9, (EMBER if k < 3 else hot) if e else ink)
	c.draw_circle(H + Vector2(15, 3), 1.2, ink)
	_horse_head_gear(k, e, H, push, bobv, plate)
	# mane
	for i in 6:
		var kk = i / 5.0
		var base = Vector2(lerpf(H.x - 5.0, 16.0 + push, kk), lerpf(H.y - 4.0, -47.0 + bobv, kk))
		var wv = sin(tm * 7.0 + i * 0.9) * 2.0
		if e and k >= 3 and (i % 2 == 0 or k == 4):
			flame(base + Vector2(0, 2), 10.0 + k * 2.0 + wv, 7.0, hot if i % 2 == 0 else trim, i * 0.8)
		else:
			ln(base, base + Vector2(-9 - mv * 5, 2 + wv), tail_col, 3.4)
	# armour on the barrel / neck
	_horse_armour(k, e, push, bobv, H, plate)
	# near legs
	_hleg(Vector2(21 + push, -27 + bobv), gp, 15.0, 5.0, 1.0, coat)
	_hleg(Vector2(-17 + push, -28 + bobv), gp + 3.1, 15.0, -2.0, -1.0, coat)
	if k == 4:
		_hoof_glow(21.0 + push, gp, 15.0, 5.0, k, e)
		_hoof_glow(-17.0 + push, gp + 3.1, 15.0, -2.0, k, e)
	elif e and k >= 3:
		_hoof_glow(21.0 + push, gp, 15.0, 5.0, k, e)
	if k >= 3:
		_horse_cloth(k, e, push, bobv)
	# rider
	var rhip = Vector2(-3 + push, -47 + bobv)
	var rsh = rhip + Vector2(2 + sw * 4.0 - hitf * 4.0, -20)
	var rhd = rsh + Vector2(1.5, -11.0)
	var hr = 9.5
	if k >= 3:
		cape(rsh + Vector2(-4, -2), 24.0 + k * 3.0, 14.0, accent if not e else main, trim if not e else hot, 2.0)
	var thigh = PackedVector2Array([rhip, rhip + Vector2(9, 4), rhip + Vector2(6, 17)])
	c.draw_polyline(thigh, ink, 7.0, true)
	c.draw_polyline(thigh, STEEL_D if e else main, 4.6, true)
	var rbody = main
	if k >= 2:
		rbody = plate
	pl([rhip + Vector2(-6, 2), rhip + Vector2(6, 2), rsh + Vector2(6, 0), rsh + Vector2(-6, 0)], rbody)
	ln(rsh + Vector2(0, 1), rhip + Vector2(0, 2), trim, 2.6)
	if k >= 1:
		pauldron(rsh + Vector2(4, 0), 3.8 + k * 0.5, plate, trim if not e else hot, k - 1 if e else 0, BONE)
	_horse_helm(k, e, rhd, hr)
	# lance
	var d = Vector2.from_angle(lerp3(-0.06, -0.6, -0.02))
	var nl = Vector2(-d.y, d.x)
	var g = rsh + Vector2(10 + push * 0.3, 11) + d * lerp3(0.0, -8.0, 14.0)
	var tail_p = g - d * 22.0
	var L = HORSE_LANCE[k]
	var tipp = g + d * L
	ln(tail_p, tipp, ink, 5.0)
	ln(tail_p, tipp, Color("a8805a") if k < 4 or e else trim, 2.8)
	if e:
		var hw = 3.2 + k * 0.5
		pl([tipp - d * 9.0 + nl * hw, tipp - d * 4.0 + nl * (hw + 2.0), tipp + d * 9.0, tipp - d * 4.0 - nl * (hw + 2.0), tipp - d * 9.0 - nl * hw], STEEL if k < 3 else mt, 1.6)
		if k >= 3:
			flame(tipp - d * 2.0, 10.0 + k * 2.0, 8.0, hot, 2.0)
	else:
		pl([tipp - d * 8.0 + nl * (3.2 + k * 0.3), tipp + d * 8.0, tipp - d * 8.0 - nl * (3.2 + k * 0.3)], STEEL if k < 3 else mt, 1.6)
		if k == 4:
			glow_disc(tipp, 12.0, hot, 0.3)
			ln(tipp, tipp + d * 14.0, Color(1, 1, 0.9, 0.8 * ink.a), 2.4)
	_horse_pennon(k, e, tipp - d * 10.0, d, nl)
	var hnd_p = arm(rsh + Vector2(2, 0), g + d * 10.0, rbody)
	hnd(hnd_p)
	slash_trail(rsh + Vector2(0, 0), L - 2.0, lerp3(-0.06, -0.6, -0.02), 0.4, light, 4.0)
	if k == 4 and not e:
		motes(Vector2(-2 + push, -62 + bobv), 40.0, 56.0, 5, hot, 0.5, 1.6)

func _horse_head_gear(k: int, e: bool, H: Vector2, push: float, bobv: float, plate: Color):
	if not e:
		if k == 0:
			ln(H + Vector2(4, 5), H + Vector2(-5, 3), trim, 2.2)
			return
		if k >= 1:
			pl([H + Vector2(-4, -6), H + Vector2(8, -6), H + Vector2(15, 1), H + Vector2(6, 4), H + Vector2(-3, 0)], plate, 1.6)
		if k >= 2:
			plume(H + Vector2(-3, -12), 12.0 + k * 3.0, accent, 4.0, 0.5, 0.6)
			pl([H + Vector2(-2, -7), H + Vector2(0, -12), H + Vector2(4, -6)], mt, 1.2)
		if k >= 3:
			ln(H + Vector2(-4, -6), H + Vector2(15, 1), trim, 2.0)
		if k == 4:
			gem(H + Vector2(4, -5), 2.4, hot)
			glow_disc(H + Vector2(3, -8), 10.0, hot, 0.25)
	else:
		pf([H + Vector2(3, -8), H + Vector2(8, -15), H + Vector2(9, -7)], BONE)
		if k >= 1:
			pf([H + Vector2(10, -4), H + Vector2(19 + k * 2.0, -12 - k * 2.0), H + Vector2(15, 0)], BONE)
			ln(H + Vector2(4, 5), H + Vector2(-5, 3), trim, 2.2)
		if k >= 2:
			pl([H + Vector2(-4, -6), H + Vector2(8, -6), H + Vector2(15, 1), H + Vector2(6, 4), H + Vector2(-3, 0)], BONE, 1.6)
			ember_seam(H + Vector2(2, -4), H + Vector2(11, 0), 2.0, hot)
		if k >= 4:
			glow_disc(H + Vector2(3, -2), 10.0, hot, 0.35)

func _horse_armour(k: int, e: bool, push: float, bobv: float, H: Vector2, plate: Color):
	if not e:
		if k >= 2:
			# crinet: plates down the neck, peytral on the chest
			for i in 3:
				var q = Vector2(lerpf(18.0, H.x - 8.0, i / 2.5), lerpf(-46.0, H.y + 2.0, i / 2.5)) + Vector2(push, bobv)
				pl([q + Vector2(-4, -3), q + Vector2(4, -4), q + Vector2(4, 5), q + Vector2(-4, 6)], plate, 1.4)
			pl([Vector2(22 + push, -46 + bobv), Vector2(30 + push, -43 + bobv), Vector2(30 + push, -31 + bobv), Vector2(21 + push, -29 + bobv)], plate, 1.6)
			ln(Vector2(22 + push, -38 + bobv), Vector2(30 + push, -37 + bobv), trim, 2.0)
	else:
		if k >= 1:
			for i in k + 1:
				var x = -10.0 + i * 8.0 + push
				ln(Vector2(x, -44 + bobv), Vector2(x + 2, -28 + bobv), BONE, 2.4)
		if k >= 2:
			for i in 4:
				var q = Vector2(lerpf(17.0, H.x - 9.0, i / 3.0), lerpf(-48.0, H.y, i / 3.0)) + Vector2(push, bobv)
				pf([q + Vector2(-3, -1), q + Vector2(1, -8 - k), q + Vector2(4, -1)], BONE if k < 4 else hot)
		if k >= 3:
			ln(Vector2(22 + push, -46 + bobv), Vector2(30 + push, -33 + bobv), mt, 2.4)
			ln(Vector2(14 + push, -46 + bobv), Vector2(26 + push, -30 + bobv), mt, 2.0)

func _horse_helm(k: int, e: bool, rhd: Vector2, hr: float):
	var saved = hd
	hd = rhd
	face(hr)
	hd = saved
	if not e:
		if k == 0:
			# plain cloth cap
			pl([rhd + Vector2(-hr - 1, hr * 0.2), rhd + Vector2(-hr * 0.8, -hr * 0.9), rhd + Vector2(hr * 0.3, -hr * 1.15), rhd + Vector2(hr + 0.5, -hr * 0.2)], main, 1.6)
			ln(rhd + Vector2(-hr, -hr * 0.1), rhd + Vector2(hr, -hr * 0.1), accent, 2.2)
			ribbon(rhd + Vector2(-2, -hr * 1.1), 14.0, 4, 3.0, 3.2, accent, 0.5)
			return
		pl([rhd + Vector2(-hr - 1, hr * 0.5), rhd + Vector2(-hr - 1, -hr * 0.3), rhd + Vector2(-hr * 0.4, -hr * 1.15), rhd + Vector2(hr * 0.6, -hr * 1.1), rhd + Vector2(hr + 1, -hr * 0.2), rhd + Vector2(hr + 1, hr * 0.3)], mt if k >= 1 else STEEL)
		ln(rhd + Vector2(0, -hr * 0.1), rhd + Vector2(hr + 0.8, -hr * 0.1), INK, 2.6)
		match k:
			1:
				ribbon(rhd + Vector2(-2, -hr * 1.1), 20.0, 5, 3.0, 4.0, accent, 0.5)
			2:
				plume(rhd + Vector2(-1, -hr * 1.1), 17.0, accent, 4.4, 1.0)
				ln(rhd + Vector2(-hr, -hr * 0.4), rhd + Vector2(hr, -hr * 0.4), trim, 2.2)
			3:
				plume(rhd + Vector2(-1, -hr * 1.1), 22.0, accent, 5.0, 1.0)
				crown_pts(rhd + Vector2(0, -hr * 1.0), hr * 0.8, 6.0, 3, trim)
			4:
				glow_disc(rhd + Vector2(0, -hr), 17.0, hot, 0.22)
				plume(rhd + Vector2(-1, -hr * 1.2), 26.0, trim, 5.0, 1.0)
				crown_pts(rhd + Vector2(0, -hr * 1.0), hr * 0.9, 9.0, 5, trim)
				c.draw_arc(rhd + Vector2(0, -hr * 1.6), 9.0, 0.3, PI - 0.3, 8, hot, 2.0, true)
	else:
		pl([rhd + Vector2(-hr - 1, hr * 0.5), rhd + Vector2(-hr - 1, -hr * 0.3), rhd + Vector2(-hr * 0.4, -hr * 1.15), rhd + Vector2(hr * 0.6, -hr * 1.1), rhd + Vector2(hr + 1, -hr * 0.2), rhd + Vector2(hr + 1, hr * 0.3)], STEEL_D if k == 0 else mt)
		ln(rhd + Vector2(0, -hr * 0.1), rhd + Vector2(hr + 0.8, -hr * 0.1), EMBER if k < 3 else hot, 2.6)
		horns(rhd, hr, 9.0 + k * 2.0)
		if k >= 2:
			pf([rhd + Vector2(-2, -hr * 1.1), rhd + Vector2(1, -hr * 1.1 - 9.0), rhd + Vector2(4, -hr * 1.1)], BONE)
		if k >= 3:
			flame(rhd + Vector2(-3, -hr * 1.1), 14.0, 7.0, hot, 0.7)
			flame(rhd + Vector2(3, -hr * 1.1), 18.0, 8.0, trim, 2.0)
		if k >= 4:
			glow_disc(rhd + Vector2(0, -hr * 1.4), 16.0, hot, 0.3)

func _horse_pennon(k: int, e: bool, p: Vector2, d: Vector2, nl: Vector2):
	var fl = sin(tm * 8.0) * 3.0
	var col = accent if not e else (RUST if k < 2 else hot)
	match k:
		0:
			pf([p, p + Vector2(-13, 1 + fl), p + Vector2(-2, 7)], col)
		1:
			pf([p, p + Vector2(-17, 1 + fl), p + Vector2(-2, 9)], col)
			ln(p, p + Vector2(-17, 1 + fl), trim, 1.6)
		2:
			pf([p, p + Vector2(-19, -2 + fl), p + Vector2(-14, 4 + fl * 0.6), p + Vector2(-20, 11 + fl), p + Vector2(-2, 9)], col)
		3:
			pl([p, p + Vector2(-20, -1 + fl), p + Vector2(-17, 6 + fl * 0.6), p + Vector2(-21, 13 + fl), p + Vector2(-1, 11)], col, 1.4)
			ln(p + Vector2(-2, 1), p + Vector2(-2, 10), trim, 2.0)
		4:
			pl([p, p + Vector2(-24, -3 + fl), p + Vector2(-19, 6 + fl * 0.6), p + Vector2(-25, 15 + fl), p + Vector2(-1, 12)], col, 1.4)
			star4(p + Vector2(-11, 5 + fl * 0.4), 4.0, trim if not e else hot, tm)

func crowd_horse():
	## Crowd LOD hint: caparison hanging over the barrel (Royal), wings (Mythic), head crest and collar.
	var t = _cr_top
	if rank >= 4:
		c.tri(Vector2(-4, -50), Vector2(-44, -96), Vector2(10, -62), Color("f0cf78") if not is_enemy() else hot)
	if rank >= 3:
		c.quad(Vector2(-19, -34), Vector2(21, -34), Vector2(22, -14), Vector2(-21, -14), accent if (not is_enemy() and rank == 3) else main)
		c.draw_line(Vector2(-21, -14), Vector2(22, -14), trim, 2.4)
	elif rank >= 1:
		c.quad(Vector2(-16, -36), Vector2(16, -36), Vector2(16, -26), Vector2(-16, -26), trim)
	c.draw_rect(Rect2(t.x - _cr_r * 0.8, t.y + _cr_r * 0.85, _cr_r * 1.6, 2.8), trim)
	if rank >= 2:
		c.tri(t + Vector2(-5, -6), t + Vector2(5, -6), t + Vector2(-1, -_cr_r - 4.0 - 2.0 * rank), accent)
	if rank >= 4:
		c.draw_circle(t + Vector2(0, -_cr_r - 14.0), 3.6, hot)
# ---- Kite Rider: a rider hanging beneath a diamond paper kite; bat-wing kite for the enemy ----------------
# League : 1 paper diamond kite, bowed tail, cloth-capped rider | 2 bigger kite with bronze spars, goggles, scarf, streamer, 4 bows
#          3 steel-blue box train: two side kites on strings, steel helm, 5 bows | 4 crimson-and-gold train, larger side kites,
#          crowned helm with plume, twin ribbon tails | 5 star-kite: eight-point glowing star sail, three ribbons, orbiting stars, halo
# Cinder : 1 scalloped ember kite with horned rider | 2 true bat wings with bone ribs, spiked helm | 3 wide ragged wings, ember-lit
#          ribs, second small wing pair, horn crown | 4 four wings, flame tail, flame crown | 5 phoenix: wings of living flame, white-hot
#          core, flame crown, trailing sparks
const KITE_SCALE = [1.0, 1.12, 1.12, 1.2, 1.3]
const KITE_JAV = [22.0, 24.0, 26.0, 28.0, 32.0]

func _kite_pt(kc: Vector2, rot: Transform2D, s: float, v: Vector2) -> Vector2:
	return kc + rot * (v * s)

func _kite(kc: Vector2, rot: Transform2D, s: float, ca: Color, cb: Color, spar: Color, glow_core: bool = false):
	## One diamond paper kite (four quarters + cross spars).
	var T = _kite_pt(kc, rot, s, Vector2(3, -23))
	var B = _kite_pt(kc, rot, s, Vector2(0, 24))
	var Rr = _kite_pt(kc, rot, s, Vector2(25, -2))
	var Lf = _kite_pt(kc, rot, s, Vector2(-26, -2))
	var C0 = _kite_pt(kc, rot, s, Vector2(0, -3))
	pf([T, Rr, C0], ca)
	pf([Rr, B, C0], cb)
	pf([B, Lf, C0], ca)
	pf([Lf, T, C0], cb)
	if lod == 0:
		c.draw_outline([T, Rr, B, Lf], ink, 2.4)
	ln(T, B, spar, 2.4)
	ln(Lf, Rr, spar, 2.4)
	c.draw_circle(C0, 3.6 * minf(s, 1.1), accent if not glow_core else hot)

func _kite_star(kc: Vector2, rot: Transform2D, s: float):
	## Mythic League sail: an eight-point paper star with a glowing heart.
	var pts = PackedVector2Array()
	for i in 16:
		var a = i * PI / 8.0 - PI * 0.5
		var r = (31.0 if i % 2 == 0 else 15.5) * s
		pts.append(kc + rot * Vector2(cos(a) * r, sin(a) * r * 1.04))
	pl(pts, main, 2.4)
	var inner = PackedVector2Array()
	for i in 16:
		var a = i * PI / 8.0 - PI * 0.5
		var r = (21.0 if i % 2 == 0 else 10.0) * s
		inner.append(kc + rot * Vector2(cos(a) * r, sin(a) * r * 1.04))
	pf(inner, Color("e9c25a"))
	for i in 2:
		var a = i * PI / 2.0 - PI * 0.5
		ln(kc, kc + rot * Vector2(cos(a), sin(a)) * 30.0 * s, hot, 1.6)
		ln(kc, kc - rot * Vector2(cos(a), sin(a)) * 30.0 * s, hot, 1.6)
	glow_disc(kc, 17.0 * s, hot, 0.25)
	gem(kc, 5.0 * s, hot)

func _bat_wing(kc: Vector2, rot: Transform2D, s: float, col: Color, rib: Color, edge: Color, tattered: bool, seams: bool):
	## Cinder bat-wing pair: scalloped membrane on bone ribs. Local space matches the kite (centre at kc, +x forward).
	for side in [1.0, -1.0]:
		var pts = PackedVector2Array()
		var sc = [Vector2(2, -5), Vector2(10, -21), Vector2(32, -31), Vector2(28, -15), Vector2(38, -7), Vector2(27, -1), Vector2(31, 10), Vector2(16, 6), Vector2(5, 14)]
		if tattered:
			sc = [Vector2(2, -5), Vector2(8, -24), Vector2(36, -34), Vector2(29, -17), Vector2(41, -10), Vector2(28, -3), Vector2(36, 12), Vector2(19, 5), Vector2(14, 18), Vector2(5, 14)]
		for v in sc:
			pts.append(kc + rot * Vector2(v.x * side, v.y) * s)
		pl(pts, col, 2.2)
		var r0 = kc + rot * Vector2(2 * side, -5) * s
		for tip in [Vector2(32, -31), Vector2(38, -7), Vector2(31, 10)]:
			var q = kc + rot * Vector2(tip.x * side, tip.y) * s
			if seams:
				ember_seam(r0, q, 2.0, edge)
			else:
				ln(r0, q, rib, 2.0)

func _wing_fire(kc: Vector2, rot: Transform2D, s: float):
	## Mythic Cinder: the wings are flame; tongues lick off the trailing edge.
	for side in [1.0, -1.0]:
		var pts = PackedVector2Array()
		for v in [Vector2(2, -5), Vector2(12, -26), Vector2(36, -36), Vector2(34, -14), Vector2(42, -2), Vector2(30, 6), Vector2(24, 18), Vector2(8, 12)]:
			pts.append(kc + rot * Vector2(v.x * side, v.y) * s)
		pf(pts, Color("ee6a2a"))
		var inner = PackedVector2Array()
		for v in [Vector2(3, -5), Vector2(13, -20), Vector2(30, -28), Vector2(28, -12), Vector2(34, -3), Vector2(22, 4), Vector2(9, 8)]:
			inner.append(kc + rot * Vector2(v.x * side, v.y) * s)
		pf(inner, Color("ffc15a"))
		for i in 2:
			var q = kc + rot * Vector2((30.0 + i * 8.0) * side, (-30.0 + i * 16.0)) * s
			flame(q + Vector2(0, 4), 12.0 + i * 2.0, 8.0, hot, i * 1.3 + side)
	glow_disc(kc, 18.0 * s, hot, 0.3)

func kind_wings():
	var e = is_enemy()
	var k = clampi(rank, 0, 4)
	var ks = KITE_SCALE[k]
	var flap = sin(tm * 3.2)
	var hov = flap * 3.0 - 14.0 + mv * 2.0
	var tilt = 0.10 + sin(tm * 5.0) * 0.05 + sw * 0.1 - hitf * 0.2
	var kc = Vector2(-3 - hitf * 4.0, -72 + hov * 0.6 - (3.0 if k == 3 else (15.0 if k == 4 else 0.0)))
	var rot = Transform2D(tilt, Vector2.ZERO)
	var B = kc + rot * Vector2(0, 24 * ks)
	var C0 = kc + rot * Vector2(0, -3)
	var plate = mt if not e else mt_d
	# tail: ribbon with paper bows (League) / ember streamers (Cinder)
	var tl = PackedVector2Array()
	var nseg = 8 + k
	for i in nseg:
		tl.append(B + rot * Vector2(-i * 6.0, i * 3.5 + sin(tm * 6.0 + i * 0.8) * 3.0 * (i / 7.0)))
	if not e or k < 3:
		c.draw_polyline(tl, ink, 4.6, true)
		c.draw_polyline(tl, accent, 2.2, true)
		var bows = [[2, 4, 6], [2, 4, 6, 7], [1, 3, 5, 7], [1, 3, 5, 7, 8], [2, 4, 6, 8, 9]][k]
		if k == 3 and not e:
			var tl2 = PackedVector2Array()
			for i in nseg:
				tl2.append(B + rot * Vector2(-i * 5.0, i * 4.5 + 6.0 + sin(tm * 5.0 + i * 0.7 + 2.0) * 3.0 * (i / 7.0)))
			c.draw_polyline(tl2, ink, 4.0, true)
			c.draw_polyline(tl2, trim, 2.0, true)
		if k < 4 or e:
			for i in bows:
				var q = tl[i]
				pf([q, q + Vector2(-5, -4), q + Vector2(-5, 4)], main if not e else RUST)
				pf([q, q + Vector2(5, -4), q + Vector2(5, 4)], main if not e else RUST)
	else:
		# Cinder flame tail
		flame(B + rot * Vector2(-6, 6), 22.0 + k * 3.0, 14.0, hot, 0.5)
		flame(B + rot * Vector2(-14, 12), 16.0 + k * 2.0, 10.0, trim, 1.7)
		flame(B + rot * Vector2(-4, 14), 14.0, 8.0, hot, 3.1)
	if k == 4 and not e:
		for j in 3:
			var rb = PackedVector2Array()
			var col = [accent, trim, hot][j]
			for i in 6:
				rb.append(B + rot * Vector2(-i * 6.5 - 4.0, i * 2.5 + j * 4.0 + sin(tm * 6.0 + i * 0.8 + j) * 3.5 * (i / 8.0)))
			c.draw_polyline(rb, ink, 4.0, true)
			c.draw_polyline(rb, col, 2.2, true)
	# rider
	var rh = Vector2(0, -21 + hov * 0.4)
	var rs = rh + Vector2(1, -15)
	var rd = rs + Vector2(1.5, -11.0)
	var lk = 3.0 + sin(tm * 4.0) * 3.0
	c.draw_polyline(PackedVector2Array([rh, rh + Vector2(4, 8), rh + Vector2(lk, 17)]), ink, 5.4, true)
	c.draw_polyline(PackedVector2Array([rh, rh + Vector2(-2, 8), rh + Vector2(-5 - lk * 0.5, 17)]), ink, 5.4, true)
	var back_h = arm(rs + Vector2(-2, 0), B + Vector2(-4, 4), main)
	# sails
	if not e:
		match k:
			0:
				_kite(kc, rot, 1.0, main, light, ink)
			1:
				_kite(kc, rot, ks, main, light, accent)
				ln(_kite_pt(kc, rot, ks, Vector2(-26, -2)), _kite_pt(kc, rot, ks, Vector2(-30, -6)), accent, 3.0)
				ln(_kite_pt(kc, rot, ks, Vector2(25, -2)), _kite_pt(kc, rot, ks, Vector2(29, -6)), accent, 3.0)
				ribbon(_kite_pt(kc, rot, ks, Vector2(3, -23)), 16.0, 4, 3.0, 3.0, accent, 1.0)
			2, 3:
				var sk = 0.5 if k == 2 else 0.64
				var tw = 0.35 + sin(tm * 3.0) * 0.06
				var kl = kc + rot * Vector2(-40 * ks, 14.0)
				var kr = kc + rot * Vector2(40 * ks, 14.0)
				ln(_kite_pt(kc, rot, ks, Vector2(-26, -2)), kl, light, 1.4)
				ln(_kite_pt(kc, rot, ks, Vector2(25, -2)), kr, light, 1.4)
				_kite(kl, Transform2D(tilt - tw, Vector2.ZERO), sk, deep if k == 3 else main, light if k == 2 else accent, trim if k == 3 else ink)
				_kite(kr, Transform2D(tilt + tw, Vector2.ZERO), sk, deep if k == 3 else main, light if k == 2 else accent, trim if k == 3 else ink)
				_kite(kc, rot, ks, main, light if k == 2 else trim, plate if k == 2 else trim)
				if k == 3:
					ribbon(_kite_pt(kc, rot, ks, Vector2(3, -23)), 18.0, 4, 3.0, 3.4, accent, 1.0)
			4:
				_kite_star(kc, rot, ks)
				for i in 4:
					var a = tm * 1.6 + i * TAU / 4.0
					var q = kc + Vector2(cos(a) * 40.0, sin(a) * 14.0 - 4.0)
					star4(q, 3.8 if sin(a) > 0.0 else 2.6, trim if sin(a) > 0.0 else hot, a)
				ribbon(_kite_pt(kc, rot, ks, Vector2(0, -31)), 16.0, 4, 3.0, 3.4, trim, 1.0)
	else:
		match k:
			0:
				var T = _kite_pt(kc, rot, 1.0, Vector2(3, -23))
				var Rr = _kite_pt(kc, rot, 1.0, Vector2(25, -2))
				var Lf = _kite_pt(kc, rot, 1.0, Vector2(-26, -2))
				pf([T, Rr, C0], PLUM_D)
				pf([Rr, B, C0], PLUM)
				pf([B, Lf, C0], PLUM_D)
				pf([Lf, T, C0], PLUM)
				for p in [Lf, Rr]:
					pf([p, p.lerp(B, 0.5) + Vector2(0, -3), p.lerp(B, 0.5) + Vector2(0, 6)], RUST)
				if lod == 0:
					c.draw_outline([T, Rr, B, Lf], ink, 2.4)
				ln(T, B, ink, 2.4)
				ln(Lf, Rr, ink, 2.4)
				c.draw_circle(C0, 3.6, accent)
			1:
				_bat_wing(kc, rot, 1.0, main, BONE, hot, false, false)
				c.draw_circle(C0, 3.6, accent)
			2:
				_bat_wing(kc, rot, ks, main, BONE, hot, false, true)
				c.draw_circle(C0, 4.0, accent)
			3:
				_bat_wing(kc + Vector2(0, 8), Transform2D(tilt + 0.5, Vector2.ZERO), 0.55, deep, BONE, hot, true, true)
				_bat_wing(kc, rot, ks, main, BONE, hot, true, true)
				c.draw_circle(C0, 4.2, hot)
			4:
				_wing_fire(kc, rot, ks)
				gem(C0, 4.6, Color("fff8dc"))
				motes(B, 22.0, 40.0, 5, hot, 1.2, 1.5)
	# torso + head
	pl([rh + Vector2(-5, 0), rh + Vector2(5, 0), rs + Vector2(5, 0), rs + Vector2(-5, 0)], main if (k < 2 or not e) else plate)
	if k >= 1:
		ribbon(rs + Vector2(-2, -1), 16.0 + k * 3.0, 5, 3.0, 3.0, accent if not e else hot, 2.0)
		pauldron(rs + Vector2(3, 0), 3.4 + k * 0.4, plate, trim if not e else hot, k - 1 if e else 0, BONE)
	var saved = hd
	hd = rd
	face(9.5)
	hd = saved
	_kite_helm(k, e, rd, plate)
	# javelin arm
	var h = arm(rs + Vector2(2, 0), rs + Vector2(lerp3(11.0, -6.0, 20.0), lerp3(-2.0, -14.0, 0.0)), main)
	if not (rec > 0.0 and rec < 0.5):
		var d = Vector2.from_angle(lerp3(-0.5, -0.9, -0.1))
		var jl = KITE_JAV[k]
		ln(h - d * 12.0, h + d * jl, ink, 4.0)
		ln(h - d * 12.0, h + d * jl, Color("a8805a") if k < 4 or e else trim, 2.0)
		var nj = Vector2(-d.y, d.x)
		if e:
			pf([h + d * (jl - 2.0) + nj * (3.0 + k * 0.4), h + d * (jl + 9.0), h + d * (jl - 2.0) - nj * (3.0 + k * 0.4)], STEEL if k < 3 else mt)
			if k >= 3:
				flame(h + d * (jl + 1.0), 11.0, 7.0, hot, 0.4)
		else:
			pf([h + d * (jl - 2.0) + nj * 3.0, h + d * (jl + 7.0 + k), h + d * (jl - 2.0) - nj * 3.0], STEEL if k < 3 else mt)
			if k == 4:
				glow_disc(h + d * (jl + 3.0), 10.0, hot, 0.3)
	hnd(h)
	hnd(back_h)
	if k == 4 and not e:
		motes(Vector2(0, -60 + hov), 34.0, 64.0, 5, hot, 0.5, 1.6)

func _kite_helm(k: int, e: bool, rd: Vector2, plate: Color):
	if not e:
		match k:
			0:
				pl([rd + Vector2(-10, -3), rd + Vector2(-7, -11), rd + Vector2(5, -11), rd + Vector2(10, -3)], light, 1.6)
				ln(rd + Vector2(-9, -4), rd + Vector2(9, -4), accent, 2.4)
			1:
				pl([rd + Vector2(-10, -3), rd + Vector2(-7, -11), rd + Vector2(5, -11), rd + Vector2(10, -3)], light, 1.6)
				ln(rd + Vector2(-9, -4), rd + Vector2(9, -4), accent, 2.4)
				for gx in [0.1, 0.62]:
					dot(rd + Vector2(9.5 * gx + 1.0, -5.5), 2.8, Color("c5e4ee"))
			2:
				pl([rd + Vector2(-10, 2), rd + Vector2(-10, -4), rd + Vector2(-6, -12), rd + Vector2(5, -12), rd + Vector2(10, -4), rd + Vector2(10, 2)], plate, 1.6)
				ln(rd + Vector2(0, -3), rd + Vector2(10.5, -3), INK, 2.2)
				pl([rd + Vector2(-5, -12), rd + Vector2(5, -12), rd + Vector2(0, -19)], accent, 1.4)
			3:
				pl([rd + Vector2(-10, 2), rd + Vector2(-10, -4), rd + Vector2(-6, -12), rd + Vector2(5, -12), rd + Vector2(10, -4), rd + Vector2(10, 2)], plate, 1.6)
				ln(rd + Vector2(0, -3), rd + Vector2(10.5, -3), INK, 2.2)
				crown_pts(rd + Vector2(0, -11), 7.0, 8.0, 3, trim)
				plume(rd + Vector2(-2, -12), 16.0, accent, 4.0, 0.7)
			4:
				glow_disc(rd + Vector2(0, -12), 16.0, hot, 0.22)
				pl([rd + Vector2(-10, 2), rd + Vector2(-10, -4), rd + Vector2(-6, -12), rd + Vector2(5, -12), rd + Vector2(10, -4), rd + Vector2(10, 2)], plate, 1.6)
				ln(rd + Vector2(0, -3), rd + Vector2(10.5, -3), INK, 2.2)
				crown_pts(rd + Vector2(0, -11), 8.0, 11.0, 5, trim)
				c.draw_arc(rd + Vector2(0, -23), 9.0, 0.3, PI - 0.3, 8, hot, 2.0, true)
	else:
		horns(rd, 9.5, 8.0 + k * 2.0)
		if k >= 1:
			pl([rd + Vector2(-9, -2), rd + Vector2(-5, -10), rd + Vector2(5, -10), rd + Vector2(9, -2)], plate, 1.4)
		if k >= 2:
			for i in 3:
				pf([rd + Vector2(-5 + i * 5.0, -9), rd + Vector2(-3 + i * 5.0, -15 - (i % 2) * 3.0), rd + Vector2(-1 + i * 5.0, -9)], BONE)
		if k >= 3:
			flame(rd + Vector2(-2, -10), 12.0 + k * 2.0, 7.0, hot, 0.9)
		if k >= 4:
			flame(rd + Vector2(5, -10), 15.0, 7.0, trim, 2.4)
			glow_disc(rd + Vector2(0, -16), 16.0, hot, 0.3)

func crowd_wings():
	## Crowd LOD hint: side kites (Royal-), a crown and a star burst (Mythic) over the plain diamond.
	var fl = sin(tm * 3.2) * 3.0
	var t = _cr_top
	var e = is_enemy()
	if rank >= 2:
		for s in [-1.0, 1.0]:
			var p = Vector2(s * (36.0 + rank * 2.0), -60.0 + fl)
			c.quad(p + Vector2(0, -8), p + Vector2(8, 0), p + Vector2(0, 8), p + Vector2(-8, 0), accent if not e else hot)
	if rank >= 3:
		c.tri(Vector2(-7, -98 + fl), Vector2(7, -98 + fl), Vector2(0, -110 + fl), trim)
	if rank >= 4:
		c.tri(Vector2(-14, -72 + fl), Vector2(14, -72 + fl), Vector2(0, -122 + fl), hot)
		c.tri(Vector2(-30, -72 + fl), Vector2(30, -72 + fl), Vector2(0, -88 + fl), hot)
	c.draw_rect(Rect2(t.x - _cr_r * 0.8, t.y + _cr_r * 0.85, _cr_r * 1.6, 2.8), trim)
	c.draw_rect(Rect2(t.x - 3, t.y - _cr_r - 2.0 - rank, 6, 2.0 + rank), accent)
# ---- Stormwing: serpent dragon, flapping wings, jaws that open to breathe fire ----------------------------
# League : 1 wyrmling, small wings, two nub horns | 2 bronze-horned drake: longer horns, bronze belly plates, bigger wings, tail spade
#          3 armoured drake: steel head plate and breast armour, 3 horns, second wing pair, spear tail | 4 crowned wyrm: crimson
#          membrane, gold antler crown and collar, gold tail blade | 5 storm wyrm: midnight scales, four wings, antler crown, lightning
#          arcs, star motes
# Cinder : 1 ember wyrmling | 2 bone horns and spines, chin thorns | 3 lava-cracked, bone spines, torn second wing pair, smoking nostrils
#          4 horn crown, flame crest along the spine, ember-lit wings, flame tail | 5 skeletal inferno wyrm: white-hot seams, wings of
#          fire, burning crest, ember rain
const DRAGON_WM = [0.9, 1.0, 1.1, 1.2, 1.3]
const DRAGON_WING = [44.0, 50.0, 56.0, 62.0, 68.0]
const DRAGON_HORNS = [2, 2, 3, 4, 5]
const DRAGON_LF = [1.0, 1.3, 1.5, 1.7, 1.9]

func _wing(p: Vector2, ang: float, size: float, col: Color, bone: Color):
	var A = p + Vector2.from_angle(ang - 0.18) * size * 1.1
	var B = p + Vector2.from_angle(ang + 0.32) * size * 0.95
	var C = p + Vector2.from_angle(ang + 0.85) * size * 0.72
	var D = p + Vector2(-10, 7)
	var m1 = (A + B) * 0.5 + (p - (A + B) * 0.5) * 0.18
	var m2 = (B + C) * 0.5 + (p - (B + C) * 0.5) * 0.18
	var m3 = (C + D) * 0.5 + (p - (C + D) * 0.5) * 0.12
	c.quad(p, A, m1, B, col)
	c.quad(p, B, m2, C, col)
	c.quad(p, C, m3, D, col)
	if lod == 0:
		c.draw_outline([p, A, m1, B, m2, C, m3, D], ink, 2.0)
	ln(p, A, bone, 2.4)
	ln(p, B, bone, 2.0)
	ln(p, C, bone, 1.8)

func _zap(a: Vector2, b: Vector2, col: Color):
	## A crackling arc between two points (Mythic League storm). Pure sin waves, no randomness.
	if low_fx or lod > 0:
		return
	var pts = PackedVector2Array()
	var d = b - a
	var n = Vector2(-d.y, d.x).normalized()
	var ph0 = floorf(tm * 14.0)
	for i in 6:
		var kk = float(i) / 5.0
		var j = sin(ph0 * 2.3 + i * 4.1 + a.x) * 4.0 * sin(kk * PI)
		pts.append(a + d * kk + n * j)
	c.draw_polyline(pts, ink, 3.6, true)
	c.draw_polyline(pts, col, 1.8, true)

func kind_dragon():
	var e = is_enemy()
	var k = clampi(rank, 0, 4)
	var wm = DRAGON_WM[k]
	var flap = sin(tm * 6.5)
	var hov = sin(tm * 2.6) * 3.0
	var wing_ang = lerp3(-0.4 + flap * 0.8, -1.25, 0.55)
	var scale_c = main if not e else (PLUM if k == 0 else main.lightened(0.05))
	var belly = light if not e else Color("a5576a")
	var horn_c = BONE if (e or k == 0) else mt
	if not e:
		belly = [light, mt, trim, mt, Color("fff2c4")][k]
	elif k >= 1:
		belly = Color("a5576a").lerp(hot, 0.2 * k)
	var wsz = DRAGON_WING[k]
	var near_col = scale_c.lightened(0.12)
	var far_col = scale_c.darkened(0.25)
	var bone = ink
	if not e:
		bone = [ink, mt, trim, trim, hot][k]
		if k == 3:
			near_col = accent.darkened(0.12)
			far_col = accent.darkened(0.4)
	else:
		near_col = [Color("7a4a5e"), Color("7a4a5e"), deep.lerp(hot, 0.18), deep.lerp(hot, 0.3), Color("e8602a")][k]
		far_col = near_col.darkened(0.3)
		bone = [ink, BONE, BONE, hot, trim][k]
	var P = Vector2(4, -60 + hov)
	if k >= 3:
		_wing(P + Vector2(-9, 5), wing_ang + 0.75, wsz * 0.62, far_col.darkened(0.1), bone)
	_wing(P + Vector2(-5, -1), wing_ang + 0.25, wsz * 0.85, far_col, bone if k > 0 else ink)
	# spine points, tail -> head (a rearing S-curve so the silhouette reads as a dragon)
	var pts = [Vector2(-58, -14 + sin(tm * 3.0) * 6.0 + hov), Vector2(-42, -28 + sin(tm * 3.0 + 1.0) * 4.0 + hov), Vector2(-24, -38 + hov), Vector2(-8, -46 + hov), Vector2(6, -58 + hov), Vector2(15, -72 + hov - charge * 3.0), Vector2(21, -86 + hov - charge * 4.0)]
	var wds = [2.5, 4.5, 8.0, 14.0, 17.0, 11.0, 8.5]
	for i in wds.size():
		wds[i] = wds[i] * (wm if i > 1 else 1.0)
	for i in pts.size():
		c.draw_circle(pts[i], wds[i] * 0.5 + 1.6, ink)
	for i in pts.size() - 1:
		ln(pts[i], pts[i + 1], ink, (wds[i] + wds[i + 1]) * 0.5 + 3.0)
	for i in pts.size():
		c.draw_circle(pts[i], wds[i] * 0.5, scale_c)
	for i in pts.size() - 1:
		ln(pts[i], pts[i + 1], scale_c, (wds[i] + wds[i + 1]) * 0.5)
	for i in range(2, 5):
		ln(pts[i] + Vector2(1, 4), pts[i + 1] + Vector2(1, 4), belly, 3.0 + k * 0.5)
	if k >= 1 and not e:
		# belly plates
		for i in range(2, 5):
			var q = (pts[i] + pts[i + 1]) * 0.5 + Vector2(1, 5.0 * wm)
			ln(q + Vector2(-3, -1), q + Vector2(3, 1), trim if k < 4 else hot, 1.6)
	if e and k >= 2:
		for i in range(1, 6):
			ember_seam(pts[i] + Vector2(-1, 1), pts[i + 1] + Vector2(-1, 2), 1.6 + k * 0.3, hot)
	# tail tip
	var tt = pts[0]
	_dragon_tail(k, e, tt)
	# dorsal spines (+ flame crest for late Cinder)
	for i in range(1, 6):
		var sp = 5.0 + k * 1.6 + (i % 2) * 1.5
		var col = BONE if e else (trim if k > 0 else trim)
		if e and k >= 4:
			col = trim
		pf([pts[i] + Vector2(-2, -wds[i] * 0.5), pts[i] + Vector2(2, -wds[i] * 0.5 - sp), pts[i] + Vector2(5, -wds[i] * 0.5)], col)
		if e and k >= 3 and i % 2 == 0:
			flame(pts[i] + Vector2(1, -wds[i] * 0.5 - 1.0), 9.0 + k * 2.0, 6.0, hot, i * 1.1)
	# legs
	for lx in [-12.0, 2.0]:
		var o = Vector2(lx, -40 + hov)
		ln(o, o + Vector2(-2 + sin(tm * 3.0) * 2.0, 10), ink, 4.0 + (1.0 if k >= 3 else 0.0))
		c.draw_circle(o + Vector2(-2 + sin(tm * 3.0) * 2.0, 11), 2.4 + k * 0.2, ink)
	# armour (League) on the chest
	if not e and k >= 2:
		var cp = pts[4] + Vector2(2, 0)
		pl([cp + Vector2(-8 * wm, -7), cp + Vector2(6 * wm, -9), cp + Vector2(9 * wm, 4), cp + Vector2(-5 * wm, 9)], mt, 1.6)
		ln(cp + Vector2(-6, 0), cp + Vector2(7, -1), trim, 2.0)
		if k >= 3:
			gem(cp + Vector2(1, 0), 2.8, hot)
	# head
	var H = pts[6] + Vector2(3, -3)
	var jaw = clampf(charge * 0.9 + (0.8 if (rec > 0.0 and rec < 0.8) else 0.0), 0.0, 1.0)
	pl([H + Vector2(-8, -6), H + Vector2(5, -9), H + Vector2(19, -3), H + Vector2(18, 1), H + Vector2(-5, 3)], scale_c)
	pl([H + Vector2(-6, 3), H + Vector2(17, 2) + Vector2(0, jaw * 3), H + Vector2(14, 6 + jaw * 8), H + Vector2(-4, 8)], belly if not e else PLUM_D, 1.6)
	if not e and k >= 2:
		pl([H + Vector2(-6, -6), H + Vector2(5, -9), H + Vector2(17, -4), H + Vector2(8, -2), H + Vector2(-3, -2)], mt, 1.4)
		ln(H + Vector2(-3, -5), H + Vector2(15, -3), trim, 1.6)
	if e and k >= 1:
		for i in 3:
			pf([H + Vector2(2 + i * 4.0, 5 + jaw * 3), H + Vector2(3 + i * 4.0, 11 + jaw * 8 + k), H + Vector2(5 + i * 4.0, 6 + jaw * 3)], BONE)
	_dragon_horns(k, e, H, horn_c)
	c.draw_circle(H + Vector2(3, -3), 2.6, (EMBER if k < 3 else hot) if e else Color("f7e7a8"))
	c.draw_circle(H + Vector2(3.6, -3), 1.2, ink)
	if charge > 0.1 and not low_fx:
		c.draw_circle(H + Vector2(17, 0), 2.0 + charge * 6.0, Color(1.0, 0.75, 0.3, 0.7 * ink.a))
	if e and k >= 2:
		motes(H + Vector2(17, -3), 4.0, 16.0, 2, Color(0.6, 0.55, 0.55), 0.8, 1.6)
	if rec > 0.0 and rec < 0.8 and not low_fx:
		var f = 1.0 - rec / 0.8
		var m = H + Vector2(18, 1)
		var L = 58.0 * (0.4 + f * 0.6) * (1.0 + k * 0.06)
		var fk = sin(tm * 30.0) * 3.0
		pf([m, m + Vector2(L, -16 * f + fk), m + Vector2(L * 1.05, 6 + fk), m + Vector2(L * 0.5, 14 * f)], RUST)
		pf([m, m + Vector2(L * 0.75, -8 * f - fk), m + Vector2(L * 0.78, 3), m + Vector2(L * 0.3, 7 * f)], EMBER)
		pf([m, m + Vector2(L * 0.4, -3), m + Vector2(L * 0.4, 2)], Color(1, 0.95, 0.7))
	# near wing last
	_wing(P, wing_ang, wsz, near_col, bone)
	if k >= 2 and not e:
		var wend = P + Vector2.from_angle(wing_ang - 0.18) * wsz * 1.1
		var wmid = P + Vector2.from_angle(wing_ang + 0.32) * wsz * 0.95
		if k >= 3:
			gem(wend, 2.4, hot)
		if k == 4:
			_zap(wend, pts[6] + Vector2(-6, -16), Color("9fe8ff"))
			_zap(wmid, H + Vector2(-8, -18), Color("ffffff"))
			motes(P + Vector2(-8, -10), 38.0, 60.0, 6, trim, 0.6, 1.6)
	if e and k >= 3:
		var wend2 = P + Vector2.from_angle(wing_ang - 0.18) * wsz * 1.1
		ember_seam(P, wend2, 2.0, hot)
		if k == 4:
			motes(P + Vector2(-10, -6), 36.0, 50.0, 6, hot, 0.8, 1.6)

func _dragon_tail(k: int, e: bool, tt: Vector2):
	if not e:
		match k:
			0:
				pl([tt + Vector2(2, 0), tt + Vector2(-9, -8), tt + Vector2(-12, 0), tt + Vector2(-9, 8)], accent, 1.6)
			1:
				pl([tt + Vector2(2, 0), tt + Vector2(-11, -9), tt + Vector2(-15, 0), tt + Vector2(-11, 9)], accent, 1.6)
			2:
				pl([tt + Vector2(2, 0), tt + Vector2(-6, -6), tt + Vector2(-18, 0), tt + Vector2(-6, 6)], mt, 1.6)
			3:
				pl([tt + Vector2(2, 0), tt + Vector2(-7, -9), tt + Vector2(-20, 0), tt + Vector2(-7, 9)], trim, 1.6)
				ln(tt + Vector2(0, 0), tt + Vector2(-16, 0), accent, 2.0)
			4:
				pl([tt + Vector2(2, 0), tt + Vector2(-8, -10), tt + Vector2(-23, 0), tt + Vector2(-8, 10)], trim, 1.6)
				ln(tt, tt + Vector2(-19, 0), hot, 2.0)
				glow_disc(tt + Vector2(-12, 0), 9.0, hot, 0.3)
	else:
		pl([tt + Vector2(2, 0), tt + Vector2(-9, -8), tt + Vector2(-12, 0), tt + Vector2(-9, 8)], accent, 1.6)
		if k >= 2:
			pf([tt + Vector2(-9, -8), tt + Vector2(-14, -14), tt + Vector2(-12, -3)], BONE)
			pf([tt + Vector2(-9, 8), tt + Vector2(-14, 14), tt + Vector2(-12, 3)], BONE)
		if k >= 3:
			flame(tt + Vector2(-8, 0), 12.0 + k * 2.0, 10.0, hot, 1.0)

func _dragon_horns(k: int, e: bool, H: Vector2, horn_c: Color):
	var n = DRAGON_HORNS[k]
	var lf = DRAGON_LF[k]
	for i in n:
		var base = H + Vector2(-6.0 + i * 2.8, -6.0 - (i % 2) * 1.5)
		var tip = base + Vector2(-9.0 * lf + i * 3.4, -(8.0 + (i % 2) * 6.0) * lf * 0.95)
		pf([base + Vector2(0, 1.0), tip, base + Vector2(4.5, -1.0)], horn_c)
		if k >= 3 and i % 2 == 1:
			pf([(base + tip) * 0.5 + Vector2(1, 0), (base + tip) * 0.5 + Vector2(-6, -4), (base + tip) * 0.5 + Vector2(3, -2)], horn_c)
	if k == 4 and not e:
		glow_disc(H + Vector2(-10, -14), 12.0, hot, 0.12)
	if e and k >= 4:
		glow_disc(H + Vector2(-8, -12), 14.0, hot, 0.3)

func crowd_dragon():
	## Crowd LOD hint: a horn fan on the head, a second wing from tier 3, a glowing crest at tier 5.
	var hv = sin(tm * 2.6) * 3.0
	var wa = sin(tm * 6.5) * 22.0
	var t = _cr_top
	if rank >= 3:
		c.quad(Vector2(-4, -58 + hv), Vector2(30, -52 + hv - wa * 0.6), Vector2(18, -34 + hv - wa * 0.3), Vector2(-16, -48 + hv), accent if not is_enemy() else hot)
	for i in mini(rank + 1, 4):
		c.tri(t + Vector2(-8 + i * 3.0, -2), t + Vector2(-5 + i * 3.0, -9 - i * 2.0 - rank), t + Vector2(-2 + i * 3.0, -2), trim)
	if rank >= 4:
		c.draw_circle(t + Vector2(-4, -18), 4.0, hot)

func crowd_robot():
	## Crowd LOD hint: taller / more smokestacks, a shoulder band, a twin barrel (Elite+) and a glowing core (Mythic) on the tin-can silhouette.
	_cr_generic()
	var e = is_enemy()
	for i in 1 + rank / 2:
		c.draw_rect(Rect2(-25.0 - i * 7.0, -64.0 - rank * 3.0, 5.0, 14.0 + rank * 3.0), mt_d)
	if rank >= 2:
		c.draw_rect(Rect2(-19, -60, 38, 7), mt)
	if rank >= 3:
		c.draw_line(Vector2(8, -40), Vector2(40.0 + sw * 4.0, -50), mt_d, 7.0)
		c.draw_line(Vector2(8, -40), Vector2(40.0 + sw * 4.0, -50), trim, 2.0)
	if rank >= 4:
		c.draw_circle(Vector2(0, -42), 7.0, hot)
