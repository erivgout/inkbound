extends RefCounted
## Boss Rush screens: the menu (lineup, rules, records), the rest between fights, and the final result. The rules themselves live in
## boss_rush.gd; main.gd owns the run (`rush_run`) and starts each fight with start_battle("Rush", ...). Built from the UI kit.
const UI = preload("res://scripts/ui/ui.gd")
const T = preload("res://scripts/ui/tok.gd")
const BossRush = preload("res://scripts/boss_rush.gd")
const Chronicle = preload("res://scripts/chronicle.gd")
const Content = preload("res://scripts/content.gd")
const Art = preload("res://scripts/art.gd")
var g

func fmt_time(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]

func pct(x: float) -> String:
	return "%d%%" % roundi(x * 100.0)

func boss_portrait(stage: int, pos: Vector2, target: float, locked: bool, parent: Control = null):
	## A boss figure (or its silhouette) standing on `pos`.
	var id = BossRush.boss_id(stage)
	var info = Chronicle.info(id)
	var a = Art.new()
	a.screen = "portraits"
	var spec = info.art.duplicate()
	spec["pos"] = pos
	spec["scale"] = target / 120.0
	spec["shadow"] = true
	spec["pose"] = {"mv": 0.0}
	a.portraits = [spec]
	if locked: a.modulate = Color(0.20, 0.22, 0.21, 0.85)
	(parent if parent != null else g.ui).add_child(a)

func plain_name(stage: int) -> String:
	return BossRush.boss_name(stage)

# ---- the menu -------------------------------------------------------------------------------------------------------------------
func menu():
	g.clear_screen("rush")
	UI.game = g
	var rect = UI.frame(g, "Boss Rush", "modes", "Every boss you have beaten, back to back, with the army you built.")
	var p = g.profile
	var all = BossRush.boss_stages()
	var lineup = BossRush.lineup(p)
	UI.box(g.ui, rect, "page")
	var x0 = rect.position.x + 24
	for i in all.size():
		var x = x0 + i * 150.0
		var beaten = i < lineup.size()
		var card = UI.box(g.ui, Rect2(x, rect.position.y + 20, 142, 226), "slip", "vellum", {locked = not beaten})
		var seat = UI.box(card, Rect2(8, 8, 118, 148), "seat", "vellum", {locked = not beaten})
		boss_portrait(int(all[i]), Vector2(x + 66, rect.position.y + 142), 80.0, not beaten)
		var nm = UI.label(card, plain_name(int(all[i])).trim_prefix("The ") if beaten else "Unknown boss", Rect2(6, 160, 126, 24), T.T_SMALL, T.INK, "bold", HORIZONTAL_ALIGNMENT_CENTER)
		nm.clip_text = true
		UI.chip(card, Vector2(14, 188), "Beaten" if beaten else "Not yet", "check" if beaten else "lock", "sunk", T.T_SMALL, 28.0)
	var blocks = [
		["Carries over", "swords", "Keep health, ink, every cooldown, your hero and each survivor, at the health they have."],
		["Between fights", "tent", "A short rest: keep +%s, ink +%s, troops +%s health, cooldowns %d s shorter. You may cash out." % [pct(BossRush.REST_KEEP), pct(BossRush.REST_MANA), pct(BossRush.REST_TROOPS), int(BossRush.REST_COOLDOWN)]],
		["Escalation", "bolt", "Each boss has more health and hits harder than the last. The early bosses are raised to Rush strength."],
		["Pays", "coin", "A bounty per boss that grows each fight. Fall and keep %s of the bank. Cash out, or clear every boss, and keep it all (clear bonus +%s)." % [pct(BossRush.FALL_SHARE), pct(BossRush.CLEAR_BONUS)]],
	]
	for i in blocks.size():
		var x = x0 + i * 261.0
		var card = UI.box(g.ui, Rect2(x, rect.position.y + 262, 250, 196), "slip", "vellum", {lift = 0.0, stitched = true})
		UI.icon(card, blocks[i][1], Vector2(28, 28), 15, T.VERDI)
		UI.label(card, blocks[i][0], Rect2(52, 10, 190, 36), T.T_LEAD, T.INK, "bold")
		UI.para(card, blocks[i][2], Rect2(14, 52, 224, 140), T.T_SMALL + 1, T.INK, "body")
	var rush = p.data.rush
	var rec = "Best run: %d %s felled in %d %s, %d cleared." % [rush.best, "boss" if rush.best == 1 else "bosses", rush.runs, "run" if rush.runs == 1 else "runs", rush.clears]
	for key in rush.times: rec += " Fastest %d-boss clear: %s." % [int(key), fmt_time(float(rush.times[key]))]
	UI.para(g.ui, rec, Rect2(x0 + 4, rect.position.y + 482, 640, 52), T.T_BODY, T.INK_SOFT, "body")
	var open_it = BossRush.unlocked(p)
	var go = UI.button(g.ui, "Start the rush", Rect2(rect.end.x - 24 - 380, rect.end.y - 24 - 88, 380, 88), func(): g.start_rush(), "seal", {glyph = "hammer", fsize = 26, snd = "confirm"})
	go.disabled = not open_it
	go.name = "start_rush"
	var msg = "Beat %d region bosses in the campaign to open the Rush." % BossRush.MIN_BOSSES if not open_it else ("%d bosses in this run. Beat more campaign bosses to lengthen it." % lineup.size() if lineup.size() < all.size() else "All seven bosses stand in this run.")
	var ml = UI.para(g.ui, msg, Rect2(x0 + 4, rect.end.y - 24 - 70, 640, 60), T.T_BODY, T.SEAL_LO if not open_it else T.VERDI_LO, "bold")
	ml.name = "rush_message"

