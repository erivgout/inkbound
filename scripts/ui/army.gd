extends RefCounted
## The Armory: units, heroes, fortress, skills and equipment on one vellum page with file-folder tabs.
## Rules and prices are the profile's (scripts/profile.gd); this file only presents them. Tab and page live on main (`tab`, `page`).
const UI = preload("res://scripts/ui/ui.gd")
const T = preload("res://scripts/ui/tok.gd")
const Content = preload("res://scripts/content.gd")
const Kit = preload("res://scripts/hero_kit.gd")
const Reveal = preload("res://scripts/ui/evolve_reveal.gd")
var g
var hero_page = "ABILITIES"      # Heroes tab: ABILITIES (the track) or STATS (stat points)
var flash_key = ""            # the card to acknowledge after a purchase or equip (set before the screen rebuilds)
const TABS = [["UNITS", "Units", "swords"], ["HEROES", "Heroes", "crown"], ["FORTRESS", "Fortress", "tower"], ["SKILLS", "Skills", "burst"], ["EQUIPMENT", "Equipment", "armor"]]
const PAGE = Rect2(150, 126, 1094, 578)
const INNER = Rect2(176, 146, 1042, 540)

func hero_name(i: int) -> String:
	return String(Content.HEROES[i][0]).capitalize()

func build():
	g.clear_screen("armory")
	UI.game = g
	UI.frame(g, "Armory", "armory", "")
	UI.box(g.ui, PAGE, "page")
	for i in TABS.size():
		var tab_id = TABS[i][0]
		var b = UI.button(g.ui, TABS[i][1], Rect2(158 + i * 206, 76, 200, 58), func(): g.tab = tab_id; g.page = 0; g.show_armory(), "folder", {icon = TABS[i][2], selected = g.tab == tab_id, fsize = T.T_BODY, snd = "tab"})
		b.name = "folder_" + String(tab_id).to_lower()
	match g.tab:
		"UNITS": units()
		"HEROES": heroes()
		"FORTRESS": fortress()
		"SKILLS": skills()
		"EQUIPMENT": equipment()

func ack(card: Control, key: String):
	if flash_key == key:
		flash_key = ""
		UI.pulse(card)

