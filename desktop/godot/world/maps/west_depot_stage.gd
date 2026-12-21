extends RefCounted
## Playable expedition map built via Scene Factory v1.0: West Bank Depot Yard (west_depot).
## Follows the ~90% wasteland decay tier (oldshore_arid): collapsed Bay 1 freight shed,
## wrecked dispatch shelter & broken crane pier, derailed steel freight car, highway barriers,
## and Route-B 2.5D hero prop_pump_motor resting on the Bay 1 loading rack!

const Parts = preload("res://world/parts.gd")
const Preset = preload("res://world/kit/region_preset.gd")
const ArchKit = preload("res://world/kit/architecture_kit.gd")
const PropKit = preload("res://world/kit/prop_card_kit.gd")
const Map = preload("res://world/streets.gd")
const Travel = preload("res://actors/travel.gd")
const Finish = Parts.Finish


static func build(parent: Node3D) -> Dictionary:
	var root := Node3D.new()
	root.name = "Map_west_depot"
	parent.add_child(root)

	var preset: Preset = Preset.oldshore_arid()
	var road_mat: ShaderMaterial = preset.make_ground(
		root,
		"WestDepotApron",
		Vector2(96.0, 48.0),
		Vector3(-1.0, 0.0, 6.0),
		Travel.BODY_SCALE,
		Vector2(-8.2, 2.8),
		Vector2(2.3, 1.1)
	)

	var built := Node3D.new()
	built.name = "WestDepotArchitecture"
	built.scale.y = Map.ELEVATION
	root.add_child(built)

	var g := Parts.new()
	g.exposed = true

	# 1. Obstacle 1: Collapsed Bay 1 Freight Shed (Rect2(-16.5, -7.8, 10.5, 4.6), x in [-16.5..-6.0], z in [-7.8..-3.2])
	# Scheme 3 Architecture: Real 3D hollow structural shell (0.70m deep recessed bays!) + protruding
	# concrete loading dock + 40 px/m AI cutout pixel facade & dock skins + real 3D open-rafter roof!
	g.chamfer_box(-11.25, 0.44, -5.50, 10.4, 0.88, 4.5, Parts.coat(preset.concrete, Finish.STONE), 0.04)
	# Rear structural wall pushed back to z=-4.75 so the two transparent facade cutouts expose 0.70m real 3D depth!
	ArchKit.wall_bay(g, preset, Vector3(-11.25, 0.0, -6.20), 10.1, 4.35, 2.9, preset.shale, Preset.DECAY_RUIN, 201)
	# Solid 3D side returns, center divider pier & lintel framing the two 0.70m deep hollow cargo bays
	for px: float in [-16.10, -11.25, -6.40]:
		var pw := 0.42 if px != -11.25 else 1.85
		g.box(px, 2.46, -4.40, pw, 3.16, 0.70, Parts.coat(preset.shale, Finish.STONE))
	g.box(-11.25, 3.55, -4.40, 10.1, 0.96, 0.70, Parts.coat(preset.concrete, Finish.STONE))
	# Dark interior chamber rear backdrop & salvaged timber planks nailed inside each 0.70m deep bay
	for bx: float in [-13.38, -9.13]:
		g.box(bx, 1.98, -4.72, 2.38, 2.25, 0.06, "191724")
		g.box(bx, 0.92, -4.38, 2.35, 0.08, 0.68, Parts.coat("3b343c", Finish.STONE))
		g.beam(Vector3(bx - 1.02, 1.24, -4.22), Vector3(bx + 0.96, 2.48, -4.22), 0.11, preset.timber)
		g.beam(Vector3(bx - 0.88, 2.26, -4.28), Vector3(bx + 0.92, 1.52, -4.28), 0.09, preset.dark_wood)
	ArchKit.corrugated_roof(g, preset, Vector3(-11.25, 4.18, -5.40), 10.8, 5.2, Preset.DECAY_RUIN, 202)
	# Heavy timber pallet skid right at Bay 1 loading dock (-10.5, -2.6) for the pump_motor
	g.chamfer_box(-10.50, 0.16, -2.65, 1.48, 0.32, 1.05, Parts.coat(preset.timber, Finish.TIMBER), 0.02)
	ArchKit.highway_debris(g, preset, Vector3(-6.8, 0.0, -3.5), "rubble_pile", 0.3, 203)

	# 2. Obstacle 2: Wrecked Dispatch Shelter & Broken Crane Pier (Rect2(-2.0, -7.8, 9.2, 4.2), x in [-2.0..7.2], z in [-7.8..-3.6])
	# Scheme 3 Architecture: 3D shell + 40 px/m AI weathered brick/plaster facade skin + leaning crane + 2.5D dispatch rack!
	ArchKit.wall_bay(g, preset, Vector3(2.60, 0.0, -5.70), 9.0, 4.85, 4.0, "6f5b52", 0.86, 204)
	ArchKit.corrugated_roof(g, preset, Vector3(2.60, 4.65, -5.60), 9.3, 4.6, 0.85, 205)
	# Leaning rusted gantry crane arm jutting over the north yard
	g.chamfer_box(-1.35, 3.25, -4.20, 0.46, 6.5, 0.46, Parts.coat(preset.oxide, Finish.IRON), 0.03)
	g.beam(Vector3(-1.35, 6.20, -4.20), Vector3(-5.80, 5.15, -3.10), 0.24, preset.oxide)
	g.beam(Vector3(-1.35, 4.70, -4.20), Vector3(-4.10, 5.55, -3.50), 0.12, preset.iron)
	# Hanging broken crane chain
	g.beam(Vector3(-5.20, 5.20, -3.22), Vector3(-5.20, 2.95, -3.22), 0.06, preset.steel)
	# Steel tool locker at container pos (2.6, -3.0)
	g.chamfer_box(2.60, 0.72, -3.35, 1.15, 1.44, 0.62, Parts.coat(preset.teal_paint, Finish.IRON), 0.025)
	g.box(2.60, 0.72, -3.02, 0.96, 1.24, 0.04, preset.iron)
	g.box(2.96, 0.78, -2.99, 0.08, 0.24, 0.04, preset.faded_cream)

	# 3. Obstacle 3: Derailed Steel Freight Boxcar (Rect2(-16.0, 6.2, 7.2, 4.2), x in [-16.0..-8.8], z in [6.2..10.4])
	ArchKit.highway_debris(g, preset, Vector3(-13.2, 0.0, 8.3), "rail_ties", 0.04, 206)
	ArchKit.highway_debris(g, preset, Vector3(-6.5, 0.0, 8.3), "rail_ties", 0.0, 207)
	var car_rot := Basis(Vector3.UP, 0.07) * Basis(Vector3.RIGHT, 0.05)
	g.chamfer_box(-12.40, 1.48, 8.25, 6.95, 2.38, 2.85, Parts.coat("7c4234", Finish.IRON), 0.04, car_rot)
	# Corrugated ribs & rusted bogie wheels under freight car
	for rx: float in [-15.2, -13.8, -12.4, -11.0, -9.6]:
		g.box(rx, 1.48, 6.82, 0.14, 2.26, 0.10, preset.iron, car_rot)
	g.chamfer_box(-12.40, 2.74, 8.25, 7.15, 0.18, 3.05, Parts.coat(preset.steel, Finish.IRON), 0.03, car_rot)
	# Derailed Freight Bin crate right at (-11.2, 5.6)
	ArchKit.highway_debris(g, preset, Vector3(-11.20, 0.0, 6.02), "wood_crate", -0.18, 208)

	# 4. Obstacle 4: Stacked Jersey Barriers, Guardrail & Rubble (Rect2(-1.8, 6.8, 4.8, 3.6))
	ArchKit.highway_debris(g, preset, Vector3(-0.3, 0.0, 7.6), "jersey_barrier", 0.14, 209)
	ArchKit.highway_debris(g, preset, Vector3(1.8, 0.0, 8.2), "jersey_barrier", -0.22, 210)
	ArchKit.highway_debris(g, preset, Vector3(0.5, 0.0, 9.3), "guardrail", 0.08, 211)
	ArchKit.highway_debris(g, preset, Vector3(0.8, 0.0, 8.4), "rubble_pile", 0.5, 212)

	# 5. Obstacle 5: Broken Highway Overpass Abutment (Rect2(6.8, 7.6, 5.4, 3.4))
	ArchKit.wall_bay(g, preset, Vector3(9.5, 0.0, 9.3), 5.1, 3.4, 3.1, preset.concrete, Preset.DECAY_RUIN, 213)
	ArchKit.highway_debris(g, preset, Vector3(8.2, 0.0, 7.5), "pipe_stack", 0.25, 214)

	# North yard perimeter fence posts & broken concrete curb separating yard from White Salt Sea cliff
	for i in range(-18, 17, 3):
		if i > -16 and i < 8:
			continue
		g.box(float(i), 0.52, -7.95, 0.15, 1.04, 0.15, preset.iron, Basis(Vector3.BACK, float(i % 3 - 1) * 0.12))
	g.bake(built, "WestDepotMesh")

	# Scene Factory Scheme 3: 40 art px/m AI facade skins (hd2d_facade.gdshader)
	PropKit.place_facade_skin(built, "Bay1FacadeSkin", "facade_west_depot_bay1", Vector3(-11.25, 2.46, -4.03), Vector2(10.10, 3.16), 0.56)
	PropKit.place_facade_skin(built, "Bay1DockSkin", "facade_west_depot_dock", Vector3(-11.25, 0.44, -3.22), Vector2(10.40, 0.88), 0.52)
	PropKit.place_facade_skin(built, "DispatchFacadeSkin", "facade_west_depot_dispatch", Vector3(2.60, 2.28, -3.68), Vector2(9.00, 4.55), 0.54)

	# Scene Factory Scheme C: 2D AI -> 2.5D flush wall attachments (hd2d_facade.gdshader)
	PropKit.place_wall_patch(built, "Bay1BreakerBox", "wall_depot_breaker", Vector3(-11.25, 2.24, -3.98), 0.92, 0.62)
	PropKit.place_wall_patch(built, "DispatchManifestRack", "wall_depot_dispatch", Vector3(2.55, 2.38, -3.64), 1.44, 0.62)

	# Weathered non-uniform signs mounted cleanly on the front fascia edge (never occluded by overhanging roof!)
	ArchKit.weathered_sign(built, preset, Vector3(-11.25, 4.32, -2.74), 4.6, 0.92, "sign.west_depot_bay", "stencil_concrete", 0.0)
	ArchKit.weathered_sign(built, preset, Vector3(2.60, 4.78, -3.22), 3.6, 0.82, "sign.west_depot_dispatch", "enamel_rust", 0.0)
	ArchKit.weathered_sign(root, preset, Vector3(14.3, 1.85, -0.35), 2.55, 0.68, "sign.to_greystone", "metal_post", 0.0)

	# Route-B 2.5D hero props (including our newly validated prop_pump_motor!)
	var props := Node3D.new()
	props.name = "WestDepotProps"
	root.add_child(props)
	var motor_node := PropKit.place_prop(props, "HeroPumpMotor", "prop_pump_motor", Vector3(-10.50, 0.36, -2.55), Vector2(1.06, 0.78), true, true)
	PropKit.place_prop(props, "Bay1FreightWinch", "prop_depot_winch", Vector3(-13.85, 0.02, -2.55), Vector2(1.18, 1.02), true, true)
	var core_node := PropKit.place_prop(props, "DispatchCoreCase", "prop_toolbox", Vector3(2.60, 0.02, -2.75), Vector2(0.68, 0.54), true, false)
	var relay_node := PropKit.place_prop(props, "ScrapRelayDrum", "prop_oil_drum", Vector3(-11.95, 0.02, 5.72), Vector2(0.66, 0.94), true, true)
	PropKit.place_prop(props, "DepotTiresA", "prop_tires", Vector3(-5.1, 0.02, -3.3), Vector2(0.84, 0.64), true, true)
	PropKit.place_prop(props, "DepotDrumEast", "prop_oil_drum", Vector3(6.8, 0.02, -3.4), Vector2(0.66, 0.96), true, true)
	PropKit.place_prop(props, "DepotBusPost", "prop_bus_post", Vector3(13.8, 0.02, 6.2), Vector2(0.76, 1.78), true, true)

	# Subtle amber road exit stripe at East Gate (x = 13.4, z = 3.1)
	PropKit.place_portal_marker(root, "EastGateExitZone", Vector3(13.4, 0.0, 3.1), Vector2(3.6, 4.6), Color("e2a452"))

	# Subtle salvage work beacon near Bay 1 loading dock (keeps V2 warm/cool contrast readable)
	preset.add_warm_light(root, "BayBeaconLight", Vector3(-10.5, 2.35, -2.5), Color("ffcb86"), 1.35, 6.2, 1.52)

	return {
		"root": root,
		"road": road_mat,
		"item_nodes": {
			"depot_motor_crate": {"item_id": "pump_motor", "node": motor_node},
			"depot_side_locker": {"item_id": "salvage_core", "node": core_node},
			"depot_scrap_bin": {"item_id": "relay_pack", "node": relay_node},
		},
	}
