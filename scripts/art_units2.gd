extends "res://scripts/art_units_c.gd"
## Unit classes, last four: Siege Cart, Warden, Stonekin, Starcaller. Five-tier evolutions per class (see art_rig.gd TIERS).

# ---- Siege Cart: wheeled catapult with a winding arm, loaded stone and a pushing crewman ----------------
# League  1 Recruit handcart sling | 2 Veteran counterweight catapult, bronze-banded wheels, ram nose | 3 Elite steel trebuchet on a tall frame, rope sling, plumed crew
#         4 Royal gilded war-cart: crimson skirts, twin banners, crowned finial | 5 Mythic star-forged engine: dragon-prowed ram, sun-wheels, floating star shot
# Cinder  1 Recruit scavenged scrap cart, bone-spiked wheels | 2 Veteran rusted spike-plated cart, chains, ember bucket | 3 Elite brazier cart with flaming shot and a spiked ram
#         4 Royal horned-skull prow on a rib frame, tattered war-banner | 5 Mythic obsidian hell-engine: molten arm, burning wheels, fireball shot
const SIEGE_ARM = [50.0, 54.0, 62.0, 62.0, 68.0]
const SIEGE_TAIL = [16.0, 20.0, 20.0, 22.0, 24.0]
const SIEGE_PIV = [-52.0, -56.0, -62.0, -62.0, -66.0]
const SIEGE_WR = [13.0, 14.0, 15.0, 15.5, 16.5]

func _siege_crew(cb: Vector2, e: bool, k: int):
	## the pushing crewman: helm and chest plate grow with tier
	var chd = cb + Vector2(2, -13)
	if k >= 2:
		pl([cb + Vector2(-5, 8), cb + Vector2(5, 8), cb + Vector2(4, -6), cb + Vector2(-4, -6)], main)
		pl([cb + Vector2(-4, 4), cb + Vector2(4, 4), cb + Vector2(3.5, -5), cb + Vector2(-3.5, -5)], mt, 1.2)
	else:
		pl([cb + Vector2(-5, 8), cb + Vector2(5, 8), cb + Vector2(4, -6), cb + Vector2(-4, -6)], main)
	var saved = hd
	hd = chd
	face(8.5)
	hd = saved
	match rank:
		0:  # League cap / Cinder horns
			if not e:
				pl([chd + Vector2(-9, -1), chd + Vector2(-5, -8), chd + Vector2(5, -8), chd + Vector2(9, -1)], accent, 1.5)
			else:
				horns(chd, 8.5, 7.0)
		1:  # bronze round helm / iron cap and thorns
			pl([chd + Vector2(-9, 1), chd + Vector2(-9, -4), chd + Vector2(-4, -9), chd + Vector2(5, -9), chd + Vector2(9, -4), chd + Vector2(9, 1)], mt, 1.5)
			if e:
				horns(chd, 8.5, 7.0)
			else:
				ln(chd + Vector2(-9, -1), chd + Vector2(9, -1), accent, 2.2)
		2:  # steel helm with a plume / ember-lit horned helm
			pl([chd + Vector2(-9, 1), chd + Vector2(-9, -4), chd + Vector2(-4, -10), chd + Vector2(5, -10), chd + Vector2(9, -4), chd + Vector2(9, 1)], mt, 1.5)
			if e:
				horns(chd, 9.0, 10.0)
				ember_seam(chd + Vector2(-8, -2), chd + Vector2(8, -2), 1.8, hot)
			else:
				plume(chd + Vector2(-1, -9), 14.0, accent, 3.6, 1.0)
		3:  # gold-crested helm / crown of horns
			pl([chd + Vector2(-9, 1), chd + Vector2(-9, -4), chd + Vector2(-4, -10), chd + Vector2(5, -10), chd + Vector2(9, -4), chd + Vector2(9, 1)], mt, 1.5)
			if e:
				crown_pts(chd + Vector2(0, -9), 8.0, 11.0, 3, hot)
			else:
				plume(chd + Vector2(-1, -9), 18.0, accent, 4.2, 1.0)
				ln(chd + Vector2(-9, -1), chd + Vector2(9, -1), trim, 2.2)
		_:  # laurel crown / blazing crest
			if e:
				crown_pts(chd + Vector2(0, -9), 9.0, 14.0, 4, hot)
				flame(chd + Vector2(0, -20), 12.0, 8.0, trim, 1.0)
			else:
				pl([chd + Vector2(-9, 1), chd + Vector2(-9, -4), chd + Vector2(-4, -10), chd + Vector2(5, -10), chd + Vector2(9, -4), chd + Vector2(9, 1)], mt, 1.5)
				crown_pts(chd + Vector2(0, -10), 8.0, 9.0, 3, trim)
				glow_disc(chd + Vector2(0, -8), 15.0, hot, 0.2)

func _siege_wheel(wc: Vector2, wr: float, wood: Color, spin: float, e: bool, k: int):
	c.draw_circle(wc, wr + 1.8, ink)
	c.draw_circle(wc, wr, wood if not e else mt_d)
	if k >= 1:
		c.draw_arc(wc, wr - 1.2, 0.0, TAU, 12, mt, 2.6, true)
	for i in 4:
		var a = spin + i * PI / 4.0
		ln(wc - Vector2.from_angle(a) * wr * 0.9, wc + Vector2.from_angle(a) * wr * 0.9, hot if (k >= 4 and not e) else ink, 2.0 if k < 4 else 2.6)
	c.draw_circle(wc, 3.2 + k * 0.3, accent)
	if e:
		var n = 6 if k < 2 else 8
		for i in n:
			var a2 = spin + i * TAU / n
			var tipc = BONE if k < 2 else (mt if k < 4 else hot)
			var tl = 6.0 + k * 1.5
			pf([wc + Vector2.from_angle(a2 - 0.12) * wr, wc + Vector2.from_angle(a2) * (wr + tl), wc + Vector2.from_angle(a2 + 0.12) * wr], tipc)
		if k >= 4:
			c.draw_arc(wc, wr + 2.0, spin, spin + TAU, 12, Color(hot.r, hot.g, hot.b, 0.85 * ink.a), 2.4, true)
	elif k >= 2:
		for i in 4:
			var a3 = spin + i * TAU / 4.0 + 0.4
			pf([wc + Vector2.from_angle(a3 - 0.1) * wr, wc + Vector2.from_angle(a3) * (wr + 3.0 + k), wc + Vector2.from_angle(a3 + 0.1) * wr], trim if k < 4 else hot)

