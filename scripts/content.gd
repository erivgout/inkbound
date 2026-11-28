extends RefCounted
## Original, data-driven roster. Sixteen roles, each with five evolutions.

const RANKS = ["Recruit", "Veteran", "Elite", "Royal", "Mythic"]
const ROLES = [
	["Scribble", "blade", 28, 65, 12, 53, 29, 0.85, false, false, "A quick, inexpensive frontline fighter."],
	["Pikeman", "spear", 42, 88, 18, 44, 64, 1.1, false, false, "Long reach keeps swords at a distance."],
	["Longbow", "bow", 55, 46, 15, 38, 235, 1.2, false, true, "Ranged arrows can strike flying enemies."],
	["Bulwark", "shield", 70, 220, 10, 27, 32, 1.4, false, false, "Armored defender. Absorbs 25% damage."],
	["Sparkmage", "staff", 90, 58, 32, 33, 195, 1.5, false, true, "Magic bursts splash nearby enemies."],
	["Knifewind", "dagger", 80, 74, 20, 85, 28, 0.55, false, false, "A fast skirmisher with a rapid attack."],
	["Field Medic", "medic", 85, 70, 12, 35, 145, 1.5, false, false, "Restores the health of nearby allies."],
	["Boomwright", "bomb", 110, 68, 48, 30, 170, 2.1, false, false, "Explosive splash against ground troops."],
	["Kite Rider", "wings", 100, 75, 18, 62, 140, 1.1, true, true, "Flies above melee defenders."],
	["Ironwalker", "robot", 145, 240, 30, 26, 160, 1.6, false, true, "Heavy armor and an anti-air cannon."],
	["Lancer", "horse", 125, 150, 31, 75, 55, 1.1, false, false, "A mounted assault unit."],
	["Stormwing", "dragon", 170, 190, 37, 44, 155, 1.6, true, true, "Flying splash attacker."],
	["Siege Cart", "siege", 180, 145, 65, 22, 270, 2.6, false, false, "Deals double damage to strongholds."],
	["Warden", "angel", 165, 175, 29, 39, 180, 1.1, true, true, "An airborne protector with radiant bolts."],
	["Stonekin", "golem", 200, 440, 48, 20, 45, 2.0, false, false, "A colossal armored frontline."],
	["Starcaller", "star", 230, 115, 72, 32, 260, 2.0, false, true, "Long-range magic with a wide blast."],
]
const HEROES = [
	["ASH", "The Vanguard", "blade", 460, 34, 64, "Whirlwind", "Sweep every nearby enemy."],
	["WREN", "The Sharpshot", "bow", 290, 42, 260, "Arrow storm", "Rain arrows over the battlefield."],
	["EMBER", "The Spellbinder", "staff", 270, 54, 220, "Nova", "Scorch enemies and slow survivors."],
	["FLINT", "The Ironheart", "shield", 720, 25, 58, "Rally", "Heal your army and repair the keep."],
	["NYX", "The Windblade", "dagger", 330, 39, 52, "Shadow step", "Dash forward and strike a wide arc."],
	["SOL", "The Skykeeper", "angel", 380, 40, 210, "Daybreak", "Smite foes and restore nearby allies."],
]
const SKILLS = [
	["Meteor", "Deal 150 damage in a wide area.", 80, 24.0, "meteor"],
	["Mend", "Heal all allies and repair your keep.", 65, 28.0, "heal"],
	["Frost", "Slow the entire enemy army for 6s.", 60, 22.0, "freeze"],
	["Rally", "Double army attack speed for 7s.", 70, 26.0, "rally"],
	["Lightning", "Strike the five leading enemies.", 85, 24.0, "chain"],
	["Ink well", "Instantly gain 140 ink.", 0, 42.0, "mana"],
	["Bastion", "Your army takes half damage for 8s.", 60, 26.0, "guard"],
	["Gale", "Push enemy troops away from the keep.", 55, 22.0, "push"],
	["Reinforce", "Summon three free frontline soldiers.", 65, 30.0, "summon"],
	["Sunbeam", "Damage all flying enemies.", 65, 24.0, "air"],
	["Quake", "Deal heavy damage to ground enemies.", 100, 30.0, "quake"],
	["Siphon", "Drain enemy health into your ink supply.", 45, 28.0, "drain"],
	["Haste", "Double allied movement for 9s.", 45, 25.0, "haste"],
	["Venom", "Poison enemy troops for 8s.", 75, 28.0, "poison"],
	["Repair", "Restore 35% of the keep's health.", 90, 40.0, "repair"],
	["Overcharge", "Reset the ballista and empower it for 10s.", 55, 30.0, "bow"],
	["War cry", "Raise allied damage by 50% for 8s.", 70, 28.0, "power"],
	["Stasis", "Stop enemy movement and attacks for 3s.", 100, 35.0, "stasis"],
	["Comet", "Bombard the enemy keep for 350 damage.", 130, 38.0, "comet"],
	["Second wind", "Fully heal your hero and reset their skill.", 100, 45.0, "revive"],
]
const UPGRADES = [
	["Masonry", "Keep health +10% per level", "castle"],
	["Ink spring", "Ink generation +7% per level", "income"],
	["Reservoir", "Ink capacity +30 per level", "capacity"],
	["Ballista", "Ballista damage +12% per level", "ballista"],
	["Drill yard", "Army damage +4% per level", "attack"],
	["Field armor", "Army health +5% per level", "health"],
]
const ITEMS = ["Copper", "Silver", "Obsidian", "Amber", "Moonstone", "Sunstone"]
const Campaign = preload("res://scripts/campaign_data.gd")
const Kit = preload("res://scripts/hero_kit.gd")
const REGIONS = ["THE PAPER FIELDS", "BRAMBLE FRONTIER", "THE ASHEN MARCH", "FROSTFOLD PASS", "THE HOLLOW CITADEL", "THE DROWNED ARCHIVE", "THE CINDER THRONE"]
const GENERIC_CAP = 30  # Quick / Hell / Special scale and dress like stages 1-30 and ignore region mechanics
const MISSIONS = ["Break the siege", "Hold the line", "Skies of ink", "The long advance", "Against the tide", "The gatekeeper"]
const OPENING = [
	{"name": "First ink", "lesson": "Deploy a Scribble, then support it with a Longbow.", "intel": "Scribbles, then a small spear patrol.", "waves": [[3, "First patrol", [0]], [10, "Frontline patrol", [0, 0]], [20, "Spears approaching", [1, 0]], [32, "Final patrol", [0, 1, 0]]], "reinforcements": [0, 1]},
	{"name": "Behind the shields", "lesson": "Bulwarks absorb arrows. Deploy your hero to break the line.", "intel": "Bulwarks protect Longbows. Bring a frontline and ranged support.", "waves": [[3, "Shield patrol", [3]], [12, "Protected archers", [3, 2]], [25, "Second formation", [3, 2, 0]], [40, "Archer reinforcements", [2, 2]]], "reinforcements": [3, 2]},
	{"name": "Skies of ink", "lesson": "Longbows can hit flyers. Keep enough ink for anti-air troops.", "intel": "Kite Riders arrive at 18 seconds. Longbows and heroes can hit air.", "waves": [[3, "Ground patrol", [0, 1]], [18, "Kite Riders inbound", [8, 8]], [32, "Mixed formation", [0, 8, 2]], [48, "Air reinforcements", [8, 8]]], "reinforcements": [0, 8]},
	{"name": "The long advance", "lesson": "Upgrade the ink well early; aim the ballista at siege support.", "intel": "Siege Carts hit keeps hard. Clear their escorts before they arrive.", "waves": [[3, "Escort patrol", [0, 0]], [16, "Siege cart approaching", [12, 3]], [32, "Second siege column", [12, 0, 2]], [48, "Final escort", [3, 2]]], "reinforcements": [0, 12]},
	{"name": "Hold the page", "objective_kind": "survive", "duration": 90.0, "lesson": "Hold for 90 seconds. Mend repairs your keep and heals the army.", "intel": "Mixed ground and air waves. Survive; the enemy keep is not a target.", "waves": [[3, "First assault", [0, 1]], [18, "Ranged assault", [3, 2, 2]], [35, "Air assault", [8, 8, 0]], [52, "Siege assault", [12, 3, 2]], [70, "Final push", [0, 0, 8, 2]]], "reinforcements": [0, 1]},
	{"name": "The Gatekeeper", "objective_kind": "boss", "lesson": "Shield blocks 80% of damage. Save attacks for the exposed window. The slam hits the marked ground.", "intel": "Defeat the Gatekeeper and its keep. Its shield drops after each slam.", "waves": [[3, "Gate patrol", [0, 3]], [12, "Gate archers", [2, 0]], [20, "The Gatekeeper arrives", []], [34, "Guardian escort", [0, 2]], [50, "Guardian reinforcements", [3, 2]]], "reinforcements": [0, 2]}
]

