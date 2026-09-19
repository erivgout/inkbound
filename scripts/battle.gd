extends RefCounted
## Fixed-step combat model, independent of rendering and platform input.
const Content = preload("res://scripts/content.gd")
const LEFT = 120.0
const RIGHT = 2220.0
const LIMIT = 90
var profile
var mode = "Campaign"
var stage_index = 1
var units: Array = []
var shots: Array = []
var effects: Array = []
var events: Array = []
var rng = RandomNumberGenerator.new()
var next_id = 0
var time = 0.0
var mana = 130.0
var mana_max = 220.0
var income = 10.0
var boost = 0
var castle_hp = 1400.0
var castle_max = 1400.0
var enemy_hp = 1200.0
var enemy_max = 1200.0
var wave = 1
var kills = 0
var won = false
var ended = false
var enemy_timer = 3.5
var hero_cooldown = 0.0
var hero_skill_cd = 0.0
var ballista_cd = 0.0
var spawn_cds: Dictionary = {}
var skill_cds: Dictionary = {}
var buffs: Dictionary = {}
var hero_move = 0.0
var hero_fire = false
var hero_id = -1
var difficulty = 1.0
var special = 0
var objective = "Destroy the enemy stronghold"
var hero_goal = 25
var last_wave = 0
var boss_spawned = false

func _init(p, game_mode: String = "Campaign", stage_number: int = 1, seed_value: int = 0):
	profile = p
	mode = game_mode
	stage_index = maxi(1, stage_number)
	if seed_value == 0:
		rng.randomize()
	else:
		rng.seed = seed_value
	difficulty = Content.stage(stage_index).difficulty
	castle_max = 1400 * (1 + profile.data.upgrades.castle * 0.1)
	castle_hp = castle_max
	enemy_max = (1000 + stage_index * 150) * (1.4 if stage_index % 6 == 0 else 1.0)
	enemy_hp = enemy_max
	mana_max = 220 + profile.data.upgrades.capacity * 30
	income = 10 * (1 + profile.data.upgrades.income * 0.07 + profile.item_bonus(3))
	mana = minf(130, mana_max)
	if mode == "Quick":
		enemy_max *= 0.65
		enemy_hp = enemy_max
		income *= 1.4
	elif mode == "Hell":
		objective = "Survive as many waves as you can"
		enemy_hp = INF
		enemy_max = INF
	elif mode == "Special":
		special = (stage_index - 1) % 3
		objective = ["SKY RAID: enemy air squadrons", "RUSH: double speed, double income", "LAST STAND: hold for 120 seconds"][special]
		if special == 1:
			income *= 2
		if special == 2:
			enemy_hp = INF
			enemy_max = INF
	elif mode == "Hero":
		hero_goal = 15 + mini(stage_index, 15)
		objective = "Defeat %d enemies. Keep your hero alive." % hero_goal
		deploy_hero()

func add_unit(spec: Dictionary, team: int, x: float) -> Dictionary:
	var u = spec.duplicate(true)
	u.merge({"id": next_id, "team": team, "x": x, "y": 380.0 if spec.flying else 480.0 + rng.randf_range(-10, 12), "hp_max": float(spec.hp), "cooldown": rng.randf_range(0.0, 0.3), "anim": rng.randf() * TAU, "hit": 0.0, "slow": 0.0, "poison": 0.0, "attacking": false, "hero": spec.get("hero", false)}, true)
	next_id += 1
	if team == 0:
		u.damage *= (1 + profile.data.upgrades.attack * 0.04 + profile.item_bonus(0))
		u.hp *= (1 + profile.data.upgrades.health * 0.05 + profile.item_bonus(1))
	else:
		var scale_factor = difficulty * (1 + maxf(0, wave - 1) * 0.12 if mode == "Hell" else 1.0)
		u.hp *= scale_factor
		u.damage *= sqrt(scale_factor) * 0.85
	u.hp_max = u.hp
	units.append(u)
	return u

