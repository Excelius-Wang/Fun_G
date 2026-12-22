extends RefCounted
## Greystone v3 Spatial Quarters & Living Community (Scheme A Stage 1 Whitebox + Scene Factory v1.2).
## Realizes docs/design/greystone.md across Greystone's four quarters without breaking any
## street/junction test invariants:
##   1. Center Old Toll Plaza: broken concrete toll-booth stumps, the garage side yard
##      with a covered turret and armour on trestles, Clock Tower wind turbine.
##   2. West Highway Outskirts: Westgate Inn tavern porch & parked buggy, Auto Salvage tow-crane
##      fenced scrap yard, west highway roadblock with iron alarm bell.
##   3. East Pedestrian Quarter & Salt Lane: Water Station south-facing water tanker truck,
##      South Clinic clean doorway & drying gauze, Old Mail Post bounty noticeboard & brass postbox,
##      Salt Lane drying trays / burlap sacks / tire green-onion planters.
##   4. Southeast Living Community: two-story concrete Greystone Bunkhouse (enterable -> bunkhouse)
##      + communal courtyard (hand-pump well, washbasins, elders bench, glowing brazier, laundry),
##      Far-East Old Lighthouse Keeper's half-collapsed ruin (enterable -> keeper_ruin),
##      and 10 ambient villagers + Rusty the grey wasteland dog ("Mado-style lived-in warmth").

const Parts = preload("res://world/parts.gd")
const Preset = preload("res://world/kit/region_preset.gd")
const ArchKit = preload("res://world/kit/architecture_kit.gd")
const PropKit = preload("res://world/kit/prop_card_kit.gd")
const Map = preload("res://world/streets.gd")
const Finish = Parts.Finish


static func build(greystone_root: Node3D, built: Node3D) -> Dictionary:
	var preset: Preset = Preset.oldshore_arid()
	var g := Parts.new()
	g.exposed = true

	_build_toll_booth_stumps(g, preset)
	_build_tarped_side_yard(g, preset)
	_build_west_salvage_and_inn(g, preset)
	_build_water_tanker_bay(g, preset)
	_build_clinic_mail_and_salt_lane(g, preset)
	_build_bunkhouse_and_courtyard(g, preset)
	_build_keeper_ruin_exterior(g, preset)
	_build_jersey_barriers(g, preset)
	g.bake(built, "GreystoneV3Quarters")

	# Clock Tower salvaged wind-vane turbine (animated rotor returned for Stage.sync)
	var turbine := _build_clock_tower_turbine(built, preset)

	# Scene Factory v1.2 (Stage 2): Mount all 6 40 art px/m AI-to-pixel weathered facade skins
	# directly onto their 3D structural wall shells inside `built` (inherits elevation scale & sight cutaway!)
	PropKit.place_facade_skin(built, "BunkhouseFacadeSkin", "facade_greystone_bunkhouse", Vector3(33.1, 2.72, 14.74), Vector2(7.80, 4.95), 0.56)
	PropKit.place_facade_skin(built, "ClinicFacadeSkin", "facade_greystone_clinic", Vector3(-15.3, 1.515, 15.76), Vector2(11.17, 3.03), 0.54)
	PropKit.place_facade_skin(built, "MailFacadeSkin", "facade_greystone_mail", Vector3(17.6, 1.48, 15.77), Vector2(8.65, 2.96), 0.54)
	PropKit.place_facade_skin(built, "WestgateFacadeSkin", "facade_greystone_westgate", Vector3(-34.0, 1.75, -0.49), Vector2(10.40, 3.50), 0.54)
	PropKit.place_facade_skin(built, "SalvageFacadeSkin", "facade_greystone_salvage", Vector3(-16.85, 1.53, -0.99), Vector2(9.15, 3.06), 0.54)
	PropKit.place_facade_skin(built, "SaltLaneFacadeSkin", "facade_greystone_salt_lane", Vector3(1.9, 1.56, 15.88), Vector2(11.83, 3.12), 0.54)

	# Scene Factory v1.2 (Stage 2): Mount 52 art px/m hero courtyard props (Bounty Board & Hand-Pump Well)
	var props := Node3D.new()
	props.name = "GreystoneV3Props"
	greystone_root.add_child(props)
	PropKit.place_prop(props, "MailBountyBoard", "prop_bounty_board", Vector3(13.85, 0.02, 16.28), Vector2(1.86, 1.88), true, true)
	PropKit.place_prop(props, "BunkhouseHandPumpWell", "prop_hand_pump_well", Vector3(30.25, 0.02, 16.52), Vector2(1.42, 1.40), true, true)

	# Localized weathered signs for the new quarters (i18n-driven, zero garbled AI text)
	ArchKit.weathered_sign(
		greystone_root, preset, Vector3(33.1, 3.08, 14.92), 3.1, 0.68, "place.bunkhouse", "enamel", 0.0
	)
	ArchKit.weathered_sign(
		greystone_root, preset, Vector3(34.0, 2.75, -0.42), 2.8, 0.62, "place.keeper_ruin", "timber", 0.0
	)
	ArchKit.weathered_sign(
		greystone_root, preset, Vector3(-33.6, 2.55, 14.88), 2.8, 0.64, "sign.auto_salvage", "stencil", 0.0
	)

	# Clear, honest doorway threshold mats (Scheme C visual contract: enterable doors invite player inside!)
	PropKit.place_portal_marker(
		greystone_root, "BunkhouseDoorPortalMat", Vector3(33.1, 0.0, 15.85), Vector2(1.9, 0.85), Color("ffcf86")
	)
	PropKit.place_portal_marker(
		greystone_root, "KeeperRuinDoorPortalMat", Vector3(34.0, 0.0, 0.12), Vector2(1.75, 0.80), Color("f2be7a")
	)

	# Warm practical OmniLights for the newly inhabited quarters (V2 calibrated energy)
	preset.add_warm_light(greystone_root, "BunkhouseDoorLight", Vector3(33.1, 2.35, 16.0), Color("ffd192"), 1.65, 6.8, 1.45)
	preset.add_warm_light(greystone_root, "BunkhouseBrazierLight", Vector3(35.1, 0.95, 17.0), Color("ff9d4a"), 1.25, 4.8, 1.55)
	preset.add_warm_light(greystone_root, "WestgateTavernLight", Vector3(-34.0, 2.15, 0.85), Color("ffc87c"), 1.60, 6.2, 1.46)
	preset.add_warm_light(greystone_root, "ClinicDoorLight", Vector3(-15.3, 2.15, 16.7), Color("ffe4be"), 1.35, 5.4, 1.50)
	preset.add_warm_light(greystone_root, "MailPostLight", Vector3(17.6, 2.15, 16.7), Color("ffd08c"), 1.35, 5.5, 1.48)

	# 2K HD-2D Pixel Villagers + Rusty the Grey Wasteland Dog (Route-B normal-mapped pixel sprites!)
	var ambient := _build_pixel_villagers(greystone_root)

	return {
		"turbine": turbine,
		"ambient": ambient,
	}


