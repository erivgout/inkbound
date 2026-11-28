extends RefCounted
## THE CHRONICLE: the in-game codex. Everything the player can meet has an entry (player units, heroes, enemy foes,
## structures, hazards, bosses). This file is data + discovery rules only; the screen lives in chronicle_screen.gd.
##
## ENTRY IDS   "unit:<role>"  "hero:<index>"  "foe:<campaign foe key>"  "trial:<Ink Trial foe key>"  "struct:<foe key>"
##             "hazard:<name>"  "boss:<boss key | gatekeeper | blotking>"
## ADD AN ENTRY  add the thing to the game data, then add its id's text to TEXT below. tests/chronicle.gd fails until
##             every unit, hero, foe, structure, hazard and boss in the data has text, and if text names something that is gone.
## DISCOVERY   an entry unlocks the first time it is seen alive in a battle (scan), or - for units - when owned.
##             Locked entries show a silhouette and a hint that names only the REGION where it lurks (never its abilities).
const Content = preload("res://scripts/content.gd")
const Campaign = preload("res://scripts/campaign_data.gd")
const HeroBattle = preload("res://scripts/hero_battle.gd")

const CATS = ["UNITS", "HEROES", "FOES", "STRUCTURES", "HAZARDS", "BOSSES"]
const HAZARDS = ["briar", "vent", "blizzard", "tide", "raid", "marked", "redzone"]
const HAZARD_NAMES = {"briar": "Briar patches", "vent": "Ember vents", "blizzard": "Blizzards", "tide": "Tides", "raid": "Saboteur raids", "marked": "Marked ground", "redzone": "Red zones"}
const TRIAL_FOES = ["scrib", "brute", "quill", "fuse", "warden"]
## [flavour (in the voice of the chronicler), what it does, how to use it / how to counter it]
const TEXT = {
	"unit:0": ["Folded from the first page of every war, and cheerful about it.", "A quick, cheap swordfighter. Your first line of defence and your last spare coin.", "Spend them early to hold the lane while ink builds. Weak to splash and spears; never send them alone against shields."],
	"unit:1": ["Stands very still and points very firmly.", "Long reach lets it stab before swords can answer.", "Put a Bulwark in front. It struggles against archers and fast flankers like the Knifewind."],
	"unit:2": ["Prefers to be introduced to the enemy from a distance.", "Arrows that can strike flying enemies.", "Keep it behind a front line. The cheapest answer to Kite Riders and Stormwings, and brittle if reached."],
	"unit:3": ["A door with opinions.", "Armoured defender: takes 25% less damage.", "Plant it in front of the archers. Slow to kill but slow to hurt anything, so bring damage dealers behind it."],
	"unit:4": ["Ink goes in. Small, bright trouble comes out.", "Magic bursts splash everything near the target and can hit flyers.", "Superb against clumps of Scribbles and Inklings. Costly and brittle: guard it."],
	"unit:5": ["Arrives before the sound of it does.", "A fast skirmisher with a rapid attack.", "Finishes archers and mages in a blink. Falls quickly under focused fire, so strike and let it go."],
	"unit:6": ["Every army needs one cheerful person with bandages.", "Heals nearby allies instead of fighting.", "Keep it behind tough units. Pairs well with Bulwarks and Stonekin; protect it from raiders."],
	"unit:7": ["Believes every problem is a keg-shaped problem.", "Lobs explosives that splash ground troops.", "Best against dense ground columns. It cannot hit flyers, so pair it with Longbows."],
	"unit:8": ["Rides the wind and ignores the road.", "Flies above melee defenders, so only ranged and air units can answer it.", "Excellent against melee foes without anti-air. Longbows and Sunbeam shred it."],
	"unit:9": ["Clockwork courage, wound to the very last turn.", "Heavy armour and an anti-air cannon.", "A dependable anchor against ground and sky alike. Slow and costly, so protect your ink supply."],
	"unit:10": ["Charges first and reads the briefing afterwards.", "A mounted assault unit with great speed and punch.", "Run it down the lane to catch archers and casters. Brutal against ranged units, shaky against Pikemen."],
	"unit:11": ["Not a dragon. Legally.", "A flying splash attacker.", "Rains damage on clusters from above. Watch for enemy anti-air and time it with Haste."],
	"unit:12": ["Very slow. Extremely persuasive.", "Deals double damage to strongholds and shoots from far away.", "Shield it with a front line and aim it at keeps and structures. Helpless when caught."],
	"unit:13": ["A guardian drawn in gold ink. Do not smudge.", "An airborne protector with radiant bolts.", "A sturdy flyer that fights sky and ground. Great at holding the middle of the lane."],
	"unit:14": ["Carved from the margins. Nothing gets past the margins.", "A colossal armoured frontline with enormous health.", "Build the army around it. It is slow, so pair it with Haste and cover for its flanks."],
	"unit:15": ["Writes constellations in the air and invoices them to the enemy.", "Long-range magic with a very wide blast.", "Ruins massed enemies from behind your line. Fragile and expensive: cover it."],
	"hero:0": ["Walks into the ink first so nobody else has to.", "The Vanguard. Whirlwind sweeps every enemy nearby. In the Ink Trial: a three-hit combo and a rolling dodge.", "Wade into clusters and spin. In the Trial, roll through foes and land the heavy third hit."],
	"hero:1": ["Never misses twice, and rarely misses once.", "The Sharpshot. Arrows reach far, and Arrow storm rains them across the field. In the Trial: quick shots and a full draw.", "Stay behind your army and pick targets. In the Trial, back away and hold to draw."],
	"hero:2": ["Her lessons come with smoke.", "The Spellbinder. Nova scorches and slows. In the Trial: firebolts that ignite foes, and a blink that leaves flame.", "Let your army hold, then Nova when they bunch up. In the Trial, ignite a crowd, then Nova it."],
	"hero:3": ["Does not dodge. Considers it rude.", "The Ironheart. The toughest hero; Rally heals the army and the keep. In the Trial: a guard, parries and a bulwark.", "Stand near your troops as a front-line healer. In the Trial, guard just before a hit to parry."],
	"hero:4": ["A rumour with a knife.", "The Windblade. Shadow step dashes in and strikes an arc. In the Trial: a dagger flurry with double damage from behind.", "Dash into the enemy rear. In the Trial, shadow-step through foes, then stab them in the back."],
	"hero:5": ["Keeps the sky, and the receipts.", "The Skykeeper. Daybreak smites foes and heals allies. In the Trial: a piercing spear of light, and a rise and dive.", "A support hero above the melee. In the Trial, rise over ground attacks and dive to crush what is below."],
	"foe:thornback": ["A hedge that learned to run.", "A barbed hog that ignores briars and shrugs off 30% of all damage.", "Spells and the ballista bite through its hide better than Scribbles do. Stonekin and mages dent it."],
	"foe:lobber": ["Throws thorns, apologises never.", "A long-range thorn thrower. Whatever it hits is slowed for 2.6 seconds.", "Out-range it with Longbows, or fly over the hedge with Kite Riders. Sunbeam and Lightning reach it."],
	"foe:cinderling": ["Small, loud, and very sure of itself.", "A powder runner that bursts on contact, hurting everything near it and your keep.", "Shoot it before it arrives: bows and the ballista. A Bulwark soaks the blast. Keep units spread out."],
	"foe:saboteur": ["Does not fight armies. Fights keeps.", "A keg-runner that ignores your army and sprints for your keep.", "Keep the ballista and a fast unit ready for the warning. Knifewind and Lancers catch it; Frost and Stasis stop the whole raid."],
	"foe:slag": ["Forged on a bad day and holding a grudge.", "Molten armour. Immune to fire, takes 25% less damage, and walks straight through vents.", "Quake, Meteor and Stonekin hit it hardest. Do not wait for vent fire to thin it."],
	"foe:rimecaller": ["Collects winters.", "Every 6.5 seconds it freezes your front-most unit for 2.4 seconds. A ring marks the target for a second first.", "Kill the caller first: it is fragile. The ballista, flyers and ranged units reach it. A cheap front unit makes good bait."],
	"foe:glacier": ["Slow, cold, and always on time.", "Frost-plated guard. Its aura slows the attack speed of every unit near it by 45%.", "Fight it from range with Meteor, archers and mages. A melee scrum inside its aura loses."],
	"foe:hollowknight": ["Nobody home, but the manners are immaculate.", "An empty suit of ward-forged plate. Takes 20% less damage and hits hard.", "Stonekin, mages and spells dent it. Break the pylons first so it loses its ward."],
	"foe:inkling": ["Spilled, then organised.", "A swarm of living ink. Tiny, fast, and it swims through the tide at full speed.", "Splash wins: Sparkmage, Boomwright, Quake. A wall of Bulwarks stops the swarm."],
	"foe:warbringer": ["Carries the banner, and the opinions.", "Its banner gives every Cinder unit nearby +30% damage.", "Kill the bearer first with focus fire, the hero or Lancers. Lightning and Meteor pick it out of a crowd."],
	"trial:scrib": ["Torn from the margins, mostly teeth.", "A fast little melee imp. It dashes in and swipes after a short wind-up.", "Dodge the red zone, then hit it while it recovers. Cheap ink, but never let a crowd surround you."],
	"trial:brute": ["Soaked in too much ink and too little sense.", "A heavy, slow bruiser with a huge slam. A red zone shows where it lands.", "Dodge late for a perfect dodge, then strike its back. Heavy hits stagger it."],
	"trial:quill": ["A pen that took things personally.", "Fires quills from range after a long aim.", "Close the gap with dashes and sidestep the aimed line. Take it out early, from the flank."],
	"trial:fuse": ["Short fuse. Shorter patience.", "Sprints in and explodes after a lit fuse.", "Dodge through the blast zone or kill it on approach. A perfect dodge here is free ink."],
	"trial:warden": ["Reads you the terms, then enforces them.", "An armoured guardian with a shield and a wide swing. It turns slowly.", "Break its guard with heavy hits, or circle behind it while it turns."],
	"struct:nest": ["Grows wherever the hedge is thickest.", "A living nest. Spawns a raider every 9 seconds, up to three at a time.", "Send troops: spells and the ballista only chip structures for 30%. Burn every nest to win a Break stage."],
	"struct:crystal": ["Ice that remembers it was once a mirror.", "Feeds the Rime Sovereign's armour. While crystals stand, 85% of damage to the boss is blocked.", "Shatter them with your troops, then burst the boss."],
	"struct:pylon": ["A signpost for the ward: keep out, on purpose.", "Every Cinder unit inside its ring takes 55% less damage.", "Send troops to break it first; spells chip only 30%. Fight outside the ring until it falls."],
	"struct:siphon": ["Drinks ink and leaves the paper.", "Drains 22% of your ink income for as long as it stands. Two drain more.", "Break them early: each is a permanent tax. Send troops, since spells only chip 30%."],
	"struct:riftgate": ["A tear in the page. Something is reading from the other side.", "Opens mid-field and feeds in Pikemen, Scribbles and Longbows until broken.", "Push troops to it and break it. Do not chase the stream. Spells chip it for only 30%."],
	"struct:wagon": ["Rations, a very worried driver, and a squeaky wheel.", "Your convoy. It creeps toward the waystation and stops while foes block the road.", "Clear the road ahead and keep it alive. If it falls, the stage is lost."],
	"hazard:briar": ["The hedge fights dirty.", "Ground units inside a thorn patch move at 45% speed. Yours too. Flyers are unaffected.", "Hold your line outside the thorns and shoot while the enemy bogs down. Thornbacks and Lobbers ignore briars."],
	"hazard:vent": ["The ground has a temper.", "Glows for 1.8 seconds, then burns ground units for 2.2. Both armies burn.", "Time your push between eruptions. Cinderlings and Slag ignore the fire; flyers are safe."],
	"hazard:blizzard": ["Weather, with a grudge.", "Warned 3 seconds ahead: ground units 30% slower, ranged reach cut by 40%, ink income halved. Frostborn foes ignore it.", "Bank ink before the warning and spend it when the storm passes. Stasis and Bastion help."],
	"hazard:tide": ["The Archive remembers how to flood.", "Ebb carries your army forward; flood drags it back and rushes the Cinder. Swimmers ignore the current.", "Push on the ebb, hold on the flood, and deploy before the tide turns."],
	"hazard:raid": ["Small barrels, large intentions.", "Saboteurs sprint at your keep every few seconds. A warning shows 4 seconds before each raid.", "Keep the ballista and a fast unit ready. Stasis and Frost stop the whole raid."],
	"hazard:marked": ["Bosses are polite enough to announce their strikes.", "A boss marks the ground first, then hits everything inside it. Your hero can step out; your army cannot.", "Walk the hero off the mark, then burst the boss when it opens up afterwards."],
	"hazard:redzone": ["In the Ink Trial, every blow is announced in red.", "Red zones show where an attack will land and how long you have.", "Dodge just before impact for a perfect dodge: free ink, a moment of slow-motion, and a fresh dodge."],
	"boss:gatekeeper": ["The oldest door in the Paper Fields. It has never once been opened for anyone.", "A shielded guard. The shield blocks 80% of damage. It slams marked ground, then lowers the shield and is exposed: +50% damage taken for 4 seconds.", "Save attacks for the exposed window. Keep the hero off the marked ground and let Bulwarks take the slam."],
	"boss:thornmatron": ["She grows with the hedge and cannot be talked out of it.", "Bark armour blocks half the damage. Roots erupt on marked ground, leave briars and call a Thornback. Then she blooms, taking +60%.", "Burst only while she is in bloom. Step the hero off the marked ground. Below half health she grows faster."],
	"boss:pyremarshal": ["Stokes his own furnace and calls it leadership.", "The furnace blocks 40%. A fire lane burns the whole marked road, then he overheats and takes +70%. Later a second lane burns your rear.", "Burst while he is overheated. Keep the hero out of the lane. Cinderlings need bows."],
	"boss:rimesovereign": ["A winter wearing a crown, because the winter insisted.", "Shelters behind ice crystals that block 85% of damage. A frost nova freezes everything in its marked ring. Once shattered he takes +60%.", "Break the crystals with troops first, then burst. Stay out of the marked circle."],
	"boss:hollowregent": ["Steps between places. Rarely the one you expected.", "Its blink strike lands on marked ground and calls a Hollow Knight. Below 55% he raises a ward pylon. Hollowed, he takes +60%.", "Keep the hero off the mark, break the pylon at once, and burst while he is hollowed."],
	"boss:inkmaw": ["The Archive's last reader, grown very large and very hungry.", "It dives (untargetable), then breaches on marked ground and stuns. Beached, it takes +70%. Sheds Inklings.", "Do not waste spells while it is dived. Step off the ripple, burst while it is beached, and use splash on the Inklings."],
	"boss:cinderwarlord": ["Ends every sentence with a war horn.", "Three phases. The war horn surges the Cinder; slams and fire lanes strike marked ground; rift gates open at 66%; rage at 33%. Cracked armour opens +60-70%.", "Burst only when the armour is cracked. Break gates fast, keep Stasis for the horn, and keep the hero off marked ground."],
	"boss:blotking": ["Born of a spilled inkwell and a very long grudge.", "The Ink Trial's final duel, in three phases: quill strikes, ink rain, tides, stomps and summoned imps. Exposed after each pattern.", "Dodge the red zones, clear his summons, and strike when he is exposed. Phase three stacks everything, so keep moving."],
}

