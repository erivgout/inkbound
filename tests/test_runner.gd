extends SceneTree
const Content = preload("res://scripts/content.gd")
const Profile = preload("res://scripts/profile.gd")
const Battle = preload("res://scripts/battle.gd")
var checks = 0
var failures = 0
const PATH = "user://test_profile.json"

func check(condition: bool, message: String):
	checks += 1
	if not condition:
		failures += 1
		push_error("FAIL: " + message)

func fresh():
	var p = Profile.new(PATH)
	p.data = p.defaults()
	return p

func _initialize():
	call_deferred("run")

func run():
	for role in 16:
		var last_hp = 0
		for rank in 5:
			var spec = Content.unit(role, rank)
			check(spec.hp > last_hp and spec.damage > 0 and spec.cost > 0, "Valid evolution %d:%d" % [role, rank])
			last_hp = spec.hp
	check(Content.HEROES.size() == 6 and Content.SKILLS.size() == 20, "Hero and spell catalogs")
	var p = fresh()
	check(not p.spend(1000) and p.data.gold == 450, "Cannot overspend")
	check(not p.toggle_unit(7), "Locked unit cannot be equipped")
	p.data.gold = 100000
	for role in 16:
		while p.data.ranks[role] < 4: check(p.buy_unit(role), "Unlock/evolve %d" % role)
	check(not p.buy_unit(0), "Evolution cap")
	check(p.data.deck.size() == 6, "Army slot cap")
	for upgrade in Content.UPGRADES:
		p.data.gold = 100000
		for n in 20: check(p.buy_upgrade(upgrade[2]), "Fortress upgrade")
		check(not p.buy_upgrade(upgrade[2]), "Fortress level cap")
	p.data.gold = 100000
	for id in 24: check(p.buy_item(id), "Purchase original item")
	check(is_equal_approx(p.item_bonus(0), 0.3), "Item slot bonus")
	check(not p.buy_item(23), "No duplicate item purchase")
	check(p.save(), "Atomic save succeeds")
	var loaded = Profile.new(PATH)
	check(loaded.data.gold == p.data.gold and loaded.data.ranks == p.data.ranks, "JSON save round trip")
	var restored_battle = Battle.new(loaded, "Campaign", 1, 123)
	restored_battle.mana = 1000
	check(restored_battle.summon(0), "Saved integer loadout IDs still deploy after reload")
	var damaged = p.data.duplicate(true)
	damaged.hero_stats[0] = "not a stat dictionary"
	check(not p.valid(damaged), "Reject invalid saved hero stat structure")
	damaged = p.data.duplicate(true)
	damaged.ranks[0] = 100
	check(not p.valid(damaged), "Reject invalid saved unit ranks")
	var file = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("broken json")
	file.close()
	loaded = Profile.new(PATH)
	check(loaded.data.ranks[15] == 4, "Backup recovery after corrupt main save")
	p = fresh()
	var b = Battle.new(p, "Campaign", 1, 123)
	check(b.summon(0), "Deploy paid troop")
	var mana_after = b.mana
	check(not b.summon(0) and b.mana == mana_after, "Cooldown prevents duplicate spending")
	check(not b.summon(15), "Cannot summon unequipped unit")
	check(b.deploy_hero() and not b.deploy_hero(), "One hero at a time")
	b.mana = 220
	check(b.boost_mana() and b.boost == 1 and b.income > 10, "Mana production upgrade")
	check(b.ballista(800) and not b.ballista(800), "Ballista cooldown")
	# Melee cannot hit aircraft, but archers can.
	b = Battle.new(p, "Campaign", 1, 42)
	b.enemy_timer = 100
	b.add_unit(Content.unit(0), 0, 600)
	var flyer = b.add_unit(Content.unit(8), 1, 620)
	var hp_before = flyer.hp
	for n in 45: b.update(1.0 / 30)
	check(is_equal_approx(flyer.hp, hp_before), "Ground-only fighter cannot hit air")
	var archer = b.add_unit(Content.unit(2), 0, 590)
	archer.cooldown = 0
	b.update(1.0 / 30)
	check(flyer.hp < hp_before, "Archer can hit air")
	# Every spell executes, costs mana once, and enters cooldown.
	for id in 20:
		p = fresh()
		p.data.skills = [id]
		p.data.skill_levels[id] = 1
		b = Battle.new(p, "Campaign", 1, 123)
		b.mana = 1000
		b.mana_max = 1000
		b.deploy_hero()
		b.add_unit(Content.unit(0), 1, 700)
		b.add_unit(Content.unit(8), 1, 710)
		check(b.cast(id, 700), "Spell %d casts" % id)
		check(not b.cast(id, 700), "Spell %d cooldown" % id)
		b.update(0.1)
	# All heroes have working abilities and manual mission controls.
	for id in 6:
		p = fresh()
		p.data.hero = id
		b = Battle.new(p, "Hero", 1, 123)
		var hero = b.hero_unit()
		check(not hero.is_empty(), "Hero auto-deploys in mission")
		var old_x = hero.x
		b.hero_move = 1
		b.update(0.1)
		check(hero.x > old_x, "Manual hero movement")
		b.hero_game.spawn_foe("scrib", hero.x + 50.0)
		# Hero-mode rule (Ink Trial): the ability is paid for with a full INK gauge, not a cooldown timer.
		check(not b.hero_skill(), "Hero ability %d needs a full ink gauge" % id)
		b.hero_game.ink = 100.0
		check(b.hero_skill(), "Hero ability %d" % id)
		b.damage_unit(hero, 100000)
		check(b.ended and not b.won, "Hero death ends mission")
	# Objective endings for every finite mode; infinite mode remains infinite.
	for mode in ["Campaign", "Quick", "Special"]:
		b = Battle.new(fresh(), mode, 1, 99)
		b.enemy_hp = 0
		b.update(0.1)
		check(b.ended and b.won, mode + " victory")
	b = Battle.new(fresh(), "Special", 3, 99)
	b.time = 120
	b.update(0.1)
	check(b.ended and b.won, "Last stand timer victory")
	# Hero-mode rule (Ink Trial): victory is felling THE BLOTTED KING in round five; kill counts no longer end the run.
	b = Battle.new(fresh(), "Hero", 1, 99)
	b.kills = 500
	b.update(0.1)
	check(not b.ended, "Hero trial is not won by kill count")
	b.hero_game.round_no = 5
	b.hero_game.phase = "fight"
	b.hero_game._spawn_boss()
	b.hero_game.boss.invuln = 0.0
	b.hero_game.hit_foe(b.hero_game.boss, 1000000.0, {"raw": true})
	for tick in 90: b.update(1.0 / 30)
	check(b.ended and b.won, "Hero boss defeat wins the trial")
	b = Battle.new(fresh(), "Hell", 1, 99)
	b.time = 200
	b.update(0.1)
	check(not b.ended and is_inf(b.enemy_hp), "Hell mode never wins by timeout")
	b.castle_hp = 0
	b.update(0.1)
	check(b.ended and not b.won, "Keep destruction loses")
	p = fresh()
	var reward = p.reward("Campaign", 1, true, 3, 25, 3)
	check(p.data.unlocked_stage == 2 and p.data.stars["1"] == 3, "Campaign unlock and stars")
	check(reward.gold == 122 and p.data.gold == 572, "Victory economy")
	check(p.data.hero_levels[0] > 1 and p.data.hero_points[0] > 3, "Hero XP levels and stat points")
	p.reward("Campaign", 1, true, 1, 0, 1)
	check(p.data.stars["1"] == 3, "Replay cannot reduce best stars")
	# Play the first stage with the starter roster and a simple deterministic strategy.
	p = fresh()
	b = Battle.new(p, "Campaign", 1, 456)
	b.deploy_hero()
	for tick in 9000:
		if tick % 30 == 0:
			if b.boost < 2 and b.mana >= 90 + b.boost * 65: b.boost_mana()
			for role in [2, 0, 1, 3]: b.summon(role)
			b.hero_skill()
			if b.hero_unit().is_empty(): b.deploy_hero()
			for u in b.units:
				if u.team == 1:
					b.ballista(u.x)
					break
		b.update(1.0 / 30)
		if b.ended: break
	print("Starter balance: won=%s time=%.1fs kills=%d keep=%.0f" % [b.won, b.time, b.kills, b.castle_hp])
	check(b.ended and b.won, "Starter campaign is winnable without purchases")
	# Bounded population prevents endless-mode growth.
	b = Battle.new(fresh(), "Hell", 1, 7)
	for n in 200: b.spawn_enemy()
	check(b.count_team(1) == 45, "Enemy population cap")
	b = Battle.new(fresh(), "Campaign", 6, 7)
	b.time = 21
	b.spawn_enemy()
	check(b.boss_spawned and b.units[0].get("boss", false), "Chapter finale deploys its boss")
	b.spawn_enemy()
	check(not b.units[1].get("boss", false), "Chapter boss only deploys once")
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(PATH + suffix): DirAccess.remove_absolute(PATH + suffix)
	print("TEST RESULT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
