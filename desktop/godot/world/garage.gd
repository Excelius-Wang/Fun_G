extends RefCounted
const PLATE_COLOR = "cca982"
const Parts = preload("res://world/parts.gd")
const Shop = preload("res://world/shop_details.gd")
const Finish = Parts.Finish
const DARK = "292638"
const STEEL = "45505b"
const WOOD_LEG = "6b3f32"
const BAR = "4a3941"
const RUST = "a94a32"
const CREAM = "f1bf7c"
const TIN = "578483"
const PALE = "a1c5ac"
const LAMP = "ffdd75"
const DEEP = "224855"
const SIGN_MOUNT := Transform3D(Basis(Vector3.BACK, -.024), Vector3(-.31, 4.62, 1.13))
# The old stair-tower pier ends at x=-3.324 in shed coordinates. Four
# straight timber posts divide the clear span between this pier and the door.
const OFFICE_WEST := -3.235
const OFFICE_EAST := -1.285
const OFFICE_PITCH := (OFFICE_EAST - OFFICE_WEST) / 3.0
var rng := RandomNumberGenerator.new()


func build(root: Node3D):
	rng.seed = 43
	var g := Parts.new()
	# The work bay faces the road. The sill and siding are built from salvaged boards.
	var shed := Transform3D(Basis(Vector3.UP, -.21), Vector3(-6.4, 0, -2.05))
	g.xform = shed
	g.exposed = true
	# Keep the outer corners (-4.175 .. 4.175, -4.87 .. .03). Only the
	# rear store is solid. The two returns and party wall go to the street.
	g.box(0, 1.95, -3.691, 8.35, 3.9, 2.358, DARK)
	for x: float in [-4.0625, 4.0625, .225]:
		g.box(x, 1.95, -1.241, .25 if x == .225 else .225, 3.9, 2.542, DEEP)
	g.chamfer_box(0, .11, .33, 9.25, .22, 2.03, "a2775c", .03)
	g.chamfer_box(0, .24, .49, 8.9, .055, .13, CREAM, .012)
	_office(g)
	g.exposed = false
	_workbay(g)
	g.exposed = true
	_awning(g)
	for x in [-4.16, 4.16]:
		g.chamfer_box(x, 2.05, .14, .20, 3.74, .24, DARK, .025)
	g.chamfer_box(0, 4., -2, 9.04, .27, 6.22, "643333", .03)
	Shop.roof(g, Vector3(0, 4.18, -2), 9.04, 6.22, [
		"90452f", "c16549", "9f4c32", "ae684a", "447476", "47787b", "53847c", "38696c",
		"b75e3e", "ab4f39", "c07354", "a44e33", "c05e42", "ac513a", "bc6844", "975034"
	])
	# Patches over the right side wall & structural braces.
	for i in 18:
		var z: float = -.15 - i * .265
		g.box(4.21, 1.82, z, .1, 3.65, .25, [DEEP, TIN, BAR, DEEP][i % 4])
	for y in [.33, 1.35, 3.51]:
		g.box(4.3, y, -2.4, .12, .14, 4.84, BAR)
	for i in 7:
		g.box(4.31, .92, -1.1 - i * .32, .1, 1.82, .31, "80402d")
	g.beam(Vector3(4.37, .56, -4.22), Vector3(4.37, 3.40, -.23), .12, CREAM)
	g.beam(Vector3(-4.4, 4.22, -4.59), Vector3(-3.42, 4.17, .96), .07, BAR)
	g.chamfer_box(0, 4., 1.11, 9.04, .17, .10, "e88449", .02)
	for x in [-3.57, -2.19]:
		g.tube(x, 4.73, -1.69, .23, 1.11, BAR)
		g.tube(x, 5.31, -1.69, .315, .19, CREAM)
		g.tube(x, 5.43, -1.69, .23, .06, DARK)
	g.box(3.27, 4.54, -2.28, 1.25, .62, 1.41, TIN)
	for i in 5:
		g.box(3.27, 4.34 + i * .105, -1.548, .96, .06, .1, DEEP)
	# A sheared sheet bolted to old channel. Lettering uses the same local mount.
	for x: float in [-2.52, 1.73]:
		g.box(x, 4.51, .97, .10, 1.38, .25, BAR)
	g.xform = shed * SIGN_MOUNT
	g.box(0, 0, 0, 5.23, 1.28, .084, Parts.coat("30545a", Finish.IRON))
	g.box(-2.376, -.294, .052, .45, .59, .035, "865044", Basis(Vector3.BACK, .051))
	g.box(2.337, .437, .051, .538, .36, .033, "694137", Basis(Vector3.BACK, -.062))
	g.box(-2.173, -.252, .077, .029, .552, .015, "aa8571", Basis(Vector3.BACK, .051))
	g.box(1.76, -.619, .045, 1.51, .071, .028, "7c4936")
	for x: float in [-2.47, 2.46]:
		for y: float in [-.505, .512]:
			g.tube(x, y, .071, .059, .072, "aba08a", Vector3.BACK, 8)
	g.xform = shed
	# Awning posts and the three old gooseneck fixtures above the bay.
	for x in [-4.05, -.23]:
		g.box(x, 1.575, 1.38, .083, 3.10, .079, BAR)
		g.beam(Vector3(x, 2.69, 1.38), Vector3(x, 3.16, .31), .065, CREAM)
	for x in [.45, 1.71, 3.1]:
		g.tube(x, 3.35, .63, .18, .11, DARK)
		g.tube(x, 3.26, .63, .12, .1, LAMP)
		g.beam(Vector3(x, 3.49, .1), Vector3(x, 3.48, .61), .043, DARK)
	g.bake(root, "Workshop")
	g = Parts.new()
	# Water tower relocated west-northwest behind the garage ruins (Scheme S-1) to open the golden coastal view corridor!
	g.xform.origin = Vector3(-13.8, 0, -0.8)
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


