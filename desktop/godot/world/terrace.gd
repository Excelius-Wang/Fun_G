extends RefCounted
## Greystone's broken dike, old highway shoulder and street furniture.
## Masonry shares the block's elevation scale. Cards and lights are in world metres.

const Parts = preload("res://world/parts.gd")
const Finish = Parts.Finish
const Map = preload("res://world/streets.gd")
const FOLIAGE_SHADER = preload("res://shaders/hd2d_foliage.gdshader")
const STEAM_SHADER = preload("res://shaders/hd2d_steam.gdshader")

const TIMBER = "7d4c34"
const TIMBER_LIGHT = "a96f48"
const IRON = "322b36"
const RUST = "934733"
const BRASS = "d2924a"
const LAMP_GLOW = "ffe078"
const TEAL = "4d7c7c"
const RED_PUMP = "a63e2e"
const CREAM = "e5c490"
const CERAMIC = "e2d4bc"
const BROTH = "d68b38"
const DIKE_BULB := Vector3(.67, .81, -3.79)


static func _remnant(g: Parts, at: Vector3, yaw: float, depth: float, profile: Array, tint: String) -> void:
	# Broken top edge in local X/Y. Extrude each piece back from its cracked face.
	var previous := g.xform
	g.xform = Transform3D(Basis(Vector3.UP, yaw), at)
	var stone := Parts.coat(tint, Finish.STONE)
	var back := Vector3.FORWARD * depth
	for i in range(1, profile.size()):
		var a := Vector3(profile[i - 1].x, profile[i - 1].y, 0.)
		var b := Vector3(profile[i].x, profile[i].y, 0.)
		var foot_a := Vector3(a.x, -.025, 0.)
		var foot_b := Vector3(b.x, -.025, 0.)
		g.quad(foot_a, foot_b, b, a, stone)
		g.quad(a, b, b + back, a + back, stone)
		g.quad(foot_b + back, foot_a + back, a + back, b + back, stone)
		if i == 1:
			g.quad(foot_a + back, foot_a, a, a + back, stone)
		if i == profile.size() - 1:
			g.quad(foot_b, foot_b + back, b + back, b, stone)
	# Follow a fracture from the damaged lip, so it never floats above the break.
	var split: Vector2 = profile[1]
	var p := Vector3(split.x, split.y, .004)
	var elbow := p + Vector3(.065, -.13, .003)
	g.beam(p, elbow, .021, "574744")
	g.beam(elbow, elbow + Vector3(-.11, -.19, .0), .016, "574744")
	g.xform = previous


static func _sandbank(g: Parts, ridge: Vector3, rim: Array) -> void:
	# Irregular toe below grade. Windward faces slope gently into the roadbed.
	var earth := Parts.coat("a57254", Finish.CANVAS)
	var prev: Vector3 = rim.back()
	for point: Vector3 in rim:
		g.quad(ridge, point, prev, ridge, earth)
		prev = point


static func _sandbag(g: Parts, at: Vector3, yaw: float, dye: String) -> void:
	var previous := g.xform
	g.xform = Transform3D(Basis(Vector3.UP, yaw), at)
	var cloth := Parts.coat(dye, Finish.CANVAS)
	g.chamfer_box(0., 0., 0., .69, .223, .398, cloth, .061)
	g.box(0., .008, .198, .578, .021, .022, "756049")
	g.box(-.361, .035, .018, .105, .085, .21, cloth, Basis(Vector3.BACK, -.28))
	g.tube(-.342, .027, .018, .070, .041, TIMBER, Vector3.RIGHT, 7)
	g.xform = previous


static func _work_lamp(g: Parts, bulb: Vector3, cage: bool) -> void:
	var previous := g.xform
	g.xform.origin = bulb
	g.tube(0, .156, 0, .061, .113, "754439", Vector3.UP, 8)
	g.tube(0, .105, 0, .165, .046, "58453e", Vector3.UP, 10)
	g.tube(0, .071, 0, .211, .034, IRON, Vector3.UP, 10)
	g.tube(0, -.02, 0, .079, .163, Parts.coat("ffd483", Finish.AMBER), Vector3.UP, 8)
	if cage:
		g.tube(0, -.114, 0, .111, .024, IRON, Vector3.UP, 8)
		for x: float in [-.089, 0., .089]:
			var z := .108 if x == 0. else .064
			g.beam(Vector3(x, -.108, z), Vector3(x, .061, z), .015, IRON)
	g.xform = previous