static func _build_toll_booth_stumps(g: Parts, preset: Preset) -> void:
	# Two weathered broken concrete Old Toll Booth stumps flanking the south plaza approach
	# Seated squarely on existing south-median solid strips (z = 8.95) clear of all turning arcs.
	for sx: float in [-7.8, 5.9]:
		var z := 8.95
		# Cracked concrete plinth & hollowed booth shell
		g.chamfer_box(sx, 0.16, z, 1.55, 0.32, 1.18, Parts.coat(preset.shale, Finish.STONE), 0.03)
		g.chamfer_box(sx, 1.05, z - 0.34, 1.26, 1.54, 0.22, Parts.coat(preset.concrete, Finish.STONE), 0.03)
		for side: float in [-1.0, 1.0]:
			g.chamfer_box(sx + side * 0.56, 1.02, z, 0.22, 1.48, 0.92, Parts.coat(preset.mortar, Finish.STONE), 0.025)
		# Low chipped front counter sill + broken booth window cavity
		g.chamfer_box(sx, 0.68, z + 0.38, 1.24, 0.72, 0.20, Parts.coat(preset.concrete, Finish.STONE), 0.025)
		g.box(sx, 1.28, z + 0.06, 0.88, 0.58, 0.10, "24212e")
		# Weathered broken canopy lip + bent exposed rebar rods
		g.chamfer_box(sx - 0.10, 1.88, z, 1.44, 0.16, 1.12, Parts.coat(preset.shale, Finish.STONE), 0.03, Basis(Vector3.BACK, 0.04 if sx < 0.0 else -0.05))
		for rx: float in [-0.36, 0.28]:
			g.beam(Vector3(sx + rx, 1.92, z), Vector3(sx + rx + 0.12, 2.32, z - 0.06), 0.03, preset.oxide)
		# Faded hazard stripes on booth base
		g.box(sx, 0.44, z + 0.49, 0.98, 0.14, 0.02, preset.oxide)
		g.box(sx, 0.44, z + 0.495, 0.44, 0.14, 0.02, preset.faded_cream)
	# Bent rusted toll barrier arm leaning off the east booth stump
	g.beam(Vector3(5.28, 0.92, 9.15), Vector3(3.45, 0.76, 9.15), 0.06, preset.oxide)
	for i in 3:
		g.box(4.85 - i * 0.48, 0.88 - i * 0.04, 9.18, 0.22, 0.09, 0.05, preset.faded_cream)


