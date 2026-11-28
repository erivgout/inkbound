extends Node2D
## Resolution-independent original artwork. No downloaded game assets. Paper-and-ink cut-out puppets.
##
## ======================= ART API (read this first) =======================================
## Files:  art.gd (this) = screens, scenery, keeps, battle render loop, HUD bars, portraits
##         art_rig.gd -> art_units.gd -> art_units2.gd -> art_heroes.gd -> art_bosses.gd -> art_hero_foes.gd -> art_campaign.gd
##                       (one inheritance chain; art_campaign.gd is the leaf class art.gd instantiates as `rig`) = every figure
##         art_hazards.gd = campaign mechanics layer (briars, vents, blizzards, tides, auras, boss telegraphs) + campaign map scenery
##         art_fx.gd = projectiles, impacts, spell/hero effects, status overlays
##
## ADD A UNIT KIND   Content.ROLES gets the new kind string; write `func kind_<kind>()` in art_units.gd or
##                   art_units2.gd. It draws in local space (feet at 0,0; +x forward; ~90 tall) using the pose
##                   fields: sw (-1 wound back .. +1 extended), charge, swing, rec, mv, ph (walk phase), hitf,
##                   tm (clock), plus skeleton()/legs()/torso()/face()/arm()/sword()/ribbon()/cape() helpers and the
##                   palette (main/trim/light/skin/accent/glow, ink). Branch on is_enemy() for the enemy faction look.
##                   Set a_head/a_sh/a_back so rank dressing lands right and call dress_back()/dress_front().
##                   Add its height to UNIT_HEIGHT below (HP bar placement) - optional, default 92.
## ADD A HERO        `func hero_<id>()` in art_heroes.gd (id = index in Content.HEROES). Units with hero_id use it.
## ADD A CAMPAIGN BOSS / FOE  data first (scripts/campaign_data.gd BOSSES / FOES), then `boss_<boss_kind>()` / `kind_<kind>()` in
##                   art_campaign.gd; add BOSS_SCALE / BOSS_HEIGHT / UNIT_HEIGHT entries here. Bosses get the state icon,
##                   ground telegraph (marked zones) and pose fields (phase, phase_f, since_slam, bs, bp) automatically.
## ADD A BOSS (hand-coded)  spawn the unit with `boss: true, boss_kind: "<name>"` and write `func boss_<name>()` in
##                   art_bosses.gd. Boss pose fields: phase, phase_f (0..1), since_slam, slam_dx. Add to BOSS_SCALE.
##                   Boss units that set `phase` to "windup" and `slam_x` get the ground telegraph automatically.
## ADD A PROJECTILE  battle.projectile(from, to, team, kind, extra) already carries `kind`; add `proj_<kind>(s, t, a, b)`
##                   (+ optional `impact_<kind>(p, f, s)`) to art_fx.gd and a flight time to battle.gd FLY_TIME.
## ADD AN EFFECT     battle.fx(x, y, kind, color, extra) -> add `fx_<kind>(e, t, p)` in art_fx.gd (+ life in
##                   battle.gd FX_LIFE). Spells use their Content.SKILLS kind; hero abilities use "hero<id>".
## ADD A REGION      add a STYLE entry (REGION_STYLE) and, optionally, `func props_<i>(off, ground)` below.
##                   Style index comes from campaign_data.gd REGIONS[i].style; also add `map_<style>()` in art_hazards.gd.
## HERO MODE        art_hero.gd draws the arena, red telegraph zones, boss hazards, bolts, pickups, popups, `hs_*` effects
##                   and per-unit marks from battle.hero_game (scripts/hero_battle.gd). Foes and the Blotted King live in
##                   art_hero_foes.gd (the LEAF of the figure chain - art.gd instantiates it as `rig`; add new kind_* there
##                   or in the earlier files, both work). Hero-mode units also carry render fields: face, alt (lift), roll,
##                   guard, tele (wind-up 0..1, drives the anticipation pose), vs (scale), elite, bphase/bphase_f (boss).
## STATE USED        render-only unit fields written by battle.gd: born, atk_t, atk_x, hit_t, died_t, mv, moving,
##                   kick/kick_t, slam_t; battle.corpses (recently dead units), shot.fly, effect payloads.
##                   art.gd never writes simulation state. low_fx strips decorative effects only; aim footprints,
##                   the boss slam warning and the boss state icon always render.
## DEMO / INSPECTION portraits entries may carry `pose` (dict of rig fields), `team`, `rank`, `hero_id`,
##                   `boss_kind`, `dir` to freeze an exact frame - see tests/art_sheets.gd.
## ===============================================================================================
const Rig = preload("res://scripts/art_campaign.gd")  # leaf of the figure chain: art_campaign -> art_hero_foes -> art_bosses -> ...
const Hazards = preload("res://scripts/art_hazards.gd")  # campaign mechanics layer + campaign map scenery
const Content = preload("res://scripts/content.gd")
const HeroArt = preload("res://scripts/art_hero.gd")  # Hero Ink Trial arena, telegraphs, bolts, hs_* effects
const Fx = preload("res://scripts/art_fx.gd")
const Canvas = preload("res://scripts/art_canvas.gd")
const ChronicleArt = preload("res://scripts/art_chronicle.gd")  # Chronicle hazard vignettes (portraits entries with "hazard")
const INK = Color("292f2d")
const PAPER = Color("f1ebdc")
const RUST = Color("d76540")
const SAGE = Color("548879")
const GOLD = Color("dba73f")
const UNIT_HEIGHT = {"saboteur": 70.0, "hog": 58.0, "thorn": 96.0, "nest": 92.0, "ember": 60.0, "slag": 112.0, "rime": 108.0, "glacier": 112.0, "crystal": 92.0, "pylon": 130.0, "hknight": 104.0, "warbanner": 125.0, "inkling": 40.0, "siphon": 135.0, "rift": 112.0, "wagon": 82.0, "scrib": 66.0, "brute": 112.0, "quill": 100.0, "fuse": 66.0, "warden": 92.0, "wings": 100.0, "dragon": 96.0, "angel": 100.0, "horse": 94.0, "golem": 112.0, "star": 98.0, "siege": 72.0, "robot": 86.0, "staff": 98.0, "bow": 90.0, "bomb": 84.0, "shield": 88.0}
## Measured height of the tallest drawn feature above the feet (unscaled px) per class and tier 1..5, over idle / walk / anticipate / strike and both factions
## (regenerate with tests/art_sheets.gd -- heights). HP bars, rank marks and portrait framing clear the real figure with it.
const UNIT_TIER_TOP = {"blade": [82, 86, 90, 98, 105], "spear": [87, 89, 91, 103, 103], "bow": [85, 91, 95, 101, 98], "shield": [78, 81, 93, 100, 110], "staff": [103, 108, 111, 115, 130], "dagger": [70, 73, 77, 81, 85], "medic": [78, 80, 81, 100, 108], "bomb": [89, 90, 91, 98, 98], "wings": [103, 120, 124, 130, 152], "robot": [93, 96, 102, 100, 103], "horse": [92, 93, 102, 106, 109], "dragon": [113, 117, 123, 131, 137], "siege": [113, 121, 146, 149, 163], "angel": [112, 115, 121, 138, 151], "golem": [115, 115, 117, 117, 118], "star": [95, 105, 108, 112, 118]}

## Height of a unit class at a tier for bar placement and framing (falls back to UNIT_HEIGHT for kinds without a tier table).
static func tier_top(kind: String, rank: int) -> float:
	if UNIT_TIER_TOP.has(kind):
		return float(UNIT_TIER_TOP[kind][clampi(rank, 0, 4)]) + 2.0
	return UNIT_HEIGHT.get(kind, 92.0)
