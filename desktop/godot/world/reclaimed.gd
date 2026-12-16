extends RefCounted
## Remains of the ferry terminal. All ground supports sit on the footprint
## of an existing shop or the closed stair tower. Upper windows have open frames.
const Map = preload("res://world/streets.gd")
const Parts = preload("res://world/parts.gd")
const MORTAR = "a28b75"
const LIME = "cab094"
const SHALE = "776761"
const EARTH = "76524a"
const STEEL = "47343a"
const OXIDE = "924332"
const BAND = "587676"
var g := Parts.new()
var rng := RandomNumberGenerator.new()


func _bar(at: Vector3, h: float, lean: float):
	var mid := at + Vector3(0, h * .64, 0)
	g.beam(at, mid, .044, STEEL)
	g.beam(mid, at + Vector3(lean, h, .04), .038, OXIDE)


func _crack(at: Vector3, span: float, side: float):
	for i in 5:
		var v := at + Vector3(side * [.2, -.11, .18, .1, -.06][i] * span, -span * .2, 0)
		g.beam(at, v, .028, STEEL)
		if i == 2:
			g.beam(at, at + Vector3(-.17 * side, -.12, 0) * span, .023, EARTH)
		at = v


func _pillar(x: float, z: float, h: float):
	g.box(x, h * .5, z, .46, h, .42, MORTAR)
	g.box(x - .17, h * .5, z + .21, .12, h, .025, LIME)
	g.box(x, .41, z, .54, .82, .49, SHALE)
	g.box(x, 1.08, z + .22, .46, .46, .024, BAND)
	for j in 16:
		var y := rng.randf_range(.24, h)
		g.box(
			x + rng.randf_range(-.18, .18),
			y,
			z + .238,
			rng.randf_range(.04, .14),
			rng.randf_range(.03, .21),
			.023,
			[SHALE, LIME, EARTH][j % 3]
		)
	_crack(Vector3(x - .05, h - .08, z + .232), .82, 1.)
	for j in 3:
		_bar(
			Vector3(x - .17 + .15 * j, h - .06, z),
			rng.randf_range(.25, .71),
			rng.randf_range(-.23, .28)
		)


func _masonry(x: float, y: float, z: float, side: float, widths: Array):
	# Missing courses expose red brick under old flaking limewash.
	for i in widths.size():
		var w: float = widths[i]
		var cx := x + side * w * .5
		var cy := y + i * .182 + .091
		g.box(cx, cy, z, w, .184, .32, MORTAR)
		g.box(cx, cy, z + .158, w - .014, .165, .023, LIME if i % 4 else MORTAR)
		var n := mini(ceili(w / .31), 1 + i % 3)
		for j in n:
			var bx := x + side * (w - .15 - j * .31)
			g.box(
				bx, cy, z + .018, .298, .166, .349, [OXIDE, EARTH, "b96440", "a65a45"][(i + j) % 4]
			)
		if w > .86:
			g.box(x + side * .3, cy, z + .175, .26, .17, .015, MORTAR)


func _sill(x: float, y: float, z: float, w: float):
	g.box(x, y, z, w, .25, .57, SHALE)
	g.box(x, y + .081, z, w + .03, .138, .61, LIME)
	for j in int(3 * w):
		g.box(
			x + rng.randf_range(-w * .48, w * .48),
			y + .045,
			z + .31,
			.061,
			rng.randf_range(.04, .18),
			.027,
			MORTAR if j % 3 else EARTH
		)


func _return_wall(x: float, y: float, z: float):
	var base := g.xform
	g.xform = base * Transform3D(Basis(Vector3.UP, PI * .5), Vector3(x, y, z))
	_masonry(0, 0, 0, 1., [2.43, 2.31, 2.24, 2., 1.63, 1.44, 1.53, 1.27, 1.05, .84, .57, .62, .34])
	g.xform = base


func _debris(x: float, y: float, z: float, span: float):
	for j in int(span * 6):
		var r := rng.randf_range(.06, .28)
		var rot := Basis(Vector3.UP, rng.randf() * PI) * Basis(Vector3.BACK, rng.randf() - .42)
		g.box(
			x + rng.randf_range(-span, span) * .5,
			y + r * .25,
			z + rng.randf_range(-.52, .49),
			r * 1.65,
			r,
			r * .92,
			[MORTAR, OXIDE, SHALE, EARTH, LIME][j % 5],
			rot
		)