static func _build_tarped_side_yard(g: Parts, preset: Preset) -> void:
	# Turret and armour taken off the garage's own half-track, hidden by Mack for ten years.
	# The opening must not give this away: no wheels, tracks, hood or barrel may show.
	# Fits the real slot between Auto Salvage and the garage, inside solid Rect2(-12.5, -4.7, 2.8, 2.52).
	var prev := g.xform
	g.xform = Transform3D(Basis(Vector3.UP, -0.12), Vector3(-11.55, 0.0, -3.42))
	var iron := Parts.coat(preset.iron, Finish.IRON)
	# Short iron trestles keep the load off the damp ground
	for z: float in [-0.78, 0.78]:
		g.box(0.0, 0.34, z, 1.36, 0.12, 0.16, iron)
		for x: float in [-0.52, 0.52]:
			g.box(x, 0.15, z, 0.16, 0.30, 0.20, Parts.coat(preset.oxide, Finish.IRON))
			g.box(x, 0.03, z, 0.34, 0.06, 0.34, preset.timber)
	# One canvas over both: stacked plates low in front, the turret as a hump behind.
	# Each ring: height, half width, half depth, depth offset, fold size, corner squareness
	var rings: Array[Array] = [
		[0.30, 0.74, 1.12, 0.00, 0.045, 5.0],
		[0.56, 0.72, 1.09, 0.00, 0.026, 6.0],
		[0.90, 0.70, 1.05, 0.00, 0.010, 7.0],
		[0.98, 0.63, 0.97, -0.03, 0.006, 6.0],
		[1.03, 0.58, 0.55, -0.44, 0.010, 4.0],
		[1.44, 0.54, 0.50, -0.46, 0.010, 4.0],
		[1.60, 0.42, 0.38, -0.47, 0.004, 3.2],
	]
	var tarp := Parts.coat("77775a", Finish.CANVAS)
	var fold := Parts.coat("5f6145", Finish.CANVAS)
	for i in rings.size() - 1:
		var low := _canvas_ring(rings[i])
		var high := _canvas_ring(rings[i + 1])
		for j in low.size():
			var k := (j + 1) % low.size()
			g.quad(low[j], low[k], high[k], high[j], fold if j % 4 == 0 and i < 2 else tarp)
	var crown := _canvas_ring(rings[-1])
	var peak := Vector3(0.0, 1.63, rings[-1][3])
	for j in crown.size():
		g.quad(peak, crown[j], crown[(j + 1) % crown.size()], peak, tarp)
	# Ropes follow the canvas and tie off on the trestles
	var rope := Parts.coat(preset.mortar, Finish.CANVAS)
	for side: float in [-1.0, 1.0]:
		var line: Array[Vector3] = [
			Vector3(0.58 * side, 0.34, 1.12), Vector3(0.20 * side, 0.92, 1.05), Vector3(0.14 * side, 1.00, 0.92),
			Vector3(-0.16 * side, 1.05, 0.12), Vector3(-0.24 * side, 1.46, 0.05), Vector3(-0.28 * side, 1.62, -0.10),
			Vector3(-0.32 * side, 1.62, -0.80)
		]
		for i in line.size() - 1:
			g.beam(line[i], line[i + 1], 0.024, rope)
	g.beam(Vector3(-0.71, 0.70, 1.09), Vector3(0.71, 0.70, 1.09), 0.024, rope)
	# A lighter square sewn over an old tear
	g.box(0.34, 0.50, 1.115, 0.30, 0.24, 0.02, Parts.coat("8c8a68", Finish.CANVAS))
	g.xform = prev
	# Low rail across the slot: keeps people out without hiding the shape
	for x: float in [-12.18, -11.02]:
		g.tube(x, 0.46, -2.14, 0.05, 0.92, Parts.coat(preset.steel, Finish.IRON), Vector3.UP, 6)
	for y: float in [0.42, 0.80]:
		g.beam(Vector3(-12.22, y, -2.14), Vector3(-10.98, y, -2.14), 0.04, preset.oxide)


