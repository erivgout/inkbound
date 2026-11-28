extends "res://scripts/art_rig.gd"
## Humanoid unit classes (first four): Scribble, Knifewind, Pikeman, Longbow. Each `kind_<name>()` draws one class in
## local figure space (see art_rig.gd) using the pose fields (sw, charge, rec, mv, ph, hitf ...) so every class gets idle /
## walk / anticipation / strike / recovery / flinch for free. Every class has five hand-designed tiers per faction: the
## `match k` arms inside the _<class>_<part>() helpers ARE the tiers (k = rank 0..4). Edit one arm to change one tier.

func belt(w: float):
	ln(hip + Vector2(-w, -3), hip + Vector2(w, -3), accent if rank == 0 else trim, 3.0)

func hnd(p: Vector2):
	hand(p, skin if team == 0 else light)

func _tk() -> int:
	return clampi(rank, 0, 4)

# ---- shared by the four classes below ----------------------------------------------------------------------------
func _leg_plates(k: int, e: bool):
	## Boots / greaves over the legs from tier 2 on (bronze, steel, gold, pearl; scrap iron and thorned knees for Cinder).
	if k < 1:
		return
	ln(kn_b, ft_b, mt_d, 3.4)
	ln(kn_f, ft_f, mt, 3.4)
	if k >= 3 and e:
		pf([kn_f + Vector2(-1, -3), kn_f + Vector2(7, -1), kn_f + Vector2(-1, 3)], BONE)

func _t_cape(at: Vector2, k: int, e: bool, seed_v: float = 1.0):
	## Cloaks: short (elite) -> long crimson (royal) -> layered starlight (mythic). Cinder capes are doubled and ragged.
	if k < 2:
		return
	if not e:
		match k:
			2: cape(at, 20.0, 12.0, deep, trim, seed_v)
			3: cape(at, 30.0, 16.0, accent, trim, seed_v)
			_:
				cape(at + Vector2(0, 2), 30.0, 12.0, deep, hot, seed_v + 2.0)
				cape(at, 38.0, 18.0, main, trim, seed_v)
	else:
		match k:
			2: cape(at, 21.0, 9.0, deep, hot, seed_v)
			3:
				cape(at + Vector2(0, 3), 22.0, 8.0, main, hot, seed_v + 3.0)
				cape(at, 30.0, 12.0, deep, hot, seed_v)
			_:
				cape(at + Vector2(0, 3), 28.0, 9.0, mt_d, hot, seed_v + 3.0)
				cape(at, 38.0, 14.0, deep, hot, seed_v)

func _page(p: Vector2, rot: float, col: Color):
	var a = Vector2.from_angle(rot)
	var b = Vector2(-a.y, a.x)
	c.quad(p - a * 3.2 - b * 4.2, p + a * 3.2 - b * 4.2, p + a * 3.2 + b * 4.2, p - a * 3.2 + b * 4.2, col)
	c.draw_line(p - a * 1.8, p + a * 1.8, accent, 1.0)

# =====================================================================================================================
# SCRIBBLE (blade): scrappy paper-hat swordsman with a pencil sword.
# League: 1 paper hat + pencil sword | 2 bronze kettle cap, buckler, bronze blade | 3 steel helm with nasal and comb, short cape, breastplate |
#         4 crimson-plumed helm, crimson tabard, long cape, broadsword | 5 starlit crown, orbiting pages, glowing ink-blade, layered indigo cape
# Cinder: 1 horned hood + serrated cleaver | 2 pot helm with one horn, scrap plate | 3 horned war helm, thorned pauldron, seamed cleaver |
#         4 bone ribs, horn crown, tattered cape, flame-edged blade | 5 obsidian plate, burning crown, white-hot flame sword
# =====================================================================================================================
func kind_blade():
	var e = is_enemy()
	var k = _tk()
	skeleton(25.0 + k * 0.5, 19.0 + k * 0.8, 11.5, 11.0)
	var r = 11.5
	_t_cape(sh + Vector2(-3, 1), k, e, 1.0)
	var bh = arm(sh + Vector2(-2, 1), sh + Vector2(-9 - sin(ph) * 5.0 * mv, 12.0), main)
	if k == 1 and not e:
		dot(bh + Vector2(2, -1), 7.5, mt)
		gem(bh + Vector2(2, -1), 2.6, accent)
	legs()
	_leg_plates(k, e)
	torso(8.0 + k * 0.5, 9.5 + k * 0.4, main)
	_blade_body(e, k)
	belt(9.5)
	face(r)
	_blade_head(e, k, r)
	var ang = lerp3(-1.1, -2.45, 0.7)
	var h = arm(sh + Vector2(2, 1), sh + Vector2(lerp3(13.0, -3.0, 21.0), lerp3(6.0, -15.0, 8.0)), main)
	var blen = [35.0, 38.0, 41.0, 45.0, 50.0][k]
	slash_trail(sh + Vector2(4, 0), blen + 5.0, ang, 1.6, light if not e else hot)
	_blade_sword(h, ang, blen, e, k)
	hnd(h)
	if k >= 4:
		_blade_mythic(e, r)

func _blade_body(e: bool, k: int):
	if not e:
		match k:
			1:
				ln(sh + Vector2(-6, 0), hip + Vector2(6, 2), accent, 2.8)
				c.draw_circle(sh + Vector2(-2, 4), 1.3, trim)
			2:
				pl([sh + Vector2(-7, 1), sh + Vector2(7, 1), hip + Vector2(7, -4), hip + Vector2(-7, -4)], mt)
				ln(sh + Vector2(0, 2), hip + Vector2(0, -3), mt_d, 1.4)
				pauldron(sh + Vector2(3, 0), 5.0, mt, trim)
			3:
				pl([sh + Vector2(-6, 1), sh + Vector2(6, 1), hip + Vector2(7, 11), hip + Vector2(0, 14), hip + Vector2(-7, 11)], accent)
				ln(hip + Vector2(-7, 11), hip + Vector2(0, 14), trim, 2.0)
				ln(hip + Vector2(0, 14), hip + Vector2(7, 11), trim, 2.0)
				pl([sh + Vector2(-7, 1), sh + Vector2(7, 1), sh + Vector2(6, 11), sh + Vector2(-6, 11)], mt)
				pauldron(sh + Vector2(3, 0), 6.0, mt, trim)
				pauldron(sh + Vector2(-4, 1), 5.0, mt, trim)
			4:
				pl([sh + Vector2(-6, 1), sh + Vector2(6, 1), hip + Vector2(7, 12), hip + Vector2(0, 15), hip + Vector2(-7, 12)], main)
				ln(hip + Vector2(-7, 12), hip + Vector2(0, 15), trim, 2.0)
				ln(hip + Vector2(0, 15), hip + Vector2(7, 12), trim, 2.0)
				pl([sh + Vector2(-7, 1), sh + Vector2(7, 1), sh + Vector2(6, 11), sh + Vector2(-6, 11)], mt)
				star4((sh + hip) * 0.5 + Vector2(0, 5), 4.4, trim)
				pauldron(sh + Vector2(3, 0), 7.0, mt, trim)
				gem(sh + Vector2(3, 0), 2.6, hot)
				pauldron(sh + Vector2(-5, 1), 5.5, mt, trim)
	else:
		match k:
			1:
				pl([sh + Vector2(-5, 1), sh + Vector2(6, 1), hip + Vector2(5, -5), hip + Vector2(-6, -5)], mt)
				c.draw_circle(sh + Vector2(-2, 3), 1.2, ink)
				c.draw_circle(hip + Vector2(2, -6), 1.2, ink)
			2:
				pl([sh + Vector2(-6, 1), sh + Vector2(7, 1), hip + Vector2(6, -3), hip + Vector2(-7, -3)], mt)
				ember_seam(sh + Vector2(-5, 3), hip + Vector2(5, -4), 2.2, hot)
				pauldron(sh + Vector2(3, 0), 5.5, mt_d, hot, 2)
			3:
				for i in 3:
					ln(sh + Vector2(-6, 3 + i * 5), sh + Vector2(6, 2 + i * 5), BONE, 2.2)
				ember_seam(sh + Vector2(0, 2), hip + Vector2(0, 0), 2.4, hot)
				pauldron(sh + Vector2(3, 0), 6.0, mt, hot, 3)
				pauldron(sh + Vector2(-4, 1), 5.0, mt, hot, 2)
			4:
				pl([sh + Vector2(-7, 1), sh + Vector2(8, 1), hip + Vector2(7, -2), hip + Vector2(-8, -2)], mt)
				ember_seam(sh + Vector2(-6, 3), hip + Vector2(2, -3), 2.4, hot)
				ember_seam(sh + Vector2(5, 2), hip + Vector2(-1, -1), 2.0, hot)
				pauldron(sh + Vector2(3, 0), 7.0, mt, hot, 4)
				pauldron(sh + Vector2(-5, 1), 5.5, mt, hot, 3)
				flame(sh + Vector2(3, -5), 11.0, 8.0, hot, 1.0)