static func unit(role: int, rank: int = 0) -> Dictionary:
	var r = ROLES[clampi(role, 0, 15)]
	var factor = pow(1.48, rank)
	return {"role": role, "rank": rank, "name": r[0], "kind": r[1], "cost": int(r[2] * pow(1.25, rank)), "hp": float(r[3]) * factor, "damage": float(r[4]) * factor, "speed": float(r[5]), "reach": float(r[6]), "interval": float(r[7]), "flying": r[8], "anti_air": r[9], "description": r[10]}

static func hero(index: int, level: int, stats: Dictionary) -> Dictionary:
	var h = HEROES[index]
	return {"role": -1, "rank": 0, "name": h[0], "kind": h[2], "cost": 0, "hp": h[3] * (1 + level * 0.09 + stats.get("vitality", 0) * 0.07), "damage": h[4] * (1 + level * 0.07 + stats.get("power", 0) * 0.06), "speed": 100.0, "reach": float(h[5]), "interval": maxf(0.35, 0.9 - stats.get("agility", 0) * 0.025), "flying": false, "anti_air": true, "hero": true, "hero_id": index}

## ---- campaign layout (everything is derived from the data, nothing is hard-coded to 30 stages) ----
static func region_count() -> int:
	return Campaign.REGIONS.size()