static func _canvas_ring(ring: Array) -> PackedVector3Array:
	var points := PackedVector3Array()
	const COUNT := 32
	for j in COUNT:
		var angle := TAU * j / COUNT
		var c := cos(angle)
		var s := sin(angle)
		var reach := pow(pow(absf(c), ring[5]) + pow(absf(s), ring[5]), -1.0 / ring[5])
		var pleat: float = ring[4] * (1.0 if j % 2 == 0 else -1.0)
		points.append(
			Vector3(c * (reach * ring[1] + pleat), ring[0], -s * (reach * ring[2] + pleat) + ring[3])
		)
	return points


static func _build_west_salvage_and_inn(g: Parts, preset: Preset) -> void:
	# 1. Westgate Inn & Taproom ground-floor highway tavern porch (raised cleanly to frame warm saloon windows & Hank!)
	g.chamfer_box(-34.0, 0.14, 0.36, 9.8, 0.28, 1.62, Parts.coat(preset.dark_wood, Finish.TIMBER), 0.025)
	g.chamfer_box(-34.0, 3.22, 0.36, 9.9, 0.14, 1.55, Parts.coat(preset.timber, Finish.TIMBER), 0.02, Basis(Vector3.RIGHT, 0.12))
	for px: float in [-38.5, -35.6, -32.4, -29.5]:
		g.box(px, 1.68, 1.05, 0.14, 2.96, 0.14, Parts.coat(preset.dark_wood, Finish.TIMBER))
	# Old license plates nailed across the tavern porch fascia
	for i in 7:
		g.box(-37.2 + i * 1.06, 3.12, 1.15, 0.44, 0.22, 0.03, [preset.oxide, preset.teal_paint, preset.faded_cream, preset.steel][i % 4])

	# 2. Auto Salvage fenced tow-crane & scrap yard on West Lot (Rect2(-38, 9, 8.7, 5.78))
	var x0 := -37.8
	var x1 := -29.5
	var z0 := 9.2
	var z1 := 14.6
	for fx: float in [x0, -35.0, -32.2, x1]:
		g.tube(fx, 1.05, z0, 0.055, 2.1, preset.steel, Vector3.UP, 6)
		g.tube(fx, 1.05, z1, 0.055, 2.1, preset.steel, Vector3.UP, 6)
	for fz: float in [z0, 11.9, z1]:
		g.tube(x0, 1.05, fz, 0.055, 2.1, preset.steel, Vector3.UP, 6)
		g.tube(x1, 1.05, fz, 0.055, 2.1, preset.steel, Vector3.UP, 6)
	g.beam(Vector3(x0, 1.98, z0), Vector3(x1, 1.98, z0), 0.045, preset.steel)
	g.beam(Vector3(x0, 1.98, z1), Vector3(x1, 1.98, z1), 0.045, preset.steel)
	g.beam(Vector3(x0, 1.98, z0), Vector3(x0, 1.98, z1), 0.045, preset.steel)
	g.beam(Vector3(x1, 1.98, z0), Vector3(x1, 1.98, z1), 0.045, preset.steel)
	# Yellow rusted tow-crane hoist derrick inside salvage yard
	var crane_base := Vector3(-35.9, 0.0, 11.4)
	g.chamfer_box(crane_base.x, 0.56, crane_base.z, 2.1, 1.12, 1.75, Parts.coat("b5823b", Finish.IRON), 0.04)
	g.chamfer_box(crane_base.x - 0.35, 1.32, crane_base.z, 1.15, 0.72, 1.18, Parts.coat(preset.iron, Finish.IRON), 0.03)
	g.beam(crane_base + Vector3(0.4, 1.0, 0.0), crane_base + Vector3(3.15, 3.85, -0.35), 0.16, "b5823b")
	g.beam(crane_base + Vector3(0.4, 1.2, 0.2), crane_base + Vector3(3.15, 3.85, -0.15), 0.08, preset.oxide)
	g.beam(crane_base + Vector3(3.10, 3.80, -0.25), crane_base + Vector3(3.10, 2.05, -0.25), 0.03, preset.iron)
	# Salvaged rusted car shells + stacked tires inside yard
	g.chamfer_box(-31.8, 0.52, 11.1, 2.75, 0.72, 1.48, Parts.coat(preset.oxide, Finish.IRON), 0.05, Basis(Vector3.UP, 0.24))
	g.chamfer_box(-32.2, 0.46, 13.3, 2.45, 0.64, 1.35, Parts.coat("586a6d", Finish.IRON), 0.05, Basis(Vector3.UP, -0.18))
	for ti in 4:
		g.tube(-35.4 + ti * 0.46, 0.26 + (ti % 2) * 0.24, 13.7, 0.34, 0.24, "24222c", Vector3.UP, 10)
	# West Highway Exit Roadblock + Hanging Iron Alarm Bell (greystone.md Pillar 1 Night Defense)
	g.tube(-39.6, 1.45, -1.15, 0.08, 2.9, preset.dark_wood, Vector3.UP, 8)
	g.beam(Vector3(-39.6, 2.72, -1.15), Vector3(-38.65, 2.72, -1.15), 0.055, preset.iron)
	g.tube(-38.8, 2.38, -1.15, 0.16, 0.34, Parts.coat("c2904a", Finish.IRON), Vector3.UP, 10)