# ---- the catalogue (derived from the game data) -------------------------------------------------------------------------
static func ids(cat: String) -> Array:
	var out: Array = []
	match cat:
		"UNITS":
			for i in Content.ROLES.size(): out.append("unit:%d" % i)
		"HEROES":
			for i in Content.HEROES.size(): out.append("hero:%d" % i)
		"FOES":
			for k in Campaign.FOES:
				if not Campaign.FOES[k].get("structure", false) and not Campaign.FOES[k].get("wagon", false): out.append("foe:" + k)
			for k in TRIAL_FOES: out.append("trial:" + k)
		"STRUCTURES":
			for k in Campaign.FOES:
				if Campaign.FOES[k].get("structure", false) or Campaign.FOES[k].get("wagon", false): out.append("struct:" + k)
		"HAZARDS":
			for k in HAZARDS: out.append("hazard:" + k)
		"BOSSES":
			out.append("boss:gatekeeper")
			for k in Campaign.BOSSES: out.append("boss:" + k)
			out.append("boss:blotking")
	return out

static func all_ids() -> Array:
	var out: Array = []
	for cat in CATS: out += ids(cat)
	return out

static func total() -> int:
	return all_ids().size()

static func category_of(id: String) -> String:
	for cat in CATS:
		if id in ids(cat): return cat
	return ""