func kind_siege():
	var e = is_enemy()
	var k = clampi(rank, 0, 4)
	var wood = Color("a8805a") if not e else deep.lerp(PLUM, 0.35)
	if not e and k >= 2:
		wood = Color("8a6445")
	if not e and k == 4:
		wood = main.lightened(0.14)
	var wr = SIEGE_WR[k]
	var spin = ph * 0.85
	var jolt = absf(sin(ph * 2.0)) * 1.2 * mv
	var by = -jolt
	var wl = Vector2(-21.0, -wr)
	var wf = Vector2(23.0, -wr)
	# crew pusher
	var cp = Vector2(-46 + sin(ph) * 2.0 * mv - hitf * 3.0, -2)
	var cb = cp + Vector2(0, -20 - absf(cos(ph)) * 1.5 * mv)
	c.draw_polyline(PackedVector2Array([cb + Vector2(0, 8), cb + Vector2(3, 14), cp + Vector2(sin(ph) * 5.0 * mv + 3, 0)]), ink, 4.8, true)
	c.draw_polyline(PackedVector2Array([cb + Vector2(0, 8), cb + Vector2(-2, 14), cp + Vector2(-sin(ph) * 5.0 * mv - 2, 0)]), ink, 4.8, true)
	_siege_crew(cb, e, k)
	arm(cb + Vector2(2, -2), Vector2(-33, -24 + jolt), main, 4.0, -1.0, 11.0, 11.0)
	# Royal / Mythic: a hanging skirt of cloth behind the wheels
	if k >= 3 and not e:
		pl([Vector2(-34, -15 + by), Vector2(34, -15 + by), Vector2(32, -4 + by), Vector2(20, 0 + by + sin(tm * 3.0)), Vector2(8, -4 + by), Vector2(-6, 0 + by + sin(tm * 3.0 + 1.0)), Vector2(-22, -4 + by), Vector2(-33, -1 + by)], accent, 1.4)
	# Cinder: chains drag and rib frame
	if e and k >= 1:
		var sg = sin(tm * 3.0 + ph) * 1.5
		for xx in [-30.0, 28.0]:
			ln(Vector2(xx, -14 + by), Vector2(xx - 2.0 + sg, -3), mt, 2.2)
			c.draw_circle(Vector2(xx - 2.0 + sg, -3), 2.0, mt)
	# cart body
	match k:
		0, 1:
			pl([Vector2(-34, -15 + by), Vector2(-34, -31 + by), Vector2(32, -31 + by), Vector2(36, -22 + by), Vector2(30, -13 + by)], wood)
		2:
			pl([Vector2(-36, -14 + by), Vector2(-36, -32 + by), Vector2(32, -32 + by), Vector2(40, -22 + by), Vector2(32, -13 + by)], wood)
			pl([Vector2(30, -31 + by), Vector2(46, -22 + by), Vector2(30, -14 + by)], mt, 1.6)
		_:
			pl([Vector2(-36, -13 + by), Vector2(-36, -33 + by), Vector2(32, -33 + by), Vector2(42, -22 + by), Vector2(32, -12 + by)], wood)
	for xx in [-22.0, -6.0, 10.0, 24.0]:
		ln(Vector2(xx, -30 + by), Vector2(xx, -14 + by), ink, 1.6)
	ln(Vector2(-33, -29 + by), Vector2(33, -29 + by), accent if k < 2 else trim, 3.0)
	if k >= 1 and not e:
		ln(Vector2(-35, -15 + by), Vector2(33, -14 + by), mt, 2.6)
	if e and k >= 1:
		for i in 4:
			var sx = -26.0 + i * 17.0
			pf([Vector2(sx - 4, -32 + by), Vector2(sx, -41 - k * 1.5 + by), Vector2(sx + 4, -32 + by)], mt if k < 3 else BONE)
	if e and k >= 2:
		ember_seam(Vector2(-30, -23 + by), Vector2(26, -23 + by), 2.0, hot)
	# prow / ram
	match k:
		1:
			if not e:
				pl([Vector2(34, -26 + by), Vector2(46, -21 + by), Vector2(34, -16 + by)], mt, 1.6)
			else:
				pl([Vector2(34, -26 + by), Vector2(50, -21 + by), Vector2(34, -16 + by)], mt, 1.6)
		3:
			if e:
				# horned skull prow
				pl([Vector2(34, -34 + by), Vector2(48, -30 + by), Vector2(50, -20 + by), Vector2(44, -14 + by), Vector2(34, -14 + by)], BONE, 1.8)
				c.draw_circle(Vector2(43, -26 + by), 2.6, ink)
				c.draw_circle(Vector2(43, -26 + by), 1.4, hot)
				pf([Vector2(38, -33 + by), Vector2(34, -48 + by), Vector2(44, -33 + by)], BONE)
		4:
			if e:
				pl([Vector2(32, -36 + by), Vector2(52, -32 + by), Vector2(56, -20 + by), Vector2(46, -12 + by), Vector2(32, -12 + by)], mt, 2.0)
				c.draw_circle(Vector2(46, -26 + by), 3.4, ink)
				c.draw_circle(Vector2(46, -26 + by), 2.0, hot)
				pf([Vector2(38, -35 + by), Vector2(30, -56 + by), Vector2(46, -35 + by)], hot)
				pf([Vector2(52, -33 + by), Vector2(64, -44 + by), Vector2(58, -29 + by)], BONE)
				flame(Vector2(42, -36 + by), 14.0, 9.0, hot, 2.0)
	if k == 4 and not e:
		# dragon prow: gilded neck and head thrust forward; the jaw opens with the strike
		var jaw = clampf(charge + maxf(sw, 0.0) * 0.6, 0.0, 1.0)
		pl([Vector2(30, -30 + by), Vector2(40, -42 + by), Vector2(50, -40 + by), Vector2(48, -33 + by), Vector2(40, -30 + by), Vector2(34, -14 + by)], trim, 1.8)
		pl([Vector2(42, -44 + by), Vector2(60, -40 + by), Vector2(64, -33 + jaw * 3.0 + by), Vector2(50, -32 + by), Vector2(44, -36 + by)], trim, 1.8)
		pl([Vector2(50, -32 + by), Vector2(63, -32 + jaw * 5.0 + by), Vector2(60, -27 + jaw * 6.0 + by), Vector2(48, -29 + by)], mt.darkened(0.15), 1.4)
		c.draw_circle(Vector2(50, -41 + by), 1.8, hot)
		pf([Vector2(44, -44 + by), Vector2(38, -52 + by), Vector2(48, -45 + by)], accent)
	# A-frame and arm
	var frame_h = SIEGE_PIV[k] - 4.0
	var pivot = Vector2(0, SIEGE_PIV[k] + by)
	match k:
		0:
			pl([Vector2(-6, -31 + by), Vector2(0, frame_h + by), Vector2(6, -31 + by)], wood, 2.0)
		1:
			pl([Vector2(-10, -31 + by), Vector2(-1, frame_h + by), Vector2(2, frame_h + by), Vector2(10, -31 + by)], wood, 2.0)
			ln(Vector2(-6, -42 + by), Vector2(6, -42 + by), mt, 2.4)
		2:
			pl([Vector2(-12, -32 + by), Vector2(-2, frame_h + by), Vector2(2, frame_h + by), Vector2(12, -32 + by)], wood, 2.0)
			ln(Vector2(-8, -44 + by), Vector2(8, -44 + by), mt, 2.4)
			ln(Vector2(-6, -54 + by), Vector2(6, -54 + by), mt, 2.4)
		_:
			var fc = wood
			pl([Vector2(-13, -33 + by), Vector2(-3, frame_h + by), Vector2(3, frame_h + by), Vector2(13, -33 + by)], fc, 2.0)
			ln(Vector2(-9, -46 + by), Vector2(9, -46 + by), trim if not e else hot, 2.4)
			ln(Vector2(-6, -57 + by), Vector2(6, -57 + by), trim if not e else hot, 2.4)
	var ang = lerp3(2.55, 2.95, 5.18)
	if rec > 0.0:
		ang = lerpf(5.18, 2.55 + TAU, clampf(rec, 0.0, 1.0))
	var dirv = Vector2.from_angle(ang)
	var tip = pivot + dirv * SIEGE_ARM[k]
	var tail_e = pivot - dirv * SIEGE_TAIL[k]
	var arm_col = wood
	if k == 4:
		arm_col = trim if not e else mt
	limb(tail_e, tip, 5.0 + k * 0.5, arm_col)
	if k >= 2:
		ln(tail_e.lerp(tip, 0.2), tail_e.lerp(tip, 0.85), (trim if not e else hot), 1.6)
	# counterweight
	var cwc = STEEL_D if not e else RUST
	if k >= 1:
		cwc = mt
	var cw = 5.0 + k * 1.4
	pl([tail_e + Vector2(-cw, -3), tail_e + Vector2(cw, -3), tail_e + Vector2(cw, cw + 6.0), tail_e + Vector2(-cw, cw + 6.0)], cwc, 1.8)
	if k >= 1:
		ln(tail_e + Vector2(-cw, 2), tail_e + Vector2(cw, 2), ink, 1.2)
	if e and k >= 1:
		ember_seam(tail_e + Vector2(-cw + 2, cw + 2), tail_e + Vector2(cw - 2, cw + 2), 2.0, hot)
	# sling and shot
	dot(tip + Vector2(0, 2), 6.5, wood)
	if not (rec > 0.0 and rec < 0.55):
		var load = tip + Vector2(0, -4)
		if k >= 2:
			ln(tip, load + Vector2(0, 1), ink, 1.6)
			load = tip + Vector2(0, -7)
		match k:
			0, 1:
				dot(load, 6.8 + k * 0.4, STEEL if not e else STEEL_D)
				ln(load + Vector2(-2, -2), load + Vector2(2, 1), ink, 1.2)
			2:
				dot(load, 7.2, STEEL if not e else mt_d)
				if e:
					flame(load + Vector2(0, -5), 10.0 + charge * 4.0, 9.0, hot, 0.5)
			3:
				dot(load, 7.6, mt)
				if e:
					flame(load + Vector2(0, -5), 13.0 + charge * 5.0, 11.0, hot, 0.5)
				else:
					ln(load + Vector2(-6, 0), load + Vector2(6, 0), trim, 2.0)
			_:
				glow_disc(load, 14.0 + charge * 6.0, hot, 0.16)
				dot(load, 7.8, hot if not e else mt_d)
				if e:
					flame(load + Vector2(0, -6), 16.0 + charge * 6.0, 13.0, trim, 0.5)
					flame(load + Vector2(0, -6), 9.0, 7.0, hot, 1.5)
				else:
					star4(load, 6.5 + sin(tm * 4.0), Color(1, 0.98, 0.8, ink.a), tm * 2.0)
	c.draw_circle(pivot, 3.6 + k * 0.4, accent if k < 4 or e else hot)
	if k >= 3 and not e:
		pf([pivot + Vector2(-4, -2), pivot + Vector2(0, -12), pivot + Vector2(4, -2)], trim)
		gem(pivot + Vector2(0, -3), 2.4, accent)
	# wheels
	_siege_wheel(wl, wr, wood, spin, e, k)
	_siege_wheel(wf, wr, wood, spin, e, k)
	# banners
	match k:
		0:
			ln(Vector2(32, -30 + by), Vector2(32, -58 + by), ink, 2.4)
			pf([Vector2(32, -58 + by), Vector2(46 + sin(tm * 6.0) * 2.0, -53 + by), Vector2(32, -46 + by)], accent)
		1:
			banner(Vector2(31, -30 + by), 32.0, 16.0, accent, trim)
		2:
			banner(Vector2(31, -32 + by), 38.0, 18.0, accent, trim)
		3:
			banner(Vector2(31, -33 + by), 42.0, 20.0, accent, trim)
			banner(Vector2(-33, -33 + by), 34.0, 16.0, accent, trim)
		_:
			banner(Vector2(34, -33 + by), 48.0, 22.0, hot if not e else trim, trim if not e else hot)
			banner(Vector2(-33, -33 + by), 38.0, 18.0, accent, trim)
	if k >= 4:
		motes(Vector2(0, -50), 38.0, 60.0, 6, hot, 0.6)
	elif k == 3:
		motes(Vector2(0, -50), 30.0, 50.0, 3, hot, 0.5)
	if e and k >= 3:
		motes(tip, 10.0, 30.0, 3 + k - 2, hot, 0.9, 1.6)
	if rec > 0.0 and rec < 0.35 and not low_fx:
		c.draw_circle(Vector2(30, -12), 10.0 * rec * 3.0, Color(0.85, 0.8, 0.7, 0.5 * (1.0 - rec * 2.8)))
	a_head = Vector2(0, -60)
	a_sh = Vector2(-1, -56)
	a_back = Vector2(-8, -40)