func _blade_head(e: bool, k: int, r: float):
	if not e:
		match k:
			0:
				pl([hd + Vector2(-r * 1.15, -r * 0.2), hd + Vector2(-r * 0.6, -r * 1.5), hd + Vector2(0, -r * 1.0), hd + Vector2(r * 0.65, -r * 1.45), hd + Vector2(r * 1.2, -r * 0.2)], light)
				ln(hd + Vector2(-r * 1.1, -r * 0.22), hd + Vector2(r * 1.15, -r * 0.22), accent, 3.0)
			1:
				pl([hd + Vector2(-r * 1.12, -r * 0.15), hd + Vector2(-r * 1.0, -r * 0.85), hd + Vector2(-r * 0.35, -r * 1.25), hd + Vector2(r * 0.5, -r * 1.2), hd + Vector2(r * 1.05, -r * 0.8), hd + Vector2(r * 1.15, -r * 0.15)], mt)
				ln(hd + Vector2(-r * 1.15, -r * 0.2), hd + Vector2(r * 1.2, -r * 0.2), trim, 3.0)
				dot(hd + Vector2(-r * 0.1, -r * 1.3), 1.8, trim)
			2:
				pl([hd + Vector2(-r * 1.12, -r * 0.15), hd + Vector2(-r * 1.0, -r * 0.95), hd + Vector2(-r * 0.35, -r * 1.35), hd + Vector2(r * 0.5, -r * 1.3), hd + Vector2(r * 1.05, -r * 0.85), hd + Vector2(r * 1.15, -r * 0.15)], mt)
				pl([hd + Vector2(-r * 0.7, -r * 1.2), hd + Vector2(-r * 0.2, -r * 1.85), hd + Vector2(r * 0.6, -r * 1.25)], accent)
				ln(hd + Vector2(r * 0.6, -r * 0.25), hd + Vector2(r * 0.62, r * 0.5), mt_d, 2.4)
				ln(hd + Vector2(-r * 1.15, -r * 0.2), hd + Vector2(r * 1.2, -r * 0.2), trim, 2.6)
			3:
				pl([hd + Vector2(-r * 1.12, -r * 0.15), hd + Vector2(-r * 1.0, -r * 0.95), hd + Vector2(-r * 0.35, -r * 1.35), hd + Vector2(r * 0.5, -r * 1.3), hd + Vector2(r * 1.05, -r * 0.85), hd + Vector2(r * 1.15, -r * 0.15)], mt)
				pl([hd + Vector2(r * 0.3, r * 0.1), hd + Vector2(r * 1.0, r * 0.2), hd + Vector2(r * 0.7, r * 0.95), hd + Vector2(r * 0.1, r * 0.8)], mt)
				ln(hd + Vector2(-r * 1.15, -r * 0.2), hd + Vector2(r * 1.2, -r * 0.2), trim, 3.0)
				plume(hd + Vector2(-r * 0.1, -r * 1.3), 24.0, accent, 5.0, 1.0)
			4:
				pl([hd + Vector2(-r * 1.12, -r * 0.15), hd + Vector2(-r * 1.0, -r * 0.95), hd + Vector2(-r * 0.35, -r * 1.3), hd + Vector2(r * 0.5, -r * 1.25), hd + Vector2(r * 1.05, -r * 0.85), hd + Vector2(r * 1.15, -r * 0.15)], mt)
				pl([hd + Vector2(r * 0.3, r * 0.1), hd + Vector2(r * 1.0, r * 0.2), hd + Vector2(r * 0.7, r * 0.95), hd + Vector2(r * 0.1, r * 0.8)], mt)
				crown_pts(hd + Vector2(-r * 0.1, -r * 1.05), r * 0.95, 9.0, 5, trim)
				plume(hd + Vector2(-r * 0.5, -r * 1.2), 22.0, trim, 4.2, 2.0)
				gem(hd + Vector2(-r * 0.1, -r * 1.1), 2.4, hot)
	else:
		match k:
			0:
				pl([hd + Vector2(-r, -r * 0.2), hd + Vector2(-r * 0.6, -r * 1.15), hd + Vector2(r * 0.8, -r), hd + Vector2(r * 1.0, -r * 0.2)], PLUM_D)
				horns(hd, r, 10.0)
				ln(hd + Vector2(r * 0.1, -r * 0.2), hd + Vector2(r * 0.8, -r * 0.08), hot, 2.6)
			1:
				pl([hd + Vector2(-r * 1.1, -r * 0.15), hd + Vector2(-r * 0.9, -r * 1.05), hd + Vector2(r * 0.7, -r * 1.1), hd + Vector2(r * 1.1, -r * 0.15)], mt)
				pf([hd + Vector2(-r * 0.7, -r * 1.0), hd + Vector2(-r * 1.9, -r * 2.0), hd + Vector2(-r * 0.2, -r * 1.1)], BONE)
				ln(hd + Vector2(r * 0.1, -r * 0.2), hd + Vector2(r * 0.9, -r * 0.08), hot, 2.8)
			2:
				pl([hd + Vector2(-r * 1.1, -r * 0.1), hd + Vector2(-r * 0.9, -r * 1.1), hd + Vector2(r * 0.7, -r * 1.15), hd + Vector2(r * 1.15, -r * 0.1)], mt_d)
				horns(hd, r, 15.0)
				ember_seam(hd + Vector2(-r * 0.7, -r * 0.9), hd + Vector2(r * 0.5, -r * 1.0), 1.8, hot)
				ln(hd + Vector2(r * 0.1, -r * 0.2), hd + Vector2(r * 0.95, -r * 0.08), hot, 3.0)
			3:
				pl([hd + Vector2(-r * 1.1, -r * 0.1), hd + Vector2(-r * 0.9, -r * 1.1), hd + Vector2(r * 0.7, -r * 1.15), hd + Vector2(r * 1.15, -r * 0.1)], deep)
				crown_pts(hd + Vector2(-r * 0.1, -r * 1.0), r * 0.95, 10.0, 5, mt)
				horns(hd, r, 17.0)
				ribbon(hd + Vector2(-r, -2), 20.0, 5, 3.0, 4.0, hot, 2.0)
				ln(hd + Vector2(r * 0.1, -r * 0.2), hd + Vector2(r * 0.95, -r * 0.08), hot, 3.2)
			4:
				pl([hd + Vector2(-r * 1.1, -r * 0.1), hd + Vector2(-r * 0.9, -r * 1.1), hd + Vector2(r * 0.7, -r * 1.15), hd + Vector2(r * 1.15, -r * 0.1)], mt)
				horns(hd, r, 19.0)
				for i in 3:
					flame(hd + Vector2(-r * 0.6 + i * r * 0.6, -r * 1.1), 12.0 + (i % 2) * 7.0, 8.0, hot if i == 1 else E_TRIM[3], float(i))
				ln(hd + Vector2(r * 0.1, -r * 0.2), hd + Vector2(r * 0.95, -r * 0.08), Color(1.0, 0.96, 0.8), 3.4)

func _blade_sword(h: Vector2, ang: float, blen: float, e: bool, k: int):
	var d = Vector2.from_angle(ang)
	if not e:
		var bc = [light, Color("d2b27a"), Color("d8e2e6"), Color("f2f6f6"), Color("fff6d0")][k]
		var gd = [GOLD, mt, mt, GOLD, hot][k]
		sword(h, ang, blen, [2.7, 2.9, 3.1, 3.5, 3.9][k], bc, false, gd)
		if k <= 1:
			ln(h + d * (blen - 5.0), h + d * blen, ink, 2.0)
		if k >= 2:
			ln(h + d * 8.0, h + d * (blen - 6.0), Color(0.55, 0.6, 0.62, ink.a), 1.2)
		if k >= 3:
			gem(h - d * 2.0, 2.4, accent)
		if k == 4:
			motes(h + d * blen * 0.8, 10.0, 28.0, 3, hot)
	else:
		var bc = [STEEL, Color("9a7f74"), STEEL, Color("6a4f5c"), Color("ffc25c")][k]
		sword(h, ang, blen, [2.7, 3.0, 3.3, 3.9, 4.4][k], bc, true)
		if k >= 2:
			ember_seam(h + d * 8.0, h + d * (blen - 4.0), 1.8, hot)
		if k >= 3:
			flame(h + d * blen * 0.95, 9.0 + (k - 3) * 4.0, 7.0, hot, 0.5)
		if k >= 4:
			flame(h + d * blen * 0.65, 11.0, 7.0, E_TRIM[3], 1.5)
			flame(h + d * blen * 0.35, 9.0, 6.0, hot, 2.5)

