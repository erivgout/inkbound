extends RefCounted
## Fixed-step combat model, independent of rendering and platform input.
const Content = preload("res://scripts/content.gd")
const HeroBattle = preload("res://scripts/hero_battle.gd")
const HeroLane = preload("res://scripts/hero_lane.gd")
const BossRush = preload("res://scripts/boss_rush.gd")
const LEFT = 120.0
const RIGHT = 2220.0
const LIMIT = 90
var profile
var mode = "Campaign"
var stage_index = 1
var units: Array = []
var shots: Array = []
var effects: Array = []
var corpses: Array = []  # render-only: recently dead units (hp <= 0, died_t set) kept ~1s for death animations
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
var last_wave = 0
var boss_spawned = false
var boss_defeated = false
var stage_data: Dictionary
var encounter_cursor = 0
var reinforcement_cursor = 0
var reinforcement_timer = 9.0
var authored = false
var actions = {"summon": 0, "boost": 0, "hero": 0, "ability": 0, "aim": 0}
var hero_game  # HeroBattle (scripts/hero_battle.gd) when mode == "Hero"; it owns every Hero-mode rule
var hl  # HeroLane (scripts/hero_lane.gd) in every other mode: what a levelled hero can do on the lane (hero_kit.gd)
# ---- campaign systems (stages 7+): all driven by stage_data / Content.FOES / Content.BOSSES --------------------------
var gi = 1                     # stage number used by generic modes (capped: Quick/Hell/Special ignore region content)
var hazards: Array = []        # {kind: "briar"|"vent", x, w, ...}; boss eruptions append timed briars (ttl)
var pending: Array = []        # spawns queued during the unit loop: [token, x, owner_id]
var foe_buff = 0.0             # seconds left of a Warlord war horn
var wagon_id = -1
var goal_x = 0.0
var structures_total = 0
var aura_ward: Array = []      # [x, r, take] per standing pylon
var aura_chill: Array = []     # [x, r, mult]
var aura_war: Array = []       # [x, r, dmg]
var siphon_total = 0.0
var losses = 0                   # friendly units lost (statistics for the balance simulations)
var next_raid = 1.0e9          # when the next saboteur raid runs (stage_data.raid)

## mode "Rush" (Boss Rush, see boss_rush.gd): `stage_number` is the campaign stage whose boss this fight is and `rush_fight`
## the 0-based fight number in the run. It is a campaign-style authored fight with the lead-in cut and a boss-only goal.
func _init(p, game_mode: String = "Campaign", stage_number: int = 1, seed_value: int = 0, rush_fight: int = 0):
	profile = p
	mode = game_mode
	stage_index = maxi(1, stage_number)
	if seed_value == 0:
		rng.randomize()
	else:
		rng.seed = seed_value
	var campaign_like = mode == "Campaign" or mode == "Rush"
	gi = stage_index if campaign_like else mini(stage_index, Content.GENERIC_CAP)
	stage_data = BossRush.fight_stage(stage_index, rush_fight) if mode == "Rush" else Content.stage(stage_index)
	authored = campaign_like and not stage_data.waves.is_empty()
	difficulty = stage_data.difficulty if campaign_like else Content.generic_difficulty(gi)
	if mode == "Campaign": difficulty *= Content.campaign_pressure(stage_index)  # see Content.PRESSURE_FROM
	castle_max = 1400 * (1 + profile.data.upgrades.castle * 0.1)
	castle_hp = castle_max
	enemy_max = (1000 + gi * 150) * (1.4 if gi % 6 == 0 else 1.0)
	if authored and stage_data.keep_hp > 0.0:
		enemy_max = stage_data.keep_hp
	enemy_hp = enemy_max
	mana_max = 220 + profile.data.upgrades.capacity * 30
	income = 10 * (1 + profile.data.upgrades.income * 0.07 + profile.item_bonus(3))
	mana = minf(130, mana_max)
	if authored:
		if stage_data.objective_kind == "survive":
			objective = "Protect your keep for %d seconds" % stage_data.duration
			enemy_hp = INF
			enemy_max = INF
		elif stage_data.objective_kind == "boss":
			objective = "Defeat the Gatekeeper and destroy its keep"
		setup_campaign()
		if mode == "Rush":
			enemy_hp = INF  # only the boss matters (the Gatekeeper's own keep is not part of a Rush)
			enemy_max = INF
			objective = "Boss Rush %d: defeat %s" % [rush_fight + 1, BossRush.boss_name(stage_index)]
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
		objective = ["Sky raid: enemy air squadrons", "Rush: double speed, double income", "Last stand: hold for 120 seconds"][special]
		if special == 1:
			income *= 2
		if special == 2:
			enemy_hp = INF
			enemy_max = INF
	elif mode == "Hero":
		hero_game = HeroBattle.new(self)
		hero_game.setup()
	if mode != "Hero":
		hl = HeroLane.new(self)

func add_unit(spec: Dictionary, team: int, x: float) -> Dictionary:
	var u = spec.duplicate(true)
	u.merge({"id": next_id, "team": team, "x": x, "y": 380.0 if spec.flying else 480.0 + rng.randf_range(-10, 12), "hp_max": float(spec.hp), "cooldown": rng.randf_range(0.0, 0.3), "anim": rng.randf() * TAU, "hit": 0.0, "slow": 0.0, "poison": 0.0, "attacking": false, "hero": spec.get("hero", false), "born": time, "atk_t": -9.0, "hit_t": -9.0, "died_t": -9.0, "atk_x": x, "mv": 0.0, "moving": false, "kick": 0.0, "kick_t": -9.0, "stun": 0.0}, true)
	next_id += 1
	if u.has("spawner"):
		u["spawn_t"] = float(u.spawner.every) * 0.5
		u["spawn_i"] = 0
	if u.has("caster"):
		u.cooldown = u.interval * 0.7
		u["cast_x"] = -1.0
		u["cast_id"] = -1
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
	actions.summon += 1
	return true

func summon_status(role: int) -> String:
	if count_team(0) >= LIMIT / 2: return "Army full"
	var cd = spawn_cds.get(role, 0.0)
	if cd > 0: return "Wait %.1fs" % cd
	var cost = Content.unit(role, int(profile.data.ranks[role])).cost
	if cost > mana_max: return "Raise cap"
	if mana < cost: return "Need %d" % ceili(cost - mana)
	return "Ready"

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
	if hl != null: hl.on_deploy(u)
	events.append("hero")
	actions.hero += 1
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
	actions.boost += 1
	return true