static func known(id: String) -> bool:
	return id in all_ids()

static func info(id: String) -> Dictionary:
	## Everything the screen needs: name, tags, stats line, text and the portrait spec.
	var parts = id.split(":")
	var kind = parts[0]
	var key = parts[1]
	var text = TEXT.get(id, ["", "", ""])
	var out = {"id": id, "cat": category_of(id), "name": "", "tag": "", "stats": "", "flavour": text[0], "does": text[1], "counter": text[2], "counter_title": "HOW TO COUNTER", "art": {}}
	match kind:
		"unit":
			var r = Content.ROLES[int(key)]
			var spec = Content.unit(int(key), 0)
			out.name = r[0]
			out.tag = "PLAYER UNIT  /  " + ("AIR" if spec.flying else "GROUND") + ("  /  ANTI-AIR" if spec.anti_air and not spec.flying else "")
			out.stats = "%d HP   %d ATK   %d RANGE   %d INK" % [spec.hp, spec.damage, spec.reach, spec.cost]
			out.counter_title = "HOW TO USE IT"
			out.art = {"kind": r[1], "team": 0, "rank": 1}
		"hero":
			var h = Content.HEROES[int(key)]
			out.name = String(h[0]).capitalize()
			out.tag = "HERO  /  " + h[1].to_upper()
			out.stats = "%d HP   %d ATK   SKILL: %s" % [h[3], h[4], h[6].to_upper()]
			out.counter_title = "HOW TO USE THEM"
			out.art = {"kind": h[2], "team": 0, "hero": true, "hero_id": int(key)}
		"foe", "struct":
			var f = Campaign.FOES[key]
			out.name = f.name
			var traits: Array = []
			if f.get("flying", false): traits.append("AIR")
			if f.get("armor", 1.0) < 1.0: traits.append("ARMOURED")
			if f.get("structure", false): traits.append("STRUCTURE")
			if f.get("briarproof", false): traits.append("BRIARPROOF")
			if f.get("fireproof", false): traits.append("FIREPROOF")
			if f.get("frostborn", false): traits.append("FROSTBORN")
			if f.get("swimmer", false): traits.append("SWIMMER")
			out.tag = ("ALLY  /  " if f.get("wagon", false) else "CINDER HOST  /  ") + ", ".join(traits) if not traits.is_empty() else ("ALLY" if f.get("wagon", false) else "CINDER HOST")
			out.stats = "%d HP" % f.hp if f.get("structure", false) or f.get("wagon", false) else "%d HP   %d ATK   %d SPEED" % [f.hp, f.damage, f.speed]
			out.art = {"kind": f.kind, "team": 0 if f.get("wagon", false) else 1, "structure": f.get("structure", false) or f.get("wagon", false)}
			if f.get("wagon", false): out.counter_title = "HOW TO PROTECT IT"
		"trial":
			var f2 = HeroBattle.FOES[key]
			out.name = f2.name
			out.tag = "INK TRIAL FOE"
			out.stats = "%d HP   %d DAMAGE" % [f2.hp, f2.dmg]
			out.art = {"kind": f2.art, "team": 1, "trial": true}
		"hazard":
			out.name = HAZARD_NAMES[key]
			out.tag = "HAZARD" if key != "redzone" else "INK TRIAL HAZARD"
			out.art = {"hazard": key}
		"boss":
			if key == "gatekeeper":
				out.name = "The Gatekeeper"
				out.tag = "BOSS  /  The Paper Fields"
				out.stats = "850 HP   SHIELD BLOCKS 80%"
				out.art = {"kind": "golem", "boss_kind": "gatekeeper", "boss": true, "team": 1}
			elif key == "blotking":
				out.name = "The Blotted King"
				out.tag = "BOSS  /  The Ink Trial"
				out.stats = "%d HP   THREE PHASES" % HeroBattle.FOES.king.hp
				out.art = {"kind": "brute", "boss_kind": "blotking", "boss": true, "team": 1, "trial": true}
			else:
				var d = Campaign.BOSSES[key]
				var region = Content.region_info(boss_region(key))
				out.name = d.name
				out.tag = "BOSS  /  " + String(region.name).capitalize()
				out.stats = "%d HP   %d PHASES" % [d.hp, d.phases.size()]
				out.art = {"kind": d.kind, "boss_kind": d.boss_kind, "boss": true, "team": 1}
	return out

