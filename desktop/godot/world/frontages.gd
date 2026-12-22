extends RefCounted
const Garage = preload("res://world/garage.gd")
const Parts = preload("res://world/parts.gd")
const Shop = preload("res://world/shop_details.gd")
const Finish = Parts.Finish
const Map = preload("res://world/streets.gd")
const INK = "302733"
const DARK = "50363b"
const DARKER = "1d2934"
const WOOD = "895037"
const WHITE = "f8d393"
const BRASS = "d68d43"
const AQUA = "72aca1"
const STEEL = "45505b"
const RUST = "a64c32"
const LIGHT = "ffce61"
var typeface := SystemFont.new()


func label(
	parent: Node3D, at: Vector3, words: String, width: float, ink: String = WHITE, spin := 0.
):
	var text := preload("res://world/sign.gd").new()
	typeface.font_names = PackedStringArray(["PingFang SC", "Noto Sans CJK SC", "WenQuanYi Zen Hei", "Microsoft YaHei"])
	typeface.font_weight = 850
	text.font = typeface
	text.key = words
	text.max_width = width
	text.modulate = Color(ink)
	text.position = at
	text.rotation.y = spin
	if words == "place.garage":
		text.basis *= Garage.SIGN_MOUNT.basis
	elif words == "place.tea":
		# Slight slant for brush lettering, still one live localized inscription.
		text.basis.y.x = .065
	text.font_size = 42
	text.outline_size = 2
	text.outline_modulate = Color(INK)
	text.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	text.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(text)


func plate(root: Node3D, g, center: Vector3, width: float, words: String, base: String):
	var ht: float = width / 4. * 1.25
	g.chamfer_box(center.x, center.y, center.z, width, ht, .15, INK, .03)
	g.chamfer_box(center.x, center.y, center.z + .05, width - .09, ht - .10, .13, base, .02)
	for s in [-1., 1.]:
		g.chamfer_box(
			center.x,
			center.y + s * (ht / 2. - .095),
			center.z + .134,
			width - .23,
			.042,
			.072,
			BRASS,
			.01
		)
	label(root, center + Vector3(0, 0, .16), words, width * .82)


func _harbor_sign(root: Node3D, g: Parts) -> void:
	var steel := Parts.coat("274a49", Finish.ENAMEL)
	for post: Vector2 in [Vector2(9.58, -.042), Vector2(12.221, .073)]:
		var x := post.x
		var tilt := Basis(Vector3.UP, post.y)
		g.box(x, .104, -2.369, .489, .238, .465, Parts.coat("80736b", Finish.STONE), tilt)
		g.box(x - .032, .244, -2.373, .387, .103, .384, "a4907e", tilt)
		g.beam(Vector3(x - .094, .282, -2.178), Vector3(x + .024, .09, -2.126), .023, DARK)
		g.tube(x, 1.235, -2.369, .082, 2.374, Parts.coat("724137", Finish.IRON), Vector3.UP, 9)
		g.tube(x, .321, -2.369, .115, .105, "544143")
		g.box(x, 2.151, -2.315, .151, .918, .123, STEEL)
	g.tube(9.58, .819, -2.369, .087, .147, "b1773a")
	g.box(10.85, 2.18, -2.25, 3.96, 1.172, .089, steel)
	for y: float in [1.663, 2.697]:
		g.box(10.85, y, -2.198, 3.825, .033, .018, "c1bdac")
	for x: float in [8.954, 12.746]:
		g.box(x, 2.18, -2.198, .032, 1.04, .018, "b7b5a2")
	g.box(9.076, 2.596, -2.173, .383, .304, .042, "755147", Basis(Vector3.BACK, .069))
	for rivet: Vector2 in [Vector2(8.948, 2.666), Vector2(9.153, 2.524)]:
		g.tube(rivet.x, rivet.y, -2.141, .033, .034, "b5a692", Vector3.BACK, 7)
	label(root, Vector3(10.85, 2.18, -2.126), "sign.harbor", 3.205, "ddd9bd")


func _noodle_sign(root: Node3D, g: Parts) -> void:
	# Each board is nailed to battens hung below the remaining rain gutter.
	for x: float in [3.112, 5.889]:
		g.box(x, 2.963, .162, .121, .91, .099, WOOD)
		# Face-on links alternate with the narrow edges of the links between them.
		g.box(x, 3.529, .333, .027, .109, .042, STEEL)
		for y: float in [3.437, 3.598]:
			for side: float in [-.032, .032]:
				g.box(x + side, y, .326, .022, .093, .027, "493b3a")
			for end: float in [-.048, .048]:
				g.box(x, y + end, .326, .075, .021, .027, "69504a")
	for board: Array in [
		[4.493, 2.614, 3.794, .301, "693327", .012],
		[4.521, 2.943, 3.968, .342, "6c3329", .003],
		[4.486, 3.268, 3.855, .287, "7b4131", -.008],
	]:
		g.box(board[0], board[1], .248, board[2], board[3], .092,
			Parts.coat(board[4], Finish.TIMBER), Basis(Vector3.BACK, board[5]))
	g.box(6.301, 2.9, .318, .171, .857, .056, Parts.coat("a07149", Finish.TIMBER), Basis(Vector3.BACK, -.066))
	for nail: Vector2 in [Vector2(2.766, 2.572), Vector2(2.731, 3.23), Vector2(6.327, 2.61), Vector2(6.281, 3.203)]:
		g.tube(nail.x, nail.y, .337, .032, .054, STEEL, Vector3.BACK, 7)
	label(root, Vector3(4.46, 2.942, .348), "place.tea", 3.151, "ffdfa6")