func crowd_siege():
	## Crowd hint: a banner that grows with tier, an armour plate and canopy, a second banner at tier 4, a glow at tier 5
	var h = 16.0 + rank * 6.0
	c.draw_line(Vector2(30, -30), Vector2(30, -30 - h), ink, 2.0)
	c.tri(Vector2(30, -30 - h), Vector2(30 + 10.0 + rank * 3.0, -27 - h), Vector2(30, -18 - h), accent)
	if rank >= 1:
		c.quad(Vector2(-34, -31), Vector2(34, -31), Vector2(34, -38), Vector2(-34, -38), mt)
	if rank >= 2:
		c.quad(Vector2(-14, -38), Vector2(14, -38), Vector2(8, -50 - rank * 2.0), Vector2(-8, -50 - rank * 2.0), trim)
	if rank >= 3:
		c.draw_line(Vector2(-32, -30), Vector2(-32, -30 - h * 0.7), ink, 2.0)
		c.tri(Vector2(-32, -30 - h * 0.7), Vector2(-44, -26 - h * 0.7), Vector2(-32, -18 - h * 0.7), trim)
	if rank >= 4:
		c.draw_circle(Vector2(0, -66), 5.0, hot)
		c.draw_circle(Vector2(-21, -13), 5.0, hot)
		c.draw_circle(Vector2(23, -13), 5.0, hot)

# ---- Warden: floating guardian with layered feather wings, halo and a spear of light ----------------------
# League  1 Recruit fledgling: small wings, thin halo ring, plain spear | 2 Veteran: headband and feather, bronze gorget, leaf-head spear with pennon | 3 Elite: winged steel helm, breastplate, floating aegis shield, third wing layer
#         4 Royal: gold crown-halo, crimson mantle, gilded glaive and banner | 5 Mythic seraph: four wing pairs, radiant halo with rays, lance of light, motes
# Cinder  1 Recruit ash-wing: dark feathers, broken halo arc | 2 Veteran: jagged shard wings, halo shards, barbed spear | 3 Elite: spiked pauldrons, ember-seamed breastplate, long shards, flame-tipped spear
#         4 Royal: horn crown, tattered fire mantle, ring of burning halo flames | 5 Mythic: six shard wings, burning halo ring, third eye, ash motes
func _feathers(p: Vector2, base: float, spread: float, count: int, size: float, col: Color, edge: Color):
	for i in count:
		var k = float(i) / maxf(1.0, count - 1.0)
		var a = base + i * spread
		var L = size * (0.65 + 0.35 * sin(k * PI * 0.9 + 0.3))
		var t = p + Vector2.from_angle(a) * L
		var nrm = Vector2.from_angle(a + PI * 0.5) * (4.2 + 1.5 * k)
		pl([p + nrm * 0.6, p + nrm + Vector2.from_angle(a) * L * 0.55, t, p - nrm + Vector2.from_angle(a) * L * 0.55, p - nrm * 0.6], col, 1.4)

func _angel_shards(p: Vector2, base: float, spread: float, count: int, size: float, col: Color, seam: Color):
	## Cinder wing: barbed shards instead of feathers; `seam` lights a crack down each shard.
	for i in count:
		var k = float(i) / maxf(1.0, count - 1.0)
		var a = base + i * spread
		var L = size * (0.7 + 0.3 * sin(k * PI * 0.9 + 0.3))
		var d = Vector2.from_angle(a)
		var n = Vector2(-d.y, d.x)
		pl([p + n * 3.0, p + d * L * 0.45 + n * 5.5, p + d * L * 0.62 + n * 2.5, p + d * L, p + d * L * 0.5 - n * 3.0, p - n * 3.0], col, 1.4)
		if lod == 0 and seam.a > 0.0:
			ln(p + d * L * 0.25, p + d * L * 0.8, seam, 1.0)

func _angel_wings(shp: Vector2, flap: float, e: bool, k: int):
	var wc = light if not e else Color("43303f").lerp(main, 0.5)
	if not e:
		match k:
			0:
				_feathers(shp + Vector2(-1, 0), -1.45 + flap, -0.4, 3, 30.0, wc.darkened(0.14), ink)
				_feathers(shp + Vector2(-3, 3), -1.95 + flap, -0.4, 3, 34.0, wc, ink)
			1:
				_feathers(shp + Vector2(-1, 0), -1.45 + flap, -0.36, 5, 46.0, wc.darkened(0.14), ink)
				_feathers(shp + Vector2(-3, 3), -1.95 + flap, -0.36, 5, 52.0, wc, ink)
			2:
				_feathers(shp + Vector2(-1, 0), -1.45 + flap, -0.36, 5, 48.0, mt.darkened(0.1), ink)
				_feathers(shp + Vector2(-3, 3), -1.95 + flap, -0.36, 5, 54.0, wc, ink)
			3:
				_feathers(shp + Vector2(0, -2), -1.15 + flap, -0.3, 4, 40.0, mt, ink)
				_feathers(shp + Vector2(-1, 0), -1.45 + flap, -0.36, 5, 52.0, wc.darkened(0.1), ink)
				_feathers(shp + Vector2(-3, 3), -1.95 + flap, -0.36, 6, 58.0, wc, ink)
			_:
				_feathers(shp + Vector2(0, -3), -0.9 + flap, -0.3, 4, 44.0, Color("fff0b8"), ink)
				_feathers(shp + Vector2(-1, -1), -1.4 + flap, -0.34, 6, 58.0, mt, ink)
				_feathers(shp + Vector2(-3, 3), -2.0 + flap, -0.34, 6, 64.0, wc, ink)
				_feathers(shp + Vector2(-2, 5), -2.8 + flap * 0.6, -0.3, 4, 42.0, mt.darkened(0.12), ink)
	else:
		var seam = Color(0, 0, 0, 0)
		var fw = mt.lerp(main, 0.25)
		var bw = main.lightened(0.18)
		if k >= 1:
			seam = Color(hot.r, hot.g, hot.b, ink.a * 0.8)
		match k:
			0:
				_feathers(shp + Vector2(-1, 0), -1.45 + flap, -0.4, 4, 40.0, wc.darkened(0.2), ink)
				_feathers(shp + Vector2(-3, 3), -1.95 + flap, -0.4, 4, 44.0, wc, ink)
			1:
				_angel_shards(shp + Vector2(-1, 0), -1.45 + flap, -0.4, 4, 46.0, fw, seam)
				_angel_shards(shp + Vector2(-3, 3), -1.95 + flap, -0.4, 4, 50.0, bw, seam)
			2:
				_angel_shards(shp + Vector2(-1, 0), -1.4 + flap, -0.34, 5, 54.0, fw, seam)
				_angel_shards(shp + Vector2(-3, 3), -2.0 + flap, -0.34, 5, 60.0, bw, seam)
			3:
				_angel_shards(shp + Vector2(0, -2), -1.1 + flap, -0.3, 4, 46.0, mt, seam)
				_angel_shards(shp + Vector2(-1, 0), -1.4 + flap, -0.32, 6, 62.0, fw, seam)
				_angel_shards(shp + Vector2(-3, 3), -2.0 + flap, -0.32, 6, 66.0, bw, seam)
			_:
				_angel_shards(shp + Vector2(0, -3), -0.9 + flap, -0.3, 4, 50.0, mt, seam)
				_angel_shards(shp + Vector2(-1, -1), -1.4 + flap, -0.3, 7, 68.0, fw, seam)
				_angel_shards(shp + Vector2(-3, 3), -2.0 + flap, -0.3, 7, 74.0, bw, seam)
				_angel_shards(shp + Vector2(-2, 5), -2.8 + flap * 0.6, -0.28, 4, 46.0, mt_d, seam)
				if lod == 0:
					for i in 4:
						var a = -1.4 + flap - i * 0.55
						flame(shp + Vector2.from_angle(a) * 66.0, 9.0, 6.0, hot, i * 1.3)

func _angel_halo(hp: Vector2, e: bool, k: int):
	var hr = 9.0 + k
	if not e:
		var halo = PackedVector2Array()
		for i in 15:
			halo.append(hp + Vector2(cos(i * TAU / 14.0) * (hr + 2.0), sin(i * TAU / 14.0) * 3.6))
		c.draw_polyline(halo, ink, 4.0 + k * 0.8, true)
		c.draw_polyline(halo, GOLD if k >= 2 else (mt if k == 1 else light), 2.0 + k * 0.7, true)
		if k >= 3:
			var h2 = hp + Vector2(0, -6)
			c.draw_arc(h2, hr * 0.6, PI * 1.1, PI * 1.9, 8, ink, 4.0, true)
			c.draw_arc(h2, hr * 0.6, PI * 1.1, PI * 1.9, 8, trim, 2.0, true)
		if k >= 4 and lod == 0:
			for i in 7:
				var a = PI * 1.08 + i * PI * 0.14
				ln(hp + Vector2(cos(a) * 15.0, sin(a) * 9.0), hp + Vector2(cos(a) * 25.0, sin(a) * 17.0), hot, 2.0)
			glow_disc(hp, 20.0, hot, 0.2)
	else:
		# broken halo: arcs, then shards, then a ring of flames
		match k:
			0:
				c.draw_arc(hp, 10.0, 0.4, 4.2, 12, RUST, 3.0, true)
			1:
				c.draw_arc(hp, 10.0, 0.4, 2.6, 8, E_ACC[1], 3.0, true)
				c.draw_arc(hp, 10.0, 3.4, 5.0, 8, E_ACC[1], 3.0, true)
				pf([hp + Vector2(11, 0), hp + Vector2(15, -6), hp + Vector2(9, -3)], hot)
			2:
				for i in 5:
					var a = 0.3 + i * 1.15
					var d = Vector2.from_angle(a)
					pl([hp + d * 8.0 + Vector2(-d.y, d.x) * 2.5, hp + d * 15.0, hp + d * 8.0 - Vector2(-d.y, d.x) * 2.5], hot, 1.2)
			3:
				c.draw_arc(hp, 10.0, 0.0, TAU, 12, mt, 3.0, true)
				for i in 3:
					flame(hp + Vector2(-8 + i * 8, -7), 9.0 + (i % 2) * 3.0, 6.0, hot, i * 1.7)
			_:
				c.draw_arc(hp, 11.0, 0.0, TAU, 12, trim, 3.4, true)
				for i in 5:
					flame(hp + Vector2(-11 + i * 5.5, -8 - (2 - absi(i - 2)) * 1.5), 11.0 + (i % 2) * 4.0, 6.0, hot if i % 2 == 0 else trim, i * 1.3)
				glow_disc(hp, 22.0, hot, 0.2)

