extends RefCounted
const Content = preload("res://scripts/content.gd")
const SAVE_PATH = "user://campaign.json"
var data: Dictionary
var path: String
var save_error = ""

func _init(save_path: String = SAVE_PATH):
	path = save_path
	data = defaults()
	load_profile()

func defaults() -> Dictionary:
	return {"version": 1, "gold": 450, "unlocked_stage": 1, "stars": {}, "ranks": [0, 0, 0, 0, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1], "deck": [0, 1, 2, 3], "hero": 0, "hero_levels": [1, 1, 1, 1, 1, 1], "hero_xp": [0, 0, 0, 0, 0, 0], "hero_stats": [{}, {}, {}, {}, {}, {}], "hero_points": [3, 3, 3, 3, 3, 3], "skills": [0, 1, 2], "skill_levels": [1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], "upgrades": {"castle": 0, "income": 0, "capacity": 0, "ballista": 0, "attack": 0, "health": 0}, "items": [], "equipment": [-1, -1, -1, -1], "records": {}, "wins": 0, "kills": 0, "settings": {"sound": true, "music": true, "haptics": true, "low_fx": false}, "tutorial_seen": false}

func load_profile():
	for candidate in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var parser = JSON.new()
		if parser.parse(FileAccess.get_file_as_string(candidate)) != OK:
			continue
		var parsed = normalize_numbers(parser.data)
		if parsed is Dictionary and parsed.get("version") == 1 and valid(parsed):
			data.merge(parsed, true)
			return

func normalize_numbers(value):
	# JSON numbers load as floats; typed IDs must remain integer Array members.
	if value is float: return int(value)
	if value is Array:
		var output = []
		for element in value: output.append(normalize_numbers(element))
		return output
	if value is Dictionary:
		var output = {}
		for key in value: output[key] = normalize_numbers(value[key])
		return output
	return value

func valid(d: Dictionary) -> bool:
	for pair in [["ranks", 16], ["hero_levels", 6], ["hero_xp", 6], ["hero_stats", 6], ["hero_points", 6], ["skill_levels", 20], ["equipment", 4]]:
		if not d.get(pair[0]) is Array or d[pair[0]].size() != pair[1]:
			return false
	for key in ["stars", "upgrades", "records", "settings"]:
		if not d.get(key) is Dictionary:
			return false
	if not d.get("deck") is Array or d.deck.size() < 1 or d.deck.size() > 6:
		return false
	for id in d.deck:
		if not id is int or id < 0 or id > 15:
			return false
		if not d.ranks[id] is int or d.ranks[id] < 0: return false
	for spec in [["ranks", -1, 4], ["hero_levels", 1, 1000000], ["hero_xp", 0, 1000000000], ["hero_points", 0, 1000000000], ["skill_levels", 0, 5], ["equipment", -1, 23]]:
		for value in d[spec[0]]:
			if not value is int or value < spec[1] or value > spec[2]: return false
	if not d.get("skills") is Array or d.skills.size() > 3: return false
	for id in d.skills:
		if not id is int or id < 0 or id >= 20: return false
	if not d.get("items") is Array: return false
	for id in d.items:
		if not id is int or id < 0 or id >= 24: return false
	for stats in d.hero_stats:
		if not stats is Dictionary: return false
		for key in stats:
			if key not in ["power", "vitality", "agility"] or not stats[key] is int or stats[key] < 0: return false
	for key in defaults().upgrades:
		if not d.upgrades.get(key) is int or d.upgrades[key] < 0 or d.upgrades[key] > 20: return false
	for key in defaults().settings:
		if not d.settings.get(key) is bool: return false
	for key in ["gold", "hero", "unlocked_stage", "wins", "kills"]:
		if not d.get(key) is int or d[key] < 0: return false
	for value in d.stars.values():
		if not value is int or value < 0 or value > 3: return false
	for value in d.records.values():
		if not value is int or value < 0: return false
	return d.hero < 6 and d.unlocked_stage >= 1 and d.unlocked_stage <= 30