const SHADOW_W = {"hog": 32.0, "slag": 26.0, "nest": 38.0, "glacier": 24.0, "wagon": 40.0, "pylon": 28.0, "siphon": 32.0, "rift": 28.0, "crystal": 32.0, "horse": 34.0, "golem": 28.0, "siege": 36.0, "dragon": 26.0, "shield": 22.0}
const BOSS_SCALE = {"gatekeeper": 1.65, "blotking": 1.7, "generic": 1.9, "thornmatron": 1.7, "pyremarshal": 1.7, "rimesovereign": 1.65, "hollowregent": 1.65, "inkmaw": 1.5, "cinderwarlord": 1.7}
const BOSS_HEIGHT = {"gatekeeper": 140.0, "blotking": 128.0, "generic": 118.0, "thornmatron": 138.0, "pyremarshal": 132.0, "rimesovereign": 146.0, "hollowregent": 142.0, "inkmaw": 112.0, "cinderwarlord": 152.0}
## sky tint, far mountains, near hills, ground, line ink, prop colour
const REGION_STYLE = [
	{"sky": Color("f1ebdc"), "far": Color("e4ddc9"), "near": Color("d3d0b9"), "ground": Color("ded7bf"), "prop": Color("8d927c"), "sun": Color("e5c693")},
	{"sky": Color("efe6d0"), "far": Color("ddd6bd"), "near": Color("c3c5a1"), "ground": Color("d6d3b3"), "prop": Color("6f7f5e"), "sun": Color("e8bf80")},
	{"sky": Color("ece0d0"), "far": Color("d9ccc0"), "near": Color("b9aa9d"), "ground": Color("cfc3b4"), "prop": Color("6a5f58"), "sun": Color("e49b6e")},
	{"sky": Color("e6ecee"), "far": Color("d3dde2"), "near": Color("b9c9d1"), "ground": Color("dfe7ea"), "prop": Color("7c93a0"), "sun": Color("f0e8c8")},
	{"sky": Color("e3dce6"), "far": Color("cbc1d2"), "near": Color("a99bb4"), "ground": Color("c8bfcf"), "prop": Color("5e5069"), "sun": Color("c78a8a")},
	{"sky": Color("dfe5ee"), "far": Color("c2cbdc"), "near": Color("98a8c6"), "ground": Color("c4cddc"), "prop": Color("4a5a92"), "sun": Color("cfd9f2")},
	{"sky": Color("ebd6cf"), "far": Color("c9aaae"), "near": Color("9c7a86"), "ground": Color("bda4a9"), "prop": Color("4a2f3a"), "sun": Color("e0866a")},
]
const MAP_X0 = 152.0      # campaign map: left edge of the first region column (content starts right of the side rail)
const MAP_COL = 156.0     # campaign map: width of one region column (7 regions fit the 1092 px between the rail and the right margin)
const MAP_NODE = Vector2(66, 56)
const MAP_TOP = 96.0      # top of the region columns (they run to y 596)
var map_unlocked = 1

static func map_node_pos(region: int, n: int) -> Vector2:
	return Vector2(MAP_X0 + region * MAP_COL + 4.0 + (n % 2) * 82.0, MAP_TOP + 50.0 + n * 76.0)
var screen = "home"
var battle
var camera_x = 0.0
var clock = 0.0
var low_fx = false
var aim_x = 700.0
var portraits: Array = []
var rt = 0.0              # render time: tracks battle.time but advances smoothly between 30 Hz steps
var manual_time = false   # inspection sheets set rt themselves
var time_scale = 1.0      # battle speed (main.gd sets 1-3): the render clocks run at the simulation's pace so animation never desyncs
var _last_bt = -1.0
var _stall = 0.0
var cv                    # cheap draw proxy (see art_canvas.gd); all drawing in art/rig/fx goes through it
var rig
var fx
var hx                    # ArtHero: Hero mode arena / telegraphs / effects (art_hero.gd)
var hz                    # ArtHazards: campaign mechanics layer + map scenery (art_hazards.gd)
var chr                   # ArtChronicle: hazard vignettes for the Chronicle (art_chronicle.gd)
var cam = 0.0             # camera_x plus screen shake for the current frame
var _prev_keep = -1.0
var _prev_enemy = -1.0
var _keep_flash = -9.0
var _enemy_flash = -9.0

func _init():
	cv = Canvas.new()
	cv.item = self
	rig = Rig.new()
	rig.c = cv
	fx = Fx.new()
	fx.c = cv
	hx = HeroArt.new()
	hx.c = cv
	hz = Hazards.new()
	hz.c = cv
	chr = ChronicleArt.new()
	chr.c = cv

func _process(delta):
	clock += delta * time_scale
	if not manual_time:
		sync_time(delta)
	queue_redraw()

func sync_time(delta: float):
	rt += delta * time_scale
	if battle == null:
		return
	if battle.time != _last_bt:
		_last_bt = battle.time
		_stall = 0.0
	else:
		_stall += delta
	if _stall < 0.25 and not battle.ended:
		rt = clampf(rt, battle.time, battle.time + 0.034)
	elif rt < battle.time:
		rt = battle.time

func line(a: Vector2, b: Vector2, color: Color = INK, width: float = 3.0):
	cv.draw_line(a, b, color, width, true)

func polygon(points: Array, color: Color):
	cv.draw_colored_polygon(PackedVector2Array(points), color)

func region_index() -> int:
	if battle == null:
		return 0
	var idx = battle.stage_index if battle.mode == "Campaign" else battle.gi
	return clampi(int(Content.region_info(Content.region_of(idx)).style), 0, REGION_STYLE.size() - 1)

func al(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, a)

# =============================================================================================
# main draw
# =============================================================================================
var _lod = 0
var last_draw_usec = 0   # GDScript time spent issuing draw calls last frame (diagnostic)

func _draw():
	var t0 = Time.get_ticks_usec()
	draw_scene()
	last_draw_usec = Time.get_ticks_usec() - t0

func draw_scene():
	cv.fast = false
	if screen == "portraits":
		draw_portraits()
		return
	if screen == "home" or screen == "battle":
		cv.draw_rect(Rect2(0, 0, 1280, 720), PAPER)
		# Quiet graph-paper texture behind the scenes.
		for x in range(0, 1280, 32):
			line(Vector2(x, 0), Vector2(x, 720), Color(0.35, 0.31, 0.22, 0.035), 1)
		for y in range(0, 720, 32):
			line(Vector2(0, y), Vector2(1280, y), Color(0.35, 0.31, 0.22, 0.035), 1)
	else:
		draw_desk()
	if screen == "home":
		draw_home()
	elif screen == "battle" and battle != null:
		draw_battle()
	elif screen == "campaign":
		draw_campaign()
	draw_portraits()

func draw_desk():
	## Every menu screen sits on the bookcloth desk: deep blue-black cloth, a faint weave of bands, a stitched seam and a soft vignette.
	var cloth = Color("1b2531")
	cv.draw_rect(Rect2(0, 0, 1280, 720), cloth)
	for y in range(0, 720, 6):
		cv.draw_rect(Rect2(0, y, 1280, 1), Color(1, 1, 1, 0.022))
	for x in range(0, 1280, 6):
		cv.draw_rect(Rect2(x, 0, 1, 720), Color(0, 0, 0, 0.07))
	for i in 8:
		var a = 0.10 - i * 0.012
		cv.draw_rect(Rect2(0, i * 14, 1280, 14), Color(0, 0, 0, maxf(a, 0.0)))
		cv.draw_rect(Rect2(0, 720 - (i + 1) * 14, 1280, 14), Color(0, 0, 0, maxf(a, 0.0)))
	cv.item.draw_dashed_line(Vector2(140, 0), Vector2(140, 720), Color(0.76, 0.79, 0.82, 0.10), 2.0, 8.0)

func draw_portraits():
	for p in portraits:
		if p.has("hazard"):
			chr.c = cv
			chr.clock = clock + float(p.get("t", 0.0))
			chr.sketch(p.hazard, p.pos, float(p.get("scale", 1.0)))
		elif p.has("morph"):
			morph_figure(p)
		else:
			demo_figure(p)

func draw_campaign():
	## One scenic column per region (art_hazards.gd map_<region>) with the stage path drawn over it.
	hz.c = cv
	hz.clock = clock
	hz.map_top = MAP_TOP
	for i in Content.region_count():
		var info = Content.region_info(i)
		var st = REGION_STYLE[clampi(int(info.style), 0, REGION_STYLE.size() - 1)]
		var first = Content.region_first(i)
		hz.map_region(int(info.style), MAP_X0 + i * MAP_COL + 2.0, st, first <= map_unlocked, first > map_unlocked)
		var size = Content.region_size(i)
		for n in size - 1:
			var p = map_node_pos(i, n) + MAP_NODE * 0.5
			var q = map_node_pos(i, n + 1) + MAP_NODE * 0.5
			for d in 7:
				var a = p.lerp(q, float(d) / 7)
				var b = p.lerp(q, (float(d) + 0.5) / 7)
				line(a, b, Color("8e8068"), 3)