func pager(pages: int, summary: String):
	var y = 634.0
	var l = UI.round_button(g.ui, "chev_l", Vector2(INNER.position.x + 30, y + 28), 56, func(): g.page = maxi(0, g.page - 1); g.show_armory(), "plain", {snd = "page"})
	l.disabled = g.page <= 0
	l.name = "page_prev"
	UI.label(g.ui, "Page %d of %d" % [g.page + 1, pages], Rect2(INNER.position.x + 66, y + 14, 130, 30), T.T_BODY, T.INK, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	var r = UI.round_button(g.ui, "chev_r", Vector2(INNER.position.x + 232, y + 28), 56, func(): g.page = mini(pages - 1, g.page + 1); g.show_armory(), "plain", {snd = "page"})
	r.disabled = g.page >= pages - 1
	r.name = "page_next"
	UI.label(g.ui, summary, Rect2(INNER.position.x + 276, y + 14, 420, 30), T.T_BODY, T.INK_SOFT, "body")

func short_by(price: int) -> String:
	return "Need %d more" % maxi(0, price - int(g.profile.data.gold))

# ============================================================================================ units
func units():
	var d = g.profile.data
	for i in 8:
		var role = g.page * 8 + i
		var rank = int(d.ranks[role])
		var spec = Content.unit(role, maxi(0, rank))
		var x = INNER.position.x + (i % 4) * 178.0
		var y = INNER.position.y + (i / 4) * 242.0
		var sel = role == g.selected_role
		var equipped = role in d.deck
		var b = UI.button(g.ui, "", Rect2(x, y, 168, 232), func(): g.selected_role = role; g.show_armory(), "plain", {selected = sel, snd = "tap"})
		b.name = "unit_%d" % role
		var seat = UI.box(g.ui, Rect2(x + 9, y + 9, 144, 124), "seat", "vellum", {locked = rank < 0})
		seat.mouse_filter = Control.MOUSE_FILTER_IGNORE
		g.preview(Vector2(x + 80, y + 118), spec.kind, Reveal.fit(spec.kind, 1.05, 136.0, 114.0, maxi(0, rank)), false, g.ui, -1, maxi(0, rank))
		var nm = UI.label(g.ui, spec.name, Rect2(x + 10, y + 138, 148, 28), T.T_LEAD - 1, T.INK, "bold", HORIZONTAL_ALIGNMENT_CENTER)
		if rank < 0:
			UI.chip(g.ui, Vector2(x + 28, y + 166), "Locked", "lock", "sunk", T.T_SMALL, 28.0)
		else:
			var st = UI.stars(g.ui, Vector2(x + 26, y + 170), rank + 1, 5, 22.0)
		UI.chip(g.ui, Vector2(x + 28, y + 198), "%d" % spec.cost, "drop", "sunk", T.T_SMALL, 28.0)
		if equipped:
			UI.stamp(g.ui, "In army", Vector2(x + 106, y + 14), Vector2(100, 28), T.VERDI, -5.0, "check", T.T_SMALL)
		ack(b, "unit:%d" % role)
	# detail
	var rank = int(d.ranks[g.selected_role])
	var spec = Content.unit(g.selected_role, maxi(0, rank))
	var dx = INNER.position.x + 718.0
	var dw = INNER.end.x - dx
	var card = UI.box(g.ui, Rect2(dx, INNER.position.y, dw, 540), "slip", "sunk", {lift = 0.0})
	UI.label(card, spec.name, Rect2(18, 6, dw - 30, 40), T.T_TITLE - 4, T.INK, "display")
	var ch = UI.chip(card, Vector2(18, 48), Content.RANKS[maxi(0, rank)], "star", "vellum")
	UI.chip(card, Vector2(26 + ch.size.x, 48), "Air" if spec.flying else "Ground", "wings" if false else ("chev_u" if spec.flying else "chev_d"), "vellum")
	var nxt = Content.unit(g.selected_role, maxi(0, rank + 1)) if rank < 4 else spec
	look_strip(card, Rect2(14, 84, dw - 28, 112), spec, rank)
	var desc = UI.para(card, spec.description, Rect2(18, 200, dw - 36, 46), T.T_SMALL, T.INK, "body")
	var stats = [["heart", spec.hp, nxt.hp, "Health"], ["sword", spec.damage, nxt.damage, "Attack"], ["drop", spec.cost, nxt.cost, "Ink cost"], ["target", spec.reach, spec.reach, "Range"]]
	for i in 4:
		var sx = 14.0 + (i % 2) * (dw - 28.0) / 2.0
		var sy = 246.0 + (i / 2) * 48.0
		UI.icon(card, stats[i][0], Vector2(sx + 14, sy + 22), 12, T.VERDI if i != 2 else T.INDIGO)
		UI.label(card, str(int(stats[i][1])), Rect2(sx + 34, sy + 0, 80, 26), T.T_LEAD, T.INK, "bold")
		UI.label(card, stats[i][3], Rect2(sx + 34, sy + 24, 100, 20), T.T_SMALL, T.INK_SOFT, "body")
		if rank < 4 and rank >= 0 and int(stats[i][2]) != int(stats[i][1]):
			var delta = int(stats[i][2]) - int(stats[i][1])
			UI.label(card, ("+%d" if delta > 0 else "%d") % delta, Rect2(sx + 84, sy + 2, 60, 22), T.T_SMALL, T.VERDI_LO if (delta > 0) != (i == 2) else T.SEAL_LO, "bold")
	var warn = rank < 4 and nxt.cost > 220 + d.upgrades.capacity * 30
	if warn:
		UI.para(card, "Needs a larger reservoir or ink well to deploy.", Rect2(18, 344, dw - 36, 40), T.T_SMALL, T.SEAL_LO, "bold")
	var by = 346.0 + (40.0 if warn else 0.0)
	var price = g.profile.unit_price(g.selected_role)
	var label = "Max tier" if rank == 4 else ("Recruit" if rank < 0 else "Evolve")
	var buy = UI.button(card, label, Rect2(14, by, dw - 28, 80), func(): evolve(g.selected_role), "seal", {price = price if rank < 4 else -1, sub = short_by(price) if (rank < 4 and d.gold < price) else "", fsize = 24, snd = "none"})
	buy.disabled = rank == 4 or d.gold < price
	buy.name = "buy_unit"
	var eq = UI.button(card, "Remove from army" if g.selected_role in d.deck else "Equip", Rect2(14, by + 90.0, dw - 28, 64), func():
		if g.profile.toggle_unit(g.selected_role):
			flash_key = "unit:%d" % g.selected_role
			g.show_armory()
		else: g.toast("Equip up to six units; keep at least one in your army.")
	, "verdi" if g.selected_role in d.deck else "plain", {icon = "check" if g.selected_role in d.deck else "plus", fsize = 20, snd = "equip"})
	eq.disabled = rank < 0
	eq.name = "equip_unit"
	pager(2, "%d of 6 in your army" % d.deck.size())

## The selected class's look now and, if it can evolve, the look the next tier gives (so the price buys something you can see).
func look_strip(card: Control, r: Rect2, spec: Dictionary, rank: int):
	var seat = UI.box(card, r, "seat", "vellum", {locked = rank < 0})
	seat.name = "look_strip"
	seat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var foot = r.position.y + r.size.y - 8.0
	var parent = g.ui
	var origin = card.position   # portraits are Art nodes on g.ui, so they use screen coordinates
	if rank >= 0 and rank < 4:
		var lx = origin.x + r.position.x + r.size.x * 0.25
		var rx = origin.x + r.position.x + r.size.x * 0.75
		Reveal.portrait(parent, Vector2(lx, origin.y + foot), spec.kind, rank, 0.85, r.size.x * 0.42, 0, 92.0)
		Reveal.portrait(parent, Vector2(rx, origin.y + foot), spec.kind, rank + 1, 0.85, r.size.x * 0.42, 0, 92.0)
		UI.icon(card, "chev_r", Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.5), 14, T.BRASS_LO)
		UI.label(card, "Now", Rect2(r.position.x + 8, r.position.y + 4, 90, 20), T.T_SMALL, T.INK_SOFT, "bold")
		UI.label(card, "Next: " + Content.RANKS[rank + 1], Rect2(r.position.x + r.size.x * 0.5 + 12, r.position.y + 4, r.size.x * 0.5 - 18, 20), T.T_SMALL, T.INK, "bold")
	else:
		Reveal.portrait(parent, Vector2(origin.x + r.position.x + r.size.x * 0.5, origin.y + foot), spec.kind, maxi(rank, 0), 0.85, r.size.x * 0.8, 0, 92.0)
		UI.label(card, "Highest tier" if rank == 4 else "Recruit to see it in your army", Rect2(r.position.x + 8, r.position.y + 4, r.size.x - 16, 20), T.T_SMALL, T.INK_SOFT, "bold")