func _terminal():
	# This surviving window faces the first bus bay. A tin awning with
	# three hatches and the working kitchen fit inside the old ticket office.
	_pillar(-2.94, .032, 5.27)
	_pillar(2.92, .032, 3.53)
	_sill(-.05, 2.67, -.18, 6.38)
	_return_wall(-2.94, 2.75, -.14)
	_masonry(-2.8, 2.78, -.19, 1., [4.57, 4.17, 3.93, 3.29, 3.16, 2.78])
	_masonry(-2.75, 3.87, -.18, 1., [.7, .61, .69, .62, .6, .61, .65, .58])
	_masonry(2.77, 2.78, -.19, -1., [.45, .31])
	g.box(-.78, 4.62, -.18, .48, 1.7, .37, MORTAR)
	g.box(-.82, 4.48, .018, .16, 1.24, .044, LIME)
	_sill(-1.45, 5.37, -.16, 3.52)
	_sill(-1.49, 3.85, -.18, 1.65)
	_crack(Vector3(-1.12, 3.72, .012), .58, -1.)
	_masonry(-3.07, 5.5, -.16, 1., [1.95, 1.21, 1.04, .87, .52])
	# Twisted frame still attached to the surviving lintel.
	g.box(-1.30, 4.6, -.22, .057, 1.43, .107, STEEL, Basis(Vector3.BACK, .16))
	g.box(-1.56, 4.8, -.20, 1.12, .065, .08, OXIDE, Basis(Vector3.BACK, -.09))
	g.beam(Vector3(.08, 5.34, -.13), Vector3(1.16, 5.06, -.16), .059, STEEL)
	g.beam(Vector3(.17, 5.31, -.23), Vector3(.64, 4.73, -.21), .035, OXIDE)
	for x in [-2.72, -.86, -.63, .25]:
		_bar(Vector3(x, 5.38, -.18), rng.randf_range(.33, .84), -.17)
	for i in 4:
		g.box(-2.43 + i * .41, 3.55, .018, .39, .22, .039, BAND if i != 1 else SHALE)
	_debris(1.66, 2.58, -.95, 1.83)
	g.beam(Vector3(2.89, 3.2, -.14), Vector3(1.4, 2.66, -1.6), .16, EARTH)
	g.beam(Vector3(2.8, 3.36, -.16), Vector3(2.6, 2.56, -1.66), .096, STEEL)


func _workshop():
	# Old workshop gable above the replacement roof, with two severed beams.
	_pillar(-4.27, .25, 4.63)
	_pillar(4.19, .29, 5.57)
	_sill(2.65, 4.37, .17, 3.48)
	_masonry(4.22, 4.49, .18, -1., [2.09, 2.21, 1.86, 1.47, 1.28, 1., .92, .63, .46])
	_return_wall(4.22, 4.52, .02)
	g.beam(Vector3(3.73, 5.73, .11), Vector3(1.53, 4.69, -.77), .183, EARTH)
	g.beam(Vector3(3.72, 5.78, .11), Vector3(1.5, 4.75, -.77), .074, OXIDE)
	_crack(Vector3(3.67, 5.79, .375), .78, -1.)
	_bar(Vector3(3.92, 6., .17), .92, -.46)
	_bar(Vector3(4.07, 6., .17), .41, .1)
	_masonry(-4.42, 4.31, -3.6, 1., [1.65, 1.31, 1., .65, .51])
	_debris(-3.28, 4.3, -3.22, 1.77)
	_debris(3.64, 4.32, -.76, 1.13)


func _pumping_house(e: float, y: float):
	_pillar(-e, .035, 6.52)
	_pillar(e - .06, .035, 5.93)
	_sill(-e + 1.3, y + .32, -.12, 3.13)
	_masonry(-e + .2, y + .44, -.14, 1., [2.61, 2.75, 2.3, 2., 1.54, 1.31, 1.4, 1.02, .8, .51])
	_return_wall(-e, y + .26, -.31)
	for j in 2:
		var a := Vector3(-e, 5.57 + .31 * j, -.2)
		g.beam(a, a + Vector3(2.17, -.11, 0), .23, EARTH)
		g.beam(a + Vector3(2.17, -.11, 0), a + Vector3(3.05, -.89, 0), .19, OXIDE)
	g.beam(Vector3(e, 5.53, -.17), Vector3(2.57, 4.03, -.54), .22, BAND)
	g.beam(Vector3(e - .31, 4.44, -.09), Vector3(e - .31, 1., -.09), .24, BAND)
	for j in 6:
		g.box(e - .24, 1.57 + j * .52, .031, .55, .1, .31, EARTH)
	_debris(-e + 1.53, y + .25, -1.56, 2.7)