func _station_sign(root: Node3D, g: Parts) -> void:
	g.box(17.48, 3.63, -.356, 3.869, 1.205, .098, "30383e")
	g.box(17.48, 3.63, -.301, 3.771, 1.11, .054, Parts.coat("244650", Finish.ENAMEL))
	for x: float in [15.765, 19.196]:
		g.box(x, 3.576, -.444, .085, 1.21, .157, STEEL)
		for y: float in [3.229, 4.039]:
			g.tube(x, y, -.242, .055, .091, "a29782", Vector3.BACK, 6)
	for chip: Vector3 in [Vector3(15.842, 4.11, .321), Vector3(15.687, 4.031, .077),
			Vector3(19.159, 3.234, .358), Vector3(19.278, 3.309, .132)]:
		g.box(chip.x, chip.y, -.271, chip.z, .098, .015, "6f392b", Basis(Vector3.BACK, .068))
	label(root, Vector3(17.48, 3.63, -.215), "place.water", 3.01, "dcdcc9")


func draw(root: Node3D, shed: Transform3D):
	var g := Parts.new()
	var mount := shed * Garage.SIGN_MOUNT
	label(root, mount * Vector3(0, 0, .101), "place.garage", 4.238, "efdbaf", shed.basis.get_euler().y)
	g.exposed = true
	_harbor_sign(root, g)
	for h in Map.HOUSES:
		house(root, g, h)
	landmarks(g)
	for block: Rect2 in Map.EXTRAS.slice(4, 9):
		var p := block.get_center()
		g.box(p.x, .29, p.y, block.size.x, .58, block.size.y, "77544a")
		g.box(p.x, .62, p.y, block.size.x, .12, block.size.y, "cea573")
		for j in int(block.size.length() / 1.6) + 1:
			var k := block.position + block.size.normalized() * j * 1.54 + Vector2(.21, .21)
			g.box(k.x, .4, k.y, .31, .83, .31, DARK)
			g.box(k.x, .69, k.y, .32, .12, .32, BRASS)
	for x in [-42.1, 42.1]:
		for i in 14:
			g.box(x, 1., i * 2., .53, 2., 1.92, WOOD if i % 3 else RUST)
			g.box(x, 1., i * 2., .64, .23, 1.91, BRASS)
	for i in 24:
		var x: float = -44. + 3.9 * i
		g.box(x, .30, 25.85, 3.6, .60, .4, "986958")
		g.box(x, .59, 25.85, 2.8, .14, .45, "deaa78")
	# West & East lots (Auto Salvage crane yard and Greystone Bunkhouse) are now built by GreystoneQuarters.
	# Gate posts and transverse sun-bleached road markings on the two junctions.
	for s in [-1., 1.]:
		for i in 2:
			for j in 5:
				g.box(
					s * (Map.CROSS - 3.8 + j * .02),
					.022,
					1.22 + i * (Map.BACK - Map.MAIN) + j * .78,
					.96,
					.03,
					.31,
					"cea671"
				)
		for z in [7., 16.45]:
			g.box(s * 28.7, 1.37, z, .21, 2.74, .21, DARK)
			g.box(s * 28.7, 2.9, z, .43, .43, .43, LIGHT)
	g.bake(root, "The two streets")


func _bus_window(g: Parts, x: float, missing: bool) -> void:
	# Retain the rubber channel and bent aluminium extrusion of a coach window.
	var center := Vector3(x, 3.991, .196)
	var corners: Array[Vector2] = []
	for i in 4:
		var start := PI + i * PI / 2.
		var pivot := Vector2.from_angle(start + PI / 4.).sign() * Vector2(.522, .17)
		for j in 4:
			corners.append(pivot + Vector2.from_angle(start + j * PI / 6.) * .118)
	g.box(x, center.y, .155, 1.202, .505, .039, "252f37")
	var prev := corners.back() as Vector2
	for corner in corners:
		var a := center + Vector3(prev.x, prev.y, 0)
		var b := center + Vector3(corner.x, corner.y, 0)
		g.beam(a, b, .083, "484648")
		g.beam(a + Vector3.BACK * .039, b + Vector3.BACK * .039, .048, "beb6a2")
		prev = corner
	g.box(x + .122, center.y, .212, .058, .548, .055, "9a988e")
	# Jagged remnants of tinted glass, one sash largely knocked out.
	var glass := Parts.coat("526d71", Finish.ENAMEL)
	if missing:
		g.quad(center + Vector3(-.57, -.205, 0), center + Vector3(.1, -.253, 0),
			center + Vector3(.1, .019, 0), center + Vector3(-.57, .19, 0), glass)
		g.beam(center + Vector3(-.509, .161, .016), center + Vector3(-.348, .12, .016), .021, "adbcaf")
		g.beam(center + Vector3(.217, -.274, .005), center + Vector3(.486, -.12, .005), .053, "85503f")
	else:
		g.quad(center + Vector3(-.58, -.251, 0), center + Vector3(.104, -.251, 0),
			center + Vector3(.104, .25, 0), center + Vector3(-.58, -.027, 0), glass)
		g.box(x + .365, center.y, .186, .421, .491, .019, glass)
		g.beam(center + Vector3(.318, .246, .012), center + Vector3(.429, .066, .012), .023, "aebeb2")
		g.beam(center + Vector3(.429, .066, .012), center + Vector3(.369, -.111, .012), .021, INK)