static func boss_region(key: String) -> int:
	for r in Content.region_count():
		var last = Content.region_first(r) + Content.region_size(r) - 1
		if Content.stage(last).boss_key == key: return r
	return 0

# ---- where an entry first appears (for the hint on a locked entry) --------------------------------------------------------
static func first_stage(id: String) -> int:
	## Lowest campaign stage that features this entry; 0 when it never appears in the campaign (Ink Trial, player-only).
	var parts = id.split(":")
	var kind = parts[0]
	var key = parts[1]
	for stage in range(1, Content.stage_count() + 1):
		var d = Content.stage(stage)
		match kind:
			"unit":
				for w in d.waves:
					for t in w[2]:
						if (t is int and t == int(key)) or (t is Array and int(t[0]) == int(key)): return stage
			"foe", "struct":
				var tokens: Array = []
				for w in d.waves: tokens += w[2]
				tokens += d.reinforcements
				if key in tokens: return stage
				for s in d.structures:
					if s.foe == key: return stage
				if key == "saboteur" and not d.raid.is_empty(): return stage
				if key == "wagon" and d.objective_kind == "escort": return stage
				if key in ["crystal", "riftgate", "pylon"] and d.boss_key != "":
					var def = Campaign.BOSSES[d.boss_key]
					for st in def.states.values():
						for a in st.get("enter", []) + st.get("exit", []):
							if a.get("foe", "") == key or (key == "crystal" and a["do"] == "crystals"): return stage
				if key in ["thornback", "cinderling", "hollowknight", "inkling"] and d.boss_key != "":
					for st2 in Campaign.BOSSES[d.boss_key].states.values():
						for a2 in st2.get("exit", []):
							if a2["do"] == "summon" and key in a2.foes: return stage
			"hazard":
				match key:
					"briar": if not d.hazards.is_empty() and d.hazards[0].kind == "briar": return stage
					"vent": if not d.hazards.is_empty() and d.hazards[0].kind == "vent": return stage
					"blizzard": if not d.blizzard.is_empty(): return stage
					"tide": if not d.tide.is_empty(): return stage
					"raid": if not d.raid.is_empty(): return stage
					"marked": if d.boss_key != "" or d.objective_kind == "boss": return stage
			"boss":
				if key == "gatekeeper" and d.objective_kind == "boss" and d.boss_key == "": return stage
				if d.boss_key == key: return stage
	return 0

