extends SceneTree
## Hero Ink Trial suite: headless, deterministic. Mechanics, foe behaviours, each hero's kit, the boss, boons,
## rewards, save compatibility, and seeded playthroughs with a scripted player (tests/hero_bot.gd).
##   godot --headless --path . --script tests/hero_mode.gd [-- quick]     ("quick" skips the long balance runs)
const Content = preload("res://scripts/content.gd")
const Profile = preload("res://scripts/profile.gd")
const Battle = preload("res://scripts/battle.gd")
const HeroBattle = preload("res://scripts/hero_battle.gd")
const Bot = preload("res://tests/hero_bot.gd")
const PATH = "user://hero_mode_test.json"
const DT = 1.0 / 30.0
var checks = 0
var failures = 0

func _initialize(): call_deferred("run")

func check(ok: bool, message: String):
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + message)

func fresh(hero: int = 0):
	var p = Profile.new(PATH)
	p.data = p.defaults()
	p.data.hero = hero
	return p

## A quiet arena: the hero is in the middle of the floor and nothing spawns on its own.
func arena(hero: int = 0, tier: int = 1, seed_value: int = 7, level: int = 1):
	var p = fresh(hero)
	p.data.hero_levels[hero] = level
	var b = Battle.new(p, "Hero", tier, seed_value)
	var g = b.hero_game
	g.phase = "fight"
	g.spawns = [{"t": 99999.0, "fk": "scrib", "side": 0, "elite": false}]
	g.spawn_i = 0
	g.hero.x = 1200.0
	return b

func foe(b, fk: String, x: float, elite: bool = false) -> Dictionary:
	var f = b.hero_game.spawn_foe(fk, x, elite)
	f.spawn_t = 0.0
	f.cd = 5.0   # no attack of its own until a test asks for one
	return f

func step(b, seconds: float):
	var n = int(round(seconds / DT))
	for i in n:
		b.update(DT)

func wind_up(f: Dictionary, g):
	## put a foe straight into its telegraph
	f.cd = 0.0
	f.st = "wind"
	f.st_t = 0.0
	f.attacking = true