func _bus_roof(g: Parts) -> void:
	# An old half-shell wedged into the missing east bay of the ticket office.
	# Its rain gutter carries the sign. The window band sits above both chains.
	g.box(4.714, 3.625, .134, 5.514, .113, .386, "684138")
	g.box(4.628, 3.669, .334, 5.329, .048, .061, "698386")
	g.box(5.766, 3.97, -.064, 3.422, .83, .398, Parts.coat("bcb496", Finish.ENAMEL))
	_bus_window(g, 4.933, true)
	_bus_window(g, 6.555, false)
	var curve := [Vector3(0, 4.321, .151), Vector3(0, 4.431, .136),
		Vector3(0, 4.567, .031), Vector3(0, 4.662, -.178),
		Vector3(0, 4.718, -.574), Vector3(0, 4.725, -2.742), Vector3(0, 4.53, -3.15)]
	var colors := ["496b77", "547e8c", "a8afa2", "c6bc9d", "54717b", "724437"]
	var left := Vector3.RIGHT * 4.063
	var right := Vector3.RIGHT * 7.482
	for i in range(1, curve.size()):
		var a: Vector3 = curve[i - 1]
		var b: Vector3 = curve[i]
		g.quad(left + a, right + a, right + b, left + b, Parts.coat(colors[i - 1], Finish.ENAMEL))
		for end: Vector3 in [left, right]:
			g.beam(end + a, end + b, .069, "734337")
	# The cut end and worn stripe break up the cream and blue paint.
	g.box(5.736, 4.362, .157, .38, .085, .021, RUST)
	g.box(5.652, 4.448, .137, .182, .114, .021, "8e5139", Basis(Vector3.RIGHT, -.515))
	g.box(7.171, 4.691, -.329, .573, .022, .294, "985436", Basis(Vector3.RIGHT, .148))
	g.box(4.788, 4.735, -2.467, 1.279, .024, .28, "844832", Basis(Vector3.UP, -.072))
	for vent: Vector3 in [Vector3(4.946, -1.929, .083), Vector3(5.847, -1.483, -.044), Vector3(6.72, -1.07, -.119)]:
		var yaw := Basis(Vector3.UP, vent.z)
		var lid := yaw * Basis(Vector3.RIGHT, .173 + vent.z)
		g.box(vent.x, 4.785, vent.y, .753, .133, .725, DARKER, yaw)
		g.box(vent.x, 4.894, vent.y, .801, .082, .788, Parts.coat("817b6b" if vent.z > 0 else "637b7b", Finish.IRON), lid)
		g.box(vent.x, 4.936, vent.y, .474, .039, .076, "9d947e", lid)
	g.tube(6.968, 4.761, -1.746, .261, .119, RUST)
	g.tube(6.968, 5.189, -1.746, .155, .951, Parts.coat("765249", Finish.IRON), Vector3.UP, 10)
	g.tube(6.968, 5.326, -1.746, .174, .082, "453638")
	g.tube(6.968, 5.68, -1.746, .187, .072, "945337")
	g.tube(6.968, 5.72, -1.746, .139, .018, INK)


func landmarks(g):
	_bus_roof(g)
	# A second, tilted roof over the clinic, patched from solar collectors.
	for i in 4:
		var x: float = -18.82 + 2.21 * i
		g.box(x, 3.78, 12.8, 2.12, .16, 2.34, STEEL, Basis(Vector3.RIGHT, .31))
		for j in 4:
			g.box(
				x - .77 + j * .508, 3.89, 12.80, .467, .088, 2.11, DARKER, Basis(Vector3.RIGHT, .31)
			)
			g.box(x - .77 + j * .508, 3.99, 12.59, .44, .034, .088, AQUA)
		g.box(x, 3.60, 11.84, .16, 1.31, .14, INK)
	# At the salt works, steam used to vent into these broad ducts.
	for x in [-1.78, -.64]:
		g.tube(x, 3.85, 12.53, .43, 1.22, STEEL)
		g.tube(x, 4.31, 12.53, .48, .2, RUST)
		g.tube(x, 4.50, 12.53, .33, .07, INK)
		g.tube(x, 3.45, 12.53, .54, .29, WOOD)
	for i in 8:
		g.box(2.68, .36 + .061 * i, 16.32, .97 - i * .068, .224, .52, WHITE if i % 2 else "c6ae8d")
	for r in [2.75, 3.18]:
		g.box(.23, r, 13.61, .17, .29, 4.66, BRASS)
	# Outgoing letters drying under the post office canopy.
	g.beam(Vector3(15.64, 1.83, 16.68), Vector3(19.49, 2.06, 16.68), .039, INK)
	for i in 7:
		g.box(
			15.92 + i * .49,
			1.69 + i * .03,
			16.69,
			.32,
			.38,
			.022,
			[WHITE, "e59054", "f3c77b"][i % 3],
			Basis(Vector3.BACK, -.04 + i * .019)
		)
		g.box(15.93 + i * .49, 1.866 + i * .03, 16.72, .068, .119, .046, DARK)
	for i in 5:
		g.box(-20.04 + i * .91, 3.44, -4.25, .77, .11, 1.94, "915041", Basis(Vector3.UP, .22))
		g.box(-20.04 + i * .91, 3.57, -4.25, .15, .17, 1.94, INK, Basis(Vector3.UP, .22))