func _angel_spear(g: Vector2, d: Vector2, e: bool, k: int):
	var n = Vector2(-d.y, d.x)
	var length = [50.0, 52.0, 56.0, 60.0, 68.0][k]
	var top = g + d * length
	var bot = g - d * 26.0
	var shaft = GOLD if not e else RUST
	if k >= 2 and e:
		shaft = mt
	ln(bot, top, ink, 5.2)
	ln(bot, top, shaft, 2.8)
	var lc = Color(1.0, 0.95, 0.7) if not e else EMBER
	if k >= 2:
		lc = trim if not e else hot
	var hl = [12.0, 14.0, 17.0, 20.0, 26.0][k]
	var hw = [4.0, 4.5, 5.5, 6.5, 7.5][k]
	if not e:
		if k <= 1:
			pf([top + n * hw, top + d * hl, top - n * hw], lc)
		else:
			pl([top - d * 4.0 + n * hw, top + d * hl * 0.4 + n * hw * 1.1, top + d * hl, top + d * hl * 0.4 - n * hw * 1.1, top - d * 4.0 - n * hw], lc if k < 4 else Color("fffbe0"), 1.4)
			ln(top - n * (hw + 3.0), top + n * (hw + 3.0), shaft, 2.4)
		if k >= 1:
			var fl = sin(tm * 7.0) * 2.0
			pf([top - d * 7.0, top - d * 7.0 - Vector2(10, 0) + Vector2(0, 2.0 + fl), top - d * 7.0 + Vector2(-2, 7)], accent)
		if k >= 3:
			ln(top - d * 12.0, top - d * 12.0 + Vector2(-12, 3.0 + sin(tm * 6.0) * 2.0), accent, 3.0)
	else:
		var barb = [3.0, 3.4, 4.0, 4.4, 5.0][k]
		pl([top - d * 4.0 + n * barb, top + d * hl * 0.3 + n * barb * 1.5, top + d * hl * 0.45 + n * barb * 0.5, top + d * hl, top + d * hl * 0.45 - n * barb * 0.5, top + d * hl * 0.3 - n * barb * 1.5, top - d * 4.0 - n * barb], lc, 1.4)
		if k >= 1:
			ln(top - n * 5.0 - d * 2.0, top + n * 5.0 - d * 2.0, shaft, 2.4)
		if k >= 3:
			flame(top + d * hl * 0.6, 12.0 + charge * 6.0, 9.0, hot, 0.3)
	if not low_fx:
		if k >= 3 or charge > 0.2:
			glow_disc(top, 6.0 + charge * 8.0 + swing * 6.0 + k * 1.5, lc, 0.22)
	if k >= 4:
		star4(top + d * (hl + 6.0), 6.0 + sin(tm * 4.0), Color(1, 1, 0.85, ink.a), tm)

func kind_angel():
	var e = is_enemy()
	var k = clampi(rank, 0, 4)
	var hov = sin(tm * 2.8) * 3.5 - 16.0
	var flap = sin(tm * 3.4) * 0.28 + lerp3(0.0, -0.6, 0.5)
	var robe = main if not e else deep.lerp(main, 0.3)
	var shp = Vector2(-1, -46 + hov)
	# Royal and Mythic: a flowing mantle behind everything
	if k >= 3:
		cape(shp + Vector2(-5, -2), 34.0 + k * 3.0, 17.0, accent if not e else deep, trim if not e else hot, 3.0)
	_angel_wings(shp, flap, e, k)
	# Mythic: a ring of light orbits the figure
	if k >= 4 and lod == 0:
		var rc = shp + Vector2(0, 2)
		c.draw_arc(rc, 30.0, PI * 0.1 + tm * 0.6, PI * 0.1 + tm * 0.6 + PI * 0.8, 8, Color(hot.r, hot.g, hot.b, 0.7 * ink.a), 2.4, true)
		c.draw_arc(rc, 34.0, PI * 1.2 - tm * 0.5, PI * 1.2 - tm * 0.5 + PI * 0.7, 8, Color(trim.r, trim.g, trim.b, 0.6 * ink.a), 1.8, true)
	# floating aegis (Elite and up, League)
	if k >= 2 and not e:
		var sp = shp + Vector2(-14, 8 + sin(tm * 2.4) * 2.0)
		var sr = 8.0 + k
		pl([sp + Vector2(-sr, -sr), sp + Vector2(sr, -sr), sp + Vector2(sr, 2), sp + Vector2(0, sr + 4), sp + Vector2(-sr, 2)], mt if k < 4 else trim, 1.8)
		ln(sp + Vector2(0, -sr + 2), sp + Vector2(0, sr + 1), accent if k >= 3 else trim, 2.0)
	# robe cone and wisp hem
	pl([shp + Vector2(-8, 0), shp + Vector2(8, 0), Vector2(14 + sin(tm * 3.0) * 2.0, -4 + hov * 0.5), Vector2(4, 4 + hov * 0.2), Vector2(-4, -3 + hov * 0.4), Vector2(-14 + sin(tm * 3.0 + 1.0) * 2.0, -4 + hov * 0.5)], robe)
	if e and k >= 3:
		for i in 3:
			pf([Vector2(-10 + i * 9, -4 + hov * 0.5), Vector2(-7 + i * 9, 6 + hov * 0.3), Vector2(-4 + i * 9, -4 + hov * 0.5)], hot)
	ln(shp + Vector2(0, 2), Vector2(0, -3 + hov * 0.5), accent if not e else hot, 3.0)
	pl([shp + Vector2(-8, 0), shp + Vector2(8, 0), shp + Vector2(9, 9), shp + Vector2(-9, 9)], main if not e else deep, 1.6)
	# armour by tier
	match k:
		1:
			pl([shp + Vector2(-5, -1), shp + Vector2(5, -1), shp + Vector2(4, 3), shp + Vector2(-4, 3)], mt, 1.2)
		2:
			pl([shp + Vector2(-8, 0), shp + Vector2(8, 0), shp + Vector2(7, 9), shp + Vector2(-7, 9)], mt, 1.6)
			ln(shp + Vector2(0, 1), shp + Vector2(0, 9), mt_d, 1.6)
		3, 4:
			pl([shp + Vector2(-8, 0), shp + Vector2(8, 0), shp + Vector2(7, 9), shp + Vector2(-7, 9)], mt, 1.6)
			ln(shp + Vector2(-7, 6), shp + Vector2(7, 6), trim if not e else hot, 2.0)
			gem(shp + Vector2(0, 3), 2.8 if k == 3 else 3.4, hot)
	if e and k >= 2:
		ember_seam(shp + Vector2(-5, 1), shp + Vector2(-2, 8), 1.8, hot)
		ember_seam(shp + Vector2(5, 1), shp + Vector2(2, 8), 1.8, hot)
	var hdp = shp + Vector2(1.5, -12.5 + sin(tm * 2.8 + 0.7) * 0.6 - hitf * 2.0)
	var saved = hd
	hd = hdp
	face(10.5)
	hd = saved
	# headgear
	if e:
		match k:
			0, 1:
				pf([hdp + Vector2(-12, 5), hdp + Vector2(-12, -5), hdp + Vector2(-4, -12), hdp + Vector2(8, -9), hdp + Vector2(2, -4), hdp + Vector2(-4, 3)], deep)
				horns(hdp, 10.5, 9.0)
			2:
				pl([hdp + Vector2(-12, 5), hdp + Vector2(-12, -5), hdp + Vector2(-4, -12), hdp + Vector2(8, -9), hdp + Vector2(2, -4), hdp + Vector2(-4, 3)], mt)
				horns(hdp, 10.5, 12.0)
			3:
				pl([hdp + Vector2(-12, 5), hdp + Vector2(-12, -5), hdp + Vector2(-4, -12), hdp + Vector2(8, -9), hdp + Vector2(2, -4), hdp + Vector2(-4, 3)], mt)
				horns(hdp, 10.5, 15.0)
				ember_seam(hdp + Vector2(-8, -4), hdp + Vector2(0, -9), 1.8, hot)
			_:
				pl([hdp + Vector2(-12, 5), hdp + Vector2(-12, -5), hdp + Vector2(-4, -12), hdp + Vector2(8, -9), hdp + Vector2(2, -4), hdp + Vector2(-4, 3)], mt)
				horns(hdp, 10.5, 18.0)
				c.draw_circle(hdp + Vector2(5, -8), 2.2, hot)
				motes(hdp + Vector2(0, -10), 12.0, 40.0, 4, hot, 0.6)
	else:
		match k:
			1:
				ln(hdp + Vector2(-10, -5), hdp + Vector2(10, -6), accent, 2.6)
				pf([hdp + Vector2(-9, -5), hdp + Vector2(-14, -14), hdp + Vector2(-5, -6)], light)
			2:
				pl([hdp + Vector2(-11, 1), hdp + Vector2(-11, -4), hdp + Vector2(-5, -10), hdp + Vector2(6, -10), hdp + Vector2(11, -4), hdp + Vector2(11, 1)], mt, 1.6)
				pf([hdp + Vector2(-9, -4), hdp + Vector2(-17, -12), hdp + Vector2(-6, -7)], light)
			3:
				pl([hdp + Vector2(-11, 1), hdp + Vector2(-11, -4), hdp + Vector2(-5, -10), hdp + Vector2(6, -10), hdp + Vector2(11, -4), hdp + Vector2(11, 1)], mt, 1.6)
				pf([hdp + Vector2(-9, -4), hdp + Vector2(-19, -14), hdp + Vector2(-5, -7)], light)
				plume(hdp + Vector2(-1, -10), 12.0, accent, 3.6, 2.0)
			4:
				crown_pts(hdp + Vector2(0, -8), 9.0, 12.0, 4, trim)
				gem(hdp + Vector2(0, -12), 2.4, hot)
	_angel_halo(hdp + Vector2(0, -15), e, k)
	# spear
	var d = Vector2.from_angle(lerp3(-1.25, -1.9, -0.45))
	var g = shp + Vector2(15, 12)
	arm(shp + Vector2(2, 0), g, robe)
	_angel_spear(g, d, e, k)
	hand(g, skin if not e else light)
	if k >= 4:
		motes(shp + Vector2(0, -10), 40.0, 90.0, 7, hot if not e else trim, 0.5)
	elif k == 3:
		motes(shp + Vector2(0, -6), 34.0, 70.0, 3, hot, 0.4)
	a_head = hdp + Vector2(0, -18)
	a_sh = shp
	a_back = shp + Vector2(-3, 3)

