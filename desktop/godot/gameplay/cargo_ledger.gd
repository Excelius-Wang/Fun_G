extends RefCounted
## Single source of truth for v0.7 item ownership, containers, on-foot pack, and truck cargo.
## Capacities below are trial inputs per docs/balance.md (not finalized balance constants):
##   Pack:  4 slots / 25 kg  (allows carrying pump_motor alone, forces stashing spare_belt first)
##   Truck: 6 slots / 60 kg  (allows motor + core + 1 relay OR motor + core + belt, not everything)
## Quest items consume 0 weight and 0 slots (Route A + Scheme L3 consensus).

const PACK := "pack"
const TRUCK := "truck"

const TRIAL_PACK_SLOTS := 4
const TRIAL_PACK_MAX_WEIGHT := 25
const TRIAL_TRUCK_SLOTS := 6
const TRIAL_TRUCK_MAX_WEIGHT := 60

const ITEMS := {
	"spare_belt": {"name_key": "item.spare_belt", "weight": 6, "slots": 1, "category": "part"},
	"pump_motor": {"name_key": "item.pump_motor", "weight": 24, "slots": 2, "category": "heavy"},
	"salvage_core": {"name_key": "item.salvage_core", "weight": 14, "slots": 1, "category": "core"},
	"relay_pack": {"name_key": "item.relay_pack", "weight": 22, "slots": 2, "category": "salvage"},
	"motor_rubbing": {"name_key": "item.motor_rubbing", "weight": 0, "slots": 0, "category": "quest"},
	"sea_postcard": {"name_key": "item.sea_postcard", "weight": 0, "slots": 0, "category": "quest"},
	"med_kit": {"name_key": "item.med_kit", "weight": 2, "slots": 1, "category": "supply"},
	"beacon_log": {"name_key": "item.beacon_log", "weight": 0, "slots": 0, "category": "quest"},
	"beacon_lens": {"name_key": "item.beacon_lens", "weight": 5, "slots": 1, "category": "salvage"},
}

const KNOWN_CONTAINERS := [
	"garage_bench",
	"cal_tin_box",
	"keeper_chest",
	"depot_motor_crate",
	"depot_side_locker",
	"depot_scrap_bin",
]

const INITIAL_STOCK := {
	"garage_bench": {"spare_belt": 1},
	"cal_tin_box": {"sea_postcard": 1, "med_kit": 1},
	"keeper_chest": {"beacon_log": 1, "beacon_lens": 1},
	"depot_motor_crate": {"pump_motor": 1},
	"depot_side_locker": {"salvage_core": 1},
	"depot_scrap_bin": {"relay_pack": 2},
}

var _bins := {}


func _init():
	reset()


static func container_loc(container_id: String) -> String:
	return "container:" + container_id


static func is_valid_loc(loc: String) -> bool:
	if loc == PACK or loc == TRUCK:
		return true
	if loc.begins_with("container:"):
		return loc.trim_prefix("container:") in KNOWN_CONTAINERS
	return false


func reset() -> void:
	_bins = {PACK: {}, TRUCK: {}}
	for cid in KNOWN_CONTAINERS:
		var stock: Dictionary = INITIAL_STOCK.get(cid, {})
		_bins[container_loc(cid)] = stock.duplicate()


func items_at(loc: String) -> Dictionary:
	if not _bins.has(loc):
		return {}
	return _bins[loc].duplicate()


func count_at(loc: String, item_id: String) -> int:
	if not _bins.has(loc):
		return 0
	return int(_bins[loc].get(item_id, 0))


func total_count(item_id: String) -> int:
	var sum := 0
	for loc in _bins:
		sum += int(_bins[loc].get(item_id, 0))
	return sum


func weight_of(loc: String) -> int:
	if not _bins.has(loc):
		return 0
	var total := 0
	for item_id in _bins[loc]:
		var qty: int = int(_bins[loc][item_id])
		total += int(ITEMS[item_id].weight) * qty
	return total


func slots_of(loc: String) -> int:
	if not _bins.has(loc):
		return 0
	var total := 0
	for item_id in _bins[loc]:
		var qty: int = int(_bins[loc][item_id])
		total += int(ITEMS[item_id].slots) * qty
	return total


func truck_total_load(aboard: bool) -> int:
	# Every item is counted once and only once (docs/balance.md):
	# when aboard, on-foot pack weight rides inside the vehicle alongside truck cargo.
	return weight_of(TRUCK) + (weight_of(PACK) if aboard else 0)