static func _build_coastal_overlook(g: Parts) -> void:
	# Dike and pipe tops stay below 1.25 world metres, including the block scale.
	_sandbank(g, Vector3(-.15, .59, -4.17), [
		Vector3(-2.14, -.03, -5.91), Vector3(1.43, -.03, -6.67),
		Vector3(1.53, -.03, -2.94), Vector3(.63, -.03, -1.33),
		Vector3(-.93, -.03, -1.19), Vector3(-2.15, -.03, -2.38)])
	_remnant(g, Vector3(-2.09, 0, -4.21), .086, .48, [
		Vector2(0, .89), Vector2(.47, .96), Vector2(.98, .94),
		Vector2(1.03, .76), Vector2(1.22, .67), Vector2(1.31, .4)], "89776a")
	_remnant(g, Vector3(.52, 0, -3.36), -.062, .42, [
		Vector2(0, .37), Vector2(.24, .62), Vector2(.28, .77),
		Vector2(.53, .79), Vector2(.95, .65)], "a18b74")
	_remnant(g, Vector3(-1.86, 0, -5.58), .14, .29, [
		Vector2(0, .39), Vector2(.18, .56), Vector2(.61, .4), Vector2(.92, .18)], "776966")
	g.beam(Vector3(-1.11, .83, -4.44), Vector3(-.62, .93, -4.4), .033, RUST)
	g.beam(Vector3(-1.16, .84, -4.61), Vector3(-1.22, 1.07, -4.63), .026, IRON)
	g.beam(Vector3(.85, .65, -3.46), Vector3(.47, .81, -3.41), .029, "713d33")

	# Three separate repairs to the approach. Timber holds back the loose fill.
	for step: Array in [
		[-.16, .14, -1.69, 1.55, .056, "6b4333"],
		[-.05, .302, -2.39, 1.26, -.078, "79523a"],
		[-.23, .464, -3.16, 1.43, .031, "543b32"],
	]:
		var x: float = step[0]
		var y: float = step[1]
		var z: float = step[2]
		var width: float = step[3]
		var tilt := Basis(Vector3.UP, step[4])
		g.box(x, y - .082, z, width, .172, .225, Parts.coat(step[5], Finish.TIMBER), tilt)
		g.box(x + .074, y - .108, z - .386, width - .22, .205, .584,
			Parts.coat("a18b78", Finish.STONE), tilt * Basis(Vector3.RIGHT, .047))
		g.tube(x - .39, y + .015, z, .036, .024, "513e3e", Vector3.UP, 6)
	g.box(-.66, .303, -2.68, .265, .077, .409, "897565", Basis(Vector3.UP, -.29))
	_sandbag(g, Vector3(-1.66, .105, -1.55), .16, "a68b60")
	_sandbag(g, Vector3(-1.46, .151, -1.99), -.29, "817459")
	_sandbag(g, Vector3(-1.57, .315, -1.766), .38, "b19874")
	g.box(-1.68, .489, -4.015, .728, 1.04, .062, Parts.coat("88422e", Finish.IRON),
		Basis(Vector3.RIGHT, -.46) * Basis(Vector3.BACK, -.113))
	# Old casing pressed into the sand.
	g.xform = Transform3D(Basis(Vector3.UP, -.36), Vector3(-1.57, .096, -2.715))
	g.tube(0, 0, 0, .411, .281, "35303a", Vector3.BACK, 16)
	g.tube(0, 0, .087, .42, .045, "4a4041", Vector3.BACK, 16)
	g.tube(0, 0, .143, .251, .026, "615049", Vector3.BACK, 14)
	g.tube(0, 0, .166, .199, .025, "211e27", Vector3.BACK, 14)
	g.xform = Transform3D.IDENTITY

	# Buckled railing at the old water line. One length is still tied up by wire.
	for post: Vector3 in [Vector3(-1.91, 1.04, .082), Vector3(-.67, .86, -.13),
			Vector3(.48, .596, .19), Vector3(1.36, .931, -.08)]:
		g.xform = Transform3D(Basis(Vector3.BACK, post.z), Vector3(post.x, 0, -6.32))
		g.tube(0, post.y * .5, 0, .054, post.y, "824733", Vector3.UP, 8)
		g.tube(0, post.y, 0, .04, .014, IRON, Vector3.UP, 8)
	g.xform = Transform3D.IDENTITY
	g.beam(Vector3(-2.08, .922, -6.29), Vector3(-.47, .755, -6.29), .077, RUST)
	g.beam(Vector3(-.61, .738, -6.29), Vector3(.34, .165, -6.29), .064, "67453b")
	g.beam(Vector3(.32, .51, -6.29), Vector3(1.49, .853, -6.29), .058, "714033")
	g.catenary(Vector3(-1.963, .557, -6.32), Vector3(-.62, .465, -6.32), .125, .021, IRON)
	g.catenary(Vector3(-.59, .713, -6.32), Vector3(1.41, .725, -6.32), .25, .023, IRON)
	g.tube(1.136, .515, -3.79, .043, 1.03, RUST, Vector3.UP, 8)
	g.tube(.91, 1.015, -3.79, .044, .511, "644338", Vector3.RIGHT, 8)
	g.tube(1.136, 1.013, -3.79, .062, .102, IRON, Vector3.UP, 8)
	_work_lamp(g, DIKE_BULB, true)


