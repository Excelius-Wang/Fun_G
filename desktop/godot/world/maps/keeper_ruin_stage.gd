extends RefCounted
## Playable blind-box scavenge interior built via Scene Factory v1.2:
## Old Lighthouse Keeper's Half-Collapsed Ruin (keeper_ruin).
## Houses keeper_chest containing The Twin Beacons Maintenance Log (beacon_log) and beacon_lens.

const Parts = preload("res://world/parts.gd")
const Preset = preload("res://world/kit/region_preset.gd")
const ArchKit = preload("res://world/kit/architecture_kit.gd")
const PropKit = preload("res://world/kit/prop_card_kit.gd")
const Map = preload("res://world/streets.gd")
const Finish = Parts.Finish


static func build(parent: Node3D) -> Dictionary:
	var root := Node3D.new()
	root.name = "Map_keeper_ruin"
	parent.add_child(root)

	var preset: Preset = Preset.oldshore_arid()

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
	built.name = "KeeperRuinGeometry"
	built.scale.y = Map.ELEVATION
	root.add_child(built)

	var g := Parts.new()
	g.exposed = true
	# Dusty cracked grey-stone flagstones with natural scattered fallen rubble bits under collapsed roof
	g.chamfer_box(0.0, -0.09, 0.0, 9.4, 0.22, 6.8, Parts.coat("756b64", Finish.STONE), 0.025)
	for sx: float in [-2.2, 0.0, 2.2]:
		g.box(sx, 0.024, 0.0, 0.04, 0.01, 6.2, "4a4249")
	for sz: float in [-1.5, 0.4, 2.0]:
		g.box(0.0, 0.024, sz, 8.8, 0.01, 0.04, "4a4249")

	# Half-collapsed north & east walls (ruin decay 0.72), solid west wall, cutaway south doorway
	ArchKit.wall_bay(g, preset, Vector3(-2.1, 0.0, -3.38), 4.8, 3.45, 0.48, "837568", 0.35, 301)
	ArchKit.wall_bay(g, preset, Vector3(2.3, 0.0, -3.38), 4.4, 2.35, 0.48, "786a60", 0.85, 302)
	ArchKit.recessed_opening(g, preset, -2.25, 1.55, -3.14, 1.55, 1.02, 0.26, false, true)
	g.chamfer_box(-4.62, 1.70, 0.0, 0.46, 3.40, 6.65, Parts.coat("7c6e62", Finish.STONE), 0.03)
	g.chamfer_box(4.62, 1.20, 0.0, 0.46, 2.40, 6.65, Parts.coat("73665d", Finish.STONE), 0.03)
	# Cutaway south curb framing exit doorway x in [-1.25..1.25]
	g.chamfer_box(-2.95, 0.34, 3.28, 3.35, 0.68, 0.34, Parts.coat(preset.shale, Finish.STONE), 0.025)
	g.chamfer_box(2.95, 0.34, 3.28, 3.35, 0.68, 0.34, Parts.coat(preset.shale, Finish.STONE), 0.025)
	g.chamfer_box(0.0, 0.04, 3.16, 2.45, 0.08, 0.56, Parts.coat(preset.timber, Finish.TIMBER), 0.015)

	# Obstacle 1: Collapsed NE Brick & Fallen Rafter Rubble Mound (Rect2(1.4, -3.0, 2.9, 2.2))
	ArchKit.highway_debris(g, preset, Vector3(2.65, 0.02, -1.95), "rubble_pile", 0.3, 305)
	ArchKit.highway_debris(g, preset, Vector3(3.35, 0.02, -2.35), "rubble_pile", -0.4, 306)
	g.beam(Vector3(1.65, 0.25, -1.20), Vector3(4.15, 2.15, -2.95), 0.16, preset.dark_wood)
	g.beam(Vector3(2.25, 0.18, -1.65), Vector3(4.35, 1.75, -2.45), 0.12, preset.timber)

	# Obstacle 2: NW Overturned Navigation Chart Table & Beacon Lantern Shelf (Rect2(-4.3, -3.0, 3.4, 1.55))
	g.chamfer_box(-2.65, 0.84, -2.35, 2.95, 0.12, 1.15, Parts.coat(preset.timber, Finish.TIMBER), 0.02)
	for lx: float in [-3.95, -1.35]:
		for lz: float in [-2.82, -1.88]:
			g.box(lx, 0.42, lz, 0.11, 0.82, 0.11, preset.dark_wood)
	# Unrolled faded nautical salt-chart + rusted brass lighthouse oil lantern on chart table!
	g.box(-3.25, 0.92, -2.35, 1.15, 0.02, 0.78, "dfd0ae", Basis(Vector3.UP, 0.12))
	g.tube(-1.68, 1.14, -2.42, 0.16, 0.48, Parts.coat("b88342", Finish.IRON), Vector3.UP, 10)
	g.tube(-1.68, 1.12, -2.42, 0.12, 0.26, "759ea4", Vector3.UP, 8)
	# Heavy rusted iron Keeper's Chest sitting at container pos (-2.2, -1.65)
	g.chamfer_box(-2.20, 0.30, -1.85, 0.96, 0.56, 0.62, Parts.coat("495c61", Finish.IRON), 0.03)
	g.box(-2.20, 0.56, -1.53, 0.22, 0.16, 0.05, "c59449")

	# Obstacle 3: SW Cold Stone Hearth & Driftwood Pile (Rect2(-4.3, 0.7, 1.8, 2.2))
	g.chamfer_box(-3.55, 0.78, 1.75, 1.35, 1.52, 1.65, Parts.coat(preset.shale, Finish.STONE), 0.035)
	g.box(-2.85, 0.42, 1.75, 0.14, 0.72, 0.92, "211e29")

	g.bake(built, "KeeperRuinMesh")

	# Interactive blind-box visual prop at keeper_chest (-2.2, -1.65)
	var props := Node3D.new()
	props.name = "KeeperRuinProps"
	root.add_child(props)
	var chest_loot := PropKit.place_prop(props, "KeeperBeaconLog", "prop_toolbox", Vector3(-2.20, 0.62, -1.85), Vector2(0.58, 0.44), false, false)
	PropKit.place_prop(props, "RuinOilDrum", "prop_oil_drum", Vector3(3.45, 0.02, 1.85), Vector2(0.62, 0.88))

	# Exit doorway threshold mat
	PropKit.place_portal_marker(root, "KeeperExitMat", Vector3(0.0, 0.0, 2.55), Vector2(2.1, 1.0), Color("f2be7a"))

	# Dramatic diagonal sunlight pouring through collapsed NE roof + soft doorway bounce
	preset.add_warm_light(root, "CollapsedRoofSun", Vector3(1.8, 3.25, -0.8), Color("ffe2a8"), 2.35, 9.2, 1.25)
	preset.add_warm_light(root, "ChartTableSpill", Vector3(-2.2, 2.15, -1.5), Color("ffcf91"), 1.35, 6.2, 1.48)

	return {
		"root": root,
		"item_nodes": {
			"keeper_chest": {"item_id": "beacon_log", "node": chest_loot},
		},
	}