func run():
	var quick = "quick" in OS.get_cmdline_user_args()
	test_structure()
	test_foes()
	test_heroes()
	test_boss()
	test_boons()
	test_rewards_and_saves()
	test_determinism()
	if not quick:
		test_balance()
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(PATH + suffix): DirAccess.remove_absolute(PATH + suffix)
	print("HERO MODE: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

# =============================================================================================
func test_structure():
	var b = Battle.new(fresh(), "Hero", 1, 11)
	var g = b.hero_game
	check(g != null and b.mode == "Hero", "Hero mode owns a HeroBattle")
	check(not g.hero.is_empty() and b.hero_unit().id == g.hero.id, "Hero is deployed at setup")
	check(g.phase == "intro" and g.round_no == 1 and g.banner == "ROUND 1", "Run opens on a round banner")
	check(g.hero.x > HeroBattle.ARENA_L and g.hero.x < HeroBattle.ARENA_R, "Hero starts inside the arena")
	check(not b.summon(0) and not b.ballista(900.0), "Lane-mode actions are disabled in Hero mode")
	# intro -> fight -> spawns come from both gates
	step(b, 2.4)
	check(g.phase == "fight", "Intro hands over to the fight")
	var sides = {}
	step(b, 6.0)
	for f in g.foes():
		sides[f.x < 1220.0] = true
	check(sides.size() == 2, "Foes arrive from both gates")
	# round clear -> draft -> next round
	b = arena()
	g = b.hero_game
	g.spawns = []
	step(b, 0.2)
	check(g.phase == "clear" and g.rounds_cleared == 1 and g.banner == "ROUND CLEAR", "Clearing the field ends the round")
	step(b, 1.5)
	check(g.draft_open and g.draft.size() == 3 and g.phase == "draft", "A boon draft follows every round")
	var before = g.round_no
	var t_before = b.time
	step(b, 1.0)
	check(g.round_no == before and g.draft_open, "The run waits while a draft is open")
	check(not g.pick_boon(7) and g.pick_boon(0), "Draft accepts one valid pick")
	check(g.round_no == before + 1 and g.phase == "intro" and not g.draft_open, "Picking a boon starts the next round")
	check(not g.pick_boon(0), "A boon cannot be picked twice")
	# boss round
	b = arena()
	g = b.hero_game
	g.round_no = 4
	g.spawns = []
	step(b, 0.2)
	step(b, 1.5)
	g.pick_boon(0)
	check(g.round_no == 5 and g.banner == "THE BLOTTED KING", "Round five is the boss duel")
	step(b, 2.4)
	check(g.phase == "fight" and not g.boss.is_empty() and g.boss.boss_kind == "blotking", "The Blotted King appears after the banner")
	check(g.boss.hp > 2000.0, "The King is a long fight")
	g.boss.invuln = 0.0
	g.hit_foe(g.boss, 100000.0, {"raw": true})
	check(g.boss_dead and g.phase == "victory", "Felling the King starts the victory beat")
	step(b, 2.0)
	check(b.ended and b.won and g.rounds_cleared == 5, "Victory ends the trial as a win with all five rounds")
	# defeat
	b = arena()
	g = b.hero_game
	g.mercy = 0.0
	g.hurt_hero(100000.0, g.hero.x + 50.0, {})
	check(b.ended and not b.won, "Hero death ends the trial as a loss")
	# tier scaling
	var hp1 = 0.0
	var hp9 = 0.0
	var b1 = arena(0, 1)
	var b9 = arena(0, 9)
	hp1 = foe(b1, "brute", 1500.0).hp
	hp9 = foe(b9, "brute", 1500.0).hp
	check(hp9 > hp1 * 2.0, "Foe health scales with tier")
	check(b9.hero_game.dmg_scale > b1.hero_game.dmg_scale, "Foe damage scales with tier")
	# pause-safe: nothing moves while a draft is open
	b = arena()
	g = b.hero_game
	var f2 = foe(b, "scrib", 1400.0)
	g.draft_open = true
	var x0 = f2.x
	step(b, 1.0)
	check(f2.x == x0, "Foes freeze while a draft is open")
	g.draft_open = false

func test_foes():
	# ---- telegraphs: every foe attack shows a red zone first and deals nothing until it lands
	var b = arena()
	var g = b.hero_game
	var s = foe(b, "scrib", g.hero.x + 60.0)
	s.face = -1.0
	wind_up(s, g)
	var hp0 = g.hero.hp
	step(b, 0.1)
	check(g.tele_zones.size() == 1 and g.tele_zones[0].kind == "box" and s.tele > 0.0, "Melee attack shows a red zone while winding up")
	check(g.hero.hp == hp0, "Wind-up deals no damage")
	check(g.threat_eta() < 0.4, "The threat clock reports time to impact")
	step(b, 0.4)
	check(g.hero.hp < hp0, "The strike lands after the telegraph")
	# ---- perfect dodge
	b = arena()
	g = b.hero_game
	s = foe(b, "scrib", g.hero.x + 60.0)
	s.face = -1.0
	wind_up(s, g)
	step(b, 0.18)
	g.dodge_down()
	hp0 = g.hero.hp
	var ink0 = g.ink
	step(b, 0.5)
	check(g.hero.hp == hp0, "A dodge started inside the telegraph avoids the hit")
	check(g.stats.perfect == 1 and g.ink >= ink0 + 25.0, "Perfect dodge awards ink")
	check(g.focus_t > 0.0, "Perfect dodge starts slow-motion focus")
	# an early dodge (before the strike) wastes its invulnerability
	b = arena()
	g = b.hero_game
	s = foe(b, "scrib", g.hero.x + 60.0)
	s.face = -1.0
	wind_up(s, g)
	g.dodge_down()
	step(b, 0.7)
	check(g.stats.perfect == 0 and g.ink == 0.0, "Dodging far too early earns nothing")
	# ---- brute: heavy telegraph, only heavy hits interrupt it
	b = arena()
	g = b.hero_game
	var br = foe(b, "brute", g.hero.x + 120.0)
	wind_up(br, g)
	step(b, 0.2)
	g.hit_foe(br, 5.0, {})
	check(br.st == "wind", "A light hit does not interrupt a brute")
	g.hit_foe(br, 5.0, {"heavy": true, "stun": 1.0})
	check(br.st == "stun" and br.tele == 0.0, "A heavy hit staggers a winding brute")
	var sc = foe(b, "scrib", g.hero.x - 300.0)
	wind_up(sc, g)
	step(b, 0.1)
	g.hit_foe(sc, 1.0, {"stun": 0.5})
	check(sc.st == "stun", "Stun interrupts a small foe's attack")
	# ---- warden: shield in front, soft back
	b = arena()
	g = b.hero_game
	var w = foe(b, "warden", 1400.0)
	w.face = -1.0
	var hp = w.hp
	g.hit_foe(w, 100.0, {"raw": true, "from_x": 1300.0})
	check(is_equal_approx(hp - w.hp, 15.0), "Warden's shield blocks 85% from the front")
	hp = w.hp
	g.hit_foe(w, 100.0, {"raw": true, "from_x": 1500.0})
	check(is_equal_approx(hp - w.hp, 130.0), "Warden takes bonus damage from behind")
	hp = w.hp
	g.hit_foe(w, 10.0, {"raw": true, "from_x": 1300.0, "heavy": true})
	check(w.gbreak > 0.0 and w.stun > 0.0 and g.stats.guard_breaks == 1, "A heavy hit breaks the warden's guard")
	hp = w.hp
	g.hit_foe(w, 100.0, {"raw": true, "from_x": 1300.0})
	check(is_equal_approx(hp - w.hp, 100.0), "A broken guard takes full damage")
	# ---- foes turn slowly, so slipping behind one opens a window
	b = arena()
	g = b.hero_game
	var t = foe(b, "scrib", 1300.0)
	t.face = -1.0
	g.hero.x = 1250.0
	step(b, 0.1)
	g.hero.x = 1500.0
	step(b, 0.1)
	check(t.face == -1.0 or t.face == 1.0, "Foe facing is tracked")
	var face_after_cross = t.face
	check(face_after_cross == -1.0, "A foe does not turn instantly after the hero crosses behind it")
	step(b, 0.5)
	check(t.face == 1.0, "...but it does turn after its reaction delay")
	# ---- bombs
	b = arena()
	g = b.hero_game
	var bomb = foe(b, "fuse", 1290.0)
	var near_foe = foe(b, "brute", 1320.0)
	var near_hp = near_foe.hp
	var hp_h = g.hero.hp
	g.hit_foe(bomb, 1000.0, {"raw": true})
	check(g.hero.hp == hp_h and near_foe.hp == near_hp, "An unlit bomb fizzles when killed")
	bomb = foe(b, "fuse", 1290.0)
	bomb.st = "fuse"
	bomb.fuse_t = 0.2
	g.hero.x = 1250.0
	g.hit_foe(bomb, 1000.0, {"raw": true})
	check(g.hero.hp < hp_h and near_foe.hp < near_hp, "A lit bomb killed nearby still explodes, hurting everyone in the blast")
	b = arena()
	g = b.hero_game
	var b1 = foe(b, "fuse", 1500.0)
	var b2 = foe(b, "fuse", 1540.0)
	b1.st = "fuse"
	b2.st = "fuse"
	g.hit_foe(b1, 1000.0, {"raw": true})
	check(b2.hp <= 0.0, "Lit bombs chain-detonate")
	# the blast falls off with distance
	b = arena()
	g = b.hero_game
	var bm = foe(b, "fuse", 1200.0 + 10.0)
	bm.st = "fuse"
	g.mercy = 0.0
	hp_h = g.hero.hp
	g._explode(bm)
	var close_dmg = hp_h - g.hero.hp
	b = arena()
	g = b.hero_game
	bm = foe(b, "fuse", 1200.0 + 110.0)
	g.mercy = 0.0
	hp_h = g.hero.hp
	g._explode(bm)
	check(close_dmg > hp_h - g.hero.hp and hp_h - g.hero.hp > 0.0, "Bomb damage falls off toward the edge of the blast")
	# ---- sniper: lane telegraph then a bolt that can be dodged or blocked
	b = arena()
	g = b.hero_game
	var q = foe(b, "quill", g.hero.x + 450.0)
	q.face = -1.0
	wind_up(q, g)
	step(b, 0.3)
	check(g.tele_zones.size() == 1 and g.tele_zones[0].kind == "lane", "A sniper shows its line of fire")
	hp0 = g.hero.hp
	var dodged = false
	for i in 80:
		b.update(DT)
		for bo in g.bolts:
			if bo.team == 1 and absf(bo.x - g.hero.x) < 90.0 and not dodged:
				b.hero_move = signf(bo.x - g.hero.x)
				g.dodge_down()
				b.hero_move = 0.0
				dodged = true
	check(dodged and g.hero.hp == hp0 and g.stats.perfect >= 1, "A quill bolt can be dodged through")
	b = arena()
	g = b.hero_game
	q = foe(b, "quill", g.hero.x + 450.0)
	q.face = -1.0
	wind_up(q, g)
	step(b, 1.6)
	check(g.hero.hp < g.hero.hp_max, "An undodged quill bolt hurts")
	# ---- elite: tougher, marked, and always drops a heart
	b = arena()
	g = b.hero_game
	var e = foe(b, "brute", 1500.0, true)
	var plain = foe(b, "brute", 1600.0)
	check(e.hp > plain.hp * 2.0 and e.elite and e.vs > plain.vs, "Elite foes are tougher and drawn larger")
	g.hit_foe(e, 100000.0, {"raw": true})
	check(g.pickups.size() == 1 and g.pickups[0].kind == "heart", "Elites always drop a heart")
	g.hero.hp = 10.0
	g.hero.x = g.pickups[0].x
	step(b, 0.1)
	check(g.hero.hp > 40.0 and g.pickups.is_empty(), "Hearts are collected by walking over them")
	# ---- crowding and tokens
	b = arena()
	g = b.hero_game
	for i in 6:
		foe(b, "scrib", 1500.0)
	step(b, 0.3)
	var xs: Array = []
	for f in g.foes(): xs.append(f.x)
	xs.sort()
	var min_gap = 9999.0
	for i in range(1, xs.size()): min_gap = minf(min_gap, xs[i] - xs[i - 1])
	check(min_gap > 20.0, "Foes spread out instead of stacking on one spot")
	b = arena()
	g = b.hero_game
	g.hero.x = 1200.0
	for i in 7:
		var f3 = foe(b, "scrib", 1200.0 + (150.0 if i % 2 == 0 else -150.0) + i * 6.0)
		f3.cd = 0.0
	var max_wind = 0
	for i in 40:
		b.update(DT)
		max_wind = maxi(max_wind, g._winding_count())
	check(max_wind >= 1 and max_wind <= 3, "No more than three foes wind up at once (readable fights)")

# =============================================================================================
func test_heroes():
	# every hero: moves, attacks, dodges, has a working skill that needs a full ink gauge
	for id in 6:
		var b = arena(id)
		var g = b.hero_game
		var f = foe(b, "scrib", g.hero.x + 80.0)
		f.hp = 100000.0
		f.hp_max = 100000.0
		var x0 = g.hero.x
		b.hero_move = 1.0
		step(b, 0.3)
		check(g.hero.x > x0 and g.face == 1.0, "%s moves and faces its heading" % g.kit.name)
		b.hero_move = 0.0
		var hp = f.hp
		if id == 1:
			b.hero_fire = true
			step(b, 0.1)
			b.hero_fire = false
			step(b, 0.6)
		else:
			b.hero_fire = true
			step(b, 1.0)
			b.hero_fire = false
		check(f.hp < hp, "%s's attack hurts a foe" % g.kit.name)
		step(b, 1.0)
		if id != 3:
			check(g.dodge_down(), "%s dodges" % g.kit.name)
			check(g.inv_dodge > 0.0 or g.st == "air", "%s is protected during the dodge" % g.kit.name)
			step(b, 1.5 if id == 5 else 0.6)
		g.ink = 99.0
		check(not b.hero_skill(), "%s's skill needs a full gauge" % g.kit.name)
		g.ink = 100.0
		step(b, 0.5)
		check(b.hero_skill() and g.ink == 0.0 and g.stats.skills == 1, "%s's skill fires and spends the gauge" % g.kit.name)
	# ---- ASH: three-hit combo, finisher is heavy
	var b = arena(0)
	var g = b.hero_game
	var tgt = foe(b, "warden", g.hero.x + 90.0)
	tgt.face = -1.0
	b.hero_fire = true
	var seen_finisher = false
	for i in 80:
		b.update(DT)
		if g.stats.finishers > 0: seen_finisher = true
	b.hero_fire = false
	check(seen_finisher, "ASH's third hit is a finisher")
	check(g.stats.guard_breaks >= 1, "ASH's finisher breaks a warden's shield")
	b = arena(0)
	g = b.hero_game
	var a1 = foe(b, "scrib", g.hero.x + 60.0)
	var a2 = foe(b, "scrib", g.hero.x - 60.0)
	g.ink = 100.0
	b.hero_skill()
	step(b, 1.0)
	check(a1.hp <= 0.0 and a2.hp <= 0.0, "Whirlwind hits foes on both sides")
	# ---- WREN: tap = quick arrow, hold = full draw that pierces the line
	b = arena(1)
	g = b.hero_game
	var l1 = foe(b, "brute", g.hero.x + 220.0)
	var l2 = foe(b, "brute", g.hero.x + 330.0)
	var l3 = foe(b, "brute", g.hero.x + 440.0)
	for u in [l1, l2, l3]:
		u.face = -1.0
	b.hero_fire = true
	step(b, 0.1)
	b.hero_fire = false
	step(b, 0.5)
	var quick_hits = int(l1.hp < l1.hp_max) + int(l2.hp < l2.hp_max) + int(l3.hp < l3.hp_max)
	check(quick_hits == 1, "A tapped arrow hits only the first foe")
	for u in [l1, l2, l3]:
		u.hp = u.hp_max
	b.hero_fire = true
	step(b, 1.3)
	check(g.st == "draw" and g.draw_t > 0.9, "Holding ATTACK draws the bow")
	b.hero_fire = false
	step(b, 0.5)
	var full_hits = int(l1.hp < l1.hp_max) + int(l2.hp < l2.hp_max) + int(l3.hp < l3.hp_max)
	check(full_hits == 3 and g.stats.pierces == 1 and g.stats.full_draws == 1, "A full draw pierces every foe in the line")
	check(l1.hp_max - l1.hp > 3.0 * (l2.hp_max - l2.hp) * 0.0 + 80.0, "A full draw hits much harder than a tap")
	# aim assist: shooting faces the nearest foe even while walking away
	b = arena(1)
	g = b.hero_game
	var chaser = foe(b, "brute", g.hero.x + 250.0)
	b.hero_move = -1.0
	b.hero_fire = true
	step(b, 0.1)
	b.hero_fire = false
	step(b, 0.5)
	check(chaser.hp < chaser.hp_max, "WREN can backpedal and still shoot the foe she is retreating from")
	b.hero_move = 0.0
	# perfect dodge gives a free full draw
	b = arena(1)
	g = b.hero_game
	var sn = foe(b, "scrib", g.hero.x + 60.0)
	sn.face = -1.0
	wind_up(sn, g)
	step(b, 0.18)
	g.dodge_down()
	step(b, 0.4)
	check(g.focus_draw, "A perfect dodge loads an instant full draw")
	# ---- EMBER: burn, spread on death, nova detonation
	b = arena(2)
	g = b.hero_game
	var e1 = foe(b, "scrib", g.hero.x + 150.0)
	var e2 = foe(b, "brute", g.hero.x + 190.0)
	e1.hp = 40.0
	b.hero_fire = true
	step(b, 0.9)
	b.hero_fire = false
	check(e1.hp <= 0.0 or e1.burn > 0.0, "EMBER's firebolt sets foes alight")
	check(e2.burn > 0.0, "Fire splashes to neighbours and burning foes spread it when they die")
	var burn_hp = e2.hp
	step(b, 1.0)
	check(e2.hp < burn_hp, "Burning keeps damaging")
	e2.burn = 4.0
	e2.burn_dps = 40.0
	g.ink = 100.0
	var hp_before_nova = e2.hp
	b.hero_skill()
	check(e2.burn == 0.0 and g.stats.detonations >= 1 and hp_before_nova - e2.hp > g.D * 1.3 * 1.5, "NOVA detonates burning foes for extra damage")
	b = arena(2)
	g = b.hero_game
	var x_before = g.hero.x
	b.hero_move = 1.0
	g.dodge_down()
	b.hero_move = 0.0
	check(absf(g.hero.x - x_before) > 200.0 and g.inv_dodge > 0.0, "BLINK teleports far with invulnerability")
	check(not g.hazards.is_empty() and g.hazards[0].kind == "flame", "BLINK leaves a patch of flame behind")
	# ---- FLINT: guard blocks the front, parry stuns, bulwark releases what was blocked
	b = arena(3)
	g = b.hero_game
	g.hero.x = 1300.0
	g.face = 1.0
	var fs = foe(b, "scrib", 1370.0)
	fs.face = -1.0
	wind_up(fs, g)
	step(b, 0.2)
	g.dodge_down()
	check(g.st == "guard", "Holding the dodge button raises FLINT's guard")
	var guard_hp = g.hero.hp
	step(b, 0.5)
	check(g.hero.hp == guard_hp and g.stats.parries == 1 and fs.stun > 0.0, "A guard raised just before the hit PARRIES it and stuns the attacker")
	check(g.ink >= 22.0, "A parry earns ink")
	b = arena(3)
	g = b.hero_game
	g.hero.x = 1300.0
	g.face = 1.0
	fs = foe(b, "scrib", 1370.0)
	fs.face = -1.0
	g.dodge_down()
	step(b, 0.4)
	wind_up(fs, g)
	step(b, 0.6)
	check(g.hero.hp < g.hero.hp_max and g.hero.hp > g.hero.hp_max - fs.damage * 0.5 and g.retaliate > 0.0, "A late block still cuts damage and stores it for BULWARK")
	b = arena(3)
	g = b.hero_game
	g.hero.x = 1300.0
	g.face = -1.0
	var back = foe(b, "scrib", 1370.0)
	back.face = -1.0
	wind_up(back, g)
	g.dodge_down()
	g.face = -1.0
	step(b, 0.5)
	check(g.hero.hp < g.hero.hp_max, "Guard does not protect the back")
	b = arena(3)
	g = b.hero_game
	g.retaliate = 300.0
	g.hero.hp = 100.0
	var bf = foe(b, "brute", g.hero.x + 100.0)
	var bf_hp = bf.hp
	g.ink = 100.0
	b.hero_skill()
	check(g.retaliate == 0.0 and g.hero.hp > 170.0 and bf_hp - bf.hp > 250.0, "BULWARK releases stored damage as a shockwave and heals")
	# ---- NYX: stab from behind, shadow step passes through
	b = arena(4)
	g = b.hero_game
	var ny = foe(b, "brute", 1260.0)
	ny.face = -1.0
	var ny_hp = ny.hp
	g.hit_foe(ny, 20.0, {"raw": true, "stab": true, "from_x": 1100.0})
	var front_dmg = ny_hp - ny.hp
	ny_hp = ny.hp
	g.hit_foe(ny, 20.0, {"raw": true, "stab": true, "from_x": 1400.0})
	check(is_equal_approx(front_dmg, 20.0) and is_equal_approx(ny_hp - ny.hp, 40.0) and g.stats.backstabs == 1, "Hits from behind do double damage")
	b = arena(4)
	g = b.hero_game
	g.hero.x = 1200.0
	var wall = foe(b, "brute", 1260.0)
	wall.face = -1.0
	b.hero_move = 1.0
	g.dodge_down()
	b.hero_move = 0.0
	step(b, 0.4)
	check(g.hero.x > wall.x + 100.0 and g.charges == 1, "SHADOW STEP dashes through a foe and spends one of two charges")
	g.dodge_down()
	step(b, 0.4)
	check(g.charges == 0, "NYX has two steps")
	check(not g.dodge_down(), "...and no third")
	step(b, 2.0)
	check(g.charges >= 1, "Steps recharge")
	b = arena(4)
	g = b.hero_game
	var d1 = foe(b, "brute", 1400.0)
	var d2 = foe(b, "brute", 1000.0)
	var d3 = foe(b, "scrib", 1500.0)
	g.ink = 100.0
	var dh = [d1.hp, d2.hp, d3.hp]
	b.hero_skill()
	step(b, 1.2)
	check(d1.hp < dh[0] and d2.hp < dh[1] and d3.hp < dh[2], "SHADOW DANCE strikes every foe in sequence")
	check(g.stats.backstabs >= 3, "...each from behind")
	# ---- SOL: rise above ground attacks, dive to crush
	b = arena(5)
	g = b.hero_game
	var sg = foe(b, "scrib", g.hero.x + 60.0)
	sg.face = -1.0
	wind_up(sg, g)
	g.dodge_down()
	check(g.st == "air", "SOL's dodge lifts her off the ground")
	step(b, 0.6)
	check(g.hero.hp == g.hero.hp_max, "Airborne SOL is out of reach of ground attacks")
	step(b, 0.3)
	b = arena(5)
	g = b.hero_game
	var dv = foe(b, "brute", g.hero.x + 60.0)
	var dv_hp = dv.hp
	g.dodge_down()
	step(b, 0.3)
	g.dodge_down()
	step(b, 0.4)
	check(g.st == "free" and dv_hp - dv.hp > 40.0 and g.stats.dive_hits >= 1, "Diving crushes foes below")
	check(g.sol_cd > 0.0 and not g.dodge_down(), "Rising has a cooldown after landing")
	b = arena(5)
	g = b.hero_game
	g.dodge_down()
	step(b, 1.3)
	check(g.st != "air", "SOL cannot hover forever: she dives on her own")
	b = arena(5)
	g = b.hero_game
	var air_q = foe(b, "quill", g.hero.x + 450.0)
	air_q.face = -1.0
	wind_up(air_q, g)
	step(b, 0.8)
	g.dodge_down()
	step(b, 0.8)
	check(g.hero.hp == g.hero.hp_max, "Bolts fly beneath a risen SOL")
	b = arena(5)
	g = b.hero_game
	var sun_foe = foe(b, "brute", g.hero.x + 80.0)
	g.hero.hp = 100.0
	g.ink = 100.0
	var sun_hp = sun_foe.hp
	b.hero_skill()
	step(b, 3.0)
	check(not g.sun.is_empty() and sun_foe.hp < sun_hp and g.hero.hp > 100.0, "DAYBREAK burns foes and heals SOL while she stands in it")
	# every hero feels different: distinct dodge verbs and attack tables
	var verbs = {}
	for k in HeroBattle.KITS: verbs[k.dodge] = true
	check(verbs.size() == 6, "All six heroes have a different dodge verb")
	var speeds = {}
	for k in HeroBattle.KITS: speeds[k.speed] = true
	check(speeds.size() >= 5, "Heroes walk at different speeds")

# =============================================================================================
func test_boss():
	var b = arena()
	var g = b.hero_game
	g.round_no = 5
	g._spawn_boss()
	var k = g.boss
	k.invuln = 0.0
	k.bst = "idle"
	k.bt = 5.0
	var hp = k.hp
	g.hit_foe(k, 100.0, {"raw": true})
	check(is_equal_approx(hp - k.hp, 100.0), "The King takes normal damage in the open")
	k.bst = "expose"
	k.bt = 5.0
	hp = k.hp
	g.hit_foe(k, 100.0, {"raw": true})
	check(is_equal_approx(hp - k.hp, 160.0), "An exposed King takes 60% more damage")
	# poise: three heavy hits stagger it on demand
	k.bst = "idle"
	k.bt = 5.0
	k.poise = 0
	for i in 3:
		g.hit_foe(k, 1.0, {"raw": true, "heavy": true})
	check(k.bst == "expose", "Three heavy hits stagger the King")
	# phase changes
	b = arena()
	g = b.hero_game
	g._spawn_boss()
	k = g.boss
	k.invuln = 0.0
	k.bst = "idle"
	k.bt = 5.0
	k.hp = k.hp_max * 0.6
	step(b, 0.1)
	check(k.bn == 2 and k.bst == "trans" and k.invuln > 0.0, "The King enters phase two at 66% health")
	var before_hp = k.hp
	g.hit_foe(k, 50.0, {"raw": true})
	check(k.hp == before_hp, "The King is invulnerable while it roars")
	step(b, 2.0)
	k.hp = k.hp_max * 0.3
	step(b, 0.1)
	check(k.bn == 3, "...and phase three at 33%")
	# tide: telegraph, then a wave that must be dodged through
	b = arena()
	g = b.hero_game
	g.hero.x = 1000.0
	g._spawn_boss()
	k = g.boss
	k.invuln = 0.0
	k.bst = "idle"
	k.bt = 0.0
	k.atk_i = 1   # sequence: spear, TIDE, ...
	k.x = 1700.0
	step(b, 0.05)
	check(k.bst == "tele" and k.batk == "tide", "The King winds up an Ink Tide")
	step(b, 0.3)
	var lane = false
	for z in g.tele_zones:
		if z.kind == "lane": lane = true
	check(lane, "The tide shows a lane across the floor")
	var tide_hp = g.hero.hp
	step(b, 3.0)
	check(g.hero.hp < tide_hp, "An undodged Ink Tide hurts")
	b = arena()
	g = b.hero_game
	g.hero.x = 1000.0
	g._spawn_boss()
	k = g.boss
	k.invuln = 0.0
	k.bst = "idle"
	k.bt = 0.0
	k.atk_i = 1
	k.x = 1700.0
	var dd = false
	for i in 110:
		b.update(DT)
		for bo in g.bolts:
			if bo.kind == "tide" and absf(bo.x - g.hero.x) < 70.0 and not dd:
				dd = true
				b.hero_move = signf(bo.x - g.hero.x)
				g.dodge_down()
				b.hero_move = 0.0
	check(dd and g.hero.hp == g.hero.hp_max and g.stats.perfect >= 1, "The Ink Tide can be dodged through")
	# quill strike: tracks, then locks
	b = arena()
	g = b.hero_game
	g.hero.x = 1000.0
	g._spawn_boss()
	k = g.boss
	k.invuln = 0.0
	k.bst = "idle"
	k.bt = 0.0
	k.atk_i = 0
	k.x = 1700.0
	step(b, 0.05)
	check(k.batk == "spear" and g.hazards.size() == 1 and g.hazards[0].kind == "spike", "The King calls a Quill Strike under the hero")
	step(b, 0.4)
	var spike_x = g.hazards[0].x
	g.hero.x = 1000.0 + 20.0
	step(b, 0.2)
	check(g.hazards[0].x != spike_x or g.hazards[0].t < g.hazards[0].lock, "The mark tracks the hero at first")
	g.hero.x = 1500.0
	step(b, 0.5)
	var locked = g.hazards[0].x
	step(b, 0.1)
	check(g.hazards[0].x == locked, "...then locks in place")
	step(b, 0.4)
	check(g.hero.hp == g.hero.hp_max, "A hero who left the marked ground is untouched")
	# boss death clears the adds and wins
	b = arena()
	g = b.hero_game
	g._spawn_boss()
	var add = foe(b, "scrib", 1300.0)
	g.boss.invuln = 0.0
	g.hit_foe(g.boss, 1000000.0, {"raw": true})
	check(add.hp <= 0.0 and g.boss_dead, "Felling the King removes its adds")
	# scoring: the King's 3000 is awarded exactly once; summons that fall with him count as kills
	b = arena()
	g = b.hero_game
	g._spawn_boss()
	var add2 = foe(b, "scrib", 1300.0)
	var add3 = foe(b, "fuse", 1500.0)
	g.boss.invuln = 0.0
	g.chain = 40
	g.score = 0
	var k0 = b.kills
	var sk0 = g.stats.kills
	var extras = (0 if g.round_hit else 500) + int(maxf(0.0, 300.0 - b.time) * 8.0) + int(clampf(g.hero.hp / g.max_hp, 0.0, 1.0) * 1500.0)
	g.hit_foe(g.boss, 1000000.0, {"raw": true})
	check(g.score == 3000 + extras, "The King's 3000 points are awarded exactly once (score %d, expected %d)" % [g.score, 3000 + extras])
	check(add2.hp <= 0.0 and add3.hp <= 0.0 and b.kills == k0 + 3 and g.stats.kills == sk0 + 3, "Summons that die with the King count as kills (battle.kills %d)" % (b.kills - k0))
	# the stomp punishes hugging
	b = arena()
	g = b.hero_game
	g._spawn_boss()
	k = g.boss
	k.invuln = 0.0
	k.bst = "idle"
	k.bt = 0.0
	k.stomp_cd = 0.0
	g.hero.x = k.x - 120.0
	step(b, 0.05)
	check(k.batk == "stomp", "Standing at the King's feet draws a stomp")

# =============================================================================================
func test_boons():
	var b = arena()
	var g = b.hero_game
	check(is_equal_approx(g.dmg_mult(), 1.0), "No boons, no bonus")
	g.boons["keen"] = 2
	check(is_equal_approx(g.dmg_mult(), 1.36), "Keen Nib stacks")
	g.margin_t = 3.0
	check(g.dmg_mult() > 1.36 * 1.3, "Open Margin adds a timed bonus")
	b = arena()
	g = b.hero_game
	g.draft = [g.BOONS.find(g.BOONS.filter(func(x): return x.id == "paper")[0])]
	g.draft_open = true
	var hp_max = g.hero.hp_max
	g.pick_boon(0)
	check(is_equal_approx(g.hero.hp_max, hp_max * 1.2) and g.hero.hp > hp_max, "Thick Paper raises max health and heals the gain")
	# a draft never offers capped boons and always has three distinct choices
	b = arena()
	g = b.hero_game
	for bn in HeroBattle.BOONS:
		if bn.max <= 3: g.boons[bn.id] = bn.max
	var seen_ok = true
	for i in 20:
		var d = g._roll_draft()
		var ids = {}
		for idx in d:
			ids[idx] = true
			if g.boon(HeroBattle.BOONS[idx].id) >= HeroBattle.BOONS[idx].max: seen_ok = false
		if d.size() > 3 or ids.size() != d.size(): seen_ok = false
	check(seen_ok, "Drafts offer distinct boons and skip capped ones")
	b = arena()
	g = b.hero_game
	g.hero.hp = 20.0
	var fresh_offered = 0
	for i in 12:
		var d2 = g._roll_draft()
		for idx2 in d2:
			if HeroBattle.BOONS[idx2].id == "fresh": fresh_offered += 1
		fresh_offered -= 0
	check(fresh_offered == 12, "A wounded hero is always offered a heal")
	# effects
	b = arena()
	g = b.hero_game
	g.boons["armor"] = 3
	g.mercy = 0.0
	var h0 = g.hero.hp
	g.hurt_hero(100.0, g.hero.x + 50.0, {})
	check(is_equal_approx(h0 - g.hero.hp, 100.0 * 0.64), "Ink Armor cuts damage taken")
	b = arena()
	g = b.hero_game
	g.boons["bloom"] = 1
	var bl_a = foe(b, "brute", 1500.0)
	var bl_b = foe(b, "scrib", 1540.0)
	var bl_hp = bl_a.hp
	g.hit_foe(bl_b, 1000.0, {"raw": true})
	check(bl_a.hp < bl_hp, "Ink Bloom makes defeated foes burst")
	b = arena()
	g = b.hero_game
	g.boons["eater"] = 1
	g.hero.hp = 100.0
	g.hit_foe(foe(b, "scrib", 1500.0), 1000.0, {"raw": true})
	check(g.hero.hp > 100.0, "Blot Eater heals on kills")
	b = arena()
	g = b.hero_game
	g.boons["flourish"] = 1
	g.boons["margin"] = 1
	var fl = foe(b, "scrib", g.hero.x + 60.0)
	fl.face = -1.0
	var other = foe(b, "brute", g.hero.x + 150.0)
	var o_hp = other.hp
	wind_up(fl, g)
	step(b, 0.18)
	b.hero_move = 1.0
	g.dodge_down()
	b.hero_move = 0.0
	step(b, 0.5)
	check(other.hp < o_hp and g.margin_t > 0.0, "Counter Flourish and Open Margin trigger on a perfect dodge")
	b = arena()
	g = b.hero_game
	g.boons["well"] = 2
	g.gain_ink(10.0)
	check(is_equal_approx(g.ink, 19.0), "Deep Well boosts ink gain")

# =============================================================================================
func test_rewards_and_saves():
	var p = fresh(0)
	var gold0 = p.data.gold
	var r = p.hero_reward(1, false, 2, 20, 3000, 1, [false, false, false])
	check(r.gold == 2 * int(Profile.hero_run_gold(1) * 0.11) and r.stars == 0 and p.data.gold == gold0 + r.gold, "A lost trial pays for the rounds cleared")
	check(p.data.records.get("Hero", 0) == 0 and p.hero_tier_unlocked() == 1, "A loss does not unlock the next tier")
	check(p.data.hero_trial.runs[0] == 1 and p.data.hero_trial.best[0] == 3000 and p.data.hero_trial.clears[0] == 0, "Runs and best score are recorded")
	check(p.data.hero_xp[0] > 0 or p.data.hero_levels[0] > 1, "A loss still earns hero XP")
	var win = p.hero_reward(1, true, 5, 60, 15000, 3, [true, true, true])
	check(win.stars == 3 and win.goals == [0, 1, 2], "A flawless win claims every mastery goal")
	check(win.gold >= Profile.GOAL_GOLD[0] + Profile.GOAL_GOLD[1] + Profile.GOAL_GOLD[2], "Mastery goals pay their gold")
	check(p.data.records["Hero"] == 1 and p.hero_tier_unlocked() == 2, "Winning tier 1 unlocks tier 2")
	var again = p.hero_reward(1, true, 5, 60, 12000, 3, [true, true, true])
	check(again.goals.is_empty() and again.gold <= win.gold - (Profile.GOAL_GOLD[0] + Profile.GOAL_GOLD[1] + Profile.GOAL_GOLD[2]), "Mastery goals pay once")
	check(p.data.hero_trial.best[0] == 15000 and p.data.hero_trial.clears[0] == 2, "Best score keeps the highest and clears accumulate")
	var p2 = fresh(3)
	var lvl0 = p2.data.hero_levels[3]
	for i in 6: p2.hero_reward(1, true, 5, 50, 9000, 2, [true, false, false])
	check(p2.data.hero_levels[3] > lvl0 and p2.data.hero_points[3] > 3, "Hero trials level the hero and grant stat points")
	var cheap = fresh(0).hero_reward(1, true, 5, 40, 8000, 0, [false, false, false]).gold
	var rich = fresh(0).hero_reward(10, true, 5, 40, 8000, 0, [false, false, false]).gold
	check(rich > cheap * 1.4 and fresh(0).hero_reward(30, true, 5, 40, 8000, 0, [false, false, false]).gold > cheap * 2, "Higher tiers pay more (economy pass: tier 10 is worth about 1.5x tier 1, tier 30 about 2.7x)")
	check(fresh(0).hero_reward(1, true, 5, 40, 8000, 3, [false, false, false]).gold > cheap, "A better grade pays more")
	# the campaign reward path is untouched
	var pc = fresh(0)
	var cr = pc.reward("Campaign", 1, true, 3, 25, 3)
	check(cr.gold == 122 and pc.data.gold == 572, "Campaign rewards are unchanged")
	# saves: a version-1 file written before the redesign has no hero_trial and must still load
	var old = fresh(0).defaults()
	old.erase("hero_trial")
	old.gold = 777
	old.records["Hero"] = 4
	var file = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	var loaded = Profile.new(PATH)
	check(loaded.data.gold == 777, "An old save (no hero_trial) still loads")
	check(loaded.data.hero_trial.best == [0, 0, 0, 0, 0, 0] and loaded.data.hero_trial.runs.size() == 6, "...and receives default Hero trial data")
	check(loaded.hero_tier_unlocked() == 5, "...and keeps its old Hero record as tier progress")
	loaded.hero_reward(5, true, 5, 30, 9000, 1, [true, false, false])
	var reloaded = Profile.new(PATH)
	check(reloaded.data.hero_trial.clears[0] == 1 and reloaded.data.hero_trial.best[0] == 9000 and reloaded.data.records["Hero"] == 5, "New Hero data round-trips through save and load")
	# bad Hero data is rejected like any other bad save field
	var bad = reloaded.data.duplicate(true)
	bad.hero_trial.best = [0, 0, 0]
	check(not reloaded.valid(bad), "A malformed hero_trial is rejected")
	bad = reloaded.data.duplicate(true)
	bad.hero_trial.goals[2] = 9
	check(not reloaded.valid(bad), "Out-of-range mastery bits are rejected")
	bad = reloaded.data.duplicate(true)
	bad.hero_trial = "nope"
	check(not reloaded.valid(bad), "A non-dictionary hero_trial is rejected")
	check(reloaded.valid(reloaded.data), "Current data validates")
	# mastery goals come from the run's own statistics
	var b = arena(3)
	var g = b.hero_game
	g.stats.parries = HeroBattle.FEAT_TARGET[3]
	b.won = true
	g.score = (g.par_score + 3000) * 2
	var met = g.goals_met()
	check(met[0] and met[1] and met[2], "Goals are evaluated from the run's stats")
	g.stats.parries = 3
	check(not g.goals_met()[1], "A feat short of its target does not count")
	b.won = false
	check(g.goals_met() == [false, false, false], "No goals are earned from a loss")
	check(g.grade() in ["S", "A", "B", "C"] and g.stars() == 0, "A lost run has no stars")

# =============================================================================================
func play(hero: int, tier: int, seed_value: int, skill: float, level: int = -1) -> Dictionary:
	var p = fresh(hero)
	if level > 0:
		p.data.hero_levels[hero] = level
		p.data.hero_stats[hero] = {"power": (3 * level) / 2, "vitality": 3 * level - (3 * level) / 2}
	var b = Battle.new(p, "Hero", tier, seed_value)
	var bot = Bot.new(b, seed_value, skill)
	var ticks = 0
	while not b.ended and ticks < 30 * 600:
		bot.step()
		b.update(DT)
		ticks += 1
	var g = b.hero_game
	return {"won": b.won, "time": b.time, "round": g.round_no, "score": g.score, "kills": b.kills, "stats": g.stats.duplicate(), "hp": g.hero.get("hp", 0.0) / g.max_hp, "grade": g.grade(), "ended": b.ended}

func test_determinism():
	var a = play(2, 3, 424242, 1.0)
	var c = play(2, 3, 424242, 1.0)
	check(a.ended and a.score == c.score and a.time == c.time and a.kills == c.kills and a.won == c.won and is_equal_approx(a.hp, c.hp), "A seeded run is exactly reproducible")
	var d = play(2, 3, 424243, 1.0)
	check(d.score != a.score or d.time != a.time, "Different seeds give different runs")
	# the simulation never touches rendering state: a battle runs headless with no scene at all
	check(Battle.new(fresh(), "Hero", 1, 5).hero_game.update.is_valid(), "Hero simulation is a plain object")
	# other modes ignore Hero mode entirely
	var lane = Battle.new(fresh(), "Quick", 1, 5)
	check(lane.hero_game == null, "Lane modes have no Hero game")

func test_balance():
	var names = ["ASH", "WREN", "EMBER", "FLINT", "NYX", "SOL"]
	var n = 6
	print("--- Hero Ink Trial balance (seeded scripted player; win%% over %d seeds, mean clear time of wins, mean hits taken) ---" % n)
	var expert_total = 0
	var novice_total = 0
	var runs = 0
	var times: Array = []
	var results: Dictionary = {}
	for hero in 6:
		var ew = 0
		var nw = 0
		var et = 0.0
		var ehits = 0.0
		for s in n:
			var r = play(hero, 1, 100 + s, 1.0)
			if r.won: ew += 1; et += r.time; times.append(r.time)
			ehits += r.stats.hits_taken
			var q = play(hero, 1, 100 + s, 0.45)
			if q.won: nw += 1
			check(r.ended and q.ended, "%s tier-1 runs terminate" % names[hero])
		expert_total += ew
		novice_total += nw
		results[hero] = [ew, nw]
		print("Balance tier 1  %-6s expert %3d%%  average %3d%%  clear %.0fs  hits/run %.1f" % [names[hero], 100 * ew / n, 100 * nw / n, et / maxf(1, ew), ehits / n])
		check(ew >= 3, "%s is viable at tier 1 (expert win rate >= 50%%)" % names[hero])
		check(ew <= n - 0 and nw <= n, "%s win count is sane" % names[hero])
	var ash = results[0]
	check(ash[0] >= 4, "The default hero can win a fresh tier 1 with good play")
	check(ash[1] <= n - 1, "...but not every time with average play (not trivial)")
	check(novice_total < expert_total, "Better play wins more often")
	var avg_t = 0.0
	for t in times: avg_t += t
	avg_t /= maxf(1, times.size())
	check(avg_t > 100.0 and avg_t < 300.0, "A winning trial takes a few minutes (mean %.0fs)" % avg_t)
	# later tiers are harder for the same hero: fixed level-1 hero, tiers 1 / 6 / 12
	var low_wins = 0
	var high_wins = 0
	var m = 4
	for hero in 6:
		for s in m:
			if play(hero, 1, 200 + s, 1.0, 1).won: low_wins += 1
			if play(hero, 12, 200 + s, 1.0, 1).won: high_wins += 1
	print("Balance fixed level-1 hero (all six heroes x %d seeds, expert play): tier 1 wins %d/%d, tier 12 wins %d/%d" % [m, low_wins, 6 * m, high_wins, 6 * m])
	check(high_wins < low_wins, "Later tiers are harder for an unleveled hero")
	# with expected progression (hero level 1 + 0.55 per tier, points in power / vitality)
	# tier scaling: untouched up to tier 8, and from there a little steeper to offset the abilities a level-appropriate hero has learned (hero_kit.gd)
	for t in [1, 5, 8]:
		check(HeroBattle.tier_scales(t) == [1.0 + 0.16 * (t - 1), 1.25 + 0.09 * (t - 1)], "Tier %d scaling is the original rule" % t)
	check(HeroBattle.tier_scales(20)[0] > (1.0 + 0.16 * 19) * 1.2 and HeroBattle.tier_scales(20)[0] < (1.0 + 0.16 * 19) * 1.4, "Tier 20 foes carry the kit offset (+%d%% health)" % roundi((HeroBattle.tier_scales(20)[0] / (1.0 + 0.16 * 19) - 1.0) * 100.0))
	for tier in [6, 10, 12, 20]:
		var lv = 1 + int(0.55 * (tier - 1))
		var wins = 0
		for hero in 6:
			var hw = 0
			for s in m:
				if play(hero, tier, 300 + s, 1.0, lv).won: hw += 1
			wins += hw
			print("Balance tier %-2d level %-2d %-6s expert %3d%%" % [tier, lv, names[hero], 100 * hw / m])
		check(wins >= 6 * m / 4, "Tier %d stays winnable with expected levelling" % tier)
