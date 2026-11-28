extends RefCounted
## Scripted player used by the campaign balance simulations. It plays the way a competent but unspectacular
## human would: deploys a front/ranged mix, saves the hero and spells for clusters, bursts bosses while they are
## exposed, aims the ballista at clusters, structures and exposed bosses, and spends campaign gold between battles.
## It never receives resources it did not earn, and it cannot dodge boss telegraphs (units are not controllable).
const Content = preload("res://scripts/content.gd")
const Battle = preload("res://scripts/battle.gd")

static func is_ranged(role: int) -> bool:
	return Content.unit(role).reach >= 100.0

static func foes(b) -> Array:
	var out = []
	for u in b.units:
		if u.team == 1 and u.hp > 0 and not u.get("hidden", false): out.append(u)
	return out

static func weight(u: Dictionary) -> float:
	var w = 1.0
	if u.get("structure", false): w = 0.6  # spells and the ballista only chip structures (30%), so they are poor targets
	if u.has("bkey"): w = 3.0 if u.take >= 1.5 else 0.5
	return w

static func cluster(b, radius: float, ground_only: bool = false) -> Array:
	## [x, weight] of the heaviest cluster of foes (centered on a foe).
	var list = foes(b)
	var best_x = Battle.RIGHT
	var best_w = 0.0
	for c in list:
		if ground_only and c.flying: continue
		var w = 0.0
		for o in list:
			if ground_only and o.flying: continue
			if absf(o.x - c.x) <= radius: w += weight(o)
		if w > best_w or (is_equal_approx(w, best_w) and c.x < best_x):
			best_w = w
			best_x = c.x
	return [best_x, best_w]

static func count_near(b, x: float, r: float) -> int:
	var n = 0
	for u in foes(b):
		if absf(u.x - x) <= r and not u.get("structure", false): n += 1
	return n

static func allies(b) -> int:
	var n = 0
	for u in b.units:
		if u.team == 0 and u.hp > 0 and not u.get("wagon", false): n += 1
	return n

static func decide(b, p, opts: Dictionary):
	var list = foes(b)
	var mana_keep = 0.0
	# income first: it compounds. Cap by strategy; later boosts wait for a comfortable surplus.
	var cap = int(opts.get("boost", 3))
	if b.boost < cap and b.mana >= 90 + b.boost * 65 + (0 if b.boost < 2 else 60): b.boost_mana()
	# spells
	for idx in p.data.skills:
		cast_smart(b, p, int(idx), list)
	# hero
	if b.hero_unit().is_empty(): b.deploy_hero()
	else:
		var h = b.hero_unit()
		var near = count_near(b, h.x, 300.0)
		var boss = b.boss_unit()
		var boss_open = not boss.is_empty() and boss.take >= 1.5 and absf(boss.x - h.x) < 320.0
		if near >= 2 or boss_open or (near >= 1 and b.castle_hp < b.castle_max * 0.6): b.hero_skill()
		hero_extra(b, h, near, boss_open)
	# ballista: reaches the whole field. Aim it at the heaviest cluster, and always at the boss while it is exposed.
	if b.ballista_cd <= 0.0 and not list.is_empty():
		var tgt = cluster(b, 90.0)
		var boss2 = b.boss_unit()
		if not boss2.is_empty() and boss2.take >= 1.5: tgt = [boss2.x, 9.0]
		if tgt[1] >= 0.5: b.ballista(tgt[0])
	# troops: keep a front line at least as large as the ranged line, spend on the best affordable
	var front = 0
	var rng_n = 0
	for u in b.units:
		if u.team == 0 and u.hp > 0 and u.role >= 0 and not u.hero:
			if u.reach >= 100.0: rng_n += 1
			else: front += 1
	var want_front = front <= rng_n + 1
	var order: Array = []
	for r in p.data.deck: order.append(int(r))
	order.sort_custom(func(a, c): return Content.unit(a, int(p.data.ranks[a])).cost > Content.unit(c, int(p.data.ranks[c])).cost)
	var picked = false
	for pass_i in 2:
		for r in order:
			if (is_ranged(r) == (not want_front)) == (pass_i == 0):
				if b.summon(r):
					picked = true
					break
		if picked: break

static func hero_extra(b, h: Dictionary, near: int, boss_open: bool):
	## The extra ability a hero learns at level 7 (hero_kit.gd), used the way a competent player would: positional ones where the
	## enemy is walking, defensive ones when the hero is pressed.
	if b.hl == null or not b.hl.has_active() or b.hl.cd2 > 0.0: return
	var ahead: Dictionary = {}
	for u in foes(b):
		if u.x > h.x and not u.flying and not u.get("structure", false) and (ahead.is_empty() or u.x < ahead.x): ahead = u
	var hurt = h.hp < h.hp_max * 0.55
	match int(b.hl.hid):
		0:
			if near >= 2 or boss_open: b.hero_skill2()
		1:
			if not ahead.is_empty() and ahead.x - h.x < 600.0: b.hero_skill2(ahead.x - 80.0)
		2:
			if not ahead.is_empty() and ahead.x - h.x < 600.0 and count_near(b, ahead.x, 220.0) >= 2: b.hero_skill2(ahead.x - 60.0)
		3:
			var n = 0
			for u in foes(b):
				if u.x >= h.x - 20.0 and u.x <= h.x + 520.0 and not u.flying and not u.get("structure", false): n += 1
			if n >= 2: b.hero_skill2()
		4:
			if near >= 2 or (near >= 1 and hurt): b.hero_skill2()
		5:
			if count_near(b, h.x, 380.0) >= 3 or (near >= 1 and hurt): b.hero_skill2()