## Evolve (or recruit) a class; an evolution of a recruited class plays the reveal over the Armory.
func evolve(role: int):
	var old = int(g.profile.data.ranks[role])
	var ok = g.profile.buy_unit(role)
	g.purchase(ok, "unit:%d" % role)
	if ok and old >= 0:
		Reveal.show(g, role, old, old + 1)

# ============================================================================================ heroes
func heroes():
	var d = g.profile.data
	var sel_h = int(g.selected_hero)
	var new_here = g.profile.kit_new(sel_h)   # unlocks not yet shown for the selected hero (marked seen below, after they are drawn)
	for i in 6:
		var h = Content.HEROES[i]
		var x = INNER.position.x + (i % 3) * 232.0
		var y = INNER.position.y + (i / 3) * 250.0
		var sel = i == g.selected_hero
		var b = UI.button(g.ui, "", Rect2(x, y, 222, 240), func(): g.selected_hero = i; g.show_armory(), "plain", {selected = sel, snd = "tap"})
		b.name = "hero_%d" % i
		UI.box(g.ui, Rect2(x + 9, y + 9, 196, 140), "seat").mouse_filter = Control.MOUSE_FILTER_IGNORE
		g.preview(Vector2(x + 106, y + 132), h[2], 1.3, true, g.ui, i)
		# one star per ability learned, out of five: the track at a glance
		var learned = Kit.count(i, int(d.hero_levels[i]))
		UI.stars(g.ui, Vector2(x + 16, y + 16), learned, Kit.LEVELS.size(), 18.0).name = "pips_%d" % i
		if not g.profile.kit_new(i).is_empty():
			UI.tag(g.ui, Rect2(x + 142, y + 14, 66, 24), "New", "", "seal", T.T_MICRO).name = "new_%d" % i
		UI.label(g.ui, hero_name(i), Rect2(x + 10, y + 152, 196, 30), T.T_LEAD + 2, T.INK, "bold", HORIZONTAL_ALIGNMENT_CENTER)
		UI.label(g.ui, h[1], Rect2(x + 10, y + 182, 196, 24), T.T_SMALL, T.INK_SOFT, "italic", HORIZONTAL_ALIGNMENT_CENTER)
		UI.chip(g.ui, Vector2(x + 54, y + 206), "Level %d" % d.hero_levels[i], "", "sunk", T.T_SMALL, 28.0)
		if i == d.hero:
			UI.stamp(g.ui, "Leads", Vector2(x + 178, y + 221), Vector2(80, 30), T.SEAL, -5.0, "crown", T.T_SMALL)
		ack(b, "hero:%d" % i)
	var h = Content.HEROES[sel_h]
	var dx = INNER.position.x + 706.0
	var dw = INNER.end.x - dx
	var card = UI.box(g.ui, Rect2(dx, INNER.position.y, dw, 540), "slip", "sunk", {lift = 0.0})
	UI.label(card, hero_name(sel_h), Rect2(18, 8, dw - 30, 46), T.T_TITLE - 2, T.INK, "display")
	UI.label(card, h[1], Rect2(20, 52, dw - 30, 26), T.T_BODY, T.INK_SOFT, "italic")
	var lvl = int(d.hero_levels[sel_h])
	var xpg = UI.gauge(card, Rect2(18, 84, dw - 36, 32), T.VERDI, "", {ticks = 10, show_trail = false})
	xpg.set_value(float(d.hero_xp[sel_h]) / (lvl * 100.0), "Level %d, experience %d of %d" % [lvl, d.hero_xp[sel_h], lvl * 100])
	var pts = int(d.hero_points[sel_h])
	var tw = (dw - 36.0 - 8.0) / 2.0
	for k in 2:
		var page_id = ["ABILITIES", "STATS"][k]
		var label = "Abilities" if k == 0 else ("Stats (%d)" % pts if pts > 0 else "Stats")
		var tb = UI.button(card, label, Rect2(18 + k * (tw + 8.0), 124, tw, 56), func(): hero_page = page_id; g.show_armory(), "plain", {selected = hero_page == page_id, fsize = T.T_BODY, snd = "tab"})
		tb.name = "hero_page_" + String(page_id).to_lower()
	if hero_page == "STATS":
		hero_stats(card, dw, sel_h, pts)
	else:
		hero_track(card, dw, sel_h, lvl, new_here)
	var lead = sel_h == d.hero
	var lb = UI.button(card, "Leads your army" if lead else "Lead with " + hero_name(sel_h), Rect2(14, 462, dw - 28, 68), func(): d.hero = sel_h; g.profile.save(); flash_key = "hero:%d" % sel_h; g.show_armory(), "verdi" if lead else "seal", {icon = "crown", fsize = 22, snd = "equip"})
	lb.name = "lead_hero"
	UI.label(g.ui, "All six heroes are yours. Any mode earns experience for the lead hero.", Rect2(INNER.position.x + 2, 650, 680, 36), T.T_BODY, T.INK_SOFT, "italic")
	g.profile.kit_mark_seen(sel_h)