static func region_stage_lists() -> Array:
	## Number of stages in each region (region 1 is the six OPENING stages).
	var out = [OPENING.size()]
	for r in range(1, Campaign.REGION_STAGES.size()):
		out.append(Campaign.REGION_STAGES[r].size())
	return out

static func stage_count() -> int:
	var n = 0
	for c in region_stage_lists(): n += c
	return n

static func region_of(index: int) -> int:
	## 0-based region of a stage number (clamped, so out-of-range numbers land in the first/last region).
	var left = maxi(1, index) - 1
	var sizes = region_stage_lists()
	for r in sizes.size():
		if left < sizes[r]: return r
		left -= sizes[r]
	return sizes.size() - 1

static func region_first(r: int) -> int:
	var n = 1
	var sizes = region_stage_lists()
	for i in mini(r, sizes.size()): n += sizes[i]
	return n

static func region_size(r: int) -> int:
	return region_stage_lists()[clampi(r, 0, region_count() - 1)]

static func is_finale(index: int) -> bool:
	## True for the last stage of a region (its boss).
	if index < 1 or index > stage_count(): return index % 6 == 0
	var r = region_of(index)
	return index == region_first(r) + region_size(r) - 1

static func finale_bonus(index: int) -> int:
	return 300 + 100 * region_of(index)

static func region_info(r: int) -> Dictionary:
	return Campaign.REGIONS[clampi(r, 0, region_count() - 1)]

## The campaign was balanced for a hero who levels as the campaign goes. Since a level now teaches abilities (hero_kit.gd) the hero
## grows stronger than numbers alone, so some later stages carry a small extra enemy-strength multiplier (enemy health x m, damage x
## its square root, Campaign mode only). The table is the output of re-tuning with the scripted veteran (docs/VERIFICATION.md); a
## stage missing from it is untouched.
const PRESSURE: Dictionary = {13: 1.12, 14: 1.12, 18: 1.08, 19: 1.04, 21: 1.08, 24: 1.04, 25: 1.08, 26: 1.20, 27: 1.12, 28: 1.16, 29: 1.12, 31: 1.16, 32: 0.92, 33: 1.20, 34: 1.26, 35: 1.26, 36: 1.16, 37: 1.08, 38: 1.24, 39: 1.16, 40: 1.12, 41: 1.08, 42: 1.32}

