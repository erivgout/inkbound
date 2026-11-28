extends "res://scripts/art_units.gd"
## Humanoid unit classes, second half: Bulwark, Sparkmage, Field Medic, Boomwright. Five-tier evolutions per class (see art_rig.gd TIERS).

# ---- Bulwark: squat armoured wall with a tower shield you can read at 40 px ------------------------
## LEAGUE tiers: 1 Recruit plank shield, paper cap, cloth tabard | 2 Veteran bronze heater shield with boss, nasal helm, bronze pauldrons
##   | 3 Elite steel tower shield, plumed great helm, greaves, short cape | 4 Royal gold kite shield on crimson, crowned helm, long cape, banner
##   | 5 Mythic winged radiant shield with orbiting shards, halo helm, starlit mantle, motes
## CINDER tiers: 1 Recruit door-plank shield with bone spikes, horned cap | 2 Veteran iron-banded nailed shield, bigger horns, rusted pauldrons
##   | 3 Elite jagged shield with glowing seams, curved horns, spiked pauldrons, short rags | 4 Royal serrated molten-core shield, horn crown, ragged cape, war banner
##   | 5 Mythic obsidian shard shield with white-hot veins, flaming crest, drifting embers
func _glo() -> Color:
	## Halo colour: warm ember for the Cinder Host (their white-hot tier colour would wash out to grey), the tier jewel colour for the League.
	return EMBER if is_enemy() else hot

func _shield_outline() -> Array:
	if not is_enemy():
		match rank:
			0: return [Vector2(-11, -22), Vector2(11, -22), Vector2(11, 24), Vector2(-11, 24)]
			1: return [Vector2(-14, -26), Vector2(14, -26), Vector2(15, 2), Vector2(0, 28), Vector2(-15, 2)]
			2: return [Vector2(-15, -26), Vector2(-8, -32), Vector2(8, -32), Vector2(15, -26), Vector2(16, 12), Vector2(9, 31), Vector2(-9, 31), Vector2(-16, 12)]
			3: return [Vector2(-16, -28), Vector2(-8, -35), Vector2(0, -28), Vector2(8, -35), Vector2(16, -28), Vector2(16, 4), Vector2(0, 37), Vector2(-16, 4)]
		return [Vector2(-17, -30), Vector2(-25, -45), Vector2(-9, -33), Vector2(0, -39), Vector2(9, -33), Vector2(25, -45), Vector2(17, -30), Vector2(18, 6), Vector2(0, 41), Vector2(-18, 6)]
	match rank:
		0: return [Vector2(-12, -24), Vector2(12, -24), Vector2(13, 6), Vector2(0, 27), Vector2(-13, 6)]
		1: return [Vector2(-13, -26), Vector2(-6, -31), Vector2(0, -26), Vector2(6, -31), Vector2(13, -26), Vector2(14, 8), Vector2(0, 30), Vector2(-14, 8)]
		2: return [Vector2(-14, -24), Vector2(-10, -34), Vector2(-3, -26), Vector2(3, -37), Vector2(10, -26), Vector2(16, -32), Vector2(15, 8), Vector2(0, 33), Vector2(-15, 8)]
		3: return [Vector2(-16, -28), Vector2(-9, -41), Vector2(-3, -28), Vector2(3, -43), Vector2(9, -28), Vector2(16, -41), Vector2(18, -22), Vector2(14, -10), Vector2(19, 2), Vector2(13, 14), Vector2(0, 37), Vector2(-13, 14), Vector2(-19, 2), Vector2(-14, -10), Vector2(-18, -22)]
	return [Vector2(-15, -36), Vector2(-4, -52), Vector2(2, -38), Vector2(12, -54), Vector2(18, -32), Vector2(21, -2), Vector2(9, 28), Vector2(0, 45), Vector2(-10, 26), Vector2(-19, 0), Vector2(-18, -24)]

func _shield_at(pts: Array, sc: Vector2, k: float = 1.0) -> Array:
	var out = []
	for p in pts:
		out.append(sc + p * k)
	return out

func _shield_horn(base: Vector2, side: float, length: float, lift: float, w: float = 4.0):
	## A curved Cinder horn: sweeps out to `side` then hooks up.
	var mid = base + Vector2(side * length * 0.7, -length * 0.15 * lift)
	var tip = base + Vector2(side * length * 0.95, -length * lift)
	pl([base + Vector2(-w * 0.5, 1), base + Vector2(w * 0.5, 1), mid + Vector2(w * 0.3 * side, -w * 0.3), tip, mid + Vector2(-w * 0.3 * side, w * 0.6)], BONE, 1.4)

func _shield_pauld(p: Vector2, r: float, col: Color, rim: Color, spikes: int):
	for i in spikes:
		var x = (i - (spikes - 1) * 0.5) * r * 0.75
		pf([p + Vector2(x - 2.5, -r * 0.6), p + Vector2(x + 0.5, -r - 6.0), p + Vector2(x + 2.5, -r * 0.6)], BONE)
	pl([p + Vector2(-r, 2), p + Vector2(-r * 0.8, -r * 0.6), p + Vector2(0, -r), p + Vector2(r * 0.8, -r * 0.6), p + Vector2(r, 2)], col, 1.6)
	ln(p + Vector2(-r * 0.8, -1), p + Vector2(r * 0.8, -1), rim, 2.0)

func _shield_back():
	var e = is_enemy()
	var at = sh + Vector2(-3, -1)
	if rank >= 3:
		var bh = 62.0 + (16.0 if rank == 4 else 0.0)
		banner(hip + Vector2(-14, 4), bh, 17.0, accent if not e else deep, trim if not e else hot)
	match rank:
		2: cape(at, 22.0, 12.0, deep, mt, 1.0)
		3: cape(at, 30.0, 15.0, accent if not e else deep, trim if not e else hot, 1.0)
		4: cape(at, 36.0, 18.0, deep, trim if not e else hot, 1.0)

func _shield_helm(r: float):
	var e = is_enemy()
	if not e:
		match rank:
			0:
				pl([hd + Vector2(-r - 1, r * 0.1), hd + Vector2(-r - 1, -r * 0.3), hd + Vector2(-r * 0.5, -r * 1.1), hd + Vector2(r * 0.6, -r * 1.1), hd + Vector2(r + 1, -r * 0.3), hd + Vector2(r + 1, r * 0.1)], mt)
				pl([hd + Vector2(-r * 0.7, -r * 1.05), hd + Vector2(-r * 0.2 - sin(tm * 3.0) * 2.0, -r * 1.8), hd + Vector2(r * 0.5, -r * 1.05)], light, 1.4)
			1:
				pl([hd + Vector2(-r - 1, r * 0.5), hd + Vector2(-r - 1, -r * 0.3), hd + Vector2(-r * 0.5, -r * 1.12), hd + Vector2(r * 0.7, -r * 1.1), hd + Vector2(r + 1, -r * 0.2), hd + Vector2(r * 0.4, -r * 0.2), hd + Vector2(-r * 0.3, r * 0.4)], mt)
				ln(hd + Vector2(r * 0.5, -r * 0.2), hd + Vector2(r * 0.55, r * 0.55), mt_d, 2.6)
				pf([hd + Vector2(-r * 0.3, -r * 1.1), hd + Vector2(r * 0.3, -r * 1.1), hd + Vector2(0, -r * 1.5)], accent)
			2:
				pl([hd + Vector2(-r - 1, r * 0.7), hd + Vector2(-r - 1, -r * 0.2), hd + Vector2(-r * 0.5, -r * 1.1), hd + Vector2(r * 0.6, -r * 1.1), hd + Vector2(r + 1, -r * 0.2), hd + Vector2(r + 1, r * 0.7)], mt)
				ln(hd + Vector2(0, -r * 0.1), hd + Vector2(r + 0.8, -r * 0.1), INK, 3.0)
				ln(hd + Vector2(r * 0.6, -r * 0.1), hd + Vector2(r * 0.6, r * 0.7), ink, 2.0)
				plume(hd + Vector2(-r * 0.1, -r * 1.05), 18.0, accent, 5.0, 1.0)
			3:
				pl([hd + Vector2(-r - 1.5, r * 0.7), hd + Vector2(-r - 1.5, -r * 0.2), hd + Vector2(-r * 0.5, -r * 1.1), hd + Vector2(r * 0.6, -r * 1.1), hd + Vector2(r + 1.5, -r * 0.2), hd + Vector2(r + 1.5, r * 0.7)], deep)
				ln(hd + Vector2(-r - 1.5, -r * 0.35), hd + Vector2(r + 1.5, -r * 0.35), trim, 2.4)
				ln(hd + Vector2(0, -r * 0.1), hd + Vector2(r + 0.8, -r * 0.1), trim, 3.0)
				ln(hd + Vector2(r * 0.6, -r * 0.1), hd + Vector2(r * 0.6, r * 0.7), trim, 2.0)
				crown_pts(hd + Vector2(-1, -r * 1.05), r * 0.8, 7.0, 3, trim)
				plume(hd + Vector2(-r * 0.2, -r * 1.2), 26.0, accent, 6.0, 1.0)
			_:
				pl([hd + Vector2(-r - 1.5, r * 0.7), hd + Vector2(-r - 1.5, -r * 0.2), hd + Vector2(-r * 0.5, -r * 1.1), hd + Vector2(r * 0.6, -r * 1.1), hd + Vector2(r + 1.5, -r * 0.2), hd + Vector2(r + 1.5, r * 0.7)], mt)
				glow_disc(hd + Vector2(0, -r * 1.7), 17.0, _glo(), 0.18)
				ln(hd + Vector2(0, -r * 0.1), hd + Vector2(r + 0.8, -r * 0.1), hot, 3.0)
				for s in [-1.0, 1.0]:
					pl([hd + Vector2(s * r, -r * 0.2), hd + Vector2(s * (r + 12.0), -r * 1.5 + sin(tm * 3.0) * 1.5), hd + Vector2(s * (r + 2.0), -r * 0.8)], trim, 1.4)
				crown_pts(hd + Vector2(-1, -r * 1.05), r * 0.9, 9.0, 5, trim)
				c.draw_arc(hd + Vector2(0, -r * 1.9), 9.0, PI, TAU, 9, hot, 2.6, true)
				plume(hd + Vector2(-r * 0.2, -r * 1.2), 30.0, hot, 6.0, 1.0)
	else:
		match rank:
			0:
				pl([hd + Vector2(-r - 1, r * 0.7), hd + Vector2(-r - 1, -r * 0.2), hd + Vector2(-r * 0.5, -r * 1.1), hd + Vector2(r * 0.6, -r * 1.1), hd + Vector2(r + 1, -r * 0.2), hd + Vector2(r + 1, r * 0.7)], mt)
				ln(hd + Vector2(0, -r * 0.1), hd + Vector2(r + 0.8, -r * 0.1), EMBER, 3.0)
				horns(hd, r, 9.0)
			1:
				pl([hd + Vector2(-r - 1, r * 0.7), hd + Vector2(-r - 1, -r * 0.2), hd + Vector2(-r * 0.5, -r * 1.1), hd + Vector2(r * 0.6, -r * 1.1), hd + Vector2(r + 1, -r * 0.2), hd + Vector2(r + 1, r * 0.7)], mt)
				ln(hd + Vector2(-r - 1, -r * 0.45), hd + Vector2(r + 1, -r * 0.45), trim, 2.4)
				ln(hd + Vector2(0, -r * 0.1), hd + Vector2(r + 0.8, -r * 0.1), hot, 3.0)
				_shield_horn(hd + Vector2(-r * 0.4, -r * 0.8), -1.0, 15.0, 0.9)
				_shield_horn(hd + Vector2(r * 0.3, -r * 0.9), 1.0, 15.0, 0.9)
			2:
				pl([hd + Vector2(-r - 1.5, r * 0.7), hd + Vector2(-r - 1.5, -r * 0.2), hd + Vector2(-r * 0.5, -r * 1.15), hd + Vector2(r * 0.6, -r * 1.15), hd + Vector2(r + 1.5, -r * 0.2), hd + Vector2(r + 1.5, r * 0.7)], mt_d)
				ln(hd + Vector2(0, -r * 0.1), hd + Vector2(r + 1.0, -r * 0.1), hot, 3.4)
				ln(hd + Vector2(r * 0.5, r * 0.2), hd + Vector2(r * 0.5, r * 0.7), hot, 2.0)
				_shield_horn(hd + Vector2(-r * 0.5, -r * 0.9), -1.0, 20.0, 1.2, 4.6)
				_shield_horn(hd + Vector2(r * 0.4, -r * 1.0), 1.0, 20.0, 1.2, 4.6)
			3:
				pl([hd + Vector2(-r - 1.5, r * 0.7), hd + Vector2(-r - 1.5, -r * 0.2), hd + Vector2(-r * 0.5, -r * 1.15), hd + Vector2(r * 0.6, -r * 1.15), hd + Vector2(r + 1.5, -r * 0.2), hd + Vector2(r + 1.5, r * 0.7)], deep)
				ln(hd + Vector2(0, -r * 0.1), hd + Vector2(r + 1.0, -r * 0.1), hot, 3.6)
				crown_pts(hd + Vector2(-1, -r * 1.1), r * 0.85, 11.0, 3, mt_d)
				_shield_horn(hd + Vector2(-r * 0.6, -r * 0.8), -1.0, 24.0, 1.3, 5.0)
				_shield_horn(hd + Vector2(r * 0.5, -r * 0.9), 1.0, 24.0, 1.3, 5.0)
				glow_disc(hd + Vector2(r * 0.4, -r * 0.1), 8.0, _glo(), 0.18)
			_:
				pl([hd + Vector2(-r - 1.5, r * 0.7), hd + Vector2(-r - 1.5, -r * 0.2), hd + Vector2(-r * 0.5, -r * 1.15), hd + Vector2(r * 0.6, -r * 1.15), hd + Vector2(r + 1.5, -r * 0.2), hd + Vector2(r + 1.5, r * 0.7)], deep)
				glow_disc(hd + Vector2(0, -r * 1.3), 20.0, _glo(), 0.16)
				ln(hd + Vector2(0, -r * 0.1), hd + Vector2(r + 1.0, -r * 0.1), CREAM, 3.6)
				_shield_horn(hd + Vector2(-r * 0.6, -r * 0.8), -1.0, 28.0, 1.4, 5.4)
				_shield_horn(hd + Vector2(r * 0.5, -r * 0.9), 1.0, 28.0, 1.4, 5.4)
				flame(hd + Vector2(-1, -r * 1.1), 20.0, 13.0, hot, 0.5)
				flame(hd + Vector2(-1, -r * 1.1), 9.0, 6.0, hot, 2.0)

