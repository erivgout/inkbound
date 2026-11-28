extends RefCounted
## HERO KIT IN LANE BATTLES - the rules for what a levelled hero can do on the lane (Campaign, Quick, Hell, Special, Boss Rush).
## Owned by Battle (battle.hl). Pure simulation, deterministic under the battle seed: it draws from the battle's RNG only when
## an unlock that needs chance (Phantom) is known, so a level-1 hero plays exactly as it always did.
## The data (levels, names, text, numbers) is hero_kit.gd; the Ink Trial's version of the same unlocks is hero_battle.gd.
##
## WHAT THE PLAYER CONTROLS   Deploy, the hero's skill button, and from level 7 one extra ability (second hero button: use_active).
##                            Everything else is a passive or a reaction that triggers on its own, so the HUD never grows past
##                            two hero buttons. Positional abilities (Snare trap, Cinder wall) land where the player has aimed.
## HOOKS (called by battle.gd)  on_deploy, update, pre_attack / post_attack (the hero's own swings), filter (every damage that
##                            lands), on_kill, skill_params / after_skill (the hero skill), use_active, out_mult.
## RENDER-ONLY STATE the artist reads: zones (banner, wall, snare, sun), unit fields mark / burn / ward / bnr / aura / hidden.
const Kit = preload("res://scripts/hero_kit.gd")

var _bw: WeakRef
var b:
	get: return _bw.get_ref() if _bw != null else null
	set(value): _bw = weakref(value)
var hid = -1
var level = 1
var zones: Array = []       # {kind, x, r, ttl, max, tick, dmg}
var cd2 = 0.0               # recovery of the extra ability (the HUD reads it)
var cd2_max = 1.0
var swings = 0
var once: Dictionary = {}   # per-deployment one-shots
var tm: Dictionary = {}     # timers: parting, aegis, lastb, away, vanish, dr
var queue: Array = []       # delayed effects: {t, kind, x, ...}
var base_dmg = 30.0         # the hero's damage when last deployed (burn and zones scale from it)

func _init(battle):
	b = battle

func has(id: String) -> bool:
	return hid >= 0 and Kit.has(hid, level, id)

func has_active() -> bool:
	return hid >= 0 and Kit.has_active(hid, level)

func n(key: String) -> float:
	return Kit.n(key)

func pct(key: String) -> float:
	return Kit.pct(key)

func tmr(key: String) -> float:
	return float(tm.get(key, 0.0))

# =============================================================================================
# deploy / tick
# =============================================================================================
func on_deploy(u: Dictionary):
	hid = int(u.get("hero_id", -1))
	level = b.profile.hero_level(hid)
	base_dmg = float(u.damage)
	once.clear()
	swings = 0
	tm = {"parting": 0.0, "aegis": n("aegis_cd"), "lastb": 0.0, "away": 0.0, "vanish": 0.0, "dr": 0.0}
	if has_active():
		cd2 = maxf(cd2, 3.0)

func active_name() -> String:
	return String(Kit.active(hid).get("name", ""))

func active_ready() -> bool:
	return cd2 <= 0.0