static func hint(id: String) -> String:
	## What a locked entry says. Names only a place, never what the thing does.
	var kind = id.split(":")[0]
	match kind:
		"unit": return "Recruit it in the armory, or meet it on the field."
		"hero": return "Lead this hero into battle to learn their story."
		"trial": return "Met only in the Hero Ink Trial."
		"boss":
			if id == "boss:blotking": return "Waits at the end of the Hero Ink Trial."
	if id == "hazard:redzone": return "Learned in the Hero Ink Trial."
	var stage = first_stage(id)
	if stage <= 0: return "Not yet met."
	return "Rumoured in %s." % String(Content.region_info(Content.region_of(stage)).name).capitalize()

# ---- discovery -------------------------------------------------------------------------------------------------------
static func id_of_unit(u: Dictionary) -> String:
	## Chronicle id for a battle unit, or "" when it has none (corpse of a summon, a wagon of the player is still "struct:wagon").
	if u.get("gatekeeper", false): return "boss:gatekeeper"
	if u.has("bkey"): return "boss:" + str(u.bkey)
	if u.get("boss_kind", "") == "blotking": return "boss:blotking"
	if u.has("fk"): return "trial:" + str(u.fk)
	if u.has("foe_key"):
		var k = str(u.foe_key)
		return ("struct:" if Campaign.FOES[k].get("structure", false) or Campaign.FOES[k].get("wagon", false) else "foe:") + k
	if u.get("hero", false):
		return "hero:%d" % int(u.get("hero_id", -1)) if int(u.get("hero_id", -1)) >= 0 else ""
	if int(u.get("role", -1)) >= 0: return "unit:%d" % int(u.role)
	return ""

