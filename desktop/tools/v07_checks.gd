extends SceneTree
## Headless vertical-slice tests for v0.7 core seams:
##   1. WorldMap & multi-map Travel (on-foot interior portals leave car parked; highway portals move vehicle)
##   2. CargoLedger (containers, finite pack/truck capacity, atomic transfers, weight & conservation invariants)
##   3. SaveStore v2 (multi-map + cargo persistence, lossless v1 migration, .bak fallback, future-version lock)
const Travel = preload("res://actors/travel.gd")
const WorldMap = preload("res://world/world_map.gd")
const Cargo = preload("res://gameplay/cargo_ledger.gd")
const Story = preload("res://gameplay/pump_order.gd")
const Save = preload("res://persistence/save_store.gd")
const Stage = preload("res://world/stage.gd")

var count := 0
var errors := 0


func expect(ok: bool, label: String):
	count += 1
	if not ok:
		print("FAIL ", label)
		errors += 1


func test_world_map_and_portals():
	expect(WorldMap.has_map("greystone"), "greystone map registered")
	expect(WorldMap.has_map("garage_yard"), "garage_yard map registered")
	expect(WorldMap.has_map("garage_room"), "garage_room map registered")
	expect(WorldMap.has_map("bunkhouse"), "bunkhouse map registered")
	expect(WorldMap.has_map("keeper_ruin"), "keeper_ruin map registered")
	expect(WorldMap.has_map("west_depot"), "west_depot map registered")
	expect(not WorldMap.has_map("nonexistent_void"), "unknown map rejected")

	# On-foot interior entry leaves truck parked on greystone
	var sim := Travel.new()
	var parked_car := sim.car
	var parked_angle := sim.angle
	expect(sim.person_map == "greystone" and sim.car_map == "greystone", "starts on greystone")
	sim.person = Vector2(-8.35, 0.85)
	var enter_garage := sim.map.nearby_portal(sim.person, false)
	expect(not enter_garage.is_empty() and enter_garage.target_map == "garage_yard", "garage frontage portal found on foot")
	expect(sim.map.nearby_portal(sim.person, true).get("id", "") == "drive_to_garage_yard", "vehicle gets its own way to the shop")
	expect(sim.use_portal(enter_garage) and sim.person_map == "garage_yard" and sim.safe_on_foot(sim.person), "walk to the shop front")
	expect(sim.car_map == "greystone" and sim.car == parked_car and not sim.near(), "truck waits in the old street")
	sim.person = Vector2(-4.0, 0.4)
	enter_garage = sim.map.nearby_portal(sim.person, false)
	expect(enter_garage.get("target_map", "") == "garage_room", "office door found on foot")
	expect(sim.map.nearby_portal(sim.person, true).is_empty(), "vehicle cannot use interior door portal")
	expect(sim.use_portal(enter_garage), "enter garage interior on foot")
	expect(sim.person_map == "garage_room", "person moved to garage_room")
	expect(sim.car_map == "greystone", "truck remained on greystone")
	expect(sim.car == parked_car and sim.angle == parked_angle, "parked truck pose preserved")
	expect(not sim.near() and not sim.switch_seat(), "cannot board truck from indoors")
	expect(sim.safe_on_foot(sim.person), "indoor arrival point is walkable")

	# Indoors cannot collide with phantom truck parked outdoors
	var indoor_at_car := parked_car.clamp(sim.map.yard.position + Vector2.ONE, sim.map.yard.end - Vector2.ONE)
	expect(sim.open_ground(indoor_at_car, Travel.FOOT_RADIUS) == sim.safe_on_foot(indoor_at_car), "no phantom outdoor car indoors")

	# Walk back outside: truck is still right where we left it
	var leave_garage := sim.map.nearby_portal(sim.person, false)
	expect(not leave_garage.is_empty() and leave_garage.target_map == "garage_yard", "garage exit portal found")
	expect(sim.use_portal(leave_garage) and sim.safe_on_foot(sim.person), "step out in front of the shop")
	sim.person = Vector2(10.4, 3.4)
	expect(sim.use_portal(sim.map.nearby_portal(sim.person, false)), "walk back into the old street")
	expect(sim.person_map == "greystone" and sim.car_map == "greystone", "reunited with truck on greystone")
	expect(sim.car == parked_car, "truck still parked at original spot")
	expect(sim.safe_on_foot(sim.person), "outdoor return point safe")

	# On-foot interior entries for Greystone Bunkhouse and Old Lighthouse Keeper's Ruin
	for pair in [
		[Vector2(33.1, 16.05), "bunkhouse", "cal_tin_box", "sea_postcard", "med_kit"],
		[Vector2(34.0, 0.35), "keeper_ruin", "keeper_chest", "beacon_log", "beacon_lens"],
	]:
		sim.person = pair[0]
		var enter_p := sim.map.nearby_portal(sim.person, false)
		expect(not enter_p.is_empty() and enter_p.target_map == pair[1], "portal found for " + String(pair[1]))
		expect(sim.use_portal(enter_p), "enter " + String(pair[1]))
		expect(sim.person_map == pair[1] and sim.car_map == "greystone", "truck stays outdoors on greystone while in " + String(pair[1]))
		var leave_p := sim.map.nearby_portal(sim.person, false)
		expect(not leave_p.is_empty() and leave_p.target_map == "greystone", "exit portal found in " + String(pair[1]))
		expect(sim.use_portal(leave_p) and sim.person_map == "greystone" and sim.safe_on_foot(sim.person), "return safely from " + String(pair[1]))

	# Highway portal with vehicle moves driver + truck together to west_depot and back
	sim = Travel.new()
	sim.aboard = true
	sim.car = Vector2(-38.0, 3.12)
	sim.angle = PI
	expect(sim.fits(sim.car, sim.angle), "west gate staging fits")
	var to_depot := sim.map.nearby_portal(sim.car, true)
	expect(not to_depot.is_empty() and to_depot.target_map == "west_depot", "west gate portal accepts vehicle")
	expect(sim.use_portal(to_depot), "drive through west gate to west_depot")
	expect(sim.person_map == "west_depot" and sim.car_map == "west_depot" and sim.aboard, "driver + truck arrived at west_depot")
	expect(sim.fits(sim.car, sim.angle) and sim.speed == 0.0, "arrived cleanly halted and clear")
	expect(sim.switch_seat() and sim.safe_on_foot(sim.person), "can exit truck at west_depot")
	expect(sim.switch_seat() and sim.aboard, "can re-board truck at west_depot")

	# Drive back east to Greystone
	var back_home := sim.map.nearby_portal(sim.car, true)
	expect(not back_home.is_empty() and back_home.target_map == "greystone", "depot east gate returns to greystone")
	expect(sim.use_portal(back_home), "drive back to greystone")
	expect(sim.person_map == "greystone" and sim.car_map == "greystone" and sim.aboard, "returned safely to greystone")
	expect(sim.fits(sim.car, sim.angle), "returned car fits on North Shore Road")

	# Invalid / disallowed portals fail cleanly without mutating state
	var before_map := sim.person_map
	var before_car := sim.car
	expect(not sim.use_portal({"target_map": "does_not_exist", "allow_vehicle": true, "target_foot": Vector2.ZERO, "target_car": Vector2.ZERO, "target_angle": 0.0}), "unknown target_map fails")
	expect(not sim.use_portal(enter_garage), "aboard vehicle cannot force interior portal")
	expect(sim.person_map == before_map and sim.car == before_car, "failed portal leaves state intact")


