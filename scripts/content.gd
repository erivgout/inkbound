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
	["Ink well", "Instantly gain 140 mana.", 0, 42.0, "mana"],
	["Bastion", "Your army takes half damage for 8s.", 60, 26.0, "guard"],
	["Gale", "Push enemy troops away from the keep.", 55, 22.0, "push"],
	["Reinforce", "Summon three free frontline soldiers.", 65, 30.0, "summon"],
	["Sunbeam", "Damage all flying enemies.", 65, 24.0, "air"],
	["Quake", "Deal heavy damage to ground enemies.", 100, 30.0, "quake"],
	["Siphon", "Drain enemy health into your mana pool.", 45, 28.0, "drain"],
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
	["Ink spring", "Mana generation +7% per level", "income"],
	["Reservoir", "Mana capacity +30 per level", "capacity"],
	["Ballista", "Ballista damage +12% per level", "ballista"],
	["Drill yard", "Army damage +4% per level", "attack"],
	["Field armor", "Army health +5% per level", "health"],
]
const ITEMS = ["Copper", "Silver", "Obsidian", "Amber", "Moonstone", "Sunstone"]
const REGIONS = ["THE PAPER FIELDS", "BRAMBLE FRONTIER", "THE ASHEN MARCH", "FROSTFOLD PASS", "THE HOLLOW CITADEL"]
const MISSIONS = ["Break the siege", "Hold the line", "Skies of ink", "The long advance", "Against the tide", "The gatekeeper"]

static func unit(role: int, rank: int = 0) -> Dictionary:
	var r = ROLES[clampi(role, 0, 15)]
	var factor = pow(1.48, rank)
	return {"role": role, "rank": rank, "name": r[0], "kind": r[1], "cost": int(r[2] * pow(1.25, rank)), "hp": float(r[3]) * factor, "damage": float(r[4]) * factor, "speed": float(r[5]), "reach": float(r[6]), "interval": float(r[7]), "flying": r[8], "anti_air": r[9], "description": r[10]}

static func hero(index: int, level: int, stats: Dictionary) -> Dictionary:
	var h = HEROES[index]
	return {"role": -1, "rank": 0, "name": h[0], "kind": h[2], "cost": 0, "hp": h[3] * (1 + level * 0.09 + stats.get("vitality", 0) * 0.07), "damage": h[4] * (1 + level * 0.07 + stats.get("power", 0) * 0.06), "speed": 100.0, "reach": float(h[5]), "interval": maxf(0.35, 0.9 - stats.get("agility", 0) * 0.025), "flying": false, "anti_air": true, "hero": true, "hero_id": index}

static func stage(index: int) -> Dictionary:
	return {"number": index, "name": MISSIONS[(index - 1) % 6], "region": REGIONS[mini(4, (index - 1) / 6)], "boss": index % 6 == 0, "reward": 100 + index * 22, "difficulty": 1.0 + (index - 1) * 0.105}