func update(dt: float):
	if hid < 0 or (level < 2 and zones.is_empty() and queue.is_empty()):
		return
	var h = b.hero_unit()
	cd2 = maxf(0.0, cd2 - dt)
	for k in tm:
		tm[k] = maxf(0.0, float(tm[k]) - dt)
	if not h.is_empty():
		base_dmg = float(h.damage)
		if h.get("hidden", false) and tmr("vanish") <= 0.0:
			h["hidden"] = false
	var burning = 0
	for u in b.units:
		if u.hp <= 0: continue
		if u.team == 1:
			var m = float(u.get("mark", 0.0))
			if m > 0.0: u["mark"] = maxf(0.0, m - dt)
			var bt = float(u.get("burn", 0.0))
			if bt > 0.0:
				u["burn"] = maxf(0.0, bt - dt)
				burning += 1
				var ht = u.hit_t
				b.damage_unit(u, float(u.get("burn_dps", 0.0)) * dt, true)
				u.hit_t = ht  # a burn tick should not make the unit flinch every step
		else:
			var bn = float(u.get("bnr", 0.0))
			if bn > 0.0: u["bnr"] = maxf(0.0, bn - dt)
			var au = float(u.get("aura", 0.0))
			if au > 0.0: u["aura"] = maxf(0.0, au - dt)
	if h.is_empty():
		_tick_zones(dt)
		_tick_queue(dt)
		return
	if has("pyromania"):
		var extra = minf(float(burning), n("pyro_max")) * pct("pyro_cd")
		if extra > 0.0:
			b.hero_skill_cd = maxf(0.0, b.hero_skill_cd - dt * extra)
			cd2 = maxf(0.0, cd2 - dt * extra)
	if has("bastion"):
		for u in b.units:
			if u.team == 0 and u.hp > 0 and not u.hero and absf(u.x - h.x) <= n("bast_r"):
				u["aura"] = 0.35
	if has("parting") and tmr("parting") <= 0.0 and hid == 1:
		_parting_shot(h)
	if has("aegis") and tmr("aegis") <= 0.0:
		_aegis(h)
	_tick_zones(dt)
	_tick_queue(dt)

func _tick_zones(dt: float):
	for z in zones:
		z.ttl -= dt
		match z.kind:
			"banner":
				for u in b.units:
					if u.team == 0 and u.hp > 0 and absf(u.x - z.x) <= z.r:
						u["bnr"] = 0.35
			"wall":
				z.tick -= dt
				if z.tick <= 0.0:
					z.tick += 0.4
					for u in b.units:
						if u.team == 1 and u.hp > 0 and not u.flying and not u.get("structure", false) and absf(u.x - z.x) <= z.r:
							ignite(u, 3.0)
			"snare":
				for u in b.units:
					if u.team == 1 and u.hp > 0 and not u.flying and not u.get("structure", false) and not u.get("hidden", false) and absf(u.x - z.x) <= z.r:
						b.damage_unit(u, z.dmg)
						_root(u, n("snare_stun"))
						mark(u)
						b.fx(z.x, 470.0, "hk_trap", Color("dba73f"), {"sfx": "spell_stasis"})
						z.ttl = 0.0
						break
			"sun":
				z.tick -= dt
				if z.tick <= 0.0:
					z.tick += 0.5
					for u in b.units:
						if u.hp <= 0 or absf(u.x - z.x) > z.r: continue
						if u.team == 0:
							u.hp = minf(u.hp_max, u.hp + u.hp_max * pct("zen_heal") * 0.5)
						elif not u.get("structure", false):
							var ht = u.hit_t
							b.damage_unit(u, z.dmg, true)
							u.hit_t = ht
	zones = zones.filter(func(z): return z.ttl > 0.0)

func _tick_queue(dt: float):
	for q in queue:
		q.t -= dt
	var due = queue.filter(func(q): return q.t <= 0.0)
	queue = queue.filter(func(q): return q.t > 0.0)
	for q in due:
		match q.kind:
			"after":
				var pts: Array = []
				for u in b.units:
					if u.team == 1 and u.hp > 0 and absf(u.x - q.x) < 300.0:
						b.damage_unit(u, q.dmg)
						if pts.size() < 16: pts.append(Vector2(u.x, u.y))
				b.fx(q.x, 440.0, "hero4", Color("8a6fd6"), {"from_x": q.x - 110.0, "pts": pts})
			"twin":
				_nova_burst(q.x, q.dmg, q.r, q.det)

# =============================================================================================
# the hero's own attacks
# =============================================================================================
func out_mult(u: Dictionary) -> float:
	## Damage dealt by an allied unit: the war banner's bonus.
	return 1.0 + pct("ban_dmg") if float(u.get("bnr", 0.0)) > 0.0 else 1.0

