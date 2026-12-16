extends RefCounted
const Parts = preload("res://world/parts.gd")
const FRAME = "412c32"
const RUST = "864333"
const SUN = "cc7541"
const TAR = "272231"
const FADED = "887359"
const IVORY = "e5bc76"


func wreck(g, base: Vector3, yaw: float, paint: String):
	# The two hulks have been stripped for working parts. Bent A-pillars and
	# a missing bonnet leave the frame visible right through the engine bay.
	g.xform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, -.12), base)
	g.box(0, .18, 0, 4.49, .38, 1.85, FRAME)
	g.box(-.47, .52, 0, 3.54, .34, 1.83, paint)
	g.box(1.54, .39, 0, 1.47, .21, 1.93, TAR)
	for i in 7:
		g.box(1.1 + .143 * i, .64, .04, .103, .55, .84, "514044")
	g.box(-.36, 1.43, 0, 2.06, .1, 1.59, RUST, Basis(Vector3.RIGHT, -.11))
	for i in 8:
		g.box(
			-1.24 + i * .24,
			1.50,
			0,
			.203,
			.04,
			1.54,
			paint if i % 3 else RUST,
			Basis(Vector3.RIGHT, -.11)
		)
	for side in [-1., 1.]:
		var z: float = side * .91
		g.box(-.21, .73, z, 2.42, .47, .071, paint)
		g.box(-.21, .93, z, 2.42, .065, .093, SUN)
		g.box(1.49, .54, z, 1.58, .25, .08, RUST)
		g.box(.065, .83, z * 1.07, .19, .078, .06, FRAME)
		g.beam(Vector3(-1.86, .62, z), Vector3(-1.20, 1.43, z * .83), .097, FRAME)
		g.beam(Vector3(-.43, .73, z), Vector3(-.47, 1.43, z * .83), .091, RUST)
		g.beam(Vector3(1.04, .62, z), Vector3(.55, 1.44, z * .83), .073, SUN)
		g.box(-2.30, .47, z, .14, .28, .21, RUST)
		g.tube(-1.57, .25, z, .4, .32, TAR, Vector3.BACK)
		g.tube(-1.57, .25, z * 1.23, .22, .12, RUST, Vector3.BACK)
		g.tube(1.49, .21, z, .29, .37, RUST, Vector3.BACK)
		g.tube(1.49, .21, z * 1.24, .11, .12, FRAME, Vector3.BACK)
	g.box(2.23, .15, 0, .14, .15, 2.2, FADED, Basis(Vector3.RIGHT, .16))
	g.xform = Transform3D.IDENTITY


func debris(root: Node3D):
	var g := Parts.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 52
	wreck(g, Vector3(-7.8, .06, 12.1), -.54, "894434")
	wreck(g, Vector3(4.93, .04, -6.48), .33, "56716b")
	wreck(g, Vector3(34., .08, 27.36), -.58, "8b4937")
	wreck(g, Vector3(-35., .09, 27.36), -1.20, "976943")
	for pos in [
		Vector3(-13., 0, 27.4),
		Vector3(9.78, 0, 29.0),
		Vector3(-3.88, 0, 27.3),
		Vector3(14.1, 0, 27.33),
		Vector3(-13.6, 0, 27.1)
	]:
		g.xform.origin = pos
		for i in 16:
			var h := rng.randf_range(.15, .78)
			g.box(
				rng.randf_range(-1.45, 1.45),
				h * .34,
				rng.randf_range(-.63, .63),
				rng.randf_range(.23, 1.1),
				h,
				rng.randf_range(.43, .93),
				[RUST, FADED, FRAME, "745046"][i % 4],
				Basis(Vector3.UP, rng.randf()) * Basis(Vector3.BACK, rng.randf() - .6)
			)
		g.beam(Vector3(-1.61, .08, -.06), Vector3(1.22, 1.20, -.14), .17, FRAME)
		g.beam(Vector3(-.15, .08, -.16), Vector3(.2, 1.38, .68), .075, RUST)
		for i in 3:
			g.tube(-.86, .22 + .21 * i, .33, .39, .195, TAR)
			g.tube(-.86, .32 + .21 * i, .33, .23, .021, "151926")
	g.xform = Transform3D.IDENTITY
	for i in 27:
		var x: float = i * 1.87 - 24.
		if i % 6 == 4 or i % 5 == 3:
			continue
		var z: float = 26.6 + .22 * sin(float(i))
		g.box(x, .61, z, .19, 1.18, .16, FRAME, Basis(Vector3.BACK, sin(x) * .3))
		g.box(
			x, .69, z, 1.92, .28, .12, RUST if i % 2 else FADED, Basis(Vector3.BACK, sin(x) * .22)
		)
		g.box(x, .82, z, .25, .08, .2, IVORY)
	# Remains of a collapsed elevated approach at the western edge.
	for i in 3:
		var x: float = -30. + i * 2.7
		var high: float = [3.9, 2.72, 1.57][i]
		g.box(x, high * .5, -6.04, 1.16, high, 1.23, "795952")
		g.box(x, high + .08, -6.04, 1.93, .62, 2.02, "936c57", Basis(Vector3.BACK, -.09 * i))
		for stripe in 3:
			g.box(
				x - .32 + .29 * stripe, high - .49, -5.401, .14, .91 - .21 * stripe, .048, "966d55"
			)
		g.box(x, .36, -6.04, 1.33, .72, 1.37, "685151")
		for j in 8:
			var a := Vector3(x - .8 + j * .23, high + .19, -5.28)
			g.beam(
				a,
				a + Vector3(rng.randf_range(-.9, .25), rng.randf_range(.58, 1.43), -.32),
				.054,
				FRAME
			)
	for i in 135:
		var x := rng.randf_range(-42., 42.)
		var z := rng.randf_range(6.01, 8.23) if i % 2 else rng.randf_range(-7.21, -.35)
		if absf(absf(x) - 25.) < 3.7 or absf(x - 10.5) < 2.3 or (x < -.05 and x > -11. and z < 0.):
			continue
		g.box(
			x,
			.036,
			z,
			rng.randf_range(.11, .53),
			rng.randf_range(.045, .14),
			rng.randf_range(.05, .23),
			[RUST, FRAME, FADED, IVORY][i % 4],
			Basis(Vector3.UP, rng.randf() * PI)
		)
	# Rope suspension, fallen lamp and improvised hazard stripes
	for i in 6:
		g.box(9.66, .29 + i * .14, -2.27, .172, .139, .19, TAR if i % 2 else "d58236")
	g.beam(Vector3(-12.91, .0, -1.5), Vector3(-12.26, 3.97, -1.57), .12, FRAME)
	g.beam(Vector3(-12.26, 3.97, -1.57), Vector3(-11.29, 3.62, -1.39), .12, RUST)
	g.box(-11.24, 3.55, -1.42, .52, .27, .26, FRAME)
	g.box(-11.24, 3.38, -1.42, .37, .12, .26, "ffca69")
	g.bake(root, "Remnants")
	# Scraps from a retired salt merchant's pennant.
	var cloth := Parts.new()
	for strip in 8:
		var y := 5.62 - strip * .104
		for j in range(10 - (strip * 7) % 4):
			var x := 8.04 + j * .236
			cloth.panel(
				Vector3(x, y, -3.85),
				Vector3(.119, 0, 0),
				Vector3(0, .053, 0),
				"edc58a" if strip == 2 else "a33221"
			)
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/pennant.gdshader")
	cloth.bake(root, "Torn signal pennant", material)