func _office(g: Parts) -> void:
	var timber := Parts.coat("a8623d", Finish.TIMBER)
	var siding := Parts.coat("547b73", Finish.IRON)
	# Recess the sash 35 cm. The amber plane is further in, behind the shelves.
	g.box(-1.925, 1.94, -1.57, 4.05, 3.88, 1.73, BAR)
	g.box(-1.925, 3.19, -.305, 4.05, 1.40, .67, siding)
	g.box(-2.59, .51, -.30, 2.72, .58, .66, siding)
	g.box(-2.59, .46, .069, 2.72, .32, .13, timber)
	var center := (OFFICE_WEST + OFFICE_EAST) * .5
	var span := OFFICE_EAST - OFFICE_WEST
	g.box(-3.59, 1.64, -.33, .72, 1.74, .71, siding)
	g.exposed = false
	g.box(center, .947, -.435, span, .051, .18, BAR)
	for i in 4:
		var post := OFFICE_WEST + i * OFFICE_PITCH
		g.box(post, 1.618, -.26, .078, 1.76, .61, BAR)
		g.chamfer_box(post, 1.618, .04, .09, 1.76, .10, timber, .014)
		if i == 3:
			break
		var mid := post + OFFICE_PITCH * .5
		var glow := Parts.coat(["ffbd67", "ffcf80", "ffb75c"][i], Finish.AMBER)
		g.box(mid, 1.61, -.495, OFFICE_PITCH - .07, 1.78, .09, glow)
		g.box(mid, 1.63, -.315, .036, 1.69, .056, DARK)
		g.box(mid, 1.269, -.30, OFFICE_PITCH - .07, .053, .07, DARK)
		g.box(mid, 1.287, -.26, OFFICE_PITCH - .092, .02, .019, CREAM)
		# Curtain folds and tins sit behind the crossbars, clear of the pier.
		g.box(post + .094, 1.755, -.415, .097, .73, .054, "a45635")
		g.box(post + .133, 1.784, -.387, .026, .69, .018, "da8751")
		for j in 2:
			var x := mid + (-.127 if j == 0 else .139)
			var h: float = [.214, .151, .19, .246, .175, .205][2 * i + j]
			g.box(x, .972 + h * .5, -.409, .148, h, .068, [DEEP, RUST, BAR][(i + j) % 3])
			g.box(x, .993 + h * .5, -.372, .114, .035, .019, CREAM)
	g.exposed = true
	g.chamfer_box(center, .808, -.014, span + .18, .105, .64, timber, .022)
	g.box(center, .84, .32, span + .16, .038, .048, "db9d63")
	g.box(center, 2.47, -.14, span + .15, .16, .55, timber)
	Shop.door(g, -.58, .045, 1.36, 2.52, .35, "42706b")


