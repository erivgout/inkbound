extends SceneTree
const Content = preload("res://scripts/content.gd")
const Profile = preload("res://scripts/profile.gd")
const Battle = preload("res://scripts/battle.gd")
const PATH = "user://opening_chapter_test.json"
var checks = 0
var failures = 0

func _initialize(): call_deferred("run")

func check(ok: bool, message: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func fresh():
	var p = Profile.new(PATH)
	p.data = p.defaults()
	return p

func run():
	var p = fresh()
	var b = Battle.new(p, "Campaign", 3, 17)
	b.update(3.0)
	check(b.units.size() == 2 and b.encounter_cursor == 1, "Opening formations follow schedule")
	check("Kite Riders" in b.encounter_hint(), "Air threat is announced before spawning")
	b.time = 18.0
	b.update_encounter(0.0)
	check(b.units.filter(func(u): return u.flying).size() == 2, "Stage three introduces two flyers")
	var count = b.units.size()
	b.update_encounter(0.0)
	check(b.units.size() == count, "Scheduled formations spawn once")
	b = Battle.new(p, "Campaign", 5, 17)
	b.time = 89.9
	check(is_inf(b.enemy_hp), "Defense mission has no destructible enemy keep")
	b.update(0.2)
	check(b.won, "Defense mission ends at 90 seconds")
	b = Battle.new(p, "Campaign", 5, 17)
	b.time = 89.9
	b.castle_hp = 0
	b.update(0.2)
	check(b.ended and not b.won, "Keep destruction takes precedence over survival timer")
	b = Battle.new(p, "Campaign", 6, 17)
	b.enemy_hp = -10
	b.update(0.1)
	check(not b.ended, "Cannot bypass an unspawned boss by destroying its keep")
	b.spawn_gatekeeper()
	var boss = b.gatekeeper()
	boss.x = 700
	var start_hp = boss.hp
	b.damage_unit(boss, 100)
	check(is_equal_approx(start_hp - boss.hp, 20), "Shield blocks exactly 80 percent of all incoming damage")
	var ground = b.add_unit(Content.unit(3), 0, 610)
	var air = b.add_unit(Content.unit(8), 0, 610)
	var outside = b.add_unit(Content.unit(3), 0, 200)
	var ground_hp = ground.hp
	var air_hp = air.hp
	var outside_hp = outside.hp
	b.update_gatekeeper(boss, 3.0)
	check(boss.phase == "windup" and is_equal_approx(boss.phase_time, 2.0), "Slam has a two-second warning")
	b.update_gatekeeper(boss, 1.0)
	check(ground.hp == ground_hp, "Warning deals no early damage")
	b.update_gatekeeper(boss, 1.0)
	check(ground.hp < ground_hp and air.hp == air_hp and outside.hp == outside_hp, "Slam hits marked ground only")
	check(boss.phase == "exposed", "Slam creates an exposed recovery window")
	start_hp = boss.hp
	b.damage_unit(boss, 100)
	check(is_equal_approx(start_hp - boss.hp, 150), "Exposed phase takes bonus damage without hidden armor")
	b.buffs.stasis = 3.0
	var phase_time = boss.phase_time
	b.update(0.1)
	check(boss.phase_time == phase_time, "Stasis pauses boss behavior")
	b.damage_unit(boss, 100000)
	b.update(0.1)
	check(b.boss_defeated and b.won, "Boss and keep destruction complete the finale")
	b = Battle.new(p, "Campaign", 6, 17)
	b.spawn_gatekeeper()
	b.damage_unit(b.gatekeeper(), 100000)
	b.update(0.1)
	check(not b.ended, "Boss defeat still requires destroying the keep")
	b = Battle.new(p, "Quick", 5, 17)
	check(not b.authored and not is_inf(b.enemy_hp), "Quick retains siege rules on stage five")
	b = Battle.new(p, "Quick", 7, 17)
	check(not b.authored, "Quick mode on a later stage keeps the generic encounters")
	b = Battle.new(p, "Campaign", 7, 17)
	check(b.authored, "Later campaign stages now have their own authored encounters (see tests/campaign.gd)")
	# Spell targeting and advertised durations.
	p.data.skills = [4, 3, 12]
	p.data.skill_levels[4] = 1
	p.data.skill_levels[3] = 1
	p.data.skill_levels[12] = 1
	b = Battle.new(p, "Quick", 1, 17)
	b.mana = 1000
	var back = b.add_unit(Content.unit(14), 1, 2100)
	for x in [500, 600, 700, 800, 900]: b.add_unit(Content.unit(14), 1, x)
	start_hp = back.hp
	b.cast(4, 0)
	check(back.hp == start_hp, "Lightning selects leading enemies rather than spawn order")
	b.cast(3, 0)
	b.cast(12, 0)
	check(b.buffs.rally == 7.0 and b.buffs.haste == 9.0, "Buff durations match descriptions")
	# First-clear reward remains claimed after reload, using existing save fields.
	p = fresh()
	var original = p.data.duplicate(true)
	p.save()
	p = Profile.new(PATH)
	check(p.data == original, "Existing version-1 save round-trips unchanged")
	var reward = p.reward("Campaign", 6, true, 3, 20, 3)
	check(reward.chapter_bonus == 300 and reward.gold == 532, "Opening chapter grants a first-clear bonus")
	p = Profile.new(PATH)
	reward = p.reward("Campaign", 6, true, 1, 20, 3)
	check(reward.chapter_bonus == 0 and reward.gold == 232 and p.data.stars["6"] == 3, "Reload and replay cannot duplicate bonus or lower stars")
	# Realistic purchase histories; no injected gold, army stats, or battle resources.
	for strategy in 2:
		for seed_value in [17, 42, 456]:
			p = fresh()
			p.data.hero = 0 if strategy == 0 else 3
			if strategy == 1:
				p.buy_upgrade("income")
				p.buy_upgrade("attack")
				p.buy_upgrade("health")
			for stage in range(1, 7):
				b = play_stage(p, stage, seed_value, strategy)
				print("Chapter balance: strategy=%d seed=%d stage=%d won=%s time=%.1f keep=%.0f%%" % [strategy, seed_value, stage, b.won, b.time, 100 * b.castle_hp / b.castle_max])
				check(b.won, "Chapter %d strategy %d seed %d completes without grind" % [stage, strategy, seed_value])
				if b.won:
					p.reward("Campaign", stage, true, b.star_count(), b.kills, b.wave)
					if strategy == 1:
						p.buy_unit(2)
						p.buy_upgrade("income")
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(PATH + suffix): DirAccess.remove_absolute(PATH + suffix)
	print("OPENING CHAPTER: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func play_stage(p, stage: int, seed_value: int, strategy: int):
	var b = Battle.new(p, "Campaign", stage, seed_value)
	b.deploy_hero()
	for tick in 10800:
		if tick % 30 == 0:
			if b.boost < 2 and b.mana >= 90 + b.boost * 65: b.boost_mana()
			for role in ([2, 0, 1, 3] if strategy == 0 else [3, 2, 0, 1]): b.summon(role)
			if b.hero_unit().is_empty(): b.deploy_hero()
			var boss = b.gatekeeper()
			if boss.is_empty() or boss.phase != "shield": b.hero_skill()
			var target_x = Battle.RIGHT
			for u in b.units:
				if u.team == 1 and u.hp > 0:
					target_x = u.x
					break
			b.ballista(target_x)
			if b.castle_hp < b.castle_max * 0.8: b.cast(1, target_x)
		b.update(1.0 / 30)
		if b.ended: break
	return b
