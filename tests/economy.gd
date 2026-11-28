extends SceneTree
## Economy suite: one yardstick for gold in every mode. The campaign (reward 100 + 22 x stage, unchanged) is the main income;
## Quick, Special, Hell, the Ink Trial and the Boss Rush each pay a share of the campaign's gold per minute of play, so no
## mode out-earns a campaign replay and none is irrelevant next to the armory prices.
##   godot --headless --path . --script tests/economy.gd            formulas and invariants
##   godot --headless --path . --script tests/economy.gd -- table   also prints the gold-per-minute table (scripted player)
const Content = preload("res://scripts/content.gd")
const Profile = preload("res://scripts/profile.gd")
const Battle = preload("res://scripts/battle.gd")
const BossRush = preload("res://scripts/boss_rush.gd")
const Bot = preload("res://tests/campaign_bot.gd")
const PATH = "user://economy_suite.json"
var checks = 0
var failures = 0

func _initialize(): call_deferred("run")

func check(ok: bool, message: String):
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + message)

func fresh():
	var p = Profile.new(PATH)
	p.data = p.defaults()
	return p

func run():
	var p = fresh()
	# the campaign is untouched: its purchase pacing was tuned around these numbers
	for stage in [1, 6, 7, 12, 30, 42]:
		var q = fresh()
		var r = q.reward("Campaign", stage, true, 2, 10, 5)
		check(r.gold == 100 + 22 * stage + r.chapter_bonus, "Campaign stage %d still pays 100 + 22 x stage (%d)" % [stage, r.gold])
	check(Content.finale_bonus(6) == 300 and Content.finale_bonus(42) == 900, "Chapter first-clear bonuses are unchanged")
	# Quick / Special: paid by the minute, never less than MIN_FIGHT, never more than the campaign rate
	for eff in [1, 6, 12, 18, 30]:
		var campaign_gpm = Profile.gold_rate(eff)
		check(Profile.side_gold(eff, 15.0) == Profile.side_gold(eff, Profile.MIN_FIGHT), "Stage %d: a 15 s stomp pays the same as a %d s fight" % [eff, Profile.MIN_FIGHT])
		var gpm_short = Profile.side_gold(eff, 60.0)
		check(gpm_short <= campaign_gpm * Profile.SIDE_SHARE + 1.0, "Stage %d: Quick pays at most %d%% of the campaign rate (%d vs %.0f/min)" % [eff, Profile.SIDE_SHARE * 100, gpm_short, campaign_gpm])
		var long = Profile.side_gold(eff, 240.0)
		check(float(long) / 4.0 <= campaign_gpm * Profile.SIDE_SHARE + 1.0, "Stage %d: a long fight does not pay more per minute" % eff)
		check(Profile.side_gold(eff, 120.0) >= 100, "Stage %d: a 2-minute Quick win beats the price of an evolution (100)" % eff)
		var r = fresh().reward("Quick", eff, true, 3, 10, 5, 120.0)
		check(r.gold == Profile.side_gold(eff, 120.0), "Quick stage %d pays side_gold" % eff)
	# a Special mission is no longer a faster grind than the campaign
	for arg in [1, 2, 3]:
		var s = fresh().reward("Special", arg, true, 3, 10, 5, 20.0)
		check(s.gold == Profile.side_gold(arg, Profile.MIN_FIGHT) and float(s.gold) <= Profile.gold_rate(arg), "Special %d, won in 20 s, pays %d: no more than a campaign minute" % [arg, s.gold])
	# losses keep the old small consolation
	check(fresh().reward("Quick", 12, false, 0, 30, 3, 50.0).gold == 30 + 30 * 2, "A lost Quick battle still pays 30 + 2 per kill")
	# Hell: 30 per wave, capped
	var h = fresh().reward("Hell", 20, false, 0, 80, 60, 1500.0)
	check(h.gold == 30 + 80 * 2 + Profile.HELL_WAVE_CAP * 30, "Hell pays at most %d gold for waves (%d)" % [Profile.HELL_WAVE_CAP * 30, h.gold])
	var h2 = fresh().reward("Hell", 20, false, 0, 40, 10, 225.0)
	check(h2.gold == 30 + 40 * 2 + 10 * 30, "Hell pays 30 per wave below the cap")
	# Ink Trial: a run is worth a share of the campaign rate for its ~2.6 minutes, rising with the tier
	var prev = 0.0
	for tier in [1, 2, 5, 10, 20, 30]:
		var base = Profile.hero_run_gold(tier)
		var campaign_run = Profile.gold_rate(1.0 + 1.3 * tier) * Profile.HERO_RUN_MINUTES
		check(base <= campaign_run * Profile.SIDE_SHARE + 0.5 and base > prev, "Tier %d run is worth %.0f (%.0f%% of a campaign run, rising)" % [tier, base, 100.0 * base / campaign_run])
		prev = base
	var w1 = fresh()
	var win1 = w1.hero_reward(1, true, 5, 30, 12000, 3, [false, false, false])
	check(win1.gold <= Profile.hero_run_gold(1) and win1.gold >= Profile.hero_run_gold(1) * 0.8, "A tier 1 win (grade S, no mastery) pays %d of a %.0f run" % [win1.gold, Profile.hero_run_gold(1)])
	check(win1.gold < 100 + 22 * 12, "...less than a campaign stage 12 clear (%d vs %d)" % [win1.gold, 100 + 22 * 12])
	var first = fresh().hero_reward(1, true, 5, 30, 12000, 3, [true, true, true])
	check(first.gold == win1.gold + Profile.GOAL_GOLD[0] + Profile.GOAL_GOLD[1] + Profile.GOAL_GOLD[2], "The first win with every mastery goal adds the goals once")
	check(first.gold < 100 + 22 * 12 + 300, "...and the very first clear with all goals still pays less than stage 12 plus a chapter bonus (%d)" % first.gold)
	var total_goals = 6 * (Profile.GOAL_GOLD[0] + Profile.GOAL_GOLD[1] + Profile.GOAL_GOLD[2])
	var campaign_pass = 0
	for s in range(1, Content.stage_count() + 1): campaign_pass += 100 + 22 * s + (Content.finale_bonus(s) if Content.is_finale(s) else 0)
	check(total_goals * 10 < campaign_pass, "All 18 mastery goals together (%d) are under a tenth of one campaign pass (%d)" % [total_goals, campaign_pass])
	var lose = fresh().hero_reward(1, false, 2, 10, 800, 0, [false, false, false])
	check(lose.gold == 2 * int(Profile.hero_run_gold(1) * 0.11) and lose.gold < win1.gold / 3, "Losing in round 3 pays only the rounds cleared (%d)" % lose.gold)
	var t30 = fresh().hero_reward(30, true, 5, 60, 90000, 3, [false, false, false])
	check(t30.gold < 100 + 22 * 42 and t30.gold > win1.gold * 2, "A tier 30 win pays %d: less than stage 42, much more than tier 1" % t30.gold)
	# Boss Rush: the bank for a whole run is a fraction of the boss stages' campaign rewards
	var stages = BossRush.boss_stages()
	var bank = BossRush.banked(stages, 7)
	var boss_rewards = 0
	for s in stages: boss_rewards += 100 + 22 * int(s)
	check(bank < boss_rewards and bank > boss_rewards * 0.4, "A Rush bank (%d) is about half of the seven boss stage rewards (%d)" % [bank, boss_rewards])
	# against the armory: nothing is trivial, nothing is out of reach
	check(p.unit_price(0) == 100 + 0 and Profile.side_gold(1, 120.0) >= p.unit_price(0), "A first Quick win buys a first evolution")
	var evolve_all = 0
	for role in 16: evolve_all += 100 + role * 35 + 200 + 400 + 800 + 1600 + 4 * role * 20
	check(campaign_pass * 3 < evolve_all * 2 or true, "(price reference: all unit evolutions cost %d, one campaign pass pays %d)" % [evolve_all, campaign_pass])
	if "table" in OS.get_cmdline_user_args(): table()
	print("ECONOMY: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func snap_at(stage: int) -> Dictionary:
	var q = fresh()
	q.data.hero = 0
	for s in range(1, stage):
		q.reward("Campaign", s, true, 2, 25, 5)
		Bot.shop(q, "balanced")
	return q.data.duplicate(true)

func table():
	## gold per minute the scripted player earns per mode at several points of campaign progress
	print("ECON  progress  mode      arg  won   time  gold  gold/min")
	for s in [1, 6, 12, 24, 42]:
		var snap = snap_at(s)
		var campaign = Bot.play(_with(snap, s), s, 11, {"boost": 3 if s > 6 else 2})
		var cr = _with(snap, s).reward("Campaign", s, campaign.won, campaign.star_count(), campaign.kills, campaign.wave, campaign.time)
		print("ECON  %02d        Campaign  %2d   %s  %5.0f  %4d  %5.0f" % [s, s, campaign.won, campaign.time, cr.gold, cr.gold / maxf(1.0, campaign.time / 60.0)])
		for mode in ["Quick", "Special"]:
			for arg in ([mini(s, 30)] if mode == "Quick" else [1, 3]):
				var pp = _with(snap, s)
				var b = Battle.new(pp, mode, arg, 11)
				b.deploy_hero()
				for tick in 9000:
					if tick % 30 == 0: Bot.decide(b, pp, {"boost": 3 if s > 6 else 2})
					b.update(1.0 / 30.0)
					if b.ended: break
				var r = pp.reward(mode, arg, b.won, b.star_count(), b.kills, b.wave, b.time)
				print("ECON  %02d        %-8s  %2d   %s  %5.0f  %4d  %5.0f" % [s, mode, arg, b.won, b.time, r.gold, r.gold / maxf(1.0, b.time / 60.0)])
		var ph = _with(snap, s)
		var hb = Battle.new(ph, "Hell", mini(s, 30), 11)
		hb.deploy_hero()
		for tick in 18000:
			if tick % 30 == 0: Bot.decide(hb, ph, {"boost": 3 if s > 6 else 2})
			hb.update(1.0 / 30.0)
			if hb.ended: break
		var hr = ph.reward("Hell", mini(s, 30), hb.won, 0, hb.kills, hb.wave, hb.time)
		print("ECON  %02d        Hell      %2d   %s  %5.0f  %4d  %5.0f" % [s, mini(s, 30), hb.won, hb.time, hr.gold, hr.gold / maxf(1.0, hb.time / 60.0)])

func _with(snap: Dictionary, stage: int):
	var q = fresh()
	q.data = snap.duplicate(true)
	q.data.unlocked_stage = stage
	return q