func _blade_mythic(e: bool, r: float):
	if not e:
		for i in 3:
			var a = tm * 1.6 + i * TAU / 3.0
			_page(hd + Vector2(cos(a) * 22.0, -14.0 + sin(a) * 7.0), a * 0.7, light)
		motes(sh + Vector2(0, 10), 20.0, 56.0, 4, hot)
	else:
		motes(hip, 18.0, 64.0, 5, hot, 0.9)

# =====================================================================================================================
# KNIFEWIND (dagger): crouched, masked skirmisher with a long streaming scarf and twin daggers.
# League: 1 hood, scarf, twin daggers | 2 headband tails, bandolier of throwing knives, curved blades | 3 steel half-mask, pauldron, longer scarf |
#         4 crimson mask, gold bandolier, shadow cloak, twin scarves | 5 starlit cowl, glowing eyes, orbiting spirit knives, long star scarf
# Cinder: 1 horned hood, serrated knives | 2 bone mask, hanging chain hook, hooked sickles | 3 skull mask with fangs, flame scarf, thorn pauldrons |
#         4 horn crown, tattered cape, flame-fanged sickles | 5 head wreathed in fire, burning knives orbiting, trailing fire scarf
# =====================================================================================================================
func kind_dagger():
	var e = is_enemy()
	var k = _tk()
	skeleton(26.0, 19.0 + k * 0.4, 10.5, 13.0, 3.0, 4.0)
	var r = 10.5
	_dagger_scarf(e, k)
	_t_cape(sh + Vector2(-3, 1), k if k >= 3 else 0, e, 2.0)
	if k >= 4:
		_dagger_orbit(e)
	var bh = arm(sh + Vector2(-2, 1), sh + Vector2(lerp3(-6.0, -13.0, 17.0), lerp3(13.0, 3.0, 13.0)), main)
	_dagger_blade(bh, lerp3(0.25, -2.3, 0.45), e, k)
	hnd(bh)
	legs(5.0)
	_leg_plates(k, e)
	torso(6.5 + k * 0.3, 7.5 + k * 0.3, main)
	_dagger_body(e, k)
	belt(7.5)
	face(r)
	_dagger_hood(e, k, r)
	var ang = lerp3(-0.3, -2.2, 0.2)
	var h = arm(sh + Vector2(2, 1), sh + Vector2(lerp3(13.0, -2.0, 25.0), lerp3(8.0, 0.0, 6.0)), main)
	slash_trail(sh + Vector2(4, 0), [26.0, 29.0, 33.0, 36.0, 40.0][k], ang, 1.7, light if not e else hot)
	_dagger_blade(h, ang, e, k)
	hnd(h)

func _dagger_scarf(e: bool, k: int):
	var sl = [32.0, 36.0, 40.0, 44.0, 46.0][k]
	var sw_ = [4.0, 4.5, 4.8, 5.0, 5.2][k]
	ribbon(hd + Vector2(-5, 7), sl, 7, 4.0, sw_, accent, 1.0)
	if e:
		if k >= 2:
			ribbon(hd + Vector2(-5, 8), sl * 0.65, 6, 4.0, sw_ * 0.5, hot, 2.4)
	else:
		if k >= 3:
			ribbon(hd + Vector2(-5, 8), sl * 0.62, 6, 4.0, sw_ * 0.5, trim, 2.4)

func _dagger_blade(h: Vector2, ang: float, e: bool, k: int):
	var d = Vector2.from_angle(ang)
	var n = Vector2(-d.y, d.x)
	var dl = [17.0, 20.0, 24.0, 27.0, 30.0][k]
	if not e:
		var bc = [light, Color("d2b27a"), Color("d8e2e6"), Color("f2f6f6"), Color("fff6d0")][k]
		sword(h, ang, dl, [2.2, 2.3, 2.5, 2.7, 3.0][k], bc, false, [GOLD, mt, mt, GOLD, hot][k])
		if k >= 2:
			var tp = h + d * dl
			pf([tp, tp + d * 4.0 + n * 4.5, tp - d * 2.0 + n * 1.5], bc)
		if k >= 3:
			gem(h - d * 2.0, 2.2, accent)
	else:
		var bc = [STEEL, Color("9a7f74"), STEEL, Color("6a4f5c"), Color("ffc25c")][k]
		sword(h, ang, dl, [2.2, 2.4, 2.6, 2.9, 3.2][k], bc, true)
		if k >= 1:
			var tp = h + d * dl
			pf([tp, tp + d * 5.0 + n * 5.5, tp - d * 3.0 + n * 1.5], bc)
		if k >= 2:
			ember_seam(h + d * 6.0, h + d * (dl - 3.0), 1.6, hot)
		if k >= 4:
			flame(h + d * dl, 9.0, 6.0, hot, 1.0)

func _dagger_orbit(e: bool):
	var c0 = sh + Vector2(-4, -4)
	var rad = 22.0 - charge * 6.0
	for i in 3:
		var a = tm * 2.2 + i * TAU / 3.0
		var p = c0 + Vector2(cos(a) * rad, sin(a) * rad * 0.42)
		var dd = Vector2(-sin(a) * rad, cos(a) * rad * 0.42).normalized()
		var nn = Vector2(-dd.y, dd.x)
		if not e:
			var col = Color(hot.r, hot.g, hot.b, 0.85 * ink.a)
			pf([p + dd * 8.0, p - dd * 5.0 + nn * 2.0, p - dd * 5.0 - nn * 2.0], col)
		else:
			flame(p, 9.0, 6.0, hot if i != 1 else E_TRIM[3], float(i))

func _dagger_body(e: bool, k: int):
	var a = sh + Vector2(-5, 1)
	var b = hip + Vector2(6, 2)
	if not e:
		if k >= 1 and k <= 3:
			ln(a, b, accent if k < 3 else trim, 2.8)
			for i in k + 1:
				var p = a.lerp(b, (i + 0.5) / (k + 1.0))
				pf([p + Vector2(-1.5, 0), p + Vector2(1.5, 0), p + Vector2(0.5, -6.5)], mt)
		if k >= 2:
			pauldron(sh + Vector2(3, 0), 4.5, mt, trim)
		if k >= 3:
			pauldron(sh + Vector2(-4, 1), 4.0, mt, trim)
		if k == 4:
			ln(a, b, trim, 2.4)
			star4((sh + hip) * 0.5 + Vector2(1, 0), 4.0, hot)
			pauldron(sh + Vector2(3, 0), 5.0, mt, trim)
	else:
		if k >= 1:
			var q = hip + Vector2(-4, -2)
			ln(q, q + Vector2(-5, 7 + sin(tm * 3.0 + ph) * 1.5), mt, 2.0)
			ln(q + Vector2(-5, 7), q + Vector2(-9 - mv * 3.0, 14), mt, 2.0)
			pf([q + Vector2(-9 - mv * 3.0, 14), q + Vector2(-13 - mv * 3.0, 13), q + Vector2(-9 - mv * 3.0, 18)], BONE)
		if k >= 2:
			pauldron(sh + Vector2(3, 0), 4.5, mt_d, hot, 2)
			ember_seam(sh + Vector2(-5, 3), hip + Vector2(5, 0), 1.8, hot)
		if k >= 3:
			pauldron(sh + Vector2(-4, 1), 4.0, mt_d, hot, 2)
		if k >= 4:
			flame(sh + Vector2(3, -4), 10.0, 7.0, hot, 2.0)