func house(root: Node3D, g, h: Array):
	var id: String = h[0]
	if id == "freight":
		# Far-east seawall slot is now Old Lighthouse Keeper's Half-Collapsed Ruin (GreystoneQuarters).
		return
	var x: float = h[1].x
	var z: float = h[1].y
	var w: float = h[2]
	var d: float = h[3]
	var y: float = h[4]
	var e: float = w / 2.
	g.box(x, .14, z - d * .5, w + .28, .28, d + .54, WOOD)
	if id == "tea" or id == "water":
		# Keep the rear volume and full-height end walls. Leave the front
		# open between them, all the way back to the interior partition.
		var recess := 1.99 if id == "tea" else 1.34
		g.box(x, y * .5, z - (d + recess) * .5, w, y, d - recess, h[5])
		for side: float in [-1., 1.]:
			g.box(x + side * (e - .10), y * .5, z - recess * .5, .20, y, recess, h[5])
	else:
		g.box(x, y * .5, z - d * .5, w, y, d, h[5])
		if not id in ["west", "market", "clinic", "mill", "mail"]:
			g.box(x, .56, z + .05, w, .56, .19, DARK)
			g.box(x, 1.01, z + .10, w, .061, .12, BRASS)
			for i in [-1., 1.]:
				g.box(x + i * (e - .1), y / 2., z + .13, .21, y, .22, DARK)
				g.box(x + i * (e - .1), .41, z + .13, .29, .81, .29, "ac8865")
	if id == "tea":
		g.box(x, y + .062, z - d * .5, w, .149, d + .622, Parts.coat("6c5044", Finish.IRON))
	elif id != "water":
		var count := int(w / .32)
		for j in count:
			var c: float = x - e + (j + .5) * w / count
			var tint := Color(h[6]).darkened([.19, .08, .18, .09, .0][j % 5])
			g.box(c, y + .08, z - d * .5, w / count + .012, .18, d + .81, tint)
			g.box(c - .11, y + .19, z - d * .5, .043, .06, d + .81, WOOD if j % 7 else BRASS)
	g.box(x, y - .04, z + .4, w + .3, .16, .16, INK)
	g.box(x, y + .09, z + .43, w + .26, .075, .09, RUST if id in ["water", "tea"] else BRASS)
	var entry := x + e - 1.19
	if id == "tea":
		g.exposed = false
		_kitchen(g)
		g.chamfer_box(x + e - 1.02, .12, z + .34, 1.58, .24, .56, "c08e67", .028)
		g.chamfer_box(x - .76, .78, z + .32, 3.68, .15, .48, Parts.coat("ce894d", Finish.TIMBER), .025)
		g.chamfer_box(x - .76, .86, z + .54, 3.70, .045, .055, BRASS, .01)
		g.exposed = true
		_noodle_sign(root, g)
		return
	if id == "water":
		_pump_house(root, g)
		# Close the gap between the original eaves and the underside of the sheets.
		g.box(x, y + .038, z - d * .5, w, .088, d, DARKER)
		Shop.roof(g, Vector3(x, 3.24, z - d * .5), 9.52, 5.96, [
			"447779", "55817d", "306574", "346d79", "919083", "437f80", "367385", "396d77",
			"508080", "4c797c", "366575", "446f72", "3b687a", "895345", "417883", "356476"
		])
		g.chamfer_box(21.175, .12, z + .32, 1.66, .24, .54, "c08e67", .028)
		for j in 2:
			var cx: float = x + 1.9 - j * 2.45
			g.tube(cx, y + .17, z - 3., 1.035, .082, DARKER, Vector3.UP, 18)
			g.tube(cx, y + 1.13, z - 3., 1.01, 1.87, "407982", Vector3.UP, 18)
			for r in [.41, 1.32, 2.03]:
				g.tube(cx, y + r, z - 3., 1.057, .136, WHITE)
			g.tube(cx, y + 2.15, z - 3., .85, .17, STEEL)
		_water_drums(g)
		_station_sign(root, g)
		return
	if id in ["west", "market", "clinic", "mill", "mail"]:
		# Stage 2 Scene Factory v1.2: 40 art px/m AI pixel facade_skin replaces procedural flat front boxes;
		# keep the 3D shell, roof, awnings, upper dormers & localized shop signboards intact!
		if id == "west":
			g.box(x, y + 1.28, z - d * .5 - .67, w - 1.65, 2., d - 1.42, DARK)
			for j in 6:
				g.box(
					x - 2.53 + j, y + 1.12, z - 1.31, .57, 1.02, .14, LIGHT if j in [2, 3, 5] else INK
				)
			g.box(x, y + 2.37, z - d * .5 - .61, w - .78, .25, d - .65, RUST)
			plate(root, g, Vector3(x, y + .41, z + .5), 4.35, h[7], DARKER)
		elif id == "clinic" or id == "mail":
			for j in 12:
				g.box(
					x - e + .4 + (w - .76) * j / 11.,
					y - .06,
					z + .52,
					.66,
					.095,
					1.21,
					WHITE if j % 2 else h[6],
					Basis(Vector3.RIGHT, .22)
				)
			plate(root, g, Vector3(x, y + .53, z + .4), 4.18, h[7], DARKER)
		else:
			var mount := Vector3(x - .7, y + .22, z + .55)
			if id == "market":
				mount = Vector3(x - 1.04, y + .72, z + .89)
			plate(root, g, mount, 4.46, h[7], DARKER)
			for j in 3:
				var r: float = x + e - 1.19 - j * 1.1
				g.tube(r, y + .57, z - d + .66, .33, .85, DARK)
				g.tube(r, y + 1., z - d + .66, .451, .163, STEEL)
		return
	g.box(entry, 1.21, z + .12, 1.34, 2.42, .2, INK)
	g.box(entry, 1.13, z + .18, 1.12, 2.24, .18, "514045")
	g.box(entry, 1.71, z + .31, .7, .72, .07, LIGHT)
	g.box(entry, 1.67, z + .36, .08, .81, .08, DARK)
	g.box(entry + .4, .92, z + .33, .14, .075, .11, WHITE)
	g.box(entry, .13, z + .28, 1.57, .26, .62, "c08e67")
	if id in ["freight", "mill", "market"]:
		g.box(x - .74, 1.4, z + .11, w - 3.6, 2.57, .24, INK)
		for i in 12:
			g.box(
				x - .74,
				2.53 - i * .181,
				z + .263,
				w - 3.86,
				.162,
				.119,
				STEEL if i % 3 else "59636a"
			)
		for j in 3:
			var cx: float = x - e + .76 + .92 * j
			g.box(cx, .58, z + .49, .89, 1.14, .85, "ad663c")
			g.box(cx, .56, z + .945, .72, .77, .064, WOOD)
			g.beam(Vector3(cx - .41, .15, z + 1.), Vector3(cx + .41, .94, z + 1.), .091, BRASS)
	else:
		var n := int((w - 2.78) / .75)
		for i in n:
			var center: float = x - e + .72 + .75 * i
			g.box(center, 1.62, z + .14, .74, 1.33, .16, DARKER)
			g.box(center, 1.64, z + .238, .61, 1.08, .044, LIGHT if i % 4 else "e9883e")
			g.box(center, 1.77, z + .273, .64, .079, .053, INK)
			g.box(center, 1.01, z + .23, .79, .09, .35, WHITE)
	if id == "west":
		g.box(x, y + 1.28, z - d * .5 - .67, w - 1.65, 2., d - 1.42, DARK)
		for j in 6:
			g.box(
				x - 2.53 + j, y + 1.12, z - 1.31, .57, 1.02, .14, LIGHT if j in [2, 3, 5] else INK
			)
		g.box(x, y + 2.37, z - d * .5 - .61, w - .78, .25, d - .65, RUST)
		plate(root, g, Vector3(x, y + .41, z + .5), 4.35, h[7], DARKER)
	elif id == "clinic" or id == "mail":
		for j in 12:
			g.box(
				x - e + .4 + (w - .76) * j / 11.,
				y - .44,
				z + .52,
				.66,
				.095,
				1.21,
				WHITE if j % 2 else h[6],
				Basis(Vector3.RIGHT, .22)
			)
		plate(root, g, Vector3(x, y + .53, z + .4), 4.18, h[7], DARKER)
		if id == "mail":
			g.box(x - 2., .88, z + .76, .72, 1.51, .59, RUST)
			g.box(x - 2., 1.31, z + 1.07, .53, .114, .057, INK)
		else:
			g.box(x - 3.45, y + .72, z + .39, 1.12, 1.29, .23, "226263")
			for j in 2:
				g.box(x - 3.45, y + .72, z + .53, .26 if j else .88, .88 if j else .26, .094, WHITE)
	else:
		var mount := Vector3(x - .7, y + .22, z + .55)
		if id == "market":
			mount = Vector3(x - 1.04, y + .72, z + .89)
		plate(root, g, mount, 4.46, h[7], DARKER)
		for j in 3:
			var r: float = x + e - 1.19 - j * 1.1
			g.tube(r, y + .57, z - d + .66, .33, .85, DARK)
			g.tube(r, y + 1., z - d + .66, .451, .163, STEEL)
		if id == "freight":
			g.box(x - 3., y + 1.56, z - 3., .27, 3.19, .29, BRASS)
			g.beam(Vector3(x - 3., y + 2., z - 3.), Vector3(x + 2., y + 3.1, z - 3.), .223, BRASS)
			g.box(x + 1.93, y + 1.88, z - 3., .047, 2.21, .045, INK)