func _shield_face(sc: Vector2):
	## Shield face: field, inset, then per-tier emblem / seams / spikes.
	var e = is_enemy()
	var out = _shield_outline()
	var field: Color
	var inset: Color
	if not e:
		field = [main, mt, mt, mt, mt][rank]
		inset = [light, main, main, accent, deep][rank]
	else:
		field = [deep, mt, mt_d, mt, deep][rank]
		inset = [main, main, deep, deep, Color("0d0709")][rank]
	pl(_shield_at(out, sc), field, 2.6)
	pl(_shield_at(out, sc, 0.7), inset, 1.4)
	if not e:
		match rank:
			0:
				ln(sc + Vector2(0, -17), sc + Vector2(0, 19), trim, 3.0)
				ln(sc + Vector2(-8, -3), sc + Vector2(8, -3), trim, 3.0)
				c.draw_circle(sc + Vector2(0, -3), 3.2, accent)
			1:
				ln(sc + Vector2(0, -18), sc + Vector2(0, 18), mt, 2.4)
				dot(sc + Vector2(0, -3), 6.0, mt)
				c.draw_circle(sc + Vector2(0, -3), 2.2, mt_d)
			2:
				ln(sc + Vector2(0, -22), sc + Vector2(0, 22), trim, 2.6)
				ln(sc + Vector2(-11, -10), sc + Vector2(11, -10), trim, 2.6)
				dot(sc + Vector2(0, -3), 5.4, mt_d)
				star4(sc + Vector2(0, -3), 5.0, trim)
			3:
				star4(sc + Vector2(0, -9), 9.0, trim, tm * 0.3)
				gem(sc + Vector2(0, 12), 4.0, hot)
				ln(sc + Vector2(-9, 2), sc + Vector2(0, 8), trim, 2.2)
				ln(sc + Vector2(9, 2), sc + Vector2(0, 8), trim, 2.2)
			_:
				glow_disc(sc, 26.0, _glo(), 0.12)
				star4(sc + Vector2(0, -8), 12.0, hot, tm * 0.4)
				gem(sc + Vector2(0, 16), 4.6, hot)
				c.draw_arc(sc + Vector2(0, -8), 15.0, 0.4, TAU - 0.4, 12, trim, 1.8, true)
	else:
		var xe = [13.0, 14.0, 16.0, 18.0, 20.0][rank]
		var ns = [3, 3, 4, 5, 5][rank]
		for i in ns:
			var y0 = -20.0 + i * (34.0 / maxf(1.0, ns - 1.0)) * 1.0
			var bl = 7.0 + rank
			pf([sc + Vector2(xe - 2.0, y0 - 3), sc + Vector2(xe + bl, y0 + 3), sc + Vector2(xe - 2.0, y0 + 6)], BONE if rank < 3 else mt_d)
		match rank:
			0:
				c.draw_circle(sc + Vector2(0, -4), 3.4, accent)
			1:
				ln(sc + Vector2(-14, -12), sc + Vector2(14, -12), mt_d, 3.4)
				ln(sc + Vector2(-14, 8), sc + Vector2(14, 8), mt_d, 3.4)
				for ny in [-12.0, 8.0]:
					c.draw_circle(sc + Vector2(-9, ny), 1.6, hot)
					c.draw_circle(sc + Vector2(9, ny), 1.6, hot)
			2:
				ember_seam(sc + Vector2(-10, -18), sc + Vector2(-2, -4), 2.6, hot)
				ember_seam(sc + Vector2(-2, -4), sc + Vector2(-9, 10), 2.6, hot)
				ember_seam(sc + Vector2(-2, -4), sc + Vector2(8, 2), 2.2, hot)
				ember_seam(sc + Vector2(8, 2), sc + Vector2(6, 20), 2.2, hot)
			3:
				glow_disc(sc + Vector2(0, -4), 20.0, _glo(), 0.16)
				for a in [0.3, 1.5, 2.6, 3.6, 4.7, 5.6]:
					ember_seam(sc + Vector2(0, -4), sc + Vector2(0, -4) + Vector2.from_angle(a) * 17.0, 2.4, hot)
				gem(sc + Vector2(0, -4), 6.0, hot)
			_:
				glow_disc(sc + Vector2(0, -4), 26.0, _glo(), 0.16)
				for a in [0.2, 0.9, 1.6, 2.3, 3.1, 3.9, 4.6, 5.4]:
					ember_seam(sc + Vector2(0, -4), sc + Vector2(0, -4) + Vector2.from_angle(a) * 19.0, 2.6, hot)
				dot(sc + Vector2(0, -4), 6.5, CREAM)
				flame(sc + Vector2(-4, -44), 15.0, 11.0, hot, 1.0)
				flame(sc + Vector2(10, -48), 12.0, 9.0, hot, 2.3)

func kind_shield():
	var e = is_enemy()
	if rank == 4 and not e:
		mt = Color(0.91, 0.77, 0.42, fade_k)  # royal plate: warm gold rather than the near-white pearl
		mt_d = mt.darkened(0.3)
	var r = 11.5 + (0.5 if rank >= 3 else 0.0)
	match rank:
		0: skeleton(23.0, 21.0, r, 9.0, 0.0, 1.0)
		1: skeleton(23.0, 22.0, r, 9.0, 0.0, 1.0)
		2: skeleton(24.0, 22.0, r, 9.0, 0.0, 1.0)
		3: skeleton(24.0, 23.0, r, 9.0, 0.0, 1.0)
		_: skeleton(25.0, 24.0, r, 9.0, 0.0, 1.0)
	_shield_back()
	var sc = sh + Vector2(14.0 + rank * 0.8 + maxf(sw, 0.0) * 8.0 + minf(sw, 0.0) * 3.0 - hitf * 3.0, 13.0)
	var steel = mt if rank >= 1 or e else main
	# sword arm (behind the body)
	var bh = arm(sh + Vector2(-2, 1), sh + Vector2(-3, -9), steel)
	var sl = [18.0, 21.0, 25.0, 29.0, 33.0][rank]
	var bc = light if not e else STEEL
	if rank == 1 and not e:
		bc = mt
	sword(bh, -1.3, sl, 2.3 + rank * 0.15, bc, e, trim if not e else RUST)
	if rank == 4:
		var tip = bh + Vector2.from_angle(-1.3) * sl
		if e:
			flame(tip, 12.0, 8.0, hot, 3.0)
		else:
			glow_disc(bh + Vector2.from_angle(-1.3) * sl * 0.6, 14.0, _glo(), 0.18)
	hnd(bh)
	legs(6.5)
	if rank >= 2:
		ln(kn_f, ft_f, mt, 4.2)
		ln(kn_b, ft_b, mt, 4.2)
	var tc: Color
	if not e:
		tc = [main, main, mt, deep, deep][rank]
	else:
		tc = [mt, mt, main, deep, deep][rank]
	var tw = [12.0, 12.0, 12.5, 13.5, 14.5][rank]
	torso(tw, tw + 1.0, tc)
	var tab = [main, main, accent, accent, deep.lightened(0.15)][rank] if not e else [main, main, main, deep, deep][rank]
	pf([sh + Vector2(-5, 2), sh + Vector2(5, 2), hip + Vector2(7 + rank * 0.6, 7 + rank * 1.5), hip + Vector2(-7 - rank * 0.6, 7 + rank * 1.5)], tab)
	ln(sh + Vector2(0, 2), hip + Vector2(0, 7 + rank * 1.5), trim, 2.6)
	if rank >= 1:
		ln(hip + Vector2(-tw, -3), hip + Vector2(tw, -3), trim, 3.0)
	if not e:
		match rank:
			1: pl([sh + Vector2(-6, 1), sh + Vector2(6, 1), sh + Vector2(5, 12), sh + Vector2(-5, 12)], mt, 1.4)
			3:
				ln(sh + Vector2(-8, 2), sh + Vector2(0, 12), trim, 3.0)
				ln(sh + Vector2(0, 12), sh + Vector2(8, 2), trim, 3.0)
			4:
				pl([sh + Vector2(-9, 3), sh + Vector2(9, 3), sh + Vector2(0, 14)], mt, 1.6)
				gem(sh + Vector2(1, 6), 3.4, hot)
	else:
		match rank:
			1:
				c.draw_circle(sh + Vector2(-4, 6), 1.6, hot)
				c.draw_circle(sh + Vector2(5, 6), 1.6, hot)
			2: ember_seam(sh + Vector2(-5, 3), sh + Vector2(3, 15), 2.4, hot)
			3:
				ln(sh + Vector2(-8, 4), sh + Vector2(8, 4), BONE, 2.6)
				ln(sh + Vector2(-8, 10), sh + Vector2(8, 10), BONE, 2.6)
			4:
				ember_seam(sh + Vector2(-6, 2), sh + Vector2(-1, 8), 2.6, hot)
				ember_seam(sh + Vector2(-1, 8), sh + Vector2(6, 4), 2.6, hot)
				ember_seam(sh + Vector2(-1, 8), sh + Vector2(-3, 18), 2.6, hot)
	face(r)
	_shield_helm(r)
	# shoulder plates
	if rank >= 1:
		_shield_pauld(sh + Vector2(-7, 0), 5.6 + rank * 1.1, mt if rank < 3 else (mt if e else trim), trim if not e else hot, [0, 0, 1, 2, 3][rank] if e else 0)
	arm(sh + Vector2(2, 1), sc + Vector2(-4, -4), steel)
	_shield_face(sc)
	if rank >= 1:
		_shield_pauld(sh + Vector2(7, -2), 5.6 + rank * 1.1, mt if (e or rank < 3) else trim, trim if not e else hot, [0, 0, 2, 3, 3][rank] if e else 0)
	if rank == 4:
		if not e:
			for i in 3:
				var a = tm * 1.5 + i * 2.09
				star4(sc + Vector2(cos(a) * 28.0, sin(a) * 36.0 - 6.0), 3.6, trim, a)
			motes(sc + Vector2(-10, 0), 26.0, 80.0, 6, hot, 0.5)
		else:
			motes(sc + Vector2(-6, 6), 24.0, 90.0, 7, hot, 0.8)
	elif rank == 3 and e:
		motes(sc + Vector2(-6, 6), 18.0, 60.0, 3, hot, 0.7, 1.4)