func damage_unit(u: Dictionary, amount: float, indirect: bool = false):
	## `indirect` = ballista and spells (fired from anywhere on the map). Standing structures shrug off most of it, so
	## breaking them takes troops on the ground, not spell spam from the keep.
	if u.hp <= 0 or u.get("hidden", false):
		return
	var armor = 0.75 if u.kind in ["shield", "robot", "golem"] else 1.0
	if u.get("gatekeeper", false):
		armor = 0.2 if u.phase == "shield" else (1.5 if u.phase == "exposed" else 1.0)
	elif u.has("bkey"):
		armor = u.take
	elif u.has("armor"):
		armor = u.armor
	if u.team == 0 and buffs.get("guard", 0) > 0:
		armor *= 0.5
	if indirect and u.get("structure", false):
		armor *= STRUCTURE_INDIRECT
	if not aura_ward.is_empty() and u.team == 1 and not u.get("structure", false):
		for w in aura_ward:
			if absf(u.x - w[0]) <= w[1]:
				armor *= w[2]
				break
	var dealt = amount * armor
	if hl != null:
		dealt = hl.filter(u, dealt)
		if dealt <= -900.0: return  # the blow missed (Nyx's Phantom)
	u.hp -= dealt
	u.hit = 0.12
	u.hit_t = time
	if u.hp <= 0:
		u.died_t = time
		if u.get("gatekeeper", false): boss_defeated = true
		if u.has("bkey"):
			boss_defeated = true
			for o in units:
				if o.get("owner", -1) == u.id and o.hp > 0: o.hp = 0.0
		if u.get("wagon", false): finish(false)
		if u.team == 1:
			kills += 1
			mana = minf(mana_max, mana + 3)
			if hl != null: hl.on_kill(u)
		elif u.hero:
			hero_cooldown = 35
			if mode == "Hero":
				finish(false)
		if u.team == 0 and not u.hero and not u.get("wagon", false): losses += 1
		fx(u.x, u.y - 25, "burst", Color("d76540") if u.team else Color("448577"), {"s": 1.9 if u.get("boss", false) else (1.3 if u.hero else 1.0)})

# ---- render-only payloads (never read by the simulation; art.gd consumes them) ----
const FX_LIFE = {"meteor": 1.0, "comet": 1.3, "freeze": 0.9, "heal": 0.8, "rally": 0.8, "chain": 0.6, "guard": 0.9, "push": 0.8, "summon": 0.9, "air": 0.8, "quake": 0.9, "drain": 1.0, "haste": 0.8, "poison": 1.0, "repair": 1.0, "bow": 0.8, "power": 0.8, "stasis": 1.1, "revive": 1.1, "mana": 1.0, "boom": 0.7, "slam": 0.8, "hero0": 0.8, "hero1": 1.0, "hero2": 0.9, "hero3": 0.9, "hero4": 0.6, "hero5": 1.0, "burst": 0.6, "thorns": 0.9, "flame": 1.0, "frost": 1.1, "blink": 0.8, "breach": 1.0, "horn": 1.0, "frostbind": 0.9, "kaboom": 0.7, "spawn": 0.7,
	"hk_finish": 0.6, "hk_banner": 0.9, "hk_rise": 0.9, "hk_mark": 0.5, "hk_trap": 0.6, "hk_leap": 0.5, "hk_wall": 0.9, "hk_toss": 0.9, "hk_smoke": 0.8, "hk_flare": 0.7, "hk_wing": 0.8, "hk_flicker": 0.35}
const FLY_TIME = {"thorn": 0.3, "rime": 0.28,"bow": 0.26, "bomb": 0.34, "staff": 0.2, "star": 0.24, "robot": 0.16, "dragon": 0.22, "angel": 0.2, "medic": 0.3, "wings": 0.22, "siege": 0.42, "ballista": 0.3, "dagger": 0.2, "blade": 0.2, "spear": 0.2, "shield": 0.2, "golem": 0.2, "horse": 0.2}

## Effects are cosmetic. `kind` picks fx_<kind>() in art_fx.gd; `extra` carries kind-specific payload
## (pts, from_x, s, life ...) and may override life.
func fx(x: float, y: float, kind: String, color: Color, extra: Dictionary = {}):
	if effects.size() < 70:
		var life = extra.get("life", FX_LIFE.get(kind, 0.55))
		var e = {"x": x, "y": y, "kind": kind, "color": color, "life": life, "max": life}
		if not extra.is_empty():
			e.merge(extra, false)
		effects.append(e)

func projectile(from: Vector2, to: Vector2, team: int, kind: String, extra: Dictionary = {}):
	if shots.size() < 100:
		var fly = FLY_TIME.get(kind, 0.25)
		var s = {"from": from, "to": to, "team": team, "kind": kind, "life": fly + 0.14, "fly": fly}
		if not extra.is_empty():
			s.merge(extra, true)
		shots.append(s)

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
			damage_unit(u, damage, true)
	if absf(target_x - RIGHT) < 130:
		enemy_hp -= damage * 0.5
	fx(target_x, 450, "boom", Color("da6b43"))
	events.append("shoot")
	actions.aim += 1
	return true