func pre_attack(u: Dictionary, target: Dictionary, damage: float) -> float:
	u["fin"] = false
	match hid:
		0:
			if has("finisher"):
				swings += 1
				if swings % 3 == 0:
					u["fin"] = true
					damage *= 1.0 + pct("fin_pct")
		4:
			if has("edge") and not target.get("fb", false):
				target["fb"] = true
				damage *= 1.0 + pct("edge_pct")
			if has("vanish") and tmr("vanish") > 0.0:
				tm["vanish"] = 0.0
				u["hidden"] = false
				damage *= 1.0 + pct("van_pct")
				b.fx(target.x, target.y - 40.0, "hs_hit", Color("c8b8ff"), {"life": 0.25, "big": 1.0})
			if has("executioner") and not _is_boss(target) and target.hp < target.hp_max * pct("exe_hp"):
				damage *= 1.0 + pct("exe_pct")
	return damage

func post_attack(u: Dictionary, target: Dictionary, damage: float):
	match hid:
		0:
			if u.get("fin", false):
				for o in b.units:
					if o.team == 1 and o.hp > 0 and o.id != target.id and absf(o.x - target.x) <= n("fin_splash") and (not o.flying or u.anti_air):
						b.damage_unit(o, damage * pct("fin_sp"))
				if target.hp > 0 and not _is_boss(target) and not target.get("structure", false):
					target.stun = maxf(target.stun, n("fin_stun"))
				b.fx(target.x, 470.0, "hk_finish", Color("ffd9a0"), {"r": n("fin_splash"), "sfx": "spell_quake"})
				if has("warlord"):
					b.hero_skill_cd = maxf(0.0, b.hero_skill_cd - n("war_cd"))
					cd2 = maxf(0.0, cd2 - n("war_cd"))
		1:
			if has("mark"): mark(target)
		2:
			if has("kindling") and target.hp > 0: ignite(target, n("kin_ttl"))
		4:
			if has("executioner") and target.hp <= 0:
				b.hero_skill_cd = maxf(0.0, b.hero_skill_cd - n("exe_cd"))
				cd2 = maxf(0.0, cd2 - n("exe_cd"))
		5:
			if has("warmlight"):
				var w = _most_wounded(u, 400.0)
				if not w.is_empty():
					w.hp = minf(w.hp_max, w.hp + damage * pct("warm_pct"))
					b.fx(w.x, w.y - 40.0, "heal", Color("ffd36b"))

func _is_boss(u: Dictionary) -> bool:
	return u.has("bkey") or u.get("gatekeeper", false) or u.get("boss", false)

func _most_wounded(from: Dictionary, reach: float, ignore_ward: bool = false) -> Dictionary:
	var best: Dictionary = {}
	var frac = 1.0
	for a in b.units:
		if a.team != 0 or a.hp <= 0 or a.get("wagon", false): continue
		if absf(a.x - from.x) > reach: continue
		if ignore_ward and float(a.get("ward", 0.0)) > 0.0: continue
		var f = a.hp / a.hp_max
		if f < frac or (best.is_empty() and ignore_ward):
			frac = f
			best = a
	return best

func mark(u: Dictionary):
	var fresh = float(u.get("mark", 0.0)) <= 0.0
	u["mark"] = n("mark_ttl")
	if fresh:
		b.fx(u.x, u.y - 50.0, "hk_mark", Color("dba73f"), {"sfx": ""})

func ignite(u: Dictionary, secs: float):
	if u.get("fireproof", false) or u.hp <= 0: return
	u["burn"] = maxf(float(u.get("burn", 0.0)), secs)
	u["burn_dps"] = maxf(float(u.get("burn_dps", 0.0)), base_dmg * pct("kin_dps"))

func _root(u: Dictionary, secs: float):
	if _is_boss(u) or u.get("structure", false): return
	u.stun = maxf(u.stun, secs)

