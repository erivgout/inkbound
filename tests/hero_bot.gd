extends RefCounted
## A scripted "player" for Hero mode. It only uses what a human has: the held move / attack inputs, the dodge and
## skill buttons, the boon draft, and what is visible on screen (telegraph timers). Skill is modelled by a
## reaction lead time (how long before impact it presses dodge, randomised per threat), a miss chance, and a
## minimum gap between reactions. Its own RNG keeps it from perturbing the battle's seeded RNG.

const HeroBattle = preload("res://scripts/hero_battle.gd")
var b
var rng = RandomNumberGenerator.new()
var lead = 0.17
var lead_lo = 0.10
var lead_hi = 0.24
var miss = 0.10
var react_cd = 0.0
var guard_hold = 0.0
var tap = 0
var charge_hold = 0
var panic_hp = 0.45
const DT = 1.0 / 30.0
const PREFS = ["keen", "quick", "armor", "paper", "flourish", "well", "eater", "echo", "margin", "bloom", "nimble", "lucky", "fresh"]

func _init(battle, seed_value: int, skill: float = 1.0):
	b = battle
	rng.seed = seed_value * 7919 + 13
	miss = 0.10 + (1.0 - skill) * 0.5
	lead_lo = 0.10 - (1.0 - skill) * 0.06
	lead_hi = 0.24 - (1.0 - skill) * 0.12
	lead = rng.randf_range(lead_lo, lead_hi)

func step():
	var g = b.hero_game
	var h = g.hero
	if b.ended or h.is_empty() or h.hp <= 0:
		return
	if g.draft_open:
		_draft(g)
		return
	react_cd = maxf(0.0, react_cd - DT)
	b.hero_move = 0.0
	b.hero_fire = false
	var hp_frac = h.hp / h.hp_max
	var foes = g.foes()
	var tgt = _target(g, foes)
	var eta = g.threat_eta()
	_react(g, h, tgt, eta)
	_maneuver(g, h, tgt, foes, eta)
	if g.hid == 3 and g.st == "guard" and guard_hold > 0.0:
		# a player holding the guard keeps facing the threat instead of walking toward the target
		b.hero_move = 0.0
	_skill(g, h, foes, hp_frac)
	_technique(g, h, foes, hp_frac)

func _draft(g):
	var choices: Array = []
	for i in g.draft:
		choices.append(HeroBattle.BOONS[i].id)
	if g.hero.hp / g.hero.hp_max < 0.55 and "fresh" in choices:
		g.pick_boon(choices.find("fresh"))
		return
	for pref in PREFS:
		if pref in choices:
			g.pick_boon(choices.find(pref))
			return
	g.pick_boon(0)

func _target(g, foes: Array) -> Dictionary:
	var best: Dictionary = {}
	var bs = INF
	for f in foes:
		var d = absf(f.x - g.hero.x)
		var score = d
		if f.fk == "quill" and g.hid not in [1, 2]:
			score = d * 0.7
		elif f.fk == "fuse":
			score = d * 0.8
		elif f.fk == "warden" and f.gbreak <= 0.0 and g.hid in [0, 1, 3, 5]:
			score = d * 1.0
		if f.get("spawn_t", 0.0) > 0.0:
			score += 400.0
		if score < bs:
			bs = score
			best = f
	return best

func _threat_dir(g, h) -> float:
	## Direction (-1/+1) toward whatever is about to hurt us, so a dodge goes THROUGH it.
	var best = 0.0
	var be = 999.0
	for bo in g.bolts:
		if bo.team == 1 and (h.x - bo.x) * bo.vx > 0.0:
			var e = absf(h.x - bo.x) / absf(bo.vx)
			if e < be:
				be = e
				best = signf(bo.x - h.x)
	for z in g.tele_zones:
		var f = g._unit_by_id(z.id)
		if f.is_empty():
			continue
		if z.kind == "box" or z.kind == "circle":
			var inside = (h.x >= minf(z.x0, z.get("x1", z.x0)) and h.x <= maxf(z.x0, z.get("x1", z.x0))) if z.kind == "box" else absf(h.x - z.x0) <= z.r
			if inside and z.p > 0.0:
				var left = (1.0 - z.p) * z.total
				if left < be:
					be = left
					best = signf(f.x - h.x)
		elif z.kind == "lane":
			var left2 = (1.0 - z.p) * z.total
			if left2 < be:
				be = left2
				best = signf(f.x - h.x)
	for hz in g.hazards:
		if hz.kind in ["spike", "drop"] and absf(hz.x - h.x) <= hz.r + 20.0 and hz.t < hz.warn:
			var e2 = hz.warn - hz.t
			if e2 < be:
				be = e2
				best = signf(h.x - hz.x) if h.x != hz.x else 1.0
	return best