func _dagger_hood(e: bool, k: int, r: float):
	pf([hd + Vector2(-r - 2, r * 0.4), hd + Vector2(-r - 3, -r * 0.5), hd + Vector2(-r * 0.3, -r - 3.5), hd + Vector2(r * 0.9, -r * 0.65), hd + Vector2(r * 0.2, -r * 0.4), hd + Vector2(-r * 0.4, -r * 0.1)], main)
	var mask = [main, main, mt, accent, main][k] if not e else [main, BONE, BONE, BONE, mt][k]
	var mpts = [hd + Vector2(-r * 0.2, r * 0.05), hd + Vector2(r * 1.0, r * 0.1), hd + Vector2(r * 0.8, r * 0.85), hd + Vector2(-r * 0.4, r * 0.95)]
	if mask == main:
		pf(mpts, mask)
	else:
		pl(mpts, mask, 1.6)
	if not e:
		var eye = [CREAM, CREAM, ICE, Color("fff0d0"), hot][k]
		ln(hd + Vector2(r * 0.15, -r * 0.2), hd + Vector2(r * 0.85, -r * 0.12), eye, 2.4 + (0.6 if k == 4 else 0.0))
		match k:
			1: ribbon(hd + Vector2(-r * 0.9, -r * 0.3), 14.0, 4, 3.0, 3.0, accent, 2.0)
			2: ribbon(hd + Vector2(-r * 0.9, -r * 0.3), 20.0, 5, 3.0, 3.2, accent, 2.0)
			3:
				pf([hd + Vector2(-r * 0.5, -r - 2.0), hd + Vector2(-r * 2.0, -r * 1.5), hd + Vector2(-r * 1.2, -r * 0.4)], main)
				ln(hd + Vector2(-r * 0.4, -r * 0.65), hd + Vector2(r * 0.8, -r * 0.65), trim, 2.2)
				ribbon(hd + Vector2(-r * 0.9, -r * 0.3), 24.0, 5, 3.0, 3.4, trim, 2.0)
			4:
				pf([hd + Vector2(-r * 0.5, -r - 2.0), hd + Vector2(-r * 2.2, -r * 1.7), hd + Vector2(-r * 1.2, -r * 0.4)], main)
				ln(hd + Vector2(-r * 0.4, -r * 0.65), hd + Vector2(r * 0.8, -r * 0.65), trim, 2.4)
				star4(hd + Vector2(r * 0.15, -r * 0.8), 3.0, trim)
				glow_disc(hd + Vector2(r * 0.5, -r * 0.15), 8.0, hot, 0.35)
				ribbon(hd + Vector2(-r * 0.9, -r * 0.3), 28.0, 6, 3.0, 3.6, trim, 2.0)
	else:
		ln(hd + Vector2(r * 0.15, -r * 0.2), hd + Vector2(r * 0.85, -r * 0.12), hot if k < 4 else Color(1.0, 0.96, 0.8), 2.4)
		match k:
			0: horns(hd + Vector2(-2, 0), r, 8.0)
			1: horns(hd + Vector2(-2, 0), r, 10.0)
			2:
				horns(hd + Vector2(-2, 0), r, 12.0)
				for i in 3:
					pf([hd + Vector2(r * 0.1 + i * 3.4, r * 0.8), hd + Vector2(r * 0.1 + i * 3.4 + 3.0, r * 0.8), hd + Vector2(r * 0.1 + i * 3.4 + 1.5, r * 1.3)], ink)
			3:
				horns(hd + Vector2(-2, 0), r, 15.0)
				crown_pts(hd + Vector2(-1, -r * 0.95), r * 0.8, 8.0, 4, mt_d)
				for i in 3:
					pf([hd + Vector2(r * 0.1 + i * 3.4, r * 0.8), hd + Vector2(r * 0.1 + i * 3.4 + 3.0, r * 0.8), hd + Vector2(r * 0.1 + i * 3.4 + 1.5, r * 1.3)], ink)
			4:
				for i in 3:
					flame(hd + Vector2(-r * 0.5 + i * r * 0.55, -r * 0.8), 14.0 + (i % 2) * 6.0, 8.0, hot if i == 1 else E_TRIM[3], float(i))
				horns(hd + Vector2(-2, 0), r, 16.0)

# =====================================================================================================================
# PIKEMAN (spear): tall brimmed helm, very long pike with pennant. The spear head is what climbs the tiers.
# League: 1 brimmed helm, leaf pike | 2 bronze kettle helm, buckler, tassel and langets | 3 steel morion, winged partisan, short cape |
#         4 crimson plume, halberd, long crimson cape and tabard, swallow-tail banner | 5 winged crown helm, glowing spear of light, ghost pikes fan behind
# Cinder: 1 horned helm, barbed pike | 2 iron helm, skull trophy on the pike | 3 war helm, trident head, rib armour |
#         4 crown crest, jagged glaive, thorn pauldrons, tattered banner | 5 burning helm, flame-wreathed pike, ghost flame lances
# =====================================================================================================================
func kind_spear():
	var e = is_enemy()
	var k = _tk()
	skeleton(31.0 + k * 0.3, 24.0 + k * 0.6, 10.5, 12.0, 0.0, 1.0)
	var r = 10.5
	_t_cape(sh + Vector2(-3, 1), k, e, 3.0)
	if k == 1 and not e:
		dot(sh + Vector2(-10, 6), 8.5, mt)
		gem(sh + Vector2(-10, 6), 2.6, accent)
	var a0 = lerp3(-0.3, -0.14, -0.03)
	if k >= 4:
		_spear_ghosts(a0, e)
	var d = Vector2.from_angle(a0)
	var n = Vector2(-d.y, d.x)
	var g = sh + Vector2(9, 11) + d * lerp3(0.0, -11.0, 15.0)
	var tail = g - d * 32.0
	var tip = g + d * [50.0, 54.0, 58.0, 62.0, 66.0][k]
	var tbase = tip - d * [12.0, 13.0, 14.0, 18.0, 16.0][k]
	arm(sh + Vector2(-2, 1), tail + d * 12.0, main)
	legs()
	_leg_plates(k, e)
	torso(8.0 + k * 0.5, 9.5 + k * 0.4, main)
	belt(9.5)
	_spear_body(e, k)
	_spear_shaft(tail, tbase, d, e, k)
	_spear_head(tbase, tip, d, n, e, k)
	face(r)
	_spear_helm(e, k, r)
	var h = arm(sh + Vector2(2, 1), g + d * 13.0, main)
	hnd(h)

func _spear_body(e: bool, k: int):
	if not e:
		match k:
			0: ln(sh + Vector2(0, 2), hip + Vector2(0, 2), trim, 3.0)
			1:
				pl([sh + Vector2(-6, 1), sh + Vector2(7, 1), hip + Vector2(6, -4), hip + Vector2(-6, -4)], mt)
				ln(sh + Vector2(0, 2), hip + Vector2(0, 2), trim, 2.4)
			2:
				pl([sh + Vector2(-7, 1), sh + Vector2(8, 1), hip + Vector2(7, -3), hip + Vector2(-7, -3)], mt)
				ln(sh + Vector2(0, 2), hip + Vector2(0, 8), trim, 3.0)
				pauldron(sh + Vector2(3, 0), 5.0, mt, trim)
			3:
				pl([sh + Vector2(-6, 1), sh + Vector2(6, 1), hip + Vector2(7, 12), hip + Vector2(0, 15), hip + Vector2(-7, 12)], accent)
				ln(hip + Vector2(-7, 12), hip + Vector2(0, 15), trim, 2.0)
				ln(hip + Vector2(0, 15), hip + Vector2(7, 12), trim, 2.0)
				pl([sh + Vector2(-7, 1), sh + Vector2(8, 1), sh + Vector2(6, 11), sh + Vector2(-6, 11)], mt)
				pauldron(sh + Vector2(3, 0), 6.0, mt, trim)
				pauldron(sh + Vector2(-4, 1), 5.0, mt, trim)
			4:
				pl([sh + Vector2(-6, 1), sh + Vector2(6, 1), hip + Vector2(7, 13), hip + Vector2(0, 16), hip + Vector2(-7, 13)], main)
				ln(hip + Vector2(-7, 13), hip + Vector2(0, 16), trim, 2.0)
				ln(hip + Vector2(0, 16), hip + Vector2(7, 13), trim, 2.0)
				pl([sh + Vector2(-7, 1), sh + Vector2(8, 1), sh + Vector2(6, 11), sh + Vector2(-6, 11)], mt)
				star4((sh + hip) * 0.5 + Vector2(0, 6), 4.4, trim)
				pauldron(sh + Vector2(3, 0), 7.0, mt, trim)
				gem(sh + Vector2(3, 0), 2.6, hot)
				pauldron(sh + Vector2(-5, 1), 5.5, mt, trim)
	else:
		match k:
			0: ln(sh + Vector2(0, 2), hip + Vector2(0, 2), trim, 3.0)
			1:
				pl([sh + Vector2(-5, 1), sh + Vector2(6, 1), hip + Vector2(5, -5), hip + Vector2(-6, -5)], mt)
				c.draw_circle(sh + Vector2(-2, 3), 1.2, ink)
				pauldron(sh + Vector2(3, 0), 4.5, mt, hot, 1)
			2:
				for i in 3:
					ln(sh + Vector2(-6, 3 + i * 5), sh + Vector2(6, 2 + i * 5), BONE, 2.2)
				ember_seam(sh + Vector2(0, 2), hip + Vector2(0, 0), 2.2, hot)
				pauldron(sh + Vector2(3, 0), 5.5, mt, hot, 2)
			3:
				pl([sh + Vector2(-6, 1), sh + Vector2(7, 1), hip + Vector2(6, -3), hip + Vector2(-7, -3)], mt)
				ember_seam(sh + Vector2(-5, 3), hip + Vector2(5, -4), 2.2, hot)
				pauldron(sh + Vector2(3, 0), 6.5, mt_d, hot, 3)
				pauldron(sh + Vector2(-4, 1), 5.0, mt_d, hot, 2)
			4:
				pl([sh + Vector2(-7, 1), sh + Vector2(8, 1), hip + Vector2(7, -2), hip + Vector2(-8, -2)], mt)
				ember_seam(sh + Vector2(-6, 3), hip + Vector2(2, -3), 2.4, hot)
				ember_seam(sh + Vector2(5, 2), hip + Vector2(-1, -1), 2.0, hot)
				pauldron(sh + Vector2(3, 0), 7.0, mt, hot, 4)
				pauldron(sh + Vector2(-5, 1), 5.5, mt, hot, 3)
				flame(sh + Vector2(3, -5), 11.0, 8.0, hot, 1.0)