func count_team(team: int) -> int:
	var count = 0
	for u in units:
		if u.team == team and u.hp > 0:
			count += 1
	return count

func summon(role: int) -> bool:
	if ended or mode == "Hero" or role not in profile.data.deck or count_team(0) >= LIMIT / 2:
		return false
	var spec = Content.unit(role, int(profile.data.ranks[role]))
	if mana < spec.cost or spawn_cds.get(role, 0.0) > 0:
		return false
	mana -= spec.cost
	spawn_cds[role] = 1.2 + spec.cost * 0.003
	add_unit(spec, 0, LEFT + 45)
	events.append("summon")
	return true

func hero_unit() -> Dictionary:
	for u in units:
		if u.id == hero_id and u.hp > 0:
			return u
	return {}

func deploy_hero() -> bool:
	if ended or not hero_unit().is_empty() or hero_cooldown > 0:
		return false
	var h = int(profile.data.hero)
	var u = add_unit(Content.hero(h, profile.data.hero_levels[h], profile.data.hero_stats[h]), 0, LEFT + 95)
	hero_id = u.id
	events.append("hero")
	return true

func boost_mana() -> bool:
	var cost = 90 + boost * 65
	if ended or boost >= 5 or mana < cost:
		return false
	mana -= cost
	boost += 1
	income += 3.5
	mana_max += 65
	events.append("upgrade")
	return true

func damage_unit(u: Dictionary, amount: float):
	if u.hp <= 0:
		return
	var armor = 0.75 if u.kind in ["shield", "robot", "golem"] else 1.0
	if u.team == 0 and buffs.get("guard", 0) > 0:
		armor *= 0.5
	u.hp -= amount * armor
	u.hit = 0.12
	if u.hp <= 0:
		if u.team == 1:
			kills += 1
			mana = minf(mana_max, mana + 3)
		elif u.hero:
			hero_cooldown = 35
			if mode == "Hero":
				finish(false)
		fx(u.x, u.y - 25, "burst", Color("d76540") if u.team else Color("448577"))

func fx(x: float, y: float, kind: String, color: Color):
	if effects.size() < 70:
		effects.append({"x": x, "y": y, "kind": kind, "color": color, "life": 0.55, "max": 0.55})

func projectile(from: Vector2, to: Vector2, team: int, kind: String):
	if shots.size() < 100:
		shots.append({"from": from, "to": to, "team": team, "kind": kind, "life": 0.25})

func ballista(target_x: float) -> bool:
	if ended or ballista_cd > 0 or mode == "Hero":
		return false
	ballista_cd = 2.8
	var damage = 60 * (1 + profile.data.upgrades.ballista * 0.12)
	if buffs.get("bow", 0) > 0:
		damage *= 2.5
	projectile(Vector2(LEFT, 290), Vector2(target_x, 452), 0, "ballista")
	for u in units:
		if u.team == 1 and absf(u.x - target_x) < 90:
			damage_unit(u, damage)
	if absf(target_x - RIGHT) < 130:
		enemy_hp -= damage * 0.5
	fx(target_x, 450, "burst", Color("da6b43"))
	events.append("shoot")
	return true

func hero_skill() -> bool:
	var h = hero_unit()
	if ended or h.is_empty() or hero_skill_cd > 0:
		return false
	hero_skill_cd = maxf(8, 19 - profile.item_bonus(2) * 20)
	var id = int(profile.data.hero)
	if id == 4:
		h.x = minf(RIGHT - 100, h.x + 220)
	for u in units:
		if u.team == 1 and (absf(u.x - h.x) < 300 or id == 1):
			damage_unit(u, h.damage * (3.5 if id != 3 else 1.2))
			if id == 2:
				u.slow = 6.0
		elif u.team == 0 and id in [3, 5]:
			u.hp = minf(u.hp_max, u.hp + 160)
	if id == 3:
		castle_hp = minf(castle_max, castle_hp + 140)
	fx(h.x, h.y - 40, "nova", Color("d76540"))
	events.append("skill")
	return true