func _awning(g: Parts) -> void:
	var slope := Basis(Vector3.RIGHT, .22)
	# Gores 4/5 came from the same army tarp. A short ninth gore was spliced in later.
	var dyes := ["8b493a", "c8b08a", "8b493a", "5a6961", "5a6961", "c8b08a",
		"8b493a", "c8b08a", "7c6248", "c8b08a", "8b493a", "c8b08a"]
	var lengths := [.202, .245, .189, .265, .246, .172, .222, .205, .146, .255, .224, .182]
	for i in dyes.size():
		var x := -3.9 + i * .32
		var stripe := Parts.coat(dyes[i], Finish.CANVAS)
		var seam := Color(dyes[i]).darkened(.24)
		g.box(x, 3.303, .72, .322, .056, 1.55, stripe, slope)
		g.box(x - .15, 3.333, .723, .021, .023, 1.55, seam, slope)
		var drop: float = lengths[i]
		var torn := i in [2, 5, 8, 11]
		var w := .215 if torn else .315
		g.box(x - (.05 if torn else 0.), 3.15 - drop * .5, 1.474, w, drop, .069, stripe)
		if torn:
			g.box(x + .109, 3.19 - drop * .5, 1.474, .098, drop - .08, .063, stripe)
		else:
			g.box(x, 3.166 - drop, 1.514, w, .024, .012, seam)
	g.box(-2.78, 3.295, .944, .617, .023, .043, "a08c64", slope)
	g.box(-1.345, 3.37, .554, .303, .026, .342, Parts.coat("988366", Finish.CANVAS), slope)
	g.tube(-2.14, 3.12, 1.41, .052, 3.97, BAR, Vector3.RIGHT, 8)