func hero_skill() -> bool:
	if mode == "Hero":
		return hero_game.hero_skill()
	var h = hero_unit()
	if ended or h.is_empty() or hero_skill_cd > 0:
		return false
	hero_skill_cd = maxf(8, 19 - profile.item_bonus(2) * 20)
	var id = int(profile.data.hero)
	var kp = hl.skill_params(id)  # a level-1 hero gets exactly the base numbers (radius 300, 3.5x, heal 160, keep 140)
	var from_x = h.x
	if id == 4:
		h.x = minf(RIGHT - 100, h.x + 220)
		h.kick = h.x - from_x
		h.kick_t = time
	var pts: Array = []
	var hits = 0
	for u in units:
		if u.team == 1 and (absf(u.x - h.x) < kp.radius or id == 1):
			damage_unit(u, h.damage * kp.mult)
			hits += 1
			if pts.size() < 16: pts.append(Vector2(u.x, u.y))
			if id == 2:
				u.slow = 6.0
			if kp.slow > 0.0:
				u.slow = maxf(u.slow, kp.slow)
			hl.skill_hit(h, u, kp)
		elif u.team == 0 and id in [3, 5]:
			u.hp = minf(u.hp_max, u.hp + kp.heal)
			if kp.ward > 0.0: u["ward"] = maxf(float(u.get("ward", 0.0)), kp.ward)
	if id in [3, 5]:
		castle_hp = minf(castle_max, castle_hp + kp.keep)
	fx(h.x, h.y - 40, "hero%d" % id, Color("d76540"), {"from_x": from_x, "pts": pts, "r": kp.radius})
	hl.after_skill(h, id, hits, from_x, kp)
	events.append("skill")
	actions.ability += 1
	return true

func hero_skill2(aim: float = 0.0) -> bool:
	## The extra ability a hero learns at level 7 (hero_kit.gd): one more button, never more than two.
	if mode == "Hero":
		return hero_game.hero_technique()
	return hl.use_active(aim)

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
	var hit_pts: Array = []
	var targets = units.duplicate()
	if kind == "chain": targets.sort_custom(func(a, b): return a.x < b.x)
	for u in targets:
		if u.hp <= 0: continue
		if u.team == 1:
			match kind:
				"meteor":
					if absf(u.x - target_x) < 250:
						damage_unit(u, 150 * power, true)
				"freeze": u.slow = 6.0 * power
				"chain":
					if chain < 5:
						damage_unit(u, 100 * power, true)
						chain += 1
						hit_pts.append(Vector2(u.x, u.y - 35))
				"push":
					if not u.has("bkey") and not u.get("structure", false):
						var pushed = minf(RIGHT - 40, u.x + 220 * power)
						u.kick = pushed - u.x
						u.kick_t = time
						u.x = pushed
				"air":
					if u.flying:
						damage_unit(u, 160 * power, true)
						hit_pts.append(Vector2(u.x, u.y - 40))
				"quake":
					if not u.flying: damage_unit(u, 100 * power, true)
				"drain":
					damage_unit(u, 40 * power, true)
					mana = minf(mana_max, mana + 10)
					if hit_pts.size() < 14: hit_pts.append(Vector2(u.x, u.y - 40))
				"poison": u.poison = 8.0 * power
		elif kind == "heal":
			u.hp = minf(u.hp_max, u.hp + 120 * power)
	match kind:
		"heal": castle_hp = minf(castle_max, castle_hp + 100 * power)
		"repair": castle_hp = minf(castle_max, castle_hp + castle_max * 0.35 * power)
		"mana": mana = minf(mana_max, mana + 140 * power)
		"rally", "guard", "haste", "power", "bow":
			buffs[kind] = {"rally": 7.0, "guard": 8.0, "haste": 9.0, "power": 8.0, "bow": 10.0}[kind] * power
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
	fx(RIGHT - 20 if kind == "comet" else target_x, 435, kind, Color("da6b43"), {"pts": hit_pts})
	events.append("skill")
	if kind == "meteor": actions.aim += 1
	return true