# ---- Sparkmage: tall bent wizard hat, flaring robe, orb staff that charges on anticipation ------------
## LEAGUE tiers: 1 Recruit short floppy hat, plain robe, twig staff with a pale orb | 2 Veteran tall starred hat, bronze crook staff, belt tome, collar
##   | 3 Elite moon-band hat, steel-cradled ice crystal, floating tome, orbiting sparks | 4 Royal crowned crimson hat, gold-winged staff with ruby, long cape, three orbs
##   | 5 Mythic starfield hat under a halo, glowing orb with spinning ring, constellation orbit, star motes
## CINDER tiers: 1 Recruit ragged hood, pot-brazier staff | 2 Veteran horned hood, skull staff, jagged hem | 3 Elite tall horned hood, caged brazier, ember orbit, chained grimoire
##   | 4 Royal horn-crown hood, ragged cape, claw staff cradling a fireball | 5 Mythic burning mantle and flaming hood, inferno staff, fire ring and embers
func _staff_book(p: Vector2, s: float):
	var cov = accent.darkened(0.25) if not is_enemy() else mt_d
	pl([p + Vector2(-6 * s, -5 * s), p + Vector2(6 * s, -5.5 * s), p + Vector2(6 * s, 5 * s), p + Vector2(-6 * s, 5 * s)], cov, 1.6)
	ln(p + Vector2(-5 * s, 4 * s), p + Vector2(5 * s, 4 * s), light, 1.6)
	star4(p + Vector2(0, -0.5 * s), 2.6 * s, trim if not is_enemy() else hot)

func _staff_back():
	var e = is_enemy()
	var at = sh + Vector2(-3, -1)
	if not e:
		match rank:
			3: cape(at, 30.0, 14.0, accent, trim, 2.0)
			4: cape(at, 38.0, 17.0, deep, trim, 2.0)
	else:
		match rank:
			3: cape(at, 26.0, 13.0, deep, hot, 2.0)
			4:
				cape(at, 34.0, 16.0, deep, hot, 2.0)
				flame(sh + Vector2(-9, -4), 26.0 + sin(tm * 5.0) * 3.0, 16.0, hot, 0.3)
				flame(sh + Vector2(2, -8), 20.0, 12.0, hot, 1.7)
	if rank >= 3:
		var bp = sh + Vector2(-19, -8 + sin(tm * 2.0) * 3.0)
		_staff_book(bp, 1.0 + (0.3 if rank == 4 else 0.0))

func _staff_robe(rob: Color):
	var e = is_enemy()
	var sway = sin(ph) * 2.0 * mv
	var w = [15.0, 16.0, 17.0, 18.0, 20.0][rank]
	var hem_y = -1.0
	var pts = [sh + Vector2(-8, 0), sh + Vector2(8, 0), Vector2(w + 1 + lean * 0.3 + sway, hem_y)]
	if e and rank >= 1:
		var n = 6
		for i in range(1, n):
			pts.append(Vector2(w + 1 + lean * 0.3 + sway - i * (2.0 * w / n), hem_y + (4.5 if i % 2 == 1 else -1.5)))
		pts.append(Vector2(-w + 1 + sway, hem_y))
	else:
		pts.append(Vector2(-w + 1 + sway, hem_y))
	pl(pts, rob)
	var star_n = [3, 3, 4, 4, 6][rank]
	for i in star_n:
		var sp = Vector2(-6 + i * 12.0 / maxf(1.0, star_n - 1.0) * 1.0 + sway * 0.5, -10 - (i % 2) * 8 - (i % 3) * 3)
		star4(sp, 3.4 if rank < 4 else 3.8, trim if not e else hot)
	ln(Vector2(-w + 1 + sway, hem_y - 1), Vector2(w + 1 + lean * 0.3 + sway, hem_y - 1), accent if not e else hot, 3.0)
	if rank >= 3 and not e:
		pf([sh + Vector2(-4, 2), sh + Vector2(4, 2), Vector2(5 + sway * 0.5, -3), Vector2(-5 + sway * 0.5, -3)], accent)
	ln(sh + Vector2(0, 2), Vector2(sway, -3), ink, 1.3)
	# collar / pointed shoulders
	if rank >= 2:
		var ch = [0.0, 0.0, 12.0, 15.0, 18.0][rank]
		pf([sh + Vector2(-8, 0), sh + Vector2(-13, -ch), sh + Vector2(-3, -4)], rob if not e else deep)
		pf([sh + Vector2(8, 0), sh + Vector2(11, -ch + 2.0), sh + Vector2(3, -4)], rob if not e else deep)
		if rank >= 3:
			ln(sh + Vector2(-13, -ch), sh + Vector2(-3, -4), trim if not e else hot, 1.6)
	if e and rank == 2:
		ember_seam(Vector2(-w * 0.6 + sway, -2), Vector2(-w * 0.4 + sway, 3), 2.0, hot)

func _staff_hat(r: float):
	var e = is_enemy()
	var tipx = -9.0 + sin(tm * 3.0 + ph) * 3.0 - hitf * 4.0
	var H = [16.0, 26.0, 31.0, 30.0, 38.0][rank]
	var brim = [1.5, 1.65, 1.9, 1.9, 2.1][rank]
	var hat: Color
	if not e:
		hat = [main, deep, main, deep, deep][rank]
	else:
		hat = [deep, deep, mt_d, deep, deep][rank]
	if e and rank == 4:
		flame(hd + Vector2(tipx * 0.5, -r - H * 0.7), 22.0, 14.0, hot, 0.9)
		flame(hd + Vector2(tipx * 0.5 + 2, -r - H * 0.7), 13.0, 8.0, hot, 2.0)
	pl([hd + Vector2(-r * 0.95, -r * 0.5), hd + Vector2(r * 0.95, -r * 0.55), hd + Vector2(r * 0.4, -r - H * 0.45), hd + Vector2(tipx, -r - H), hd + Vector2(-r * 0.2, -r - H * 0.5)], hat)
	pl([hd + Vector2(-r * brim, -r * 0.35), hd + Vector2(-r * 0.4, -r * 0.8), hd + Vector2(r * 0.9, -r * 0.8), hd + Vector2(r * (brim + 0.05), -r * 0.4), hd + Vector2(0, -r * 0.1)], hat)
	if not e:
		var band = [accent, mt, trim, trim, trim][rank]
		ln(hd + Vector2(-r * 0.9, -r * 0.55), hd + Vector2(r * 0.9, -r * 0.6), band, 3.0)
		match rank:
			0: pass
			1: star4(hd + Vector2(r * 0.3, -r - 7), 3.5, trim)
			2:
				c.draw_arc(hd + Vector2(r * 0.15, -r - 6), 4.5, 0.9, TAU - 0.9, 8, trim, 2.2, true)
				star4(hd + Vector2(-r * 0.2, -r - 14), 2.8, trim)
			3:
				crown_pts(hd + Vector2(0, -r * 0.62), r * 0.85, 6.0, 3, trim)
				gem(hd + Vector2(r * 0.3, -r * 0.75), 2.8, hot)
				star4(hd + Vector2(tipx, -r - H), 4.0, hot, tm * 0.5)
			4:
				star4(hd + Vector2(tipx, -r - H), 5.5, hot, tm * 0.6)
				glow_disc(hd + Vector2(tipx, -r - H), 11.0, _glo(), 0.2)
				for i in 3:
					star4(hd + Vector2(-4 + i * 5.0, -r - 8 - i * 6.0), 2.4, trim)
				c.draw_arc(hd + Vector2(0, -r * 0.55), r * 1.55, PI + 0.3, TAU - 0.3, 10, hot, 2.0, true)
	else:
		ln(hd + Vector2(-r * 0.9, -r * 0.55), hd + Vector2(r * 0.9, -r * 0.6), hot, 2.6)
		match rank:
			0: horns(hd + Vector2(0, -3), r, 8.0)
			1:
				horns(hd + Vector2(0, -3), r, 10.0)
			2:
				_shield_horn(hd + Vector2(-r * 0.7, -r * 0.7), -1.0, 18.0, 1.1, 4.2)
				_shield_horn(hd + Vector2(r * 0.6, -r * 0.8), 1.0, 18.0, 1.1, 4.2)
			3:
				crown_pts(hd + Vector2(0, -r * 0.62), r * 0.9, 8.0, 4, mt_d)
				_shield_horn(hd + Vector2(-r * 0.7, -r * 0.7), -1.0, 22.0, 1.2, 4.6)
				_shield_horn(hd + Vector2(r * 0.6, -r * 0.8), 1.0, 22.0, 1.2, 4.6)
			4:
				_shield_horn(hd + Vector2(-r * 0.7, -r * 0.7), -1.0, 24.0, 1.3, 4.8)
				_shield_horn(hd + Vector2(r * 0.6, -r * 0.8), 1.0, 24.0, 1.3, 4.8)