func _kitchen(g: Parts) -> void:
	# House coordinates here are in the street grid. End walls run to z=-2.20.
	var wood := Parts.coat("aa603b", Finish.TIMBER)
	g.box(5.65, 1.25, -1.205, .20, 2.17, 1.99, wood)
	g.box(7.52, 1.25, -1.205, .13, 2.17, 1.99, wood)
	g.box(3.65, 2.24, -.64, 3.80, .18, .87, wood)
	Shop.door(g, 6.60, -.18, 1.70, 2.25, .32, "80523e")
	# Old tiled range wall, oak top, inset toe space and brackets under the pass.
	g.box(3.65, 1.29, -2.236, 3.8, 2.04, .093, wood)
	for row in 5:
		for i in 12:
			g.box(1.923 + i * .314, .64 + .237 * row, -2.175, .302, .226, .039,
				"e8bd84" if (row + i) % 4 else "cc9262")
	g.box(3.69, .49, -.33, 3.74, .43, .39, wood)
	g.box(3.69, .64, -.07, 3.74, .13, .20, INK)
	g.box(3.69, .35, -.1, 3.74, .107, .16, "52716a")
	for i in 12:
		g.box(2.02 + i * .305, .49, -.115, .259, .225, .064, "6d9483" if i % 3 else "57766b")
	for x: float in [2.14, 3.37, 4.61, 5.5]:
		g.beam(Vector3(x, .37, -.08), Vector3(x, .75, .288), .085, WOOD)
	# The range is on the near side of the galley. Steam already rises at x=3.65.
	g.box(3.63, .55, -.709, 3.48, .52, .78, "864934")
	g.box(3.63, .817, -.68, 3.52, .092, .75, "d19158")
	g.box(3.63, .87, -.333, 3.54, .032, .059, "864431")
	g.box(3.63, 1.155, -.968, 3.50, .74, .081, WOOD)
	for i in 14:
		for j in 3:
			var tile := Parts.coat("eda766" if (i + j) % 4 else "df9351", Finish.AMBER)
			g.box(2.016 + i * .248, .944 + j * .161, -.922, .239, .153, .045, tile)
	g.tube(3.65, .887, -.606, .33, .074, INK)
	g.tube(3.65, .95, -.606, .264, .073, Parts.coat("ff962a", Finish.AMBER))
	g.tube(3.65, 1.061, -.606, .294, .191, "bc5f32", Vector3.UP, 16)
	g.tube(3.65, 1.163, -.606, .317, .049, "fac276", Vector3.UP, 16)
	g.tube(3.65, 1.19, -.606, .266, .012, Parts.coat("ffbc40", Finish.AMBER))
	for x: float in [3.31, 3.99]:
		g.box(x, 1.118, -.61, .14, .048, .113, INK)
	# Baffled copper hood. Its near lip sits just below the projected curtain hem.
	g.box(3.65, 1.94, -.62, .59, .82, .49, STEEL)
	g.chamfer_box(3.65, 1.595, -.643, .94, .17, .71, "975132", .034)
	g.box(3.65, 1.503, -.302, .94, .051, .068, BRASS)
	g.box(3.65, 1.46, -.341, .76, .05, .07, LIGHT)
	_utensils(g)
	_noren(g)