func update(delta: float):
	if ended:
		return
	time += delta
	if mode == "Hero":
		hero_game.update(delta)
		return
	if authored: refresh_auras()
	var storm_now = storm_state()
	mana = minf(mana_max, mana + income * income_mult() * delta)
	ballista_cd = maxf(0, ballista_cd - delta)
	hero_cooldown = maxf(0, hero_cooldown - delta)
	hero_skill_cd = maxf(0, hero_skill_cd - delta)
	for key in spawn_cds: spawn_cds[key] = maxf(0, spawn_cds[key] - delta)
	for key in skill_cds: skill_cds[key] = maxf(0, skill_cds[key] - delta)
	for key in buffs: buffs[key] = maxf(0, buffs[key] - delta)
	foe_buff = maxf(0.0, foe_buff - delta)
	if hl != null: hl.update(delta)
	if authored:
		update_encounter(delta)
		wave = maxi(1, encounter_cursor)
		update_hazards(delta)
	else:
		wave = 1 + int(time / 25)
		if wave != last_wave:
			last_wave = wave
			events.append("wave")
		enemy_timer -= delta
		if enemy_timer <= 0:
			spawn_enemy()
			enemy_timer = maxf(0.9, 5.0 - gi * 0.08 - wave * 0.12)
	var friends_l: Array = []  # per-team lists (the unit set does not change inside the loop), halves the targeting scan
	var foes_l: Array = []
	for u in units:
		if u.team == 0: friends_l.append(u)
		else: foes_l.append(u)
	for u in units:
		if u.hp <= 0: continue
		u.cooldown -= delta
		u.hit = maxf(0, u.hit - delta)
		u.slow = maxf(0, u.slow - delta)
		u.stun = maxf(0, u.stun - delta)
		if u.poison > 0:
			u.poison -= delta
			var ht = u.hit_t
			damage_unit(u, 12 * delta)
			u.hit_t = ht  # render-only: poison ticks should not make a unit flinch every step
		if u.hp <= 0: continue
		if u.team == 1 and buffs.get("stasis", 0) > 0:
			u.moving = false
			u.mv = move_toward(u.mv, 0.0, delta * 8.0)
			continue
		if u.get("gatekeeper", false):
			update_gatekeeper(u, delta)
			continue
		if u.get("structure", false):
			update_structure(u, delta)
			continue
		if u.has("bkey"):
			update_boss(u, delta, storm_now)
			continue
		if u.stun > 0:
			u.moving = false
			u.attacking = false
			u.mv = move_toward(u.mv, 0.0, delta * 8.0)
			continue
		if u.get("wagon", false):
			update_wagon(u, delta, storm_now)
			continue
		var dir = 1 if u.team == 0 else -1
		var target: Dictionary = {}
		var nearest = INF
		for other in (foes_l if u.team == 0 else friends_l):
			if other.hp <= 0: continue
			if other.flying and not u.anti_air: continue
			if other.get("hidden", false): continue
			var dist = absf(other.x - u.x)
			if dist < nearest:
				nearest = dist
				target = other
		if u.get("raider", false):
			nearest = INF  # saboteurs ignore the army and run for the keep
			target = {}
		var reach = u.reach
		if storm_now == 2 and reach > 100.0 and not u.get("frostborn", false): reach *= 0.6
		var base_x = RIGHT if u.team == 0 else LEFT
		var at_base = absf(u.x - base_x) <= reach + 15
		u.attacking = nearest <= reach or at_base
		if u.has("caster"):
			if u.attacking and u.cooldown <= u.caster.tele and nearest <= reach and not target.is_empty():
				u.cast_x = target.x
				u.cast_id = target.id
			else:
				u.cast_x = -1.0
		if u.kind == "medic":
			for ally in units:
				if ally.team == u.team and ally.hp > 0 and ally.hp < ally.hp_max and absf(ally.x - u.x) < 170 and u.cooldown <= 0:
					ally.hp = minf(ally.hp_max, ally.hp + u.damage * 2)
					u.cooldown = u.interval
					u.atk_t = time
					fx(ally.x, ally.y - 40, "heal", Color("438976"))
		u.moving = not u.attacking
		u.mv = move_toward(u.mv, 1.0 if u.moving else 0.0, delta * 8.0)
		if not u.attacking:
			var speed = u.speed * (0.4 if u.slow > 0 else 1.0)
			if u.team == 0 and buffs.get("haste", 0) > 0: speed *= 2
			if mode == "Special" and special == 1: speed *= 2
			if authored: speed *= move_mods(u, storm_now)
			u.x = clampf(u.x + speed * dir * delta, LEFT, RIGHT)
		u.anim += delta * (10 if not u.attacking else 4)
		if u.attacking and u.cooldown <= 0:
			u.cooldown = u.interval * (0.5 if u.team == 0 and buffs.get("rally", 0) > 0 else 1.0)
			if authored: u.cooldown *= chill_factor(u)
			var damage = u.damage * (1.5 if u.team == 0 and buffs.get("power", 0) > 0 else 1.0)
			if u.team == 0 and hl != null: damage *= hl.out_mult(u)
			if authored and u.team == 1:
				damage *= war_mult(u)
				if foe_buff > 0.0: damage *= 1.25
			u.atk_t = time  # render-only: animation strike marker
			u.atk_x = target.x if nearest <= reach and not target.is_empty() else base_x
			if u.has("kamikaze"):
				explode(u, at_base)
				continue
			if u.has("caster"):
				if nearest <= reach and not target.is_empty(): cast_freeze(u, target)
				u.cast_x = -1.0
				continue
			if nearest <= reach and not target.is_empty():
				if u.hero and hl != null: damage = hl.pre_attack(u, target, damage)
				damage_unit(target, damage)
				if u.hero and hl != null: hl.post_attack(u, target, damage)
				if u.get("hit_slow", 0.0) > 0.0 and target.hp > 0: target.slow = maxf(target.slow, u.hit_slow)
				if u.reach > 100:
					projectile(Vector2(u.x, u.y - 40), Vector2(target.x, target.y - 30), u.team, u.kind, {"hid": u.hero_id} if u.hero else {})
				if u.kind in ["staff", "bomb", "dragon", "star"]:
					for other in units:
						if other.team != u.team and other.id != target.id and absf(other.x - target.x) < 75 and (u.anti_air or not other.flying): damage_unit(other, damage * 0.45)
			elif at_base:
				if u.kind == "siege": damage *= 2
				if u.team == 0: enemy_hp -= damage
				else: castle_hp -= damage
				projectile(Vector2(u.x, u.y - 40), Vector2(base_x, 430), u.team, u.kind)
	if not pending.is_empty():
		flush_pending()
	for u in units:
		if u.hp <= 0 and corpses.size() < 40: corpses.append(u)  # render-only: death animations
	units = units.filter(func(u): return u.hp > 0)
	if not corpses.is_empty(): corpses = corpses.filter(func(u): return time - u.died_t < 1.0)
	for s in shots: s.life -= delta
	shots = shots.filter(func(s): return s.life > 0)
	for e in effects: e.life -= delta
	effects = effects.filter(func(e): return e.life > 0)
	if ended: return
	if castle_hp <= 0: finish(false)
	elif mode == "Special" and special == 2 and time >= 120: finish(true)
	elif authored and stage_data.objective_kind == "survive" and time >= stage_data.duration: finish(true)
	elif authored and stage_data.objective_kind == "break" and structures_total > 0 and structures_alive() == 0: finish(true)
	elif authored and stage_data.boss_only and boss_defeated: finish(true)
	elif enemy_hp <= 0 and (not authored or stage_data.objective_kind != "boss" or boss_defeated): finish(true)
	elif authored and stage_data.time_limit > 0.0 and time >= stage_data.time_limit: finish(false)

func update_encounter(delta: float):
	while encounter_cursor < stage_data.waves.size() and time >= stage_data.waves[encounter_cursor][0]:
		var entry = stage_data.waves[encounter_cursor]
		var squad: Array = entry[2]
		var extra = int(round((float(stage_data.mass) - 1.0) * squad.size()))
		for i in squad.size() + maxi(0, extra):
			var token = squad[i % squad.size()]
			if token is String and token == "boss":
				if i < squad.size(): spawn_boss()
			elif count_team(1) < LIMIT / 2:
				add_unit(make_spec(token), 1, RIGHT - 45)
		encounter_cursor += 1
		events.append("wave")
	if time >= next_raid:
		var raid = stage_data.raid
		for i in int(raid.n):
			if count_team(1) < LIMIT / 2: add_unit(Content.foe("saboteur"), 1, RIGHT - 45 + i * 14.0)
		next_raid += float(raid.every)
		events.append("wave")
	if stage_data.objective_kind == "boss" and stage_data.boss_key == "" and time >= stage_data.get("gate_at", 20.0) and not boss_spawned:
		spawn_gatekeeper()
	if encounter_cursor >= stage_data.waves.size():
		reinforcement_timer -= delta
		if reinforcement_timer <= 0:
			spawn_enemy()
			reinforcement_timer = stage_data.reinf_every

func make_spec(token) -> Dictionary:
	## Wave / reinforcement entry -> unit spec: role id, [role, rank], or a Content.FOES key.
	if token is String: return Content.foe(token)
	if token is Array: return Content.unit(int(token[0]), int(token[1]))
	return Content.unit(int(token), int(stage_data.rank))