static func cast_smart(b, p, idx: int, list: Array):
	var sk = Content.SKILLS[idx]
	if b.skill_cds.get(idx, 0.0) > 0.0 or b.mana < sk[2]: return
	var kind = sk[4]
	var keep_frac = b.castle_hp / b.castle_max
	var boss = b.boss_unit()
	var exposed = not boss.is_empty() and boss.take >= 1.5
	var near_keep = count_near(b, Battle.LEFT + 450.0, 450.0)
	match kind:
		"meteor":
			var c = cluster(b, 240.0)
			if c[1] >= 3.0 or exposed: b.cast(idx, boss.x if exposed else c[0])
		"quake":
			var c2 = cluster(b, 240.0, true)
			if c2[1] >= 3.0 or exposed: b.cast(idx, c2[0])
		"chain", "drain", "poison":
			if list.size() >= 3: b.cast(idx, Battle.LEFT + 600.0)
		"freeze":
			if near_keep >= 3 or list.size() >= 6: b.cast(idx, 0.0)
		"heal":
			if keep_frac < 0.6: b.cast(idx, 0.0)
		"repair":
			if keep_frac < 0.5: b.cast(idx, 0.0)
		"guard":
			if keep_frac < 0.8 and near_keep >= 2: b.cast(idx, 0.0)
		"rally", "power":
			if allies(b) >= 4 and near_keep + count_near(b, 900.0, 500.0) >= 3: b.cast(idx, 0.0)
		"mana":
			if b.mana < 60: b.cast(idx, 0.0)
		"summon":
			if allies(b) < 4: b.cast(idx, 0.0)
		"air":
			var fl = 0
			for u in list:
				if u.flying: fl += 1
			if fl >= 2: b.cast(idx, 0.0)
		"stasis":
			if (not boss.is_empty() and boss.icon == "warn") or near_keep >= 5: b.cast(idx, 0.0)
		"comet":
			if not is_inf(b.enemy_hp) and b.mana > 220.0: b.cast(idx, 0.0)
		"revive":
			if b.hero_unit().is_empty() and b.hero_cooldown > 0.0: b.cast(idx, 0.0)
		"push", "haste", "bow":
			pass

static func play(p, stage: int, seed_value: int, opts: Dictionary = {}):
	var b = Battle.new(p, "Campaign", stage, seed_value)
	b.deploy_hero()
	var max_ticks = int(opts.get("max_ticks", 27000))
	for tick in max_ticks:
		if tick % int(opts.get("every", 30)) == 0 and opts.get("act", true): decide(b, p, opts)
		b.update(1.0 / 30)
		if b.ended: break
	return b

# ---- spending ---------------------------------------------------------------------------------------------------
static func shop(p, strategy: String):
	## "balanced": evolves the deck, unlocks Sparkmage and Stonekin, grows income / attack / health / keep.
	## "upgrades": only fortress upgrades, never new units. "none": spends nothing.
	if strategy == "none": return
	# hero points
	var h = int(p.data.hero)
	while p.data.hero_points[h] > 0:
		p.allocate(["power", "vitality", "power", "agility"][int(p.data.hero_points[h]) % 4])
	for guard in 40:
		var best = ""
		var best_score = -1.0
		var best_cost = 0
		for key in ["income", "attack", "health", "castle", "capacity", "ballista"]:
			var lv = int(p.data.upgrades[key])
			if lv >= 20: continue
			var wgt = {"income": 1.25, "attack": 1.0, "health": 1.0, "castle": 0.55, "capacity": 0.45, "ballista": 0.35}[key]
			if key == "income" and lv >= 8: wgt *= 0.4
			var cost = p.upgrade_price(key)
			var s = wgt / cost
			if s > best_score:
				best_score = s
				best = "up:" + key
				best_cost = cost
		if strategy == "balanced":
			for role in [4, 14, 9, 6]:
				if p.data.ranks[role] < 0 and p.data.deck.size() < 6:
					var cost2 = p.unit_price(role)
					var s2 = 1.2 / cost2 * (1.0 if role == 4 else 0.85)
					if s2 > best_score:
						best_score = s2
						best = "unit:%d" % role
						best_cost = cost2
			for role in p.data.deck:
				if p.data.ranks[role] >= 4: continue
				var cost3 = p.unit_price(role)
				var wgt3 = 1.5 if p.data.ranks[role] < 2 else (1.1 if p.data.ranks[role] < 3 else 0.8)
				var s3 = wgt3 / cost3
				if s3 > best_score:
					best_score = s3
					best = "unit:%d" % role
					best_cost = cost3
			for idx in p.data.skills:
				var lv2 = int(p.data.skill_levels[idx])
				if lv2 >= 5: continue
				var cost4 = 120 + idx * 25 + lv2 * 100
				var s4 = 0.5 / cost4
				if s4 > best_score:
					best_score = s4
					best = "skill:%d" % idx
					best_cost = cost4
		if best == "" or p.data.gold < best_cost: return
		var parts = best.split(":")
		if parts[0] == "up": p.buy_upgrade(parts[1])
		elif parts[0] == "unit": p.buy_unit(int(parts[1]))
		else: p.buy_skill(int(parts[1]))
