extends SceneTree
## Renders art inspection sheets into builds/art-*.png (run NOT headless):
##   godot --path . --script tests/art_sheets.gd [-- units anim tiers heroes cards shots fx boss]
## With no sheet names it renders everything. Poses are frozen explicitly (art.manual_time + pose dicts),
## so the sheets are reproducible frame by frame.
const Content = preload("res://scripts/content.gd")
const Profile = preload("res://scripts/profile.gd")
const Battle = preload("res://scripts/battle.gd")
const Art = preload("res://scripts/art.gd")
var art
var labels: Array = []
var which: Array = []
var perf_rank = 0

func _initialize():
	call_deferred("run")

func grab() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func save(img: Image, n: String):
	img.save_png("res://builds/art-" + n + ".png")
	print("wrote builds/art-", n, ".png")

func label(text: String, pos: Vector2, size: int = 12, col: Color = Color("292f2d")):
	var l = Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	root.add_child(l)
	labels.append(l)

func clear_labels():
	for l in labels:
		l.queue_free()
	labels.clear()

func wants(n: String) -> bool:
	return which.is_empty() or n in which

func kind_of(role: int) -> String:
	return Content.ROLES[role][1]

func pose(d: Dictionary = {}) -> Dictionary:
	var p = {"sw": 0.0, "tm": 1.3, "mv": 0.0, "ph": 0.0, "charge": 0.0, "swing": 0.0, "rec": 0.0, "hitf": 0.0}
	p.merge(d, true)
	return p

var POSES = {
	"idle": {},
	"walk A": {"mv": 1.0, "ph": 0.7},
	"walk B": {"mv": 1.0, "ph": 2.3},
	"anticipate": {"sw": -1.0, "charge": 1.0},
	"strike": {"sw": 0.85, "swing": 1.0},
	"recover": {"sw": 0.35, "rec": 0.45},
	"hit": {"hitf": 1.0, "flash": 0.7},
	"death": {"hitf": 1.0, "rot": -1.2, "sy": 0.75, "sx": 1.2, "fade": 0.6},
	"spawn": {"sy": 0.55, "sx": 1.3, "fade": 0.5},
}

func setup_sheet():
	art.screen = "sheet"
	art.portraits = []
	art.queue_redraw()

func run():
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	which = Array(OS.get_cmdline_user_args())
	for w in which:
		if w.begins_with("rank:"): perf_rank = int(w.substr(5))
	art = Art.new()
	art.manual_time = true
	art.z_index = 1
	root.add_child(art)
	if wants("units"): await sheet_units()
	if wants("anim"): await sheet_anim()
	if wants("big"): await sheet_big()
	if wants("tiers"): await sheet_tiers()
	if wants("heroes"): await sheet_heroes()
	if wants("cards"): await sheet_cards()
	if wants("shots"): await sheet_shots()
	if wants("fx"): await sheet_fx([])
	for w in which:
		if w.begins_with("fxone:"): await sheet_fx([w.substr(6)])
	if wants("boss"): await sheet_boss()
	if wants("perf"): await sheet_perf()
	if wants("crowd"): await sheet_crowd()
	if wants("perfk"): await sheet_perf_kinds()
	for w in which:
		if w.begins_with("perfr:"):
			var pr = w.split(":")
			await sheet_perf_rank(int(pr[1]), int(pr[2]) if pr.size() > 2 else 45)
	if wants("live"): await sheet_live()
	for w in which:
		if w.begins_with("zoom:"): await sheet_zoom(w.substr(5))
	for w in which:
		if w.begins_with("tierkit:"):
			if w == "tierkit:all":
				for rr in 16: await sheet_tierkit(str(rr))
			else: await sheet_tierkit(w.substr(8))
		if w == "tierdiff": await sheet_tierdiff()
		if w == "heights": await sheet_heights()
		if w == "spans": await sheet_spans()
		if w.begins_with("tierfield:"):
			if w == "tierfield:all":
				for rr in 16: await sheet_tierfield(str(rr))
			else: await sheet_tierfield(w.substr(10))
		if w.begins_with("evolve:"):
			if w == "evolve:all":
				for rr in 16: await sheet_evolve(str(rr))
			else: await sheet_evolve(w.substr(7))
	await process_frame
	quit()

# ---- every class, both teams -------------------------------------------------------------------
func sheet_units():
	setup_sheet()
	var rows = [[0, 0], [8, 0], [0, 1], [8, 1]]
	for r in rows.size():
		for i in 8:
			var role = rows[r][0] + i
			var team = rows[r][1]
			var pos = Vector2(80 + i * 160, 150 + r * 170)
			art.portraits.append({"pos": pos, "kind": kind_of(role), "scale": 1.0, "team": team, "shadow": true, "pose": pose({"tm": 1.0 + role * 0.3})})
			label(Content.ROLES[role][0] + (" (enemy)" if team else ""), pos + Vector2(-50, 6), 12)
	var img = await grab()
	save(img, "units")
	clear_labels()