func _staff_head(top: Vector2, d: Vector2, orb_r: float, orb_c: Color):
	## Everything that sits on the staff: orb, cradle, crystal, skull, brazier, claw.
	var e = is_enemy()
	var nrm = Vector2(-d.y, d.x)
	if not e:
		match rank:
			0:
				c.draw_circle(top, orb_r + 3.0 + charge * 4.0, Color(orb_c.r, orb_c.g, orb_c.b, 0.22 * ink.a))
				dot(top, orb_r, orb_c)
			1:
				c.draw_arc(top - d * 2.0, 7.0, atan2(d.y, d.x) + 0.8, atan2(d.y, d.x) + TAU - 0.8, 10, ink, 5.2, true)
				c.draw_arc(top - d * 2.0, 7.0, atan2(d.y, d.x) + 0.8, atan2(d.y, d.x) + TAU - 0.8, 10, mt, 3.0, true)
				glow_disc(top, orb_r + 4.0 + charge * 5.0, orb_c, 0.22)
				dot(top, orb_r, orb_c)
			2:
				ln(top - d * 6.0 + nrm * 6.0, top + d * 4.0 + nrm * 7.0, mt, 2.6)
				ln(top - d * 6.0 - nrm * 6.0, top + d * 4.0 - nrm * 7.0, mt, 2.6)
				glow_disc(top + d * 4.0, 14.0 + charge * 6.0, orb_c, 0.22)
				pl([top + d * 14.0, top + nrm * 5.5 + d * 3.0, top - d * 3.0, top - nrm * 5.5 + d * 3.0], orb_c, 1.6)
				ln(top + d * 11.0, top - d * 1.0, Color(1, 1, 1, 0.7 * ink.a), 1.4)
			3:
				for s in [-1.0, 1.0]:
					pl([top - d * 4.0, top + nrm * s * 13.0 + d * 8.0, top + nrm * s * 5.0 + d * 1.0], trim, 1.4)
				glow_disc(top + d * 6.0, 17.0 + charge * 7.0, orb_c, 0.24)
				gem(top + d * 6.0, orb_r + 1.0, orb_c)
			_:
				glow_disc(top + d * 6.0, 24.0 + charge * 8.0, orb_c, 0.22)
				for s in [-1.0, 1.0]:
					pl([top - d * 5.0, top + nrm * s * 17.0 + d * 10.0, top + nrm * s * 6.0 + d * 1.0], trim, 1.4)
				dot(top + d * 7.0, orb_r + 2.5, orb_c)
				star4(top + d * 7.0, orb_r + 1.0, Color(1, 1, 1, 0.9 * ink.a), tm * 1.5)
				c.draw_arc(top + d * 7.0, orb_r + 8.0, tm * 2.0, tm * 2.0 + 4.2, 10, trim, 2.0, true)
	else:
		match rank:
			0:
				pl([top + Vector2(-7, 2), top + Vector2(-9, -8), top + Vector2(9, -8), top + Vector2(7, 2)], STEEL_D, 1.6)
				flame(top + Vector2(0, -6), 10.0 + charge * 8.0, 11.0, RUST)
				flame(top + Vector2(0, -6), 6.0 + charge * 5.0, 6.0, EMBER, 2.0)
			1:
				pl([top + Vector2(-6, 2), top + Vector2(-7, -7), top + Vector2(0, -10), top + Vector2(7, -7), top + Vector2(6, 2)], BONE, 1.6)
				c.draw_circle(top + Vector2(-2.5, -4), 1.8, ink)
				c.draw_circle(top + Vector2(2.5, -4), 1.8, ink)
				flame(top + Vector2(0, -9), 11.0 + charge * 8.0, 9.0, hot)
			2:
				pl([top + Vector2(-7, 2), top + Vector2(-9, -8), top + Vector2(9, -8), top + Vector2(7, 2)], mt_d, 1.6)
				for k in [-6.0, 0.0, 6.0]:
					ln(top + Vector2(k, -8), top + Vector2(k * 1.5, -17), mt_d, 2.2)
				flame(top + Vector2(0, -6), 15.0 + charge * 8.0, 13.0, RUST)
				flame(top + Vector2(0, -6), 10.0 + charge * 5.0, 8.0, hot, 2.0)
			3:
				_shield_horn(top + Vector2(-2, 2), -1.0, 16.0, 1.4, 4.0)
				_shield_horn(top + Vector2(2, 2), 1.0, 16.0, 1.4, 4.0)
				glow_disc(top + Vector2(0, -8), 16.0 + charge * 6.0, _glo(), 0.22)
				dot(top + Vector2(0, -8), orb_r + 1.0, hot)
				flame(top + Vector2(0, -12), 12.0 + charge * 8.0, 10.0, EMBER, 1.0)
			_:
				glow_disc(top + Vector2(0, -10), 26.0 + charge * 8.0, _glo(), 0.2)
				flame(top + Vector2(0, -4), 30.0 + charge * 10.0, 18.0, RUST, 0.2)
				flame(top + Vector2(-3, -4), 22.0 + charge * 8.0, 12.0, hot, 1.4)
				flame(top + Vector2(3, -4), 14.0 + charge * 6.0, 8.0, hot, 2.6)
				c.draw_arc(top + Vector2(0, -8), 15.0, tm * 2.0, tm * 2.0 + 4.0, 10, hot, 2.4, true)

func kind_staff():
	var e = is_enemy()
	var r = 11.0
	skeleton(26.0, 22.0 + (1.0 if rank >= 3 else 0.0), r, 8.0, 0.0, 0.0)
	var rob: Color
	if not e:
		rob = [main, main, main, deep, deep][rank]
	else:
		rob = [main, main, deep, deep, deep][rank]
	_staff_back()
	arm(sh + Vector2(-2, 1), sh + Vector2(-8, 12 + sin(tm * 2.0)), rob)
	_staff_robe(rob)
	if rank >= 2:
		ln(sh + Vector2(-9, 18), sh + Vector2(10, 18), trim if not e else hot, 2.6)
		if rank == 2 or (rank == 4 and not e):
			_staff_book(sh + Vector2(-12, 21), 0.9)
	face(r)
	_staff_hat(r)
	# staff
	var h = sh + Vector2(15, 9)
	var d = Vector2.from_angle(lerp3(-1.5, -2.0, -0.55))
	var top = h + d * (46.0 + rank * 1.5)
	var bottom = h - d * 28.0
	var hh = arm(sh + Vector2(2, 1), h, rob)
	ln(bottom, top, ink, 5.0 + (1.0 if rank >= 3 else 0.0))
	ln(bottom, top, [Color("a8805a"), Color("a8805a"), mt, trim, trim][rank] if not e else [Color("a8805a"), BONE, mt_d, mt_d, mt_d][rank], 2.8 + (0.8 if rank >= 3 else 0.0))
	var orb_r = 6.0 + charge * 4.0 + sin(tm * 6.0) * 0.6 + rank * 0.5
	var orb_c = hot if not e else EMBER
	if rank == 0 and not e:
		orb_c = glow
	_staff_head(top, d, orb_r, orb_c)
	if swing > 0.2 and not low_fx:
		for i in 4:
			var a = i * 1.7 + tm * 9.0
			c.draw_circle(top + Vector2.from_angle(a) * (9.0 + swing * 6.0), 1.6, orb_c)
	# orbiting sparks
	if rank >= 2 and not low_fx and lod == 0:
		var on = [0, 0, 2, 3, 5][rank]
		var oc = top + d * 6.0
		for i in on:
			var a = tm * (2.4 if not e else 3.2) + i * TAU / on
			var op = oc + Vector2(cos(a) * 14.0, sin(a) * 6.0 - 2.0) * (1.0 + (rank - 2) * 0.25)
			if e:
				c.draw_circle(op, 2.2, hot)
			else:
				star4(op, 3.4 if rank < 4 else 3.0, trim, a)
	if rank == 4:
		motes(hd + Vector2(0, -10), 26.0, 100.0, 8, hot if not e else EMBER, 0.45 if not e else 0.8)
	hnd(hh)

# ---- Field Medic: white coat, big red cross satchel, tonic flask that is raised when healing ----------
## LEAGUE tiers: 1 Recruit paper nurse cap, cloth coat, cross satchel, glass flask | 2 Veteran brimmed cap, bronze buckles, long coat, corked flask, belt vials
##   | 3 Elite surgeon: teal cap, face mask, head mirror, tailcoat, tube backpack, retort flask | 4 Royal physician: tall mitre hat, crimson mantle, gilded cross medallion, crystal vial
##   | 5 Mythic angel of mercy: halo, wings of light, white-gold robe, floating chalice, healing motes
## CINDER tiers: 1 Recruit beaked plague mask, wide hat, venom satchel | 2 Veteran long beak, ember lens, jagged coat, vial bandolier | 3 Elite goggled crow mask, raven-feather mantle, bubbling flask
##   | 4 Royal horn-crowned plague lord, ragged cape, spiked pauldrons, bone ribs | 5 Mythic burning skull mask, ember raven wings, floating venom orbs, flaming hat
func _medic_wing(p: Vector2, ang: float, size: float, col: Color, edge: Color, n: int = 4):
	## Fan of feathers behind the shoulders: League wings of light or Cinder raven wings.
	for i in n:
		var a = ang + (i - (n - 1) * 0.5) * 0.3
		var d = Vector2.from_angle(a)
		var nr = Vector2(-d.y, d.x)
		var L = size * (0.62 + 0.38 * (1.0 - absf(i - (n - 1) * 0.5) / (n * 0.5)))
		pl([p + nr * 2.5, p + d * L * 0.6 + nr * 4.4, p + d * L, p + d * L * 0.6 - nr * 4.4, p - nr * 2.5], col, 1.3)
		ln(p, p + d * L * 0.9, edge, 1.2)

func _medic_back(coat: Color):
	var e = is_enemy()
	var at = sh + Vector2(-3, -1)
	if rank == 1:
		# Veteran: a rack of vials stands up from the pack and a bandolier crosses the coat (a new silhouette at card size)
		for i in 3:
			var vx = -14.0 + i * 4.2
			pl([sh + Vector2(vx, -8), sh + Vector2(vx + 3.2, -8), sh + Vector2(vx + 3.2, -19 - i), sh + Vector2(vx, -19 - i)], Color(0.82, 0.92, 0.9, ink.a) if not e else Color(0.6, 0.8, 0.4, ink.a), 1.2)
			c.draw_rect(Rect2(sh.x + vx, sh.y - 21 - i, 3.2, 2.4), accent)
		ln(sh + Vector2(-7, -1), hip + Vector2(8, 5), mt_d, 3.4)
	if not e:
		match rank:
			0:
				pl([sh + Vector2(-13, -7), sh + Vector2(-5, -9), sh + Vector2(-3, 15), sh + Vector2(-13, 16)], Color("9a7650"), 1.8)
				ln(sh + Vector2(-11, 0), sh + Vector2(-6, 0), RUST, 3.0)
				ln(sh + Vector2(-8.5, -3), sh + Vector2(-8.5, 4), RUST, 3.0)
			1:
				pl([sh + Vector2(-15, -8), sh + Vector2(-5, -10), sh + Vector2(-3, 17), sh + Vector2(-15, 18)], Color("9a7650"), 1.8)
				ln(sh + Vector2(-15, 2), sh + Vector2(-4, 2), mt, 3.0)
				ln(sh + Vector2(-12, -1), sh + Vector2(-7, -1), RUST, 3.0)
				ln(sh + Vector2(-9.5, -4), sh + Vector2(-9.5, 2), RUST, 3.0)
				c.draw_circle(sh + Vector2(-9, 9), 1.8, mt)
			2:
				pl([sh + Vector2(-15, -9), sh + Vector2(-5, -11), sh + Vector2(-3, 14), sh + Vector2(-15, 15)], mt, 1.8)
				ln(sh + Vector2(-10, -11), sh + Vector2(-2, -22 + sin(tm * 2.0)), mt_d, 2.4)
				ln(sh + Vector2(-13, -10), sh + Vector2(-9, -22), mt_d, 2.4)
				ln(sh + Vector2(-14, 2), sh + Vector2(-4, 2), main, 3.0)
				gem(sh + Vector2(-9, 8), 3.0, hot)
			3:
				cape(at, 24.0, 13.0, light, accent, 3.0)
				pl([sh + Vector2(-15, -9), sh + Vector2(-5, -11), sh + Vector2(-3, 14), sh + Vector2(-15, 15)], trim, 1.8)
				ln(sh + Vector2(-10, -11), sh + Vector2(-2, -23 + sin(tm * 2.0)), mt_d, 2.4)
				ln(sh + Vector2(-13, -10), sh + Vector2(-9, -23), mt_d, 2.4)
				gem(sh + Vector2(-9, 4), 3.4, accent)
			_:
				_medic_wing(sh + Vector2(-4, -4), -2.35 + sin(tm * 2.0) * 0.06, 46.0, Color(1.0, 0.97, 0.86, ink.a), trim, 5)
				_medic_wing(sh + Vector2(-4, -2), -1.6 + sin(tm * 2.0 + 1.0) * 0.06, 40.0, light, trim, 4)
	else:
		match rank:
			0:
				pl([sh + Vector2(-13, -7), sh + Vector2(-5, -9), sh + Vector2(-3, 15), sh + Vector2(-13, 16)], Color("9a7650"), 1.8)
				ln(sh + Vector2(-11, 0), sh + Vector2(-6, 0), VENOM, 3.0)
				ln(sh + Vector2(-8.5, -3), sh + Vector2(-8.5, 4), VENOM, 3.0)
			1:
				pl([sh + Vector2(-15, -8), sh + Vector2(-5, -10), sh + Vector2(-3, 17), sh + Vector2(-15, 18)], mt_d, 1.8)
				ln(sh + Vector2(-11, 0), sh + Vector2(-6, 0), VENOM, 3.0)
				ln(sh + Vector2(-8.5, -3), sh + Vector2(-8.5, 4), VENOM, 3.0)
				for k in 3:
					ln(sh + Vector2(-14 + k * 4.0, 18), sh + Vector2(-14 + k * 4.0, 23 + sin(tm * 3.0 + k)), hot, 2.4)
			2:
				pl([sh + Vector2(-15, -9), sh + Vector2(-5, -11), sh + Vector2(-3, 15), sh + Vector2(-15, 16)], mt_d, 1.8)
				for k in [-12.0, -7.0]:
					ln(sh + Vector2(k, -11), sh + Vector2(k + 3.0, -20), mt_d, 3.0)
				motes(sh + Vector2(-9, -20), 4.0, 14.0, 2, Color(0.6, 0.55, 0.55), 0.9, 2.4)
				ember_seam(sh + Vector2(-13, 6), sh + Vector2(-5, 6), 2.4, hot)
			3:
				cape(at, 22.0, 13.0, deep, hot, 3.0)
				for k in 5:
					var a = -2.9 + k * 0.5
					pf([sh + Vector2(-4, -3) + Vector2.from_angle(a - 0.12) * 6.0, sh + Vector2(-4, -3) + Vector2.from_angle(a) * (22.0 + (k % 2) * 6.0), sh + Vector2(-4, -3) + Vector2.from_angle(a + 0.12) * 6.0], mt_d if k % 2 == 0 else deep)
			_:
				_medic_wing(sh + Vector2(-4, -4), -2.45 + sin(tm * 2.5) * 0.08, 48.0, deep, hot, 5)
				_medic_wing(sh + Vector2(-4, -2), -1.65 + sin(tm * 2.5 + 1.0) * 0.08, 40.0, mt_d, hot, 4)