func _utensils(g: Parts) -> void:
	# A rail hangs below the lintel, ahead of the backsplash.
	g.tube(2.57, 1.493, -.305, .032, 1.05, INK, Vector3.RIGHT, 8)
	for x: float in [2.11, 3.03]:
		g.box(x, 1.85, -.305, .033, .71, .033, INK)
	for i in 4:
		var x := 2.211 + .226 * i
		var y := 1.077 + .073 * (i % 3)
		var metal := "cb783b" if i % 2 else "c4cbc2"
		g.tube(x, 1.475, -.266, .037, .076, BRASS, Vector3.BACK, 8)
		g.beam(Vector3(x, 1.46, -.252), Vector3(x - .037, y, -.235), .037, metal)
		g.tube(x - .037, y, -.222, .091, .064, metal, Vector3.BACK, 10)
		g.tube(x - .037, y, -.183, .061, .022, WOOD if i % 2 else STEEL, Vector3.BACK, 10)
	for y: float in [.91, 1.24]:
		g.box(4.81, y, -.588, 1.16, .069, .54, WOOD)
		g.box(4.81, y + .018, -.305, 1.16, .026, .039, BRASS)
	for x: float in [4.26, 5.35]:
		g.box(x, 1.184, -.66, .066, .66, .088, DARK)
	for i in 3:
		var x := 4.453 + i * .351
		for j in (3 + i % 2):
			g.tube(x, .974 + j * .063, -.491, .127, .048, "ffdfa8", Vector3.UP, 10)
		g.tube(x, 1.35, -.49, .097, .16, [AQUA, RUST, "e5bf82"][i], Vector3.UP, 8)
		g.tube(x, 1.445, -.49, .106, .036, DARK, Vector3.UP, 8)


func _noren(g: Parts) -> void:
	for x: float in [1.837, 5.55]:
		g.box(x, 2.182, -.095, .064, .092, .311, INK)
	g.tube(3.69, 2.16, .017, .041, 3.82, WOOD, Vector3.RIGHT, 8)
	# Five uneven drops and the door-side sixth rolled up for service.
	for cloth: Array in [
		[2.126, .535, 1.761, .034, "8e4332"], [2.721, .587, 1.817, -.019, "7e4a38"],
		[3.352, .604, 1.898, .015, "97563c"], [3.956, .537, 1.852, -.041, "6c5244"],
		[4.534, .569, 1.739, .024, "8e4332"],
	]:
		var x: float = cloth[0]
		var width: float = cloth[1]
		var hem: float = cloth[2]
		var tilt := Basis(Vector3.BACK, cloth[3])
		var cotton := Parts.coat(cloth[4], Finish.CANVAS)
		g.box(x, (2.18 + hem) * .5, .046, width, 2.18 - hem, .061, cotton, tilt)
		g.box(x - width * .31, 2.137, .082, .108, .126, .041, cotton)
		g.box(x + width * .21, hem + .101, .086, .032, .182, .022, Color(cloth[4]).darkened(.23), tilt)
	g.box(2.276, 1.848, .091, .14, .126, .024, "97765b", Basis(Vector3.BACK, .11))
	g.tube(5.181, 2.103, .066, .091, .633, Parts.coat("7e4a38", Finish.CANVAS), Vector3.RIGHT, 9)
	g.tube(5.208, 2.119, .055, .118, .079, "ad8e69", Vector3.RIGHT, 8)
	g.beam(Vector3(5.217, 2.086, .155), Vector3(5.27, 1.942, .145), .03, "a58b6c")