# ---- animation frames: 8 humanoid + 8 other classes, 9 frames each ----------------------------------
func sheet_anim():
	for half in 2:
		setup_sheet()
		var names = POSES.keys()
		for r in 8:
			var role = half * 8 + r
			for c in names.size():
				var pos = Vector2(78 + c * 138, 98 + r * 88)
				var p = pose(POSES[names[c]])
				art.portraits.append({"pos": pos, "kind": kind_of(role), "scale": 0.72, "team": 0 if (c + r) % 3 != 2 else 1, "pose": p})
			label(Content.ROLES[role][0], Vector2(2, 92 + r * 88), 11)
		for c in names.size():
			label(names[c], Vector2(40 + c * 138, 2), 11)
		var img = await grab()
		save(img, "anim-%d" % (half + 1))
		clear_labels()

# ---- evolution design sheets: one class, all five tiers, both factions (args: tierkit:<role index or kind>) --------
# Writes builds/tiers/<kind>-large.png (5 tiers x 2 factions, big), -small.png (battlefield / HUD card / armory seat /
# crowd LOD 1 and 2 sizes) and -anim-league.png / -anim-cinder.png (every tier in every animation state).
const TIER_NAMES = ["Recruit", "Veteran", "Elite", "Royal", "Mythic"]

func save_tier(img: Image, name: String):
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://builds/tiers"))
	img.save_png("res://builds/tiers/" + name + ".png")
	print("wrote builds/tiers/", name, ".png")

func role_of(arg: String) -> int:
	if arg.is_valid_int(): return int(arg)
	for i in Content.ROLES.size():
		if Content.ROLES[i][1] == arg: return i
	return 0

func tier_scale(rank: int) -> float:
	return 1.0 + rank * 0.06

func sheet_tierkit(arg: String):
	var role = role_of(arg)
	var kind = kind_of(role)
	# large
	setup_sheet()
	for team in 2:
		for rank in 5:
			var pos = Vector2(128 + rank * 256, 330 + team * 360)
			art.portraits.append({"pos": pos, "kind": kind, "scale": 1.75 * tier_scale(rank), "team": team, "rank": rank, "shadow": true, "pose": pose({"tm": 1.3})})
			label("%d %s" % [rank + 1, TIER_NAMES[rank]], pos + Vector2(-34, 10), 13)
	label(Content.ROLES[role][0] + "  (League above, Cinder Host below)", Vector2(6, 2), 14)
	save_tier(await grab(), kind + "-large")
	clear_labels()
	# small: battlefield size, HUD card size, armory seat size, crowd lod
	setup_sheet()
	for team in 2:
		for rank in 5:
			var x = 66 + rank * 126 + team * 640
			art.portraits.append({"pos": Vector2(x, 140), "kind": kind, "scale": tier_scale(rank), "team": team, "rank": rank, "shadow": true, "pose": pose({"tm": 1.3})})
			var bg = ColorRect.new()
			bg.color = Color("faf6ec")
			bg.position = Vector2(x - 40, 168)
			bg.size = Vector2(80, 96)
			root.add_child(bg)
			labels.append(bg)
			art.portraits.append({"pos": Vector2(x, 252), "kind": kind, "scale": 0.62, "team": team, "rank": rank, "pose": pose({"tm": 1.3})})
			art.portraits.append({"pos": Vector2(x, 420), "kind": kind, "scale": 1.05, "team": team, "rank": rank, "pose": pose({"tm": 1.3})})
			art.portraits.append({"pos": Vector2(x, 560), "kind": kind, "scale": tier_scale(rank), "team": team, "rank": rank, "pose": pose({"tm": 1.3, "lod": 1})})
			art.portraits.append({"pos": Vector2(x, 690), "kind": kind, "scale": tier_scale(rank), "team": team, "rank": rank, "pose": pose({"tm": 1.3, "lod": 2})})
	label("battlefield 1.0x | HUD card 0.62 | armory 1.05 | crowd LOD1 | crowd LOD2   (League left, Cinder right)", Vector2(6, 2), 13)
	save_tier(await grab(), kind + "-small")
	clear_labels()
	# animation states, per faction
	for team in 2:
		setup_sheet()
		var names = POSES.keys()
		for rank in 5:
			for cidx in names.size():
				var pos = Vector2(74 + cidx * 140, 120 + rank * 138)
				art.portraits.append({"pos": pos, "kind": kind, "scale": 0.78 * tier_scale(rank), "team": team, "rank": rank, "pose": pose(POSES[names[cidx]])})
			label("%d %s" % [rank + 1, TIER_NAMES[rank]], Vector2(2, 124 + rank * 138), 11)
		for cidx in names.size():
			label(names[cidx], Vector2(40 + cidx * 140, 2), 11)
		save_tier(await grab(), kind + ("-anim-league" if team == 0 else "-anim-cinder"))
		clear_labels()

