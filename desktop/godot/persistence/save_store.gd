extends RefCounted
## UTF-8 data only. Decode into fresh models before replacing a running game.
const Travel = preload("res://actors/travel.gd")
const Order = preload("res://gameplay/pump_order.gd")
const VERSION := 1
const AUTO := "arrival"
const MANUAL := "bookmark"
var folder: String
var message := ""
var locked := {}


func _init(path: String):
	folder = path


func encode(travel: Travel, order: Order) -> Dictionary:
	return {
		"version": VERSION,
		"map": "greystone",
		"travel":
		{
			"foot": [travel.person.x, travel.person.y],
			"car": [travel.car.x, travel.car.y],
			"angle": travel.angle,
			"aboard": travel.aboard,
		},
		"quests": {"pump_order": order.snapshot()}
	}


func number(n: Variant) -> bool:
	return (n is int or n is float) and is_finite(n)


func pair(p: Variant) -> bool:
	return p is Array and p.size() == 2 and number(p[0]) and number(p[1])


func decode(data: Dictionary) -> Dictionary:
	if data.get("version") != VERSION or data.get("map") != "greystone":
		return {}
	var motion = data.get("travel")
	var quests = data.get("quests")
	if not motion is Dictionary or not quests is Dictionary:
		return {}
	if not valid_motion(motion):
		return {}
	var travel := Travel.new()
	travel.person = Vector2(motion.foot[0], motion.foot[1])
	travel.car = Vector2(motion.car[0], motion.car[1])
	travel.angle = motion.angle
	travel.aboard = motion.aboard
	if (
		not travel.person.is_finite()
		or not travel.fits(travel.car, travel.angle)
		or (not travel.aboard and not travel.safe_on_foot(travel.person))
	):
		return {}
	var order := Order.new()
	if not quests.get("pump_order") is Dictionary or not order.restore(quests.pump_order):
		return {}
	return {"travel": travel, "order": order}


func valid_motion(motion: Dictionary) -> bool:
	return (
		pair(motion.get("foot"))
		and pair(motion.get("car"))
		and number(motion.get("angle"))
		and motion.get("aboard") is bool
	)


func read_data(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > 1024 * 1024:
		return {}
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK:
		return {}
	var data = parser.data
	return data if data is Dictionary else {}


func file_path(slot: String) -> String:
	return folder.path_join(slot + ".json")


func read(slot: String) -> Dictionary:
	message = ""
	var path := file_path(slot)
	for src in [path, path + ".bak"]:
		if not FileAccess.file_exists(src):
			continue
		var data := read_data(src)
		if data.has("version") and data.version != VERSION:
			message = "save.incompatible"
			locked[slot] = message
			return {}
		var result := decode(data)
		if not result.is_empty():
			locked.erase(slot)
			message = (
				"save.backup"
				if src != path
				else ("save.resumed" if slot == AUTO else "save.loaded")
			)
			return result
		message = "save.damaged"
	if not message.is_empty():
		locked[slot] = message
	elif slot == MANUAL:
		message = "save.empty"
	return {}


func write(slot: String, travel: Travel, order: Order) -> bool:
	# Also protect manual slots that have not yet been loaded this session.
	var path := file_path(slot)
	var existing := read(slot)
	if locked.has(slot):
		return false
	message = "save.error"
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		return false
	var temp := path + ".tmp"
	if not write_temp(temp, encode(travel, order)):
		return false
	# Never rotate a damaged primary over a valid fallback.
	if not existing.is_empty() and not decode(read_data(path)).is_empty():
		if DirAccess.rename_absolute(path, path + ".bak") != OK:
			return false
	if DirAccess.rename_absolute(temp, path) != OK:
		return false
	message = "save.auto" if slot == AUTO else "save.manual"
	return true


func write_temp(temp: String, data: Dictionary) -> bool:
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "\t", true, true))
	file.close()
	return not decode(read_data(temp)).is_empty()