func _medic_head(r: float):
	var e = is_enemy()
	if not e:
		match rank:
			0:
				pl([hd + Vector2(-r - 1, -r * 0.1), hd + Vector2(-r * 0.7, -r * 1.2), hd + Vector2(r * 0.7, -r * 1.2), hd + Vector2(r + 1, -r * 0.1)], light)
				ln(hd + Vector2(0, -r * 1.0), hd + Vector2(0, -r * 0.35), RUST, 3.0)
				ln(hd + Vector2(-r * 0.35, -r * 0.7), hd + Vector2(r * 0.35, -r * 0.7), RUST, 3.0)
			1:
				pl([hd + Vector2(-r - 1, -r * 0.1), hd + Vector2(-r * 0.8, -r * 1.5), hd + Vector2(r * 0.8, -r * 1.5), hd + Vector2(r + 1, -r * 0.1)], light)
				pl([hd + Vector2(-r - 3, -r * 0.2), hd + Vector2(r + 5, -r * 0.2), hd + Vector2(r + 2, -r * 0.5), hd + Vector2(-r, -r * 0.5)], mt, 1.6)
				ln(hd + Vector2(0, -r * 1.35), hd + Vector2(0, -r * 0.65), RUST, 3.0)
				ln(hd + Vector2(-r * 0.35, -r * 1.0), hd + Vector2(r * 0.35, -r * 1.0), RUST, 3.0)
			2:
				pl([hd + Vector2(-r - 1.5, -r * 0.05), hd + Vector2(-r * 1.0, -r * 1.2), hd + Vector2(0, -r * 1.5), hd + Vector2(r * 1.0, -r * 1.2), hd + Vector2(r + 1.5, -r * 0.05)], main)
				pl([hd + Vector2(-r * 0.2, r * 0.15), hd + Vector2(r + 1.2, r * 0.1), hd + Vector2(r * 0.8, r * 0.9), hd + Vector2(-r * 0.3, r * 0.85)], light, 1.4)
				dot(hd + Vector2(-r * 0.15, -r * 0.7), 3.8, mt)
				c.draw_circle(hd + Vector2(-r * 0.15, -r * 0.7), 1.6, Color(1, 1, 1, 0.8 * ink.a))
			3:
				pl([hd + Vector2(-r * 0.9, -r * 0.1), hd + Vector2(-r * 0.8, -r * 1.2), hd + Vector2(-r * 0.4, -r * 2.2), hd + Vector2(r * 0.5, -r * 2.2), hd + Vector2(r * 0.8, -r * 1.2), hd + Vector2(r * 0.9, -r * 0.1)], light)
				ln(hd + Vector2(-r * 0.9, -r * 0.75), hd + Vector2(r * 0.9, -r * 0.75), accent, 3.4)
				gem(hd + Vector2(0, -r * 1.55), 3.4, trim)
				ln(hd + Vector2(0, -r * 1.95), hd + Vector2(0, -r * 1.2), trim, 2.4)
				plume(hd + Vector2(-r * 0.2, -r * 2.15), 14.0, accent, 4.0, 2.0)
			_:
				pl([hd + Vector2(-r - 1, -r * 0.1), hd + Vector2(-r * 0.7, -r * 1.2), hd + Vector2(r * 0.7, -r * 1.2), hd + Vector2(r + 1, -r * 0.1)], light)
				crown_pts(hd + Vector2(0, -r * 1.1), r * 0.7, 7.0, 3, trim)
				ln(hd + Vector2(0, -r * 1.0), hd + Vector2(0, -r * 0.35), hot, 3.0)
				ln(hd + Vector2(-r * 0.35, -r * 0.7), hd + Vector2(r * 0.35, -r * 0.7), hot, 3.0)
				glow_disc(hd + Vector2(0, -r * 2.2), 16.0, hot, 0.2)
				c.draw_arc(hd + Vector2(0, -r * 2.1), 9.0, PI, TAU, 10, ink, 5.0, true)
				c.draw_arc(hd + Vector2(0, -r * 2.1), 9.0, PI, TAU, 10, hot, 3.0, true)
				c.draw_arc(hd + Vector2(0, -r * 2.1), 9.0, 0.0, PI, 10, hot, 3.0, true)
	else:
		var bl = [2.3, 2.9, 3.0, 3.1, 2.6][rank]
		var bcol = BONE if rank < 2 or rank == 4 else mt_d
		pl([hd + Vector2(r * 0.4, -r * 0.4), hd + Vector2(r * bl, r * 0.45), hd + Vector2(r * 0.6, r * 0.5)], bcol, 1.8)
		if rank == 4:
			pl([hd + Vector2(-r * 0.9, -r * 0.3), hd + Vector2(-r * 0.8, -r * 1.0), hd + Vector2(r * 0.8, -r * 1.0), hd + Vector2(r * 1.0, -r * 0.3), hd + Vector2(r * 0.6, r * 0.6), hd + Vector2(-r * 0.4, r * 0.6)], BONE, 1.6)
			pl([hd + Vector2(r * 0.4, -r * 0.4), hd + Vector2(r * 2.6, r * 0.45), hd + Vector2(r * 0.6, r * 0.5)], BONE, 1.6)
			c.draw_circle(hd + Vector2(r * 0.4, -r * 0.1), 3.2, hot)
			c.draw_circle(hd + Vector2(-r * 0.3, -r * 0.1), 2.6, hot)
		var bw = [1.7, 1.7, 1.8, 1.9, 1.9][rank]
		var hh = [0.9, 0.9, 1.2, 1.4, 1.6][rank]
		pl([hd + Vector2(-r * bw, -r * 0.35), hd + Vector2(r * bw, -r * 0.35), hd + Vector2(r * 0.8, -r * 0.9), hd + Vector2(-r * 0.8, -r * 0.9)], deep)
		pl([hd + Vector2(-r * 0.7, -r * 0.9), hd + Vector2(-r * 0.4, -r * (0.9 + hh)), hd + Vector2(r * 0.5, -r * (0.9 + hh)), hd + Vector2(r * 0.7, -r * 0.9)], deep)
		if rank >= 1:
			ln(hd + Vector2(-r * 0.75, -r * 1.0), hd + Vector2(r * 0.75, -r * 1.0), hot, 2.6)
		var lens = [2.6, 3.0, 4.2, 4.2, 4.0][rank]
		if rank != 4:
			c.draw_circle(hd + Vector2(r * 0.35, -r * 0.1), lens, hot if rank >= 1 else EMBER)
		if rank >= 2:
			c.draw_circle(hd + Vector2(-r * 0.3, -r * 0.1), lens - 0.6, hot)
		match rank:
			2:
				pf([hd + Vector2(-r * 1.7, -r * 0.35), hd + Vector2(-r * 2.3, -r * 0.9), hd + Vector2(-r * 1.1, -r * 0.45)], deep)
			3:
				crown_pts(hd + Vector2(0, -r * (0.9 + hh)), r * 0.6, 9.0, 3, mt_d)
				_shield_horn(hd + Vector2(-r * 0.7, -r * 0.95), -1.0, 17.0, 1.1, 4.0)
				_shield_horn(hd + Vector2(r * 0.6, -r * 1.0), 1.0, 17.0, 1.1, 4.0)
			4:
				flame(hd + Vector2(0, -r * (0.9 + hh)), 16.0, 12.0, hot, 0.7)
				flame(hd + Vector2(0, -r * (0.9 + hh)), 8.0, 6.0, hot, 1.9)