func encounter_hint() -> String:
	if mode == "Hero": return hero_game.hint
	if not authored: return ""
	var boss = gatekeeper()
	if not boss.is_empty():
		return "Gatekeeper, %d HP. %s" % [maxf(0, boss.hp), {"shield": "Shield up: 80% of damage blocked.", "windup": "Slam in %.1fs: leave the marked ground!" % boss.phase_time, "exposed": "Exposed: +50% damage taken."}[boss.phase]]
	var bu = boss_unit()
	if not bu.is_empty():
		var boss_text = "%s, %d HP. %s" % [bu.name, maxf(0, bu.hp), boss_label(bu)]
		var env_b = env_hint()
		return boss_text if env_b == "" else boss_text + "     " + env_b
	var env = env_hint()
	var base = ""
	if encounter_cursor < stage_data.waves.size():
		var entry = stage_data.waves[encounter_cursor]
		base = "Next: %s in %ds" % [entry[1], maxi(0, ceili(entry[0] - time))]
	elif stage_data.objective_kind == "survive":
		base = "Hold the line: %ds remaining" % maxi(0, ceili(stage_data.duration - time))
	else:
		base = "Finish the advance. Protect your keep."
	return base if env == "" else base + "     " + env

func gatekeeper() -> Dictionary:
	for u in units:
		if u.get("gatekeeper", false) and u.hp > 0: return u
	return {}

func spawn_gatekeeper():
	if boss_spawned or count_team(1) >= LIMIT / 2: return
	var spec = Content.unit(14)
	spec.merge({"name": "Gatekeeper", "hp": 850.0, "speed": 32.0, "boss": true, "gatekeeper": true, "phase": "shield", "phase_time": 3.0, "slam_x": 0.0, "boss_kind": "gatekeeper", "slam_t": -9.0}, true)
	add_unit(spec, 1, RIGHT - 45)
	boss_spawned = true

func update_gatekeeper(u: Dictionary, delta: float):
	u.anim += delta * 4
	u.phase_time = maxf(0, u.phase_time - delta)
	u.attacking = u.phase == "windup"
	u.moving = false
	if u.phase == "shield":
		var near = absf(u.x - LEFT) < 180
		for ally in units:
			if ally.team == 0 and ally.hp > 0 and not ally.flying and absf(ally.x - u.x) < 180: near = true
		if near and u.phase_time <= 0:
			u.phase = "windup"
			u.phase_time = 2.0
			u.slam_x = u.x - 70
			events.append("wave")
		elif not near:
			u.moving = true
			u.x = maxf(LEFT + 60, u.x - u.speed * delta * (0.4 if u.slow > 0 else 1.0))
		u.mv = move_toward(u.mv, 1.0 if u.moving else 0.0, delta * 8.0)
	elif u.phase == "windup" and u.phase_time <= 0:
		for ally in units:
			if ally.team == 0 and not ally.flying and absf(ally.x - u.slam_x) < 180:
				damage_unit(ally, 65 * sqrt(difficulty))
		if absf(LEFT - u.slam_x) < 180: castle_hp -= 90
		u.slam_t = time  # render-only
		fx(u.slam_x, 475, "slam", Color("d76540"))
		events.append("shoot")
		u.phase = "exposed"
		u.phase_time = 4.0
	elif u.phase == "exposed" and u.phase_time <= 0:
		u.phase = "shield"
		u.phase_time = 3.0

func spawn_enemy():
	if count_team(1) >= LIMIT / 2: return
	if authored:
		if stage_data.objective_kind == "boss" and stage_data.boss_key == "" and not boss_spawned and time >= stage_data.get("gate_at", 20.0):
			spawn_gatekeeper()
			return
		var roles = stage_data.reinforcements
		add_unit(make_spec(roles[reinforcement_cursor % roles.size()]), 1, RIGHT - 45)
		reinforcement_cursor += 1
		return
	var max_role = mini(15, 2 + gi / 2 + wave / 3)
	var role = rng.randi_range(0, max_role)
	if wave == 1 and time < 14: role = 0
	if mode == "Special" and special == 0: role = [8, 11, 13][rng.randi_range(0, 2)]
	var rank = mini(4, maxi(0, (gi - 8) / 7))
	var spec = Content.unit(role, rank)
	if mode == "Campaign" and gi % 6 == 0 and not boss_spawned and time >= 20:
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
		return hero_game.stars()
	return 1 + int(castle_hp / castle_max > 0.4) + int(castle_hp / castle_max > 0.75)

# =============================================================================================================
# Campaign systems. Everything below is driven by stage_data (hazards, structures, blizzard, tide, goal_x,
# boss_key, time_limit) plus Content.FOES / Content.BOSSES; nothing here is specific to one level.
# =============================================================================================================
const VENT_DPS = 40.0
const STRUCTURE_INDIRECT = 0.3  # share of ballista / spell damage that standing structures take
const BRIAR_SLOW = 0.45

func setup_campaign():
	for h in stage_data.hazards:
		hazards.append(h.duplicate(true))
	for s in stage_data.structures:
		var u = add_unit(Content.foe(s.foe), 1, float(s.x))
		u["objective"] = true
	structures_total = stage_data.structures.size()
	if not stage_data.raid.is_empty():
		next_raid = float(stage_data.raid.first)
	var kind = stage_data.objective_kind
	if kind == "break":
		objective = "Destroy every enemy structure"
		enemy_hp = INF
		enemy_max = INF
	elif kind == "escort":
		objective = "Escort the supply wagon to the waystation"
		enemy_hp = INF
		enemy_max = INF
		goal_x = float(stage_data.goal_x)
		var w = add_unit(Content.foe("wagon"), 0, LEFT + 110.0)
		wagon_id = w.id
	elif kind == "boss" and stage_data.boss_key != "":
		objective = "Defeat %s" % Content.boss(stage_data.boss_key).name.replace("The ", "the ")
		if stage_data.boss_only:
			enemy_hp = INF
			enemy_max = INF
	if stage_data.time_limit > 0.0:
		objective = "Destroy the enemy stronghold within %d seconds" % int(stage_data.time_limit)