func crowd_angel():
	## Crowd hint: halo and wing span grow with tier
	var t = _cr_top
	c.draw_line(t + Vector2(-9, -15), t + Vector2(9, -15), trim, 2.0 + rank * 0.6)
	c.tri(t + Vector2(-4, 6), t + Vector2(-40 - rank * 5.0, -8 - rank * 3.0), t + Vector2(-8, 24), accent)
	if rank >= 3:
		c.tri(t + Vector2(-6, 2), t + Vector2(-30, -30 - rank * 3.0), t + Vector2(0, 10), mt)
	if rank >= 4:
		c.draw_circle(t + Vector2(0, -21), 3.4, hot)

# ---- Stonekin: lumbering rock giant; both fists slam down on the strike -------------------------------------
# League  1 Recruit mossy boulder with a sage rune | 2 Veteran: stone brow-helm, bronze fist bands, flat slab pauldrons | 3 Elite carved colossus: crested head, steel chest bands, gauntlet fists, glowing ice runes
#         4 Royal marble giant: gold crown, gold inlay, crimson tabard and mantle | 5 Mythic crystal-veined titan: crystal crown and shoulder spires, glowing core, orbiting boulders
# Cinder  1 Recruit charred rubble with an ember crack | 2 Veteran: rusted spiked pauldrons, chain across the chest | 3 Elite: lava-veined limbs, ram-horn helm, back spines
#         4 Royal obsidian lord: horn crown, molten core, tattered ember mantle | 5 Mythic magma colossus: cracks everywhere, fire crown, shoulder flames, flaming boulders orbit
const GOLEM_ROCK = [Color("b7b09c"), Color("bcb5a0"), Color("a9b0b0"), Color("d9d3c2"), Color("7f89b2")]
const GOLEM_ROCK_E = [Color("463540"), Color("41303b"), Color("3a2a35"), Color("2e2029"), Color("241a22")]

func _golem_shoulder(p: Vector2, r: float, rockc: Color, rock_d: Color, e: bool, k: int, front: bool):
	## shoulder boulder plus the tier's pauldron / spire
	match k:
		1:
			if not e:
				pl([p + Vector2(-r, -r * 0.4), p + Vector2(r, -r * 0.4), p + Vector2(r * 0.9, -r * 0.9), p + Vector2(-r * 0.9, -r * 0.9)], mt, 1.6)
			else:
				pauldron(p + Vector2(0, -2), r * 0.9, mt, hot, 2, mt)
		2:
			if not e:
				pl([p + Vector2(-r * 1.1, -r * 0.3), p + Vector2(r * 1.1, -r * 0.3), p + Vector2(r, -r * 1.0), p + Vector2(-r, -r * 1.0)], mt, 1.8)
				ln(p + Vector2(-r, -r * 0.65), p + Vector2(r, -r * 0.65), hot, 1.6)
			else:
				pauldron(p + Vector2(0, -2), r, mt, hot, 3, BONE)
		3:
			if not e:
				pl([p + Vector2(-r * 1.1, -r * 0.2), p + Vector2(r * 1.1, -r * 0.2), p + Vector2(r, -r * 1.05), p + Vector2(-r, -r * 1.05)], mt, 1.8)
				gem(p + Vector2(0, -r * 0.6), 2.6, hot)
			else:
				pauldron(p + Vector2(0, -2), r * 1.05, mt, hot, 3, hot)
		4:
			if not e:
				for i in 3:
					var bx = p.x + (i - 1) * 5.0
					var hh = 17.0 - absi(i - 1) * 5.0
					pl([Vector2(bx - 3.5, p.y - r * 0.6), Vector2(bx + (i - 1) * 1.5, p.y - r * 0.6 - hh), Vector2(bx + 3.5, p.y - r * 0.6)], hot, 1.4)
			else:
				pauldron(p + Vector2(0, -2), r * 1.1, mt, hot, 4, BONE)
				flame(p + Vector2(0, -r - 3.0), 12.0 + sin(tm * 3.0) * 2.0, 9.0, hot, float(front))

func _golem_head(hdp: Vector2, rockc: Color, crack: Color, e: bool, k: int):
	pl([hdp + Vector2(-10, 5), hdp + Vector2(-9, -6), hdp + Vector2(0, -11), hdp + Vector2(9, -7), hdp + Vector2(11, 5)], rockc, 2.2)
	ln(hdp + Vector2(2, -2), hdp + Vector2(10, -2), crack, 3.2)
	match k:
		0:
			if e:
				horns(hdp, 10.0, 11.0)
		1:
			pl([hdp + Vector2(-11, -3), hdp + Vector2(11, -3), hdp + Vector2(9, -11), hdp + Vector2(-9, -11)], mt, 1.6)
			if e:
				horns(hdp, 10.0, 12.0)
		2:
			if not e:
				pl([hdp + Vector2(-5, -9), hdp + Vector2(0, -23), hdp + Vector2(8, -9)], mt, 1.6)
				pl([hdp + Vector2(-11, -3), hdp + Vector2(11, -3), hdp + Vector2(9, -10), hdp + Vector2(-9, -10)], mt, 1.6)
			else:
				horns(hdp, 10.0, 16.0)
				ember_seam(hdp + Vector2(-8, -4), hdp + Vector2(8, -4), 1.8, hot)
		3:
			if not e:
				crown_pts(hdp + Vector2(0, -8), 9.0, 13.0, 4, trim)
				gem(hdp + Vector2(0, -13), 2.4, accent)
			else:
				horns(hdp, 10.0, 18.0)
				crown_pts(hdp + Vector2(0, -9), 8.0, 10.0, 3, hot)
		_:
			if not e:
				for i in 5:
					var bx = hdp.x + (i - 2) * 4.2
					var hh = 22.0 - absi(i - 2) * 4.5
					pl([Vector2(bx - 3.0, hdp.y - 8.0), Vector2(bx + (i - 2) * 1.2, hdp.y - 8.0 - hh), Vector2(bx + 3.0, hdp.y - 8.0)], hot if i % 2 == 0 else trim, 1.4)
				glow_disc(hdp + Vector2(0, -12), 14.0, hot, 0.1)
			else:
				horns(hdp, 10.0, 20.0)
				for i in 4:
					flame(hdp + Vector2(-9 + i * 6, -9), 14.0 + (i % 2) * 6.0, 7.0, hot if i % 2 == 0 else trim, i * 1.4)