func kind_medic():
	var e = is_enemy()
	var r = 11.0
	skeleton(28.0, 23.0 + (1.0 if rank >= 3 else 0.0), r, 10.0)
	var coat = light if not e else deep
	_medic_back(coat)
	var sleeve = coat if rank < 2 or e else (main if rank == 2 else (light if rank == 4 else coat))
	arm(sh + Vector2(-2, 1), sh + Vector2(-8 - sin(ph) * 4.0 * mv, 12), sleeve)
	legs()
	# coat body with a hem that lengthens and splits with rank
	var dl = [7.0, 9.0, 11.0, 12.0, 14.0][rank]
	var pts = [sh + Vector2(-8, 0), sh + Vector2(8, 0), hip + Vector2(13 + rank * 0.5, dl)]
	if e and rank >= 1:
		for i in range(1, 5):
			pts.append(hip + Vector2(13 + rank * 0.5 - i * (26.0 + rank) / 5.0, dl + (4.0 if i % 2 == 1 else -1.0)))
		pts.append(hip + Vector2(-13 - rank * 0.5, dl))
	elif rank >= 2:
		pts.append(hip + Vector2(0, dl - 3.0))
		pts.append(hip + Vector2(-13 - rank * 0.5, dl + 4.0))
	else:
		pts.append(hip + Vector2(-13, dl))
	pl(pts, coat)
	ln(hip + Vector2(-12, dl - 1), hip + Vector2(12, dl - 1), trim if e or rank != 0 else main, 3.0)
	if not e:
		match rank:
			0, 1, 2:
				ln(sh + Vector2(2, 4), sh + Vector2(2, 17), RUST, 4.2)
				ln(sh + Vector2(-3.5, 10.5), sh + Vector2(7.5, 10.5), RUST, 4.2)
				if rank >= 1:
					for k in 2:
						pf([hip + Vector2(-9 + k * 17.0, -4), hip + Vector2(-5 + k * 17.0, -4), hip + Vector2(-5 + k * 17.0, 3), hip + Vector2(-9 + k * 17.0, 3)], mt)
				if rank == 2:
					ln(sh + Vector2(-7, 2), sh + Vector2(5, 20), mt, 2.6)
					for k in 3:
						c.draw_circle(sh + Vector2(-5 + k * 3.8, 5 + k * 5.4), 2.2, hot)
			3:
				dot(sh + Vector2(2, 10), 8.0, trim)
				ln(sh + Vector2(2, 5), sh + Vector2(2, 15), accent, 4.0)
				ln(sh + Vector2(-3, 10), sh + Vector2(7, 10), accent, 4.0)
			_:
				dot(sh + Vector2(2, 10), 8.4, trim)
				ln(sh + Vector2(2, 4.5), sh + Vector2(2, 15.5), hot, 4.4)
				ln(sh + Vector2(-3.5, 10), sh + Vector2(7.5, 10), hot, 4.4)
				glow_disc(sh + Vector2(2, 10), 15.0, hot, 0.2)
				ln(hip + Vector2(-13, 2), hip + Vector2(13, 2), trim, 2.2)
		if rank >= 3:
			# mantle: crimson shoulder cape falls over both shoulders
			pl([sh + Vector2(-10, -1), sh + Vector2(10, -1), sh + Vector2(13, 8), sh + Vector2(0, 5), sh + Vector2(-13, 8)], accent if rank == 3 else deep, 1.6)
			ln(sh + Vector2(-12, 7), sh + Vector2(12, 7), trim, 2.2)
	else:
		match rank:
			1:
				ln(sh + Vector2(-3, 2), sh + Vector2(5, 16), BONE, 2.2)
				ln(sh + Vector2(5, 2), sh + Vector2(-3, 16), BONE, 2.2)
			2:
				ln(sh + Vector2(-7, 2), sh + Vector2(6, 20), mt_d, 3.0)
				for k in 3:
					var vp = sh + Vector2(-4 + k * 3.8, 6 + k * 5.0)
					pl([vp + Vector2(-1.8, -3), vp + Vector2(1.8, -3), vp + Vector2(1.8, 3), vp + Vector2(-1.8, 3)], VENOM, 1.0)
			3:
				ln(sh + Vector2(-8, 4), sh + Vector2(8, 4), BONE, 2.6)
				ln(sh + Vector2(-8, 10), sh + Vector2(8, 10), BONE, 2.6)
				ln(sh + Vector2(-7, 16), sh + Vector2(7, 16), BONE, 2.6)
				ln(sh + Vector2(0, 2), sh + Vector2(0, 17), BONE, 2.4)
			4:
				ember_seam(sh + Vector2(-7, 4), sh + Vector2(7, 4), 2.6, hot)
				ember_seam(sh + Vector2(-7, 10), sh + Vector2(7, 10), 2.6, hot)
				ember_seam(sh + Vector2(-6, 16), sh + Vector2(6, 16), 2.6, hot)
				ember_seam(sh + Vector2(0, 2), sh + Vector2(0, 17), 2.6, hot)
		if rank >= 3:
			_shield_pauld(sh + Vector2(-7, 0), 5.5, mt_d, hot, 3)
			_shield_pauld(sh + Vector2(7, -1), 5.5, mt_d, hot, 3 if rank == 4 else 2)
	face(r)
	_medic_head(r)
	# flask arm
	var lift = maxf(sw, 0.0) * (1.0 - clampf(rec * 1.3, 0.0, 1.0))
	var hx = 15.0 + lift * 3.0
	var hy = 8.0 - lift * 24.0 - charge * 4.0
	var h = arm(sh + Vector2(2, 1), sh + Vector2(hx, hy), sleeve)
	var fl = h + Vector2(4, -7)
	var liq = glow if not e else VENOM
	var ac = Color(1, 1, 1, 0.8 * ink.a)
	if not e:
		match rank:
			0:
				c.draw_circle(fl, 6.6, ink)
				c.draw_circle(fl, 5.0, ac)
				c.draw_circle(fl + Vector2(0, 1.5), 3.6, liq)
				pl([fl + Vector2(-2, -4), fl + Vector2(-1.4, -9), fl + Vector2(1.4, -9), fl + Vector2(2, -4)], ac, 1.4)
			1:
				c.draw_circle(fl, 7.4, ink)
				c.draw_circle(fl, 5.8, ac)
				c.draw_circle(fl + Vector2(0, 1.5), 4.3, hot)
				pl([fl + Vector2(-2.4, -5), fl + Vector2(-1.8, -9), fl + Vector2(1.8, -9), fl + Vector2(2.4, -5)], mt, 1.4)
				pf([fl + Vector2(-1.5, -9), fl + Vector2(1.5, -9), fl + Vector2(1.0, -12), fl + Vector2(-1.0, -12)], Color("9a7650"))
			2:
				pl([fl + Vector2(-2, -11), fl + Vector2(2, -11), fl + Vector2(2, -4), fl + Vector2(7, 5), fl + Vector2(-7, 5), fl + Vector2(-2, -4)], ac, 1.6)
				pf([fl + Vector2(-4.5, 1), fl + Vector2(4.5, 1), fl + Vector2(6, 4.2), fl + Vector2(-6, 4.2)], hot)
				ln(fl + Vector2(-2, -11), fl + Vector2(2, -11), mt, 3.0)
			3:
				glow_disc(fl, 12.0, hot, 0.18)
				pl([fl + Vector2(0, -8), fl + Vector2(5, 0), fl + Vector2(0, 8), fl + Vector2(-5, 0)], hot, 1.6)
				ln(fl + Vector2(-1.5, -6), fl + Vector2(-3, -1), Color(1, 1, 1, 0.8 * ink.a), 1.4)
				pf([fl + Vector2(-2.5, -9), fl + Vector2(2.5, -9), fl + Vector2(2, -12), fl + Vector2(-2, -12)], trim)
			_:
				glow_disc(fl + Vector2(0, -3), 20.0 + lift * 6.0, hot, 0.2)
				pl([fl + Vector2(-7, -6), fl + Vector2(7, -6), fl + Vector2(5, 1), fl + Vector2(1.5, 4), fl + Vector2(1.5, 8), fl + Vector2(5, 10), fl + Vector2(-5, 10), fl + Vector2(-1.5, 8), fl + Vector2(-1.5, 4), fl + Vector2(-5, 1)], trim, 1.6)
				pf([fl + Vector2(-5.5, -5), fl + Vector2(5.5, -5), fl + Vector2(4, -1), fl + Vector2(-4, -1)], hot)
				star4(fl + Vector2(0, -13 + sin(tm * 3.0) * 1.5), 4.0, hot, tm)
	else:
		match rank:
			0:
				c.draw_circle(fl, 6.6, ink)
				c.draw_circle(fl, 5.0, ac)
				c.draw_circle(fl + Vector2(0, 1.5), 3.6, liq)
				pl([fl + Vector2(-2, -4), fl + Vector2(-1.4, -9), fl + Vector2(1.4, -9), fl + Vector2(2, -4)], ac, 1.4)
			1:
				c.draw_circle(fl, 7.2, ink)
				c.draw_circle(fl, 5.6, ac)
				c.draw_circle(fl + Vector2(0, 1.5), 4.2, liq)
				pl([fl + Vector2(-2, -5), fl + Vector2(-1.4, -9), fl + Vector2(1.4, -9), fl + Vector2(2, -5)], BONE, 1.4)
				c.draw_circle(fl + Vector2(-1.5, 0), 1.2, hot)
			2:
				for k in [-5.0, 5.0]:
					c.draw_circle(fl + Vector2(k, 1), 5.0, ink)
					c.draw_circle(fl + Vector2(k, 1), 3.6, ac)
					c.draw_circle(fl + Vector2(k, 2), 2.6, liq)
				ln(fl + Vector2(-5, -5), fl + Vector2(5, -5), BONE, 2.4)
			3:
				glow_disc(fl, 14.0, VENOM, 0.2)
				c.draw_circle(fl, 8.6, ink)
				c.draw_circle(fl, 7.0, ac)
				c.draw_circle(fl + Vector2(0, 2), 5.4, liq)
				pl([fl + Vector2(-2.4, -6), fl + Vector2(-1.8, -11), fl + Vector2(1.8, -11), fl + Vector2(2.4, -6)], BONE, 1.4)
				if not low_fx and lod == 0:
					for k in 3:
						var t = fposmod(tm * 1.1 + k * 0.33, 1.0)
						c.draw_circle(fl + Vector2(sin(k * 2.0 + tm) * 2.5, 3 - t * 10.0), 1.4, VENOM)
			_:
				glow_disc(fl + Vector2(0, -3), 22.0, VENOM, 0.22)
				c.draw_circle(fl, 8.8, ink)
				c.draw_circle(fl, 7.2, ac)
				c.draw_circle(fl + Vector2(0, 2), 5.6, liq)
				flame(fl + Vector2(0, -8), 12.0, 8.0, hot, 0.4)
				if not low_fx and lod == 0:
					for k in 3:
						var a = tm * 2.0 + k * TAU / 3.0
						c.draw_circle(fl + Vector2(cos(a) * 13.0, -4 + sin(a) * 6.0), 2.6, VENOM)
	if lift > 0.3 and not low_fx:
		for i in 3:
			var a = tm * 6.0 + i * 2.1
			c.draw_circle(fl + Vector2(cos(a) * 9.0, -6 + sin(a) * 4.0), 1.5, glow)
	if rank == 4 and not low_fx:
		motes(sh + Vector2(0, -6), 24.0, 90.0, 7, hot if not e else EMBER, 0.5 if not e else 0.8)
	hnd(h)

# ---- Boomwright: round, goggled bomb-thrower with bandolier and a lit fuse -----------------------------
## LEAGUE tiers: 1 Recruit leather cap and goggles, dynamite pack, plain ink bomb | 2 Veteran brass goggles, ear flaps, mini-bomb bandolier, banded bomb
##   | 3 Elite steel helm with blue lenses, powder-keg pack, steel-banded bomb, belt bombs | 4 Royal crimson jacket, gold epaulettes, plumed shako, rocket pack, crowned gilded bomb
##   | 5 Mythic starlit jacket, star-crowned hat, firework rack, glowing star-burst bomb, sparks
## CINDER tiers: 1 Recruit horned cap, pot-bomb with a glowing crack | 2 Veteran spiked bomb, skull-pot bandolier, burning fuses | 3 Elite iron pot-helm, molten seam bomb, cask pack, spiked pauldrons
##   | 4 Royal horn crown with fuse braid, ragged cape, magma bomb, bomb-net pack | 5 Mythic cracked volcano body, flaming head, meteor bomb with a flame trail, embers
func _bomb_mini(p: Vector2, col: Color, spark: Color = RUST):
	c.draw_circle(p, 3.8, ink)
	c.draw_circle(p, 2.5, col)
	c.draw_rect(Rect2(p.x - 0.8, p.y - 5.4, 1.6, 2.4), spark)

