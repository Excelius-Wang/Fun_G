extends RefCounted
const PLATE_COLOR = "cca982"
const Parts = preload("res://world/parts.gd")
const DARK = "292638"
const BAR = "4a3941"
const RUST = "a94a32"
const CREAM = "f1bf7c"
const TIN = "578483"
const PALE = "a1c5ac"
const LAMP = "ffdd75"
const DEEP = "224855"
var rng := RandomNumberGenerator.new()


func build(root: Node3D):
	rng.seed = 43
	var g := Parts.new()
	# The work bay faces the road. The sill and siding are built from salvaged boards.
	var shed := Transform3D(Basis(Vector3.UP, -.21), Vector3(-6.4, 0, -2.05))
	g.xform = shed
	g.box(0, 1.95, -2.42, 8.35, 3.9, 4.9, DARK)
	g.box(0, .11, .33, 9.25, .22, 2.03, "a2775c")
	g.box(0, .24, .49, 8.9, .05, .12, CREAM)
	for i in 45:
		var x: float = -4.15 + i * .189
		var shade := Color(TIN).lerp(Color(DEEP), rng.randf_range(0, .53))
		if x < -.05 or x > 3.46:
			g.box(x, 1.96, .08, .187, 3.88, .18, shade)
			g.box(x, .61, .13, .184, .91, .183, RUST if i % 9 else "873d35")
		g.box(x, 3.59, .09, .181, .78, .19, shade)
	# Interior light, rolling shutter, parts rack and hoist chain.
	g.box(1.73, 1.47, .088, 3.49, 2.51, .11, "372431")
	for x in [.26, 1.4, 2.21, 3.19]:
		g.box(x, 1.34, .20, .08, 2.3, .08, "654141")
	for i in 3:
		g.box(1.74, .53 + i * .56, .25, 3.31, .061, .17, "925737")
		for j in 11:
			var h := rng.randf_range(.11, .41)
			g.box(
				.28 + j * .286,
				.57 + i * .56 + h * .5,
				.25,
				.21,
				h,
				.18,
				["53363c", "b86339", "774540", "534852", "cc893c"][rng.randi() % 5]
			)
	for i in 7:
		g.box(1.73, 2.55 + i * .115, .21, 3.48, .092, .12, TIN if i < 6 else CREAM)
	for x in [1.11, 2.64]:
		g.box(x, 2.42, .26, 1.04, .091, .18, LAMP)
	for x in [3.04, 3.24]:
		for i in 10:
			g.box(x, 2.4 - .115 * i, .46, .03, .1, .04, "b59065")
	# Office and inset windows with transoms.
	for x in [-3.5, -2.72, -1.94, -.82]:
		g.box(x, 1.94, .21, .8, 1.39, .15, BAR)
		for h in range(2):
			for k in [-1, 1]:
				g.box(
					x + .175 * k,
					1.64 + h * .603,
					.31,
					.30,
					.53,
					.05,
					["f5923b", "ffc354", "eb8439", "ffc86a"][rng.randi() % 4]
				)
		g.box(x, 1.22, .30, .82, .10, .33, CREAM)
	g.box(-.82, .76, .21, .83, .98, .12, DEEP)
	g.box(-.53, 1.01, .33, .1, .08, .09, LAMP)
	for x in [-4.07, -.15, 3.59, 4.14]:
		g.box(x, 1.92, .29, .14, 3.72, .14, "723e31")
		g.box(x, .8, .386, .15, .29, .08, CREAM)
	# Corrugated roof, repair patches and brick exhaust
	g.box(0, 4., -2, 9.04, .27, 6.22, "643333")
	# Patches over the side wall, nailed-up glazing, braces and missing panels.
	for i in 18:
		var z: float = -.15 - i * .265
		g.box(4.21, 1.82, z, .1, 3.65, .25, [DEEP, TIN, BAR, DEEP][i % 4])
	for y in [.33, 1.35, 3.51]:
		g.box(4.3, y, -2.4, .12, .14, 4.84, BAR)
	for i in 7:
		g.box(4.31, .92, -1.1 - i * .32, .1, 1.82, .31, "80402d")
	g.beam(Vector3(4.37, .56, -4.22), Vector3(4.37, 3.40, -.23), .12, CREAM)
	g.beam(Vector3(-4, 1.33, .48), Vector3(-2.66, 2.35, .48), .17, BAR)
	g.beam(Vector3(-3.96, 2.15, .5), Vector3(-2.62, 1.61, .50), .12, "b7774e")
	g.beam(Vector3(-4.4, 4.22, -4.59), Vector3(-3.42, 4.17, .96), .07, BAR)
	g.box(.94, 4.19, -2.49, 1.82, .07, .33, "743329", Basis(Vector3.UP, .46))
	for i in range(6):
		g.box(-.95 + i * .24, 4.23, -3.64, .16, .16, 1.93, BAR)
	g.box(0, 4., 1.11, 9.04, .17, .09, "e88449")
	for i in 32:
		g.box(
			rng.randf_range(-4, 4),
			4.269,
			rng.randf_range(-4, .4),
			.11,
			.028,
			rng.randf_range(.14, .82),
			RUST
		)
	for x in [-3.57, -2.19]:
		g.tube(x, 4.73, -1.69, .23, 1.11, BAR)
		g.tube(x, 5.31, -1.69, .315, .19, CREAM)
		g.tube(x, 5.43, -1.69, .23, .06, DARK)
	g.box(3.27, 4.54, -2.28, 1.25, .62, 1.41, TIN)
	for i in 5:
		g.box(3.27, 4.34 + i * .105, -1.548, .96, .06, .1, DEEP)
	for x in [-2.5, 1.85]:
		g.box(x, 4.51, .87, .11, 1.55, .13, BAR)
	g.box(-.31, 4.62, 1.05, 5.23, 1.34, .21, DARK)
	g.box(-.31, 4.62, 1.17, 5.04, 1.22, .064, DEEP)
	for i in 14:
		var red := i % 2 == 0
		var x: float = -3.92 + i * .273
		g.box(x, 2.97, .71, .277, .12, 1.51, RUST if red else CREAM, Basis(Vector3.RIGHT, .22))
		g.box(x, 2.75, 1.45, .277, .22, .098, "cf5031" if red else "ffd180")
	for x in [-4.05, -.23]:
		g.box(x, 1.44, 1.38, .083, 2.83, .079, BAR)
		g.beam(Vector3(x, 2.49, 1.38), Vector3(x, 2.94, .31), .065, CREAM)
	for x in [.45, 1.71, 3.1]:
		g.tube(x, 3.35, .63, .18, .11, DARK)
		g.tube(x, 3.26, .63, .12, .1, LAMP)
		g.beam(Vector3(x, 3.49, .1), Vector3(x, 3.48, .61), .043, DARK)
	for i in 4:
		g.tube(-3.81, .39 + .228 * i, 1.22, .44, .21, DARK, Vector3.UP, 16)
	g.tube(-3.81, 1.196, 1.22, .24, .015, "161626")
	for p in [Vector3(3.95, .82, 1.11), Vector3(-2.42, .82, 1.02), Vector3(-3.12, .82, 1.08)]:
		g.tube(p.x, p.y, p.z, .323, 1.18, RUST)
		g.tube(p.x, p.y, p.z, .339, .27, CREAM)
		for s in [-1, 1]:
			g.tube(p.x, p.y + .53 * s, p.z, .337, .054, BAR)
	# A disused fuel pump
	g.box(5.1, .17, .89, 1.42, .34, 1.25, BAR)
	g.box(5.1, 1.2, .89, .76, 1.98, .63, RUST)
	g.box(5.1, 1.75, .89, .82, .64, .72, CREAM)
	g.box(5.1, 1.82, 1.27, .62, .34, .03, DARK)
	for i in 4:
		g.box(4.91 + .13 * i, 1.81, 1.31, .063, .17, .036, LAMP)
	g.tube(5.1, 2.26, .89, .21, .39, LAMP)
	for i in 12:
		g.beam(
			Vector3(5.45 + i * .032, 1.81 - sin(i * PI / 12) * 1.18, .89),
			Vector3(5.45 + (i + 1) * .032, 1.81 - sin((i + 1) * PI / 12) * 1.18, .89),
			.07,
			DARK
		)
	g.bake(root, "Workshop")
	g = Parts.new()
	# Water tower on the ridge and the old cliff-side guardrail
	g.xform.origin = Vector3(-.79, 0, 0)
	for x in [-.82, .82]:
		for z in [-.82, .82]:
			g.beam(
				Vector3(x + 1., .0, z - 6.73), Vector3(.73 * x + 1., 3.8, .73 * z - 6.73), .14, BAR
			)
		g.beam(Vector3(1. + x, .5, -5.89), Vector3(1. - x * .8, 3.28, -6.03), .082, RUST)
	g.tube(1., 4.4, -6.73, 1.05, 2.08, "ba5b3c", Vector3.UP, 20)
	g.tube(1., 4.47, -6.73, 1.08, .58, "f7bc72", Vector3.UP, 20)
	for h in [3.39, 3.71, 5.21, 5.50]:
		g.tube(1., h, -6.73, 1.13, .106, BAR, Vector3.UP, 20)
	g.tube(1., 5.61, -6.73, .91, .14, "727978")
	for i in 13:
		g.box(1.54, .38 + i * .389, -5.73, .43, .05, .078, PLATE_COLOR)
	for x in [1.34, 1.73]:
		g.box(x, 2.62, -5.74, .053, 5.13, .08, BAR)
	g.xform = Transform3D.IDENTITY
	for i in range(-15, 16):
		var x: float = i * 2.0
		if i % 5 == 3 or i % 3 == 0:
			continue
		g.box(x, .47, -7.89, .15, .97, .18, BAR, Basis(Vector3.BACK, float(i % 3 - 1) * .18))
		g.box(x, .85, -7.89, .18, .19, .2, CREAM)
		g.box(x, .47, -7.8, 1.99, .18, .1, "865247", Basis(Vector3.BACK, float(i % 4 - 2) * .24))
	# Long power lines, insulators and found timber
	for i in range(-2, 3):
		var x: float = 7.9 + i * 21.
		g.box(x, 3.24, -3.85, .185, 6.48, .18, "54323a")
		g.box(x, 5.91, -3.85, 1.85, .104, .13, BAR)
		g.box(x, .78, -3.85, .21, 1.48, .23, "cf642c")
		for side in [-1, 1]:
			var start := Vector3(x + side * .68, 6.12, -3.85)
			g.tube(start.x, 6.06, start.z, .087, .27, PALE)
			g.beam(Vector3(x, 5.29, -3.85), start - Vector3(0, .20, 0), .062, BAR)
			g.box(x, .91 + side * .28, -3.85, .23, .2, .235, DARK)
			if i == 2:
				continue
			var old := start
			for j in range(1, 25):
				var t := j / 24.0
				var v := (
					start
					+ Vector3(21. * t, -4. * t * (1. - t) * (1.79 + side * .27), sin(t * PI) * .28)
				)
				g.beam(old, v, .049, DARK)
				old = v
	g.bake(root, "Waterworks").scale.y = 1. / preload("res://world/streets.gd").ELEVATION
	return shed