# =============================================================================================
# home screen
# =============================================================================================
func draw_home():
	var st = REGION_STYLE[0]
	landscape(0, true, st)
	cv.draw_circle(Vector2(940, 235), 112, Color("e8b879"))
	cv.draw_circle(Vector2(940, 235), 96, Color("efc58c"))
	for n in 3:
		cloud(Vector2(765 + n * 170 + sin(clock * 0.12 + n) * 14, 175 + n * 32), 0.75)
	# a dragon and a kite rider drifting over the field. They stay right of the "Next battle" card (x > 700): the dragon sweeps back and forth
	# and turns at the ends, the kite wraps around a range that starts clear of the card.
	var du = clock * TAU / 46.0
	var dx = 890.0 + sin(du) * 190.0
	demo_figure({"pos": Vector2(dx, 215 + sin(clock * 0.7) * 10), "kind": "dragon", "scale": 0.9, "team": 0, "rank": 2, "dir": 1.0 if cos(du) >= 0.0 else -1.0, "pose": {"flying": true}})
	demo_figure({"pos": Vector2(1170 - fposmod(clock * 20.0, 440.0), 330 + sin(clock * 0.9) * 8), "kind": "wings", "scale": 0.8, "team": 0})
	mountains(0, 480, st)
	castle(Vector2(1055, 520), false, 0.9, 1.0, 99.0)
	flag(Vector2(770, 450), 1.0, SAGE)
	demo_figure({"pos": Vector2(805, 538), "kind": "blade", "scale": 2.5, "hero": true, "hero_id": 0, "demo_phase": 0.0})
	demo_figure({"pos": Vector2(930, 560), "kind": "bow", "scale": 1.7, "demo_phase": 1.3, "rank": 1})
	demo_figure({"pos": Vector2(705, 560), "kind": "spear", "scale": 1.65, "demo_phase": 2.1})
	demo_figure({"pos": Vector2(1000, 585), "kind": "staff", "scale": 1.3, "demo_phase": 0.7, "rank": 2})
	demo_figure({"pos": Vector2(660, 590), "kind": "medic", "scale": 1.3, "demo_phase": 1.7})
	for n in 11:
		grass(Vector2(656 + n * 54, 578 + sin(n * 2.0) * 9), st)

# =============================================================================================
# battle
# =============================================================================================
func _lane_backdrop(st: Dictionary):
	## Campaign / Quick / Hell / Special: scrolling landscape, both keeps, aim footprints (unchanged behaviour).
	landscape(cam, false, st)
	# keeps
	track_keep_damage()
	castle(Vector2(120 - cam, 492), true, 0.87, battle.castle_hp / battle.castle_max, clock - _keep_flash)
	var eh = 1.0
	if not is_inf(battle.enemy_max):
		eh = battle.enemy_hp / battle.enemy_max
	castle(Vector2(2220 - cam, 492), false, 0.87, eh, clock - _enemy_flash)
	if battle.mode != "Hero":
		var aim = Vector2(aim_x - cam, 466)
		# Gameplay footprints remain visible with reduced effects enabled.
		line(aim + Vector2(-90, 18), aim + Vector2(90, 18), RUST, 3)
		for edge in [-90, 90]: line(aim + Vector2(edge, 11), aim + Vector2(edge, 24), RUST, 3)
		if 0 in battle.profile.data.skills:
			for segment in range(-250, 250, 25):
				line(aim + Vector2(segment, 28), aim + Vector2(segment + 13, 28), SAGE, 2)
		cv.draw_arc(aim, 20, 0, TAU, 24, Color("d76540"), 1.5, true)
		line(aim + Vector2(-28, 0), aim + Vector2(28, 0), Color("d76540"), 1.5)
		line(aim + Vector2(0, -28), aim + Vector2(0, 15), Color("d76540"), 1.5)

## Crowd level of detail. The load is the number of figures the player can tell apart on screen: only units whose
## centre is inside the viewport count, and a pile of units standing on one spot (a wave that has just spawned, a fast-
## forwarded capture) counts at most LOD_PILE per LOD_CELL pixels, because the figures underneath are hidden anyway.
## Before this a 30-unit spawn pile sitting at the screen edge made nine visible figures render as crowd silhouettes.
const LOD_CELL = 24.0
const LOD_PILE = 3

func lod_load(units: Array, cam_x: float) -> int:
	var cells: Dictionary = {}
	var load_n = 0
	for u in units:
		if u.hp <= 0: continue
		var vx = u.x - cam_x
		if vx < 0.0 or vx > 1280.0: continue
		var key = int(vx / LOD_CELL) * 2 + (1 if u.flying else 0)
		var n = int(cells.get(key, 0))
		if n >= LOD_PILE: continue
		cells[key] = n + 1
		load_n += 1
	return load_n

## 0 full ink outlines, 1 no outlines, 2 also no antialiasing. Hysteresis stops flicker at a threshold, but the level
## can fall by several steps in one frame, so a calm scene never inherits a previous crowd's level.
func lod_for(load_n: int, current: int) -> int:
	if load_n > 40 or (current == 2 and load_n >= 35): return 2
	if load_n > 22 or (current >= 1 and load_n >= 18): return 1
	return 0

func draw_battle():
	var st = REGION_STYLE[region_index()]
	# screen shake (decorative)
	var shake_amt = 0.0
	if not low_fx and not battle.effects.is_empty():
		for e in battle.effects:
			var k = e.kind
			if k == "quake" or k == "slam" or k == "comet" or k == "meteor" or k == "boom" or k == "hero0":
				var t = 1.0 - e.life / e.max
				if (k == "meteor" and t < 0.26) or (k == "comet" and t < 0.3):
					continue
				shake_amt = maxf(shake_amt, (1.0 - t) * (7.0 if k != "boom" else 3.0))
	cam = camera_x + sin(clock * 83.0) * shake_amt
	fx.c = cv
	fx.b = battle
	fx.cam = cam
	fx.low = low_fx
	fx.clock = clock
	fx.rt = rt
	var hm = battle.mode == "Hero"
	if hm:
		hx.b = battle
		hx.g = battle.hero_game
		hx.cam = cam
		hx.low = low_fx
		hx.clock = clock
		hx.rt = rt
		hx.draw_arena(st)
		hx.draw_ground()
	else:
		_lane_backdrop(st)
	rig.low_fx = low_fx
	_lod = lod_for(lod_load(battle.units, cam), _lod)
	rig.lod = _lod
	cv.fast = rig.lod >= 2
	# boss ground warning: gameplay critical, never removed by reduced effects
	for u in battle.units:
		if u.get("gatekeeper", false) and u.phase == "windup":
			slam_telegraph(u)
	if not hm:
		hz.b = battle
		hz.cam = cam
		hz.low = low_fx
		hz.clock = clock
		hz.rt = rt
		hz.draw_ground()
	var any_buff = false
	for key in battle.buffs:
		if battle.buffs[key] > 0: any_buff = true
	var stasis = battle.buffs.get("stasis", 0) > 0
	if not low_fx:
		for u in battle.corpses:
			draw_corpse(u)
	for pass_i in 3:
		for u in battle.units:
			if hm and u.hero: continue  # the hero is drawn last, in front of the foes
			var fl = u.flying
			if pass_i == 2 and not fl: continue
			if pass_i < 2 and fl: continue
			if pass_i == 0 and u.y > 481.0: continue
			if pass_i == 1 and u.y <= 481.0: continue
			var x = u.x - cam
			if x < -140 or x > 1420: continue
			draw_unit(u, x, any_buff, stasis)
	if hm:
		for u in battle.units:
			if u.hero: draw_unit(u, u.x - cam, any_buff, stasis)
	cv.fast = false
	for shot in battle.shots:
		fx.draw_shot(shot)
	if not low_fx:
		for e in battle.effects:
			if e.kind.begins_with("hs_"): hx.draw_effect(e)
			else: fx.draw_effect(e)
	# hero kit objects and marks (hero_kit.gd): the war banner, fire wall, snares and sunlit zones; marks, shields and fire on units
	var kit_zones = battle.hero_game.zones if hm else (battle.hl.zones if battle.hl != null else [])
	if not kit_zones.is_empty(): fx.draw_kit_zones(kit_zones)
	if hm:
		hx.draw_air()
	for u in battle.units:
		var x = u.x - cam
		if x < -140 or x > 1420: continue
		draw_bars(u, x)
		fx.draw_kit_marks(u, x, unit_scale(u))
		if hm: hx.draw_unit_marks(u, x, unit_scale(u), unit_top(u))
	if not hm:
		hz.draw_overlay()

func track_keep_damage():
	if _prev_keep >= 0.0 and battle.castle_hp < _prev_keep - 0.5:
		_keep_flash = clock
	if _prev_enemy >= 0.0 and not is_inf(battle.enemy_hp) and battle.enemy_hp < _prev_enemy - 0.5:
		_enemy_flash = clock
	_prev_keep = battle.castle_hp
	_prev_enemy = battle.enemy_hp

func slam_telegraph(u):
	var left = u.slam_x - cam - 180
	var pulse = 0.25 + 0.12 * sin(clock * 12.0)
	cv.draw_rect(Rect2(left, 460, 360, 38), Color(0.84, 0.3, 0.15, pulse))
	for mark in range(0, 360, 24):
		line(Vector2(left + mark, 496), Vector2(left + mark + 20, 464), RUST, 3)
	line(Vector2(left, 498), Vector2(left + 360, 498), RUST, 4)
	line(Vector2(left, 460), Vector2(left + 360, 460), RUST, 2)

func unit_dir(u) -> float:
	## Hero mode units turn to face their target (`face`); lane units always face the enemy keep.
	return u.get("face", 1.0 if u.team == 0 else -1.0)

func unit_top(u) -> float:
	var bk = u.get("boss_kind", "")
	if bk != "": return BOSS_HEIGHT.get(bk, 118.0)
	return 100.0 if u.hero else tier_top(u.kind, u.rank)