func _bomb_back():
	var e = is_enemy()
	var at = sh + Vector2(-3, -1)
	var wood = Color("9a7650")
	if not e:
		match rank:
			0:
				pl([sh + Vector2(-17, -3), sh + Vector2(-8, -6), sh + Vector2(-6, 14), sh + Vector2(-17, 16)], wood, 1.8)
				for i in 3:
					ln(sh + Vector2(-15 + i * 3.2, -5 + i * 0.3), sh + Vector2(-14.5 + i * 3.2, -13 + i * 0.3), RUST, 3.0)
			1:
				pl([sh + Vector2(-19, -3), sh + Vector2(-8, -6), sh + Vector2(-6, 16), sh + Vector2(-19, 18)], wood, 1.8)
				ln(sh + Vector2(-19, 5), sh + Vector2(-7, 4), mt, 3.0)
				for i in 5:
					ln(sh + Vector2(-17.5 + i * 2.6, -5 + i * 0.2), sh + Vector2(-17 + i * 2.6, -14 + i * 0.2), RUST, 2.4)
			2:
				pl([sh + Vector2(-19, -2), sh + Vector2(-11, -5), sh + Vector2(-7, -1), sh + Vector2(-6, 14), sh + Vector2(-11, 18), sh + Vector2(-19, 15)], wood, 1.8)
				ln(sh + Vector2(-19, 2), sh + Vector2(-6, 2), mt, 2.6)
				ln(sh + Vector2(-19, 11), sh + Vector2(-6, 11), mt, 2.6)
				ln(sh + Vector2(-13, -5), sh + Vector2(-16, -14), ink, 1.6)
				star4(sh + Vector2(-16 + sin(tm * 20.0), -15), 3.4 + charge * 2.0, EMBER, tm * 8.0)
			3:
				pl([sh + Vector2(-22, -4), sh + Vector2(-17, 0), sh + Vector2(-8, -9), sh + Vector2(-5, -4), sh + Vector2(-15, 18)], mt, 1.8)
				ln(sh + Vector2(-20, -3), sh + Vector2(-9, -10), mt_d, 4.0)
				ln(sh + Vector2(-13, 2), sh + Vector2(-8, -5), hot, 2.0)
				_bomb_mini(sh + Vector2(-12, 15), trim)
			_:
				cape(at, 30.0, 15.0, deep, trim, 4.0)
				pl([sh + Vector2(-17, -2), sh + Vector2(-7, -4), sh + Vector2(-6, 14), sh + Vector2(-17, 15)], mt, 1.8)
				for i in 4:
					var a = -2.35 + i * 0.42
					var base = sh + Vector2(-12, -3)
					ln(base, base + Vector2.from_angle(a) * 20.0, wood, 2.2)
					star4(base + Vector2.from_angle(a) * 22.0 + Vector2(sin(tm * 12.0 + i), 0), 3.6, hot if i % 2 == 0 else trim, tm * 4.0 + i)
				glow_disc(sh + Vector2(-14, -16), 20.0, hot, 0.14)
	else:
		match rank:
			0:
				pl([sh + Vector2(-17, -3), sh + Vector2(-8, -6), sh + Vector2(-6, 14), sh + Vector2(-17, 16)], deep, 1.8)
				for i in 3:
					ln(sh + Vector2(-15 + i * 3.2, -5 + i * 0.3), sh + Vector2(-14.5 + i * 3.2, -13 + i * 0.3), RUST, 3.0)
			1:
				pl([sh + Vector2(-19, -3), sh + Vector2(-8, -6), sh + Vector2(-6, 16), sh + Vector2(-19, 18)], mt_d, 1.8)
				for i in 4:
					ln(sh + Vector2(-17 + i * 3.0, -5), sh + Vector2(-16 + i * 3.0, -13), RUST, 2.6)
					ln(sh + Vector2(-16 + i * 3.0, -13), sh + Vector2(-17 + i * 3.0, -17 - sin(tm * 9.0 + i)), hot, 1.6)
			2:
				pl([sh + Vector2(-20, -2), sh + Vector2(-8, -3), sh + Vector2(-6, 16), sh + Vector2(-20, 18)], mt_d, 1.8)
				ln(sh + Vector2(-20, 3), sh + Vector2(-7, 3), ink, 2.4)
				ln(sh + Vector2(-20, 11), sh + Vector2(-7, 11), ink, 2.4)
				for i in 3:
					pf([sh + Vector2(-20, 0 + i * 6), sh + Vector2(-25, 3 + i * 6), sh + Vector2(-20, 6 + i * 6)], BONE)
				ln(sh + Vector2(-12, -2), sh + Vector2(-12, -14), mt_d, 4.0)
				motes(sh + Vector2(-12, -14), 4.0, 16.0, 3, Color(0.6, 0.55, 0.55), 0.9, 2.4)
			3:
				cape(at, 24.0, 13.0, deep, hot, 4.0)
				for k in 3:
					var bp = sh + Vector2(-17 + k * 5.0, -3 + (k % 2) * 6.0)
					c.draw_circle(bp, 5.2, ink)
					c.draw_circle(bp, 3.8, mt_d)
					c.draw_rect(Rect2(bp.x - 0.9, bp.y - 7, 1.8, 3), hot)
				ln(sh + Vector2(-21, -2), sh + Vector2(-5, 8), BONE, 2.0)
			_:
				cape(at, 32.0, 16.0, deep, hot, 4.0)
				pl([sh + Vector2(-22, -2), sh + Vector2(-8, -2), sh + Vector2(-7, 15), sh + Vector2(-22, 15)], deep, 1.8)
				flame(sh + Vector2(-15, -2), 24.0, 14.0, hot, 0.2)
				flame(sh + Vector2(-12, -2), 14.0, 9.0, hot, 1.3)
				for i in 3:
					pf([sh + Vector2(-22, 1 + i * 6), sh + Vector2(-27, 4 + i * 6), sh + Vector2(-22, 7 + i * 6)], BONE)

func _bomb_hat(r: float):
	var e = is_enemy()
	if not e:
		match rank:
			0:
				pl([hd + Vector2(-r - 1, -r * 0.1), hd + Vector2(-r * 0.6, -r * 1.2), hd + Vector2(r * 0.8, -r * 1.2), hd + Vector2(r + 1, -r * 0.1)], wood_col(), 1.8)
				for gx in [-0.2, 0.55]:
					c.draw_circle(hd + Vector2(r * gx, -r * 0.62), 4.0, ink)
					c.draw_circle(hd + Vector2(r * gx, -r * 0.62), 2.6, Color("c5e4ee"))
			1:
				pl([hd + Vector2(-r - 1, r * 0.5), hd + Vector2(-r - 1, -r * 0.2), hd + Vector2(-r * 0.6, -r * 1.25), hd + Vector2(r * 0.8, -r * 1.25), hd + Vector2(r + 1, -r * 0.1)], wood_col(), 1.8)
				ln(hd + Vector2(-r * 0.2, -r * 0.1), hd + Vector2(-r - 3, r * 0.5), wood_col().darkened(0.2), 4.0)
				for gx in [-0.2, 0.55]:
					c.draw_circle(hd + Vector2(r * gx, -r * 0.65), 5.0, mt)
					c.draw_circle(hd + Vector2(r * gx, -r * 0.65), 3.4, hot)
				ln(hd + Vector2(-r * 0.95, -r * 0.4), hd + Vector2(r * 0.95, -r * 0.4), mt, 2.0)
			2:
				pl([hd + Vector2(-r - 1.5, r * 0.3), hd + Vector2(-r - 1.5, -r * 0.3), hd + Vector2(-r * 0.6, -r * 1.3), hd + Vector2(r * 0.8, -r * 1.3), hd + Vector2(r + 1.5, -r * 0.2), hd + Vector2(r + 1.5, r * 0.3)], mt, 1.8)
				ln(hd + Vector2(0, -r * 1.3), hd + Vector2(0, -r * 0.2), mt_d, 3.0)
				for gx in [-0.2, 0.6]:
					c.draw_circle(hd + Vector2(r * gx, -r * 0.5), 5.2, ink)
					c.draw_circle(hd + Vector2(r * gx, -r * 0.5), 3.8, hot)
					c.draw_circle(hd + Vector2(r * gx - 1, -r * 0.5 - 1), 1.2, Color(1, 1, 1, 0.8 * ink.a))
			3:
				pl([hd + Vector2(-r * 0.95, -r * 0.1), hd + Vector2(-r * 0.8, -r * 1.9), hd + Vector2(r * 0.8, -r * 1.9), hd + Vector2(r * 1.0, -r * 0.1)], accent, 1.8)
				ln(hd + Vector2(-r * 0.9, -r * 0.4), hd + Vector2(r * 0.95, -r * 0.4), trim, 3.0)
				pl([hd + Vector2(-r * 0.95, -r * 1.9), hd + Vector2(r * 1.1, -r * 1.9), hd + Vector2(r * 0.8, -r * 1.55), hd + Vector2(-r * 0.8, -r * 1.55)], trim, 1.4)
				for gx in [-0.1, 0.65]:
					c.draw_circle(hd + Vector2(r * gx, -r * 0.85), 4.6, trim)
					c.draw_circle(hd + Vector2(r * gx, -r * 0.85), 3.2, hot)
				plume(hd + Vector2(-r * 0.2, -r * 1.9), 16.0, trim, 4.0, 3.0)
			_:
				pl([hd + Vector2(-r * 1.0, -r * 0.1), hd + Vector2(-r * 0.8, -r * 2.0), hd + Vector2(r * 0.8, -r * 2.0), hd + Vector2(r * 1.05, -r * 0.1)], deep, 1.8)
				ln(hd + Vector2(-r * 0.95, -r * 0.4), hd + Vector2(r * 1.0, -r * 0.4), trim, 3.0)
				crown_pts(hd + Vector2(0, -r * 2.0), r * 0.85, 6.0, 4, trim)
				star4(hd + Vector2(0, -r * 2.0 - 11.0), 6.0, hot, tm * 0.8)
				glow_disc(hd + Vector2(0, -r * 2.0 - 11.0), 12.0, hot, 0.2)
				for gx in [-0.1, 0.65]:
					c.draw_circle(hd + Vector2(r * gx, -r * 0.85), 4.8, trim)
					c.draw_circle(hd + Vector2(r * gx, -r * 0.85), 3.4, hot)
				plume(hd + Vector2(-r * 0.2, -r * 2.0), 20.0, hot, 4.0, 3.0)
	else:
		match rank:
			0:
				pl([hd + Vector2(-r * 1.1, -r * 0.1), hd + Vector2(-r * 0.6, -r * 1.2), hd + Vector2(r * 0.8, -r * 1.2), hd + Vector2(r * 1.1, -r * 0.1)], deep, 1.8)
				horns(hd, r, 9.0)
			1:
				pl([hd + Vector2(-r * 1.1, -r * 0.1), hd + Vector2(-r * 0.6, -r * 1.2), hd + Vector2(r * 0.8, -r * 1.2), hd + Vector2(r * 1.1, -r * 0.1)], deep, 1.8)
				ln(hd + Vector2(-r * 1.05, -r * 0.3), hd + Vector2(r * 1.05, -r * 0.3), mt, 3.0)
				ln(hd + Vector2(0, -r * 0.6), hd + Vector2(r * 0.9, -r * 0.55), hot, 2.6)
				_shield_horn(hd + Vector2(-r * 0.4, -r * 1.0), -1.0, 14.0, 0.9)
				_shield_horn(hd + Vector2(r * 0.3, -r * 1.1), 1.0, 14.0, 0.9)
			2:
				pl([hd + Vector2(-r * 1.15, r * 0.3), hd + Vector2(-r * 1.1, -r * 0.3), hd + Vector2(-r * 0.6, -r * 1.3), hd + Vector2(r * 0.8, -r * 1.3), hd + Vector2(r * 1.15, -r * 0.2), hd + Vector2(r * 1.1, r * 0.3)], mt_d, 1.8)
				for gx in [-0.2, 0.6]:
					c.draw_circle(hd + Vector2(r * gx, -r * 0.45), 4.8, ink)
					c.draw_circle(hd + Vector2(r * gx, -r * 0.45), 3.4, hot)
				_shield_horn(hd + Vector2(-r * 0.5, -r * 1.05), -1.0, 19.0, 1.1, 4.4)
				_shield_horn(hd + Vector2(r * 0.4, -r * 1.15), 1.0, 19.0, 1.1, 4.4)
			3:
				pl([hd + Vector2(-r * 1.15, r * 0.3), hd + Vector2(-r * 1.1, -r * 0.3), hd + Vector2(-r * 0.6, -r * 1.3), hd + Vector2(r * 0.8, -r * 1.3), hd + Vector2(r * 1.15, -r * 0.2), hd + Vector2(r * 1.1, r * 0.3)], deep, 1.8)
				for gx in [-0.2, 0.6]:
					c.draw_circle(hd + Vector2(r * gx, -r * 0.45), 4.8, ink)
					c.draw_circle(hd + Vector2(r * gx, -r * 0.45), 3.4, hot)
				crown_pts(hd + Vector2(0, -r * 1.25), r * 0.8, 9.0, 3, mt_d)
				_shield_horn(hd + Vector2(-r * 0.5, -r * 1.05), -1.0, 23.0, 1.2, 4.8)
				_shield_horn(hd + Vector2(r * 0.4, -r * 1.15), 1.0, 23.0, 1.2, 4.8)
				var tl = hd + Vector2(-r * 1.1, -r * 0.2)
				for k in 4:
					ln(tl + Vector2(-k * 3.0, k * 3.5), tl + Vector2(-(k + 1) * 3.0 + sin(tm * 5.0 + k) * 1.5, (k + 1) * 3.5), BONE, 1.8)
			_:
				pl([hd + Vector2(-r * 1.15, r * 0.3), hd + Vector2(-r * 1.1, -r * 0.3), hd + Vector2(-r * 0.6, -r * 1.3), hd + Vector2(r * 0.8, -r * 1.3), hd + Vector2(r * 1.15, -r * 0.2), hd + Vector2(r * 1.1, r * 0.3)], deep, 1.8)
				for gx in [-0.2, 0.6]:
					c.draw_circle(hd + Vector2(r * gx, -r * 0.45), 5.0, hot)
					c.draw_circle(hd + Vector2(r * gx, -r * 0.45), 2.6, CREAM)
				glow_disc(hd + Vector2(0, -r * 1.3), 20.0, EMBER, 0.2)
				flame(hd + Vector2(0, -r * 1.25), 20.0, 14.0, hot, 0.6)
				flame(hd + Vector2(0, -r * 1.25), 9.0, 7.0, hot, 1.8)
				_shield_horn(hd + Vector2(-r * 0.5, -r * 1.05), -1.0, 26.0, 1.3, 5.0)
				_shield_horn(hd + Vector2(r * 0.4, -r * 1.15), 1.0, 26.0, 1.3, 5.0)

