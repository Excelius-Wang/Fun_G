extends Node3D
## Oldshore Scheme S-1: Weathered Second-Civilization Salvage Armored Half-Track Utility Rover.
## Built by Mack at Greystone Garage from reclaimed industrial chassis + rear crawler half-track bogies.
## Local +X points towards the hood. Preserves exact Travel.BODY_SCALE & collision footprint.
const Parts = preload("res://world/parts.gd")
const INK = "23222e"
const IRON = "474957"
const STEEL = "8e9498"
const BODY = "446166"
const BODY_DARK = "32494f"
const RUST = "9a4e36"
const SAND = "c99b66"
const CANVAS = "8c7b5c"
const GLASS = "263c48"
const GLASS_HI = "5e8792"
const LAMP = "ffdd75"
const TAIL = "c84830"

var tyres: Array[MeshInstance3D] = []
var body: MeshInstance3D


func _ready():
	var g := Parts.new()
	# Heavy riveted ladder chassis & armored skid plate
	g.box(0.0, .48, 0.0, 4.78, .30, 1.88, INK)
	g.box(0.15, .76, 0.0, 4.64, .34, 2.04, BODY_DARK)
	g.box(0.15, .96, 0.0, 4.56, .12, 2.08, SAND)

	# Armored salvage utility cargo bed (rear) with bolted side rails, jerrycan, spare wheel & supply crate
	g.box(-1.58, 1.24, 0.0, 1.88, .44, 2.12, BODY)
	g.box(-1.58, 1.48, 0.0, 1.94, .08, 2.18, IRON)
	g.box(-1.56, 1.54, 0.0, 1.72, .08, 1.92, INK)
	# Salvaged wooden supply crate + leather tie straps
	g.box(-1.82, 1.74, -.36, 1.04, .44, .96, "7d583c")
	for i in 2:
		g.box(-2.14 + .64 * i, 1.75, -.36, .08, .48, 1.02, INK)
	# Red steel fuel jerrycan tucked beside crate
	g.box(-1.05, 1.76, -.52, .34, .46, .28, RUST)
	g.box(-1.05, 2.01, -.52, .22, .06, .16, IRON)
	# Angled spare tire mounted cleanly in rear bed
	g.tube(-1.66, 1.70, .48, .52, .26, INK, Vector3.UP, 16)
	g.tube(-1.66, 1.84, .48, .28, .04, IRON)
	g.tube(-1.66, 1.87, .48, .14, .025, STEEL)

	# Armored forward cab, raked armored windscreen & riveted engine hood
	g.box(.12, 1.24, 0.0, 1.74, .56, 2.06, BODY)
	g.box(.12, 1.49, 0.0, 1.80, .11, 2.10, RUST)
	g.box(.02, 1.86, 0.0, 1.50, .68, 1.88, GLASS)
	# Slanted armored windshield frame & center mullion
	g.box(.82, 1.84, 0.0, .09, .78, 1.86, GLASS_HI, Basis(Vector3.BACK, .28))
	g.box(.86, 1.87, 0.0, .10, .76, .07, INK, Basis(Vector3.BACK, .28))
	# Heavy roof plate & rusted bolt border
	g.box(.02, 2.24, 0.0, 1.80, .12, 2.12, IRON)
	g.box(.02, 2.33, 0.0, 1.54, .08, 1.86, BODY_DARK)

	# Sloped riveted engine bonnet with louvre vents & oxidized steel repair patch
	g.box(1.66, 1.24, 0.0, 1.56, .42, 1.94, BODY)
	g.box(1.66, 1.46, 0.0, 1.38, .055, 1.60, RUST)
	for i in 5:
		g.box(1.26 + i * .15, 1.495, 0.0, .06, .035, 1.12, INK)
	# Heavy armored radiator grille & front winch bullbar
	g.box(2.46, 1.10, 0.0, .16, .66, 2.02, INK)
	for i in 4:
		g.box(2.55, .96 + .11 * i, 0.0, .045, .045, 1.12, STEEL)
	for x in [-2.52, 2.58]:
		g.box(x, .66, 0.0, .20, .20, 2.36, IRON)
		g.box(x, .78, 0.0, .21, .06, 2.34, STEEL)
	# Front bullbar vertical uprights & horizontal crash rail
	g.box(2.68, 1.06, 0.0, .07, .07, 1.88, IRON)
	for s in [-1.0, 1.0]:
		g.box(2.66, .92, .68 * s, .08, .52, .08, IRON)

	# Vertical side exhaust stack with heat shield behind cab
	g.tube(-.76, 1.62, -.98, .085, 1.68, IRON)
	g.tube(-.76, 1.48, -.98, .115, .74, RUST)
	g.tube(-.76, 2.48, -.98, .095, .10, INK)

	# Side doors, armored skirts, lamps & half-track bogies on both flanks
	for s in [-1.0, 1.0]:
		# Hooded steel headlamps & rear brake lights
		g.box(2.52, 1.18, .78 * s, .12, .34, .38, IRON)
		g.box(2.59, 1.19, .78 * s, .05, .24, .27, LAMP)
		g.box(-2.52, 1.18, .86 * s, .08, .28, .24, TAIL)
		# Cab pillars & side windows
		g.box(-.66, 1.86, .96 * s, .14, .74, .08, IRON)
		g.box(.82, 1.86, .96 * s, .12, .74, .09, IRON, Basis(Vector3.BACK, .28))
		g.box(.12, 1.88, .96 * s, .065, .68, .06, INK)
		g.box(-.22, 2.02, .96 * s, .52, .16, .032, GLASS_HI)
		g.box(.42, 2.00, .96 * s, .46, .22, .032, GLASS_HI)
		# Armored door panel with welded rust patch & bolted side step
		g.box(.10, 1.06, 1.06 * s, 1.44, .54, .04, BODY_DARK)
		g.box(.04, 1.08, 1.09 * s, .96, .42, .028, RUST)
		g.box(.14, 1.06, 1.11 * s, .52, .22, .022, SAND)
		g.box(-.30, 1.32, 1.08 * s, .24, .065, .04, INK)
		g.box(.08, .62, 1.16 * s, 1.76, .12, .32, IRON)
		# Side mirror
		g.box(.66, 1.82, 1.15 * s, .20, .26, .14, IRON)
		g.box(.66, 1.84, 1.24 * s, .16, .18, .03, STEEL)
		# Bed side stakes & welded rust side plate
		g.box(-1.58, 1.22, 1.08 * s, 1.84, .08, .07, SAND)
		g.box(-1.92, 1.24, 1.10 * s, .52, .32, .04, RUST)
		for i in 3:
			g.box(-2.32 + .68 * i, 1.26, 1.11 * s, .07, .50, .08, IRON)

		# Front armored mudguard & heavy steerable wheel (x = +1.59)
		g.box(1.59, 1.20, 1.08 * s, 1.32, .14, .46, INK)
		g.box(1.59, 1.29, 1.08 * s, 1.36, .065, .49, RUST)
		for end in [-1.0, 1.0]:
			g.box(1.59 + .68 * end, .98, 1.08 * s, .15, .52, .45, INK, Basis(Vector3.BACK, -end * .38))
		tyres.append(_make_wheel(1.59, .594, 1.06 * s, .56, s))

		# Rear Second-Civilization Half-Track Crawler Assembly (x = -1.96 .. -1.16)!
		# Armored top track fender skirt
		g.box(-1.58, 1.16, 1.08 * s, 1.56, .16, .52, INK)
		g.box(-1.58, 1.26, 1.08 * s, 1.60, .065, .54, IRON)
		# Heavy steel track belt upper & lower spans wrapping twin drive sprockets
		g.box(-1.58, .92, 1.06 * s, .96, .09, .50, INK)
		g.box(-1.58, .12, 1.06 * s, .92, .09, .50, INK)
		for tread_i in 6:
			var tx: float = -1.98 + tread_i * .16
			g.box(tx, .97, 1.06 * s, .07, .04, .52, IRON)
			g.box(tx, .08, 1.06 * s, .07, .04, .52, IRON)
		# Side suspension rocker beam between twin sprockets
		g.box(-1.58, .52, 1.14 * s, .92, .16, .10, RUST)
		g.box(-1.58, .52, 1.21 * s, .72, .08, .05, STEEL)
		# Twin rear crawler drive sprockets (both rotate cleanly via roll()!)
		tyres.append(_make_wheel(-1.98, .52, 1.06 * s, .44, s))
		tyres.append(_make_wheel(-1.18, .52, 1.06 * s, .44, s))

	# Roof expedition rack, rolled canvas tarp, twin warm spotlights & radio whip
	for x in [-.64, .44]:
		g.box(x, 2.46, 0.0, .08, .11, 1.98, INK)
	g.box(-.18, 2.57, 0.0, .98, .24, 1.38, CANVAS)
	for z in [-.46, .46]:
		g.box(-.18, 2.57, z, 1.02, .27, .075, "634232")
	for z in [-.72, -.38, .38, .72]:
		g.tube(.72, 2.43, z, .145, .16, INK, Vector3.RIGHT)
		g.tube(.81, 2.43, z, .105, .024, LAMP, Vector3.RIGHT)
	g.beam(Vector3(-.72, 2.28, -.86), Vector3(-1.08, 3.26, -.86), .032, INK)
	body = g.bake(self, "Cab and bed")


func _make_wheel(x: float, y: float, z: float, radius: float, side: float) -> MeshInstance3D:
	var t := Parts.new()
	t.tube(0, 0, 0, radius, .50, INK, Vector3.BACK, 18)
	for j in 12:
		var a := j * TAU / 12.0
		t.box(
			(radius - .015) * cos(a),
			(radius - .015) * sin(a),
			0,
			.09,
			.14,
			.52,
			"363442",
			Basis(Vector3.BACK, a)
		)
	t.tube(0, 0, .27 * side, radius * .64, .06, IRON, Vector3.BACK)
	t.tube(0, 0, .31 * side, radius * .46, .04, STEEL, Vector3.BACK)
	t.tube(0, 0, .34 * side, radius * .30, .05, INK, Vector3.BACK, 8)
	t.tube(0, 0, .37 * side, radius * .17, .03, RUST, Vector3.BACK, 6)
	var wheel := t.bake(self, "Wheel")
	wheel.position = Vector3(x, y, z)
	return wheel


func roll(distance: float, time: float, speed: float):
	for t in tyres:
		t.rotate_z(-distance / .56)
	body.position.y = sin(time * 13.) * (.007 + absf(speed) * .002)
	body.rotation.z = sin(time * 6.1) * speed * .0014