func hero_stats(card: Control, dw: float, hero_i: int, pts: int):
	var d = g.profile.data
	UI.label(card, "%d stat %s to spend" % [pts, "point" if pts == 1 else "points"], Rect2(18, 192, dw - 36, 26), T.T_BODY, T.INK if pts > 0 else T.INK_SOFT, "bold")
	var names = ["Power", "Vitality", "Agility"]
	var hints = ["Damage", "Health", "Speed"]
	for i in 3:
		var stat = ["power", "vitality", "agility"][i]
		var y = 222.0 + i * 74.0
		UI.label(card, names[i], Rect2(18, y + 8, 140, 28), T.T_LEAD, T.INK, "bold")
		UI.label(card, hints[i], Rect2(18, y + 36, 140, 22), T.T_SMALL, T.INK_SOFT, "body")
		UI.label(card, str(d.hero_stats[hero_i].get(stat, 0)), Rect2(dw - 190, y, 70, 64), T.T_HEAD, T.INK, "bold", HORIZONTAL_ALIGNMENT_RIGHT)
		var pb = UI.round_button(card, "plus", Vector2(dw - 52, y + 32), 56, func():
			d.hero = hero_i
			g.profile.allocate(stat)
			flash_key = "hero:%d" % hero_i
			g.show_armory()
		, "verdi", {snd = "equip"})
		pb.disabled = pts <= 0
		pb.name = "stat_" + stat