func _salt_works(e: float, y: float):
	# One open bay remains. Keep the low side towards the north road.
	_pillar(e - .14, .02, 5.06)
	_sill(e - 2.27, y + .31, -.56, 4.71)
	_masonry(e - .08, y + .42, -.56, -1., [4.32, 4.14, 3.67, 3.31])
	for x in [e - .31, e - 2.17]:
		g.box(x, y + 1.65, -.55, .43, 1.58, .44, MORTAR)
		_crack(Vector3(x - .12, y + 2.29, -.32), .65, 1.)
		_bar(Vector3(x, y + 2.47, -.53), .57, .15)
	_sill(e - 1.59, y + 2.49, -.57, 3.29)
	_masonry(e - .14, y + 2.62, -.57, -1., [1.26, .88, .43])
	g.beam(Vector3(e - 2.3, y + 2.31, -.62), Vector3(e - 3.38, y + .97, -1.64), .174, EARTH)
	_debris(e - 2.91, y + .26, -1.35, 2.48)


func build(root: Node3D, shed: Transform3D):
	rng.seed = 251
	g.xform = shed
	_workshop()
	g.xform = Transform3D(Basis(Vector3.UP, .14), Vector3(-12.33, 0, -2.45))
	_platform()
	for h in Map.HOUSES:
		var e: float = h[2] * .5
		var y: float = h[4]
		g.xform = Transform3D(Basis.IDENTITY, Vector3(h[1].x, 0, h[1].y))
		match h[0]:
			"tea":
				_terminal()
				_clock_tower()
			"water":
				_pumping_house(e, y)
				_high_pump_house(e)
			"mill":
				_salt_works(e, y)
				_tin(.86, y, -3.86, 8, "656762")
				_tin(-2.45, y, -1.96, 6, "97654b")
			"market", "mail":
				if h[0] == "mail":
					_sorting_room()
					_upper_post()
				else:
					_tenement()
					_tin(2.31, y, -3.68, 7, BAND)
				_pillar(-e + .16, .01, y + 1.77)
				_return_wall(-e + .15, y + .21, -.66)
				_masonry(-e + .26, y + .21, -.68, 1., [2.02, 1.76, 1.37, 1.24, 1., .74, .44])
				_debris(-e + 1.9, y + .22, -1.07, 1.77)
			"freight", "clinic":
				if h[0] == "freight":
					_tin(2.48, y, -2.53, 9, "92614c")
					_tin(.56, y, -4.68, 6, EARTH)
				_pillar(e - .11, .015, y + .48)
				_masonry(e - .14, y + .21, -.93, -1., [1.57, 1.25, .85, .83, .52])
				_bar(Vector3(e - .41, y + .96, -.89), .63, -.19)
	g.bake(root, "Reclaimed masonry")


func _platform():
	# A tiled stair tower just inside the former scrapyard. The upper
	# landing has lost the roof and the whole eastern flight of stairs.
	_pillar(.11, 0, 7.51)
	_pillar(2.43, -.07, 6.46)
	_masonry(.16, .07, -.09, 1., [1.36, 1.24, .93, .72, .58, .55, .49, .53, .66])
	_sill(1.64, 3.68, -.04, 3.89)
	_masonry(
		.21,
		3.79,
		-.09,
		1.,
		[2.33, 2.07, 1.66, 1.07, .83, .84, .77, .68, .67, .69, .67, .65, .84, .82, .8, .75, .48]
	)
	_sill(1.19, 6.42, -.08, 2.88)
	_masonry(.17, 6.55, -.09, 1., [1.59, 1.36, .86, .87, .6, .48])
	for i in 4:
		g.box(.54, 4.17 + i * .21, .14, .81, .177, .063, BAND if i != 1 else EARTH)
		g.box(1.67, 4.34 + i * .42, -.13, 1.54, .064, .06, STEEL)
	g.box(1.71, 5.26, -.15, .088, 2.23, .084, OXIDE, Basis(Vector3.BACK, -.12))
	g.beam(Vector3(.18, 1.23, -.1), Vector3(2.43, 3.57, -.11), .24, SHALE)
	for i in 8:
		g.box(.36 + i * .27, 1.4 + i * .27, -.31, .31, .14, .96, MORTAR)
	g.beam(Vector3(.1, 4.36, .18), Vector3(2.39, 4.34, .18), .067, STEEL)
	for j in 6:
		g.box(.27 + j * .39, 4.04, .19, .052, .72, .05, OXIDE)
	g.beam(Vector3(2.03, 4.34, .18), Vector3(2.88, 4.13, .64), .051, OXIDE)
	_crack(Vector3(.79, 6.19, .12), .97, -1.)
	_return_wall(.16, 3.79, -.3)
	_return_wall(.16, 1.49, -.3)
	_debris(1.22, .11, -.35, 2.3)