func unit_scale(u) -> float:
	if u.has("vs") and not u.hero and u.get("boss_kind", "") == "":
		return u.vs * (1.0 + u.rank * 0.06)
	if u.get("gatekeeper", false) or u.get("boss_kind", "") != "":
		return BOSS_SCALE.get(u.get("boss_kind", "gatekeeper"), 1.9)
	if u.get("boss", false): return 1.9
	if u.hero: return 1.35
	return 1.0 + u.rank * 0.06

func fill_pose(u: Dictionary, any_buff: bool, stasis: bool):
	var r = rig
	r.kind = u.kind
	r.team = u.team
	r.rank = u.rank
	r.hero_id = int(u.get("hero_id", -1)) if u.hero else -1
	r.boss = u.get("boss", false)
	var bk = u.get("boss_kind", "")
	if bk == "" and u.get("gatekeeper", false): bk = "gatekeeper"
	if bk == "" and r.boss: bk = "generic"
	r.boss_kind = bk
	r.air = u.flying
	var dir = unit_dir(u)
	r.frozen = (stasis and u.team == 1) or u.get("stun", 0.0) > 0.0
	r.tm = (0.0 if r.frozen else clock) + u.id * 0.37
	var kick = 0.0
	var ks = rt - u.kick_t
	if ks < 0.3 and u.kick != 0.0:
		kick = u.kick * (1.0 - ease_out(ks / 0.3))
	r.ph = (u.x - kick) * dir * 0.09
	r.mv = 0.0 if r.frozen else u.mv
	r.statuses = (1 if u.slow > 0 else 0) | (2 if u.poison > 0 else 0)
	var ahead = rt - battle.time
	var since = maxf(0.0, rt - u.atk_t)
	var wind = minf(0.3, u.interval * 0.45)
	var recover = minf(0.34, u.interval * 0.35)
	r.sw = 0.0
	r.swing = 0.0
	r.charge = 0.0
	r.rec = 0.0
	var tl = u.get("tele", 0.0)
	r.guard = u.get("guard", 0.0)
	r.broken = u.get("gbreak", 0.0) > 0.0
	if tl > 0.0:
		# Hero mode telegraph: hold the wound-back pose for the whole wind-up (the strike snaps out of it)
		r.sw = -ease_out(minf(1.0, tl * 1.6))
		r.charge = tl
	elif since < recover:
		var k = since / recover
		r.sw = (1.0 - k) * (1.0 - k)
		r.rec = maxf(k, 0.001)
		r.swing = maxf(0.0, 1.0 - since / 0.12)
	elif u.attacking and not r.frozen:
		var cd = u.cooldown - ahead
		if cd < wind and cd > -0.12:
			var f = clampf(1.0 - cd / wind, 0.0, 1.0)
			if f < 0.6:
				r.sw = -ease_out(f / 0.6)
				r.charge = f / 0.6
			else:
				var k2 = (f - 0.6) / 0.4
				r.sw = lerpf(-1.0, 1.0, k2 * k2)
				r.charge = 1.0 - k2
				r.swing = k2
	var hs = rt - u.hit_t
	r.hitf = clampf(1.0 - hs / 0.3, 0.0, 1.0) if hs >= 0.0 else 0.0
	r.spawn_f = 1.0
	r.dead = 0.0
	if r.boss_kind == "blotking":
		r.phase = u.bphase
		r.phase_f = u.bphase_f
		r.since_slam = maxf(0.0, rt - u.atk_t)
		r.slam_dx = 90.0 / unit_scale(u)
	if r.boss_kind == "gatekeeper":
		r.phase = u.phase
		var dur = {"shield": 3.0, "windup": 2.0, "exposed": 4.0}[u.phase]
		r.phase_f = clampf(1.0 - u.phase_time / dur, 0.0, 1.0)
		r.since_slam = maxf(0.0, rt - u.slam_t)
		r.slam_dx = 70.0 / unit_scale(u)
	r.bs = ""
	r.bp = 0
	if u.has("bkey"):
		# data-driven bosses (campaign_data.gd BOSSES): the state's icon picks the pose family, `bs` the exact state
		r.phase = {"shield": "shield", "warn": "windup", "open": "exposed", "dive": "dive", "crystal": "crystal"}.get(u.icon, "shield")
		r.phase_f = clampf(1.0 - u.bt / maxf(u.bt_max, 0.01), 0.0, 1.0)
		r.since_slam = maxf(0.0, rt - u.slam_t)
		r.slam_dx = 70.0 / unit_scale(u)
		r.bs = u.bs
		r.bp = maxi(0, u.bphase_i)

func ease_out(t: float) -> float:
	return 1.0 - pow(1.0 - clampf(t, 0.0, 1.0), 3.0)

func draw_unit(u: Dictionary, x: float, any_buff: bool, stasis: bool):
	# knock-back (Gale, shadow step) teleports the simulation x; slide the sprite over 0.3 s instead
	var kick_s = rt - u.kick_t
	if kick_s < 0.3 and u.kick != 0.0:
		x -= u.kick * (1.0 - ease_out(kick_s / 0.3))
	var s = unit_scale(u)
	var dir = unit_dir(u)
	fill_pose(u, any_buff, stasis)
	var flying = u.flying
	var gy = 484.0 if flying else u.y
	# shadow
	var alt = u.get("alt", 0.0)
	var lift = clampf((gy - u.y) / 110.0 + alt / 140.0, 0.0, 1.0)
	shadow(Vector2(x, gy + 1.0), SHADOW_W.get(u.kind, 17.0) * s * (1.0 - lift * 0.35), 0.22 - lift * 0.08)
	var spawn_f = clampf((rt - u.born) / 0.45, 0.0, 1.0)
	var sx = 1.0
	var sy = 1.0
	var fade = 1.0
	var pos = Vector2(x, u.y - alt)
	var rot = 0.0
	var roll = u.get("roll", 0.0)
	if roll > 0.0:
		rot = roll * TAU * dir
		pos.y -= sin(roll * PI) * 26.0 * s
	if u.hero and u.get("inv", false):
		fade = 0.5 + 0.18 * sin(clock * 38.0)
	if u.hero and u.get("hidden", false):
		fade = 0.35  # Vanish: the hero is a shadow
	if not low_fx and spawn_f < 1.0:
		var k = spawn_f
		sy = clampf(0.15 + 1.0 * (1.0 + 2.7 * pow(k - 1.0, 3.0) + 1.7 * pow(k - 1.0, 2.0)), 0.1, 1.15)
		sx = 1.0 + (1.0 - k) * 0.45
		fade = clampf(k * 2.5, 0.0, 1.0)
		cv.draw_set_transform(Vector2(x, gy + 1.0), 0.0, Vector2(1.0, 0.28))
		cv.draw_circle(Vector2.ZERO, (30.0 * (1.0 - k) + 8.0) * s, Color(0.16, 0.18, 0.17, 0.55 * (1.0 - k)))
		cv.draw_set_transform(Vector2.ZERO)
		if flying:
			pos.y -= (1.0 - k) * 40.0
	# aura for royalty / heroes (decorative)
	if not low_fx:
		if u.rank >= 4 and not u.hero and _lod == 0:
			# Mythic ground sigil (the figure itself carries the per-class mythic effects, see art_rig.gd evolution kit)
			cv.draw_set_transform(Vector2(x, gy + 2.0), 0.0, Vector2(1.0, 0.25))
			cv.draw_arc(Vector2.ZERO, 30.0 * s, clock * 0.5, clock * 0.5 + TAU, 12, Color(0.86, 0.65, 0.25, 0.55) if u.team == 0 else Color(1.0, 0.6, 0.3, 0.6), 3.0, true)
			cv.draw_set_transform(Vector2.ZERO)
		if u.hero:
			cv.draw_set_transform(Vector2(x, gy + 2.0), 0.0, Vector2(1.0, 0.25))
			cv.draw_arc(Vector2.ZERO, 32.0, 0, TAU, 24, Color(0.86, 0.65, 0.25, 0.8), 5.0, true)
			cv.draw_set_transform(Vector2.ZERO)
	var flash = clampf(1.0 - (rt - u.hit_t) / 0.09, 0.0, 1.0) if rt >= u.hit_t else 0.0
	rig.set_palette(flash * 0.8, fade)
	rig.begin(pos, dir, s, rot, sx, sy)
	rig.draw_figure()
	rig.finish()
	if not low_fx:
		# melee impact spark at the struck target
		var since = rt - u.atk_t
		if since < 0.16 and u.reach <= 100.0:
			var tp = Vector2(u.atk_x - cam, u.y - 38.0 * minf(s, 1.3))
			fx.impact_melee(tp, since / 0.16, {"team": u.team})
		if u.get("stun", 0.0) > 0.0:
			var sp = Vector2(x, u.y)
			cv.draw_rect(Rect2(sp.x - 20.0 * s, sp.y - 86.0 * s, 40.0 * s, 88.0 * s), Color(0.7, 0.9, 1.0, 0.3))
			cv.draw_rect(Rect2(sp.x - 20.0 * s, sp.y - 86.0 * s, 40.0 * s, 88.0 * s), Color(0.5, 0.8, 0.95, 0.9), false, 2.0)
			cv.draw_line(sp + Vector2(-10.0, -60.0) * s, sp + Vector2(-2.0, -30.0) * s, Color(1, 1, 1, 0.8), 2.0)
		if u.slow > 0 or u.poison > 0 or any_buff or stasis:
			fx.draw_status(u, Vector2(x, u.y), s)