func _react(g, h, tgt: Dictionary, eta: float):
	var hid = g.hid
	if hid == 3:
		if guard_hold > 0.0:
			guard_hold -= DT
			if not g.dodge_held and g.st in ["free", "rec"]:
				g.dodge_down()
			if guard_hold <= 0.0:
				g.dodge_up()
			return
		if eta <= lead and react_cd <= 0.0:
			if rng.randf() > miss:
				b.hero_move = _threat_dir(g, h)
				g.dodge_down()
				guard_hold = 0.45
			react_cd = 0.6
			lead = rng.randf_range(lead_lo, lead_hi)
		elif g.dodge_held:
			g.dodge_up()
		return
	if hid == 5 and g.st == "air":
		var under = 0
		for f in g.foes():
			if absf(f.x - h.x) <= 150.0:
				under += 1
		if (under >= 2 and g.air_t < 1.0) or g.air_t < 0.3 or (under >= 1 and g.air_t < 0.6):
			g.dodge_down()
		return
	if eta <= lead and react_cd <= 0.0 and g.phase == "fight":
		if rng.randf() > miss:
			b.hero_move = _threat_dir(g, h)
			g.dodge_down()
			b.hero_move = 0.0
		react_cd = 0.5
		lead = rng.randf_range(lead_lo, lead_hi)
	else:
		if g.dodge_held and hid != 3:
			g.dodge_up()

func _maneuver(g, h, tgt: Dictionary, foes: Array, eta: float):
	var hid = g.hid
	if g.phase != "fight" and g.phase != "victory":
		# walk back to the middle between rounds
		var mid = (HeroBattle.ARENA_L + HeroBattle.ARENA_R) * 0.5
		if absf(h.x - mid) > 30.0:
			b.hero_move = signf(mid - h.x)
		return
	if tgt.is_empty():
		var mid2 = (HeroBattle.ARENA_L + HeroBattle.ARENA_R) * 0.5
		if absf(h.x - mid2) > 30.0:
			b.hero_move = signf(mid2 - h.x)
		return
	# leave a boss hazard circle that is about to land
	var avoid = _avoid_hazard(g, h)
	if avoid != 0.0 and eta > lead:
		b.hero_move = avoid
		return
	var d = absf(tgt.x - h.x)
	var dir = signf(tgt.x - h.x)
	var boss_up = not g.boss.is_empty() and g.boss.hp > 0
	match hid:
		0, 3, 4, 5:
			var reach = [128.0, 0.0, 0.0, 112.0, 90.0, 190.0][hid]
			if hid == 0:
				reach = 140.0
			if tgt.fk == "king" and tgt.bst != "expose" and d < 230.0 and g.boss.bst == "tele":
				# keep out of stomp range unless the king is exposed
				b.hero_move = -dir
				return
			if d > reach * 0.8:
				b.hero_move = dir
			b.hero_fire = d <= reach * 1.05
			if hid == 3 and g.st == "guard":
				b.hero_fire = false
			if hid == 4 and not tgt.is_empty() and d <= 96.0:
				b.hero_fire = true
		1:
			_ranged(g, h, tgt, foes, 330.0, 560.0, true)
		2:
			_ranged(g, h, tgt, foes, 300.0, 540.0, false)

