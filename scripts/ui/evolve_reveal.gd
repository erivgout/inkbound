extends RefCounted
## The Evolve reveal and the tier-look helpers the Units tab, the reveal and the Chronicle share. Art only: the rules and prices
## are the profile's. `show()` opens a modal over the Armory: the old look gathers ink, flashes, and the new look pops in (the morph is
## drawn by art.gd morph_figure). A tap skips to the end of the animation, a second tap (or Continue) closes it. With Reduced effects on
## there is no animation: the old and the new look stand side by side.
const UI = preload("res://scripts/ui/ui.gd")
const T = preload("res://scripts/ui/tok.gd")
const Content = preload("res://scripts/content.gd")
const Art = preload("res://scripts/art.gd")
## Approximate width of each class at scale 1 (local px, both factions, all tiers), so a portrait can be fitted to a box.
const SPAN = {"blade": 78.0, "spear": 163.0, "bow": 61.0, "shield": 89.0, "staff": 82.0, "dagger": 100.0, "medic": 77.0, "bomb": 75.0, "wings": 141.0, "robot": 80.0, "horse": 188.0, "dragon": 160.0, "siege": 137.0, "angel": 130.0, "golem": 93.0, "star": 76.0}

## Portrait scale: `base`, reduced if the class would be wider than `max_w` or taller than `max_h` (0 = no limit) at tier `rank`
## (mounts, dragons, machines and high-tier plumes are big).
static func fit(kind: String, base: float, max_w: float, max_h: float = 0.0, rank: int = 4) -> float:
	var s = minf(base, max_w / SPAN.get(kind, 70.0))
	if max_h > 0.0: s = minf(s, max_h / Art.tier_top(kind, rank))
	return s

## An idling portrait of a class at a tier (an Art node in `parent`); `pos` is the foot position.
static func portrait(parent: Node, pos: Vector2, kind: String, rank: int, base: float, max_w: float, team: int = 0, max_h: float = 0.0) -> Node2D:
	var a = Art.new()
	a.screen = "portraits"
	a.portraits = [{"pos": pos, "kind": kind, "scale": fit(kind, base, max_w, max_h, rank), "team": team, "rank": rank, "shadow": true}]
	parent.add_child(a)
	return a

static func show(g, role: int, from: int, to: int) -> Dictionary:
	## Opens the reveal for `role` going from tier `from` to tier `to` (0..4). Returns the modal dictionary (overlay, art, buttons).
	var spec_a = Content.unit(role, from)
	var spec_b = Content.unit(role, to)
	var m = g.make_modal("%s evolves" % spec_b.name, "%s to %s" % [Content.RANKS[from], Content.RANKS[to]], Vector2(620, 600), "star")
	var sheet = m.sheet
	var rect: Rect2 = m.rect
	var seat = UI.box(sheet, Rect2(rect.position.x, rect.position.y + 82, rect.size.x, 342), "seat", "vellum")
	seat.name = "evolve_seat"
	seat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var out = {"overlay": m.overlay, "morph": null, "art": null}
	var cx = rect.position.x + rect.size.x * 0.5
	var foot_y = seat.position.y + 322.0
	if UI.reduced():
		var a = portrait(sheet, Vector2(cx - 120, foot_y), spec_a.kind, from, 2.0, 200.0, 0, 250.0)
		var b2 = portrait(sheet, Vector2(cx + 120, foot_y), spec_b.kind, to, 2.2, 200.0, 0, 280.0)
		UI.icon(sheet, "chev_r", Vector2(cx, seat.position.y + 170), 16, T.BRASS_LO)
		UI.label(sheet, Content.RANKS[from], Rect2(cx - 220, seat.position.y + 8, 200, 24), T.T_BODY, T.INK_SOFT, "bold", HORIZONTAL_ALIGNMENT_CENTER)
		UI.label(sheet, Content.RANKS[to], Rect2(cx + 20, seat.position.y + 8, 200, 24), T.T_BODY, T.INK, "bold", HORIZONTAL_ALIGNMENT_CENTER)
		out.art = b2
	else:
		var a2 = Art.new()
		a2.screen = "portraits"
		var entry = {"pos": Vector2(cx, foot_y), "kind": spec_b.kind, "scale": fit(spec_b.kind, 2.6, 420.0, 285.0, to), "team": 0, "rank": to, "shadow": true, "morph": {"from": from, "to": to}}
		a2.portraits = [entry]
		sheet.add_child(a2)
		out.art = a2
		out.morph = entry.morph
		UI.label(sheet, "Tap to skip", Rect2(seat.position.x + 12, seat.position.y + seat.size.y - 30, 160, 22), T.T_SMALL, T.INK_SOFT, "italic").name = "evolve_skip_hint"
	# what the evolution gave
	var chips: Array = []
	var dhp = int(spec_b.hp) - int(spec_a.hp)
	var ddm = int(spec_b.damage) - int(spec_a.damage)
	if dhp != 0: chips.append(("+%d" if dhp > 0 else "%d") % dhp + " health")
	if ddm != 0: chips.append(("+%d" if ddm > 0 else "%d") % ddm + " attack")
	var cxx = 0.0
	var widths: Array = []
	for w in chips:
		widths.append(UI.chip_width(w, T.T_SMALL, false))
		cxx += widths[-1] + 8.0
	var x = cx - maxf(0.0, cxx - 8.0) * 0.5
	for i in chips.size():
		UI.chip(sheet, Vector2(x, rect.position.y + 438), chips[i], "", "vellum")
		x += widths[i] + 8.0
	var go = UI.button(sheet, "Continue", Rect2(cx - 120, rect.position.y + 480, 240, 64), func(): g.close_modal(), "seal", {fsize = 22, snd = "confirm"})
	go.name = "evolve_continue"
	out.button = go
	# tap anywhere: first tap finishes the animation, the next closes
	var ov: Control = m.overlay
	ov.name = "evolve_reveal"
	ov.gui_input.connect(func(ev):
		var tapped = (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed)
		if not tapped: return
		skip(g, out)
	)
	return out

static func skip(g, out: Dictionary):
	## First call jumps the animation to its settled end; the next call closes the reveal.
	var mo = out.get("morph")
	var art = out.get("art")
	if mo != null and is_instance_valid(art) and art.clock - float(mo.get("t0", art.clock)) < Art.MORPH_END - 0.05:
		mo["t0"] = art.clock - Art.MORPH_END
		var hint = g.ui.find_child("evolve_skip_hint", true, false)
		if hint != null: hint.hide()
		return
	g.close_modal()
