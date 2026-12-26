extends RefCounted
## UTF-8 data only. Decode into fresh models before replacing a running game.
## Schema v2 persists per-actor/car maps and CargoLedger, while migrating v1
## Greystone saves losslessly in memory and protecting incompatible future files.
const Travel = preload("res://actors/travel.gd")
const WorldMap = preload("res://world/world_map.gd")
const Order = preload("res://gameplay/pump_order.gd")
const Cargo = preload("res://gameplay/cargo_ledger.gd")
const LEGACY_VERSION := 1
const VERSION := 2
const AUTO := "arrival"
const MANUAL := "bookmark"
var folder: String
var message := ""
var locked := {}


func _init(path: String):
	folder = path


func encode(travel: Travel, order: Order, cargo: Cargo = null) -> Dictionary:
	var ledger := cargo if cargo != null else Cargo.new()
	return {
		"version": VERSION,
		"map": travel.person_map,
		"car_map": travel.car_map,
		"travel":
		{
			"foot": [travel.person.x, travel.person.y],
			"car": [travel.car.x, travel.car.y],
			"angle": travel.angle,
			"aboard": travel.aboard,
		},
		"quests": {"pump_order": order.snapshot()},
		"cargo": ledger.snapshot(),
	}


func number(n: Variant) -> bool:
	return (n is int or n is float) and is_finite(n)


func pair(p: Variant) -> bool:
	return p is Array and p.size() == 2 and number(p[0]) and number(p[1])


func _version_int(v: Variant) -> int:
	if v is int:
		return v
	if v is float and is_finite(v) and float(int(v)) == v:
		return int(v)
	return -1


func decode(data: Dictionary) -> Dictionary:
	var ver := _version_int(data.get("version"))
	if ver != LEGACY_VERSION and ver != VERSION:
		return {}
	var p_map = data.get("map")
	var c_map = p_map if ver == LEGACY_VERSION else data.get("car_map")
	if not p_map is String or not c_map is String:
		return {}
	if ver == LEGACY_VERSION and p_map != "greystone":
		return {}
	if not WorldMap.has_map(p_map) or not WorldMap.has_map(c_map):
		return {}
	var motion = data.get("travel")
	var quests = data.get("quests")
	if not motion is Dictionary or not quests is Dictionary:
		return {}
	if not valid_motion(motion):
		return {}
	var travel := Travel.new()
	if not travel.set_maps(p_map, c_map):
		return {}
	travel.person = Vector2(motion.foot[0], motion.foot[1])
	travel.car = Vector2(motion.car[0], motion.car[1])
	travel.angle = motion.angle
	travel.aboard = motion.aboard
	var car_world: WorldMap = WorldMap.for_id(c_map)
	if not travel.person.is_finite() or not travel.car.is_finite():
		return {}
	travel.car = nudge(travel.car, func(p: Vector2) -> bool: return travel.fits_on(car_world, p, travel.angle), 2.2)
	if not travel.aboard:
		travel.person = nudge(travel.person, travel.safe_on_foot, .6)
	if (
		not travel.person.is_finite()
		or not travel.car.is_finite()
		or (travel.aboard and (p_map != c_map or not travel.map.vehicle_allowed))
		or not car_world.vehicle_allowed
		or not travel.fits_on(car_world, travel.car, travel.angle)
		or (not travel.aboard and not travel.safe_on_foot(travel.person))
	):
		return {}
	var order := Order.new()
	if not quests.get("pump_order") is Dictionary or not order.restore(quests.pump_order):
		return {}
	var cargo := Cargo.new()
	if ver == VERSION:
		var raw_cargo = data.get("cargo")
		if not raw_cargo is Dictionary or not cargo.restore(raw_cargo):
			return {}
	if order.pump == "handed" and cargo.total_count("pump_motor") > 0:
		return {}
	return {"travel": travel, "order": order, "cargo": cargo}


## The pickup is longer than the car it replaced, so what an older save left close to a wall may need a little room.
## The nearest good spot within reach, or INF.
func nudge(at: Vector2, good: Callable, within: float) -> Vector2:
	if good.call(at):
		return at
	for reach: float in [.1, .2, .3, .45, .6, .8, 1., 1.4, 1.8, 2.2]:
		if reach > within:
			break
		for i in 16:
			var p := at + Vector2.from_angle(i * TAU / 16.) * reach
			if good.call(p):
				return p
	return Vector2.INF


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


## Whether anything was ever kept here, readable or not.
func has(slot: String) -> bool:
	return FileAccess.file_exists(file_path(slot)) or FileAccess.file_exists(file_path(slot) + ".bak")


func read(slot: String) -> Dictionary:
	message = ""
	var path := file_path(slot)
	for src in [path, path + ".bak"]:
		if not FileAccess.file_exists(src):
			continue
		var data := read_data(src)
		if data.has("version") and _version_int(data.version) not in [LEGACY_VERSION, VERSION]:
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


func write(slot: String, travel: Travel, order: Order, cargo: Cargo = null) -> bool:
	# Also protect manual slots that have not yet been loaded this session.
	var path := file_path(slot)
	var existing := read(slot)
	if locked.has(slot):
		return false
	message = "save.error"
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		return false
	var temp := path + ".tmp"
	if not write_temp(temp, encode(travel, order, cargo)):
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