# =============================================================================================
# damage that lands (every unit)
# =============================================================================================
func filter(u: Dictionary, dealt: float) -> float:
	## Called by Battle.damage_unit after armour. Returns the damage to apply (-1000 = the blow missed entirely).
	if u.team == 1:
		if float(u.get("mark", 0.0)) > 0.0:
			dealt *= 1.0 + (pct("hawk_pct") if has("deadeye") else pct("mark_pct"))
		if float(u.get("burn", 0.0)) > 0.0 and has("kindling"):
			dealt *= 1.0 + pct("kin_taken")
		return dealt
	if float(u.get("bnr", 0.0)) > 0.0:
		dealt *= 1.0 - pct("ban_dr")
	if float(u.get("aura", 0.0)) > 0.0:
		dealt *= 1.0 - pct("bast_pct")
	if u.hero and hid >= 0:
		match hid:
			0:
				if tmr("dr") > 0.0: dealt *= 1.0 - pct("unb_dr")
				if has("unbroken") and not once.has("unb") and u.hp - dealt < u.hp_max * pct("unb_hp"):
					once["unb"] = true
					tm["dr"] = n("unb_t")
					dealt = minf(dealt, u.hp - 1.0) - u.hp_max * pct("unb_heal")
					b.fx(u.x, u.y - 40.0, "hk_rise", Color("ffd36b"), {"sfx": "spell_revive"})
			3:
				if has("ironhide") and tmr("away") <= 0.0: dealt *= 1.0 - pct("iron_pct")
				if has("lastbastion") and tmr("lastb") <= 0.0 and u.hp - dealt < u.hp_max * pct("last_hp"):
					tm["lastb"] = n("last_cd")
					_rally(u, 0.6)
					b.fx(u.x, u.y - 40.0, "hk_rise", Color("8fbcab"), {"sfx": "spell_buff"})
			4:
				if has("phantom") and b.rng.randf() < pct("phan_pct"):
					b.fx(u.x, u.y - 40.0, "hk_flicker", Color("8a6fd6"), {})
					return -1000.0
	var w = float(u.get("ward", 0.0))
	if w > 0.0 and dealt > 0.0:
		var absorbed = minf(w, dealt)
		u["ward"] = w - absorbed
		dealt -= absorbed
	return dealt

func on_kill(u: Dictionary):
	## A foe fell (to anyone).
	if float(u.get("mark", 0.0)) > 0.0 and has("deadeye"):
		var nearest: Dictionary = {}
		var bd = 320.0
		for o in b.units:
			if o.team == 1 and o.hp > 0 and o.id != u.id and float(o.get("mark", 0.0)) <= 0.0:
				var d = absf(o.x - u.x)
				if d < bd:
					bd = d
					nearest = o
		if not nearest.is_empty(): mark(nearest)
	if float(u.get("burn", 0.0)) > 0.0 and has("kindling"):
		for o in b.units:
			if o.team == 1 and o.hp > 0 and o.id != u.id and absf(o.x - u.x) <= n("kin_spread"):
				ignite(o, 3.0)

# =============================================================================================
# the hero skill (Battle.hero_skill reads these, so level 1 keeps today's numbers)
# =============================================================================================
func skill_params(id: int) -> Dictionary:
	var kp = {"radius": 300.0, "mult": 3.5 if id != 3 else 1.2, "heal": 160.0, "keep": 140.0 if id == 3 else 0.0, "slow": 0.0, "ward": 0.0, "det": 0.0}
	if hid != id: return kp
	match id:
		0:
			if has("cyclone"):
				kp.radius += n("cyc_r")
				kp.mult *= 1.0 + pct("cyc_pct")
		1:
			if has("pinning"):
				kp.mult *= 1.0 + pct("pin_pct")
				kp.slow = n("pin_slow")
		2:
			if has("wildfire"):
				kp.radius += n("wild_r_l")
				kp.det = pct("wild_det")
		3:
			if has("wardrally"):
				kp.heal += n("ward_heal")
				kp.keep += n("ward_keep")
				kp.ward = n("ward_hp")
		4:
			pass
		5:
			if has("highnoon"):
				kp.heal += n("noon_heal")
				kp.keep += n("noon_keep")
				kp.mult *= 1.0 + pct("noon_pct")
	return kp

