extends RefCounted
## The Chronicle screen: a folder tab per category, a grid of entries (locked ones are hatched silhouettes) and a detail slip with a large
## animated portrait on a seat, flavour, what it does, how to counter it, and readable stat chips. Built from the UI kit (scripts/ui/ui.gd);
## `g` is the main scene. Rules and text live in chronicle.gd; unlocking happens in main.gd's battle loop (Chronicle.scan).
const UI = preload("res://scripts/ui/ui.gd")
const T = preload("res://scripts/ui/tok.gd")
const Chronicle = preload("res://scripts/chronicle.gd")
const Content = preload("res://scripts/content.gd")
const Kit = preload("res://scripts/hero_kit.gd")
const Art = preload("res://scripts/art.gd")
const LOCKED_TINT = Color(0.20, 0.22, 0.21, 0.85)
## Wide figures are scaled down so they stay inside their tile and portrait box.
const WIDE = {"hog": 0.62, "wagon": 0.62, "siege": 0.72, "horse": 0.8, "nest": 0.75, "glacier": 0.85, "slag": 0.85, "rift": 0.9}
## Hazard vignette: [scale, ground y inside the portrait box, measured from the top of the box].
const HAZARD_FIT = {"briar": [0.95, 255.0], "vent": [2.1, 260.0], "blizzard": [1.15, 270.0], "tide": [1.15, 260.0], "raid": [1.0, 270.0], "marked": [1.7, 300.0], "redzone": [1.4, 270.0]}
const PAGE = Rect2(150, 126, 1094, 578)
const GRID = Rect2(176, 146, 424, 464)
const DETAIL = Rect2(616, 146, 602, 540)
const SEAT = Rect2(630, 160, 240, 440)
const TAB_ICONS = {"UNITS": "swords", "HEROES": "crown", "FOES": "skull", "STRUCTURES": "tower", "HAZARDS": "warning", "BOSSES": "burst"}
const CAT_WORD = {"UNITS": "Units", "HEROES": "Heroes", "FOES": "Foes", "STRUCTURES": "Structures", "HAZARDS": "Hazards", "BOSSES": "Bosses"}
var g
var cat = "UNITS"
var selected = ""
var back_stage = 0          # > 0: the back button returns to this campaign stage's briefing
var _portrait                # the large Art node of the detail panel
var _boss_cycle: Array = []  # [state id, phase, seconds] for the selected boss
var _clock = 0.0
var view_tier = -1           # Units: the tier the detail portrait shows (-1 = the highest tier reached)

func open(game, cat_in: String = "", id: String = "", from_stage: int = 0):
	g = game
	back_stage = from_stage
	view_tier = -1
	Chronicle.sync_owned(g.profile)
	if id != "" and Chronicle.known(id):
		selected = id
		cat = Chronicle.category_of(id)
	elif cat_in != "" and cat_in in Chronicle.CATS:
		cat = cat_in
		selected = ""
	if selected == "" or Chronicle.category_of(selected) != cat:
		selected = Chronicle.ids(cat)[0]
	build()

func short_name(id: String) -> String:
	var n = Chronicle.info(id).name
	return n.trim_prefix("The ")

func unlocked(id: String) -> bool:
	return g.profile.chronicle_seen(id)

## Foot position and scale that put a figure of this entry about `target` pixels tall.
func fit(info: Dictionary, target: float) -> float:
	var a = info.art
	var bk = a.get("boss_kind", "")
	if bk != "":
		return target / 120.0  # a boss figure is about 120 px tall per unit of scale (Art.BOSS_HEIGHT is only an HP-bar offset)
	if a.get("hero", false): return target / 74.0
	if a.get("kind", "") in Art.UNIT_TIER_TOP and not a.get("structure", false):
		return target / Art.tier_top(a.kind, 4)  # the tallest tier sets the scale, so a class does not change size as its tiers are paged
	return target / Art.UNIT_HEIGHT.get(a.get("kind", ""), 92.0)

func portrait_spec(id: String, pos: Vector2, target: float, locked: bool) -> Dictionary:
	var info = Chronicle.info(id)
	var spec = info.art.duplicate()
	if spec.has("hazard"):
		spec["pos"] = pos
		spec["scale"] = target / 150.0
		return spec
	spec["pos"] = pos
	spec["scale"] = fit(info, target) * WIDE.get(spec.get("kind", ""), 1.0)
	if id.begins_with("unit:"):
		spec["rank"] = reached_tier(id)
	spec["shadow"] = true
	if spec.get("structure", false):
		spec["scale"] *= 0.85
	if not spec.has("pose"):
		spec["pose"] = {"mv": 0.0}
	return spec