func unit_by_id(id: int) -> Dictionary:
	for u in units:
		if u.id == id and u.hp > 0: return u
	return {}

func structures_alive() -> int:
	var n = 0
	for u in units:
		if u.get("objective", false) and u.hp > 0: n += 1
	return n

func queue_spawn(token, x: float, owner_id: int = -1):
	pending.append([token, x, owner_id])

func flush_pending():
	for p in pending:
		if count_team(1) >= LIMIT / 2: break
		var u = add_unit(make_spec(p[0]), 1, clampf(float(p[1]), LEFT + 40.0, RIGHT))
		if p[2] >= 0: u["owner"] = p[2]
		fx(u.x, u.y - 30, "spawn", Color("8a6fd6"))
	pending.clear()

func refresh_auras():
	aura_ward.clear()
	aura_chill.clear()
	aura_war.clear()
	siphon_total = 0.0
	for u in units:
		if u.hp <= 0 or u.team != 1: continue
		if u.has("ward"): aura_ward.append([u.x, u.ward.r, u.ward.take])
		if u.has("chill"): aura_chill.append([u.x, u.chill.r, u.chill.mult])
		if u.has("war"): aura_war.append([u.x, u.war.r, u.war.dmg])
		if u.has("siphon"): siphon_total += u.siphon

func chill_factor(u: Dictionary) -> float:
	if u.team == 0:
		for c in aura_chill:
			if absf(u.x - c[0]) <= c[1]: return c[2]
	return 1.0

func war_mult(u: Dictionary) -> float:
	for w in aura_war:
		if absf(u.x - w[0]) <= w[1]: return w[2]
	return 1.0

func warded(u: Dictionary) -> bool:
	for w in aura_ward:
		if absf(u.x - w[0]) <= w[1]: return true
	return false

## 0 = clear, 1 = warning (3s before), 2 = storm
func storm_state() -> int:
	if not authored or stage_data.blizzard.is_empty(): return 0
	var b = stage_data.blizzard
	var t = time - b.first
	if t < 0.0: return 0
	var c = fposmod(t, b.period)
	if c < b.warn: return 1
	if c < b.warn + b.dur: return 2
	return 0

## +1 = ebb (carries ground units toward the enemy keep), -1 = flood (toward yours), 0 = slack water
func tide_dir() -> int:
	if not authored or stage_data.tide.is_empty(): return 0
	var td = stage_data.tide
	var c = fposmod(time, td.ebb + td.slack + td.flood + td.slack)
	if c < td.ebb: return 1
	if c < td.ebb + td.slack: return 0
	if c < td.ebb + td.slack + td.flood: return -1
	return 0

## [name, seconds until it changes]
func tide_info() -> Array:
	var td = stage_data.tide
	var total = td.ebb + td.slack + td.flood + td.slack
	var c = fposmod(time, total)
	if c < td.ebb: return ["Ebb tide ends", td.ebb - c]
	if c < td.ebb + td.slack: return ["Slack water, flood follows", td.ebb + td.slack - c]
	if c < td.ebb + td.slack + td.flood: return ["Flood tide ends", td.ebb + td.slack + td.flood - c]
	return ["Slack water, ebb follows", total - c]

func env_hint() -> String:
	var parts: Array = []
	var s = storm_state()
	if s == 1:
		var b = stage_data.blizzard
		parts.append("Blizzard in %.0fs" % maxf(0.0, b.warn - fposmod(time - b.first, b.period)))
	elif s == 2:
		var b2 = stage_data.blizzard
		parts.append("Blizzard: slow, short range, half ink (%.0fs)" % maxf(0.0, b2.warn + b2.dur - fposmod(time - b2.first, b2.period)))
	if not stage_data.tide.is_empty():
		var ti = tide_info()
		parts.append("%s in %.0fs" % [ti[0], ti[1]])
	if foe_buff > 0.0:
		parts.append("War horn: %.0fs" % foe_buff)
	if next_raid - time <= 4.0 and next_raid < 1.0e8:
		parts.append("Saboteurs in %ds" % maxi(0, ceili(next_raid - time)))
	return "   ".join(parts)

func income_mult() -> float:
	if not authored: return 1.0
	var m = 1.0
	if storm_state() == 2: m *= 0.5
	if siphon_total > 0.0: m *= maxf(0.35, 1.0 - siphon_total)
	return m

func income_rate() -> float:
	return income * income_mult()

func move_mods(u: Dictionary, storm_now: int) -> float:
	var m = 1.0
	if not u.flying:
		if not u.get("briarproof", false):
			for h in hazards:
				if h.kind == "briar" and absf(u.x - h.x) <= h.w * 0.5:
					m *= BRIAR_SLOW
					break
		var td = tide_dir()
		if td != 0 and not u.get("swimmer", false):
			m *= 1.6 if td == (1 if u.team == 0 else -1) else 0.55
	if storm_now == 2 and not u.get("frostborn", false): m *= 0.7
	if u.team == 1 and foe_buff > 0.0: m *= 1.35
	return m

## [state, fraction through the current state]: 0 dormant, 1 warning, 2 burning
func vent_state(h: Dictionary) -> int:
	var c = fposmod(time + h.get("phase", 0.0), h.period)
	if c < h.period - h.warn - h.burn: return 0
	if c < h.period - h.burn: return 1
	return 2

func update_hazards(delta: float):
	var expired = false
	for h in hazards:
		if h.has("ttl"):
			h.ttl -= delta
			if h.ttl <= 0.0: expired = true
	if expired:
		hazards = hazards.filter(func(h): return not h.has("ttl") or h.ttl > 0.0)
	for h in hazards:
		if h.kind == "vent" and vent_state(h) == 2:
			for u in units:
				if u.hp > 0 and not u.flying and not u.get("fireproof", false) and not u.get("structure", false) and absf(u.x - h.x) <= h.w * 0.5:
					var ht = u.hit_t
					damage_unit(u, VENT_DPS * delta)
					u.hit_t = ht