func _tin(x: float, y: float, z: float, count: int, paint: String):
	# Lap joint, batten and screws on a row of reused corrugated sheets.
	var w := count * .29
	for i in count:
		var px := x + i * .29 - w * .5
		g.box(px, y + .23, z, .287, .053, 2.16, paint)
		g.box(px - .104, y + .28, z, .036, .05, 2.17, EARTH)
		g.box(px, y + .27, z + .88, .077, .048, .068, LIME)
	g.box(x - .13, y + .284, z - .74, w + .14, .067, .091, STEEL)


func _sorting_room():
	# The postmaster has relaid the leaking roof and hung a short-wave aerial.
	_tin(1.7, 2.96, -2.85, 8, BAND)
	_tin(-.88, 2.96, -3.67, 4, EARTH)
	g.box(1.61, 4.19, -2.92, .082, 2.18, .081, STEEL)
	for j in 3:
		g.box(1.61, 5.18 - j * .19, -2.92, 1.12 + j * .17, .068, .064, SHALE)
	for side in [-1, 1]:
		g.beam(Vector3(1.61, 4.52, -2.92), Vector3(1.61 + side * 1.31, 3.19, -2.), .027, STEEL)
	g.box(-2.7, 3.23, -1.67, .47, .08, 2.01, SHALE, Basis(Vector3.UP, -.43))


func _clock_tower():
	# Only the end bay survived above the ticket windows. The clock is
	# stopped, with a hole through the third storey beside its mechanism.
	var z := -.22
	g.box(-1.88, 5.38, z - .61, 2.53, .22, 1.79, SHALE)
	g.box(-2.85, 6.85, z, .49, 2.92, .56, MORTAR)
	g.box(-.92, 6.68, z, .39, 2.57, .46, SHALE)
	g.box(-2.26, 6.86, z - 1.34, 1.36, 2.63, .28, EARTH)
	g.box(-2.89, 6.68, z - .63, .29, 2.49, 1.49, SHALE)
	g.box(-1.82, 6.29, z, 1.86, 1.57, .38, BAND)
	g.box(-1.69, 7.42, z, .063, 1.12, .105, STEEL, Basis(Vector3.BACK, -.17))
	_masonry(-3.10, 7.02, z, 1., [.66, .71, .5, .62, .48, .36])
	_sill(-1.98, 7.97, z, 2.68)
	_masonry(-3.04, 8.10, z, 1., [1.66, 1.39, 1.11, .67, .44])
	_bar(Vector3(-2.88, 8.83, z), .66, .22)
	_bar(Vector3(-2.21, 8.48, z), .77, -.26)
	g.beam(Vector3(-.76, 7.94, z), Vector3(.13, 7.52, z - .38), .134, EARTH)
	g.beam(Vector3(-.77, 7.96, z), Vector3(.38, 7.66, z - .32), .043, STEEL)
	# Enamel face, oxidised rim, broken minute hand and brass hour marks.
	for part in [[.824, .105, STEEL], [.748, .188, "c28a4f"], [.658, .244, "efd6a0"]]:
		g.tube(-1.93, 6.42, part[1], part[0], .15, part[2], Vector3.BACK, 24)
	var center := Vector3(-1.93, 6.42, .35)
	for j in 12:
		var u := Vector3(cos(j * PI / 6.), sin(j * PI / 6.), 0.)
		g.beam(center + u * .51, center + u * .61, .058, STEEL)
	g.beam(center, center + Vector3(-.18, .4, 0), .083, STEEL)
	g.beam(center, center + Vector3(.29, .11, 0), .078, STEEL)
	g.tube(center.x, center.y, .39, .09, .11, OXIDE, Vector3.BACK, 8)
	_crack(Vector3(-2.41, 6.77, .33), .38, 1.)
	for j in 5:
		g.box(-2.87, 5.99 + j * .33, .062, .29, .099, .06, "c87948" if j % 2 == 1 else SHALE)