static func _build_water_tanker_bay(g: Parts, preset: Preset) -> void:
	# Water Tanker Truck parked on the road-facing east apron beside Water Station (x = 25.4, z = -3.0)
	# Faces south toward the main highway axis so it can visibly turn around after the pump is fixed!
	var prev := g.xform
	g.xform = Transform3D(Basis(Vector3.UP, -PI * 0.5 + 0.08), Vector3(25.4, 0.0, -3.1))
	# Heavy truck frame & wheels
	g.chamfer_box(0.0, 0.44, 0.0, 4.1, 0.24, 1.65, Parts.coat(preset.iron, Finish.IRON), 0.025)
	for wx: float in [-1.35, -0.55, 1.32]:
		for side: float in [-0.82, 0.82]:
			g.tube(wx, 0.38, side, 0.38, 0.26, "23212c", Vector3.BACK, 12)
			g.tube(wx, 0.38, side, 0.18, 0.28, preset.steel, Vector3.BACK, 8)
	# Weathered teal-ochre truck cab facing +X (world +Z south toward highway)
	g.chamfer_box(1.38, 1.15, 0.0, 1.28, 1.18, 1.62, Parts.coat("6c766b", Finish.IRON), 0.05)
	g.box(1.98, 1.28, 0.0, 0.08, 0.46, 1.36, "2c424d")
	g.chamfer_box(2.04, 0.84, 0.0, 0.38, 0.52, 1.48, Parts.coat("7c705c", Finish.IRON), 0.04)
	# Cylindrical rusted galvanized steel water cistern tank + top hatch & rear hose valve
	g.tube(-0.52, 1.28, 0.0, 0.72, 2.65, Parts.coat("898e89", Finish.IRON), Vector3.RIGHT, 14)
	for rx: float in [-1.45, -0.52, 0.42]:
		g.tube(rx, 1.28, 0.0, 0.75, 0.10, preset.oxide, Vector3.RIGHT, 14)
	g.tube(-0.52, 2.04, 0.0, 0.26, 0.18, preset.iron, Vector3.UP, 10)
	g.box(-1.88, 0.92, 0.0, 0.16, 0.34, 0.68, preset.oxide)
	g.xform = prev


static func _build_clinic_mail_and_salt_lane(g: Parts, preset: Preset) -> void:
	# 1. South Clinic (x = -15.3, z = 15.72): clean stone entry threshold (facade_greystone_clinic carries red cross, gauze & frosted windows!)
	g.chamfer_box(-11.2, 0.05, 16.12, 1.55, 0.10, 0.65, Parts.coat("c7ba9f", Finish.STONE), 0.015)

	# 2. Old Mail Post & Supply (x = 17.6, z = 15.73): old weathered brass pillar postbox (Bounty Noticeboard uses 52 px/m Route-B prop_bounty_board!)
	g.tube(15.35, 0.62, 16.18, 0.24, 1.24, Parts.coat("b58241", Finish.IRON), Vector3.UP, 10)
	g.tube(15.35, 1.26, 16.18, 0.28, 0.12, preset.oxide, Vector3.UP, 10)
	g.box(15.35, 1.02, 16.41, 0.22, 0.06, 0.04, preset.iron)

	# 3. Salt Lane (x = 1.9, z = 15.84): wooden salt-drying trays, burlap salt sacks, old-tire onion planters
	for ti in 2:
		var tx := 4.4 + ti * 2.15
		var tz := 16.35
		for lx: float in [-0.72, 0.72]:
			for lz: float in [-0.42, 0.42]:
				g.box(tx + lx, 0.34, tz + lz, 0.09, 0.68, 0.09, preset.dark_wood)
		g.chamfer_box(tx, 0.72, tz, 1.66, 0.16, 1.02, Parts.coat(preset.timber, Finish.TIMBER), 0.02)
		# Heaped coarse pale white salt drying in the sun
		g.chamfer_box(tx, 0.80, tz, 1.48, 0.10, 0.86, Parts.coat("e7dfcd", Finish.STONE), 0.03)
	# Tied burlap salt sacks stacked along Salt Lane wall
	for si in 4:
		g.chamfer_box(-0.9 + si * 0.62, 0.34, 16.15, 0.48, 0.62, 0.42, Parts.coat("b29873", Finish.CANVAS), 0.08)
	# Repurposed old rubber tires filled with soil & fresh green onions / hardy herbs!
	for pi in 3:
		var px := -3.4 + pi * 0.84
		g.tube(px, 0.18, 16.12, 0.36, 0.32, "25232e", Vector3.UP, 12)
		g.tube(px, 0.30, 16.12, 0.26, 0.10, "5a4337", Vector3.UP, 10)
		for blade in 5:
			var ang := float(blade) * 1.25
			g.box(px + cos(ang) * 0.11, 0.48, 16.12 + sin(ang) * 0.11, 0.06, 0.34, 0.06, "5d7d4a", Basis(Vector3.BACK, cos(ang) * 0.18))