func cast(index: int, target_x: float) -> bool:
	if ended or index not in profile.data.skills or skill_cds.get(index, 0.0) > 0:
		return false
	var skill = Content.SKILLS[index]
	if mana < skill[2]:
		return false
	mana -= skill[2]
	skill_cds[index] = skill[3] * (1 - profile.item_bonus(2))
	var power = 1 + (profile.data.skill_levels[index] - 1) * 0.3
	var kind = skill[4]
	var chain = 0
	for u in units:
		if u.team == 1:
			match kind:
				"meteor":
					if absf(u.x - target_x) < 250:
						damage_unit(u, 150 * power)
				"freeze": u.slow = 6.0 * power
				"chain":
					if chain < 5:
						damage_unit(u, 100 * power)
						chain += 1
				"push": u.x = minf(RIGHT - 40, u.x + 220 * power)
				"air":
					if u.flying: damage_unit(u, 160 * power)
				"quake":
					if not u.flying: damage_unit(u, 100 * power)
				"drain":
					damage_unit(u, 40 * power)
					mana = minf(mana_max, mana + 10)
				"poison": u.poison = 8.0 * power
		elif kind == "heal":
			u.hp = minf(u.hp_max, u.hp + 120 * power)
	match kind:
		"heal": castle_hp = minf(castle_max, castle_hp + 100 * power)
		"repair": castle_hp = minf(castle_max, castle_hp + castle_max * 0.35 * power)
		"mana": mana = minf(mana_max, mana + 140 * power)
		"rally", "guard", "haste", "power", "bow":
			buffs[kind] = 8.0 * power
			if kind == "bow": ballista_cd = 0
		"stasis": buffs[kind] = 3.0 * power
		"summon":
			for n in 3:
				if count_team(0) < LIMIT / 2: add_unit(Content.unit(0, int(profile.data.ranks[0])), 0, LEFT + 50 + n * 24)
		"comet": enemy_hp -= 350 * power
		"revive":
			var h = hero_unit()
			if h.is_empty():
				hero_cooldown = 0
				deploy_hero()
			else: h.hp = h.hp_max
			hero_skill_cd = 0
	fx(target_x, 435, "nova", Color("da6b43"))
	events.append("skill")
	return true