func _workbay(g: Parts) -> void:
	# At 38 degrees the shutter clips the top of the rear wall. Suspend the
	# tool rail above the bench's near edge and bring service lamps forward.
	g.box(2.15, .108, -1.59, 3.60, .216, 1.84, Parts.coat("70686a", Finish.STONE))
	g.box(2.15, 1.90, -2.482, 3.60, 3.38, .064, Parts.coat("766058", Finish.STONE))
	g.box(2.15, 3.71, -.055, 3.61, .35, .34, DARK)
	g.chamfer_box(2.15, 3.67, .14, 3.73, .32, .34, TIN, .04)
	for i in 5:
		g.box(2.15, 3.048 + .108 * i, .178, 3.61, .10, .094, "6d8982")
		g.box(2.15, 3.016 + .108 * i, .244, 3.61, .036, .05, DEEP)
	g.box(2.15, 2.992, .224, 3.64, .048, .113, "b4ac86")
	for x: float in [.275, 4.025]:
		g.chamfer_box(x, 1.85, .125, .192, 3.32, .221, "476365", .023)
		g.box(x, 1.79, .237, .069, 3.10, .037, DARK)
		g.box(x - .057, 1.79, .244, .027, 3.10, .042, PALE)
		for j in 5:
			g.box(x, .41 + .58 * j, .266, .052, .055, .026, CREAM)
	# Timber bench, lower shelf and a vice at the east end.
	var wood := Parts.coat("c8844e", Finish.TIMBER)
	g.chamfer_box(1.56, 1.01, -1.813, 2.27, .144, 1.10, wood, .025)
	for x: float in [.55, 2.54]:
		g.box(x, .60, -1.57, .151, .79, .154, WOOD_LEG)
	g.box(1.55, .39, -1.85, 2.1, .086, .63, wood)
	for i in 2:
		var x := 1.365 + .589 * i
		g.box(x, .646, -1.673, .525, .405, .43, "50686a")
		g.box(x, .648, -1.448, .426, .307, .052, BAR)
		g.box(x, .713, -1.407, .22, .038, .061, CREAM)
		g.box(x, .486, -1.418, .342, .036, .046, TIN)
	g.box(2.54, 1.145, -1.47, .27, .14, .27, TIN)
	g.box(2.54, 1.245, -1.458, .39, .087, .18, PALE)
	g.box(2.54, 1.145, -1.303, .07, .31, .053, CREAM)
	# Perforated amber backboard and forged open jaws against the light.
	for x: float in [.56, 2.34]:
		g.box(x, 1.989, -1.842, .074, .068, 1.183, STEEL)
		g.box(x, 1.535, -1.438, .083, .914, .124, STEEL)
	g.box(1.48, 1.516, -1.377, 1.99, .85, .08, DARK)
	g.box(1.48, 1.535, -1.322, 1.91, .75, .049, Parts.coat("ce8e50", Finish.AMBER))
	for row in 4:
		for col in 12:
			g.box(.635 + .154 * col, 1.28 + row * .165, -1.292, .033, .035, .018, WOOD_LEG)
	# Peg centres follow the punched holes. Leave the fourth hook empty.
	for tool: Vector3 in [
		Vector3(.635, 1.78, .36), Vector3(.943, 1.615, .232), Vector3(1.251, 1.78, .403),
		Vector3(1.559, 1.615, 0.), Vector3(1.867, 1.78, .26), Vector3(2.175, 1.78, .325),
	]:
		var x := tool.x
		var y := tool.y
		var h := tool.z
		g.tube(x, y, -1.248, .025, .114, BAR, Vector3.BACK, 6)
		g.box(x, y + .02, -1.19, .041, .072, .032, STEEL)
		if h == 0.:
			continue
		g.tube(x, y, -1.245, .042 + h * .075, .074, DARK, Vector3.BACK, 8)
		g.box(x, y - h * .5, -1.237, .071, h, .061, STEEL)
		g.box(x - .024, y - h * .5, -1.198, .021, h, .023, PALE)
		for s: float in [-1., 1.]:
			g.beam(Vector3(x, y - h, -1.237), Vector3(x + .068 * s, y - .08 - h, -1.237), .048, STEEL)
	# A low rolling tool chest faces the street beside the clear central aisle.
	g.chamfer_box(.93, .598, -.73, .86, .74, .56, Parts.coat("86372c", Finish.ENAMEL), .036)
	g.box(.93, .985, -.73, .9, .067, .58, "552c2a")
	for i in 4:
		var y := .38 + i * .159
		g.box(.93, y, -.44, .75, .129, .05, Parts.coat("a14937", Finish.ENAMEL))
		g.box(.93, y + .035, -.405, .58, .038, .04, "b19b7b")
		g.box([.75, 1.19, .613, 1.05][i], y - .049, -.411, [.28, .135, .083, .202][i], .019, .013, "918b82")
	# Salvaged engine, oil tins and two horizontal spares on a steel rack.
	for x: float in [2.82, 3.81]:
		g.box(x, 1.15, -1.43, .068, 1.9, .075, TIN)
	for y: float in [.29, .95, 1.52]:
		g.box(3.32, y, -1.9, 1.09, .08, 1., STEEL)
		g.box(3.32, y + .02, -1.39, 1.09, .034, .058, PALE)
	g.box(3.32, .542, -1.75, .86, .41, .55, wood)
	g.box(3.32, .785, -1.754, .579, .121, .339, STEEL)
	for i in 4:
		g.box(3.112 + i * .133, .826, -1.694, .066, .133, .244, PALE)
	g.beam(Vector3(3.07, .391, -1.407), Vector3(3.581, .72, -1.407), .05, CREAM)
	for x: float in [3.04, 3.55]:
		g.box(x, .58, -1.458, .089, .52, .071, BAR)
	for i in 3:
		var x := 3.01 + i * .30
		g.box(x, 1.16, -1.61, .205, .33, .21, [RUST, CREAM, TIN][i])
		g.box(x, 1.34, -1.61, .106, .06, .1, DARK)
		g.box(x, 1.127, -1.498, .159, .074, .023, "ead8af")
		g.box(x, 1.236, -1.498, .168, .034, .025, "684337")
	for y: float in [.355, .655]:
		g.tube(3.36, y, -.70, .435, .279, "222133", Vector3.UP, 16)
		g.tube(3.36, y, -.70, .449, .081, "463947", Vector3.UP, 16)
	g.tube(3.36, .80, -.70, .248, .041, "59505b")
	g.tube(3.36, .83, -.70, .165, .027, "171727")
	for i in 12:
		var a := TAU * i / 12.
		for y: float in [.355, .655]:
			g.box(3.36 + .441 * sin(a), y, -.70 + .441 * cos(a), .092, .133, .029,
				"34313d", Basis(Vector3.UP, a))
	for x: float in [1.21, 2.95]:
		for side: float in [-.39, .39]:
			g.box(x + side, 3.083, -.84, .032, 1.63, .032, DARK)
		g.chamfer_box(x, 2.36, -.84, 1.12, .14, .31, "6b5949", .024)
		g.tube(x, 2.277, -.717, .052, 1.03, Parts.coat("fff6b2", Finish.AMBER), Vector3.RIGHT, 8)