static func _build_bunkhouse_and_courtyard(g: Parts, preset: Preset) -> void:
	# Greystone Bunkhouse (灰石公共宿舍大院) on existing East Lot solid Rect2(29.1, 8.55, 8.0, 6.7)!
	# Sturdy 2-story Second-Civilization concrete shelter/dormitory with iron storm shutters,
	# open front doorway -> bunkhouse interior, and bustling communal courtyard in front!
	var cx := 33.1
	var cz := 11.75
	var w := 7.8
	var d := 5.9
	# Concrete foundation plinth & two-story reinforced walls
	g.chamfer_box(cx, 0.24, cz, w + 0.26, 0.48, d + 0.24, Parts.coat(preset.shale, Finish.STONE), 0.035)
	g.chamfer_box(cx, 2.72, cz, w, 4.95, d, Parts.coat("9e907e", Finish.STONE), 0.04)
	# Second-floor concrete belt course & weathered parapet roof with iron patch sheets
	g.chamfer_box(cx, 2.68, cz, w + 0.20, 0.18, d + 0.20, Parts.coat(preset.mortar, Finish.STONE), 0.025)
	g.chamfer_box(cx, 5.26, cz, w + 0.28, 0.28, d + 0.28, Parts.coat(preset.shale, Finish.STONE), 0.03)
	ArchKit.corrugated_roof(g, preset, Vector3(cx, 5.44, cz), w - 0.5, d - 0.5, 0.38, 77)
	# Roof exhaust chimney & rainwater drum
	g.tube(cx - 2.6, 5.85, cz - 1.2, 0.22, 0.95, preset.iron, Vector3.UP, 8)
	g.tube(cx + 2.4, 5.75, cz - 0.8, 0.38, 0.72, preset.oxide, Vector3.UP, 10)

	var front_z := cz + d * 0.5
	# Open wooden front doorway + sturdy stone threshold (honest visual contract for enterable door!)
	g.box(cx, 1.18, front_z + 0.04, 1.56, 2.24, 0.10, "261d1c")
	g.chamfer_box(cx, 2.36, front_z + 0.12, 1.92, 0.18, 0.32, Parts.coat(preset.shale, Finish.STONE), 0.02)
	# Swung-open heavy timber door panel resting ajar beside doorway (facade_greystone_bunkhouse cutout reveals dark interior behind!)
	g.chamfer_box(cx + 0.96, 1.16, front_z + 0.36, 0.14, 2.18, 0.84, Parts.coat(preset.timber, Finish.TIMBER), 0.02, Basis(Vector3.UP, -0.45))
	g.chamfer_box(cx, 0.08, front_z + 0.42, 1.85, 0.14, 0.76, Parts.coat("ba986c", Finish.STONE), 0.02)

	# Exterior rusted steel side stairs climbing to 2nd floor on the east side
	for st in 8:
		g.box(cx + w * 0.5 + 0.38, 0.35 + st * 0.32, front_z - 0.4 - st * 0.36, 0.72, 0.08, 0.32, preset.iron)
	g.beam(Vector3(cx + w * 0.5 + 0.74, 0.5, front_z - 0.3), Vector3(cx + w * 0.5 + 0.74, 3.0, front_z - 3.0), 0.05, preset.oxide)

	# Communal Courtyard right outside Bunkhouse (Hand-Pump Well uses 52 px/m Route-B prop_hand_pump_well!)
	# 1. Elders' weathered wooden bench + warm glowing charcoal brazier (east courtyard)
	g.chamfer_box(35.4, 0.46, 15.85, 1.72, 0.10, 0.48, Parts.coat(preset.timber, Finish.TIMBER), 0.02)
	g.chamfer_box(35.4, 0.78, 15.65, 1.72, 0.34, 0.08, Parts.coat(preset.dark_wood, Finish.TIMBER), 0.015)
	for lx: float in [34.68, 36.12]:
		g.box(lx, 0.24, 15.85, 0.10, 0.44, 0.42, preset.iron)
	# Warm glowing charcoal brazier
	g.tube(35.15, 0.34, 16.95, 0.28, 0.42, preset.iron, Vector3.UP, 10)
	g.tube(35.15, 0.56, 16.95, 0.22, 0.10, Parts.coat("ff943d", Finish.AMBER), Vector3.UP, 10)

	# 3. Communal clothesline strung across east yard
	g.tube(36.3, 1.15, 15.7, 0.05, 2.3, preset.dark_wood, Vector3.UP, 6)
	g.tube(38.1, 1.15, 16.6, 0.05, 2.3, preset.dark_wood, Vector3.UP, 6)
	g.beam(Vector3(36.3, 2.08, 15.7), Vector3(38.1, 2.04, 16.6), 0.02, preset.iron)
	for ci in 3:
		var t := 0.22 + ci * 0.28
		var lx := lerpf(36.3, 38.1, t)
		var lz := lerpf(15.7, 16.6, t)
		g.box(lx, 1.76, lz, 0.36, 0.52, 0.03, ["d8ccb2", "75878a", "b87c60"][ci], Basis(Vector3.UP, -0.45))