# ---- the armory's next-tier preview and the Evolve reveal (args: evolve:<role index or kind>) -----------------------------------
# Writes builds/tiers/<kind>-evolve.png: the Units slip at tier 2 (the "Now / Next" look strip) and five frames of the reveal
# (before the flash, at the swap, just after, mid-settle, settled).
func sheet_evolve(arg: String):
	var role = role_of(arg)
	var kind = kind_of(role)
	art.visible = false
	var game = load("res://scenes/main.tscn").instantiate()
	game.profile.path = "user://art_sheet_game.json"
	game.profile.data = game.profile.defaults()
	game.profile.data.tutorial_seen = true
	game.profile.data["hero_tutorial_seen"] = true
	game.profile.data.gold = 99999
	game.profile.data.ranks[role] = 1
	root.add_child(game)
	await process_frame
	game.tab = "UNITS"
	game.page = role / 8
	game.selected_role = role
	game.show_armory()
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	var shots: Array = [root.get_texture().get_image().get_region(Rect2i(886, 140, 340, 556))]
	game.army.evolve(role)
	var t_prev = 0.0
	for t in [0.55, 0.95, 1.2, 1.7, 2.6]:
		await create_timer(t - t_prev).timeout
		t_prev = t
		await RenderingServer.frame_post_draw
		shots.append(root.get_texture().get_image().get_region(Rect2i(330, 60, 620, 600)))
	var sheet = Image.create(1280, 640, false, Image.FORMAT_RGBA8)
	for i in shots.size():
		var im: Image = shots[i]
		if i == 0:
			sheet.blit_rect(im, Rect2i(0, 0, im.get_width(), im.get_height()), Vector2i(0, 4))
			continue
		im.resize(im.get_width() / 2, im.get_height() / 2, Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(im, Rect2i(0, 0, im.get_width(), im.get_height()), Vector2i(344 + ((i - 1) % 3) * 312, ((i - 1) / 3) * 316))
	save_tier(sheet, kind + "-evolve")
	game.queue_free()
	await process_frame
	art.visible = true

# ---- how different are adjacent tiers? (arg: tierdiff) -----------------------------------------------------------------------
# Renders every class at every tier at HUD card size (0.62) and at crowd LOD 2, and prints the share of the figure's pixels that
# differ between neighbouring tiers (colour distance > 0.1). Low numbers are the "same figure with trinkets" problem.
func sheet_tierdiff():
	var worst = 100.0
	var worst_name = ""
	for lod in [0, 2]:
		for team in 2:
			setup_sheet()
			for role in 16:
				for rank in 5:
					art.portraits.append({"pos": Vector2(role * 80 + 40, rank * 130 + 112), "kind": kind_of(role), "scale": 0.62 if lod == 0 else 1.0, "team": team, "rank": rank, "pose": pose({"tm": 1.3, "lod": lod})})
			var img = await grab()
			for role in 16:
				var out = []
				for rank in 4:
					var a = img.get_region(Rect2i(role * 80, rank * 130, 80, 130))
					var b = img.get_region(Rect2i(role * 80, (rank + 1) * 130, 80, 130))
					var diff = 0
					var ink = 0
					var bg = a.get_pixel(1, 1)
					for y in 130:
						for x in 80:
							var pa = a.get_pixel(x, y)
							var pb = b.get_pixel(x, y)
							if absf(pa.r - bg.r) + absf(pa.g - bg.g) + absf(pa.b - bg.b) > 0.1 or absf(pb.r - bg.r) + absf(pb.g - bg.g) + absf(pb.b - bg.b) > 0.1:
								ink += 1
								if absf(pa.r - pb.r) + absf(pa.g - pb.g) + absf(pa.b - pb.b) > 0.1: diff += 1
					var pct = 100.0 * diff / maxf(1.0, ink)
					out.append("%4.1f" % pct)
					if pct < worst:
						worst = pct
						worst_name = "%s %s lod%d tier %d->%d" % [kind_of(role), "cinder" if team else "league", lod, rank + 1, rank + 2]
				print("TIERDIFF %-8s %-6s lod%d  1>2 %s  2>3 %s  3>4 %s  4>5 %s" % [kind_of(role), "cinder" if team else "league", lod, out[0], out[1], out[2], out[3]])
	print("TIERDIFF least different neighbours: ", worst_name, " (", "%.1f" % worst, "% of figure pixels)")

# ---- tiers on the real battlefield backdrops (arg: tierfield:<role or kind>) ----------------------------------------------------
# Writes builds/tiers/<kind>-field.png: five League tiers facing five Cinder tiers over four region palettes (light paper, ember,
# frost, ruin), at the in-game scale, so decoration is judged on the real light backdrops and not the dark inspection sheet.
func sheet_tierfield(arg: String):
	var role = role_of(arg)
	var sheet = Image.create(1280, 720, false, Image.FORMAT_RGBA8)
	var i = 0
	for region in [0, 2, 3, 6]:
		var p = Profile.new("user://art_sheet_profile.json")
		p.data = p.defaults()
		var b = Battle.new(p, "Campaign", Content.region_first(region), 11)
		b.time = 10.0
		b.units.clear()
		var yy = 0.0
		for rank in 5:
			var u = b.add_unit(Content.unit(role, rank), 0, 90 + rank * 125)
			u.born = -5.0
			yy = u.y
			var e = b.add_unit(Content.unit(role, rank), 1, 1190 - rank * 125)
			e.born = -5.0
		art.manual_time = true
		art.rt = 10.0
		art.battle = b
		art.portraits = []
		art.screen = "battle"
		art.camera_x = 0.0
		art.queue_redraw()
		var img = await grab()
		var band = img.get_region(Rect2i(0, int(yy) - 175, 1280, 180))
		sheet.blit_rect(band, Rect2i(0, 0, 1280, 180), Vector2i(0, i * 180))
		i += 1
	save_tier(sheet, kind_of(role) + "-field")

# ---- how tall is every class at every tier? (arg: heights) ------------------------------------------------------------------------
# Measures the topmost drawn pixel above the feet (unscaled px) over idle / walk / anticipate / strike, both factions, and prints
# the table that art.gd's UNIT_TIER_TOP holds (the HP bar, rank marks and portrait framing read it).
func sheet_heights():
	var top = {}
	for pose_name in ["idle", "walk A", "anticipate", "strike"]:
		for team in 2:
			for half in 2:
				for group in 2:
					setup_sheet()
					var ranks = [0, 1, 2] if group == 0 else [3, 4]
					for ri in ranks.size():
						for col in 8:
							var role = half * 8 + col
							art.portraits.append({"pos": Vector2(col * 160 + 80, ri * 240 + 220), "kind": kind_of(role), "scale": 1.0, "team": team, "rank": ranks[ri], "pose": pose(POSES[pose_name])})
					var img = await grab()
					for ri in ranks.size():
						for col in 8:
							var role = half * 8 + col
							var bg = img.get_pixel(col * 160 + 2, ri * 240 + 2)
							var found = -1
							for y in range(ri * 240, ri * 240 + 220):
								for x in range(col * 160 + 6, col * 160 + 154):
									if col == 0 and x >= 136 and x <= 144: continue
									var px = img.get_pixel(x, y)
									if absf(px.r - bg.r) + absf(px.g - bg.g) + absf(px.b - bg.b) > 0.2:
										found = y
										break
								if found >= 0: break
							var h = (ri * 240 + 220 - found) if found >= 0 else 0
							var key = kind_of(role)
							if not top.has(key): top[key] = [0, 0, 0, 0, 0]
							top[key][ranks[ri]] = maxi(top[key][ranks[ri]], h)
	for key in top:
		print("TOPS ", key, " ", top[key])

# ---- how wide is every class? (arg: spans) ----------------------------------------------------------------------------------------
# Measures the drawn width (both sides of the feet, unscaled px) over idle / anticipate / strike, both factions and all tiers; prints
# the SPAN table of scripts/ui/evolve_reveal.gd (portrait fitting).
func sheet_spans():
	for role in 16:
		var lo = 0
		var hi = 0
		for pose_name in ["idle"]:
			for team in 2:
				setup_sheet()
				for rank in 5:
					art.portraits.append({"pos": Vector2(rank * 256 + 128, 400), "kind": kind_of(role), "scale": 1.0, "team": team, "rank": rank, "pose": pose(POSES[pose_name])})
				var img = await grab()
				for rank in 5:
					var bg = img.get_pixel(rank * 256 + 3, 3)
					for y in range(150, 400):
						for x in range(rank * 256 + 4, rank * 256 + 252):
							if rank == 0 and x >= 136 and x <= 144: continue
							var px = img.get_pixel(x, y)
							if absf(px.r - bg.r) + absf(px.g - bg.g) + absf(px.b - bg.b) > 0.25:
								var dx = x - (rank * 256 + 128)
								lo = mini(lo, dx)
								hi = maxi(hi, dx)
		print("SPANS %s %d %d total %d" % [kind_of(role), -lo, hi, hi - lo])

# ---- tiers 0-4, both factions ---------------------------------------------------------------------
func sheet_tiers():
	setup_sheet()
	var roles = [0, 2, 10, 11, 14, 15]
	for r in roles.size():
		for rank in 5:
			var p1 = Vector2(60 + rank * 104, 112 + r * 114)
			var p2 = Vector2(700 + rank * 104, 112 + r * 114)
			art.portraits.append({"pos": p1, "kind": kind_of(roles[r]), "scale": 0.8 + rank * 0.05, "team": 0, "rank": rank, "shadow": true, "pose": pose()})
			art.portraits.append({"pos": p2, "kind": kind_of(roles[r]), "scale": 0.8 + rank * 0.05, "team": 1, "rank": rank, "shadow": true, "pose": pose()})
		label(Content.ROLES[roles[r]][0], Vector2(2, 96 + r * 114), 11)
	var img = await grab()
	save(img, "tiers")
	clear_labels()

# ---- heroes: 6 poses each ---------------------------------------------------------------------
func sheet_heroes():
	setup_sheet()
	var names = ["idle", "walk A", "anticipate", "strike", "recover", "hit"]
	for h in 6:
		for c in names.size():
			var pos = Vector2(110 + c * 205, 120 + h * 118)
			art.portraits.append({"pos": pos, "kind": Content.HEROES[h][2], "scale": 1.05, "hero": true, "hero_id": h, "shadow": true, "pose": pose(POSES[names[c]])})
		label(Content.HEROES[h][0] + " " + Content.HEROES[h][1], Vector2(2, 100 + h * 118), 11)
	for c in names.size():
		label(names[c], Vector2(90 + c * 205, 2), 11)
	var img = await grab()
	save(img, "heroes")
	clear_labels()

# ---- cards at the real in-game scale, magnified 2x ------------------------------------------------
func sheet_cards():
	setup_sheet()
	for i in 16:
		var x = 12 + (i % 8) * 156
		var y = 12 + (i / 8) * 110
		var bg = ColorRect.new()
		bg.color = Color("faf6ec")
		bg.position = Vector2(x, y)
		bg.size = Vector2(110, 96)
		root.add_child(bg)
		labels.append(bg)
		art.portraits.append({"pos": Vector2(x + 23, y + 62), "kind": kind_of(i), "scale": 0.48, "team": 0, "pose": pose({"tm": 1.0 + i})})
		art.portraits.append({"pos": Vector2(x + 82, y + 62), "kind": kind_of(i), "scale": 0.48, "team": 1, "rank": 3, "pose": pose({"tm": 1.0 + i})})
	for h in 6:
		var x = 12 + h * 156
		var y = 240
		var bg = ColorRect.new()
		bg.color = Color("faf6ec")
		bg.position = Vector2(x, y)
		bg.size = Vector2(130, 110)
		root.add_child(bg)
		labels.append(bg)
		art.portraits.append({"pos": Vector2(x + 40, y + 96), "kind": Content.HEROES[h][2], "scale": 1.1, "hero": true, "hero_id": h, "pose": pose()})
		art.portraits.append({"pos": Vector2(x + 100, y + 80), "kind": Content.HEROES[h][2], "scale": 0.48, "hero": true, "hero_id": h, "pose": pose()})
	var img = await grab()
	var crop = img.get_region(Rect2i(0, 0, 1280, 360))
	save(crop, "cards")
	var big = img.get_region(Rect2i(0, 0, 640, 360))
	big.resize(1280, 720, Image.INTERPOLATE_NEAREST)
	save(big, "cards-zoom-left")
	var big2 = img.get_region(Rect2i(640, 0, 640, 360))
	big2.resize(1280, 720, Image.INTERPOLATE_NEAREST)
	save(big2, "cards-zoom-right")
	clear_labels()

# ---- battle harness -------------------------------------------------------------------------------
func make_battle(hero_id: int = 0, army: bool = true):
	var p = Profile.new("user://art_sheet_profile.json")
	p.data = p.defaults()
	p.data.hero = hero_id
	var b = Battle.new(p, "Quick", 1, 11)
	b.time = 10.0
	if army:
		var roles = [0, 3, 2, 10]
		for i in roles.size():
			var u = b.add_unit(Content.unit(roles[i], i % 3), 0, 300 + i * 110)
			u.born = -5.0
		var eroles = [1, 7, 14, 8]
		for i in eroles.size():
			var u = b.add_unit(Content.unit(eroles[i], i % 3), 1, 780 + i * 100)
			u.born = -5.0
	art.manual_time = true
	art.rt = 10.0
	art.battle = b
	art.portraits = []
	art.screen = "battle"
	art.camera_x = 0.0
	art.aim_x = 700.0
	return b

func sheet_shots():
	var b = make_battle(0, false)
	var kinds = ["bow", "wings", "staff", "star", "bomb", "robot", "dragon", "angel", "medic", "siege", "ballista", "blade"]
	b.shots.clear()
	for k in kinds.size():
		var fly = Battle.FLY_TIME.get(kinds[k], 0.25)
		for team in 2:
			var col = k % 6
			var row = k / 6
			var x0 = 30 + col * 205
			var y0 = 210 + row * 150 + team * 70
			var from = Vector2(x0, y0) if team == 0 else Vector2(x0 + 140, y0)
			var to = Vector2(x0 + 140, y0 + 30) if team == 0 else Vector2(x0, y0 + 30)
			if kinds[k] == "ballista":
				if team == 1: continue
			b.shots.append({"from": from, "to": to, "team": team, "kind": kinds[k], "life": 0.14 + fly - fly * 0.55, "fly": fly})
			# impact frame right of the flight, same row
	art.queue_redraw()
	var img = await grab()
	save(img.get_region(Rect2i(0, 130, 1280, 400)), "shots-flight")
	b.shots.clear()
	for k in kinds.size():
		var fly = Battle.FLY_TIME.get(kinds[k], 0.25)
		for team in 2:
			var col = k % 6
			var row = k / 6
			var x0 = 30 + col * 205
			var y0 = 210 + row * 150 + team * 70
			if team == 1 and kinds[k] == "ballista": continue
			b.shots.append({"from": Vector2(x0, y0), "to": Vector2(x0 + 140, y0 + 30), "team": team, "kind": kinds[k], "life": 0.14 - 0.06, "fly": fly})
	art.queue_redraw()
	var img2 = await grab()
	save(img2.get_region(Rect2i(0, 130, 1280, 400)), "shots-impact")

const FX_T = {"meteor": 0.5, "comet": 0.5, "freeze": 0.4, "chain": 0.2, "hero1": 0.35, "boom": 0.3, "burst": 0.3, "slam": 0.3, "stasis": 0.5, "revive": 0.4, "quake": 0.35}

func sheet_fx(only: Array):
	var kinds = only if not only.is_empty() else ["meteor", "heal", "freeze", "rally", "chain", "guard", "push", "summon", "air", "quake", "drain", "haste", "poison", "repair", "bow", "power", "stasis", "comet", "revive", "mana", "boom", "burst", "slam", "hero0", "hero1", "hero2", "hero3", "hero4", "hero5", "heal1"]
	var tiles = []
	var idx = 0
	var sheet_no = 1
	var sheet = Image.create(1280, 645, false, Image.FORMAT_RGBA8)
	var in_sheet = 0
	for kind in kinds:
		var hid = 0
		if kind.begins_with("hero"): hid = int(kind.substr(4))
		var b = make_battle(hid, true)
		var heroed = b.deploy_hero()
		var h = b.hero_unit()
		if not h.is_empty(): h.x = 420
		var pts = []
		var epts = []
		for u in b.units:
			if u.team == 1:
				epts.append(Vector2(u.x, u.y))
		b.buffs = {"guard": 5.0, "rally": 5.0, "power": 5.0, "haste": 5.0, "stasis": 0.0}
		if kind == "stasis": b.buffs.stasis = 3.0
		if kind in ["poison"]:
			for u in b.units:
				if u.team == 1: u.poison = 5.0
		if kind in ["freeze", "hero2"]:
			for u in b.units:
				if u.team == 1: u.slow = 5.0
		var k2 = kind
		var extra = {"pts": epts, "from_x": 200.0}
		var x = 700.0
		if kind == "heal1":
			k2 = "heal"
			extra = {}
		if kind in ["hero0", "hero2", "hero3", "hero4", "hero5"]:
			x = 420.0
		if kind == "comet": x = 2220.0 - 1080.0
		b.effects.clear()
		var life = b.FX_LIFE.get(k2, 0.55)
		var t = FX_T.get(kind, 0.35)
		var e = {"x": x, "y": 435.0, "kind": k2, "color": Color("da6b43"), "life": life * (1.0 - t), "max": life}
		e.merge(extra, true)
		if kind == "comet": art.camera_x = 1080.0
		if kind == "slam": e.x = 620.0
		if kind == "burst": e.s = 1.4
		b.effects.append(e)
		art.queue_redraw()
		var img = await grab()
		print("  fx ", kind, " draw ", art.last_draw_usec, " us")
		if not only.is_empty():
			save(img.get_region(Rect2i(0, 100, 1280, 480)), "fx-" + kind)
			continue
		var tile = img.get_region(Rect2i(0, 130, 1280, 430))
		tile.resize(640, 215, Image.INTERPOLATE_BILINEAR)
		var col = in_sheet % 2
		var row = in_sheet / 2
		sheet.blit_rect(tile, Rect2i(0, 0, 640, 215), Vector2i(col * 640, row * 215))
		var tag = kind
		in_sheet += 1
		tiles.append(tag)
		if in_sheet == 6 or kind == kinds[kinds.size() - 1]:
			save(sheet, "fx-%d" % sheet_no)
			print("  fx sheet ", sheet_no, ": ", tiles)
			tiles = []
			sheet_no += 1
			in_sheet = 0
			sheet = Image.create(1280, 645, false, Image.FORMAT_RGBA8)

func sheet_boss():
	var sheet = Image.create(1280, 645, false, Image.FORMAT_RGBA8)
	var states = [["shield", 0.0, false], ["windup", 0.0, false], ["slam", 0.0, false], ["exposed", 0.0, false], ["windup low_fx", 0.0, true], ["exposed low_fx", 0.0, true]]
	var i = 0
	for st in states:
		var b = make_battle(0, false)
		for n in 4:
			var u = b.add_unit(Content.unit(n, 1), 0, 760 + n * 62)
			u.born = -5.0
		b.deploy_hero()
		b.hero_unit().x = 700
		b.spawn_gatekeeper()
		var boss = b.gatekeeper()
		boss.born = -5.0
		boss.x = 1030
		var name = st[0]
		if name.begins_with("shield"):
			boss.phase = "shield"
			boss.phase_time = 1.5
		elif name.begins_with("windup"):
			boss.phase = "windup"
			boss.attacking = true
			boss.phase_time = 0.5
			boss.slam_x = 960
		elif name == "slam":
			boss.phase = "exposed"
			boss.phase_time = 3.9
			boss.slam_x = 960
			boss.slam_t = 9.92
		else:
			boss.phase = "exposed"
			boss.phase_time = 2.0
			boss.slam_x = 960
			boss.slam_t = 8.0
		art.low_fx = st[2]
		art.queue_redraw()
		var img = await grab()
		var tile = img.get_region(Rect2i(250, 160, 1030, 400))
		tile.resize(640, 248, Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(tile, Rect2i(0, 0, 640, 215), Vector2i((i % 2) * 640, (i / 2) * 215))
		i += 1
	art.low_fx = false
	save(sheet, "boss")

# ---- close-up pairs (friendly + enemy) at 1.6x for design review ------------------------------------
func sheet_big():
	for half in 2:
		setup_sheet()
		for i in 8:
			var role = half * 8 + i
			var col = i % 4
			var row = i / 4
			var x = 90 + col * 315
			var y = 300 + row * 330
			art.portraits.append({"pos": Vector2(x, y), "kind": kind_of(role), "scale": 1.6, "team": 0, "shadow": true, "pose": pose({"tm": 1.0 + role * 0.3})})
			art.portraits.append({"pos": Vector2(x + 150, y), "kind": kind_of(role), "scale": 1.6, "team": 1, "shadow": true, "pose": pose({"tm": 1.0 + role * 0.3})})
			label(Content.ROLES[role][0], Vector2(x - 40, y + 10), 13)
		var img = await grab()
		save(img, "big-%d" % (half + 1))
		clear_labels()

# ---- performance: 90 units on screen, mixed classes; prints average draw-call issue time -----------------
func sheet_perf():
	var b = make_battle(0, false)
	for i in 45:
		var u = b.add_unit(Content.unit(i % 16, i % 5), 0, 200 + i * 20)
		u.born = -5.0
		u.attacking = i % 3 == 0
		u.mv = 1.0 if i % 3 != 0 else 0.0
		var e = b.add_unit(Content.unit((i * 7) % 16, i % 5), 1, 900 + i * 20)
		e.born = -5.0
		e.mv = 1.0
	art.manual_time = false
	art.camera_x = 400.0
	var total = 0
	var worst = 0
	var n = 0
	for f in 150:
		await process_frame
		if f > 20:
			total += art.last_draw_usec
			worst = maxi(worst, art.last_draw_usec)
			n += 1
	print("PERF: 90 units, avg draw-call issue %.2f ms, worst %.2f ms, units drawn on screen ~%d" % [total / float(n) / 1000.0, worst / 1000.0, b.units.size()])
	art.manual_time = true

# ---- performance by tier: n units of mixed classes all at one tier, spread over the screen (arg perfr:<rank>[:<n>]) ----
func sheet_perf_rank(rank: int, n: int):
	var b = make_battle(0, false)
	for i in n:
		var team = i % 2
		var u = b.add_unit(Content.unit((i * 5 + team) % 16, rank), team, 60 + i * (1160.0 / n))
		u.born = -5.0
		u.mv = 1.0 if i % 3 != 0 else 0.0
		u.attacking = i % 3 == 0
	art.manual_time = false
	art.camera_x = 0.0
	var total = 0
	var worst = 0
	var cnt = 0
	for f in 160:
		await process_frame
		if f > 30:
			total += art.last_draw_usec
			worst = maxi(worst, art.last_draw_usec)
			cnt += 1
	print("PERFR tier %d, %d units: avg draw-call issue %.2f ms, worst %.2f ms, lod %d" % [rank + 1, n, total / float(cnt) / 1000.0, worst / 1000.0, art._lod])
	art.manual_time = true

func sheet_perf_kinds():
	var b = make_battle(0, false)
	art.manual_time = false
	art.camera_x = 0.0
	var base = 0
	for f in 40:
		await process_frame
		if f > 10: base += art.last_draw_usec
	base = base / 29
	print("PERF base (no units) %.2f ms" % [base / 1000.0])
	for role in 16:
		b.units.clear()
		for i in 30:
			var u = b.add_unit(Content.unit(role, perf_rank), 0, 100 + i * 36)
			u.born = -5.0
			u.mv = 1.0
		var total = 0
		art.cv.ear_calls = 0
		for f in 30:
			await process_frame
			if f > 8: total += art.last_draw_usec
		var per = (total / 21.0 - base) / 30.0
		print("PERF %-12s %.0f us/unit, %.1f ear-clipped polygons per unit per frame" % [Content.ROLES[role][0], per, art.cv.ear_calls / 30.0 / 30.0])
	for h in 6:
		b.units.clear()
		for i in 30:
			var u = b.add_unit(Content.hero(h, 1, {}), 0, 100 + i * 36)
			u.born = -5.0
			u.mv = 1.0
		var total2 = 0
		for f in 30:
			await process_frame
			if f > 8: total2 += art.last_draw_usec
		print("PERF hero%d %.0f us/unit" % [h, (total2 / 21.0 - base) / 30.0])
	art.manual_time = true

func sheet_crowd():
	var b = make_battle(0, false)
	for i in 38:
		var u = b.add_unit(Content.unit(i % 16, i % 5), 0, 140 + i * 24)
		u.born = -5.0
		u.mv = 1.0 if i % 3 else 0.0
		u.attacking = i % 3 == 0
		var e = b.add_unit(Content.unit((i * 5 + 3) % 16, i % 5), 1, 700 + i * 24)
		e.born = -5.0
		e.mv = 1.0 if i % 3 else 0.0
	art.camera_x = 300.0
	art.rt = 10.0
	art.queue_redraw()
	var img = await grab()
	save(img, "crowd")

# ---- one figure, magnified 5x (arg: zoom:<role index or hero id as h<N>>) -------------------------------
func sheet_zoom(arg: String):
	setup_sheet()
	var kind = "blade"
	var entry = {"pos": Vector2(300, 640), "scale": 5.0, "team": 0, "pose": pose()}
	if arg.begins_with("h"):
		var h = int(arg.substr(1))
		entry.kind = Content.HEROES[h][2]
		entry.hero = true
		entry.hero_id = h
	else:
		entry.kind = kind_of(int(arg))
	art.portraits.append(entry)
	var e2 = entry.duplicate()
	e2.pos = Vector2(900, 640)
	e2.team = 1
	art.portraits.append(e2)
	var img = await grab()
	save(img, "zoom-" + arg)

# ---- live simulation frames: real Battle.update steps, art time locked to battle time -------------------
func sheet_live():
	var b = make_battle(0, false)
	b.units.clear()
	b.time = 0.0
	b.hero_cooldown = 0.0
	var setups = [[0, 700], [1, 668], [3, 735], [2, 640], [10, 600]]
	for s in setups:
		var u = b.add_unit(Content.unit(s[0], 0), 0, s[1])
		u.born = -1.0
	var esetups = [[0, 760], [5, 800], [14, 836], [8, 790]]
	for s in esetups:
		var u = b.add_unit(Content.unit(s[0], 0), 1, s[1])
		u.born = -1.0
		u.hp = minf(u.hp, 60.0)
		u.hp_max = u.hp
	# a late arrival shows the spawn pop
	var late = b.add_unit(Content.unit(4, 1), 0, 580)
	late.born = 0.5
	art.camera_x = 440.0
	art.manual_time = true
	var plan = [[1, 5, 9, 13, 17, 21], [28, 36, 44, 52, 64, 80], [96, 112, 128, 150, 170, 190]]
	var step = 0
	for sheet_i in plan.size():
		var sheet = Image.create(1280, 690, false, Image.FORMAT_RGBA8)
		for k in plan[sheet_i].size():
			while step < plan[sheet_i][k]:
				b.update(1.0 / 30.0)
				step += 1
			art.rt = b.time
			art.queue_redraw()
			var img = await grab()
			var tile = img.get_region(Rect2i(0, 250, 640, 230))
			sheet.blit_rect(tile, Rect2i(0, 0, 640, 230), Vector2i((k % 2) * 640, (k / 2) * 230))
		save(sheet, "live-%d" % (sheet_i + 1))
