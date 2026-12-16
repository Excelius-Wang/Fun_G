extends RefCounted
const Parts = preload("res://world/parts.gd")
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
	var text := Label3D.new()
	typeface.font_names = PackedStringArray(["PingFang SC", "Noto Sans CJK SC", "Microsoft YaHei"])
	typeface.font_weight = 850
	text.font = typeface
	text.text = words
	text.modulate = Color(ink)
	text.position = at
	text.rotation.y = spin
	text.font_size = 42
	text.pixel_size = width / (42. * words.length())
	text.outline_size = 2
	text.outline_modulate = Color(INK)
	text.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	text.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(text)


func plate(root: Node3D, g, center: Vector3, width: float, words: String, base: String):
	var ht: float = width / words.length() * 1.25
	g.box(center.x, center.y, center.z, width, ht, .13, INK)
	g.box(center.x, center.y, center.z + .05, width - .09, ht - .10, .13, base)
	for s in [-1., 1.]:
		g.box(
			center.x,
			center.y + s * (ht / 2. - .095),
			center.z + .134,
			width - .23,
			.038,
			.07,
			BRASS
		)
	label(root, center + Vector3(0, 0, .16), words, width * .82)


func draw(root: Node3D, shed: Transform3D):
	var g := Parts.new()
	g.xform = shed
	for i in 28:
		var x: float = -4.39 + i * .324
		var color = [RUST, "833c32", "95412f", "b35837", "72443d"][posmod(i * 7, 5)]
		if i >= 7 and i < 12:
			color = ["39605e", "478279"][i % 2]
		g.box(x, 4.16, -2.0, .323, .08, 6.2, color)
		g.box(x - .12, 4.23, -2., .043, .07, 6.2, DARK)
		if i % 2:
			g.box(x, 4.23, .37, .28, .04, 1.25, "b55632")
	for i in 5:
		g.box(-2.75 + .17 * i, 4.26, -2.9, .15, .07, 1.85, "836259")
	g.box(0, 4.21, -.46, 8.98, .084, .09, WOOD)
	g.box(0, 4.21, -4., 8.98, .084, .07, DARK)
	label(root, shed * Vector3(-.35, 4.62, 1.24), "灰 石 修 理 铺".replace(" ", ""), 4.34, WHITE, -.21)
	g.xform = Transform3D.IDENTITY
	plate(root, g, Vector3(11., 1.60, -2.25), 3.96, "白盐港→", "285657")
	for x in [9.66, 12.37]:
		g.box(x, .93, -2.37, .15, 1.8, .17, DARK)
		g.box(x, .45, -2.37, .18, .25, .18, BRASS)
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
	# East and west lots, disused scales and canvas salvage shed.
	for x in [-33.65, 33.1]:
		for i in 4:
			g.box(x, 1., 10. + i * 1.56, 7.1, 2., 1.44, ["764537", "755042", "8a4f39", "653938"][i])
			g.box(x, 2.03, 10. + i * 1.56, 7.2, .09, 1.54, "b86c44")
			for j in 10:
				g.box(x - 3. + j * .67, 2.1, 10. + i * 1.56, .045, .07, 1.53, DARK)
		for j in 6:
			g.box(x - 3. + j * 1.18, 1., 15.46, .087, 2.07, .12, INK)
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


func landmarks(g):
	# A reused bus roof marks the noodle stall. The three vent panels still open.
	for i in 3:
		var x: float = 2.92 + 1.23 * i
		g.box(x, 2.58, -2.43, 1.11, .17, 1.36, DARKER)
		g.box(x, 2.69, -2.56, 1.02, .17, 1.03, "7d9786", Basis(Vector3.RIGHT, .17))
		g.box(x, 2.74, -2.17, .947, .14, .08, WHITE)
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
	# The blue barrels at the water point are linked to the rooftop tanks.
	for x in [14.05, 18.82]:
		g.box(x, 1.73, -.45, .12, 3.41, .13, AQUA)
		g.box(x, 3.37, -2.14, .14, .21, 3.31, AQUA)
		g.box(x, .94, -.32, .32, .13, .25, BRASS)
	for i in 5:
		g.box(-20.04 + i * .91, 3.44, -4.25, .77, .11, 1.94, "915041", Basis(Vector3.UP, .22))
		g.box(-20.04 + i * .91, 3.57, -4.25, .15, .17, 1.94, INK, Basis(Vector3.UP, .22))


func house(root: Node3D, g, h: Array):
	var id: String = h[0]
	var x: float = h[1].x
	var z: float = h[1].y
	var w: float = h[2]
	var d: float = h[3]
	var y: float = h[4]
	var e: float = w / 2.
	g.box(x, .14, z - d * .5, w + .28, .28, d + .54, WOOD)
	g.box(x, y * .5, z - d * .5, w, y, d, h[5])
	g.box(x, .56, z + .05, w, .56, .19, DARK)
	g.box(x, 1.01, z + .10, w, .061, .12, BRASS)
	for i in [-1., 1.]:
		g.box(x + i * (e - .1), y / 2., z + .13, .21, y, .22, DARK)
		g.box(x + i * (e - .1), .41, z + .13, .29, .81, .29, "ac8865")
	var count := int(w / .32)
	for j in count:
		var c: float = x - e + (j + .5) * w / count
		var tint := Color(h[6]).darkened([.19, .08, .18, .09, .0][j % 5])
		g.box(c, y + .08, z - d * .5, w / count + .012, .18, d + .81, tint)
		g.box(c - .11, y + .19, z - d * .5, .043, .06, d + .81, WOOD if j % 7 else BRASS)
	g.box(x, y - .04, z + .4, w + .3, .16, .16, INK)
	g.box(x, y + .09, z + .43, w + .26, .075, .09, BRASS)
	var entry := x + e - 1.19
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
	if id == "tea":
		plate(root, g, Vector3(x - .14, y + .62, z + .3), 3.8, "末班车面摊", "8c3526")
		g.box(x - .82, .78, z + .45, 3.2, .17, .77, BRASS)
		for i in 5:
			g.box(x - e + .51 + .8 * i, 1.94, z + .51, .75, .68 - (i % 2) * .09, .11, "ab3923")
			g.box(x - e + .51 + .8 * i, 1.77, z + .58, .46, .064, .04, WHITE)
		for i in 3:
			g.tube(x - 1.72 + i * .84, .96, z + .59, .155, .14, WHITE)
			g.tube(x - 1.72 + i * .84, 1.03, z + .59, .115, .018, WOOD)
		for s in [-1., 1.]:
			g.tube(x + s * (e - .23), 1.98, z + .48, .21, .5, "ed5b2c")
			g.tube(x + s * (e - .23), 2., z + .48, .23, .141, LIGHT)
		g.tube(x + 1.48, y + .64, z - 1.8, .165, 1.18, STEEL)
		g.tube(x + 1.48, y + 1.24, z - 1.8, .3, .16, INK)
	elif id == "water":
		for j in 2:
			var cx: float = x + 1.9 - j * 2.45
			g.tube(cx, y + 1.13, z - 3., 1.01, 1.87, "407982", Vector3.UP, 18)
			for r in [.41, 1.32, 2.03]:
				g.tube(cx, y + r, z - 3., 1.057, .136, WHITE)
			g.tube(cx, y + 2.15, z - 3., .85, .17, STEEL)
		for j in 5:
			g.tube(x - 3.52 + j * .7, .46, z + .55, .33, .92, AQUA if j % 2 else "457785")
		plate(root, g, Vector3(x - .5, y + .56, z + .43), 3.83, "配水站", "16495a")
	elif id == "west":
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