func _golem_torso_marks(body: Vector2, rockc: Color, rock_d: Color, crack: Color, e: bool, k: int):
	ln(body + Vector2(-12, -12), body + Vector2(-4, -2), rock_d, 2.0)
	ln(body + Vector2(-4, -2), body + Vector2(-10, 10), rock_d, 2.0)
	ln(body + Vector2(10, -16), body + Vector2(15, -4), rock_d, 2.0)
	if not e:
		match k:
			0:
				c.draw_arc(body + Vector2(2, 0), 7.0, 0, TAU, 12, crack, 2.4, true)
				ln(body + Vector2(2, -10), body + Vector2(2, 10), crack, 2.4)
				for i in 4:
					pf([body + Vector2(-22 + i * 9, -20 + abs(i - 1.5) * 2.0), body + Vector2(-19 + i * 9, -27 + abs(i - 1.5)), body + Vector2(-15 + i * 9, -20 + abs(i - 1.5) * 2.0)], VENOM)
			1:
				c.draw_arc(body + Vector2(2, 0), 7.0, 0, TAU, 12, crack, 2.4, true)
				ln(body + Vector2(2, -10), body + Vector2(2, 10), crack, 2.4)
				ln(body + Vector2(-23, 8), body + Vector2(24, 8), mt, 3.4)
			2:
				for yy in [-14.0, 6.0]:
					ln(body + Vector2(-23, yy), body + Vector2(24, yy), mt, 3.4)
				c.draw_arc(body + Vector2(2, -4), 6.0, 0, TAU, 12, crack, 2.4, true)
				ln(body + Vector2(2, -10), body + Vector2(2, 2), crack, 2.4)
			3:
				for yy in [-14.0, 6.0]:
					ln(body + Vector2(-23, yy), body + Vector2(24, yy), trim, 3.0)
				gem(body + Vector2(2, -4), 5.0, hot)
				pl([body + Vector2(-8, 8), body + Vector2(12, 8), body + Vector2(10, 30 + sin(tm * 2.0) * 1.5), body + Vector2(2, 25), body + Vector2(-6, 30 + sin(tm * 2.0 + 1.0) * 1.5)], accent, 1.6)
				ln(body + Vector2(-8, 11), body + Vector2(12, 11), trim, 2.0)
			_:
				glow_disc(body + Vector2(2, -4), 16.0, hot, 0.3)
				gem(body + Vector2(2, -4), 6.0, hot)
				for i in 5:
					var a = i * TAU / 5.0 + 0.5
					ln(body + Vector2(2, -4) + Vector2.from_angle(a) * 7.0, body + Vector2(2, -4) + Vector2.from_angle(a) * (13.0 + 3.0 * pulse(3.0, i)), hot, 1.8)
	else:
		match k:
			0:
				ln(body + Vector2(-16, -4), body + Vector2(-6, 4), crack, 2.6)
				ln(body + Vector2(-6, 4), body + Vector2(4, 0), crack, 2.6)
				ln(body + Vector2(4, 0), body + Vector2(12, 12), crack, 2.6)
				ln(body + Vector2(4, 0), body + Vector2(8, -12), crack, 2.2)
			1:
				ln(body + Vector2(-16, -4), body + Vector2(-6, 4), crack, 2.6)
				ln(body + Vector2(-6, 4), body + Vector2(4, 0), crack, 2.6)
				ln(body + Vector2(4, 0), body + Vector2(12, 12), crack, 2.6)
				ln(body + Vector2(-22, -14), body + Vector2(2, 6), mt_d, 3.0)
				ln(body + Vector2(24, -14), body + Vector2(2, 6), mt_d, 3.0)
				c.draw_circle(body + Vector2(2, 6), 3.4, mt)
			2:
				for pr in [[-18.0, -2.0, -6.0, 6.0, 4.0, 0.0], [4.0, 0.0, 12.0, 14.0, 6.0, -14.0]]:
					ember_seam(body + Vector2(pr[0], pr[1]), body + Vector2(pr[2], pr[3]), 2.8, hot)
					ember_seam(body + Vector2(pr[2], pr[3]), body + Vector2(pr[4], pr[5]), 2.2, hot)
				for i in 4:
					pf([body + Vector2(-18 + i * 11, -24), body + Vector2(-15 + i * 11, -34 - (i % 2) * 4), body + Vector2(-11 + i * 11, -24)], mt)
			3:
				for i in 4:
					pf([body + Vector2(-18 + i * 11, -24), body + Vector2(-15 + i * 11, -35 - (i % 2) * 4), body + Vector2(-11 + i * 11, -24)], BONE)
				glow_disc(body + Vector2(2, -2), 15.0, hot, 0.3)
				gem(body + Vector2(2, -2), 5.5, hot)
				ember_seam(body + Vector2(-20, 4), body + Vector2(-8, 0), 2.4, hot)
				ember_seam(body + Vector2(12, 0), body + Vector2(22, 8), 2.4, hot)
			_:
				for pr in [[-20.0, -10.0, -8.0, 0.0], [-8.0, 0.0, -14.0, 16.0], [-8.0, 0.0, 6.0, 4.0], [6.0, 4.0, 18.0, -6.0], [6.0, 4.0, 10.0, 18.0], [14.0, -16.0, 18.0, -6.0], [-14.0, -22.0, -20.0, -10.0]]:
					ember_seam(body + Vector2(pr[0], pr[1]), body + Vector2(pr[2], pr[3]), 3.0, hot)
				glow_disc(body + Vector2(2, -2), 19.0, hot, 0.3)
				gem(body + Vector2(2, -2), 6.5, trim)
				for i in 5:
					pf([body + Vector2(-20 + i * 9, -24), body + Vector2(-17 + i * 9, -37 - (i % 2) * 5), body + Vector2(-13 + i * 9, -24)], hot if i % 2 else mt)

func kind_golem():
	var e = is_enemy()
	var k = clampi(rank, 0, 4)
	var rockc = Color("b7b09c") if not e else Color("463540")
	var rock_d = Color("8d8776") if not e else Color("2d222b")
	var crack = SAGE_L if not e else EMBER
	if tiered:
		rockc = GOLEM_ROCK[k] if not e else GOLEM_ROCK_E[k]
		rock_d = rockc.darkened(0.22)
		crack = hot
	var stomp = sin(ph)
	var sway = stomp * 2.5 * mv + sin(tm * 1.4) * 0.8 * (1.0 - mv)
	var lift_a = maxf(0.0, cos(ph)) * 8.0 * mv
	var lift_b = maxf(0.0, -cos(ph)) * 8.0 * mv
	var yb = -absf(cos(ph)) * 2.0 * mv - sin(tm * 2.0) * 0.8
	var body = Vector2(sway + sw * 3.0 - hitf * 4.0, -48 + yb)
	var fr = [10.0, 10.5, 12.0, 12.5, 13.5][k] if tiered else 10.0
	# Royal / Mythic: mantle behind the body
	if tiered and k >= 3:
		cape(body + Vector2(-16, -16), 40.0, 20.0, accent if not e else deep, trim if not e else hot, 5.0)
	# legs
	pl([Vector2(-20 + stomp * 4 * mv, -lift_b), Vector2(-5 + stomp * 4 * mv, -lift_b), Vector2(-5, -28 + yb), Vector2(-19, -30 + yb)], rock_d)
	pl([Vector2(5 - stomp * 4 * mv, -lift_a), Vector2(21 - stomp * 4 * mv, -lift_a), Vector2(19, -30 + yb), Vector2(5, -28 + yb)], rockc)
	if tiered and k >= 1:
		ln(Vector2(-20 + stomp * 4 * mv, -lift_b - 4.0), Vector2(-5 + stomp * 4 * mv, -lift_b - 4.0), mt if k < 3 or e else trim, 3.0)
		ln(Vector2(5 - stomp * 4 * mv, -lift_a - 4.0), Vector2(21 - stomp * 4 * mv, -lift_a - 4.0), mt if k < 3 or e else trim, 3.0)
	if e and k >= 2:
		ember_seam(Vector2(-12, -10), Vector2(-10, -24 + yb), 2.0, hot)
		ember_seam(Vector2(13, -10), Vector2(12, -24 + yb), 2.0, hot)
	# arms (wind up overhead, slam forward)
	var fist_f = Vector2(lerp3(26.0, 8.0, 38.0), lerp3(-26.0, -104.0, -8.0)) + Vector2(sway, yb)
	var fist_b = Vector2(lerp3(-26.0, 0.0, 28.0), lerp3(-30.0, -100.0, -10.0)) + Vector2(sway, yb)
	var sh_b = body + Vector2(-22, -10)
	var sh_f = body + Vector2(22, -10)
	var mid_b = ik(sh_b, fist_b, 24.0, 24.0, -1.0)
	var mid_f = ik(sh_f, fist_f, 24.0, 24.0, -1.0)
	limb3(sh_b, mid_b, fist_b, 12.0, rock_d)
	dot(fist_b, fr - 0.4, rock_d)
	# torso boulder
	pl([body + Vector2(-24, 0), body + Vector2(-20, -20), body + Vector2(-8, -27), body + Vector2(10, -26), body + Vector2(23, -18), body + Vector2(25, 4), body + Vector2(16, 20), body + Vector2(-14, 21)], rockc, 2.4)
	_golem_torso_marks(body, rockc, rock_d, crack, e, k)
	# shoulders & head
	dot(sh_b, 11.0, rock_d)
	if tiered:
		_golem_shoulder(sh_b, 11.0, rockc, rock_d, e, k, false)
	var hdp = body + Vector2(4 + sw * 2.0, -33)
	_golem_head(hdp, rockc, crack, e, k)
	dot(sh_f, 11.5, rockc)
	if tiered:
		_golem_shoulder(sh_f, 11.5, rockc, rock_d, e, k, true)
	limb3(sh_f, mid_f, fist_f, 13.0, rockc)
	if tiered and k >= 1:
		var wb = mid_f.lerp(fist_f, 0.62)
		dot(wb, 7.0, mt if k < 3 or e else trim)
	dot(fist_f, fr + 0.4, rockc)
	if tiered and k >= 2:
		dot(fist_f, 6.0, mt_d if k < 4 else hot)
	# orbiting boulders (Mythic)
	if tiered and k >= 4:
		for i in 4:
			var a = tm * 1.1 + i * TAU / 4.0
			var op = body + Vector2(cos(a) * 40.0, -6.0 + sin(a) * 12.0 - 8.0 * sin(tm + i))
			if sin(a) < 0.0 and lod > 0:
				continue
			dot(op, 5.0 - (0.0 if sin(a) > 0.0 else 1.2), rockc)
			if e:
				flame(op + Vector2(0, -4), 10.0, 6.0, hot, i * 1.1)
			else:
				c.draw_circle(op + Vector2(1, -1), 1.6, hot)
		motes(body + Vector2(0, -20), 30.0, 70.0, 4, hot, 0.5)
	elif tiered and k == 3 and e:
		motes(body + Vector2(0, -20), 26.0, 50.0, 3, hot, 0.5)
	if rec > 0.0 and rec < 0.6 and not low_fx:
		var f = rec / 0.6
		for i in 4:
			var cc = Color(0.8, 0.77, 0.68, (1.0 - f) * 0.7 * ink.a)
			c.draw_circle(Vector2(40 + i * 7 + f * 12, -4 - f * (6 + i * 3)), 4.0 + f * 5.0, cc)
	a_head = hdp + Vector2(0, -11)
	a_sh = sh_f
	a_back = body + Vector2(-20, -14)
	if boss:
		pl([hdp + Vector2(-10, -9), hdp + Vector2(-9, -21), hdp + Vector2(-4, -12), hdp + Vector2(0, -24), hdp + Vector2(4, -12), hdp + Vector2(9, -21), hdp + Vector2(10, -9)], GOLD if not e else EMBER, 2.0)
	if not tiered:
		dress_front()

