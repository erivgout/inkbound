extends SceneTree
## Chronicle suite: every unit, hero, foe, structure, hazard and boss in the data has an entry (and nothing in the text refers
## to something that does not exist), discovery, persistence, old-save back-fill, and the screen (no clipped text).
##   godot --headless --path . --script tests/chronicle.gd
const Content = preload("res://scripts/content.gd")
const Campaign = preload("res://scripts/campaign_data.gd")
const Profile = preload("res://scripts/profile.gd")
const Battle = preload("res://scripts/battle.gd")
const UIT = preload("res://scripts/ui/tok.gd")
const Chronicle = preload("res://scripts/chronicle.gd")
const HeroBattle = preload("res://scripts/hero_battle.gd")
const PATH = "user://chronicle_suite.json"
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

func cleanup():
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(PATH + suffix): DirAccess.remove_absolute(PATH + suffix)

func run():
	cleanup()
	test_completeness()
	test_discovery()
	test_persistence()
	await test_screen()
	cleanup()
	print("CHRONICLE: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func test_completeness():
	var ids = Chronicle.all_ids()
	check(ids.size() == Chronicle.total() and ids.size() == Chronicle.TEXT.size(), "Every entry id has text and every text has an id (%d ids, %d texts)" % [ids.size(), Chronicle.TEXT.size()])
	for id in ids:
		check(Chronicle.TEXT.has(id), "Text for " + id)
		var t = Chronicle.TEXT.get(id, ["", "", ""])
		check(t.size() == 3 and t[0].length() > 10 and t[1].length() > 10 and t[2].length() > 10 and t[1].length() <= 230 and t[2].length() <= 230, "Entry text of %s is present and tight" % id)
	for k in Chronicle.TEXT:
		check(k in ids, "Text %s refers to something that exists" % k)
	# the game data is covered
	for i in Content.ROLES.size(): check("unit:%d" % i in ids, "unit %d" % i)
	for i in Content.HEROES.size(): check("hero:%d" % i in ids, "hero %d" % i)
	for k in Campaign.FOES:
		var structural = Campaign.FOES[k].get("structure", false) or Campaign.FOES[k].get("wagon", false)
		check(("struct:" if structural else "foe:") + k in ids, "foe/structure " + k)
	for k in Campaign.BOSSES: check("boss:" + k in ids, "boss " + k)
	check("boss:gatekeeper" in ids and "boss:blotking" in ids, "Gatekeeper and Blotted King")
	for k in HeroBattle.FOES:
		if k != "king": check("trial:" + k in ids, "Ink Trial foe " + k)
	for h in Chronicle.HAZARDS: check("hazard:" + h in ids, "hazard " + h)
	check(ids.size() == 16 + 6 + 10 + 5 + 6 + 7 + 8, "Chronicle size is 58 (got %d)" % ids.size())
	var seen = {}
	for id in ids:
		check(not seen.has(id), "Unique id " + id)
		seen[id] = true
		var info = Chronicle.info(id)
		check(info.name != "" and info.cat != "" and not info.art.is_empty(), "Entry %s has a name, category and portrait" % id)
		check(Chronicle.hint(id) != "", "Locked hint for " + id)
	# a locked hint names a place, never an ability
	check(Chronicle.hint("foe:thornback") == "Rumoured in Bramble Frontier.", "Thornback hint names its region only: " + Chronicle.hint("foe:thornback"))
	check(Chronicle.hint("boss:cinderwarlord") == "Rumoured in The Cinder Throne.", "Warlord hint")
	check(Chronicle.first_stage("hazard:tide") == 31 and Chronicle.first_stage("struct:riftgate") == 37 and Chronicle.first_stage("struct:wagon") == 20, "First appearances come from the stage data")
	for cat in Chronicle.CATS: check(Chronicle.ids(cat).size() > 0, "Category " + cat)

func test_discovery():
	var p = fresh()
	check(Chronicle.progress(p)[0] == 0, "A new profile has recorded nothing")
	Chronicle.sync_owned(p)
	check(p.chronicle_seen("unit:0") and p.chronicle_seen("unit:3") and not p.chronicle_seen("unit:15"), "Owned units are recorded, unowned are not")
	# a stage with a Thornback, briars and a nest
	var b = Battle.new(p, "Campaign", 9, 3)
	b.add_unit(Content.foe("thornback"), 1, 1500)
	b.add_unit(Content.foe("nest"), 1, 1700)
	var found = Chronicle.scan(b)
	check("foe:thornback" in found and "struct:nest" in found and "hazard:briar" in found, "Scan finds foes, structures and the hazard in play: " + str(found))
	check("chronicle" in b.events, "Discovery emits a chronicle event for the soundtrack")
	check(Chronicle.scan(b).is_empty(), "Nothing is discovered twice")
	check(not p.chronicle_seen("boss:thornmatron") and not p.chronicle_seen("foe:cinderling"), "Unmet entries stay locked")
	# a boss appears
	var bb = Battle.new(p, "Campaign", 12, 3)
	bb.time = 23.0
	bb.update(0.05)
	check("boss:thornmatron" in Chronicle.scan(bb), "A boss is recorded when it appears")
	# the hero
	b.deploy_hero()
	check("hero:%d" % int(p.data.hero) in Chronicle.scan(b), "The hero is recorded when deployed")
	# Ink Trial
	var h = Battle.new(p, "Hero", 1, 5)
	h.hero_game.spawn_foe("brute", 1300.0)
	var hf = Chronicle.scan(h)
	check("trial:brute" in hf and "hazard:redzone" in hf, "Ink Trial foes and red zones are recorded: " + str(hf))
	# Boss Rush does not name a boss the player has not met
	check(Chronicle.hint("boss:inkmaw") == "Rumoured in The Drowned Archive.", "Locked boss hint is a place")

func test_persistence():
	cleanup()
	var p = fresh()
	p.chronicle_discover("foe:slag")
	p.chronicle_discover("boss:inkmaw")
	p.chronicle_view("foe:slag")
	p.save()
	var q = Profile.new(PATH)
	check(q.chronicle_seen("foe:slag") and q.chronicle_seen("boss:inkmaw") and "foe:slag" in q.data.chronicle.viewed, "Discovery survives a save and reload")
	check(q.valid(q.data), "A save with a Chronicle is valid")
	var bad = q.data.duplicate(true)
	bad.chronicle.seen = [5]
	check(not q.valid(bad), "A malformed Chronicle is rejected")
	bad = q.data.duplicate(true)
	bad.chronicle = "x"
	check(not q.valid(bad), "A non-dictionary Chronicle is rejected")
	# an old save (no chronicle / battle_speed / rush keys) loads intact and is credited for what it did
	var old = Profile.new(PATH).defaults()
	old.erase("chronicle")
	old.erase("battle_speed")
	old.erase("rush")
	old.unlocked_stage = 20
	old.gold = 777
	old.ranks[4] = 2
	old.hero = 2
	old.hero_trial.runs[2] = 3
	old.records["Hero"] = 2
	for i in range(1, 20): old.stars[str(i)] = 2
	var f = FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	var o = Profile.new(PATH)
	check(o.data.gold == 777 and o.data.ranks[4] == 2 and o.data.unlocked_stage == 20 and o.data.stars.size() == 19, "Old save: progress intact")
	check(o.data.battle_speed == 1 and o.data.rush.best == 0 and o.data.rush.runs == 0, "Old save: new fields take their defaults")
	check(o.chronicle_seen("unit:4") and o.chronicle_seen("hero:2") and o.chronicle_seen("foe:thornback") and o.chronicle_seen("boss:pyremarshal") and o.chronicle_seen("trial:scrib") and o.chronicle_seen("boss:blotking"), "Old save: back-filled from owned units, the hero, cleared stages and Ink Trial runs")
	check(not o.chronicle_seen("boss:rimesovereign") and not o.chronicle_seen("foe:inkling"), "Old save: nothing beyond what it reached is credited")
	check(Chronicle.progress(o)[0] > 20, "Old save: the Chronicle starts well filled (%d)" % Chronicle.progress(o)[0])
	cleanup()

func test_screen():
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.profile.path = "user://chronicle_suite_ui.json"
	game.profile.data = game.profile.defaults()
	game.profile.data.tutorial_seen = true
	game.profile.data["hero_tutorial_seen"] = true
	for id in Chronicle.all_ids():
		if hash(id) % 3 != 0: game.profile.chronicle_discover(id, false)
	var worst = 0
	for cat in Chronicle.CATS:
		game.show_chronicle(cat)
		await process_frame
		check(game.screen == "chronicle", "Chronicle opens on " + cat)
		var tiles = 0
		for n in game.ui.find_children("*", "Button", true, false):
			if n.size.x >= 90 and n.size.y >= 90: tiles += 1
		check(tiles == Chronicle.ids(cat).size(), "%s shows a thumb-sized tile per entry (%d)" % [cat, tiles])
		for id in Chronicle.ids(cat):
			game.chronicle_ui.selected = id
			game.chronicle_ui.build()
			await process_frame
			for n in game.ui.find_children("*", "Label", true, false):
				if n.text == "": continue
				var gp = n.global_position
				if n.autowrap_mode != TextServer.AUTOWRAP_OFF and n.size.x > 300.0 and gp.x > 700.0:
					var h = n.get_line_count() * n.get_line_height()
					check(h <= n.size.y + 4.0, "Chronicle %s: wrapped text fits (%s: %d lines in %.0fpx)" % [id, n.text.left(14), n.get_line_count(), n.size.y])
					check(gp.y + h <= 700.0, "Chronicle %s: wrapped text stays on the page (%s ends at %.0f)" % [id, n.text.left(14), gp.y + h])
				elif gp.x > 600.0 and gp.y > 140.0:
					check(n.get_minimum_size().x <= n.size.x + 2.0 or n.clip_text, "Chronicle %s: label fits (%s)" % [id, n.text.left(14)])
			# every button's text fits its face at the size the kit would draw it (floor 13 px)
			for b in game.ui.find_children("*", "Button", true, false):
				if b.text == "": continue
				var need = UIT.font("bold").get_string_size(b.text.split("\n")[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
				check(need <= b.size.x - 12.0, "Chronicle %s: button text fits at the 13 px floor (%s)" % [id, b.text.left(16)])
			# chips and every other control stay inside the screen
			for c in game.ui.find_children("*", "Control", true, false):
				if c.size.x > 0 and c.size.y > 0 and c.get_parent() == game.ui:
					check(Rect2(0, 0, 1280, 720).grow(2).encloses(Rect2(c.global_position, c.size)) or c is Node2D or c.name.begins_with("tab_"), "Chronicle %s: %s stays on screen" % [id, c.get_class()])
	# briefing link and back
	game.profile.data.unlocked_stage = 12
	game.show_campaign()
	game.show_briefing(9)
	await process_frame
	var link = null
	for n in game.overlay.find_children("*", "Button", true, false):
		if n.text.to_lower().begins_with("chronicle"): link = n
	check(link != null, "A briefing offers the Chronicle")
	link.pressed.emit()
	await process_frame
	await process_frame
	check(game.screen == "chronicle" and game.chronicle_ui.selected == "foe:thornback" and game.chronicle_ui.back_stage == 9, "The briefing link opens the first foe of the stage")
	game.queue_free()
	await process_frame
	await create_timer(0.2).timeout
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists("user://chronicle_suite_ui.json" + suffix): DirAccess.remove_absolute("user://chronicle_suite_ui.json" + suffix)