# ---- between fights -----------------------------------------------------------------------------------------------------
func rest():
	## Shown after a won fight when another boss waits. `g.rush_run` already holds the captured state.
	var run = g.rush_run
	var c = run.carry
	var b = g.battle
	var mana_max = b.mana_max
	var after = BossRush.rested(c, mana_max)
	g.clear_screen("rush_rest")
	UI.game = g
	var rect = UI.frame(g, "%s falls" % plain_name(run.stages[run.fight - 1]), "modes", "Fight %d of %d won. Rest, then face %s." % [run.fight, run.stages.size(), plain_name(run.stage()).replace("The ", "the ")])
	UI.box(g.ui, rect, "page")
	var heroes = 0
	for t in c.troops: if t.hero: heroes += 1
	var troops = c.troops.size() - heroes
	var hero_text = "Alive on the field" if heroes > 0 else ("Recovering, %d s left" % int(after.hero_cooldown) if after.hero_cooldown > 0.0 else "Ready to deploy")
	var rows = [
		["Keep", "tower", pct(c.castle), pct(after.castle)],
		["Ink", "drop", str(int(c.mana)), str(int(after.mana))],
		["Army", "people", "%d troops" % troops, "healed +%s" % pct(BossRush.REST_TROOPS)],
		["Hero", "crown", hero_text, ""],
		["Cooldowns", "hourglass", "all shortened by %d s" % int(BossRush.REST_COOLDOWN), ""],
	]
	var x0 = rect.position.x + 24
	for i in rows.size():
		var y = rect.position.y + 22 + i * 80.0
		var row = UI.box(g.ui, Rect2(x0, y, 560, 70), "slip", "vellum", {lift = 3.0})
		UI.icon(row, rows[i][1], Vector2(34, 35), 17, T.VERDI)
		UI.label(row, rows[i][0], Rect2(66, 20, 120, 30), T.T_LEAD, T.INK, "bold")
		if rows[i][3] != "" and rows[i][0] != "Army":
			UI.label(row, rows[i][2], Rect2(200, 20, 100, 30), T.T_LEAD, T.INK_SOFT, "bold", HORIZONTAL_ALIGNMENT_RIGHT)
			UI.icon(row, "chev_r", Vector2(330, 35), 12, T.INK)
			UI.label(row, rows[i][3], Rect2(354, 20, 120, 30), T.T_LEAD, T.VERDI_LO, "bold")
		else:
			UI.label(row, rows[i][2] + ("" if rows[i][3] == "" else ", " + rows[i][3]), Rect2(200, 20, 350, 30), T.T_BODY, T.INK, "bold")
	var side = UI.box(g.ui, Rect2(rect.position.x + 612, rect.position.y + 22, rect.size.x - 612 - 24, 390), "slip", "sunk", {lift = 0.0})
	UI.label(side, "Next boss", Rect2(20, 12, 200, 26), T.T_BODY, T.SEAL, "bold")
	UI.label(side, plain_name(run.stage()), Rect2(20, 38, side.size.x - 40, 44), T.T_TITLE - 2, T.INK, "display")
	UI.box(side, Rect2(20, 92, side.size.x - 40, 230), "seat")
	boss_portrait(run.stage(), Vector2(side.position.x + side.size.x * 0.5, side.position.y + 300), 150.0, false)
	UI.label(side, "Rush strength x%.1f: this boss hits harder than the last." % BossRush.difficulty_for(float(Content.stage(run.stage()).difficulty), run.fight), Rect2(20, 334, side.size.x - 40, 44), T.T_SMALL, T.INK_SOFT, "body", HORIZONTAL_ALIGNMENT_LEFT, true)
	var banked = BossRush.banked(run.stages, run.felled)
	UI.label(g.ui, "%d of %d %s felled in %s." % [run.felled, run.stages.size(), "boss" if run.stages.size() == 1 else "bosses", fmt_time(run.seconds)], Rect2(x0 + 4, rect.position.y + 430, 560, 28), T.T_BODY, T.INK_SOFT, "body")
	var cash = UI.button(g.ui, "Cash out", Rect2(x0, rect.end.y - 24 - 84, 330, 84), func(): g.rush_cash_out(), "plain", {price = banked, fsize = 22, snd = "back"})
	cash.name = "cash_out"
	UI.para(g.ui, "Falling in battle keeps only %s of the bank." % pct(BossRush.FALL_SHARE), Rect2(x0 + 346, rect.end.y - 24 - 78, 230, 72), T.T_SMALL, T.INK_SOFT, "body")
	var nxt = UI.button(g.ui, "Next boss", Rect2(rect.end.x - 24 - 380, rect.end.y - 24 - 84, 380, 84), func(): g.rush_next_fight(), "seal", {glyph = "swords", fsize = 26, snd = "confirm"})
	nxt.name = "next_boss"

