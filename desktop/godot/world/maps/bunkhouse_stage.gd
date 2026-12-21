extends RefCounted
## Playable interior built via Scene Factory v1.2: Greystone Bunkhouse (bunkhouse).
## Ground floor of the converted Second-Civilization highway shelter dormitory (12m x 7m).
## Features communal bunk beds with canvas privacy curtains, long central mess table,
## shared stove/washbasin, Old Burt's bunk, and Cal's corner bunk with his old tin box (cal_tin_box).

const Parts = preload("res://world/parts.gd")
const Preset = preload("res://world/kit/region_preset.gd")
const ArchKit = preload("res://world/kit/architecture_kit.gd")
const PropKit = preload("res://world/kit/prop_card_kit.gd")
const Map = preload("res://world/streets.gd")
const Finish = Parts.Finish


static func build(parent: Node3D) -> Dictionary:
	var root := Node3D.new()
	root.name = "Map_bunkhouse"
	parent.add_child(root)

	var preset: Preset = Preset.oldshore_arid()

	# Deep twilight surround outside cutaway interior walls
	var void_floor := MeshInstance3D.new()
	void_floor.name = "InteriorSurround"
	var vp := PlaneMesh.new()
	vp.size = Vector2(52.0, 38.0)
	void_floor.mesh = vp
	void_floor.position = Vector3(0.0, -0.06, 0.0)
	void_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var vmat := StandardMaterial3D.new()
	vmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vmat.albedo_color = Color("181624")
	void_floor.material_override = vmat
	root.add_child(void_floor)

	var built := Node3D.new()
	built.name = "BunkhouseGeometry"
	built.scale.y = Map.ELEVATION
	root.add_child(built)

	var g := Parts.new()
	g.exposed = false
	# Worn concrete shelter floor + braided communal corridor rug
	g.chamfer_box(0.0, -0.09, 0.0, 12.6, 0.22, 7.6, Parts.coat("776f68", Finish.STONE), 0.02)
	for sx: float in [-3.0, 0.0, 3.0]:
		g.box(sx, 0.024, 0.0, 0.04, 0.01, 7.0, "494148")
	# Woven communal corridor rug with dark rust-teal border stripes
	g.chamfer_box(0.0, 0.028, 1.45, 3.4, 0.018, 2.2, Parts.coat("7c5340", Finish.CANVAS), 0.008)
	g.box(0.0, 0.039, 1.45, 2.95, 0.008, 1.75, Parts.coat("496163", Finish.CANVAS))
	g.box(0.0, 0.044, 1.45, 2.35, 0.006, 1.25, Parts.coat("9a6a4c", Finish.CANVAS))

	# North back wall + west/east shelter walls + cutaway south front curb with open doorway gap
	ArchKit.wall_bay(g, preset, Vector3(0.0, 0.0, -3.76), 12.7, 3.85, 0.52, "938677", 0.22, 201)
	g.box(0.0, 0.58, -3.48, 11.9, 1.12, 0.06, Parts.coat(preset.dark_wood, Finish.TIMBER))
	# Three warm shuttered windows along the north wall (Cal's bunk sits right under the east window!)
	for wx: float in [-4.2, 0.0, 4.35]:
		ArchKit.recessed_opening(g, preset, wx, 2.15, -3.50, 1.75, 0.98, 0.26, true, false)
	g.chamfer_box(-6.24, 1.90, 0.0, 0.48, 3.80, 7.52, Parts.coat("7a6d62", Finish.STONE), 0.03)
	g.chamfer_box(6.24, 1.90, 0.0, 0.48, 3.80, 7.52, Parts.coat("7a6d62", Finish.STONE), 0.03)
	# Low cutaway south wall framing doorway x in [-1.35..1.35]
	g.chamfer_box(-3.75, 0.34, 3.68, 4.85, 0.68, 0.36, Parts.coat(preset.shale, Finish.STONE), 0.025)
	g.chamfer_box(3.75, 0.34, 3.68, 4.85, 0.68, 0.36, Parts.coat(preset.shale, Finish.STONE), 0.025)
	g.chamfer_box(0.0, 0.04, 3.56, 2.65, 0.08, 0.56, Parts.coat(preset.timber, Finish.TIMBER), 0.015)

	# Obstacle 1: West Bunk Row (Old Burt's bunk + neighbor double-tier bunks, Rect2(-5.9, -3.4, 2.3, 4.4))
	_build_bunk_bed(g, preset, Vector3(-4.85, 0.0, -2.25), "6c7c7b", "8c5d47", false)
	_build_bunk_bed(g, preset, Vector3(-4.85, 0.0, -0.05), "7c6c56", "5a6d72", true)
	# Burt's dusty salt boots beside west bunk
	g.box(-3.72, 0.14, -2.25, 0.24, 0.26, 0.32, "4a3a35")

	# Obstacle 2: North-Center Communal Stove & Washbasin Counter (Rect2(-1.8, -3.4, 3.6, 1.45))
	g.chamfer_box(-0.75, 0.62, -2.75, 1.12, 1.18, 0.96, Parts.coat(preset.iron, Finish.IRON), 0.04)
	g.tube(-0.75, 2.25, -2.92, 0.14, 2.35, preset.iron, Vector3.UP, 8)
	g.box(-0.75, 0.45, -2.25, 0.48, 0.28, 0.04, Parts.coat("ff963f", Finish.AMBER))
	g.chamfer_box(0.82, 0.52, -2.75, 1.72, 0.98, 1.05, Parts.coat(preset.timber, Finish.TIMBER), 0.025)
	g.tube(0.82, 1.06, -2.72, 0.34, 0.18, Parts.coat(preset.steel, Finish.IRON), Vector3.UP, 10)
	g.tube(0.82, 1.12, -2.72, 0.26, 0.08, "567a84", Vector3.UP, 10)

	# Obstacle 3: East Bunk Row — CAL'S CORNER BUNK (NE, curtain pulled back!) + South Neighbor Bunk (Rect2(3.5, -3.4, 2.4, 4.4))
	_build_bunk_bed(g, preset, Vector3(4.80, 0.0, -2.25), "4a6570", "b86b45", true)
	# Cal's canvas privacy curtain tied back neatly at the west corner post
	g.chamfer_box(3.88, 1.18, -1.52, 0.18, 1.65, 0.28, Parts.coat("c4b18e", Finish.CANVAS), 0.03)
	_build_bunk_bed(g, preset, Vector3(4.80, 0.0, -0.05), "7b6b5c", "697a6c", false)

	# Obstacle 4: Central Communal Wooden Mess Table & Benches (Rect2(-1.6, -0.35, 3.2, 1.35))
	g.chamfer_box(0.0, 0.82, 0.32, 2.95, 0.12, 1.12, Parts.coat(preset.timber, Finish.TIMBER), 0.025)
	for lx: float in [-1.25, 1.25]:
		for lz: float in [-0.14, 0.78]:
			g.box(lx, 0.41, lz, 0.12, 0.82, 0.12, preset.dark_wood)
	# Warm enamel lantern & mugs sitting on communal table
	g.tube(0.0, 1.04, 0.32, 0.11, 0.32, Parts.coat("ffd884", Finish.AMBER), Vector3.UP, 8)
	g.tube(0.0, 1.22, 0.32, 0.15, 0.06, preset.oxide, Vector3.UP, 8)
	for mx: float in [-0.82, -0.45, 0.68]:
		g.tube(mx, 0.95, 0.25, 0.07, 0.14, "567c84", Vector3.UP, 8)

	g.bake(built, "BunkhouseMesh")

	# Interactive container visual: Cal's Old Tin Box tucked right beside Cal's corner bunk (3.6, -2.05)!
	var props := Node3D.new()
	props.name = "BunkhouseProps"
	root.add_child(props)
	var tin_box := PropKit.place_prop(props, "CalOldTinBox", "prop_toolbox", Vector3(3.68, 0.04, -2.05), Vector2(0.62, 0.48), false, false)
	PropKit.place_prop(props, "BunkOilDrumStove", "prop_oil_drum", Vector3(-1.45, 0.02, -2.95), Vector2(0.56, 0.82))

	# Exit doorway sunlit threshold mat
	PropKit.place_portal_marker(root, "BunkhouseExitMat", Vector3(0.0, 0.0, 2.95), Vector2(2.2, 1.05), Color("ffcf86"))

	# Warm cozy communal interior lights
	preset.add_warm_light(root, "MessTableLantern", Vector3(0.0, 2.45, 0.35), Color("ffd18d"), 2.05, 8.8, 1.32)
	preset.add_warm_light(root, "CalBunkWindowLight", Vector3(4.35, 2.35, -2.2), Color("ffdfb0"), 1.55, 6.4, 1.42)
	preset.add_warm_light(root, "StoveGlowLight", Vector3(-0.75, 1.25, -2.1), Color("ff9e52"), 1.35, 5.2, 1.50)

	return {
		"root": root,
		"item_nodes": {
			"cal_tin_box": {"item_id": "sea_postcard", "node": tin_box},
		},
	}