func update_structure(u: Dictionary, delta: float):
	u.anim += delta * 2.0
	u.moving = false
	u.attacking = false
	if not u.has("spawner"): return
	var sp = u.spawner
	u.spawn_t -= delta
	if u.spawn_t > 0.0: return
	u.spawn_t = sp.every
	var alive = 0
	for o in units:
		if o.get("owner", -1) == u.id and o.hp > 0: alive += 1
	if alive >= sp.cap: return
	queue_spawn(sp.foes[u.spawn_i % sp.foes.size()], u.x - 36.0, u.id)
	u.spawn_i += 1
	u.atk_t = time  # render-only: spawn pulse

func update_wagon(u: Dictionary, delta: float, storm_now: int):
	u.moving = false
	u.attacking = false
	var blocked = false
	for o in units:
		if o.team == 1 and o.hp > 0 and not o.flying and not o.get("structure", false) and o.x > u.x and o.x - u.x < 120.0: blocked = true
	if not blocked:
		u.moving = true
		u.x += u.speed * (0.4 if u.slow > 0 else 1.0) * move_mods(u, storm_now) * delta
	u.mv = move_toward(u.mv, 1.0 if u.moving else 0.0, delta * 8.0)
	u.anim += delta * (10 if u.moving else 4)
	if goal_x > 0.0 and u.x >= goal_x:
		finish(true)

func explode(u: Dictionary, at_base: bool):
	var k = u.kamikaze
	var dmg = float(k.dmg) * sqrt(difficulty) * 0.85
	for o in units:
		if o.team == 0 and o.hp > 0 and not o.flying and absf(o.x - u.x) <= k.r:
			damage_unit(o, dmg)
	if at_base or absf(u.x - LEFT) <= k.r:
		castle_hp -= float(k.keep) * sqrt(difficulty) * 0.85
	fx(u.x, u.y - 25, "kaboom", Color("ff9a4d"))
	events.append("shoot")
	u.hp = 0.0
	u.died_t = time

func cast_freeze(u: Dictionary, target: Dictionary):
	var t = unit_by_id(int(u.cast_id))
	if t.is_empty(): t = target
	t.stun = maxf(t.stun, float(u.caster.stun))
	fx(t.x, t.y - 30, "frostbind", Color("9fd3e6"))
	projectile(Vector2(u.x, u.y - 40), Vector2(t.x, t.y - 30), 1, "rime")
	events.append("shoot")

# ---- general boss state machine ---------------------------------------------------------------------------------
func boss_unit() -> Dictionary:
	for u in units:
		if u.has("bkey") and u.hp > 0: return u
	return {}

func boss_label(u: Dictionary) -> String:
	return str(u.blabel).replace("{t}", "%.1f" % u.bt).replace("{n}", str(crystals_alive(u)))

func crystals_alive(u: Dictionary) -> int:
	var n = 0
	for o in units:
		if o.get("owner", -1) == u.id and o.get("foe_key", "") == "crystal" and o.hp > 0: n += 1
	return n

func spawn_boss():
	var key = stage_data.boss_key
	if key == "" or boss_spawned: return
	var def = Content.boss(key)
	var spec = {"role": -2, "rank": 0, "name": def.name, "kind": def.kind, "cost": 0, "hp": float(def.hp), "damage": 0.0, "speed": float(def.speed), "reach": float(def.reach), "interval": 2.0, "flying": false, "anti_air": false, "description": "", "boss": true, "boss_kind": def.boss_kind, "bkey": key, "bs": "", "bt": 0.0, "bt_max": 1.0, "bphase_i": -1, "bi": -1, "take": 1.0, "icon": "shield", "blabel": "", "hidden": false, "zones": [], "travel_to": -1.0, "travel_from": 0.0, "slam_t": -9.0, "bfx": def.fx}
	for k in ["fireproof", "frostborn", "swimmer"]:
		if def.get(k, false): spec[k] = true
	var u = add_unit(spec, 1, RIGHT - 45)
	boss_spawned = true
	boss_next(u)
	events.append("wave")

func boss_next(u: Dictionary):
	var def = Content.boss(u.bkey)
	var frac = u.hp / u.hp_max
	var pi = 0
	for i in def.phases.size():
		if frac <= def.phases[i].hp: pi = i
	if pi != u.bphase_i:
		u.bphase_i = pi
		u.bi = -1
		if pi > 0: events.append("wave")
	var cycle = def.phases[pi].cycle
	u.bi = (u.bi + 1) % cycle.size()
	boss_set_state(u, cycle[u.bi])

func boss_set_state(u: Dictionary, id: String):
	var st = Content.boss(u.bkey).states[id]
	u.bs = id
	u.bt = float(st.t)
	u.bt_max = float(st.t)
	u.take = float(st.take)
	u.icon = st.get("icon", "shield")
	u.blabel = st.label
	u.hidden = st.get("hidden", false)
	u.zones = []
	u.travel_to = -1.0
	for a in st.get("enter", []):
		boss_action(u, a)

func boss_end_state(u: Dictionary):
	var st = Content.boss(u.bkey).states[u.bs]
	for a in st.get("exit", []):
		boss_action(u, a)
	if st.get("until", "") == "crystals":
		for o in units:
			if o.get("owner", -1) == u.id and o.get("foe_key", "") == "crystal": o.hp = 0.0
	u.hidden = false
	u.zones = []
	boss_next(u)

func front_x() -> float:
	var best = -1.0
	for o in units:
		if o.team == 0 and o.hp > 0 and not o.flying and o.x > best: best = o.x
	return best

