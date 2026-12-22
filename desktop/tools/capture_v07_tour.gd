extends SceneTree
## Scene Factory v1.0 Visual & Interactive Verification Harness for v0.7:
## Renders real Mobile Vulkan frames of:
##   1. Greystone Garage portal approach (regression check)
##   2. Greystone Garage Interior (garage_room)
##   3. Cargo Transfer UI panel (checks zero text overflow in zh_CN & en)
##   4. West Bank Depot Yard (west_depot, 90% decay + Route B hero prop_pump_motor)
##   5. West Bank Depot after picking up pump_motor & loading into Half-Track

const OUT_SIZE := Vector2i(1280, 720)
const Cargo = preload("res://gameplay/cargo_ledger.gd")
var out_dir := ""


func _initialize():
	call_deferred("_run")


func _capture(filename: String, frames := 4):
	for _i in frames:
		await process_frame
		await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	if im.get_size() != OUT_SIZE:
		im.resize(OUT_SIZE.x, OUT_SIZE.y, Image.INTERPOLATE_BILINEAR)
	im.save_png(out_dir.path_join(filename))
	print("CAPTURED ", filename)


func _run():
	var argv := OS.get_cmdline_user_args()
	out_dir = argv[0] if argv.size() > 0 else "/tmp/v07_tour"
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = OUT_SIZE
	root.content_scale_size = OUT_SIZE
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP

	var packed: PackedScene = load("res://yard.tscn")
	var yard = packed.instantiate()
	root.add_child(yard)
	await process_frame
	await process_frame

	# 1. Greystone Garage doorway portal prompt
	yard.sim.aboard = false
	yard.sim.person = Vector2(-8.35, 0.85)
	yard.stage.reset(yard.sim)
	yard.stage.view = Vector2(-3.6, 0.2)
	yard.stage.sync_cargo(yard.cargo)
	await _capture("01_greystone_garage_door.png", 4)

	# 2. Enter Greystone Garage Interior via real portal seam
	var p_in: Dictionary = yard.sim.map.nearby_portal(yard.sim.person, false)
	assert(not p_in.is_empty() and yard.enter_portal(p_in), "Failed entering garage_room")
	yard.sim.person = Vector2(-1.35, -0.35)
	yard.stage.reset(yard.sim)
	yard.stage.cam.size = 14.2
	await _capture("02_garage_room_interior.png", 4)

	# 3. Open Cargo Transfer UI on garage_bench & verify zero overflow in zh_CN and en
	var bench: Dictionary = yard.sim.map.nearby_container(yard.sim.person, false)
	assert(not bench.is_empty(), "Garage bench container not found")
	yard.book.open_cargo(bench, yard.sim.near())
	await _capture("03_cargo_panel_zh.png", 3)
	assert(not yard.book.overflow, "Chinese cargo panel overflowed!")
	TranslationServer.set_locale("en")
	await _capture("03b_cargo_panel_en.png", 2)
	assert(not yard.book.overflow, "English cargo panel overflowed!")
	TranslationServer.set_locale("zh_CN")
	yard.book.open("")

	# 4. Exit garage, drive through West Gate to West Bank Depot Yard!
	yard.sim.person = Vector2(0.0, 2.25)
	var p_out: Dictionary = yard.sim.map.nearby_portal(yard.sim.person, false)
	assert(yard.enter_portal(p_out), "Failed leaving garage_room")
	yard.sim.aboard = true
	yard.sim.car = Vector2(-38.0, 3.12)
	yard.sim.angle = PI
	var p_west: Dictionary = yard.sim.map.nearby_portal(yard.sim.car, true)
	assert(yard.enter_portal(p_west), "Failed driving to west_depot")
	# Park Half-Track cleanly near Bay 1 loading dock to frame shed + motor + crane + boxcar + sea!
	yard.sim.car = Vector2(-4.8, 1.4)
	yard.sim.angle = PI
	yard.sim.aboard = false
	yard.sim.person = Vector2(-9.6, -1.2)
	yard.stage.reset(yard.sim)
	yard.stage.partner_pos = Vector2(-8.2, -0.9)
	yard.stage.view = Vector2(-6.4, 0.35)
	yard.stage.cam.size = 24.8
	yard.stage.sync_cargo(yard.cargo)
	await _capture("04_west_depot_yard.png", 5)

	# 5. Pick up pump_motor from Bay 1 Loading Rack -> Pack -> Truck and verify visual disappears!
	var crate_loc := Cargo.container_loc("depot_motor_crate")
	assert(yard.cargo.transfer("pump_motor", crate_loc, Cargo.PACK).ok, "Failed taking motor")
	assert(yard.cargo.transfer("pump_motor", Cargo.PACK, Cargo.TRUCK).ok, "Failed loading motor")
	yard.stage.sync_cargo(yard.cargo)
	yard.sim.person = Vector2(-6.2, 0.2)
	yard.stage.partner_pos = Vector2(-7.5, 0.4)
	yard.book.open_cargo({}, true)
	await _capture("05_west_depot_loaded_truck.png", 3)
	assert(not yard.book.overflow, "Truck cargo panel overflowed!")
	yard.book.open("")
	await _capture("05b_west_depot_motor_taken.png", 3)

	# 6. Return to Greystone: capture Center Plaza (dry salt basin horizon, tarped half-track, toll stumps, turbine)
	yard.sim.aboard = true
	yard.sim.car = Vector2(11.6, 3.1)
	var p_back: Dictionary = yard.sim.map.nearby_portal(yard.sim.car, true)
	assert(yard.enter_portal(p_back), "Failed returning to greystone")
	yard.sim.aboard = false
	yard.sim.car = Vector2(-1.6, 3.3)
	yard.sim.angle = 0.0
	yard.sim.person = Vector2(-2.2, 4.9)
	yard.stage.reset(yard.sim)
	yard.stage.view = Vector2(-1.8, 1.2)
	yard.stage.cam.size = 25.5
	await _capture("06_greystone_plaza_v3.png", 5)

	# 7. East Living Quarter: Greystone Bunkhouse + Communal Courtyard + Salt Lane + Rusty + Villagers
	yard.sim.person = Vector2(33.1, 16.2)
	yard.stage.reset(yard.sim)
	yard.stage.view = Vector2(29.8, 13.0)
	yard.stage.cam.size = 24.8
	await _capture("07_greystone_bunkhouse_yard.png", 5)

	# 8. Enter Greystone Bunkhouse Interior -> walk to Cal's corner bunk & old tin box!
	var p_bunk: Dictionary = yard.sim.map.nearby_portal(yard.sim.person, false)
	assert(not p_bunk.is_empty() and yard.enter_portal(p_bunk), "Failed entering bunkhouse")
	yard.sim.person = Vector2(2.6, -1.6)
	yard.stage.reset(yard.sim)
	yard.stage.cam.size = 15.8
	await _capture("08_bunkhouse_interior.png", 5)
	yard.sim.person = Vector2(0.0, 2.55)
	assert(yard.enter_portal(yard.sim.map.nearby_portal(yard.sim.person, false)), "Failed leaving bunkhouse")

	# 9. Far-East Seawall: Water Tanker Apron + Old Lighthouse Keeper's Ruin Exterior & Interior Blind-Box!
	yard.sim.person = Vector2(34.0, 0.45)
	yard.stage.reset(yard.sim)
	yard.stage.view = Vector2(28.5, -1.0)
	yard.stage.cam.size = 24.8
	await _capture("09a_keeper_ruin_and_tanker.png", 4)
	var p_ruin: Dictionary = yard.sim.map.nearby_portal(yard.sim.person, false)
	assert(not p_ruin.is_empty() and yard.enter_portal(p_ruin), "Failed entering keeper_ruin")
	yard.sim.person = Vector2(-1.6, -0.5)
	yard.stage.reset(yard.sim)
	yard.stage.cam.size = 14.2
	await _capture("09b_keeper_ruin_interior.png", 5)
	yard.sim.person = Vector2(0.0, 2.15)
	assert(yard.enter_portal(yard.sim.map.nearby_portal(yard.sim.person, false)), "Failed leaving keeper_ruin")

	# 10. Salt Lane / Bounty Board + Tarped Half-Track Side Yard + Westgate Inn & Salvage Crane Yard
	yard.sim.person = Vector2(14.0, 17.5)
	yard.stage.reset(yard.sim)
	yard.stage.view = Vector2(11.0, 14.8)
	yard.stage.cam.size = 24.8
	await _capture("10_salt_lane_and_mail.png", 4)

	yard.sim.person = Vector2(-11.8, 0.7)
	yard.stage.reset(yard.sim)
	yard.stage.view = Vector2(-10.2, -0.6)
	yard.stage.cam.size = 22.0
	await _capture("11_tarped_halftrack_yard.png", 4)

	yard.sim.person = Vector2(-33.5, 4.2)
	yard.stage.reset(yard.sim)
	yard.stage.view = Vector2(-31.5, 5.2)
	yard.stage.cam.size = 26.5
	await _capture("12_west_inn_and_salvage.png", 4)

	yard.sim.person = Vector2(-14.2, 17.5)
	yard.stage.reset(yard.sim)
	yard.stage.view = Vector2(-14.5, 14.8)
	yard.stage.cam.size = 23.5
	await _capture("13_south_clinic_and_vera.png", 4)

	print("V07 VISUAL TOUR PASS")
	quit(0)