## The hero's track: the base skill, then every unlock with its level, what it is, and whether it is learned, next or still locked.
func hero_track(card: Control, dw: float, hero_i: int, lvl: int, new_here: Array):
	var h = Content.HEROES[hero_i]
	var rows: Array = [{"id": "", "level": 1, "name": h[6], "brief": h[7], "type": "skill"}]
	rows.append_array(Kit.track(hero_i))
	var nxt = Kit.next(hero_i, lvl)
	var new_ids: Array = []
	for e in new_here: new_ids.append(e.id)
	for i in rows.size():
		var e = rows[i]
		var y = 188.0 + i * 45.0
		var learned = lvl >= int(e.level)
		var is_next = not nxt.is_empty() and e.get("id", "") == nxt.id
		var r = Rect2(14, y, dw - 28, 42)
		var b = UI.button(card, "", r, func(): show_ability(hero_i, e), "plain", {selected = is_next, snd = "tap"})
		b.name = "ability_%d" % i
		b.plates = [Rect2(34, 2, r.size.x - 40, 38)]
		var icon = "burst" if i == 0 else ("check" if learned else ("sparkle" if is_next else "lock"))
		var col = T.BRASS_LO if i == 0 else (T.VERDI if learned else (T.BRASS_LO if is_next else T.INK_SOFT))
		UI.icon(b, icon, Vector2(18, 21), 11, col)
		var nm = UI.label(b, e.name, Rect2(36, 0, r.size.x - 120, 22), T.T_BODY, T.INK if learned or is_next else T.INK_SOFT, "bold")
		nm.clip_text = true
		var lv_text = "Level %d" % e.level if i > 0 else "Base skill"
		if e.get("id", "") in new_ids:
			UI.tag(b, Rect2(r.size.x - 152, 2, 64, 20), "New", "", "seal", T.T_MICRO)
		UI.label(b, lv_text, Rect2(r.size.x - 78, 2, 70, 20), T.T_SMALL, T.VERDI_LO if learned else T.INK_SOFT, "bold", HORIZONTAL_ALIGNMENT_RIGHT)
		var br = UI.label(b, e.brief, Rect2(36, 19, r.size.x - 44, 20), T.T_SMALL, T.INK_SOFT, "body")
		br.clip_text = true