static func _build_bunk_bed(
	g: Parts, preset: Preset, pos: Vector3, blanket_low: String, blanket_hi: String, has_curtain: bool
) -> void:
	# Sturdy 2-tier wasteland timber/iron bunk bed with folded quilts & personal locker foot-crate
	for px: float in [-0.92, 0.92]:
		for pz: float in [-0.52, 0.52]:
			g.box(pos.x + px, 1.08, pos.z + pz, 0.10, 2.16, 0.10, Parts.coat(preset.dark_wood, Finish.TIMBER))
	# Lower & upper mattress frames + folded blankets & pillows
	for tier_i in 2:
		var y := 0.44 if tier_i == 0 else 1.46
		var quilt := blanket_low if tier_i == 0 else blanket_hi
		g.chamfer_box(pos.x, y, pos.z, 1.84, 0.12, 1.04, Parts.coat(preset.timber, Finish.TIMBER), 0.02)
		g.chamfer_box(pos.x, y + 0.14, pos.z, 1.72, 0.18, 0.94, Parts.coat(quilt, Finish.CANVAS), 0.04)
		g.chamfer_box(pos.x + (0.58 if pos.x > 0.0 else -0.58), y + 0.25, pos.z, 0.38, 0.12, 0.62, Parts.coat("dfd4be", Finish.CANVAS), 0.03)
	if has_curtain:
		var side_x := pos.x + (-0.94 if pos.x > 0.0 else 0.94)
		g.box(side_x, 0.96, pos.z - 0.14, 0.05, 0.92, 0.64, Parts.coat("baa888", Finish.CANVAS))