func shadow(p: Vector2, w: float, a: float):
	## Flat paper-cut ground shadow: two quads, no overlap so alpha stays even.
	var col = Color(0.16, 0.18, 0.17, a)
	var h = w * 0.25
	cv.quad(p + Vector2(-w, 0), p + Vector2(-w * 0.5, -h), p + Vector2(w * 0.5, -h), p + Vector2(w, 0), col)
	cv.quad(p + Vector2(-w, 0), p + Vector2(w, 0), p + Vector2(w * 0.5, h), p + Vector2(-w * 0.5, h), col)

func draw_corpse(u: Dictionary):
	var d = clampf((rt - u.died_t) / 0.7, 0.0, 1.0)
	if d >= 1.0:
		return
	var s = unit_scale(u)
	var dir = unit_dir(u)
	var x = u.x - cam
	if x < -140 or x > 1420:
		return
	fill_pose(u, false, false)
	rig.hitf = 1.0
	rig.sw = 0.0
	rig.swing = 0.0
	rig.rec = 0.0
	rig.charge = 0.0
	rig.mv = 0.0
	rig.tm = u.died_t
	var fall = ease_out(d / 0.35)
	var rot = -dir * fall * 1.4
	var gy = 484.0 if u.flying else u.y
	var pos = Vector2(x - dir * 16.0 * ease_out(d), u.y)
	if u.flying:
		pos.y = lerpf(u.y, gy, d * d * 1.0)
	var sy = 1.0 - 0.75 * clampf((d - 0.45) / 0.55, 0.0, 1.0)
	var fade = 1.0 - clampf((d - 0.3) / 0.7, 0.0, 1.0)
	rig.set_palette(0.0 if d > 0.2 else 0.7, fade)
	rig.begin(pos, dir, s, rot, 1.0 + (1.0 - sy) * 0.4, sy)
	rig.draw_figure()
	rig.finish()

func draw_bars(u: Dictionary, x: float):
	var kick_s = rt - u.kick_t
	if kick_s < 0.3 and u.kick != 0.0:
		x -= u.kick * (1.0 - ease_out(kick_s / 0.3))
	var s = unit_scale(u)
	var bk = u.get("boss_kind", "")
	if bk == "" and u.get("gatekeeper", false): bk = "gatekeeper"
	var h = BOSS_HEIGHT.get(bk, 118.0) if bk != "" else (100.0 if u.hero else tier_top(u.kind, u.rank))
	var yy = u.y - h * s - 6.0
	if u.flying: yy = u.y - h * s - 4.0
	var w = 44.0 if bk == "" else 70.0
	var team_col = SAGE if u.team == 0 else RUST
	var show_bar = u.hp < u.hp_max or u.hero or bk != ""
	if show_bar:
		cv.draw_rect(Rect2(x - w * 0.5 - 1, yy - 1, w + 2, 7), INK)
		cv.draw_rect(Rect2(x - w * 0.5, yy, w, 5), Color("c5bdab"))
		cv.draw_rect(Rect2(x - w * 0.5, yy, w * maxf(0, u.hp / u.hp_max), 5), team_col)
	if u.rank > 0:
		for rank_mark in u.rank:
			var badge = Vector2(x - w * 0.5 + 3 + rank_mark * 8, yy - 8)
			polygon([badge, badge + Vector2(4, -5), badge + Vector2(8, 0), badge + Vector2(4, 5)], GOLD if u.team == 0 else Color("ff9a4d"))
			line(badge + Vector2(0, 0), badge + Vector2(8, 0), INK, 1)
	if u.get("gatekeeper", false) or u.has("bkey"):
		boss_icon(u, Vector2(x, yy - 24))

func boss_icon(u, p: Vector2):
	## Always visible (also under reduced effects): the boss state at a glance.
	## shield = armoured, warn = telegraphing a strike, open = vulnerable, dive = untargetable, crystal = warded by crystals.
	var ph = u.phase if u.get("gatekeeper", false) else {"shield": "shield", "warn": "windup", "open": "exposed", "dive": "dive", "crystal": "crystal"}.get(u.icon, "shield")
	if ph == "dive":
		for i in 3:
			cv.draw_arc(p + Vector2(0, 8), 5.0 + i * 5.0 + fposmod(clock * 10.0, 5.0), PI, TAU, 8, Color(0.4, 0.55, 0.95, 0.9 - i * 0.25), 3.0, true)
		line(p + Vector2(-12, 8), p + Vector2(12, 8), Color("4a64c0"), 3)
		return
	if ph == "crystal":
		polygon([p + Vector2(0, -15), p + Vector2(11, 0), p + Vector2(0, 14), p + Vector2(-11, 0)], INK)
		polygon([p + Vector2(0, -11), p + Vector2(7, 0), p + Vector2(0, 10), p + Vector2(-7, 0)], Color("a7dff2"))
		line(p + Vector2(0, -9), p + Vector2(0, 8), Color("e8f8fd"), 2)
		return
	if ph == "shield":
		polygon([p + Vector2(-11, -11), p + Vector2(11, -11), p + Vector2(11, 3), p + Vector2(0, 14), p + Vector2(-11, 3)], INK)
		polygon([p + Vector2(-8, -8), p + Vector2(8, -8), p + Vector2(8, 2), p + Vector2(0, 10), p + Vector2(-8, 2)], Color("9fb3bd"))
		line(p + Vector2(0, -8), p + Vector2(0, 10), INK, 2)
	elif ph == "windup":
		var k = 1.0 + 0.15 * sin(clock * 14.0)
		polygon([p + Vector2(0, -14) * k, p + Vector2(14, 11) * k, p + Vector2(-14, 11) * k], INK)
		polygon([p + Vector2(0, -10) * k, p + Vector2(10, 8) * k, p + Vector2(-10, 8) * k], RUST)
		line(p + Vector2(0, -4), p + Vector2(0, 3), PAPER, 3)
		cv.draw_circle(p + Vector2(0, 6.5), 1.8, PAPER)
	else:
		var pts = PackedVector2Array()
		for i in 16:
			pts.append(p + Vector2.from_angle(i * PI / 8.0 + clock) * (13.0 if i % 2 == 0 else 6.0))
		cv.draw_colored_polygon(pts, INK)
		var pts2 = PackedVector2Array()
		for i in 16:
			pts2.append(p + Vector2.from_angle(i * PI / 8.0 + clock) * (10.0 if i % 2 == 0 else 4.5))
		cv.draw_colored_polygon(pts2, GOLD)

# =============================================================================================
# demo / portrait figures (cards, home screen, inspection sheets)
# =============================================================================================
func demo_figure(p: Dictionary):
	var r = rig
	var kind = p.kind
	var team = int(p.get("team", 0))
	var s = p.get("scale", 1.0)
	var dir = float(p.get("dir", 1.0 if team == 0 else -1.0))
	r.kind = kind
	r.team = team
	r.rank = int(p.get("rank", 0))
	r.hero_id = int(p.get("hero_id", -1)) if p.get("hero", false) else -1
	r.boss_kind = p.get("boss_kind", "")
	r.boss = p.get("boss", false)
	r.air = false
	r.frozen = false
	r.statuses = 0
	r.lod = 0
	r.low_fx = low_fx
	var seed_off = p.pos.x * 0.011
	var cyc = fposmod(clock * 0.8 + p.get("demo_phase", seed_off), 3.4)
	var pose = p.get("pose", {})
	r.tm = clock + seed_off
	r.ph = clock * 3.0
	r.mv = 0.0
	r.sw = 0.0
	r.swing = 0.0
	r.charge = 0.0
	r.rec = 0.0
	r.hitf = 0.0
	r.dead = 0.0
	r.phase = "shield"
	r.phase_f = 0.0
	r.since_slam = 9.0
	r.slam_dx = 70.0 / s
	# idle most of the time, then a wind-up / strike / recovery loop to show the personality
	if not pose.has("sw"):
		if cyc > 2.2 and cyc < 2.5:
			var f = (cyc - 2.2) / 0.3
			if f < 0.6:
				r.sw = -ease_out(f / 0.6)
				r.charge = f / 0.6
			else:
				var k2 = (f - 0.6) / 0.4
				r.sw = lerpf(-1.0, 1.0, k2 * k2)
				r.charge = 1.0 - k2
				r.swing = k2
		elif cyc >= 2.5 and cyc < 2.85:
			var k = (cyc - 2.5) / 0.34
			r.sw = (1.0 - k) * (1.0 - k)
			r.rec = maxf(k, 0.001)
			r.swing = maxf(0.0, 1.0 - (cyc - 2.5) / 0.12)
	for key in pose:
		if key in r:
			r.set(key, pose[key])
	var pos = p.pos
	var flash = 0.0
	if pose.has("flash"):
		flash = pose.flash
	r.set_palette(flash, float(pose.get("fade", 1.0)))
	if p.get("shadow", false) or pose.get("shadow", false):
		cv.draw_set_transform(Vector2(pos.x, pos.y + 1.0), 0.0, Vector2(1.0, 0.25))
		cv.draw_circle(Vector2.ZERO, 20.0 * s, Color(0.16, 0.18, 0.17, 0.22))
		cv.draw_set_transform(Vector2.ZERO)
	var rot = float(pose.get("rot", 0.0))
	r.begin(pos, dir, s, rot, float(pose.get("sx", 1.0)), float(pose.get("sy", 1.0)))
	r.draw_figure()
	r.finish()