## One ability in full: where it comes from and what it does in each mode.
func show_ability(hero_i: int, e: Dictionary):
	var lvl = int(g.profile.data.hero_levels[hero_i])
	var base = e.get("id", "") == ""
	var learned = lvl >= int(e.level)
	var m = g.make_modal(e.name, "%s, %s" % [hero_name(hero_i), "base skill" if base else Kit.type_word(e).to_lower()], Vector2(780, 470 if not base else 360), "burst")
	var s = m.sheet
	var r: Rect2 = m.rect
	var y = r.position.y + 84.0
	if base:
		UI.para(s, e.brief + " Every hero starts with this skill, in every lane battle. In the Ink Trial the same fantasy runs on the ink gauge.", Rect2(r.position.x, y, r.size.x, 90), T.T_LEAD - 2, T.INK, "body")
	else:
		var status = "Learned at level %d." % e.level if learned else "Unlocks at level %d. %s is level %d." % [e.level, hero_name(hero_i), lvl]
		UI.chip(s, Vector2(r.position.x, y), status, "check" if learned else "lock", "sunk", T.T_SMALL)
		y += 44.0
		UI.label(s, "In lane battles", Rect2(r.position.x, y, 300, 24), T.T_BODY, T.SEAL, "bold")
		var p1 = UI.para(s, Kit.lane_text(e), Rect2(r.position.x, y + 26, r.size.x, 90), T.T_BODY, T.INK, "body")
		y += 30.0 + maxf(1.0, p1.get_line_count()) * 22.0 + 14.0
		UI.label(s, "In the Ink Trial", Rect2(r.position.x, y, 300, 24), T.T_BODY, T.SEAL, "bold")
		UI.para(s, Kit.trial_text(e), Rect2(r.position.x, y + 26, r.size.x, 90), T.T_BODY, T.INK, "body")
	UI.button(s, "Close", Rect2(r.end.x - 200, r.end.y - 62, 200, 62), g.close_modal, "plain", {snd = "back"}).name = "ability_close"

# ============================================================================================ fortress
func fortress():
	var d = g.profile.data
	for i in 6:
		var u = Content.UPGRADES[i]
		var level = int(d.upgrades[u[2]])
		var x = INNER.position.x + (i % 3) * 354.0
		var y = INNER.position.y + (i / 3) * 250.0
		var card = UI.box(g.ui, Rect2(x, y, 334, 252), "slip", "vellum")
		var ico = ["tower", "drop", "flask", "ballista", "sword", "shield"][i]
		UI.icon(card, ico, Vector2(34, 36), 20, T.INDIGO if ico in ["drop", "flask"] else T.VERDI)
		UI.label(card, u[0], Rect2(66, 14, 250, 40), T.T_HEAD, T.INK, "display")
		UI.label(card, u[1], Rect2(20, 62, 300, 26), T.T_SMALL, T.INK_SOFT, "body")
		var gg = UI.gauge(card, Rect2(18, 96, 296, 30), T.VERDI, "", {ticks = 20, show_trail = false})
		gg.set_value(level / 20.0, "Level %d of 20" % level)
		var price = g.profile.upgrade_price(u[2])
		var b = UI.button(card, "Max level" if level >= 20 else "Upgrade", Rect2(14, 140, 296, 84), func(): g.purchase(g.profile.buy_upgrade(u[2]), "fort:%d" % i), "ink", {price = price if level < 20 else -1, sub = short_by(price) if (level < 20 and d.gold < price) else "", fsize = 22, snd = "none"})
		b.disabled = level >= 20 or d.gold < price
		b.name = "upgrade_" + u[2]
		ack(card, "fort:%d" % i)