func crowd_golem():
	## Crowd hint: crest / crown height, shoulder spikes, orbiting boulders
	var t = _cr_top
	c.draw_rect(Rect2(t.x - 16, t.y + 12, 32, 4), trim)
	c.tri(t + Vector2(-8, -6), t + Vector2(8, -6), t + Vector2(0, -10 - rank * 8.0), accent)
	if rank >= 1:
		c.draw_circle(t + Vector2(-24, 16), 6.0 + rank, mt)
		c.draw_circle(t + Vector2(24, 16), 6.0 + rank, mt)
	if rank >= 2:
		c.tri(t + Vector2(-27, 12), t + Vector2(-17, 12), t + Vector2(-22, -4 - rank * 3.0), accent)
		c.tri(t + Vector2(17, 12), t + Vector2(27, 12), t + Vector2(22, -4 - rank * 3.0), accent)
	if rank >= 4:
		c.draw_circle(t + Vector2(-38, 8), 5.0, hot)
		c.draw_circle(t + Vector2(40, 26), 5.0, hot)
		c.draw_circle(t + Vector2(0, 30), 6.0, hot)

# ---- Starcaller: robed astronomer, orbiting stars, crescent-moon staff; enemy is an eclipse-caller -----------
# League  1 Recruit apprentice: hooded, two stars, small moon staff | 2 Veteran: tall bent star-hat, scroll satchel, three stars, longer staff | 3 Elite: wide star-collar, floating astrolabe ring, jewelled crescent, four stars
#         4 Royal: crowned hat, gold-edged midnight mantle, ringed orrery planets circle the staff, five stars | 5 Mythic archmage: two turning armillary rings, constellation lines, sun-crescent staff, six stars
# Cinder  1 Recruit eclipse-caller: black disc and corona behind a hood | 2 Veteran: horned hood, bigger corona, two-pronged staff | 3 Elite: spiked hood, jagged hem, cinder orbiters, flame in the crescent
#         4 Royal: horn crown over a wide black sun, tattered ember mantle, five orbiters | 5 Mythic black-sun archon: double flare ring, ember constellation, burning staff, six meteors
const STAR_ORBIT_N = [2, 3, 4, 5, 6]
const STAR_ORBIT_R = [18.0, 20.0, 21.0, 23.0, 26.0]
const STAR_ECL_R = [16.0, 17.0, 19.0, 21.0, 24.0]
const STAR_STAFF = [40.0, 44.0, 46.0, 48.0, 52.0]
const STAR_MOON = [8.0, 9.0, 10.0, 10.5, 12.0]

func _star_ring(center: Vector2, rx: float, ry: float, tilt: float, a0: float, a1: float, col: Color, w: float):
	var pts = PackedVector2Array()
	var rot = Transform2D(tilt, Vector2.ZERO)
	for i in 13:
		var a = lerpf(a0, a1, float(i) / 12.0)
		pts.append(center + rot * Vector2(cos(a) * rx, sin(a) * ry))
	c.draw_polyline(pts, col, w, true)

func _star_eclipse(hdp: Vector2, k: int):
	## Cinder: the black sun behind the head; corona flares grow with tier
	var r = STAR_ECL_R[k]
	var cc = hdp + Vector2(-2, -1)
	c.draw_circle(cc, r, hot if k >= 1 else RUST)
	var n = [10, 12, 14, 16, 18][k]
	for i in n:
		var a = i * TAU / n + tm * 0.6
		var long = 6.0 + k * 2.0 + sin(tm * 5.0 + i) * 2.0
		pf([cc + Vector2.from_angle(a - 0.12) * (r - 1.0), cc + Vector2.from_angle(a) * (r + long), cc + Vector2.from_angle(a + 0.12) * (r - 1.0)], hot if k < 4 else (trim if i % 2 == 0 else hot))
	if k >= 4:
		for i in 9:
			var a2 = -i * TAU / 9.0 - tm * 0.9
			pf([cc + Vector2.from_angle(a2 - 0.14) * (r + 3.0), cc + Vector2.from_angle(a2) * (r + 13.0), cc + Vector2.from_angle(a2 + 0.14) * (r + 3.0)], RUST)
		glow_disc(cc, r + 14.0, hot, 0.16)
	c.draw_circle(cc, r - 3.0, ink)

func _star_back(shp: Vector2, hdp: Vector2, e: bool, k: int):
	## everything that sits behind the figure: eclipse disc, armillary rings, mantle
	if e:
		_star_eclipse(hdp, k)
		if k >= 3:
			cape(shp + Vector2(-6, -2), 36.0, 18.0, deep, hot, 4.0)
		return
	if k >= 3:
		cape(shp + Vector2(-6, -2), 34.0 + k * 2.0, 17.0, main, trim, 4.0)
	if k >= 2 and lod == 0:
		var rc = shp + Vector2(0, -6)
		var spin = tm * 0.7
		_star_ring(rc, 30.0 + k * 2.0, 9.0, -0.35, 0.0, TAU, Color(trim.r, trim.g, trim.b, 0.85 * ink.a), 2.2)
		if k >= 4:
			_star_ring(rc, 18.0, 34.0, 0.25 + sin(spin) * 0.2, 0.0, TAU, Color(hot.r, hot.g, hot.b, 0.8 * ink.a), 2.0)
			var pa = spin * 2.0
			dot(rc + Vector2(cos(pa) * 31.0, sin(pa) * 9.0).rotated(-0.35), 3.2, hot)
			dot(rc + Vector2(cos(pa + 3.0) * 31.0, sin(pa + 3.0) * 9.0).rotated(-0.35), 2.4, trim)
	elif k >= 2:
		ln(shp + Vector2(-30, -2), shp + Vector2(30, -10), trim, 2.0)

func _star_hat(hdp: Vector2, robe: Color, e: bool, k: int):
	var tipx = -9.0 + sin(tm * 3.0 + ph) * 3.0 - hitf * 4.0
	if not e:
		match k:
			0:
				pl([hdp + Vector2(-11, 1), hdp + Vector2(-10, -7), hdp + Vector2(0, -13), hdp + Vector2(10, -6), hdp + Vector2(7, -3), hdp + Vector2(-2, -5), hdp + Vector2(-6, 1)], robe, 1.8)
			1:
				pl([hdp + Vector2(-11, -3), hdp + Vector2(11, -3), hdp + Vector2(5, -14), hdp + Vector2(tipx, -30), hdp + Vector2(-5, -15)], main, 1.8)
				pl([hdp + Vector2(-15, -2), hdp + Vector2(0, -6), hdp + Vector2(15, -2), hdp + Vector2(0, 0)], main, 1.6)
				ln(hdp + Vector2(-10, -4), hdp + Vector2(10, -4), accent, 2.4)
				star4(hdp + Vector2(1, -14), 3.0, trim)
			2:
				pl([hdp + Vector2(-11, -3), hdp + Vector2(11, -3), hdp + Vector2(5, -16), hdp + Vector2(tipx, -36), hdp + Vector2(-5, -17)], main, 1.8)
				pl([hdp + Vector2(-17, -2), hdp + Vector2(0, -7), hdp + Vector2(17, -2), hdp + Vector2(0, 1)], main, 1.6)
				ln(hdp + Vector2(-10, -4), hdp + Vector2(10, -4), trim, 2.8)
				star4(hdp + Vector2(1, -16), 3.6, trim)
				star4(hdp + Vector2(tipx * 0.45, -28), 2.6, hot)
			3:
				pl([hdp + Vector2(-11, -3), hdp + Vector2(11, -3), hdp + Vector2(5, -17), hdp + Vector2(tipx, -38), hdp + Vector2(-5, -18)], main, 1.8)
				pl([hdp + Vector2(-18, -2), hdp + Vector2(0, -7), hdp + Vector2(18, -2), hdp + Vector2(0, 1)], main, 1.6)
				ln(hdp + Vector2(-10, -4), hdp + Vector2(10, -4), trim, 3.2)
				crown_pts(hdp + Vector2(0, -4), 8.0, 7.0, 3, trim)
				star4(hdp + Vector2(tipx * 0.5, -29), 3.4, hot)
				gem(hdp + Vector2(tipx, -38), 2.6, hot)
			_:
				pl([hdp + Vector2(-11, -3), hdp + Vector2(11, -3), hdp + Vector2(5, -18), hdp + Vector2(tipx, -42), hdp + Vector2(-5, -19)], main, 1.8)
				pl([hdp + Vector2(-19, -2), hdp + Vector2(0, -8), hdp + Vector2(19, -2), hdp + Vector2(0, 1)], main, 1.6)
				crown_pts(hdp + Vector2(0, -4), 9.0, 9.0, 4, trim)
				star4(hdp + Vector2(tipx, -46), 6.0 + sin(tm * 4.0), Color(1, 0.98, 0.8, ink.a), tm)
				for i in 3:
					star4(hdp + Vector2(tipx * (0.3 + i * 0.2), -14.0 - i * 9.0), 2.6, hot, i)
	else:
		var hc = deep
		match k:
			0:
				pf([hdp + Vector2(-11, 3), hdp + Vector2(-9, -8), hdp + Vector2(0, -13), hdp + Vector2(8, -8)], hc)
			1:
				pl([hdp + Vector2(-11, 3), hdp + Vector2(-9, -8), hdp + Vector2(0, -13), hdp + Vector2(8, -8)], hc, 1.6)
				horns(hdp + Vector2(0, -2), 10.0, 9.0)
			2:
				pl([hdp + Vector2(-11, 3), hdp + Vector2(-9, -8), hdp + Vector2(0, -14), hdp + Vector2(8, -8)], mt, 1.6)
				horns(hdp + Vector2(0, -2), 10.0, 13.0)
				pf([hdp + Vector2(-3, -12), hdp + Vector2(3, -12), hdp + Vector2(0, -22)], BONE)
			3:
				pl([hdp + Vector2(-11, 3), hdp + Vector2(-9, -8), hdp + Vector2(0, -14), hdp + Vector2(8, -8)], mt, 1.6)
				horns(hdp + Vector2(0, -2), 10.0, 16.0)
				crown_pts(hdp + Vector2(0, -10), 7.0, 9.0, 3, hot)
			_:
				pl([hdp + Vector2(-11, 3), hdp + Vector2(-9, -8), hdp + Vector2(0, -14), hdp + Vector2(8, -8)], mt, 1.6)
				horns(hdp + Vector2(0, -2), 10.0, 19.0)
				crown_pts(hdp + Vector2(0, -10), 8.0, 12.0, 4, hot)
				flame(hdp + Vector2(0, -22), 12.0, 8.0, trim, 0.7)