func skill_hit(h: Dictionary, u: Dictionary, kp: Dictionary):
	## One foe was struck by the skill. Wildfire: burning foes detonate.
	if kp.det > 0.0 and float(u.get("burn", 0.0)) > 0.0 and u.hp > 0:
		u["burn"] = 0.0
		b.damage_unit(u, h.damage * kp.mult * kp.det)

func after_skill(h: Dictionary, id: int, hits: int, from_x: float, kp: Dictionary):
	if hid != id: return
	match id:
		0:
			if has("cyclone") and hits >= int(n("cyc_foes")):
				b.hero_skill_cd = maxf(0.0, b.hero_skill_cd - n("cyc_cd"))
		2:
			if has("twinnova"):
				queue.append({"t": n("twin_delay"), "kind": "twin", "x": h.x, "dmg": h.damage * kp.mult * pct("twin_pct"), "r": kp.radius, "det": kp.det})
		4:
			if has("afterimage"):
				queue.append({"t": n("after_delay"), "kind": "after", "x": h.x, "dmg": h.damage * kp.mult * pct("after_pct")})
		5:
			if has("zenith"):
				zones = zones.filter(func(z): return z.kind != "sun")
				zones.append({"kind": "sun", "x": h.x, "r": n("zen_r"), "ttl": n("zen_ttl"), "max": n("zen_ttl"), "tick": 0.5, "dmg": h.damage * 0.3})

func _nova_burst(x: float, dmg: float, r: float, det: float):
	var pts: Array = []
	for u in b.units:
		if u.team == 1 and u.hp > 0 and absf(u.x - x) < r:
			b.damage_unit(u, dmg)
			u.slow = maxf(u.slow, 3.0)
			if det > 0.0 and float(u.get("burn", 0.0)) > 0.0 and u.hp > 0:
				u["burn"] = 0.0
				b.damage_unit(u, dmg * det)
			if pts.size() < 16: pts.append(Vector2(u.x, u.y))
	b.fx(x, 440.0, "hero2", Color("d76540"), {"pts": pts, "r": r, "sfx": ""})

func _rally(h: Dictionary, power: float):
	for u in b.units:
		if u.team == 0 and u.hp > 0:
			u.hp = minf(u.hp_max, u.hp + 160.0 * power)
	b.castle_hp = minf(b.castle_max, b.castle_hp + 140.0 * power)
	b.fx(h.x, h.y - 40.0, "hero3", Color("d76540"), {"from_x": h.x, "pts": []})