func boss_action(u: Dictionary, a: Dictionary):
	match a["do"]:
		"mark":
			var w = float(a.get("w", 190.0))
			var zs: Array = []
			match a.get("anchor", "front"):
				"front":
					var fx0 = front_x()
					if fx0 < 0.0: fx0 = LEFT + 300.0
					fx0 = clampf(fx0, LEFT + 80.0, u.x - 40.0)
					for i in int(a.get("n", 1)):
						var cx = maxf(LEFT + w * 0.3, fx0 - i * float(a.get("gap", 150.0)))
						zs.append([cx - w * 0.5, cx + w * 0.5])
				"ahead":
					zs.append([maxf(LEFT - 40.0, u.x + float(a.a)), u.x + float(a.b)])
				"self":
					zs.append([u.x - w * 0.5, u.x + w * 0.5])
			u.zones = zs
		"strike":
			var dmg = float(a.dmg) * sqrt(difficulty)
			for o in units:
				if o.team != 0 or o.hp <= 0 or (o.flying and not a.get("air", false)): continue
				for z in u.zones:
					if o.x >= z[0] and o.x <= z[1]:
						damage_unit(o, dmg)
						if a.get("stun", 0.0) > 0.0: o.stun = maxf(o.stun, float(a.stun))
						break
			for z in u.zones:
				fx((z[0] + z[1]) * 0.5, 475, a.get("fx", "slam"), Color("d76540"), {"w": z[1] - z[0]})
				if z[0] <= LEFT + 110.0 and float(a.get("keep", 0.0)) > 0.0: castle_hp -= float(a.keep)
			u.slam_t = time
			u.atk_t = time
			events.append("shoot")
		"hazard":
			for z in u.zones:
				hazards.append({"kind": a.kind, "x": (z[0] + z[1]) * 0.5, "w": z[1] - z[0], "ttl": float(a.ttl)})
		"blink":
			if not u.zones.is_empty():
				var nx = clampf((u.zones[0][0] + u.zones[0][1]) * 0.5, LEFT + 220.0, RIGHT - 120.0)
				u.kick = nx - u.x
				u.kick_t = time
				fx(u.x, 440, "blink", Color("8a6fd6"))
				u.x = nx
		"travel":
			if not u.zones.is_empty():
				u.travel_from = u.x
				u.travel_to = clampf((u.zones[0][0] + u.zones[0][1]) * 0.5, LEFT + 220.0, RIGHT - 120.0)
		"summon":
			var i = 0
			for token in a.foes:
				queue_spawn(token, u.x - 50.0 - i * 28.0, -1)
				i += 1
		"structure":
			queue_spawn(a.foe, clampf(u.x + float(a.dx), LEFT + 200.0, RIGHT - 60.0), u.id)
		"crystals":
			var offs = [-130.0, 130.0] if int(a.n) == 2 else [-190.0, 90.0, 230.0]
			for o in offs:
				queue_spawn("crystal", clampf(u.x + o, LEFT + 200.0, RIGHT - 60.0), u.id)
		"horn":
			foe_buff = float(a.dur)
			fx(u.x, 430, "horn", Color("d76540"))
			events.append("wave")

func update_boss(u: Dictionary, delta: float, storm_now: int):
	var def = Content.boss(u.bkey)
	var st = def.states[u.bs]
	u.anim += delta * 4.0
	u.bt = maxf(0.0, u.bt - delta)
	u.attacking = u.icon == "warn"
	u.moving = false
	var near = u.x <= LEFT + 260.0
	for o in units:
		if o.team == 0 and o.hp > 0 and not o.flying and absf(o.x - u.x) < float(def.stop): near = true
	if u.travel_to >= 0.0:
		var k = 1.0 - u.bt / u.bt_max
		u.x = lerpf(u.travel_from, u.travel_to, clampf(k, 0.0, 1.0))
	elif st.get("move", 0.0) > 0.0 and not near:
		u.moving = true
		var sp = u.speed * float(st.move) * (0.4 if u.slow > 0 else 1.0)
		if storm_now == 2 and not u.get("frostborn", false): sp *= 0.7
		u.x = maxf(LEFT + 60.0, u.x - sp * delta)
	u.mv = move_toward(u.mv, 1.0 if u.moving else 0.0, delta * 8.0)
	var done = u.bt <= 0.0 and (not st.get("needs_near", false) or near)
	if st.get("until", "") == "crystals" and crystals_alive(u) == 0 and u.bt_max - u.bt > 0.5: done = true
	if done: boss_end_state(u)

## [title, value] for the right-hand HUD panel: what the player is working toward on this stage.
func goal_status() -> Array:
	if (mode != "Campaign" and mode != "Rush") or not authored:
		return ["Enemy stronghold", "Endless" if is_inf(enemy_hp) else "%d / %d" % [maxf(0, enemy_hp), enemy_max]]
	match stage_data.objective_kind:
		"survive":
			return ["Enemy stronghold", "%ds to hold" % maxi(0, ceili(stage_data.duration - time))]
		"break":
			return ["Structures", "%d / %d standing" % [structures_alive(), structures_total]]
		"escort":
			var w = unit_by_id(wagon_id)
			return ["Supply wagon", "%d%% of the road, %d HP" % [roundi(100.0 * clampf((w.x - LEFT) / (goal_x - LEFT), 0.0, 1.0)), maxf(0, w.hp)] if not w.is_empty() else "Lost"]
		"boss":
			if stage_data.boss_key != "":
				var bu = boss_unit()
				return ["Boss", "%s, %d HP" % [Content.boss(stage_data.boss_key).name.replace("The ", ""), maxf(0, bu.hp)] if not bu.is_empty() else ("Defeated" if boss_defeated else "Arriving")]
			if mode == "Rush":
				var gk = gatekeeper()
				return ["Boss", "Gatekeeper, %d HP" % maxf(0, gk.hp) if not gk.is_empty() else ("Defeated" if boss_defeated else "Arriving")]
	if stage_data.time_limit > 0.0:
		return ["Enemy stronghold", "%d / %d   (%ds)" % [maxf(0, enemy_hp), enemy_max, maxi(0, ceili(stage_data.time_limit - time))]]
	return ["Enemy stronghold", "Endless" if is_inf(enemy_hp) else "%d / %d" % [maxf(0, enemy_hp), enemy_max]]

## True while the field is showing a warning the player may need to react to: a marked boss strike (the hero can step out
## of the ground), a Rimecaller's ring, a blizzard about to land, a saboteur raid about to launch. main.gd drops battle
## speed back to 1x while this is true, so a 2.2 s telegraph is never 0.7 s of real time. Read-only: it never changes the simulation.
func telegraph_active() -> bool:
	if ended or mode == "Hero": return false
	if storm_state() == 1: return true
	if next_raid < 1.0e8 and next_raid - time <= 4.0 and next_raid >= time: return true
	for u in units:
		if u.hp <= 0 or u.team != 1: continue
		if u.get("gatekeeper", false) and u.phase == "windup": return true
		if u.has("bkey") and (u.icon == "warn" or not u.zones.is_empty()): return true
		if u.get("cast_x", -1.0) >= 0.0: return true
	return false