static func _build_east_harbor_terrace(g: Parts) -> void:
	_sandbank(g, Vector3(11.98, .355, -4.673), [
		Vector3(8.36, -.021, -5.78), Vector3(12.91, -.021, -6.15),
		Vector3(12.97, -.021, -1.51), Vector3(8.57, -.021, -2.15)])
	# The old crash barriers have flared feet and broken ends.
	_remnant(g, Vector3(8.46, 0, -1.72), .12, .335, [
		Vector2(0, .34), Vector2(.25, .63), Vector2(.67, .673), Vector2(.89, .586)], "8f7c6f")
	g.box(8.891, .112, -1.756, .98, .24, .42, Parts.coat("71625c", Finish.STONE), Basis(Vector3.UP, .12))
	_remnant(g, Vector3(10.27, 0, -1.837), -.083, .353, [
		Vector2(0, .61), Vector2(.51, .57), Vector2(.7, .455), Vector2(.8, .54),
		Vector2(1.24, .526), Vector2(1.36, .26)], "a18f7d")
	g.box(10.93, .087, -1.88, 1.48, .187, .48, Parts.coat("807067", Finish.STONE), Basis(Vector3.UP, -.083))
	g.box(10.518, .407, -1.803, .31, .122, .029, "ae7345", Basis(Vector3.UP, -.083))
	# W-section crash rail, still bolted to three old channels, bent down at the east end.
	for post: Vector2 in [Vector2(8.72, .074), Vector2(10.427, -.077), Vector2(12.56, -.17)]:
		g.box(post.x, .54, -5.805, .118, 1.095, .162, "654039", Basis(Vector3.BACK, post.y))
	var spans := [Vector3(8.347, .885, -5.606), Vector3(10.91, .966, -5.616),
		Vector3(12.234, .715, -5.552), Vector3(12.846, .796, -5.632)]
	var profile := [Vector3(0, -.217, 0), Vector3(0, -.129, .094), Vector3(0, -.057, .094),
		Vector3(0, .036, 0), Vector3(0, .116, .083), Vector3(0, .207, .016)]
	for i in range(1, spans.size()):
		for j in range(1, profile.size()):
			var a: Vector3 = profile[j - 1]
			var b: Vector3 = profile[j]
			g.quad(spans[i - 1] + a, spans[i] + a, spans[i] + b, spans[i - 1] + b,
				Parts.coat(["744133", "9c6250", "705049", "955740", "b28163"][j - 1], Finish.ENAMEL))
	for p: Vector2 in [Vector2(8.66, .89), Vector2(10.49, .944), Vector2(12.68, .78)]:
		g.tube(p.x, p.y, -5.661, .054, .308, "655252", Vector3.BACK, 6)
	# A buried length of main with a flanged, dark open end facing the viewer.
	g.xform = Transform3D(Basis(Vector3.UP, -.613), Vector3(9.233, .074, -3.141))
	g.tube(0, 0, -.992, .363, 1.994, Parts.coat("824332", Finish.IRON), Vector3.BACK, 14)
	g.tube(0, 0, 0, .435, .127, "ae6444", Vector3.BACK, 14)
	g.tube(0, 0, .069, .306, .025, "392d32", Vector3.BACK, 14)
	for a: float in [-1.26, -.47, .36, 1.18]:
		g.tube(.372 * sin(a), .372 * cos(a), .076, .032, .035, IRON, Vector3.BACK, 6)
	g.xform = Transform3D(Basis(Vector3.UP, .283), Vector3(12.496, .38, -3.174))
	g.box(0, 0, 0, .753, .67, .71, Parts.coat("885939", Finish.TIMBER))
	g.beam(Vector3(-.35, -.24, .365), Vector3(.35, .27, .365), .077, "bc8756")
	for x: float in [-.29, .29]:
		g.box(x, .014, 0, .058, .735, .759, "695048")
	g.xform = Transform3D.IDENTITY
	_drum(g, Vector3(11.678, .071, -3.533), -.154, "774637")