func _ranged(g, h, tgt: Dictionary, foes: Array, near: float, far: float, archer: bool):
	var d = absf(tgt.x - h.x)
	var dir = signf(tgt.x - h.x)
	# nearest melee threat decides retreating
	var close = 9999.0
	var cdir = dir
	for f in foes:
		if f.fk != "quill":
			var fd = absf(f.x - h.x)
			if fd < close:
				close = fd
				cdir = signf(f.x - h.x)
	var cornered = (h.x <= HeroBattle.ARENA_L + 70.0 and -cdir < 0.0) or (h.x >= HeroBattle.ARENA_R - 70.0 and -cdir > 0.0)
	if close < near and not cornered:
		b.hero_move = -cdir
	elif d > far:
		b.hero_move = dir
	if g.hid == 2 and close < 120.0 and g.charges > 0 and g.st in ["free", "rec"] and g.dodge_age > 0.6:
		b.hero_move = -cdir
		g.dodge_down()
		b.hero_move = 0.0
	if archer:
		var tanky = (tgt.fk in ["brute", "king"] and d > 300.0 and close > 220.0) or (tgt.fk == "warden" and tgt.gbreak <= 0.0 and d > 120.0)
		if tanky:
			# hold to draw, release after a full draw
			charge_hold += 1
			b.hero_fire = charge_hold < 34
			if charge_hold >= 36:
				charge_hold = 0
		else:
			charge_hold = 0
			tap = (tap + 1) % 9
			b.hero_fire = tap == 0
	else:
		b.hero_fire = d <= 700.0

func _avoid_hazard(g, h) -> float:
	for hz in g.hazards:
		if hz.kind in ["spike", "drop"] and absf(hz.x - h.x) < hz.r + 24.0 and hz.t < hz.warn - 0.25:
			return signf(h.x - hz.x) if h.x != hz.x else 1.0
	return 0.0

func _skill(g, h, foes: Array, hp_frac: float):
	if not g.skill_ready():
		return
	var near = 0
	var mid = 0
	for f in foes:
		var d = absf(f.x - h.x)
		if d <= 230.0: near += 1
		if d <= 400.0: mid += 1
	var boss_up = not g.boss.is_empty() and g.boss.hp > 0
	var use = false
	match g.hid:
		0: use = near >= 2 or (boss_up and near >= 1)
		1: use = mid >= 3 or (boss_up and g.boss.bst == "expose")
		2:
			var burning = 0
			for f in foes:
				if f.burn > 0.0 and absf(f.x - h.x) <= 340.0: burning += 1
			use = burning >= 2 or mid >= 4 or (boss_up and absf(g.boss.x - h.x) < 340.0)
		3: use = (g.retaliate > 90.0 and near >= 1) or hp_frac < 0.4
		4: use = mid >= 2 or boss_up
		5: use = near >= 2 or hp_frac < 0.65 or (boss_up and absf(g.boss.x - h.x) < 230.0)
	if use:
		g.hero_skill()

func _technique(g, h, foes: Array, hp_frac: float):
	## The extra ability a hero learns at level 7 (hero_kit.gd). Used the way a human would: positional traps where the foes are
	## walking, crowd control and defence when the hero is mobbed or hurt.
	if not g.technique_ready():
		return
	var near = 0
	var mid = 0
	var ahead = 0
	var ahead_d = 9999.0
	for f in foes:
		var d = absf(f.x - h.x)
		if d <= 230.0: near += 1
		if d <= 400.0: mid += 1
		if (f.x - h.x) * g.face > 0.0:
			ahead += 1
			ahead_d = minf(ahead_d, d)
	var boss_up = not g.boss.is_empty() and g.boss.hp > 0
	var use = false
	match g.hid:
		0: use = near >= 2 or (boss_up and near >= 1)
		1: use = ahead >= 1 and ahead_d > 160.0 and ahead_d < 520.0
		2: use = ahead >= 1 and ahead_d > 120.0 and ahead_d < 480.0
		3: use = ahead >= 2 and ahead_d < 420.0 or (boss_up and ahead_d < 480.0)
		4: use = near >= 2 or (near >= 1 and hp_frac < 0.6) or g.threat_eta() < 0.35 and rng.randf() > miss
		5: use = mid >= 3 or (near >= 1 and hp_frac < 0.55)
	if use:
		g.hero_technique()
