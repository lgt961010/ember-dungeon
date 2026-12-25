extends RefCounted

## Save: persistent character data stored in user://ember_save.json

const PATH := "user://ember_save.json"

static func default_data() -> Dictionary:
	return {
		"char_level": 1,
		"char_xp": 0,
		"char_xp_next": 20,
		"gold": 0,
		"kills": 0,
		"runs": 0,
		"best_tier": 1,
		"start_tier": 1,
		"maps_ready": 2,
		"talent_points": 0,
		"passives": {},
		"equipment": {},
		"stash": [],
		"currency": {},
		"active_skill": "bolt",
		"supports": [],
		"support_levels": {},
		"gem_level": 1,
	}

static func char_xp_needed(level: int) -> int:
	return 20 + (maxi(1, level) - 1) * 14

static func char_hp_bonus(level: int) -> float:
	return 6.0 * float(maxi(0, level - 1))

static func char_damage_bonus(level: int) -> float:
	return 0.015 * float(maxi(0, level - 1))

static func load_data() -> Dictionary:
	var data := default_data()
	if not FileAccess.file_exists(PATH):
		return data
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return data
	var text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return data
	var dict: Dictionary = parsed
	for key in data.keys():
		if dict.has(key):
			data[key] = dict[key]
	return data

static func write_data(data: Dictionary) -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()

static func wipe() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)

static func level_up_loop(xp: int, level: int, points: int) -> Dictionary:
	var lv := maxi(1, level)
	var need := char_xp_needed(lv)
	var got := maxi(0, points)
	var total := maxi(0, xp)
	while total >= need:
		total -= need
		lv += 1
		if lv % 3 == 1:
			got += 1
		need = char_xp_needed(lv)
	return {"xp": total, "level": lv, "points": got, "xp_next": need}