static func hazards_in(battle) -> Array:
	var out: Array = []
	if battle.mode == "Hero":
		out.append("hazard:redzone")
		return out
	if not battle.authored: return out
	for h in battle.hazards:
		var id = "hazard:" + h.kind
		if id not in out and h.kind in ["briar", "vent"]: out.append(id)
	if not battle.stage_data.blizzard.is_empty(): out.append("hazard:blizzard")
	if not battle.stage_data.tide.is_empty(): out.append("hazard:tide")
	if not battle.stage_data.raid.is_empty(): out.append("hazard:raid")
	if not battle.boss_unit().is_empty() or not battle.gatekeeper().is_empty(): out.append("hazard:marked")
	return out

static func scan(battle) -> Array:
	## Records everything on the field that the profile has not met yet; returns the new ids (and tells the battle, so
	## the soundtrack can react: battle.events gets one "chronicle" per discovery).
	var found: Array = []
	var p = battle.profile
	var seen_now: Dictionary = {}
	for u in battle.units:
		if u.hp <= 0 or u.get("hidden", false) and not u.has("bkey"): continue
		var id = id_of_unit(u)
		if id != "" and not seen_now.has(id):
			seen_now[id] = true
			if p.chronicle_discover(id, false): found.append(id)
	for id in hazards_in(battle):
		if p.chronicle_discover(id, false): found.append(id)
	if not found.is_empty():
		for id in found: battle.events.append("chronicle")
		p.save()
	return found