func _star_orbit(hdp: Vector2, e: bool, k: int):
	## orbiting stars / embers (converge when charging); Mythic links them with constellation lines
	var n = STAR_ORBIT_N[k]
	var orad = lerpf(STAR_ORBIT_R[k], 10.0, charge)
	var first = Vector2.ZERO
	var prev = Vector2.ZERO
	for i in n:
		var a = tm * 1.8 + i * TAU / n
		var sp = hdp + Vector2(cos(a) * orad, sin(a) * orad * 0.32 - 4.0)
		var behind = sin(a) < 0.0
		if not low_fx or not behind:
			var col = (GOLD if not e else hot) if not behind else trim
			if k >= 2:
				col = (hot if not e else hot) if not behind else trim
			c.draw_colored_polygon(star_pts(sp, (4.4 + k * 0.4) if not behind else 3.2, 1.7, 4, a), col)
		if k >= 4 and lod == 0:
			if i == 0:
				first = sp
			else:
				ln(prev, sp, Color(hot.r, hot.g, hot.b, 0.45 * ink.a), 1.2)
		prev = sp
	if k >= 4 and lod == 0 and n > 2:
		ln(prev, first, Color(hot.r, hot.g, hot.b, 0.45 * ink.a), 1.2)

func _star_staff(top: Vector2, d: Vector2, e: bool, k: int):
	var rot_c = atan2(d.y, d.x)
	var mr = STAR_MOON[k]
	var mc = top + d * 4.0
	var gold = GOLD if not e else RUST
	if k >= 3 and not e:
		gold = trim
	c.draw_arc(mc, mr, rot_c + 0.9, rot_c + TAU - 0.9, 14, ink, 6.4, true)
	c.draw_arc(mc, mr, rot_c + 0.9, rot_c + TAU - 0.9, 14, gold, 3.6, true)
	var core = Color(1, 0.96, 0.75) if not e else EMBER
	if k >= 2:
		core = hot
	if e and k >= 1:
		# claw prongs on the crescent
		for s in [-1.0, 1.0]:
			var tp = mc + Vector2.from_angle(rot_c + s * 0.9) * mr
			pf([tp, tp + Vector2.from_angle(rot_c + s * 0.5) * (6.0 + k * 1.5), tp + Vector2.from_angle(rot_c + s * 1.4) * 4.0], BONE if k < 3 else hot)
	if e and k >= 3:
		flame(mc, 10.0 + k * 2.0 + charge * 5.0, 8.0, hot, 0.6)
	if k >= 2 and not e:
		gem(mc, 3.0 + (k - 2) * 0.8, hot)
	else:
		c.draw_colored_polygon(star_pts(top + d * 5.0, 4.0 + charge * 3.0, 1.6, 4, tm * 2.0), core)
	if k >= 4:
		glow_disc(mc, 14.0 + charge * 6.0, hot, 0.2)
		if not e:
			star4(mc + d * 12.0, 5.0, Color(1, 1, 0.85, ink.a), tm * 1.5)
	# Royal: little planets circle the staff head
	if k == 3 and not e and lod == 0:
		var a = tm * 2.2
		_star_ring(mc, 15.0, 6.0, rot_c + 0.8, 0.0, TAU, Color(trim.r, trim.g, trim.b, 0.6 * ink.a), 1.4)
		dot(mc + Vector2(cos(a) * 15.0, sin(a) * 6.0).rotated(rot_c + 0.8), 2.6, hot)
	if swing > 0.2 and not low_fx:
		glow_disc(top + d * 5.0, 10.0 + swing * 12.0, Color(1.0, 0.95, 0.7), 0.3 * swing)

func kind_star():
	var e = is_enemy()
	var k = clampi(rank, 0, 4)
	var hov = -5.0 + sin(tm * 2.2) * 2.5
	skeleton(28.0, 22.0, 10.5, 7.0, 0.0, 0.0, 0.0)
	var shp = Vector2(lean * 0.6, -50 + hov)
	var hdp = shp + Vector2(1.5 - hitf * 3.0, -12.0)
	var robe = deep if not e else deep
	var sway = sin(tm * 3.0) * 2.0
	_star_back(shp, hdp, e, k)
	arm(shp + Vector2(-2, 1), shp + Vector2(-9, 12), robe)
	# Veteran and up: scroll satchel at the hip
	if k >= 1 and k < 4 and not e:
		pl([shp + Vector2(-16, 6), shp + Vector2(-8, 4), shp + Vector2(-7, 14), shp + Vector2(-16, 15)], Color("9a7650"), 1.4)
		ln(shp + Vector2(-16, 8), shp + Vector2(-8, 7), trim, 1.6)
	# robe: hem shape and star pattern by tier
	var hem = 18.0 + k * 1.5
	if e and k >= 2:
		pl([shp + Vector2(-8, 0), shp + Vector2(8, 0), Vector2(hem + sway, -2 + hov * 0.3), Vector2(hem * 0.5 + sway, 5), Vector2(hem * 0.1, -2), Vector2(-hem * 0.4 + sway, 6), Vector2(-hem + sway, -2 + hov * 0.3)], robe)
		for i in 3:
			pf([Vector2(-hem * 0.9 + i * hem * 0.8 + sway, -2), Vector2(-hem * 0.7 + i * hem * 0.8 + sway, 6 + (i % 2) * 3), Vector2(-hem * 0.5 + i * hem * 0.8 + sway, -2)], hot)
	else:
		pl([shp + Vector2(-8, 0), shp + Vector2(8, 0), Vector2(hem + sway, -2 + hov * 0.3), Vector2(-hem + sway, -2 + hov * 0.3)], robe)
	var nst = 3 + k
	for i in nst:
		c.draw_colored_polygon(star_pts(Vector2(-9 + i * (18.0 / maxf(1.0, nst - 1.0)) + sway * 0.4, -9 - (i % 2) * 14 - 4), 2.6 + k * 0.2, 1.1, 4, 0.0), trim if not e else hot)
	ln(Vector2(-hem + sway, -3 + hov * 0.3), Vector2(hem + sway, -3 + hov * 0.3), accent if not e else hot, (4.0 if k >= 3 else 3.0))
	# pointed collar (grows into a star-collar / spiked pauldrons)
	var cl = [13.0, 14.0, 17.0, 20.0, 23.0][k]
	var collar = robe if k < 2 or e else main
	pf([shp + Vector2(-8, 0), shp + Vector2(-13, -cl), shp + Vector2(-3, -4)], collar)
	pf([shp + Vector2(8, 0), shp + Vector2(11, -cl + 2.0), shp + Vector2(3, -4)], collar)
	if k >= 2 and not e:
		ln(shp + Vector2(-13, -cl), shp + Vector2(-3, -4), trim, 1.6)
		ln(shp + Vector2(11, -cl + 2.0), shp + Vector2(3, -4), trim, 1.6)
	if e and k >= 2:
		pauldron(shp + Vector2(-9, -2), 5.0 + k, mt, hot, (3 if k >= 4 else 2), BONE)
	var saved = hd
	hd = hdp
	face(10.5)
	hd = saved
	_star_hat(hdp, robe, e, k)
	_star_orbit(hdp, e, k)
	# staff + crescent
	var h = shp + Vector2(15, 10)
	var d = Vector2.from_angle(lerp3(-1.52, -2.0, -0.6))
	var top = h + d * STAR_STAFF[k]
	var bot = h - d * 30.0
	var hh = arm(shp + Vector2(2, 1), h, robe)
	ln(bot, top, ink, 5.0)
	ln(bot, top, Color("a8805a") if k < 3 else (mt if not e else mt_d), 2.8)
	_star_staff(top, d, e, k)
	hnd(hh)
	if k >= 4:
		motes(shp + Vector2(0, -20), 36.0, 80.0, 6, hot, 0.5)
	elif k == 3 and e:
		motes(shp + Vector2(0, -20), 28.0, 60.0, 3, hot, 0.5)
	a_head = hdp + Vector2(0, -13)
	a_sh = shp
	a_back = shp + Vector2(-3, 3)

func crowd_star():
	## Crowd hint: hat / flare height, a hem band and orbiting sparks by tier
	var t = _cr_top
	c.draw_rect(Rect2(t.x - 8, t.y + 10, 16, 2.8), trim)
	c.draw_rect(Rect2(t.x - 19, -5, 38, 4), trim)
	if rank >= 1 and not is_enemy():
		c.tri(t + Vector2(-9, -4), t + Vector2(9, -4), t + Vector2(-6.0, -12.0 - rank * 9.0), main)
	elif rank >= 1:
		c.tri(t + Vector2(-9, -4), t + Vector2(9, -4), t + Vector2(0, -10.0 - rank * 8.0), accent)
	for i in rank:
		var a = tm * 1.8 + i * TAU / maxf(1.0, rank)
		c.draw_rect(Rect2(t.x + cos(a) * 24.0 - 2.5, t.y - 4.0 + sin(a) * 8.0 - 2.5, 5.0, 5.0), hot)

