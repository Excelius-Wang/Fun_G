extends RefCounted
## Playable interior built via Scene Factory v1.0: Greystone Garage Interior (garage_room).
## Geometry aligns 1:1 with WorldMap._garage_room obstacles, doorway portal, and garage_bench crate.

const Parts = preload("res://world/parts.gd")
const Preset = preload("res://world/kit/region_preset.gd")
const ArchKit = preload("res://world/kit/architecture_kit.gd")
const PropKit = preload("res://world/kit/prop_card_kit.gd")
const Map = preload("res://world/streets.gd")
const Finish = Parts.Finish


static func build(parent: Node3D) -> Dictionary:
	var root := Node3D.new()
	root.name = "Map_garage_room"
	parent.add_child(root)

	var preset: Preset = Preset.oldshore_arid()

	# Deep twilight matte surround outside the cutaway interior walls
	var void_floor := MeshInstance3D.new()
	void_floor.name = "InteriorSurround"
	var vp := PlaneMesh.new()
	vp.size = Vector2(46.0, 34.0)
	void_floor.mesh = vp
	void_floor.position = Vector3(0.0, -0.06, 0.0)
	void_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var vmat := StandardMaterial3D.new()
	vmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vmat.albedo_color = Color("181624")
	void_floor.material_override = vmat
	root.add_child(void_floor)

	var built := Node3D.new()
	built.name = "GarageRoomGeometry"
	built.scale.y = Map.ELEVATION
	root.add_child(built)

	var g := Parts.new()
	g.exposed = false
	# Workshop poured concrete floor slab (9.6m x 6.4m) + expansion seams & oil patches
	g.chamfer_box(0.0, -0.09, 0.0, 10.1, 0.22, 6.9, Parts.coat("6c6564", Finish.STONE), 0.02)
	for sx: float in [-2.4, 0.0, 2.4]:
		g.box(sx, 0.025, 0.0, 0.04, 0.01, 6.4, "423b42")
	g.box(0.0, 0.025, 0.2, 9.6, 0.01, 0.04, "423b42")
	# Subtle oil stain in front of the workbench
	g.box(-1.5, 0.026, -0.35, 1.45, 0.008, 0.92, "363038")

	# Back (north) wall + west/east walls + cutaway south front curb with doorway gap
	ArchKit.wall_bay(g, preset, Vector3(0.0, 0.0, -3.45), 10.3, 3.65, 0.48, "5c7370", 0.25, 101)
	# Interior wainscot timber strip along north wall
	g.box(0.0, 0.62, -3.18, 9.5, 1.20, 0.06, Parts.coat(preset.dark_wood, Finish.TIMBER))
	# Two warm high clerestory windows on the back wall (mounted cleanly proud of z=-3.21)
	ArchKit.recessed_opening(g, preset, -2.55, 2.35, -3.21, 1.95, 0.95, 0.28, true, false)
	ArchKit.recessed_opening(g, preset, 2.45, 2.35, -3.21, 1.75, 0.95, 0.28, true, false)
	# Side walls (west & east)
	g.chamfer_box(-5.04, 1.80, 0.0, 0.46, 3.60, 6.85, Parts.coat("6f594f", Finish.STONE), 0.03)
	g.chamfer_box(5.04, 1.80, 0.0, 0.46, 3.60, 6.85, Parts.coat("6f594f", Finish.STONE), 0.03)
	# Low cutaway south wall framing the doorway gap x in [-1.25..1.25]
	g.chamfer_box(-3.12, 0.34, 3.36, 3.72, 0.68, 0.34, Parts.coat(preset.shale, Finish.STONE), 0.025)
	g.chamfer_box(3.12, 0.34, 3.36, 3.72, 0.68, 0.34, Parts.coat(preset.shale, Finish.STONE), 0.025)
	# Doorway timber threshold mat leading back to Greystone
	g.chamfer_box(0.0, 0.04, 3.24, 2.48, 0.08, 0.56, Parts.coat(preset.timber, Finish.TIMBER), 0.015)

	# Obstacle 1: Northwest Heavy Workbench (Rect2(-4.8, -3.2, 4.2, 1.55))
	g.chamfer_box(-2.70, 0.96, -2.42, 4.05, 0.14, 1.38, Parts.coat(preset.timber, Finish.TIMBER), 0.025)
	for lx: float in [-4.55, -2.70, -0.85]:
		for lz: float in [-3.02, -1.82]:
			g.box(lx, 0.46, lz, 0.14, 0.92, 0.14, preset.dark_wood)
	g.box(-2.70, 0.34, -2.45, 3.85, 0.08, 1.05, Parts.coat(preset.dark_wood, Finish.TIMBER))
	# Oiled-timber pegboard with dark steel border and hanging wrenches (non-emissive!)
	g.chamfer_box(-2.70, 1.64, -3.14, 3.46, 0.96, 0.08, Parts.coat(preset.iron, Finish.IRON), 0.015)
	g.box(-2.70, 1.64, -3.09, 3.30, 0.82, 0.04, Parts.coat("8a5a3b", Finish.TIMBER))
	for i in 6:
		var wx := -4.05 + i * 0.54
		var wh: float = [0.46, 0.34, 0.52, 0.28, 0.44, 0.38][i]
		g.box(wx, 1.78 - wh * 0.35, -3.05, 0.075, wh, 0.04, Parts.coat(preset.steel, Finish.IRON))
		g.box(wx, 1.82, -3.04, 0.13, 0.11, 0.04, preset.faded_cream)
	# Heavy bench vice at west end of workbench
	g.box(-4.22, 1.12, -2.05, 0.34, 0.20, 0.28, Parts.coat(preset.teal_paint, Finish.IRON))
	g.box(-4.22, 1.24, -1.96, 0.42, 0.09, 0.18, preset.steel)
	# Parts Crate right at container pos (-1.4, -1.25) tucked onto front edge of bench
	ArchKit.highway_debris(g, preset, Vector3(-1.40, 0.02, -1.96), "wood_crate", 0.0, 102)

	# Obstacle 2: Northeast Steel Parts Rack (Rect2(1.8, -3.2, 3.0, 1.65))
	for lx: float in [1.95, 3.30, 4.65]:
		for lz: float in [-3.05, -1.70]:
			g.box(lx, 1.12, lz, 0.09, 2.24, 0.09, Parts.coat(preset.steel, Finish.IRON))
	for sy: float in [0.42, 1.15, 1.88]:
		g.box(3.30, sy, -2.38, 2.82, 0.07, 1.40, Parts.coat(preset.iron, Finish.IRON))
	# Red/cream oil cans & spare crates on rack
	for i in 4:
		g.box(2.35 + i * 0.56, 1.42, -2.25, 0.36, 0.46, 0.36, [preset.oxide, preset.faded_cream, preset.teal_paint, preset.timber][i])

	# Obstacle 3: Southwest Tire Stack & Salvaged Engine Block (Rect2(-4.8, 0.8, 1.4, 2.4))
	g.chamfer_box(-4.12, 0.44, 1.38, 1.05, 0.86, 0.96, Parts.coat(preset.steel, Finish.IRON), 0.03)
	g.box(-4.12, 0.96, 1.38, 0.68, 0.24, 0.52, preset.oxide)
	g.bake(built, "GarageRoomMesh")

	# Route-B 2.5D pixel props (reusing existing world prop cards)
	var props := Node3D.new()
	props.name = "GarageRoomProps"
	root.add_child(props)
	PropKit.place_prop(props, "RoomOilDrum", "prop_oil_drum", Vector3(2.35, 0.02, -1.62), Vector2(0.66, 0.96))
	PropKit.place_prop(props, "RoomTires", "prop_tires", Vector3(-4.08, 0.02, 2.58), Vector2(0.86, 0.66))
	# Interactive container visual: spare belt toolbox sitting at garage_bench (-1.4, -1.25)
	var bench_item := PropKit.place_prop(props, "BenchSpareBelt", "prop_toolbox", Vector3(-1.40, 0.78, -1.85), Vector2(0.68, 0.54), false, false)

	# Doorway warm sunlight threshold marker
	PropKit.place_portal_marker(root, "DoorExitMat", Vector3(0.0, 0.0, 2.65), Vector2(2.1, 1.05), Color("ffcf86"))

	# Warm workshop OmniLights (calibrated V2 energy)
	preset.add_warm_light(root, "BenchLamp", Vector3(-2.3, 2.85, -1.4), Color("ffd296"), 2.1, 8.2, 1.35)
	preset.add_warm_light(root, "RackLamp", Vector3(2.5, 2.80, -1.1), Color("ffc984"), 1.6, 7.6, 1.40)
	preset.add_warm_light(root, "DoorwaySpill", Vector3(0.0, 1.65, 3.0), Color("ffe0ad"), 1.25, 5.5, 1.50)

	return {
		"root": root,
		"item_nodes": {
			"garage_bench": {"item_id": "spare_belt", "node": bench_item},
		},
	}