func save() -> bool:
	var file = FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		save_error = "Unable to write progress. Check available storage."
		return false
	file.store_string(JSON.stringify(data))
	file.close()
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
	var err = DirAccess.rename_absolute(path + ".tmp", path)
	save_error = "" if err == OK else "Unable to save progress."
	return err == OK

func spend(amount: int) -> bool:
	if data.gold < amount:
		return false
	data.gold -= amount
	return true

func unit_price(role: int) -> int:
	return 100 + role * 35 if data.ranks[role] < 0 else int(100 * pow(2.0, data.ranks[role]) + role * 20)

func buy_unit(role: int) -> bool:
	if role < 0 or role >= 16 or data.ranks[role] >= 4 or not spend(unit_price(role)):
		return false
	data.ranks[role] += 1
	if data.deck.size() < 6 and role not in data.deck:
		data.deck.append(role)
	save()
	return true

func toggle_unit(role: int) -> bool:
	if data.ranks[role] < 0:
		return false
	if role in data.deck:
		if data.deck.size() == 1:
			return false
		data.deck.erase(role)
	elif data.deck.size() < 6:
		data.deck.append(role)
	else:
		return false
	save()
	return true

func upgrade_price(key: String) -> int:
	return int(100 + data.upgrades[key] * 55)

func buy_upgrade(key: String) -> bool:
	if data.upgrades[key] >= 20 or not spend(upgrade_price(key)):
		return false
	data.upgrades[key] += 1
	save()
	return true

func buy_skill(index: int) -> bool:
	var level = data.skill_levels[index]
	if level >= 5 or not spend(120 + index * 25 + level * 100):
		return false
	data.skill_levels[index] += 1
	save()
	return true

func toggle_skill(index: int) -> bool:
	if data.skill_levels[index] == 0:
		return false
	if index in data.skills:
		data.skills.erase(index)
	elif data.skills.size() < 3:
		data.skills.append(index)
	else:
		return false
	save()
	return true

func buy_item(index: int) -> bool:
	if index in data.items or not spend(160 + (index / 4) * 140):
		return false
	data.items.append(index)
	data.equipment[index % 4] = index
	save()
	return true

func item_bonus(slot: int) -> float:
	var id = data.equipment[slot]
	return 0.0 if id < 0 else 0.05 * (1 + int(id) / 4)

func allocate(stat: String) -> bool:
	var h = int(data.hero)
	if data.hero_points[h] <= 0 or stat not in ["power", "vitality", "agility"]:
		return false
	data.hero_points[h] -= 1
	data.hero_stats[h][stat] = data.hero_stats[h].get(stat, 0) + 1
	save()
	return true

func reward(mode: String, stage_index: int, won: bool, stars: int, kills: int, wave: int) -> Dictionary:
	var gold = int((100 + stage_index * 22) if won else 30 + mini(kills, 80) * 2)
	if mode == "Hell":
		gold += wave * 30
	if won:
		data.wins += 1
		if mode == "Campaign":
			data.unlocked_stage = mini(30, maxi(data.unlocked_stage, stage_index + 1))
			data.stars[str(stage_index)] = maxi(data.stars.get(str(stage_index), 0), stars)
	data.gold += gold
	data.kills += kills
	data.records[mode] = maxi(data.records.get(mode, 0), wave if mode == "Hell" else (stage_index if won else 0))
	var h = int(data.hero)
	var xp = 30 + kills * 3 + (70 if won else 0)
	data.hero_xp[h] += xp
	while data.hero_xp[h] >= data.hero_levels[h] * 100:
		data.hero_xp[h] -= data.hero_levels[h] * 100
		data.hero_levels[h] += 1
		data.hero_points[h] += 3
	save()
	return {"gold": gold, "xp": xp, "stars": stars if won else 0}