func test_cargo_ledger():
	var ledger := Cargo.new()
	var bench := Cargo.container_loc("garage_bench")
	var motor_crate := Cargo.container_loc("depot_motor_crate")
	var side_locker := Cargo.container_loc("depot_side_locker")
	var scrap_bin := Cargo.container_loc("depot_scrap_bin")

	# Initial deterministic contents & zero pack/truck load
	expect(ledger.count_at(bench, "spare_belt") == 1, "garage bench starts with 1 spare_belt")
	expect(ledger.count_at(motor_crate, "pump_motor") == 1, "depot crate starts with 1 pump_motor")
	expect(ledger.count_at(side_locker, "salvage_core") == 1, "depot locker starts with 1 salvage_core")
	expect(ledger.count_at(scrap_bin, "relay_pack") == 2, "depot bin starts with 2 relay_pack")
	expect(ledger.weight_of(Cargo.PACK) == 0 and ledger.slots_of(Cargo.PACK) == 0, "pack starts empty")
	expect(ledger.weight_of(Cargo.TRUCK) == 0 and ledger.slots_of(Cargo.TRUCK) == 0, "truck starts empty")

	# Track initial global totals to verify strict conservation across all operations
	var initial_totals := {}
	for item_id in Cargo.ITEMS:
		initial_totals[item_id] = ledger.total_count(item_id)

	# 1. Take spare_belt from garage_bench -> pack; second take fails cleanly
	var r1 := ledger.transfer("spare_belt", bench, Cargo.PACK)
	expect(r1.ok and ledger.count_at(bench, "spare_belt") == 0 and ledger.count_at(Cargo.PACK, "spare_belt") == 1, "take belt into pack")
	var r1_dup := ledger.transfer("spare_belt", bench, Cargo.PACK)
	expect(not r1_dup.ok and r1_dup.error == "cargo.not_enough", "duplicate take fails")

	# 2. Boarding weight invariant (balance.md): moving belt pack -> truck transfers weight without double-counting
	var load_aboard_before := ledger.truck_total_load(true)
	expect(load_aboard_before == 6, "aboard load counts pack once")
	expect(ledger.truck_total_load(false) == 0, "on-foot truck load excludes pack")
	var r2 := ledger.transfer("spare_belt", Cargo.PACK, Cargo.TRUCK)
	expect(r2.ok and ledger.weight_of(Cargo.PACK) == 0 and ledger.weight_of(Cargo.TRUCK) == 6, "stash belt into truck")
	expect(ledger.truck_total_load(true) == load_aboard_before, "total vehicle load invariant after stashing")

	# 3. Pack weight limit choice: carrying salvage_core (14) + pump_motor (24) = 38 > 25 fails atomically
	expect(ledger.transfer("salvage_core", side_locker, Cargo.PACK).ok, "pick up salvage_core (14kg)")
	var r_heavy := ledger.transfer("pump_motor", motor_crate, Cargo.PACK)
	expect(not r_heavy.ok and r_heavy.error == "cargo.pack_overweight", "cannot carry core + pump_motor together")
	expect(ledger.count_at(motor_crate, "pump_motor") == 1 and ledger.count_at(Cargo.PACK, "pump_motor") == 0, "failed transfer leaves both sides untouched")

	# Stash core in truck, then carry pump_motor (24 <= 25) -> truck (6 + 14 + 24 = 44 <= 60)
	expect(ledger.transfer("salvage_core", Cargo.PACK, Cargo.TRUCK).ok, "load salvage_core into truck")
	expect(ledger.transfer("pump_motor", motor_crate, Cargo.PACK).ok, "carry pump_motor with empty pack")
	expect(ledger.transfer("pump_motor", Cargo.PACK, Cargo.TRUCK).ok, "load pump_motor into truck")
	expect(ledger.weight_of(Cargo.TRUCK) == 44 and ledger.slots_of(Cargo.TRUCK) == 4, "truck holds belt+core+motor (44kg, 4 slots)")

	# 4. Truck overweight choice: relay_pack (22) -> pack succeeds, then pack -> truck (44 + 22 = 66 > 60) fails atomically
	expect(ledger.transfer("relay_pack", scrap_bin, Cargo.PACK).ok, "lift 1 relay_pack into pack")
	var r_over := ledger.transfer("relay_pack", Cargo.PACK, Cargo.TRUCK)
	expect(not r_over.ok and r_over.error == "cargo.truck_overweight", "truck rejects overweight relay_pack")
	expect(ledger.count_at(Cargo.PACK, "relay_pack") == 1 and ledger.count_at(Cargo.TRUCK, "relay_pack") == 0, "item stays in pack on truck overweight")

	# Unload spare_belt (6kg) back to container/swap: 44 - 6 + 22 = 60kg exact fit!
	expect(ledger.transfer("spare_belt", Cargo.TRUCK, scrap_bin).ok, "swap out spare_belt")
	expect(ledger.transfer("relay_pack", Cargo.PACK, Cargo.TRUCK).ok, "relay_pack now fits exactly at 60kg")
	expect(ledger.weight_of(Cargo.TRUCK) == 60 and ledger.slots_of(Cargo.TRUCK) == 5, "exact 60kg load fits")

	# 5. Quest item consumes 0 weight and 0 slots (Route A + L3 consensus)
	ledger.grant_quest_item("motor_rubbing")
	expect(ledger.count_at(Cargo.PACK, "motor_rubbing") == 1, "quest item granted to pack")
	expect(ledger.weight_of(Cargo.PACK) == 0 and ledger.slots_of(Cargo.PACK) == 0, "quest item uses 0 weight and 0 slots")

	# 6. Conservation invariant across all non-quest world items
	for item_id in initial_totals:
		if item_id == "motor_rubbing":
			continue
		expect(ledger.total_count(item_id) == initial_totals[item_id], "conserved total for " + item_id)

	# 7. Snapshot / restore round-trip and bad snapshot rejection
	var snap := ledger.snapshot()
	var restored := Cargo.new()
	expect(restored.restore(snap) and restored.snapshot() == snap, "cargo snapshot round-trip")
	expect(not restored.restore({"pack": {"unknown_thing": 1}}), "reject unknown item in restore")
	expect(not restored.restore({"truck": {"pump_motor": 5}}), "reject overloaded truck in restore")
	expect(restored.snapshot() == snap, "failed restore does not corrupt state")