static func _build_keeper_ruin_exterior(g: Parts, preset: Preset) -> void:
	# Old Lighthouse Keeper's Half-Collapsed Ruin House on far-east seawall (x = 34.0, z = -0.78)
	# Replaces generic East Freight box with an unmistakable scavenge blind-box landmark!
	var cx := 34.0
	var front_z := -0.78
	var cz := -3.55
	var w := 9.8
	var d := 5.5
	# Stone plinth & weathered half-collapsed walls (intact west half, crumbled east half!)
	g.chamfer_box(cx, 0.20, cz, w + 0.3, 0.40, d + 0.4, Parts.coat(preset.shale, Finish.STONE), 0.03)
	ArchKit.wall_bay(g, preset, Vector3(cx - 2.35, 0.0, cz), 5.1, 3.65, d, "87796a", 0.42, 81)
	ArchKit.wall_bay(g, preset, Vector3(cx + 2.45, 0.0, cz), 4.6, 2.35, d, "7a6b61", 0.85, 82)
	# Half-surviving corrugated roof with exposed rafters over the collapsed east half
	ArchKit.corrugated_roof(g, preset, Vector3(cx - 0.4, 3.72, cz), 8.6, d + 0.5, 0.78, 83)
	# Clear open doorway right at x = 34.0, front_z = -0.78 (portal to_keeper_ruin!)
	g.box(cx, 1.15, front_z + 0.04, 1.48, 2.18, 0.10, "1e1b26")
	g.chamfer_box(cx, 2.30, front_z + 0.10, 1.84, 0.16, 0.28, Parts.coat(preset.timber, Finish.TIMBER), 0.02)
	g.chamfer_box(cx, 0.08, front_z + 0.36, 1.72, 0.12, 0.68, Parts.coat("a89379", Finish.STONE), 0.02)
	# Broken weathered window on west half + fallen rubble pile on east half
	ArchKit.recessed_opening(g, preset, cx - 2.75, 1.08, front_z, 1.45, 1.05, 0.24, false, true)
	ArchKit.highway_debris(g, preset, Vector3(cx + 3.25, 0.0, front_z + 0.18), "rubble_pile", 0.2, 84)
	# Wooden timber seawall overlook platform peeking behind the ruin toward the Twin Beacons!
	g.chamfer_box(cx - 5.4, 0.52, -5.6, 2.6, 0.18, 2.2, Parts.coat(preset.timber, Finish.TIMBER), 0.02)
	for px: float in [cx - 6.5, cx - 4.3]:
		g.box(px, 0.95, -6.55, 0.11, 1.25, 0.11, preset.dark_wood)
	g.beam(Vector3(cx - 6.55, 1.45, -6.55), Vector3(cx - 4.25, 1.45, -6.55), 0.06, preset.timber)


static func _build_jersey_barriers(g: Parts, preset: Preset) -> void:
	# Concrete Jersey barriers marking the pedestrian quarter boundary along existing east median curbs
	# (strictly seated along existing solid Rect2(12.34, 8.6, 9.54, 0.68) so junctions stay 100% safe!)
	for bx: float in [13.8, 16.5, 19.2, 21.3]:
		ArchKit.highway_debris(g, preset, Vector3(bx, 0.0, 8.94), "jersey_barrier", 0.0, int(bx * 10))