static func sync_owned(p) -> Array:
	## Units the player owns are always in the Chronicle.
	var found: Array = []
	for i in 16:
		if int(p.data.ranks[i]) >= 0 and p.chronicle_discover("unit:%d" % i, false): found.append("unit:%d" % i)
	return found

static func backfill(p):
	## A save from before the Chronicle: credit owned units, the hero in use, and everything the cleared stages featured.
	sync_owned(p)
	p.chronicle_discover("hero:%d" % int(p.data.hero), false)
	var cleared = 0
	for k in p.data.stars:
		if int(p.data.stars[k]) > 0: cleared = maxi(cleared, int(k))
	for id in all_ids():
		var stage = first_stage(id)
		if stage > 0 and stage <= cleared: p.chronicle_discover(id, false)
	var trial = p.data.get("hero_trial", {})
	for i in 6:
		if int(trial.get("runs", [0, 0, 0, 0, 0, 0])[i]) > 0:
			p.chronicle_discover("hero:%d" % i, false)
			for k in TRIAL_FOES: p.chronicle_discover("trial:" + k, false)
			p.chronicle_discover("hazard:redzone", false)
	if int(p.data.records.get("Hero", 0)) > 0: p.chronicle_discover("boss:blotking", false)

# ---- progress -----------------------------------------------------------------------------------------------------------
static func progress(p) -> Array:
	## [recorded, total] over the whole Chronicle.
	var n = 0
	for id in all_ids():
		if p.chronicle_seen(id): n += 1
	return [n, total()]

static func category_progress(p, cat: String) -> Array:
	var n = 0
	var list = ids(cat)
	for id in list:
		if p.chronicle_seen(id): n += 1
	return [n, list.size()]

static func first_foe_of_stage(stage: int) -> String:
	## The first Chronicle entry a stage's briefing lists (for the briefing's CHRONICLE link): a foe, else a structure.
	var d = Content.stage(stage)
	var tokens: Array = []
	for w in d.waves: tokens += w[2]
	tokens += d.reinforcements
	for t in tokens:
		if t is String and t != "boss" and Campaign.FOES.has(t):
			return ("struct:" if Campaign.FOES[t].get("structure", false) else "foe:") + t
	for s in d.structures: return "struct:" + s.foe
	if d.boss_key != "": return "boss:" + d.boss_key
	if d.objective_kind == "boss": return "boss:gatekeeper"
	for t in tokens:
		if t is int: return "unit:%d" % t
		if t is Array: return "unit:%d" % int(t[0])
	return "unit:0"