func update(delta: float):
	if ended:
		return
	time += delta
	mana = minf(mana_max, mana + income * delta)
	ballista_cd = maxf(0, ballista_cd - delta)
	hero_cooldown = maxf(0, hero_cooldown - delta)
	hero_skill_cd = maxf(0, hero_skill_cd - delta)
	for key in spawn_cds: spawn_cds[key] = maxf(0, spawn_cds[key] - delta)
	for key in skill_cds: skill_cds[key] = maxf(0, skill_cds[key] - delta)
	for key in buffs: buffs[key] = maxf(0, buffs[key] - delta)
	wave = 1 + int(time / 25)
	if wave != last_wave:
		last_wave = wave
		events.append("wave")
	enemy_timer -= delta
	if enemy_timer <= 0:
		spawn_enemy()
		enemy_timer = maxf(0.9, 5.0 - stage_index * 0.08 - wave * 0.12) * (0.6 if mode == "Hero" else 1.0)
	for u in units:
		if u.hp <= 0: continue
		u.cooldown -= delta
		u.hit = maxf(0, u.hit - delta)
		u.slow = maxf(0, u.slow - delta)
		if u.poison > 0:
			u.poison -= delta
			damage_unit(u, 12 * delta)
		if u.team == 1 and buffs.get("stasis", 0) > 0: continue
		var dir = 1 if u.team == 0 else -1
		var target: Dictionary = {}
		var nearest = INF
		for other in units:
			if other.team == u.team or other.hp <= 0: continue
			if other.flying and not u.anti_air: continue
			var dist = absf(other.x - u.x)
			if dist < nearest:
				nearest = dist
				target = other
		var manual = mode == "Hero" and u.hero
		var base_x = RIGHT if u.team == 0 else LEFT
		var at_base = absf(u.x - base_x) <= u.reach + 15 and mode != "Hero"
		u.attacking = (nearest <= u.reach or at_base) and (not manual or hero_fire)
		if u.kind == "medic":
			for ally in units:
				if ally.team == u.team and ally.hp > 0 and ally.hp < ally.hp_max and absf(ally.x - u.x) < 170 and u.cooldown <= 0:
					ally.hp = minf(ally.hp_max, ally.hp + u.damage * 2)
					u.cooldown = u.interval
					fx(ally.x, ally.y - 40, "heal", Color("438976"))
		if manual:
			u.x = clampf(u.x + hero_move * u.speed * delta, LEFT + 10, RIGHT - 40)
		elif not u.attacking:
			var speed = u.speed * (0.4 if u.slow > 0 else 1.0)
			if u.team == 0 and buffs.get("haste", 0) > 0: speed *= 2
			if mode == "Special" and special == 1: speed *= 2
			u.x = clampf(u.x + speed * dir * delta, LEFT, RIGHT)
		u.anim += delta * (10 if not u.attacking else 4)
		if u.attacking and u.cooldown <= 0:
			u.cooldown = u.interval * (0.5 if u.team == 0 and buffs.get("rally", 0) > 0 else 1.0)
			var damage = u.damage * (1.5 if u.team == 0 and buffs.get("power", 0) > 0 else 1.0)
			if nearest <= u.reach and not target.is_empty():
				damage_unit(target, damage)
				if u.reach > 100:
					projectile(Vector2(u.x, u.y - 40), Vector2(target.x, target.y - 30), u.team, u.kind)
				if u.kind in ["staff", "bomb", "dragon", "star"]:
					for other in units:
						if other.team != u.team and other.id != target.id and absf(other.x - target.x) < 75 and (u.anti_air or not other.flying): damage_unit(other, damage * 0.45)
			elif at_base:
				if u.kind == "siege": damage *= 2
				if u.team == 0: enemy_hp -= damage
				else: castle_hp -= damage
				projectile(Vector2(u.x, u.y - 40), Vector2(base_x, 430), u.team, u.kind)
	units = units.filter(func(u): return u.hp > 0)
	for s in shots: s.life -= delta
	shots = shots.filter(func(s): return s.life > 0)
	for e in effects: e.life -= delta
	effects = effects.filter(func(e): return e.life > 0)
	if ended: return
	if mode == "Hero" and kills >= hero_goal: finish(true)
	elif mode == "Special" and special == 2 and time >= 120: finish(true)
	elif castle_hp <= 0: finish(false)
	elif enemy_hp <= 0: finish(true)

func spawn_enemy():
	if count_team(1) >= LIMIT / 2: return
	var max_role = mini(15, 2 + stage_index / 2 + wave / 3)
	var role = rng.randi_range(0, max_role)
	if wave == 1 and time < 14: role = 0
	if mode == "Special" and special == 0: role = [8, 11, 13][rng.randi_range(0, 2)]
	var rank = mini(4, maxi(0, (stage_index - 8) / 7))
	var spec = Content.unit(role, rank)
	if mode == "Campaign" and stage_index % 6 == 0 and not boss_spawned and time >= 20:
		spec = Content.unit(14, rank)
		spec.hp *= 2
		spec.damage *= 1.5
		spec["boss"] = true
		boss_spawned = true
	add_unit(spec, 1, RIGHT - 45)

func finish(victory: bool):
	if ended: return
	ended = true
	won = victory
	events.append("victory" if victory else "defeat")

func star_count() -> int:
	if not won: return 0
	if mode == "Hero":
		var h = hero_unit()
		return 3 if not h.is_empty() and h.hp / h.hp_max > 0.65 else 2
	return 1 + int(castle_hp / castle_max > 0.4) + int(castle_hp / castle_max > 0.75)