func _spear_shaft(tail: Vector2, tbase: Vector2, d: Vector2, e: bool, k: int):
	ln(tail, tbase, ink, 5.2)
	var wood = Color("a8805a") if k < 4 or e else trim
	ln(tail, tbase, wood, 3.0)
	if k >= 2:
		for i in 3:
			var p = tail.lerp(tbase, 0.25 + i * 0.22)
			ln(p - d * 1.5, p + d * 1.5, trim if not e else hot, 3.4)

func _spear_head(tbase: Vector2, tip: Vector2, d: Vector2, n: Vector2, e: bool, k: int):
	var fl = sin(tm * 7.0) * 2.5
	var p0 = tbase - d * 3.0
	var pl_ = [14.0, 17.0, 20.0, 26.0, 30.0][k]
	if not e:
		match k:
			0:
				pl([tbase + n * 3.5, tip, tbase - n * 3.5, tbase - d * 5.0], STEEL, 1.6)
			1:
				pl([tbase + n * 4.6, tip + d * 2.0, tbase - n * 4.6, tbase - d * 5.0], STEEL, 1.6)
				ln(tbase - d * 7.0, tbase - d * 1.0, mt, 4.2)
				pf([p0, p0 + Vector2(-3, 10), p0 + Vector2(2, 9)], accent)
			2:
				pl([tbase + n * 3.5, tip, tbase - n * 3.5, tbase - d * 5.0], STEEL, 1.6)
				pl([tbase - d * 1.0 + n * 3.0, tbase + d * 5.0 + n * 10.0, tbase + d * 10.0 + n * 3.0], mt, 1.6)
				pl([tbase - d * 1.0 - n * 3.0, tbase + d * 5.0 - n * 10.0, tbase + d * 10.0 - n * 3.0], mt, 1.6)
				ln(tbase - d * 7.0, tbase - d * 1.0, mt, 4.2)
				pf([p0, p0 + Vector2(-3, 11), p0 + Vector2(2, 10)], accent)
			3:
				pl([tbase + n * 2.8, tip + d * 3.0, tbase - n * 2.8, tbase - d * 5.0], mt, 1.6)
				var A = tbase + d * 7.0 + n * 2.0
				var B = tbase + d * 11.0 + n * 14.0
				var C = tbase - d * 4.0 + n * 13.0
				var D = tbase - d * 3.0 + n * 2.0
				pl([A, B, C, D], STEEL, 1.6)
				ln(B, C, trim, 2.2)
				pl([tbase + d * 1.0 - n * 2.0, tbase - d * 4.0 - n * 10.0, tbase - d * 3.0 - n * 2.0], mt, 1.6)
				ln(tbase - d * 7.0, tbase - d * 1.0, mt, 4.2)
				pf([p0, p0 + Vector2(-3, 12), p0 + Vector2(2, 11)], accent)
			4:
				pl([tbase + n * 5.0, tip + d * 4.0, tbase - n * 5.0, tbase - d * 5.0], light, 1.6)
				pl([tbase - d * 2.0 + n * 3.0, tbase + d * 4.0 + n * 13.0, tbase + d * 13.0 + n * 4.0], trim, 1.6)
				pl([tbase - d * 2.0 - n * 3.0, tbase + d * 4.0 - n * 13.0, tbase + d * 13.0 - n * 4.0], trim, 1.6)
				gem(tbase - d * 3.0, 2.6, hot)
				motes(tip, 8.0, 24.0, 3, hot)
		if k >= 3:
			pl([p0, p0 - Vector2(pl_, -2.0 + fl), p0 - Vector2(pl_ * 0.72, -3.0 + fl * 0.5), p0 - Vector2(pl_, -8.0 + fl), p0 + Vector2(-3, 8.0)], accent if k == 3 else hot, 1.4)
		else:
			pf([p0, p0 - Vector2(pl_, -2.0 + fl), p0 + Vector2(-3, 8.0)], accent)
	else:
		var rim = [STEEL_D, STEEL_D, mt_d, mt_d, Color("ffe9b8")][k]
		var sk = 1.0 + k * 0.12
		pl([tbase + n * 3.0 * sk, tbase + d * 5.0 + n * 6.0 * sk, tbase + d * 7.0 + n * 2.0 * sk, tip + d * 3.0, tbase + d * 7.0 - n * 2.0 * sk, tbase + d * 5.0 - n * 6.0 * sk, tbase - n * 3.0 * sk], rim, 1.6)
		match k:
			1:
				var sp = tbase - d * 8.0 + Vector2(sin(tm * 4.0) * 1.5, 7.0)
				ln(tbase - d * 8.0, sp, ink, 1.4)
				dot(sp + Vector2(0, 3), 3.6, BONE)
				c.draw_circle(sp + Vector2(-1.2, 2.5), 0.9, ink)
				c.draw_circle(sp + Vector2(1.4, 2.5), 0.9, ink)
			2:
				pl([tbase + n * 2.0, tbase + d * 12.0 + n * 9.0, tbase + d * 4.0 + n * 8.0], mt_d, 1.6)
				pl([tbase - n * 2.0, tbase + d * 12.0 - n * 9.0, tbase + d * 4.0 - n * 8.0], mt_d, 1.6)
				ember_seam(tbase, tip, 1.6, hot)
			3:
				pl([tbase - d * 4.0 + n * 3.0, tbase + d * 2.0 + n * 13.0, tbase + d * 8.0 + n * 7.0, tbase + d * 14.0 + n * 12.0, tbase + d * 18.0 + n * 3.0], mt_d, 1.6)
				ember_seam(tbase + d * 2.0 + n * 3.0, tbase + d * 13.0 + n * 10.0, 1.6, hot)
				ember_seam(tbase, tip, 1.8, hot)
			4:
				ember_seam(tbase, tip, 2.4, hot)
				flame(tbase + d * 4.0, 13.0, 9.0, hot, 0.0)
				flame(tip - d * 2.0, 11.0, 7.0, E_TRIM[3], 1.7)
				motes(tip, 8.0, 26.0, 4, hot, 0.9)
		if k >= 2:
			pf([p0, p0 - Vector2(pl_, -2.0 + fl), p0 - Vector2(pl_ * 0.7, -3.0 + fl * 0.5), p0 - Vector2(pl_, -8.0 + fl), p0 + Vector2(-3, 8.0)], accent if k < 4 else hot)
		else:
			pf([p0, p0 - Vector2(pl_, -2.0 + fl), p0 + Vector2(-3, 8.0)], accent)