func _water_drums(g: Parts) -> void:
	for drum: Array in [[13.746, -.201, .843, "466264"], [14.338, -.313, .78, "6a7768"]]:
		var x: float = drum[0]
		var z: float = drum[1]
		var h: float = drum[2]
		g.tube(x, h * .5, z, .255, h, Parts.coat(drum[3], Finish.IRON))
		for y: float in [.073, h * .63, h - .022]:
			g.tube(x, y, z, .271, .042, "734d3e")
		g.tube(x, h, z, .239, .022, "575452")
		g.tube(x, (1.02 + h) * .5, z, .033, 1.04 - h, STEEL, Vector3.UP, 8)
		g.tube(x, 1.02, (z - .45) * .5, .039, z + .45, STEEL, Vector3.BACK, 8)
		g.tube((x + 14.068) * .5, 1.02, -.45, .04, absf(x - 14.068) + .066, STEEL, Vector3.RIGHT, 8)


func _pump_house(root: Node3D, g: Parts) -> void:
	var teal := Parts.coat("53898b", Finish.IRON)
	var stone := Parts.coat("ba9575", Finish.STONE)
	# Build up to the window and door openings, leaving a deep return at each jamb.
	for limits: Vector2 in [Vector2(13.505, 14.35), Vector2(19.35, 20.40), Vector2(21.95, 22.455)]:
		var x := (limits.x + limits.y) * .5
		var w := limits.y - limits.x
		g.box(x, 1.674, -1.39, w, 2.792, 1.34, teal)
		for j in ceili(w / .26):
			var rib := limits.x + .078 + .26 * j
			g.box(rib, 1.65, -.683, .069, 2.78, .092, "395961")
			g.box(rib - .021, 1.65, -.634, .026, 2.78, .022, "80a797")
	g.box(16.85, .65, -1.39, 5., .736, 1.34, teal)
	g.box(16.85, 2.695, -1.39, 5., .75, 1.34, teal)
	g.box(21.175, 2.785, -1.39, 1.55, .57, 1.34, teal)
	for i in 20:
		g.box(14.454 + i * .25, 2.69, -.69, .038, .72, .09, "719890")
	for x: float in [14.29, 19.41, 20.309, 22.045]:
		g.chamfer_box(x, 1.65, -.644, .144, 2.8, .178, "385c60", .02)
		for y: float in [.56, 2.77]:
			g.box(x, y, -.546, .17, .17, .045, "875444")
			g.tube(x, y, -.508, .036, .032, "dab474", Vector3.BACK, 6)
	for i in 14:
		g.chamfer_box(13.795 + .489 * i, .355, -.664, .482, .18, .258,
			"98533c" if i % 3 else "b86f49", .021)
	g.chamfer_box(16.971, .469, -.642, 6.83, .093, .223, stone, .015)
	g.chamfer_box(22.15, .391, -.65, .39, .23, .242, stone, .025)
	# Two welds between ribs, clear of the window and the door reveal.
	g.box(13.774, 1.683, -.585, .41, .55, .048, Parts.coat("743e34", Finish.IRON), Basis(Vector3.BACK, .062))
	g.box(20.072, 2.019, -.581, .36, .76, .055, Parts.coat("646161", Finish.IRON), Basis(Vector3.BACK, -.041))
	g.box(20.066, 1.66, -.544, .343, .031, .026, "936148")
	g.exposed = false
	_control_room(root, g)
	g.exposed = true
	_manifold(g)
	Shop.door(g, 21.175, -.666, 1.55, 2.5, .36, "476165", true)
	var slope := Basis(Vector3.RIGHT, .19)
	g.chamfer_box(21.175, 2.66, -.446, 1.91, .113, .82, teal, .019, slope)
	g.box(21.175, 2.577, -.039, 1.94, .106, .078, "bb6a37")
	for x: float in [20.352, 21.998]:
		g.beam(Vector3(x, 2.178, -.63), Vector3(x, 2.565, -.089), .067, INK)