static func campaign_pressure(index: int) -> float:
	var override = Kit.tweak.get("pm", null)
	if override != null: return float(override.get(index, PRESSURE.get(index, 1.0)))
	return float(PRESSURE.get(index, 1.0))

static func generic_difficulty(index: int) -> float:
	return 1.0 + (index - 1) * 0.105

static func foe(key: String, rank: int = 0) -> Dictionary:
	## A campaign foe (new enemy type, structure, wagon) as a unit spec.
	var f = Campaign.FOES[key].duplicate(true)
	var factor = pow(1.48, rank)
	var spec = {"role": -2, "rank": rank, "foe_key": key, "cost": 0, "hp": float(f.hp) * factor, "damage": float(f.damage) * factor}
	for k in f:
		if k not in ["hp", "damage"]: spec[k] = f[k]
	return spec

static func boss(key: String) -> Dictionary:
	return Campaign.BOSSES[key]

static func entry_name(token) -> String:
	if token is String: return "" if token == "boss" else Campaign.FOES[token].name
	if token is Array: return ROLES[int(token[0])][0]
	return ROLES[int(token)][0]

static func stage_expect(index: int) -> Array:
	## Distinct enemy names a stage will field, in order of first appearance (shown in the briefing).
	var d = stage(index)
	var out: Array = []
	for w in d.waves:
		for t in w[2]:
			var nm = entry_name(t)
			if nm != "" and nm not in out: out.append(nm)
	for t in d.reinforcements:
		var nm2 = entry_name(t)
		if nm2 != "" and nm2 not in out: out.append(nm2)
	if d.boss_key != "": out.append(boss(d.boss_key).name.to_upper())
	return out

static func stage_rules(index: int) -> Array:
	## Short names of the battlefield rules in play on a stage.
	var d = stage(index)
	var out: Array = []
	for h in d.hazards:
		var nm = {"briar": "Briar patches", "vent": "Ember vents"}[h.kind]
		if nm not in out: out.append(nm)
	if not d.blizzard.is_empty(): out.append("Blizzards")
	if not d.tide.is_empty(): out.append("Tides")
	for s in d.structures:
		var nm2 = Campaign.FOES[s.foe].name + "s"
		if nm2 not in out: out.append(nm2)
	if d.objective_kind == "escort": out.append("Escort")
	if d.time_limit > 0.0: out.append("%d s limit" % int(d.time_limit))
	return out

static func stage(index: int) -> Dictionary:
	var region = region_of(index)
	var result = {"number": index, "name": MISSIONS[(index - 1) % 6], "region": REGIONS[mini(region, REGIONS.size() - 1)], "boss": is_finale(index), "reward": 100 + index * 22, "difficulty": generic_difficulty(index), "objective_kind": "siege", "duration": 0.0, "lesson": "Protect your keep and combine frontline troops with ranged support.", "intel": "Mixed enemy forces. Prepare a balanced army.", "waves": [], "reinforcements": [],
		"boss_key": "", "boss_only": false, "new": [], "hazards": [], "structures": [], "blizzard": {}, "tide": {}, "goal_x": 0.0, "time_limit": 0.0, "rank": 0, "reinf_every": 9.0, "keep_hp": 0.0, "mass": 1.0, "raid": {}}
	if index >= 1 and index <= OPENING.size():
		result.merge(OPENING[index - 1].duplicate(true), true)
	elif index >= 1 and index <= stage_count():
		result.merge(Campaign.REGION_STAGES[region][index - region_first(region)].duplicate(true), true)
	return result

static func star_rules() -> String:
	return "1 star: win   /   2: keep above 40% HP   /   3: keep above 75% HP"