func _balcony(x: float, y: float, z: float, w: float):
	# Keep the top rail bent where the concrete balcony gave way.
	g.box(x, y, z, w, .18, .81, SHALE)
	_sill(x, y + .02, z + .26, w + .09)
	var end := x + w * .5
	for j in int(w / .29):
		var px := x - w * .5 + j * .29
		var drop := maxf(0., px - end + 1.) * .67
		g.box(px, y + .55 - drop * .5, z + .50, .051, .94 - drop, .052, STEEL)
	g.beam(Vector3(x - w * .5, y + 1., z + .5), Vector3(end - 1., y + 1., z + .5), .075, OXIDE)
	g.beam(Vector3(end - 1., y + 1., z + .5), Vector3(end + .15, y + .26, z + .48), .068, OXIDE)


func _tenement():
	# A row of small apartments above the dismantler. One room is still
	# heated. Higher up the building has lost a whole outside wall.
	for level in 2:
		var y := 3.36 + 2.74 * level
		var n := 3 - level
		var w := n * 2.11
		_sill(-3.77 + w * .5, y, -.21, w + .51)
		g.box(-3.77 + w * .5, y, -1.16, w + .42, .18, 1.93, SHALE)
		for i in n + 1:
			var x: float = -3.77 + i * 2.11
			g.box(x, y + 1.39, -.32, .43, 2.73, .51, MORTAR)
			g.box(x - .154, y + 1.4, -.061, .086, 2.72, .058, LIME)
			_crack(Vector3(x - .113, y + 2.67, -.041), .92, 1.)
			if i == n:
				continue
			var warm := level == 0 and i == 1
			g.box(x + 1.06, y + .54, -.31, 1.81, .85, .39, BAND if level == 0 else "958076")
			g.box(x + 1.06, y + 2.52, -.31, 1.78, .41, .44, EARTH)
			g.box(
				x + 1.06,
				y + 1.73,
				-.39,
				.079,
				1.51,
				.069,
				STEEL,
				Basis(Vector3.BACK, .17 if i == 0 else 0.)
			)
			if warm or i == 0:
				g.box(x + 1.06, y + 1.78, -.68, 1.93, 1.71, .12, "31283a")
				for j in 2:
					g.box(
						x + .68 + j * .74,
						y + 1.66,
						-.53,
						.63,
						1.29,
						.067,
						"ffcd69" if warm else "36535b"
					)
				g.box(x + 1.06, y + 1.92, -.25, 1.73, .09, .11, STEEL)
			else:
				g.beam(
					Vector3(x + .19, y + 1.12, -.38), Vector3(x + 1.58, y + 2.43, -.38), .11, EARTH
				)
			_sill(x + 1.03, y + .96, -.32, 1.77)
		g.box(-3.79, y + 1.41, -1.29, .32, 2.76, 1.84, SHALE)
		_balcony(-1.04 - level * .73, y + .09, .16, 5.28 - level * 1.64)
		_debris(-2.81 + level, y + .23, -.27, 1.69)
	_sill(-1.67, 8.89, -.31, 4.74)
	_masonry(-3.97, 9.01, -.31, 1., [3.33, 3.19, 2.07, 1.51, 1.64, 1.01, .74, .57])
	for x in [-3.62, -3.43, -1.18, .36]:
		_bar(Vector3(x, 8.97, -.33), rng.randf_range(.72, 1.55), rng.randf_range(-.7, .6))
	_masonry(.66, 6.22, -.31, 1., [1.88, 1.94, 1.16, .93, .82, .76, .47])
	g.beam(Vector3(.44, 8.58, -.31), Vector3(2.28, 6.29, -1.06), .21, EARTH)
	g.beam(Vector3(.53, 8.87, -.34), Vector3(2.06, 7.69, -.82), .065, STEEL)
	for j in 6:
		g.box(
			-3.52 + j * .23, 6.61, .77, .224, .54 + j * .048, .026, "536e63" if j != 4 else "e0ac65"
		)
	# Last external run of drainpipe elbows back into the brickwork.
	g.tube(-4.07, 4.36, .17, .109, 8.72, OXIDE)
	for j in 7:
		g.tube(-4.07, .48 + 1.28 * j, .17, .139, .104, STEEL)


