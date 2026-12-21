extends SceneTree
## Scene Factory v1.0 Automated Quality Gate (runs headlessly on every macos.sh test):
##   Gate 1: Every registered WorldMap has valid walkable/drivable spawns and non-empty bounds.
##   Gate 2: Every portal connects to a valid destination with safe arrival AND a reciprocal return path.
##   Gate 3: Every container matches CargoLedger.KNOWN_CONTAINERS and has a reachable walkable stand spot.
##   Gate 4: Every map, portal, container, item, sign, cargo UI & error key is translated in zh_CN & en.
##   Gate 5: Scene builders (GarageRoomStage, WestDepotStage) instantiate cleanly with zero errors.

const WorldMap = preload("res://world/world_map.gd")
const Travel = preload("res://actors/travel.gd")
const Cargo = preload("res://gameplay/cargo_ledger.gd")
const GarageRoomStage = preload("res://world/maps/garage_room_stage.gd")
const BunkhouseStage = preload("res://world/maps/bunkhouse_stage.gd")
const KeeperRuinStage = preload("res://world/maps/keeper_ruin_stage.gd")
const WestDepotStage = preload("res://world/maps/west_depot_stage.gd")

var count := 0
var errors := 0


func expect(ok: bool, label: String):
	count += 1
	if not ok:
		print("FAIL ", label)
		errors += 1


func check_key(key: String):
	var val := tr(key)
	expect(not key.is_empty() and val != key and not val.is_empty(), "i18n " + TranslationServer.get_locale() + " " + key)


func check_maps_and_graph():
	var ids := WorldMap.all_ids()
	expect(ids.size() >= 3, "at least 3 registered maps")
	var seen_containers := {}
	for mid in ids:
		var m: WorldMap = WorldMap.for_id(mid)
		expect(m != null and m.id == mid, "map loads: " + mid)
		expect(m.yard.size.x > 4.0 and m.yard.size.y > 4.0, "valid yard bounds: " + mid)
		expect(m.open_ground(m.foot_spawn, Travel.FOOT_RADIUS), "foot_spawn open: " + mid)
		var sim := Travel.new(mid)
		if m.vehicle_allowed:
			expect(sim.fits_on(m, m.car_spawn, m.car_angle), "car_spawn fits: " + mid)
		expect(not m.portals.is_empty(), "map has at least one exit portal: " + mid)

		for portal in m.portals:
			var dest_id := String(portal.get("target_map", ""))
			var dest: WorldMap = WorldMap.for_id(dest_id)
			expect(dest != null, "portal target exists: " + mid + " -> " + dest_id)
			if dest == null:
				continue
			expect(dest.open_ground(portal.target_foot, Travel.FOOT_RADIUS), "portal target_foot open: " + mid + " -> " + dest_id)
			if bool(portal.get("allow_vehicle", false)):
				expect(dest.vehicle_allowed, "vehicle portal enters drivable map: " + mid + " -> " + dest_id)
				expect(sim.fits_on(dest, portal.target_car, float(portal.target_angle)), "portal target_car fits: " + mid + " -> " + dest_id)
			# Reciprocal return path check (no one-way softlocks!)
			var has_return := false
			for back in dest.portals:
				if String(back.get("target_map", "")) == mid:
					has_return = true
					break
			expect(has_return, "reciprocal return portal exists: " + dest_id + " -> " + mid)

		for c in m.containers:
			var cid := String(c.id)
			expect(cid in Cargo.KNOWN_CONTAINERS, "container registered in CargoLedger: " + cid)
			expect(not seen_containers.has(cid), "unique container id across maps: " + cid)
			seen_containers[cid] = true
			var reachable := false
			for ang_i in 12:
				var a := TAU * float(ang_i) / 12.0
				for dist: float in [0.65, 1.15, 1.65]:
					if dist <= float(c.reach):
						var stand: Vector2 = (c.pos as Vector2) + Vector2(cos(a), sin(a)) * dist
						if m.open_ground(stand, Travel.FOOT_RADIUS):
							reachable = true
							break
				if reachable:
					break
			expect(reachable, "container has walkable interact spot: " + cid)

	for cid in Cargo.KNOWN_CONTAINERS:
		expect(seen_containers.has(cid), "known CargoLedger container placed on a map: " + cid)


func check_translations():
	var extra_keys := [
		"sign.to_west_depot",
		"sign.to_greystone",
		"sign.west_depot_bay",
		"sign.west_depot_dispatch",
		"sign.auto_salvage",
		"place.bunkhouse",
		"notice.bunkhouse",
		"place.keeper_ruin",
		"place.tarped_halftrack",
		"notice.tarped_halftrack",
		"place.bounty_board",
		"notice.bounty_board",
		"cargo.title",
		"cargo.pack_summary",
		"cargo.truck_summary",
		"cargo.truck_far",
		"cargo.take",
		"cargo.put",
		"cargo.load",
		"cargo.unload",
		"cargo.empty_box",
		"cargo.close",
		"cargo.moved",
		"cargo.not_enough",
		"cargo.pack_full",
		"cargo.pack_overweight",
		"cargo.truck_full",
		"cargo.truck_overweight",
		"cargo.controls",
		"hud.portal",
		"hud.portal_drive",
		"hud.container",
		"hud.cargo",
	]
	for locale in ["zh_CN", "en"]:
		TranslationServer.set_locale(locale)
		for mid in WorldMap.all_ids():
			var m: WorldMap = WorldMap.for_id(mid)
			check_key(m.title_key)
			for p in m.portals:
				check_key(String(p.label_key))
			for c in m.containers:
				check_key(String(c.label_key))
		for item_id in Cargo.ITEMS:
			check_key(String(Cargo.ITEMS[item_id].name_key))
		for k in extra_keys:
			check_key(k)


func check_stage_builders():
	var sandbox := Node3D.new()
	root.add_child(sandbox)
	var g_res := GarageRoomStage.build(sandbox)
	expect(g_res.has("root") and g_res.item_nodes.has("garage_bench"), "GarageRoomStage builds cleanly")
	var b_res := BunkhouseStage.build(sandbox)
	expect(b_res.has("root") and b_res.item_nodes.has("cal_tin_box"), "BunkhouseStage builds cleanly")
	var k_res := KeeperRuinStage.build(sandbox)
	expect(k_res.has("root") and k_res.item_nodes.has("keeper_chest"), "KeeperRuinStage builds cleanly")
	var d_res := WestDepotStage.build(sandbox)
	expect(d_res.has("root") and d_res.has("road") and d_res.item_nodes.has("depot_motor_crate"), "WestDepotStage builds cleanly")
	sandbox.queue_free()


func _initialize():
	check_maps_and_graph()
	check_translations()
	check_stage_builders()
	print("Scene Factory checks: ", count, " failures: ", errors)
	quit(0 if errors == 0 else 1)