# ---- evolve reveal: a portrait entry carrying "morph": {"from": rank, "to": rank} plays the old look gathering ink,
# a flash, and the new look popping in (the armory's Evolve reveal). The caller skips it under reduced effects. ---------------
const MORPH_SWAP = 0.8      # seconds until the look changes (at the peak of the flash)
const MORPH_END = 1.7       # seconds until the reveal has settled

func morph_figure(p: Dictionary):
	var m = p.morph
	if not m.has("t0"):
		m["t0"] = clock
	var k = clock - float(m.t0)
	var s = float(p.get("scale", 1.0))
	var q = p.duplicate()
	q.erase("morph")
	var pose = p.get("pose", {}).duplicate()
	var team = int(p.get("team", 0))
	var hot = GOLD if team == 0 else Color("ff9a4d")
	var mid = Vector2(p.pos.x, p.pos.y - 46.0 * s)
	if k < MORPH_SWAP:
		var f = clampf(k / MORPH_SWAP, 0.0, 1.0)
		q.rank = int(m.from)
		q.scale = s * (1.0 - 0.05 * f)
		pose["flash"] = f * f * 0.9
		pose["sw"] = lerpf(0.0, -0.6, f)
		pose["charge"] = f
		q.pose = pose
		demo_figure(q)
		for i in 12:
			var a = i * TAU / 12.0 + k * 4.0
			var r = (1.0 - f) * 78.0 * s + 6.0
			var pt = mid + Vector2(cos(a) * r, sin(a) * r * 0.75)
			cv.draw_circle(pt, 2.6 + f * 1.6, hot)
	else:
		var f2 = clampf((k - MORPH_SWAP) / (MORPH_END - MORPH_SWAP), 0.0, 1.0)
		q.rank = int(m.to)
		q.scale = s * (1.0 + 0.2 * pow(1.0 - f2, 3.0))
		pose["flash"] = pow(1.0 - f2, 2.0) * 0.95
		q.pose = pose
		demo_figure(q)
		var ring = clampf((k - MORPH_SWAP) / 0.5, 0.0, 1.0)
		if ring < 1.0:
			cv.draw_arc(mid, 20.0 * s + ring * 110.0 * s, 0.0, TAU, 14, Color(hot.r, hot.g, hot.b, 1.0 - ring), 5.0 * (1.0 - ring) + 1.0, true)
			var pts = PackedVector2Array()
			for i in 16:
				pts.append(mid + Vector2.from_angle(i * PI / 8.0 + 0.2) * ((60.0 if i % 2 == 0 else 14.0) * s * (1.0 - ring * 0.5)))
			cv.draw_colored_polygon(pts, Color(1.0, 0.96, 0.8, 0.8 * (1.0 - ring)))
		for i in 9:
			var t2 = fposmod(f2 * 1.2 + i / 9.0, 1.0)
			var sp = Vector2(p.pos.x + sin(i * 2.4 + k * 2.0) * 40.0 * s, p.pos.y - 8.0 * s - t2 * 90.0 * s)
			cv.draw_rect(Rect2(sp.x - 2.0, sp.y - 2.0, 4.0, 4.0), Color(hot.r, hot.g, hot.b, (1.0 - t2) * (1.0 - f2 * 0.6)))

func morph_done(p: Dictionary) -> bool:
	return p.has("morph") and p.morph.has("t0") and clock - float(p.morph.t0) >= MORPH_END

func fighter(pos: Vector2, kind: String, s: float, team: int, phase: float, attacking: bool, hero: bool, hit: bool = false):
	## Compatibility entry point for older callers.
	demo_figure({"pos": pos, "kind": kind, "scale": s, "team": team, "hero": hero, "hero_id": 0 if hero else -1})

# =============================================================================================
# scenery
# =============================================================================================
func landscape(offset: float, home: bool, st: Dictionary):
	var ground = 580 if home else 500
	if not home:
		cv.draw_rect(Rect2(0, 0, 1280, ground), al(st.sky, 0.0 if st.sky == PAPER else 0.75))
		cv.draw_circle(Vector2(970 - offset * 0.03, 194), 59, st.sun)
		cv.draw_circle(Vector2(970 - offset * 0.03, 194), 48, st.sun.lightened(0.25))
		for n in 6: cloud(Vector2(n * 270 - fmod(offset * 0.14, 270), 160 + (n % 3) * 35), 0.8)
		mountains(offset, ground, st)
		props(region_index(), offset, ground, st)
		if battle != null and battle.authored:
			for n in 5:
				var pos = Vector2(300 + n * 410 - offset * 0.65, ground)
				flag(pos, 0.65, SAGE if n % 2 == 0 else RUST)
	cv.draw_rect(Rect2(0 if not home else 635, ground, 1280, 720 - ground), st.ground)
	line(Vector2(0 if not home else 635, ground), Vector2(1280, ground), INK, 2)
	for i in 35:
		var x = i * 61 - fmod(offset * 0.8, 61)
		if home and x < 640: continue
		var y = ground + 15 + (i * 17) % 49
		line(Vector2(x, y), Vector2(x + 11, y - 2), st.prop.lightened(0.45), 1.5)
		if i % 3 == 0: grass(Vector2(x, ground - 2), st)

func mountains(offset: float, ground: float, st: Dictionary):
	for layer in 2:
		var color = st.far if layer == 0 else st.near
		var points: Array = [Vector2(-200, ground)]
		for i in 17:
			points.append(Vector2(i * 140 - fmod(offset * (0.08 + layer * 0.1), 140), ground - 70 - sin(i * 1.8 + layer) * 70 - layer * 10))
		points.append(Vector2(2400, ground))
		var bottom = PackedVector2Array()
		for p in points:
			bottom.append(Vector2(p.x, ground))
		cv.draw_strip(PackedVector2Array(points), bottom, color)
		if layer == 0:
			var rim = PackedVector2Array(points.slice(1, 18))
			cv.draw_polyline(rim, al(INK, 0.18), 1.5, true)

func props(region: int, offset: float, ground: float, st: Dictionary):
	var m = "props_%d" % region
	if has_method(m):
		call(m, offset, ground, st)

func tree_dead(p: Vector2, h: float, col: Color):
	line(p, p + Vector2(0, -h), col, 4)
	line(p + Vector2(0, -h * 0.55), p + Vector2(-h * 0.35, -h * 0.85), col, 2.6)
	line(p + Vector2(0, -h * 0.7), p + Vector2(h * 0.3, -h * 0.98), col, 2.6)
	line(p + Vector2(-h * 0.35, -h * 0.85), p + Vector2(-h * 0.5, -h * 0.95), col, 1.8)

func pine(p: Vector2, h: float, col: Color, snow: bool):
	for k in 3:
		var w = h * (0.34 - k * 0.07)
		var y = -h * 0.28 * k
		polygon([p + Vector2(-w, y - h * 0.22), p + Vector2(0, y - h * 0.56), p + Vector2(w, y - h * 0.22)], col)
		if snow:
			polygon([p + Vector2(-w * 0.55, y - h * 0.38), p + Vector2(0, y - h * 0.56), p + Vector2(w * 0.55, y - h * 0.38)], Color("fbfdfd"))
	line(p, p + Vector2(0, -h * 0.2), INK, 3)