func _high_pump_house(e: float):
	# A half-open crane gallery above the tanks. The old chain ends
	# where the lifting hook used to hang.
	g.box(e - .31, 6.54, -.23, .43, 2.22, .42, MORTAR)
	_sill(e - 1.19, 5.68, -.29, 2.85)
	_masonry(e - .44, 5.78, -.26, -1., [1.91, 1.63, 1.39, .84, .51])
	g.box(e - 2.57, 5.26, -1.33, .29, 4.16, .31, EARTH)
	g.box(e - 2.57, 5.54, -.25, .34, 4.7, .31, BAND)
	g.beam(Vector3(e - 2.57, 4.13, -.19), Vector3(e - .31, 7.64, -.19), .126, EARTH)
	g.beam(Vector3(e - 2.57, 6.59, -.19), Vector3(e - .31, 4.33, -.19), .081, STEEL)
	_sill(e - 1.81, 7.69, -.25, 3.58)
	_masonry(e - .12, 7.83, -.23, -1., [2.78, 2.16, 1.67, 1.28, .85, .93, .64, .41])
	g.box(e - 3.49, 7.43, -.26, 3.9, .28, .26, OXIDE, Basis(Vector3.BACK, .09))
	g.box(e - 4.79, 7.3, -.28, .29, .52, .47, STEEL)
	g.tube(e - 4.79, 7.21, -.027, .191, .14, "ca8850", Vector3.BACK)
	for j in 10:
		g.box(e - 4.79, 7.02 - j * .14, -.19, .042 if j % 2 else .087, .152, .063, STEEL)
	for x in [e - .32, e - .57, e - 2.42]:
		_bar(Vector3(x, 8.17, -.29), 1.27, .34)


func _upper_post():
	# The sorting office has collapsed behind its facade. Retain the gap
	# at the centre so the street-facing sign and the junction stay clear.
	_sill(-2.83, 3.22, -.56, 3.16)
	g.box(-4.15, 4.45, -.56, .43, 2.42, .59, MORTAR)
	g.box(-2.11, 4.45, -.56, .39, 2.31, .44, EARTH)
	_sill(-2.99, 5.68, -.56, 2.94)
	_masonry(-4.31, 5.8, -.56, 1., [2.09, 1.75, 1.14, .69, .4])
	_masonry(-3.97, 3.33, -.54, 1., [1.69, 1.44, 1.21, .86])
	g.beam(Vector3(-3.77, 4.03, -.43), Vector3(-2.03, 5.61, -.61), .12, OXIDE)
	g.beam(Vector3(-2.07, 5.67, -.52), Vector3(-.31, 4.26, -1.97), .18, SHALE)
	_bar(Vector3(-1.98, 5.73, -.63), .64, .37)


func salt_pump(root: Node3D) -> MeshInstance3D:
	# A small wind pump repaired with mismatched metal blades. Its axis
	# is fixed to the roof, so the shadow follows the actual rotor.
	var support := Parts.new()
	var hub := Vector3(-2.79, 5.06, 14.23)
	for s in [-1., 1.]:
		support.beam(hub + Vector3(s * .54, -1.79, 0), hub, .107, EARTH)
		support.beam(
			hub + Vector3(s * .49, -1.75, 0), hub + Vector3(-s * .26, -.94, 0), .048, STEEL
		)
	support.box(hub.x, hub.y - .96, hub.z, .7, .093, .13, STEEL)
	support.tube(hub.x, hub.y, hub.z, .17, .54, STEEL, Vector3.BACK)
	support.bake(root, "Pump trestle")
	var blades := Parts.new()
	for i in 9:
		blades.xform = Transform3D(Basis(Vector3.BACK, i * TAU / 9.), Vector3.ZERO)
		blades.box(0., .46, 0., .045, .84, .051, STEEL)
		var col: String = [LIME, BAND, "d9b77a", SHALE, LIME, OXIDE, MORTAR, "b3a994", LIME][i]
		var a := Vector3(-.048, .31, .024)
		var b := Vector3(.078, .31, .024)
		var c := Vector3(.16, .9, .103)
		var d := Vector3(-.11, .94, .015)
		blades.quad(a, b, c, d, col)
		blades.beam(d, c, .044, OXIDE)
	blades.xform = Transform3D.IDENTITY
	blades.tube(0, 0, .064, .184, .22, OXIDE, Vector3.BACK)
	blades.tube(0, 0, .195, .092, .051, LIME, Vector3.BACK, 6)
	var rotor := blades.bake(root, "Salt wind pump")
	rotor.position = hub + Vector3.BACK * .31
	return rotor