# =============================================================================================
# the extra ability (level 7)
# =============================================================================================
func use_active(aim_x: float) -> bool:
	var h = b.hero_unit()
	if b.ended or h.is_empty() or not has_active() or cd2 > 0.0:
		return false
	var cd = 12.0
	match hid:
		0:
			zones = zones.filter(func(z): return z.kind != "banner")
			zones.append({"kind": "banner", "x": h.x, "r": n("ban_r_l"), "ttl": n("ban_ttl_l"), "max": n("ban_ttl_l"), "tick": 0.0})
			b.fx(h.x, h.y - 40.0, "hk_banner", Color("c4492f"), {"r": n("ban_r_l"), "sfx": "spell_buff"})
			cd = n("ban_cd_l")
		1:
			var sx = clampf(aim_x, h.x + 60.0, h.x + 520.0)
			var mine = zones.filter(func(z): return z.kind == "snare")
			if mine.size() >= int(n("snare_max")):
				zones.erase(mine[0])
			zones.append({"kind": "snare", "x": sx, "r": 60.0, "ttl": 25.0, "max": 25.0, "tick": 0.0, "dmg": h.damage * pct("snare_pct")})
			b.fx(sx, 470.0, "hk_trap", Color("dba73f"), {"set": true, "sfx": "spell_stasis"})
			cd = n("snare_cd_l")
		2:
			var wx = clampf(aim_x, h.x + 80.0, h.x + 520.0)
			zones.append({"kind": "wall", "x": wx, "r": n("wall_w") * 0.5, "ttl": n("wall_ttl_l"), "max": n("wall_ttl_l"), "tick": 0.0})
			b.fx(wx, 470.0, "hk_wall", Color("ff9a4d"), {"w": n("wall_w"), "sfx": "spell_venom"})
			cd = n("wall_cd_l")
		3:
			var x1 = minf(b.RIGHT - 60.0, h.x + n("toss_range"))
			for u in b.units:
				if u.team == 1 and u.hp > 0 and not u.flying and not u.get("structure", false) and u.x >= h.x - 20.0 and u.x <= x1:
					b.damage_unit(u, h.damage * pct("toss_pct"))
					_root(u, n("toss_stun_l"))
			tm["away"] = n("toss_away")
			h.atk_t = b.time
			b.fx(h.x, h.y - 50.0, "hk_toss", Color("8fa3b2"), {"from_x": h.x, "to_x": x1, "sfx": "spell_quake"})
			cd = n("toss_cd_l")
		4:
			h["hidden"] = true
			tm["vanish"] = n("van_t_l")
			b.fx(h.x, h.y - 30.0, "hk_smoke", Color("5a4d86"), {"sfx": "spell_stasis"})
			cd = n("van_cd_l")
		5:
			var hit = 0
			for u in b.units:
				if u.team == 1 and u.hp > 0 and absf(u.x - h.x) <= n("flare_r_l") and not u.get("structure", false):
					_root(u, n("flare_stun_l"))
					hit += 1
			b.fx(h.x, h.y - 50.0, "hk_flare", Color("ffe8a0"), {"r": n("flare_r_l"), "sfx": "spell_sunbeam"})
			cd = n("flare_cd_l")
	cd2_max = cd * (1.0 - b.profile.item_bonus(2))
	cd2 = cd2_max
	h.atk_t = b.time
	b.events.append("skill")
	b.actions.ability += 1
	return true

# =============================================================================================
# reactions
# =============================================================================================
func _parting_shot(h: Dictionary):
	var near: Dictionary = {}
	var bd = n("part_range")
	for u in b.units:
		if u.team == 1 and u.hp > 0 and not u.get("structure", false) and not u.get("hidden", false) and not u.get("wagon", false):
			var d = absf(u.x - h.x)
			if d < bd:
				bd = d
				near = u
	if near.is_empty(): return
	tm["parting"] = n("part_cd")
	var from_x = h.x
	var nx = maxf(b.LEFT + 40.0, h.x - n("part_back"))
	h.kick = nx - h.x
	h.kick_t = b.time
	h.x = nx
	b.damage_unit(near, h.damage * pct("part_pct"))
	if has("mark"): mark(near)
	h.atk_t = b.time
	b.projectile(Vector2(h.x, h.y - 40.0), Vector2(near.x, near.y - 30.0), 0, "bow", {"hid": 1})
	b.fx(h.x, h.y - 40.0, "hk_leap", Color("a5cf74"), {"from_x": from_x, "to_x": near.x, "sfx": "arrow_shot"})

func _aegis(h: Dictionary):
	var w = _most_wounded(h, n("aegis_r"), true)
	tm["aegis"] = n("aegis_cd")
	if w.is_empty(): return
	w["ward"] = n("aegis_hp")
	b.fx(w.x, w.y - 40.0, "hk_wing", Color("fff3b8"), {"sfx": "spell_heal"})