func props_0(off: float, ground: float, st: Dictionary):
	# paper windmill + fences + flowers
	for n in 3:
		var x = 640 + n * 780 - off * 0.45
		if x < -80 or x > 1360: continue
		var p = Vector2(x, ground - 4)
		polygon([p + Vector2(-16, 0), p + Vector2(-9, -52), p + Vector2(9, -52), p + Vector2(16, 0)], Color("cdc3a6"))
		cv.draw_outline([p + Vector2(-16, 0), p + Vector2(-9, -52), p + Vector2(9, -52), p + Vector2(16, 0)], al(INK, 0.5), 1.5)
		polygon([p + Vector2(-12, -52), p + Vector2(0, -68), p + Vector2(12, -52)], RUST)
		for b in 4:
			var a = clock * 0.9 + b * PI / 2.0
			line(p + Vector2(0, -52), p + Vector2(0, -52) + Vector2.from_angle(a) * 30.0, INK, 3)
			polygon([p + Vector2(0, -52) + Vector2.from_angle(a) * 12.0, p + Vector2(0, -52) + Vector2.from_angle(a) * 30.0, p + Vector2(0, -52) + Vector2.from_angle(a + 0.3) * 24.0], Color("faf5e8"))
	for n in 14:
		var x2 = n * 170 - fmod(off * 0.7, 170)
		for k in 3:
			line(Vector2(x2 + k * 14, ground), Vector2(x2 + k * 14, ground - 12), st.prop, 2)
		line(Vector2(x2 - 2, ground - 8), Vector2(x2 + 30, ground - 8), st.prop, 2)

func props_1(off: float, ground: float, st: Dictionary):
	for n in 12:
		var x = n * 230 - fmod(off * 0.6, 230) + (n * 37) % 60
		tree_dead(Vector2(x, ground - 2), 60.0 + (n * 13) % 40, Color("5d6a50"))
		for k in 4:
			var bx = x + 30 + k * 12
			line(Vector2(bx, ground), Vector2(bx - 4, ground - 14 - k * 3), st.prop, 2.4)
			line(Vector2(bx, ground - 7), Vector2(bx + 6, ground - 14), st.prop, 2)

func props_2(off: float, ground: float, st: Dictionary):
	for n in 9:
		var x = n * 300 - fmod(off * 0.6, 300) + 40
		tree_dead(Vector2(x, ground - 2), 80.0 + (n * 17) % 40, Color("5b5049"))
		polygon([Vector2(x + 90, ground), Vector2(x + 90, ground - 70), Vector2(x + 108, ground - 62), Vector2(x + 126, ground - 78), Vector2(x + 126, ground)], Color("b9aa9d"))
	for i in 22:
		var a = fposmod(clock * (14.0 + (i % 5) * 4.0) + i * 97.0, 1400.0)
		cv.draw_circle(Vector2(fposmod(i * 211.0 - a * 0.2, 1280.0), fposmod(a * 0.6 + i * 31.0, 520.0)), 1.8, Color(0.4, 0.36, 0.33, 0.45))

func props_3(off: float, ground: float, st: Dictionary):
	for n in 14:
		var x = n * 190 - fmod(off * 0.55, 190) + (n * 29) % 50
		pine(Vector2(x, ground - 2), 70.0 + (n * 11) % 40, Color("6f8c85"), true)
	for i in 26:
		var y = fposmod(clock * (20.0 + (i % 4) * 7.0) + i * 53.0, 520.0)
		var x2 = fposmod(i * 97.0 + sin(clock + i) * 18.0 - off * 0.1, 1280.0)
		cv.draw_circle(Vector2(x2, y), 1.8, Color(1, 1, 1, 0.9))

func props_4(off: float, ground: float, st: Dictionary):
	cv.draw_circle(Vector2(320 - off * 0.04, 150), 40, Color("2d2536"))
	for i in 14:
		var a = i * TAU / 14.0
		polygon([Vector2(320 - off * 0.04, 150) + Vector2.from_angle(a - 0.1) * 42.0, Vector2(320 - off * 0.04, 150) + Vector2.from_angle(a) * 58.0, Vector2(320 - off * 0.04, 150) + Vector2.from_angle(a + 0.1) * 42.0], al(RUST, 0.6))
	for n in 8:
		var x = n * 330 - fmod(off * 0.5, 330) + 60
		polygon([Vector2(x, ground), Vector2(x, ground - 130), Vector2(x + 12, ground - 130), Vector2(x + 12, ground - 146), Vector2(x + 28, ground - 146), Vector2(x + 28, ground - 130), Vector2(x + 44, ground - 130), Vector2(x + 44, ground - 110), Vector2(x + 58, ground - 110), Vector2(x + 58, ground)], Color("a99bb4"))
		cv.draw_rect(Rect2(x + 16, ground - 96, 12, 26), Color("3b2f45"))
	for i in 16:
		var a2 = fposmod(clock * (18.0 + (i % 4) * 6.0) + i * 71.0, 560.0)
		cv.draw_circle(Vector2(fposmod(i * 131.0 + sin(clock * 0.7 + i) * 20.0, 1280.0), 520.0 - a2), 2.0, al(Color("ff9a4d"), 0.75))

func props_5(off: float, ground: float, st: Dictionary):
	# The Drowned Archive: flooded shelves, a broken arch, loose pages adrift on the air
	for n in 9:
		var x = n * 270 - fmod(off * 0.55, 270) + (n * 41) % 50 - 40
		var h = 150.0 + (n * 37) % 50
		cv.draw_rect(Rect2(x, ground - h, 118, h), Color("8a97b6"))
		cv.draw_rect(Rect2(x, ground - h, 118, h), al(INK, 0.35), false, 2.0)
		for r in 5:
			var y = ground - h + 24.0 + r * (h - 30.0) / 5.0
			line(Vector2(x + 4, y), Vector2(x + 114, y), al(INK, 0.45), 3)
			for k in 9:
				var bh = 14.0 + ((k * 7 + r * 5 + n) % 9)
				cv.draw_rect(Rect2(x + 7 + k * 11.5, y - bh, 8.5, bh), [Color("4a5a92"), Color("7a6a9c"), Color("8a4f5a"), Color("4f7a6a"), Color("b8a070")][(k + r + n) % 5])
	var ax = 900.0 - fmod(off * 0.5, 1700.0)
	for k in 2:
		var x2 = ax + k * 1700.0
		if x2 < -200 or x2 > 1500: continue
		polygon([Vector2(x2 - 70, ground), Vector2(x2 - 70, ground - 150), Vector2(x2 - 40, ground - 200), Vector2(x2, ground - 215), Vector2(x2 + 10, ground - 190), Vector2(x2 + 24, ground - 150), Vector2(x2 + 24, ground)], al(Color("7d88a8"), 0.95))
		polygon([Vector2(x2 - 46, ground), Vector2(x2 - 46, ground - 140), Vector2(x2 - 20, ground - 176), Vector2(x2, ground - 140), Vector2(x2, ground)], al(st.sky, 0.95))
	for i in 15:
		var px = fposmod(i * 131.0 + sin(clock * 0.5 + i) * 30.0 - off * 0.2, 1380.0) - 50.0
		var py = 150.0 + fposmod(i * 71.0 + clock * (8.0 + i % 4 * 3.0), 300.0)
		var rot = clock * 0.7 + i
		var d = Vector2.from_angle(rot) * 9.0
		var nn = Vector2(-d.y, d.x) * 0.7
		polygon([Vector2(px, py) + d + nn, Vector2(px, py) + d - nn, Vector2(px, py) - d - nn, Vector2(px, py) - d + nn], Color("efe6cf"))
		line(Vector2(px, py) + nn * 0.4 - d * 0.5, Vector2(px, py) + nn * 0.4 + d * 0.5, al(INK, 0.5), 1)

func props_6(off: float, ground: float, st: Dictionary):
	# The Cinder Throne: black spires, torn banners, a crack in the sky and drifting ash
	var rx = 760.0 - off * 0.04
	line(Vector2(rx, 107), Vector2(rx - 26, 175), Color("8a6fd6"), 4)
	line(Vector2(rx - 26, 175), Vector2(rx + 10, 228), Color("8a6fd6"), 4)
	line(Vector2(rx + 10, 228), Vector2(rx - 14, 285), Color("8a6fd6"), 4)
	line(Vector2(rx - 14, 285), Vector2(rx + 18, 340), Color("8a6fd6"), 3)
	for n in 9:
		var x = n * 270 - fmod(off * 0.5, 270) + (n * 53) % 70
		var h = 130.0 + (n * 47) % 110
		polygon([Vector2(x, ground), Vector2(x + 14, ground - h), Vector2(x + 24, ground - h * 0.55), Vector2(x + 40, ground - h * 0.86), Vector2(x + 58, ground)], Color("4a3a46"))
		line(Vector2(x + 14, ground - h), Vector2(x + 24, ground - h * 0.55), al(RUST, 0.7), 2)
		if n % 2 == 0:
			line(Vector2(x + 30, ground - 100), Vector2(x + 30, ground - 190), INK, 3)
			polygon([Vector2(x + 30, ground - 190), Vector2(x + 72 + sin(clock * 2.0 + n) * 4.0, ground - 178), Vector2(x + 62, ground - 150), Vector2(x + 30, ground - 142)], Color("7a2f30"))
	for i in 22:
		var a2 = fposmod(clock * (16.0 + (i % 5) * 4.0) + i * 71.0, 560.0)
		cv.draw_circle(Vector2(fposmod(i * 131.0 + sin(clock * 0.7 + i) * 20.0 - off * 0.1, 1280.0), 520.0 - a2), 2.0, al(Color("ff9a4d"), 0.7))