## Highest tier of a class the player has evolved it to (0 when not recruited): the codex shows the looks they have earned.
func reached_tier(id: String) -> int:
	return clampi(int(g.profile.data.ranks[int(id.get_slice(":", 1))]), 0, 4)

func add_portrait(spec: Dictionary, locked: bool, parent: Control = null) -> Node2D:
	var a = Art.new()
	a.screen = "portraits"
	a.portraits = [spec]
	if locked: a.modulate = LOCKED_TINT
	(parent if parent != null else g.ui).add_child(a)
	return a

## Units: a tier picker on the seat (previous / next look and the tier's name) limited to the tiers this player has reached.
## Returns the tier to draw.
func tier_picker(id: String) -> int:
	var reached = reached_tier(id)
	var tier = clampi(view_tier if view_tier >= 0 else reached, 0, reached)
	var cx = SEAT.position.x + SEAT.size.x * 0.5
	var y = SEAT.position.y + 36.0
	var l = UI.round_button(g.ui, "chev_l", Vector2(SEAT.position.x + 38, y), 56, func(): view_tier = tier - 1; build(), "plain", {snd = "page"})
	l.disabled = tier <= 0
	l.name = "tier_prev"
	var r = UI.round_button(g.ui, "chev_r", Vector2(SEAT.end.x - 38, y), 56, func(): view_tier = tier + 1; build(), "plain", {snd = "page"})
	r.disabled = tier >= reached
	r.name = "tier_next"
	var nm = UI.label(g.ui, Content.RANKS[tier], Rect2(cx - 62, y - 14, 124, 28), T.T_LEAD, T.INK, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	nm.name = "tier_name"
	UI.stars(g.ui, Vector2(cx - 60.5, y + 28), tier + 1, 5, 22.0)
	return tier

## "CINDER HOST  /  AIR, ARMOURED" -> ["Cinder host", "Air", "Armoured"]
func sentence(s: String) -> String:
	var w = s.to_lower()
	return w.substr(0, 1).to_upper() + w.substr(1)

func tag_words(s: String) -> Array:
	var out: Array = []
	for part in s.replace(",", "/").split("/"):
		var w = part.strip_edges()
		if w == "": continue
		# a part that is already mixed case is a name (a region): keep it; shouted parts become sentence case
		if w == w.to_upper(): w = w.to_lower()
		out.append(w.substr(0, 1).to_upper() + w.substr(1))
	return out

## "88 HP   10 ATK   64 RANGE   42 INK" -> ["88 health", "10 attack", "64 range", "42 ink"]
func stat_words(s: String) -> Array:
	var out: Array = []
	for part in s.split("   "):
		var w = part.strip_edges()
		if w == "": continue
		w = w.to_lower().replace(" hp", " health").replace(" atk", " attack")
		out.append(w.substr(0, 1).to_upper() + w.substr(1))
	return out

func place_chips(words: Array, origin: Vector2, width: float, icon_name: String = "", tone: String = "sunk") -> float:
	## Flowing hang-tag chips; returns the y just below the last row.
	var x = 0.0
	var y = 0.0
	for w in words:
		var cw = UI.chip_width(w, T.T_SMALL, icon_name != "")
		if x > 0.0 and x + cw > width:
			x = 0.0
			y += 38.0
		UI.chip(g.ui, origin + Vector2(x, y), w, icon_name, tone)
		x += cw + 8.0
	return origin.y + y + 34.0

func build():
	g.clear_screen("chronicle")
	UI.game = g
	UI.frame(g, "Chronicle", "chronicle", "Everything you meet is written down here.")
	_portrait = null
	_boss_cycle = []
	var prog = Chronicle.progress(g.profile)
	var gg = UI.gauge(g.ui, Rect2(400, 20, 300, 34), T.VERDI, "book", {ticks = 10, show_trail = false})
	gg.set_value(float(prog[0]) / maxf(1.0, float(prog[1])), "%d of %d recorded" % [prog[0], prog[1]])
	gg.name = "progress"
	if back_stage > 0:
		var bb = UI.button(g.ui, "Back to briefing", Rect2(722, 18, 190, 56), func(): g.show_campaign(); g.show_briefing(back_stage), "kraft", {glyph = "back", fsize = T.T_BODY, snd = "back"})
		bb.glyph = "back"
		bb.name = "back_to_briefing"
	UI.box(g.ui, PAGE, "page")
	for i in Chronicle.CATS.size():
		var c = Chronicle.CATS[i]
		var cp = Chronicle.category_progress(g.profile, c)
		var b = UI.button(g.ui, "%s %d/%d" % [CAT_WORD[c], cp[0], cp[1]], Rect2(158 + i * 178, 78, 172, 56), func(): cat = c; selected = ""; open(g, c), "folder", {glyph = TAB_ICONS[c], selected = c == cat, fsize = T.T_SMALL + 1, snd = "tab"})
		b.name = "folder_" + c.to_lower()
	build_grid()
	build_detail()

func build_grid():
	var list = Chronicle.ids(cat)
	for i in list.size():
		var id = list[i]
		var r = Rect2(GRID.position.x + (i % 4) * 106, GRID.position.y + (i / 4) * 116, 100, 108)
		var open_it = unlocked(id)
		var is_new = open_it and id not in g.profile.data.chronicle.viewed
		var b = UI.button(g.ui, "", r, func(): selected = id; view_tier = -1; build(), "plain", {selected = id == selected, snd = "tap"})
		b.name = "entry_" + id
		if not open_it:
			UI.box(g.ui, Rect2(r.position + Vector2(7, 7), Vector2(r.size.x - 19, 68)), "seat", "vellum", {locked = true}).mouse_filter = Control.MOUSE_FILTER_IGNORE
		var spec = portrait_spec(id, Vector2(r.position.x + 47, r.position.y + 66), 54.0, not open_it)
		if spec.has("hazard"): spec.pos = Vector2(r.position.x + 47, r.position.y + 74)
		add_portrait(spec, not open_it)
		if is_new:
			UI.tag(g.ui, Rect2(r.position.x + r.size.x - 70, r.position.y - 4, 70, 24), "New", "", "seal", T.T_MICRO).name = "new_" + id
		var nm = short_name(id) if open_it else "Unrecorded"
		var fnt = T.font("bold")
		var sz = T.fit_size(fnt, nm, T.T_SMALL, r.size.x - 14.0, 13)
		var l = UI.label(g.ui, nm, Rect2(r.position.x + 3, r.position.y + 80, r.size.x - 11, 22), sz, T.INK, "bold", HORIZONTAL_ALIGNMENT_CENTER)
		l.clip_text = true

func para_height(p: Label) -> float:
	return maxf(1.0, float(p.get_line_count())) * p.get_line_height() + 4.0

func build_detail():
	UI.box(g.ui, DETAIL, "slip", "sunk", {lift = 0.0})
	var id = selected
	var info = Chronicle.info(id)
	var open_it = unlocked(id)
	if open_it: g.profile.chronicle_view(id)
	UI.box(g.ui, SEAT, "seat", "vellum", {locked = not open_it})
	var foot = Vector2(SEAT.position.x + SEAT.size.x * 0.5, SEAT.position.y + 340.0)
	var spec = portrait_spec(id, foot, 270.0 if info.art.get("boss", false) or info.cat == "BOSSES" else 250.0, not open_it)
	if spec.has("hazard"):
		var hf = HAZARD_FIT[spec.hazard]
		spec.pos = Vector2(foot.x, SEAT.position.y + hf[1])
		spec.scale = hf[0]
	spec["demo_phase"] = 0.0
	if id.begins_with("unit:") and open_it:
		spec["rank"] = tier_picker(id)
	if WIDE.has(spec.get("kind", "")): spec["scale"] *= 0.8
	if spec.has("hazard"):
		# a hazard vignette draws a ground line wider than the seat: clip it to the seat
		var clip = Control.new()
		clip.position = SEAT.position
		clip.size = SEAT.size
		clip.clip_contents = true
		clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		g.ui.add_child(clip)
		spec.pos -= SEAT.position
		_portrait = add_portrait(spec, not open_it, clip)
	else:
		_portrait = add_portrait(spec, not open_it)
	_clock = 0.0
	_boss_cycle = boss_cycle(id) if open_it else []
	var x = 886.0
	var w = 318.0
	var y = 158.0
	if not open_it:
		UI.label(g.ui, "?", Rect2(SEAT.position.x, SEAT.position.y + 70, SEAT.size.x, 140), 120, Color(T.INK_SOFT, 0.5), "bold", HORIZONTAL_ALIGNMENT_CENTER)
		var cname = {"UNITS": "Unit", "HEROES": "Hero", "FOES": "Foe", "STRUCTURES": "Structure", "HAZARDS": "Hazard", "BOSSES": "Boss"}[info.cat]
		UI.stamp(g.ui, "Not recorded", Vector2(SEAT.position.x + 120, SEAT.position.y + 396), Vector2(200, 40), T.SEAL_LO, -4.0, "lock", T.T_BODY).backed = true
		UI.label(g.ui, "Unrecorded %s" % cname.to_lower(), Rect2(x, y, w, 44), T.T_TITLE - 2, T.INK, "display")
		var p1 = UI.para(g.ui, Chronicle.hint(id), Rect2(x, y + 54, w, 90), T.T_LEAD - 2, T.INK, "bold")
		UI.para(g.ui, "Meet it in battle and it will be written down: what it is, what it does and how to deal with it.", Rect2(x, y + 54 + para_height(p1) + 12, w, 110), T.T_PLAY, T.INK, "body")
		return
	var nm = UI.label(g.ui, info.name, Rect2(x, y, w, 46), T.T_TITLE - 2, T.INK, "display")
	nm.clip_text = true
	nm.name = "entry_name"
	place_chips(tag_words(info.tag), Vector2(SEAT.position.x, SEAT.end.y + 10.0), SEAT.size.x)
	y += 48.0
	var fl = UI.para(g.ui, info.flavour, Rect2(x, y, w, 96), T.T_PLAY + 1, T.INK_SOFT, "italic")
	y += para_height(fl) + 8.0
	UI.label(g.ui, "What it does", Rect2(x, y, w, 24), T.T_BODY, T.SEAL, "bold")
	var dp = UI.para(g.ui, info.does, Rect2(x, y + 24, w, 120), T.T_PLAY, T.INK, "body")
	y += 24.0 + para_height(dp) + 8.0
	if id.begins_with("hero:"): y = hero_kit_section(int(id.substr(5)), x, y, w)
	UI.label(g.ui, sentence(info.counter_title), Rect2(x, y, w, 24), T.T_BODY, T.SEAL, "bold")
	var cp = UI.para(g.ui, info.counter, Rect2(x, y + 24, w, 130), T.T_PLAY, T.INK, "body")
	y += 24.0 + para_height(cp) + 8.0
	var words = stat_words(info.stats)
	if not words.is_empty():
		place_chips(words, Vector2(x, maxf(y, 638.0 - (38.0 if words.size() > 2 else 0.0))), w, "", "vellum")

# ---- a hero's kit: what their level has taught them (hero_kit.gd) -------------------------------------------------------
func hero_kit_section(hero_i: int, x: float, y: float, w: float) -> float:
	var lvl = int(g.profile.data.hero_levels[hero_i])
	UI.label(g.ui, "Abilities, level %d" % lvl, Rect2(x, y, w, 24), T.T_BODY, T.SEAL, "bold").name = "kit_title"
	y += 26.0
	var rows: Array = [[String(Content.HEROES[hero_i][6]), 1, "base"]]
	for e in Kit.track(hero_i): rows.append([e.name, int(e.level), e.id])
	for r in rows:
		var learned = lvl >= int(r[1])
		UI.icon(g.ui, "check" if learned else "lock", Vector2(x + 9, y + 11), 8, T.VERDI if learned else T.INK_SOFT)
		var l = UI.label(g.ui, r[0], Rect2(x + 26, y, w - 110, 22), T.T_SMALL, T.INK if learned else T.INK_SOFT, "bold")
		l.clip_text = true
		var lv = UI.label(g.ui, "Level %d" % r[1] if r[2] != "base" else "Base", Rect2(x + w - 80, y, 80, 22), T.T_SMALL, T.VERDI_LO if learned else T.INK_SOFT, "body", HORIZONTAL_ALIGNMENT_RIGHT)
		lv.clip_text = true
		y += 22.0
	return y + 6.0

# ---- boss portraits act out their own state cycle ------------------------------------------------------------------------
func boss_cycle(id: String) -> Array:
	## [[state id, phase, seconds], ...] from the boss's data: shield -> telegraph -> exposed, as in the real fight.
	var key = id.trim_prefix("boss:")
	var out: Array = []
	if key == "gatekeeper":
		return [["", "shield", 3.0], ["", "windup", 2.0], ["", "exposed", 3.0]]
	if not Chronicle.Campaign.BOSSES.has(key): return out
	var def = Chronicle.Campaign.BOSSES[key]
	var states = def.states
	for sid in def.phases[0].cycle:
		var st = states[sid]
		var phase = {"shield": "shield", "warn": "windup", "open": "exposed", "dive": "dive", "crystal": "crystal"}.get(st.get("icon", "shield"), "shield")
		out.append([sid, phase, clampf(float(st.t), 2.0, 3.2)])
	return out

func tick(delta: float):
	## Called every frame by main.gd while the Chronicle is open: advances the selected boss through its states.
	if _portrait == null or _boss_cycle.is_empty(): return
	_clock += delta
	var total = 0.0
	for s in _boss_cycle: total += s[2]
	var t = fposmod(_clock, total)
	for s in _boss_cycle:
		if t < s[2]:
			var f = t / s[2]
			var pose = {"phase": s[1], "phase_f": f, "since_slam": (t if s[1] == "exposed" else 9.0), "bs": s[0], "bp": 0, "mv": 0.0, "slam_dx": 70.0, "tm": _clock}
			_portrait.portraits[0]["pose"] = pose
			return
		t -= s[2]