func _control_room(root: Node3D, g: Parts) -> void:
	# A clear pane 45 cm behind the face, with iron glazing bars on the outside.
	# The console, needles and returns have their own depth behind the glass.
	g.chamfer_box(16.85, 1.02, -.856, 5.25, .124, .721, Parts.coat("deb989", Finish.STONE), .024)
	g.box(16.85, 2.309, -.91, 5.18, .134, .67, DARKER)
	g.box(16.85, 2.275, -.564, 5.23, .045, .075, "a76842")
	g.box(16.85, 1.64, -1.863, 4.97, 1.36, .069, Parts.coat("ffbf67", Finish.AMBER))
	g.box(16.85, 1.087, -1.613, 4.91, .172, .745, "3b565c")
	g.box(16.85, 1.147, -1.247, 4.86, .057, .083, BRASS)
	for i in 4:
		var x := 14.975 + 1.25 * i
		var backing := Parts.coat("de974b" if i % 2 else "eda459", Finish.AMBER)
		g.box(x, 1.455, -1.746, 1.18, .88, .082, backing)
		for side: float in [-1., 1.]:
			g.tube(x + .462 * side, 1.53, -1.526, .043, .93, "796052", Vector3.UP, 8)
			g.tube(x + .462 * side, 1.332, -1.526, .067, .091, BRASS, Vector3.UP, 8)
		if i == 0 or i == 3:
			# The two outside bays each watch one feed. Leave light between them.
			g.chamfer_box(x, 1.32, -1.493, .67, .325, .256, "587270", .028)
			_gauge(g, x - .103, 1.38, .168, -.8 + .46 * i)
			for j in 3:
				g.box(x + .124 + .076 * j, 1.286, -1.35, .046, .126, .062, [RUST, AQUA, LIGHT][j])
		elif i == 1:
			g.box(x, 1.202, -1.431, .761, .083, .246, STEEL)
			for j in 3:
				var lever := x - .26 + j * .227
				var tip := lever + (.064 if j == 1 else -.047)
				g.beam(Vector3(lever, 1.237, -1.392), Vector3(tip, 1.374, -1.362), .038, INK)
				g.tube(tip, 1.388, -1.361, .052, .094, RUST, Vector3.BACK, 8)
		else:
			for j in 3:
				var px := x - .291 + j * .269
				g.box(px, 1.325, -1.472, .167, .302, .129, STEEL)
				g.box(px, 1.325, -1.393, .103, .238, .034, DARKER)
				var h := .065 + j * .045
				g.box(px, 1.213 + h * .5, -1.359, .061, h, .04, AQUA)
		g.box(x, 1.543, -1.456, .582, .085, .128, DARKER)
		g.box(x, 1.54, -1.39, .511, .050, .051, LIGHT)
	for i in 5:
		var post := 14.35 + 1.25 * i
		g.chamfer_box(post, 1.673, -1.09, .093, 1.25, .17, INK, .014)
		g.box(post - .032, 1.673, -.992, .028, 1.25, .038, "859383")
	for y: float in [1.121, 1.888, 2.202]:
		g.box(16.85, y, -1.091, 5.04, .066, .165, DARKER)
		g.box(16.85, y + .021, -1.002, 5.04, .019, .026, "a09979")
	var glass := Parts.new()
	glass.panel(Vector3(16.85, 1.66, -1.17), Vector3(2.50, 0, 0), Vector3(0, .60, 0), WHITE)
	var pane := StandardMaterial3D.new()
	pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pane.albedo_color = Color(1.0, .73, .37, .12)
	pane.roughness = .21
	glass.bake(root, "Control room glazing", pane).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _gauge(g: Parts, x: float, y: float, radius: float, angle: float) -> void:
	g.tube(x, y, -1.351, radius, .108, INK, Vector3.BACK, 16)
	g.tube(x, y, -1.291, radius * .83, .038, Parts.coat("ffdf91", Finish.AMBER), Vector3.BACK, 16)
	var pivot := Vector3(x, y, -1.257)
	for i in 5:
		var a := (i - 2) * .67
		var dir := Vector3(sin(a), cos(a), 0)
		g.beam(pivot + dir * .091, pivot + dir * .126, .018, DARK)
	g.beam(pivot, pivot + Vector3(sin(angle), cos(angle), 0) * .119, .023, "a62623")
	g.tube(x, y, -1.238, .03, .033, INK, Vector3.BACK, 8)


func _manifold(g: Parts) -> void:
	# From the tank saddles down either side of the window, then across the plinth.
	var pipe := Parts.coat("8eaca2", Finish.ENAMEL)
	for pair: Vector2 in [Vector2(14.068, 17.43), Vector2(19.716, 19.88)]:
		var x := pair.x
		g.tube((x + pair.y) * .5, 3.438, -3.72, .098, pair.y - x, pipe, Vector3.RIGHT)
		g.tube(x, 3.438, -2.085, .089, 3.27, pipe, Vector3.BACK)
		g.tube(x, 2.052, -.45, .09, 2.824, pipe)
		for y: float in [.66, .94, 2.435, 3.411]:
			g.tube(x, y, -.45, .123, .142, "936346")
			g.tube(x, y + .046, -.45, .132, .035, BRASS)
		g.box(x, 2.435, -.59, .183, .091, .243, INK)
		g.tube(x, .832, -.537, .064, .239, "886944", Vector3.BACK, 8)
	g.tube(16.895, .677, -.45, .079, 5.691, pipe, Vector3.RIGHT)
	g.tube(16.895, .833, -.538, .039, 5.681, "b2754c", Vector3.RIGHT, 8)
	for x: float in [14.563, 16.915, 18.286, 19.159]:
		g.box(x, .724, -.615, .131, .381, .218, STEEL)
		g.tube(x, .677, -.45, .092, .124, "b69161", Vector3.RIGHT)
	for valve: Array in [[14.993, 0., "99372b"], [16.136, .324, "5c5a60"], [18.021, -.19, "99372b"]]:
		var x: float = valve[0]
		g.tube(x, .677, -.45, .113, .337, "91553b", Vector3.RIGHT)
		for s: float in [-.175, .175]:
			g.tube(x + s, .677, -.45, .124, .042, BRASS, Vector3.RIGHT)
		g.tube(x, .677, -.318, .062, .274, STEEL, Vector3.BACK)
		_handwheel(g, Vector3(x, .677, -.165), valve[1], valve[2])


func _handwheel(g: Parts, hub: Vector3, turn: float, paint: String) -> void:
	var rim := Parts.coat(paint, Finish.ENAMEL)
	var previous := hub + Vector3(cos(turn), sin(turn), 0) * .179
	for i in range(1, 13):
		var a := turn + TAU * i / 12.
		var point := hub + Vector3(cos(a), sin(a), 0) * .179
		g.beam(previous, point, .044, rim if i != 5 else "935f45")
		if i % 3 == 0:
			g.beam(hub, point, .032, rim)
		previous = point
	g.tube(hub.x, hub.y, hub.z, .058, .086, rim, Vector3.BACK, 8)
	g.tube(hub.x, hub.y, hub.z + .055, .031, .032, BRASS, Vector3.BACK, 6)