func wood_col() -> Color:
	return Color("9a7650") if not is_enemy() else deep

func _bomb_ball(bp: Vector2, br: float):
	## The thrown bomb, one design per tier.
	var e = is_enemy()
	if not e:
		match rank:
			0:
				dot(bp, br, ink)
				c.draw_circle(bp + Vector2(-3, -3), 3.0, Color(1, 1, 1, 0.35 * ink.a))
			1:
				dot(bp, br, ink)
				ln(bp + Vector2(-br, 0), bp + Vector2(br, 0), mt, 3.0)
				c.draw_circle(bp + Vector2(-3, -4), 2.6, Color(1, 1, 1, 0.35 * ink.a))
			2:
				dot(bp, br, mt_d)
				ln(bp + Vector2(-br, 0), bp + Vector2(br, 0), mt, 3.0)
				ln(bp + Vector2(0, -br), bp + Vector2(0, br), mt, 3.0)
				c.draw_circle(bp + Vector2(-3, -4), 2.6, Color(1, 1, 1, 0.45 * ink.a))
				c.draw_circle(bp, 2.4, hot)
			3:
				dot(bp, br, accent)
				ln(bp + Vector2(-br, -2), bp + Vector2(br, -2), trim, 3.0)
				ln(bp + Vector2(-br * 0.8, 4), bp + Vector2(br * 0.8, 4), trim, 3.0)
				c.draw_circle(bp + Vector2(-3, -4), 2.6, Color(1, 1, 1, 0.45 * ink.a))
				crown_pts(bp + Vector2(0, -br + 1.0), 4.5, 5.0, 3, trim)
			_:
				glow_disc(bp, 20.0 + charge * 6.0, hot, 0.22)
				pl(star_pts(bp, br + 6.0, br * 0.62, 8, tm * 0.7), trim, 1.6)
				dot(bp, br * 0.7, hot)
				c.draw_circle(bp + Vector2(-2, -3), 2.6, Color(1, 1, 1, 0.8 * ink.a))
	else:
		match rank:
			0:
				dot(bp, br, deep)
				ln(bp + Vector2(-5, 0), bp + Vector2(2, 4), EMBER, 2.0)
				ln(bp + Vector2(2, 4), bp + Vector2(5, 9), EMBER, 1.6)
			1:
				for k in 6:
					var a = k * TAU / 6.0 + 0.3
					pf([bp + Vector2.from_angle(a - 0.28) * br, bp + Vector2.from_angle(a) * (br + 6.0), bp + Vector2.from_angle(a + 0.28) * br], BONE)
				dot(bp, br, deep)
				ln(bp + Vector2(-5, 0), bp + Vector2(2, 4), hot, 2.0)
				ln(bp + Vector2(2, 4), bp + Vector2(5, 9), hot, 1.6)
			2:
				dot(bp, br, mt_d)
				ember_seam(bp + Vector2(-br * 0.8, -2), bp + Vector2(0, 2), 2.2, hot)
				ember_seam(bp + Vector2(0, 2), bp + Vector2(br * 0.7, -3), 2.2, hot)
				ember_seam(bp + Vector2(0, 2), bp + Vector2(-2, br * 0.9), 2.2, hot)
				c.draw_arc(bp + Vector2(0, -br), 3.4, 0.0, TAU, 6, BONE, 1.6)
			3:
				glow_disc(bp, 18.0, EMBER, 0.2)
				dot(bp, br, deep)
				for a in [0.4, 1.7, 2.8, 4.0, 5.2]:
					ember_seam(bp, bp + Vector2.from_angle(a) * br * 0.9, 2.2, hot)
				c.draw_circle(bp, 3.2, CREAM)
			_:
				glow_disc(bp, 22.0 + charge * 6.0, EMBER, 0.22)
				flame(bp + Vector2(-3, -br * 0.5), 18.0, 14.0, hot, 0.2)
				dot(bp, br, Color("160c12"))
				for a in [0.3, 1.2, 2.2, 3.3, 4.2, 5.3]:
					ember_seam(bp, bp + Vector2.from_angle(a) * br * 0.92, 2.4, hot)
				c.draw_circle(bp, 3.6, CREAM)

func kind_bomb():
	var e = is_enemy()
	var r = 11.5
	skeleton(22.0, 17.0, r, 9.0, 0.0, 1.0)
	_bomb_back()
	var bcol: Color
	if not e:
		bcol = [main, main, main, accent, deep][rank]
	else:
		bcol = [main, main, deep, deep, Color("2a1219")][rank]
	var arm_c = bcol
	arm(sh + Vector2(-2, 1), sh + Vector2(-8 - sin(ph) * 4.0 * mv, 11), arm_c)
	legs(6.0)
	var bc = hip + Vector2(1, -10)
	dot(bc, 16.0 + rank * 0.8, bcol)
	if e and rank == 4:
		for a in [0.5, 1.4, 2.5, 3.6, 4.7]:
			ember_seam(bc, bc + Vector2.from_angle(a) * 15.0, 2.4, hot)
	if e and rank == 3:
		ember_seam(bc + Vector2(-8, 6), bc + Vector2(-3, 11), 2.2, hot)
	# bandolier
	ln(sh + Vector2(-8, -1), hip + Vector2(9, 8), ink, 4.6)
	ln(sh + Vector2(-8, -1), hip + Vector2(9, 8), (accent if not e else (mt_d if rank >= 1 else accent)) if not (rank >= 3 and not e) else trim, 2.6)
	var nb = [3, 3, 4, 4, 4][rank]
	for i in nb:
		var p = sh + Vector2(-5, 2).lerp(Vector2(7, 14), i * (1.0 / nb) + 0.1)
		if not e:
			match rank:
				0:
					c.draw_circle(p + Vector2(3, 1), 3.4, ink)
					c.draw_circle(p + Vector2(3, 1), 1.8, RUST)
				1, 2:
					_bomb_mini(p + Vector2(3, 1), mt if rank == 1 else mt_d)
				3:
					_bomb_mini(p + Vector2(3, 1), trim, hot)
				_:
					star4(p + Vector2(3, 1), 4.6, hot if i % 2 == 0 else trim, tm * 2.0 + i)
		else:
			match rank:
				0:
					c.draw_circle(p + Vector2(3, 1), 3.4, ink)
					c.draw_circle(p + Vector2(3, 1), 1.8, RUST)
				1:
					c.draw_circle(p + Vector2(3, 1), 3.8, BONE)
					c.draw_circle(p + Vector2(2, 0), 1.0, ink)
					c.draw_circle(p + Vector2(4.4, 0), 1.0, ink)
				_:
					_bomb_mini(p + Vector2(3, 1), mt_d, hot)
	if rank >= 3:
		_shield_pauld(sh + Vector2(-6, 0), 4.8, trim if not e else mt_d, hot if e else trim, 3 if e else 0)
		_shield_pauld(sh + Vector2(7, -1), 4.8, trim if not e else mt_d, hot if e else trim, 3 if e else 0)
	elif rank == 2 and e:
		_shield_pauld(sh + Vector2(-6, 0), 4.4, mt_d, hot, 1)
	face(r)
	_bomb_hat(r)
	var out = 1.0 if (rec > 0.0 and rec < 0.55) else 0.0
	var hx = lerp3(15.0, -7.0, 21.0)
	var hy = lerp3(2.0, -19.0, 5.0)
	var h = arm(sh + Vector2(2, 1), sh + Vector2(hx, hy), arm_c)
	if out < 0.5:
		var br = [10.5, 11.0, 11.5, 12.5, 13.0][rank]
		var bp = h + Vector2(3, -9 - (rank * 0.4))
		_bomb_ball(bp, br)
		ln(bp + Vector2(0, -br), bp + Vector2(3, -br - 6), Color("9a7650"), 2.4)
		var spark = bp + Vector2(3.5 + sin(tm * 20.0), -br - 7.5 - cos(tm * 17.0))
		var sr = 4.8 + charge * 3.0 + rank * 0.5
		c.draw_colored_polygon(star_pts(spark, sr, 1.6, 4, tm * 8.0), EMBER if rank < 4 else hot)
		c.draw_circle(spark, 1.6, CREAM)
		if rank >= 3 and not low_fx and lod == 0:
			for k in 3:
				var t = fposmod(tm * 1.6 + k * 0.33, 1.0)
				c.draw_rect(Rect2(spark.x + sin(k * 2.1 + tm * 3.0) * 6.0 * t - 1.0, spark.y - t * 16.0, 2.0, 2.0), Color(1.0, 0.85, 0.4, (1.0 - t) * ink.a))
	if rank == 4 and not low_fx:
		motes(bc + Vector2(0, -10), 26.0, 90.0, 7, hot if not e else EMBER, 0.6 if not e else 0.9)
	hnd(h)


func crowd_medic():
	## Crowd LOD hint: a satchel (Veteran), a headband (Elite), a tall plume cape (Royal) and wings (Mythic) on the white coat.
	_cr_generic()
	var t = _cr_top
	var e = is_enemy()
	if rank >= 1:
		c.draw_rect(Rect2(t.x - 21.0, t.y + 8.0, 10.0, 16.0), Color("9a7650") if not e else deep)
	if rank >= 2:
		c.draw_rect(Rect2(t.x - _cr_r, t.y - _cr_r * 0.4, _cr_r * 2.0, 4.0), accent)
	if rank >= 4:
		c.tri(t + Vector2(-4, 6), t + Vector2(-38, -14), t + Vector2(-8, 26), hot)
		c.tri(t + Vector2(4, 6), t + Vector2(36, -12), t + Vector2(8, 26), hot)