func test_save_store_v2():
	var folder := OS.get_cache_dir().path_join("FunG-v07-test-%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(folder)
	var store := Save.new(folder)

	# 1. Lossless in-memory migration of a legacy v1 Greystone save
	var v1_path := store.file_path(Save.AUTO)
	var v1_json := {
		"version": 1,
		"map": "greystone",
		"travel": {
			"foot": [-2.11, 3.58],
			"car": [1.46, 3.12],
			"angle": 0.0,
			"aboard": false,
		},
		"quests": {"pump_order": {"pump": "rubbing", "supper": "lamp"}},
	}
	var f := FileAccess.open(v1_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(v1_json))
	f.close()
	var migrated := store.read(Save.AUTO)
	expect(not migrated.is_empty(), "legacy v1 save loads cleanly")
	if not migrated.is_empty():
		expect(migrated.travel.person_map == "greystone" and migrated.travel.car_map == "greystone", "v1 migrates to greystone maps")
		expect(migrated.order.pump == "rubbing" and migrated.order.supper == "lamp", "v1 preserves quest state")
		expect(migrated.has("cargo") and migrated.cargo.count_at(Cargo.container_loc("garage_bench"), "spare_belt") == 1, "v1 initializes default cargo")

	# 2. Indoor player + outdoor parked truck + taken item round-trip
	var sim := Travel.new()
	var order := Story.new()
	var cargo := Cargo.new()
	sim.person = Vector2(-8.35, 0.85)
	expect(sim.use_portal(sim.map.nearby_portal(sim.person, false)), "shop front for save test")
	sim.person = Vector2(-4.0, 0.4)
	expect(sim.use_portal(sim.map.nearby_portal(sim.person, false)), "enter garage_room for save test")
	var bench := Cargo.container_loc("garage_bench")
	expect(cargo.transfer("spare_belt", bench, Cargo.PACK).ok, "take spare_belt indoors")
	expect(store.write(Save.AUTO, sim, order, cargo), "write v2 indoor/outdoor split save")
	var split := store.read(Save.AUTO)
	expect(not split.is_empty(), "read v2 split save")
	if not split.is_empty():
		expect(split.travel.person_map == "garage_room" and split.travel.car_map == "greystone", "restores indoor person and outdoor car")
		expect(split.cargo.count_at(Cargo.PACK, "spare_belt") == 1 and split.cargo.count_at(bench, "spare_belt") == 0, "restores pack and emptied container")

	# 3. Roadmap bookmark rollback check: bookmark before taking pump_motor at west_depot, then take & return, then reload bookmark
	var dep_sim := Travel.new()
	var dep_cargo := Cargo.new()
	dep_sim.aboard = true
	dep_sim.car = Vector2(-38.0, 3.12)
	dep_sim.angle = PI
	expect(dep_sim.use_portal(dep_sim.map.nearby_portal(dep_sim.car, true)), "drive to west_depot")
	expect(store.write(Save.MANUAL, dep_sim, order, dep_cargo), "save bookmark before taking motor")

	var crate := Cargo.container_loc("depot_motor_crate")
	expect(dep_sim.switch_seat(), "exit truck at west_depot")
	expect(dep_cargo.transfer("pump_motor", crate, Cargo.PACK).ok, "pick up pump_motor")
	expect(dep_cargo.transfer("pump_motor", Cargo.PACK, Cargo.TRUCK).ok, "load pump_motor into truck")
	expect(dep_sim.switch_seat(), "board truck with motor")
	expect(dep_sim.use_portal(dep_sim.map.nearby_portal(dep_sim.car, true)), "drive motor back to greystone")
	expect(store.write(Save.AUTO, dep_sim, order, dep_cargo), "autosave after returning with motor")

	var before_take := store.read(Save.MANUAL)
	expect(not before_take.is_empty(), "reload bookmark before taking motor")
	if not before_take.is_empty():
		expect(before_take.travel.person_map == "west_depot", "bookmark returns to west_depot")
		expect(before_take.cargo.count_at(crate, "pump_motor") == 1 and before_take.cargo.count_at(Cargo.TRUCK, "pump_motor") == 0, "bookmark restores motor in crate and empties truck")

	var after_return := store.read(Save.AUTO)
	expect(not after_return.is_empty(), "reload autosave after returning")
	if not after_return.is_empty():
		expect(after_return.travel.person_map == "greystone", "autosave stays in greystone")
		expect(after_return.cargo.count_at(crate, "pump_motor") == 0 and after_return.cargo.count_at(Cargo.TRUCK, "pump_motor") == 1, "autosave keeps motor in truck")

	# 4. Invalid v2 states rejected cleanly
	var bad := store.encode(sim, order, cargo)
	bad.travel.aboard = true
	expect(store.decode(bad).is_empty(), "reject aboard=true indoors")
	bad = store.encode(dep_sim, order, dep_cargo)
	bad.map = "ghost_town"
	expect(store.decode(bad).is_empty(), "reject unknown map")
	bad = store.encode(dep_sim, order, dep_cargo)
	bad.cargo = {"truck": {"pump_motor": 9}}
	expect(store.decode(bad).is_empty(), "reject invalid cargo")

	# 5. Corrupt primary falls back to .bak and future version locks slot
	var auto_path := store.file_path(Save.AUTO)
	f = FileAccess.open(auto_path, FileAccess.WRITE)
	f.store_string("{broken")
	f.close()
	var recovered := store.read(Save.AUTO)
	expect(not recovered.is_empty() and store.message == "save.backup", "v2 corrupt primary recovers from .bak")
	f = FileAccess.open(auto_path, FileAccess.WRITE)
	f.store_string('{"version": 99}')
	f.close()
	expect(not store.write(Save.AUTO, dep_sim, order, dep_cargo) and store.message == "save.incompatible", "v2 protects future save version")

	# Clean up test folder
	for slot_name in [Save.AUTO, Save.MANUAL]:
		var p := store.file_path(slot_name)
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
		if FileAccess.file_exists(p + ".bak"):
			DirAccess.remove_absolute(p + ".bak")
	DirAccess.remove_absolute(folder)


func test_partner_follow_smoothness():
	var stage := Stage.new()
	var sim := Travel.new()
	sim.person = Vector2(-12.0, 3.12)
	sim.car = Vector2(-20.0, 3.12)
	stage.partner_pos = sim.person + Vector2(-1.32, 0.0)
	stage.trail = [stage.partner_pos, sim.person]
	var dt := 1.0 / 60.0

	# 1. Default run for 3 seconds (180 frames): Mina must match speed without falling behind or oscillating!
	var run_flips := 0
	var prev_run := false
	var max_gap_run := 0.0
	for i in 180:
		sim.advance(Vector2.RIGHT, false, dt, false)
		stage.step_partner_follow(sim, dt)
		if i == 15:
			prev_run = stage.partner_running
		elif i > 15:
			max_gap_run = maxf(max_gap_run, sim.person.distance_to(stage.partner_pos))
			if stage.partner_running != prev_run:
				run_flips += 1
			prev_run = stage.partner_running
	expect(sim.running, "default on-foot movement is running")
	expect(max_gap_run < 1.85, "Mina keeps pace with running Cal (max gap %.2fm)" % max_gap_run)
	expect(stage.partner_running and run_flips == 0, "Mina runs smoothly with zero oscillation (flips=%d)" % run_flips)

	# 2. Shift stroll for 3 seconds (180 frames): Mina settles into steady walk with zero oscillation!
	var walk_flips := 0
	var settled_prev := false
	var max_gap_walk := 0.0
	for i in 180:
		sim.advance(Vector2.LEFT, false, dt, true)
		stage.step_partner_follow(sim, dt)
		if i == 45:
			settled_prev = stage.partner_running
		elif i > 45:
			max_gap_walk = maxf(max_gap_walk, sim.person.distance_to(stage.partner_pos))
			if stage.partner_running != settled_prev:
				walk_flips += 1
			settled_prev = stage.partner_running
	expect(not sim.running, "Shift switches on-foot to stroll")
	expect(max_gap_walk < 1.85, "Mina keeps pace with strolling Cal (max gap %.2fm)" % max_gap_walk)
	expect(not stage.partner_running and walk_flips == 0, "Mina stays steadily walking with zero stutter (flips=%d)" % walk_flips)
	for orphan in [stage.greystone_root, stage.cam, stage.truck, stage.walker, stage.partner]:
		if is_instance_valid(orphan) and orphan.get_parent() == null:
			orphan.free()
	stage.free()


func _initialize():
	test_world_map_and_portals()
	test_cargo_ledger()
	test_save_store_v2()
	test_partner_follow_smoothness()
	print("v0.7 checks: ", count, " failures: ", errors)
	quit(0 if errors == 0 else 1)