static func _drum(g: Parts, at: Vector3, lean: float, tint: String) -> void:
	var previous := g.xform
	g.xform = Transform3D(Basis(Vector3.BACK, lean), at)
	g.tube(0, .211, 0, .221, .422, Parts.coat(tint, Finish.IRON))
	for h: float in [.035, .285, .413]:
		g.tube(0, h, 0, .235, .029, "66463b")
	g.xform = previous


static func _build_sidewalk_curb_relief(g: Parts) -> void:
	# Each run ends at a fracture, a drain or an improvised ramp. Keep the
	# existing grates at -1.45 and 7.35 open, including their approaches.
	var runs := [
		[-12.2, -10.09, 3], [-9.3, -5.95, 4], [-5.53, -1.95, 4],
		[-.95, 2.076, 4], [2.37, 6.85, 5], [8.596, 11.38, 3],
		[11.92, 15.61, 4], [15.852, 18.71, 3], [19.13, 22.8, 5],
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 157
	for run: Array in runs:
		var x: float = run[0]
		var pitch: float = (run[1] - x) / run[2]
		for i in run[2]:
			var end: float = run[1] if i == run[2] - 1 else x + pitch + rng.randf_range(-.081, .081)
			var yaw := rng.randf_range(-.065, .065)
			var stone := Color("a59180").darkened(rng.randf_range(0., .32))
			g.box((x + end) * .5, rng.randf_range(.002, .021), 1.805 + yaw * .38,
				end - x - .03, .083, .169, Parts.coat(stone.to_html(false), Finish.STONE), Basis(Vector3.UP, yaw))
			x = end
	for p: Vector2 in [Vector2(-9.692, -.063), Vector2(8.193, .085)]:
		var ramp := Basis(Vector3.UP, p.y) * Basis(Vector3.RIGHT, .074)
		g.box(p.x, .026, 1.828, .683, .031, .482, Parts.coat("714b3e", Finish.IRON), ramp)
		g.box(p.x - .183, .036, 1.828, .057, .019, .466, "574341", ramp)


static func _build_power_lines(g: Parts, shed: Transform3D) -> void:
	# A local service drop on the clock lintel, below the existing trunk line.
	var west := shed * Vector3(4.25, 4.66, .524)
	var clock := Vector3(1.749, 5.331, .035)
	var east := Vector3(13.326, 5.51, -.391)
	for end: Vector3 in [west, east]:
		g.tube(end.x, end.y, end.z, .077, .283, "afa78d", Vector3.BACK, 8)
		g.tube(end.x, end.y, end.z + .107, .097, .041, "d5c8a9", Vector3.BACK, 8)
	for line: Vector2 in [Vector2(.69, 0.), Vector2(.884, -.111)]:
		var offset := Vector3(0., line.y, 0.)
		var cable := g.catenary(west + offset, clock + offset, line.x, .032, "211f27", 12)
		var right := Vector3(4.013, 5.322, .296) + offset
		g.beam(clock + offset, right, .032, "211f27")
		# A high stand-off keeps both wires in front of the curved shell.
		var bracket := Vector3(7.441, 5.142, .372) + offset
		g.catenary(right, bracket, line.x * .226, .032, "211f27", 8)
		g.catenary(bracket, east + offset, line.x * .917, .032, "211f27", 14)
		if line.y < 0.:
			g.beam(cable[6], cable[6] + Vector3.DOWN * .168, .028, IRON)
			_work_lamp(g, cable[6] + Vector3.DOWN * .36, false)
	g.beam(Vector3(7.441, 4.492, .064), Vector3(7.441, 5.168, .372), .044, "734337")
	g.beam(Vector3(4.013, 5.307, -.215), Vector3(4.013, 5.307, .306), .064, IRON)
	# A short washing line across the empty ticket bay, clear of the clock and bus.
	var wire := g.catenary(Vector3(1.76, 4.965, .143), Vector3(3.849, 4.88, .082), .149, .016, "584840", 12)
	for rag: Array in [[3, 6, .546, "ae9574"], [7, 9, .427, "646f68"]]:
		var a := wire[rag[0]]
		var b := wire[rag[1]]
		var hem := Vector3(.063, -rag[2], .146)
		g.quad(a + hem, b + hem * .91, b, a, Parts.coat(rag[3], Finish.CANVAS))
		g.beam(a, a + hem, .026, "766453")
		g.box(b.x, b.y, b.z, .035, .106, .048, "8a5839", Basis(Vector3.BACK, .174))


static func _build_hero_3d_props(g: Parts, shed: Transform3D) -> void:
	for seat: Vector3 in [Vector3(2.68, .66, .12), Vector3(4.56, .654, -.12)]:
		g.xform = Transform3D(Basis(Vector3.UP, seat.z), Vector3(seat.x, 0, seat.y))
		g.chamfer_box(0, .45, 0, .38, .065, .38, Parts.coat(TIMBER_LIGHT if seat.z > 0 else "805338", Finish.TIMBER), .016)
		for z: float in [-.13, .13]:
			for x: float in [-.13, .13]:
				g.beam(Vector3(x, .43, z), Vector3(x * 1.23, 0, z * 1.23), .045, TIMBER)
			g.box(0, .16, z, .30, .035, .037, TIMBER)
	g.xform = Transform3D.IDENTITY
	_drum(g, Vector3(3.55, 0, .62), 0., "7f4032")
	g.box(3.55, .448, .62, .46, .062, .37, Parts.coat("ad8154", Finish.TIMBER), Basis(Vector3.UP, -.185))
	g.exposed = false
	# Keep both ceramic bowls and the chopsticks at the existing counter anchors.
	for bx: float in [3.18, 4.14]:
		g.tube(bx, 0.87, 0.34, 0.078, 0.04, IRON, Vector3.UP, 10)
		g.tube(bx, 0.92, 0.34, 0.118, 0.085, CERAMIC, Vector3.UP, 12)
		g.tube(bx, 0.955, 0.34, 0.124, 0.024, TEAL, Vector3.UP, 12)
		g.tube(bx, 0.950, 0.34, 0.098, 0.014, BROTH, Vector3.UP, 10)
		# Pair of wooden chopsticks laid across the rim
		g.beam(Vector3(bx - 0.13, 0.975, 0.30), Vector3(bx + 0.14, 0.975, 0.38), 0.014, TIMBER_LIGHT)

	# Hand-crank fuel pump at the east corner of the garage.
	var base_xf := g.xform
	g.xform = shed * Transform3D(Basis.IDENTITY, Vector3(4.28, 0.0, 0.86))
	g.chamfer_box(0.0, 0.09, 0.0, 0.62, 0.18, 0.52, IRON, 0.03)
	g.chamfer_box(0.0, 0.68, 0.0, 0.48, 1.04, 0.38, RED_PUMP, 0.045)
	# Cream recessed dial bezel + weathered brass trim band
	g.chamfer_box(0.0, 0.86, 0.19, 0.34, 0.30, 0.05, CREAM, 0.015)
	g.chamfer_box(0.0, 0.86, 0.21, 0.26, 0.20, 0.03, IRON, 0.01)
	g.chamfer_box(0.0, 0.46, 0.0, 0.51, 0.07, 0.41, BRASS, 0.015)
	# Crown collar & warm glowing vintage amber glass fuel globe!
	g.chamfer_box(0.0, 1.24, 0.0, 0.38, 0.08, 0.32, IRON, 0.02)
	g.tube(0.0, 1.40, 0.0, 0.15, 0.26, LAMP_GLOW, Vector3.UP, 12)
	g.tube(0.0, 1.54, 0.0, 0.17, 0.05, RED_PUMP, Vector3.UP, 12)
	# Draped black fuel hose & brass nozzle hanging on the east side
	var hose_pts := g.catenary(Vector3(0.25, 0.96, 0.06), Vector3(0.26, 0.54, 0.14), 0.22, 0.028, IRON, 6)
	g.beam(hose_pts[hose_pts.size() - 1], hose_pts[hose_pts.size() - 1] + Vector3(0.04, 0.18, 0.02), 0.032, BRASS)
	g.xform = base_xf


static func build_architecture(built: Node3D, shed: Transform3D) -> void:
	var g := Parts.new()
	g.exposed = true
	_build_coastal_overlook(g)
	_build_east_harbor_terrace(g)
	_build_sidewalk_curb_relief(g)
	_build_power_lines(g, shed)
	_build_hero_3d_props(g, shed)
	g.bake(built, "Dike and highway repairs")


static func _dry_grass(parent: Node3D, title: String, variant: String, foot: Vector3, phase: float) -> void:
	var mi := MeshInstance3D.new()
	mi.name = title
	var tex: Texture2D = load("res://assets/world/foliage_shrub_" + variant + ".png")
	var q := QuadMesh.new()
	q.size = tex.get_size() / 40.
	mi.mesh = q
	mi.position = foot + Vector3.UP * (q.size.y * .5 - .024)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sm := ShaderMaterial.new()
	sm.shader = FOLIAGE_SHADER
	sm.set_shader_parameter("albedo_tex", tex)
	sm.set_shader_parameter("normal_tex", load("res://assets/world/foliage_shrub_" + variant + "_normal.png"))
	sm.set_shader_parameter("hang_mode", 0.)
	sm.set_shader_parameter("sway_amp", .018)
	sm.set_shader_parameter("sway_phase", phase)
	mi.material_override = sm
	parent.add_child(mi)


static func _add_steam_wisp(parent: Node3D, title: String, pos: Vector3, size: Vector2, phase: float) -> void:
	var mi := MeshInstance3D.new()
	mi.name = title
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sm := ShaderMaterial.new()
	sm.shader = STEAM_SHADER
	sm.set_shader_parameter("phase", phase)
	sm.set_shader_parameter("opacity", 0.34)
	sm.render_priority = 6
	mi.material_override = sm
	parent.add_child(mi)


static func build_organic(world_root: Node3D, _shed: Transform3D) -> void:
	var org := Node3D.new()
	org.name = "CoastalOrganicLayer"
	world_root.add_child(org)
	var e := Map.ELEVATION
	_dry_grass(org, "DikeFoot", "a", Vector3(-1.307, .0, -1.197), .24)
	_dry_grass(org, "BrokenRail", "b", Vector3(.894, .109, -6.031), 2.13)
	_dry_grass(org, "TerminalCrack", "b", Vector3(.963, 0, -1.943), 1.12)
	_dry_grass(org, "HighwayFoot", "a", Vector3(9.385, 0, -1.569), 3.76)
	_dry_grass(org, "PumpPier", "b", Vector3(12.887, 0, -.813), 4.95)

	_add_steam_wisp(org, "RamenSteamA", Vector3(3.18, 1.34 * e, 0.36), Vector2(0.32, 0.58), 0.0)
	_add_steam_wisp(org, "RamenSteamB", Vector3(4.14, 1.34 * e, 0.36), Vector2(0.32, 0.58), 2.1)
	_add_steam_wisp(org, "KitchenPotSteam", Vector3(3.65, 1.56 * e, -0.02), Vector2(0.46, 0.72), 4.3)

	var light := OmniLight3D.new()
	light.name = "OverlookLampLight"
	light.position = DIKE_BULB * Vector3(1., e, 1.) + Vector3(0., -.04, .18)
	light.light_color = Color("ffc87a")
	light.light_energy = .87
	light.omni_range = 3.65
	light.omni_attenuation = 1.48
	light.shadow_enabled = false
	world_root.add_child(light)