# ============================================================================================ skills
func skills():
	var d = g.profile.data
	for i in 6:
		var id = g.page * 6 + i
		if id >= 20: break
		var skill = Content.SKILLS[id]
		var level = int(d.skill_levels[id])
		var x = INNER.position.x + (i % 3) * 354.0
		var y = INNER.position.y + (i / 3) * 238.0
		var card = UI.box(g.ui, Rect2(x, y, 334, 226), "slip", "vellum", {selected = id in d.skills})
		UI.label(card, skill[0], Rect2(18, 10, 200, 36), T.T_HEAD, T.INK, "display")
		var st = UI.stars(card, Vector2(206, 14), level, 5, 22.0)
		UI.chip(card, Vector2(18, 48), "%d ink" % skill[2], "drop", "sunk", T.T_SMALL, 28.0)
		UI.para(card, skill[1], Rect2(18, 82, 300, 48), T.T_SMALL, T.INK, "body")
		var price = 120 + id * 25 + level * 100
		var b = UI.button(card, "Max level" if level >= 5 else ("Learn" if level == 0 else "Upgrade"), Rect2(12, 138, 184, 72), func(): g.purchase(g.profile.buy_skill(id), "skill:%d" % id), "ink", {price = price if level < 5 else -1, fsize = 19, snd = "none"})
		b.disabled = level >= 5 or d.gold < price
		b.name = "skill_buy_%d" % id
		var on = id in d.skills
		var eq = UI.button(card, "Equipped" if on else "Equip", Rect2(206, 138, 112, 72), func():
			if g.profile.toggle_skill(id):
				flash_key = "skill:%d" % id
				g.show_armory()
			else: g.toast("Equip up to three skills. Remove one to make room.")
		, "verdi" if on else "plain", {icon = "check" if on else "", fsize = 17, snd = "equip"})
		eq.disabled = level == 0
		eq.name = "skill_equip_%d" % id
		ack(card, "skill:%d" % id)
	pager(4, "%d of 3 skills equipped" % d.skills.size())

# ============================================================================================ equipment
func equipment():
	var d = g.profile.data
	var slots = ["Blade", "Armor", "Charm", "Flask"]
	var effects = ["army damage", "army health", "cooldown reduction", "ink generation"]
	for i in 8:
		var id = g.page * 8 + i
		var slot = id % 4
		var tier = id / 4
		var x = INNER.position.x + (i % 4) * 263.0
		var y = INNER.position.y + (i / 4) * 238.0
		var owned = id in d.items
		var equipped = d.equipment[slot] == id
		var card = UI.box(g.ui, Rect2(x, y, 248, 226), "slip", "vellum", {selected = equipped})
		var seat = UI.box(card, Rect2(12, 12, 64, 64), "seat", "vellum", {locked = not owned})
		UI.icon(card, slots[slot].to_lower(), Vector2(44, 44), 22, [T.SEAL, T.VERDI, T.BRASS, T.INDIGO][slot])
		UI.label(card, Content.ITEMS[tier], Rect2(88, 14, 150, 30), T.T_LEAD, T.INK, "display")
		UI.label(card, slots[slot], Rect2(88, 42, 150, 26), T.T_BODY, T.INK_SOFT, "bold")
		UI.label(card, "+%d%% %s" % [(tier + 1) * 5, effects[slot]], Rect2(16, 86, 218, 26), T.T_SMALL, T.INK, "body")
		var price = 160 + tier * 140
		var label = "Equipped" if equipped else ("Equip" if owned else "Buy")
		var b = UI.button(card, label, Rect2(12, 124, 224, 86), func():
			if owned:
				d.equipment[slot] = id
				g.profile.save()
				flash_key = "item:%d" % id
				g.show_armory()
			else: g.purchase(g.profile.buy_item(id), "item:%d" % id)
		, "verdi" if equipped else ("plain" if owned else "ink"), {icon = "check" if equipped else "", price = price if not owned else -1, fsize = 20, snd = "equip" if owned else "none"})
		b.disabled = not owned and d.gold < price
		b.name = "item_%d" % id
		ack(card, "item:%d" % id)
	pager(3, "One item per slot")