func _spear_ghosts(a0: float, e: bool):
	## Mythic: two spirit pikes fan out behind the shoulder.
	var o = sh + Vector2(-4, 4)
	for i in 2:
		var a = a0 + (-0.62 if i == 0 else 0.42) + sin(tm * 2.0 + i) * 0.05
		var dd = Vector2.from_angle(a)
		var nn = Vector2(-dd.y, dd.x)
		var col = Color(hot.r, hot.g, hot.b, 0.55 * ink.a)
		var q = o + dd * 56.0
		c.draw_line(o - dd * 10.0, q, col, 2.4)
		pf([q - dd * 8.0 + nn * 3.0, q + dd * 8.0, q - dd * 8.0 - nn * 3.0], col)
		if e:
			flame(q - dd * 4.0, 9.0, 6.0, hot, float(i))

func _spear_helm(e: bool, k: int, r: float):
	if not e:
		match k:
			0:
				pl([hd + Vector2(-r * 1.55, -r * 0.2), hd + Vector2(-r * 0.8, -r * 1.2), hd + Vector2(r * 0.8, -r * 1.2), hd + Vector2(r * 1.55, -r * 0.2)], main)
				ln(hd + Vector2(-r * 1.5, -r * 0.2), hd + Vector2(r * 1.5, -r * 0.2), trim, 2.4)
			1:
				pl([hd + Vector2(-r * 1.7, -r * 0.15), hd + Vector2(-r * 0.9, -r * 0.35), hd + Vector2(-r * 0.7, -r * 1.2), hd + Vector2(r * 0.7, -r * 1.2), hd + Vector2(r * 0.9, -r * 0.35), hd + Vector2(r * 1.7, -r * 0.15)], mt)
				ln(hd + Vector2(-r * 1.65, -r * 0.2), hd + Vector2(r * 1.65, -r * 0.2), trim, 2.6)
				c.draw_circle(hd + Vector2(-r * 0.5, -r * 0.8), 1.2, trim)
				c.draw_circle(hd + Vector2(r * 0.4, -r * 0.8), 1.2, trim)
			2:
				pl([hd + Vector2(-r * 1.6, -r * 0.7), hd + Vector2(-r * 0.9, -r * 0.2), hd + Vector2(-r * 0.7, -r * 1.2), hd + Vector2(r * 0.7, -r * 1.2), hd + Vector2(r * 0.9, -r * 0.2), hd + Vector2(r * 1.6, -r * 0.7), hd + Vector2(r * 1.1, -r * 0.05), hd + Vector2(-r * 1.1, -r * 0.05)], mt)
				pl([hd + Vector2(-r * 0.4, -r * 1.15), hd + Vector2(-r * 0.2, -r * 1.85), hd + Vector2(r * 0.4, -r * 1.15)], accent)
				ln(hd + Vector2(r * 0.6, -r * 0.1), hd + Vector2(r * 0.6, r * 0.5), mt_d, 2.2)
			3:
				pl([hd + Vector2(-r * 1.6, -r * 0.7), hd + Vector2(-r * 0.9, -r * 0.2), hd + Vector2(-r * 0.7, -r * 1.2), hd + Vector2(r * 0.7, -r * 1.2), hd + Vector2(r * 0.9, -r * 0.2), hd + Vector2(r * 1.6, -r * 0.7), hd + Vector2(r * 1.1, -r * 0.05), hd + Vector2(-r * 1.1, -r * 0.05)], mt)
				ln(hd + Vector2(-r * 1.1, -r * 0.1), hd + Vector2(r * 1.1, -r * 0.1), trim, 2.4)
				pl([hd + Vector2(r * 0.3, r * 0.1), hd + Vector2(r * 1.0, r * 0.2), hd + Vector2(r * 0.7, r * 0.95), hd + Vector2(r * 0.1, r * 0.8)], mt)
				plume(hd + Vector2(0, -r * 1.2), 26.0, accent, 5.5, 3.0)
			4:
				pl([hd + Vector2(-r * 1.4, -r * 0.4), hd + Vector2(-r * 0.7, -r * 1.2), hd + Vector2(r * 0.7, -r * 1.2), hd + Vector2(r * 1.4, -r * 0.4), hd + Vector2(r * 1.0, -r * 0.05), hd + Vector2(-r * 1.0, -r * 0.05)], mt)
				pl([hd + Vector2(r * 0.3, r * 0.1), hd + Vector2(r * 1.0, r * 0.2), hd + Vector2(r * 0.7, r * 0.95), hd + Vector2(r * 0.1, r * 0.8)], mt)
				pf([hd + Vector2(-r * 0.9, -r * 0.5), hd + Vector2(-r * 3.0, -r * 1.9), hd + Vector2(-r * 2.1, -r * 0.5)], trim)
				pf([hd + Vector2(-r * 0.9, -r * 0.2), hd + Vector2(-r * 2.7, -r * 1.1), hd + Vector2(-r * 1.9, -r * 0.1)], light)
				crown_pts(hd + Vector2(0, -r * 1.1), r * 0.7, 8.0, 4, trim)
				gem(hd + Vector2(0, -r * 1.15), 2.4, hot)
	else:
		match k:
			0:
				pl([hd + Vector2(-r * 1.2, -r * 0.2), hd + Vector2(-r * 0.5, -r * 1.1), hd + Vector2(r * 0.9, -r * 1.0), hd + Vector2(r * 1.2, -r * 0.2)], PLUM_D)
				pf([hd + Vector2(-r * 0.2, -r * 1.05), hd + Vector2(r * 0.2, -r * 1.05), hd + Vector2(0, -r * 1.9)], BONE)
				horns(hd, r, 7.0)
				ln(hd + Vector2(r * 0.1, -r * 0.1), hd + Vector2(r * 0.8, 0), hot, 2.4)
			1:
				pl([hd + Vector2(-r * 1.2, -r * 0.1), hd + Vector2(-r * 0.7, -r * 1.15), hd + Vector2(r * 0.8, -r * 1.1), hd + Vector2(r * 1.2, -r * 0.1)], mt)
				pf([hd + Vector2(-r * 0.2, -r * 1.1), hd + Vector2(r * 0.2, -r * 1.1), hd + Vector2(0, -r * 2.0)], BONE)
				horns(hd, r, 10.0)
				ln(hd + Vector2(r * 0.6, -r * 0.1), hd + Vector2(r * 0.6, r * 0.5), mt_d, 2.0)
				ln(hd + Vector2(r * 0.1, -r * 0.1), hd + Vector2(r * 0.9, 0), hot, 2.6)
			2:
				pl([hd + Vector2(-r * 1.2, -r * 0.1), hd + Vector2(-r * 0.7, -r * 1.2), hd + Vector2(r * 0.8, -r * 1.15), hd + Vector2(r * 1.2, -r * 0.1)], mt_d)
				horns(hd, r, 16.0)
				pf([hd + Vector2(-r * 0.25, -r * 1.15), hd + Vector2(r * 0.25, -r * 1.15), hd + Vector2(0, -r * 2.1)], BONE)
				ember_seam(hd + Vector2(-r * 0.7, -r * 0.8), hd + Vector2(r * 0.6, -r * 0.9), 1.8, hot)
				ln(hd + Vector2(r * 0.1, -r * 0.1), hd + Vector2(r * 0.95, 0), hot, 3.0)
			3:
				pl([hd + Vector2(-r * 1.2, -r * 0.1), hd + Vector2(-r * 0.7, -r * 1.2), hd + Vector2(r * 0.8, -r * 1.15), hd + Vector2(r * 1.2, -r * 0.1)], deep)
				crown_pts(hd + Vector2(0, -r * 1.05), r * 0.85, 11.0, 5, mt)
				horns(hd, r, 18.0)
				ribbon(hd + Vector2(-r, -2), 24.0, 5, 3.0, 4.5, hot, 1.0)
				ln(hd + Vector2(r * 0.1, -r * 0.1), hd + Vector2(r * 0.95, 0), hot, 3.2)
			4:
				pl([hd + Vector2(-r * 1.2, -r * 0.1), hd + Vector2(-r * 0.7, -r * 1.2), hd + Vector2(r * 0.8, -r * 1.15), hd + Vector2(r * 1.2, -r * 0.1)], mt)
				horns(hd, r, 20.0)
				for i in 3:
					flame(hd + Vector2(-r * 0.6 + i * r * 0.6, -r * 1.1), 13.0 + (i % 2) * 8.0, 8.0, hot if i == 1 else E_TRIM[3], float(i))
				ln(hd + Vector2(r * 0.1, -r * 0.1), hd + Vector2(r * 0.95, 0), Color(1.0, 0.96, 0.8), 3.4)