# ---- result -----------------------------------------------------------------------------------------------------------------
func result(reward: Dictionary):
	var run = g.rush_run
	var cleared = run.outcome == "cleared"
	var title = "Every boss, felled" if cleared else ("Stopped while ahead" if run.outcome == "cashed" else "The ink will rise again")
	var sub = {"cleared": "Boss Rush cleared.", "cashed": "You cashed out.", "fell": "Fell in fight %d of %d." % [run.fight + 1, run.stages.size()], "abandoned": "You abandoned the run."}[run.outcome]
	var lvl_extra = 100.0 if int(reward.get("level_to", 1)) > int(reward.get("level_from", 1)) else 0.0  # room for the level-up strip (hero_kit.gd)
	var m = g.make_modal(title, sub, Vector2(880, 520 + lvl_extra), "hammer")
	var r: Rect2 = m.rect
	var s = m.sheet
	var n = run.stages.size()
	var row = UI.stars(s, Vector2(r.position.x, r.position.y + 96), run.felled, n, 46.0)
	row.name = "felled_row"
	UI.thump(row, 0.1)
	var count = UI.label(s, "%d of %d bosses" % [run.felled, n], Rect2(r.position.x + 380, r.position.y + 92, 360, 56), T.T_HEAD + 8, T.INK, "bold")
	UI.rise(count, 0.25)
	var cx = r.position.x
	var t1 = UI.tag(s, Rect2(cx, r.position.y + 168, 220, 48), "+%d gold" % reward.gold, "coin", "brass", T.T_LEAD)
	var t2 = UI.tag(s, Rect2(cx + 236, r.position.y + 168, 220, 48), "+%d hero xp" % reward.xp, "star", "vellum", T.T_LEAD)
	UI.rise(t1, 0.4)
	UI.rise(t2, 0.5)
	var detail = "%s fighting, %d %s defeated.\n" % [fmt_time(run.seconds), run.kills, "foe" if int(run.kills) == 1 else "foes"]
	if cleared: detail += "Bounties %d plus a %s clear bonus.\n" % [reward.banked, pct(BossRush.CLEAR_BONUS)]
	elif run.outcome == "cashed": detail += "Bounties of %d, paid in full.\n" % reward.banked
	else: detail += "Bounties of %d banked; %s paid.\n" % [reward.banked, pct(BossRush.FALL_SHARE)]
	if reward.record_time: detail += "New fastest clear.\n"
	detail += "Best run: %d %s felled." % [g.profile.data.rush.best, "boss" if int(g.profile.data.rush.best) == 1 else "bosses"]
	UI.para(s, detail, Rect2(r.position.x, r.position.y + 236, r.size.x, 150), T.T_BODY, T.INK_SOFT, "body")
	g.hud_ui.level_strip(s, r, r.position.y + 340.0, reward)
	if reward.record_time:
		UI.thump(UI.stamp(s, "New record", Vector2(r.end.x - 120, r.position.y + 190), Vector2(190, 48), T.SEAL, -5.0, "star", T.T_LEAD), 0.7)
	UI.button(s, "Modes", Rect2(r.position.x, r.end.y - 72, 240, 72), g.show_modes, "plain", {glyph = "swords", snd = "back"})
	UI.button(s, "Rush again", Rect2(r.end.x - 340, r.end.y - 72, 340, 72), func(): g.show_rush_menu(), "seal", {glyph = "hammer", fsize = 24, snd = "confirm"})