func can_fit(loc: String, item_id: String, qty: int) -> String:
	if not ITEMS.has(item_id):
		return "cargo.unknown_item"
	var add_w := int(ITEMS[item_id].weight) * qty
	var add_s := int(ITEMS[item_id].slots) * qty
	if loc == PACK:
		if slots_of(PACK) + add_s > TRIAL_PACK_SLOTS:
			return "cargo.pack_full"
		if weight_of(PACK) + add_w > TRIAL_PACK_MAX_WEIGHT:
			return "cargo.pack_overweight"
	elif loc == TRUCK:
		if slots_of(TRUCK) + add_s > TRIAL_TRUCK_SLOTS:
			return "cargo.truck_full"
		if weight_of(TRUCK) + add_w > TRIAL_TRUCK_MAX_WEIGHT:
			return "cargo.truck_overweight"
	return ""


func transfer(item_id: String, from_loc: String, to_loc: String, qty := 1) -> Dictionary:
	if not ITEMS.has(item_id):
		return {"ok": false, "error": "cargo.unknown_item"}
	if qty <= 0:
		return {"ok": false, "error": "cargo.invalid_qty"}
	if from_loc == to_loc:
		return {"ok": false, "error": "cargo.same_location"}
	if not is_valid_loc(from_loc) or not is_valid_loc(to_loc):
		return {"ok": false, "error": "cargo.unknown_location"}
	var avail := count_at(from_loc, item_id)
	if avail < qty:
		return {"ok": false, "error": "cargo.not_enough"}
	var fit_err := can_fit(to_loc, item_id, qty)
	if not fit_err.is_empty():
		return {"ok": false, "error": fit_err}
	# Atomic commit: all preconditions passed.
	var rem := avail - qty
	if rem == 0:
		_bins[from_loc].erase(item_id)
	else:
		_bins[from_loc][item_id] = rem
	_bins[to_loc][item_id] = count_at(to_loc, item_id) + qty
	return {"ok": true, "error": ""}


func grant_quest_item(item_id: String) -> bool:
	if not ITEMS.has(item_id) or ITEMS[item_id].category != "quest":
		return false
	if count_at(PACK, item_id) == 0:
		_bins[PACK][item_id] = 1
	return true


## Hands one over to somebody for good, out of the pack or off the truck.
func give(item_id: String) -> bool:
	for loc in [PACK, TRUCK]:
		if count_at(loc, item_id) > 0:
			_bins[loc][item_id] -= 1
			if _bins[loc][item_id] == 0:
				_bins[loc].erase(item_id)
			return true
	return false


func snapshot() -> Dictionary:
	var out := {}
	for loc in _bins:
		var copy := {}
		for item_id in _bins[loc]:
			copy[item_id] = int(_bins[loc][item_id])
		out[loc] = copy
	return out


func restore(data: Dictionary) -> bool:
	if not data is Dictionary:
		return false
	var candidate := {PACK: {}, TRUCK: {}}
	for cid in KNOWN_CONTAINERS:
		candidate[container_loc(cid)] = {}
	for raw_loc in data:
		if not raw_loc is String or not is_valid_loc(raw_loc):
			return false
		var raw_bin = data[raw_loc]
		if not raw_bin is Dictionary:
			return false
		for raw_item in raw_bin:
			if not raw_item is String or not ITEMS.has(raw_item):
				return false
			var raw_qty = raw_bin[raw_item]
			if not (raw_qty is int or (raw_qty is float and is_finite(raw_qty) and float(int(raw_qty)) == raw_qty)):
				return false
			var qty := int(raw_qty)
			if qty <= 0:
				return false
			candidate[raw_loc][raw_item] = qty
	# Validate capacity invariants before replacing live state.
	var p_w := 0
	var p_s := 0
	for item_id in candidate[PACK]:
		var q: int = candidate[PACK][item_id]
		p_w += int(ITEMS[item_id].weight) * q
		p_s += int(ITEMS[item_id].slots) * q
	if p_s > TRIAL_PACK_SLOTS or p_w > TRIAL_PACK_MAX_WEIGHT:
		return false
	var t_w := 0
	var t_s := 0
	for item_id in candidate[TRUCK]:
		var q: int = candidate[TRUCK][item_id]
		t_w += int(ITEMS[item_id].weight) * q
		t_s += int(ITEMS[item_id].slots) * q
	if t_s > TRIAL_TRUCK_SLOTS or t_w > TRIAL_TRUCK_MAX_WEIGHT:
		return false
	_bins = candidate
	return true