# =====================================================================================================================
# LONGBOW (bow): cloaked ranger, quiver, bow that is truly drawn on anticipation. The bow grows and changes material.
# League: 1 hooded cloak, short yew bow | 2 feathered hood, bronze-capped bow, fuller quiver | 3 wide-brim hat with long plume, recurve bow, steel bracer |
#         4 circlet, crimson mantle, gilded recurve, golden arrows | 5 floating star crown, bow of light with nocked light arrow, spirit arrows fan out behind
# Cinder: 1 horned cowl, bone bow | 2 horned cowl, barbed bone bow, black arrows | 3 skull cowl, rib-bone bow with ember string, thorn pauldron |
#         4 horn crown, horn-curved bow, flame arrow, tattered cloak | 5 burning crown, bow of fire, fireball arrow, flaming arrows behind
# =====================================================================================================================
func kind_bow():
	var e = is_enemy()
	var k = _tk()
	skeleton(29.0, 23.0 + k * 0.4, 10.5, 12.0, 0.0, -1.0)
	var r = 10.5
	var draw_amt = clampf(-sw, 0.0, 1.0)
	_bow_cloak(e, k)
	if k >= 4:
		_bow_ghosts(e)
	_bow_quiver(e, k)
	legs()
	_leg_plates(k, e)
	torso(7.5 + k * 0.3, 8.5 + k * 0.3, main)
	_bow_body(e, k)
	belt(8.5)
	face(r)
	_bow_head(e, k, r)
	# --- bow geometry
	var wood = [Color("9a7650"), Color("9a7650"), Color("c9a46a"), trim, light][k] if not e else [BONE, BONE, BONE, Color("d8c4a0"), E_TRIM[3]][k]
	var g = sh + Vector2(19, 3)
	var R = [23.0, 26.0, 28.0, 31.0, 34.0][k]
	var cc = g + Vector2(-R + 3.0, 0)
	var tip_u = cc + Vector2(cos(1.05), -sin(1.05)) * R
	var tip_d = cc + Vector2(cos(1.05), sin(1.05)) * R
	var nock = Vector2(tip_u.x, g.y).lerp(sh + Vector2(5, 4), draw_amt)
	var rest_h = sh + Vector2(-4, 14)
	var bh = arm(sh + Vector2(-2, 1), nock if draw_amt > 0.02 else rest_h.lerp(Vector2(sh.x + 6, sh.y + 6), clampf(sw, 0.0, 1.0)), main)
	if k >= 4 and lod == 0:
		c.draw_arc(cc, R, -1.05, 1.05, 14, Color(hot.r, hot.g, hot.b, 0.35 * ink.a), 10.0, true)
	c.draw_arc(cc, R, -1.05, 1.05, 14, ink, 6.0 + (1.2 if k >= 3 else 0.0), true)
	c.draw_arc(cc, R, -1.05, 1.05, 14, wood, 3.4 + (0.8 if k >= 3 else 0.0), true)
	if k >= 2:
		# recurved tips
		ln(tip_u, tip_u + Vector2(3.5, -6.0), wood if not e else BONE, 2.6)
		ln(tip_d, tip_d + Vector2(3.5, 6.0), wood if not e else BONE, 2.6)
	if not e:
		if k >= 1:
			dot(tip_u, 2.4, mt)
			dot(tip_d, 2.4, mt)
		if k >= 3:
			gem(g, 3.0, accent if k == 3 else hot)
	else:
		for t in [[tip_u, -1.0], [tip_d, 1.0]]:
			var tp: Vector2 = t[0]
			var sg: float = t[1]
			pf([tp, tp + Vector2(-2, 7.0 * sg), tp + Vector2(4, 2.0 * sg)], BONE)
		if k >= 2:
			ember_seam(cc + Vector2(cos(0.7), -sin(0.7)) * R, cc + Vector2(cos(-0.7), -sin(-0.7)) * R, 1.6, hot)
		if k >= 4:
			flame(cc + Vector2(R, 0), 12.0, 8.0, hot, 0.0)
			flame(tip_u, 9.0, 6.0, E_TRIM[3], 1.0)
	var string_col = (light if not e else RUST) if k < 3 else (trim if not e else hot)
	if k >= 4 and not e:
		string_col = hot
	ln(tip_u, nock, string_col, 1.6)
	ln(nock, tip_d, string_col, 1.6)
	var shaft = light if not e else BONE
	var head_c = STEEL
	if k >= 3:
		shaft = trim if not e else hot
	if k >= 3 and not e:
		head_c = trim
	if e and k >= 3:
		head_c = hot
	var rest_arrow = k >= 3 and draw_amt <= 0.08 and not (rec > 0.0 and rec < 0.6)
	if draw_amt > 0.08 or rest_arrow:
		ln(nock, Vector2(g.x + 7, g.y), shaft, 2.2)
		pf([Vector2(g.x + 5, g.y - 3), Vector2(g.x + 13, g.y), Vector2(g.x + 5, g.y + 3)], head_c)
		pf([nock, nock + Vector2(5, -3), nock + Vector2(7, 0), nock + Vector2(5, 3)], accent)
		if k >= 4:
			if e:
				flame(Vector2(g.x + 8, g.y - 1), 8.0, 6.0, hot, 2.0)
	var h = arm(sh + Vector2(2, 1), g, main)
	hnd(bh)
	hnd(h)
	if k >= 4:
		if not e:
			motes(sh + Vector2(2, 6), 18.0, 54.0, 4, hot)
		else:
			motes(hip, 16.0, 60.0, 5, hot, 0.9)

func _bow_cloak(e: bool, k: int):
	var cl = [30.0, 32.0, 35.0, 38.0, 44.0][k]
	var at = sh + Vector2(-2, -1)
	if not e:
		var col = [SAGE_D, SAGE_D, deep, accent, main][k]
		cape(at, cl, 16.0 + k, col, accent if k < 3 else trim, 2.0)
		if k == 4:
			cape(at + Vector2(0, 2), 30.0, 11.0, deep, hot, 4.0)
	else:
		if k >= 2:
			cape(at + Vector2(0, 3), cl * 0.7, 9.0, mt_d if k >= 3 else main, hot, 5.0)
		cape(at, cl, 16.0, deep if k >= 1 else PLUM_D, accent, 2.0)

func _bow_quiver(e: bool, k: int):
	if k >= 4 and not e:
		return
	var qc = Color("9a7650") if not e else (BONE if k >= 2 else PLUM_D)
	if k >= 2 and not e:
		qc = Color("7a5a3a")
	if k >= 3 and not e:
		qc = Color("8a2f2b")
	var wd = 0.0 + k * 0.6
	pl([sh + Vector2(-12 - wd, -9), sh + Vector2(-6, -11), sh + Vector2(2, 14), sh + Vector2(-5 - wd, 16)], qc, 1.6)
	if k >= 2 and not e:
		ln(sh + Vector2(-9 - wd * 0.5, -2), sh + Vector2(-2, 0), trim if k >= 3 else mt, 2.2)
	var n = [3, 4, 5, 6, 5][k]
	var ac = accent if k < 3 else (trim if not e else hot)
	for i in n:
		ln(sh + Vector2(-10 + i * (6.5 / n) * 1.4, -10 - i * 0.4), sh + Vector2(-11.5 + i * 2.0, -16 - (i % 3) * 1.4 - 1.0), ac if not e else hot, 1.8)