func cloud(pos: Vector2, s: float):
	var color = Color("faf6ec")
	cv.draw_circle(pos, 22 * s, color)
	cv.draw_circle(pos + Vector2(23, -12) * s, 30 * s, color)
	cv.draw_circle(pos + Vector2(48, 0) * s, 20 * s, color)
	cv.draw_rect(Rect2(pos + Vector2(-2, -1) * s, Vector2(54, 20) * s), color)

func grass(pos: Vector2, st: Dictionary):
	var sw = sin(clock * 1.8 + pos.x * 0.05) * 2.0
	for i in 3:
		line(pos + Vector2(i * 3, 0), pos + Vector2(i * 7 - 4 + sw, -8 - i * 2), st.prop, 1.5)

func flag(pos: Vector2, s: float, color: Color):
	line(pos, pos + Vector2(0, -110) * s, INK, 3)
	var pts = PackedVector2Array([pos + Vector2(0, -110) * s])
	for i in 5:
		var k = i / 4.0
		pts.append(pos + Vector2(53 * k, -108 + sin(clock * 4.0 + k * 4.0) * 5.0 * k + 4.0 * k) * s)
	for i in range(4, -1, -1):
		var k = i / 4.0
		pts.append(pos + Vector2(53 * k * 0.85, -80 + sin(clock * 4.0 + k * 4.0) * 5.0 * k + 4.0 * k) * s)
	cv.draw_colored_polygon(pts, color)
	cv.draw_circle(pos + Vector2(12, -94) * s, 3.5 * s, PAPER)

# =============================================================================================
# keeps
# =============================================================================================
func castle(pos: Vector2, friendly: bool, s: float, hp_frac: float, since_hit: float):
	var dir = 1.0 if friendly else -1.0
	cv.draw_set_transform(pos, 0, Vector2(s * dir, s))
	var col = SAGE if friendly else RUST
	var fill = Color("e6dec9") if friendly else Color("5c3b4c")
	var stone_line = Color("b4aa92") if friendly else Color("7c5a6c")
	var edge = INK
	var pts = [Vector2(-65, 0), Vector2(-65, -150), Vector2(-78, -150), Vector2(-78, -180), Vector2(-52, -180), Vector2(-52, -163), Vector2(-30, -163), Vector2(-30, -180), Vector2(-5, -180), Vector2(-5, -163), Vector2(17, -163), Vector2(17, -180), Vector2(42, -180), Vector2(42, -150), Vector2(30, -150), Vector2(30, 0)]
	polygon(pts, edge)
	cv.draw_rect(Rect2(-57, -148, 79, 148), fill)
	if since_hit < 0.18:
		cv.draw_rect(Rect2(-57, -148, 79, 148), Color(1, 0.9, 0.8, 0.55 * (1.0 - since_hit / 0.18)))
	# bricks
	for yy in [-133, -100, -67, -34]:
		line(Vector2(-54, yy), Vector2(19, yy), stone_line, 2)
		line(Vector2(-38 if yy % 2 else 8, yy), Vector2(-38 if yy % 2 else 8, yy + 22), stone_line, 2)
	# door with glow
	cv.draw_rect(Rect2(-25, -82, 24, 82), edge)
	cv.draw_circle(Vector2(-13, -81), 12, edge)
	var gl = Color(1.0, 0.8, 0.45, 0.7) if friendly else Color(1.0, 0.35, 0.2, 0.8)
	cv.draw_rect(Rect2(-21, -60, 16, 60), al(gl, 0.35 + 0.1 * sin(clock * 3.0)))
	cv.draw_circle(Vector2(-13, -75), 8, al(gl, 0.35 + 0.1 * sin(clock * 3.0)))
	# window slits
	for wy in [-125, -92]:
		cv.draw_rect(Rect2(6, wy, 7, 18), edge)
		cv.draw_rect(Rect2(7, wy + 2, 5, 14), al(gl, 0.6))
	# damage
	if hp_frac < 0.65:
		line(Vector2(-40, -140), Vector2(-30, -118), edge, 2.4)
		line(Vector2(-30, -118), Vector2(-42, -100), edge, 2.4)
	if hp_frac < 0.35:
		line(Vector2(5, -70), Vector2(-5, -48), edge, 2.4)
		line(Vector2(-5, -48), Vector2(8, -30), edge, 2.4)
		if not low_fx:
			for k in 3:
				var t = fposmod(clock * 0.8 + k * 0.33, 1.0)
				cv.draw_circle(Vector2(-20 + k * 14 + sin(clock * 2.0 + k) * 5, -182 - t * 70), 5 + t * 9, Color(0.35, 0.33, 0.31, 0.5 * (1.0 - t)))
			var fl = sin(clock * 11.0) * 2.0
			polygon([Vector2(-38, -180), Vector2(-33 + fl, -204), Vector2(-26, -180)], RUST)
	# banner
	line(Vector2(-13, -180), Vector2(-13, -265), edge, 4)
	var fw = PackedVector2Array([Vector2(-13, -266)])
	for i in 5:
		var k = i / 4.0
		fw.append(Vector2(-13 + 66 * k, -262 + sin(clock * 2.0 + k * 4.0) * 4.0 * k + 6.0 * k))
	for i in range(4, -1, -1):
		var k = i / 4.0
		fw.append(Vector2(-13 + 53 * k, -239 + sin(clock * 2.0 + k * 4.0) * 4.0 * k + 3.0 * k))
	cv.draw_colored_polygon(fw, col)
	if friendly:
		cv.draw_circle(Vector2(5, -251), 5.0, PAPER)
		for k in 8:
			var a = k * TAU / 8.0
			line(Vector2(5, -251) + Vector2.from_angle(a) * 6.0, Vector2(5, -251) + Vector2.from_angle(a) * 9.0, PAPER, 1.5)
		# ballista aimed at the targeting reticle, with recoil after each shot
		var since_fire = 2.8 - battle.ballista_cd if battle != null and battle.ballista_cd > 0.0 else 9.0
		var kick = maxf(0.0, 1.0 - since_fire / 0.3) * 9.0
		var muzzle_w = Vector2(120, 290)
		var target_w = Vector2(aim_x if battle != null and battle.mode != "Hero" else 700.0, 452)
		var ang = clampf((target_w - muzzle_w).angle(), -0.2, 1.1)
		var piv = Vector2(-7, -205)
		var d = Vector2.from_angle(ang)
		var nrm = Vector2(-d.y, d.x)
		polygon([Vector2(-26, -180), Vector2(-26, -194), Vector2(12, -194), Vector2(12, -180)], edge)
		cv.draw_rect(Rect2(-24, -192, 34, 10), Color("a8805a"))
		line(piv - d * (22.0 + kick), piv + d * (30.0 - kick), edge, 7)
		line(piv - d * (21.0 + kick), piv + d * (29.0 - kick), Color("a8805a"), 3.6)
		var tip = piv + d * (24.0 - kick)
		var bw = tip - d * 14.0
		var tl = bw + nrm * 30.0
		var bl = bw - nrm * 30.0
		cv.draw_polyline(PackedVector2Array([tl, bw - d * 6.0, bl]), edge, 5, true)
		line(tl, tip - d * 4.0, Color("faf5e8"), 1.5)
		line(bl, tip - d * 4.0, Color("faf5e8"), 1.5)
		if battle != null and battle.ballista_cd <= 0.0:
			polygon([tip + d * 17.0, tip + nrm * 3.0 - d * 2.0, tip - nrm * 3.0 - d * 2.0], RUST)
		if battle != null and battle.buffs.get("bow", 0) > 0:
			cv.draw_circle(piv + d * 10.0, 36.0 + sin(clock * 10.0) * 3.0, Color(1.0, 0.8, 0.3, 0.22))
	else:
		# cinder keep: spikes, hanging chains, brazier fire
		polygon([Vector2(-74, -185), Vector2(-94, -217), Vector2(-53, -181)], edge)
		polygon([Vector2(15, -180), Vector2(53, -217), Vector2(44, -179)], edge)
		for k in 4:
			polygon([Vector2(-65 + k * 26, -180), Vector2(-60 + k * 26, -198), Vector2(-52 + k * 26, -180)], edge)
		var fl2 = sin(clock * 9.0) * 3.0
		polygon([Vector2(-34, -181), Vector2(-26 + fl2, -212), Vector2(-14, -181)], RUST)
		polygon([Vector2(-30, -181), Vector2(-25 + fl2, -203), Vector2(-18, -181)], Color("ff9a4d"))
		cv.draw_circle(Vector2(-13, -126), 8.0, edge)
		cv.draw_circle(Vector2(-13, -126), 5.5, al(Color("ff7a3d"), 0.8))
		cv.draw_circle(Vector2(-13, -126), 2.4, edge)
	cv.draw_set_transform(Vector2.ZERO)