static func _build_clock_tower_turbine(built: Node3D, preset: Preset) -> Node3D:
	# Small salvaged wind-vane generator perched atop the brick Clock Tower (greystone.md Pillar 1 Power Chain)
	var mast := Parts.new()
	mast.exposed = true
	var top := Vector3(2.68, 8.20, -0.46)
	mast.tube(top.x, top.y + 0.68, top.z, 0.075, 1.42, Parts.coat(preset.iron, Finish.IRON), Vector3.UP, 8)
	mast.chamfer_box(top.x, top.y + 1.42, top.z, 0.34, 0.28, 0.62, Parts.coat(preset.oxide, Finish.IRON), 0.03)
	# Tail fin
	mast.box(top.x, top.y + 1.46, top.z - 0.56, 0.04, 0.44, 0.52, Parts.coat(preset.faded_cream, Finish.IRON))
	mast.bake(built, "ClockTowerTurbineMast")

	var rotor := Node3D.new()
	rotor.name = "ClockTowerTurbineRotor"
	rotor.position = Vector3(top.x, top.y + 1.42, top.z + 0.36)
	built.add_child(rotor)
	var blades := Parts.new()
	blades.exposed = true
	blades.tube(0.0, 0.0, 0.0, 0.11, 0.16, preset.steel, Vector3.BACK, 8)
	for i in 3:
		var ang := float(i) * TAU / 3.0
		var rot := Basis(Vector3.BACK, ang)
		var dir := Vector3(cos(ang), sin(ang), 0.0)
		blades.box(dir.x * 0.56, dir.y * 0.56, 0.02, 1.02, 0.14, 0.035, Parts.coat("d6ccb4", Finish.IRON), rot)
	blades.bake(rotor, "TurbineBlades")
	return rotor


static func _build_pixel_villagers(parent: Node3D) -> Array[Dictionary]:
	# 2K HD-2D Route-B normal-mapped pixel villagers + Rusty the grey wasteland dog!
	# Exact human scale matching Cal/Mina/Mack/Nora/Finn (~4.6 head ratio, zero white halo, soft shadows).
	var cast_root := Node3D.new()
	cast_root.name = "GreystonePixelCast"
	parent.add_child(cast_root)
	var specs := [
		# [title, prefix, pos, size_m, phase, is_dog]
		["NpcHank", "npc_hank", Vector3(-33.35, 0.26, 0.92), Vector2(0.81, 1.84), 0.2, false],
		["NpcGarrick", "npc_garrick", Vector3(-15.85, 0.02, 0.24), Vector2(1.17, 1.90), 1.1, false],
		["NpcDrVera", "npc_vera", Vector3(-12.55, 0.02, 16.45), Vector2(0.72, 1.78), 0.7, false],
		["NpcGrandmaMartha", "npc_martha", Vector3(16.35, 0.02, 17.05), Vector2(0.63, 1.68), 1.5, false],
		["NpcOldBurt", "npc_burt", Vector3(3.35, 0.02, 16.52), Vector2(0.93, 1.82), 2.4, false],
		["NpcClara", "npc_clara", Vector3(31.42, 0.02, 16.56), Vector2(0.83, 1.76), 0.4, false],
		["NpcToby", "npc_toby", Vector3(34.72, 0.02, 17.24), Vector2(0.80, 1.22), 1.9, false],
		["NpcRustyDog", "npc_rusty", Vector3(33.82, 0.02, 17.34), Vector2(0.81, 0.86), 0.8, true],
	]
	var entries: Array[Dictionary] = []
	for s in specs:
		var node := PropKit.place_prop(cast_root, String(s[0]), String(s[1]), s[2], s[3], true, true)
		entries.append({
			"node": node,
			"base_y": (s[2] as Vector3).y,
			"phase": float(s[4]),
			"dog": bool(s[5]),
		})
	return entries


static func tick_ambient(entries: Array, turbine: Node3D, elapsed: float) -> void:
	if turbine != null:
		turbine.rotation.z = -elapsed * 1.45
	for entry in entries:
		var n: Node3D = entry.node
		var ph: float = float(entry.phase)
		if bool(entry.dog):
			n.position.y = float(entry.base_y) + absf(sin(elapsed * 4.4 + ph)) * 0.032
		else:
			n.position.y = float(entry.base_y) + sin(elapsed * 2.1 + ph) * 0.010