func _bow_body(e: bool, k: int):
	if not e:
		match k:
			1: ln(sh + Vector2(-6, 0), hip + Vector2(6, 2), accent, 2.6)
			2:
				pl([sh + Vector2(-6, 1), sh + Vector2(6, 1), hip + Vector2(6, -4), hip + Vector2(-6, -4)], mt_d)
				pl([sh + Vector2(10, 2), sh + Vector2(19, 4), sh + Vector2(18, 12), sh + Vector2(9, 11)], mt, 1.4)
			3:
				pl([sh + Vector2(-9, -3), sh + Vector2(0, -8), sh + Vector2(11, -2), sh + Vector2(9, 8), sh + Vector2(-8, 8)], accent)
				ln(sh + Vector2(-9, 8), sh + Vector2(9, 8), trim, 2.4)
				pl([sh + Vector2(10, 2), sh + Vector2(19, 4), sh + Vector2(18, 12), sh + Vector2(9, 11)], mt, 1.4)
			4:
				pl([sh + Vector2(-9, -3), sh + Vector2(0, -8), sh + Vector2(11, -2), sh + Vector2(9, 9), sh + Vector2(-8, 9)], main)
				ln(sh + Vector2(-9, 9), sh + Vector2(9, 9), trim, 2.6)
				star4(sh + Vector2(1, 3), 3.6, trim)
				pl([sh + Vector2(10, 2), sh + Vector2(19, 4), sh + Vector2(18, 12), sh + Vector2(9, 11)], mt, 1.4)
	else:
		match k:
			1: ln(sh + Vector2(-6, 0), hip + Vector2(6, 2), hot, 2.6)
			2:
				pauldron(sh + Vector2(3, 0), 5.0, mt, hot, 2)
				for i in 3:
					ln(sh + Vector2(-6, 3 + i * 5), sh + Vector2(6, 2 + i * 5), BONE, 2.0)
			3:
				pauldron(sh + Vector2(3, 0), 6.0, mt_d, hot, 3)
				pauldron(sh + Vector2(-4, 1), 5.0, mt_d, hot, 2)
				ember_seam(sh + Vector2(-5, 3), hip + Vector2(5, 0), 2.0, hot)
			4:
				pauldron(sh + Vector2(3, 0), 7.0, mt, hot, 4)
				pauldron(sh + Vector2(-4, 1), 5.5, mt, hot, 3)
				ember_seam(sh + Vector2(-5, 3), hip + Vector2(5, 0), 2.4, hot)
				flame(sh + Vector2(3, -5), 10.0, 8.0, hot, 1.0)

func _bow_head(e: bool, k: int, r: float):
	if not e:
		var hc = [SAGE_D, SAGE_D, deep, deep, deep][k]
		match k:
			0, 1, 3, 4:
				pf([hd + Vector2(-r - 3, r * 0.6), hd + Vector2(-r - 1, -r * 0.7), hd + Vector2(-r * 0.5, -r - 10), hd + Vector2(r * 0.95, -r * 0.7), hd + Vector2(r * 0.25, -r * 0.45), hd + Vector2(-r * 0.5, -r * 0.1)], hc if k < 3 else (accent if k == 3 else main))
				ln(hd + Vector2(-r - 2, r * 0.5), hd + Vector2(r * 0.3, -r * 0.5), ink, 1.5)
			2:
				pf([hd + Vector2(-r - 3, r * 0.6), hd + Vector2(-r - 1, -r * 0.7), hd + Vector2(-r * 0.5, -r - 3), hd + Vector2(r * 0.95, -r * 0.7), hd + Vector2(r * 0.25, -r * 0.45), hd + Vector2(-r * 0.5, -r * 0.1)], deep)
				pl([hd + Vector2(-r * 2.0, -r * 0.55), hd + Vector2(-r * 0.6, -r * 1.0), hd + Vector2(r * 0.8, -r * 1.0), hd + Vector2(r * 2.1, -r * 0.55), hd + Vector2(0, -r * 0.35)], deep)
				pl([hd + Vector2(-r * 0.7, -r * 0.95), hd + Vector2(-r * 0.4, -r * 1.65), hd + Vector2(r * 0.5, -r * 1.65), hd + Vector2(r * 0.7, -r * 0.95)], deep)
				ln(hd + Vector2(-r * 0.7, -r * 0.95), hd + Vector2(r * 0.7, -r * 0.95), trim, 2.4)
		match k:
			1: plume(hd + Vector2(-r * 0.3, -r - 7.0), 11.0, accent, 3.0, 1.0)
			2: plume(hd + Vector2(-r * 0.5, -r * 1.55), 17.0, accent, 3.6, 1.0)
			3:
				ln(hd + Vector2(-r * 0.9, -r * 0.5), hd + Vector2(r * 0.9, -r * 0.7), trim, 2.6)
				plume(hd + Vector2(-r * 0.4, -r - 8.0), 22.0, trim, 4.2, 1.0)
			4:
				crown_pts(hd + Vector2(0, -r * 0.75), r * 0.85, 7.0, 5, trim)
				gem(hd + Vector2(0, -r * 0.85), 2.2, hot)
				var fy = -r - 15.0 + sin(tm * 3.0) * 2.0
				star4(hd + Vector2(0, fy), 6.0, trim, tm)
	else:
		match k:
			0:
				pf([hd + Vector2(-r - 3, r * 0.6), hd + Vector2(-r - 1, -r * 0.7), hd + Vector2(-r * 0.5, -r - 6), hd + Vector2(r * 0.95, -r * 0.7), hd + Vector2(r * 0.25, -r * 0.45), hd + Vector2(-r * 0.5, -r * 0.1)], PLUM_D)
				horns(hd + Vector2(-1, -1), r, 8.0)
			1:
				pf([hd + Vector2(-r - 3, r * 0.6), hd + Vector2(-r - 1, -r * 0.7), hd + Vector2(-r * 0.5, -r - 6), hd + Vector2(r * 0.95, -r * 0.7), hd + Vector2(r * 0.25, -r * 0.45), hd + Vector2(-r * 0.5, -r * 0.1)], deep)
				horns(hd + Vector2(-1, -1), r, 12.0)
			2:
				pf([hd + Vector2(-r - 3, r * 0.6), hd + Vector2(-r - 1, -r * 0.7), hd + Vector2(-r * 0.5, -r - 6), hd + Vector2(r * 0.95, -r * 0.7), hd + Vector2(r * 0.25, -r * 0.45), hd + Vector2(-r * 0.5, -r * 0.1)], deep)
				pl([hd + Vector2(-r * 0.1, r * 0.05), hd + Vector2(r * 1.0, r * 0.1), hd + Vector2(r * 0.8, r * 0.85), hd + Vector2(-r * 0.4, r * 0.95)], BONE, 1.6)
				horns(hd + Vector2(-1, -1), r, 14.0)
			3:
				pf([hd + Vector2(-r - 3, r * 0.6), hd + Vector2(-r - 1, -r * 0.7), hd + Vector2(-r * 0.5, -r - 6), hd + Vector2(r * 0.95, -r * 0.7), hd + Vector2(r * 0.25, -r * 0.45), hd + Vector2(-r * 0.5, -r * 0.1)], deep)
				pl([hd + Vector2(-r * 0.1, r * 0.05), hd + Vector2(r * 1.0, r * 0.1), hd + Vector2(r * 0.8, r * 0.85), hd + Vector2(-r * 0.4, r * 0.95)], BONE, 1.6)
				crown_pts(hd + Vector2(-1, -r * 0.8), r * 0.8, 9.0, 4, mt)
				horns(hd + Vector2(-1, -1), r, 17.0)
			4:
				pf([hd + Vector2(-r - 3, r * 0.6), hd + Vector2(-r - 1, -r * 0.7), hd + Vector2(-r * 0.5, -r - 6), hd + Vector2(r * 0.95, -r * 0.7), hd + Vector2(r * 0.25, -r * 0.45), hd + Vector2(-r * 0.5, -r * 0.1)], mt)
				pl([hd + Vector2(-r * 0.1, r * 0.05), hd + Vector2(r * 1.0, r * 0.1), hd + Vector2(r * 0.8, r * 0.85), hd + Vector2(-r * 0.4, r * 0.95)], BONE, 1.6)
				horns(hd + Vector2(-1, -1), r, 19.0)
				for i in 3:
					flame(hd + Vector2(-r * 0.6 + i * r * 0.6, -r - 4.0), 13.0 + (i % 2) * 7.0, 8.0, hot if i == 1 else E_TRIM[3], float(i))
		ln(hd + Vector2(r * 0.1, -r * 0.2), hd + Vector2(r * 0.8, -r * 0.08), hot if k < 4 else Color(1.0, 0.96, 0.8), 2.6 + k * 0.2)

func _bow_ghosts(e: bool):
	## Mythic: spare arrows of light (League) or fire (Cinder) hover in a fan behind the shoulder.
	var o = sh + Vector2(-8, -6)
	for i in 3:
		var a = -1.05 + i * 0.4 + sin(tm * 2.0 + i) * 0.06 - charge * 0.2
		var dd = Vector2.from_angle(a)
		var nn = Vector2(-dd.y, dd.x)
		var col = Color(hot.r, hot.g, hot.b, 0.6 * ink.a)
		var q = o + dd * 34.0
		c.draw_line(o, q, col, 2.0)
		pf([q + nn * 3.0, q + dd * 8.0, q - nn * 3.0], col)
		if e:
			flame(q - dd * 2.0, 8.0, 5.0, hot, float(i))
