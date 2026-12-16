extends Node3D
const HAIRLINE = "633337"
## A patched salt-hauler. Local +X points towards the hood.
const Parts = preload("res://world/parts.gd")
const INK = "272436"
const METAL = "575164"
const PLATE = "bfa587"
const PAINT = "cd482b"
const LIGHT = "ffb348"
const GOLD = "ffdb77"
const CREAM = "ffe1a3"
const TEAL = "39717b"
var tyres: Array[MeshInstance3D] = []
var body: MeshInstance3D


func _ready():
	var g := Parts.new()
	g.box(0, .52, 0, 4.8, .32, 1.96, INK)
	g.box(0, .80, 0, 4.92, .38, 2.12, PAINT)
	g.box(-.1, 1.04, 0, 4.67, .17, 2.05, LIGHT)
	# Steel cargo bed, tailgate and an odd replacement panel.
	g.box(-1.68, 1.29, 0, 1.56, .36, 2.17, TEAL)
	g.box(-1.68, 1.49, 0, 1.61, .075, 2.22, PLATE)
	g.box(-1.64, 1.56, 0, 1.46, .09, 1.96, INK)
	g.box(-1.78, 1.72, -.35, 1.08, .41, 1.02, "697452")
	for i in 2:
		g.box(-2.12 + .69 * i, 1.72, -.35, .09, .47, 1.07, INK)
	g.tube(-1.67, 1.7, .49, .54, .28, INK, Vector3.UP, 18)
	g.tube(-1.67, 1.85, .49, .29, .04, METAL)
	g.tube(-1.67, 1.88, .49, .16, .025, INK)
	# Cab, windscreen and bonnet
	g.box(.02, 1.24, 0, 1.76, .54, 2.1, PAINT)
	g.box(.02, 1.49, 0, 1.83, .15, 2.13, CREAM)
	g.box(-.09, 1.88, 0, 1.53, .72, 1.90, "1f3848")
	g.box(.74, 1.86, 0, .08, .81, 1.88, "457583", Basis(Vector3.BACK, .32))
	g.box(.78, 1.89, 0, .09, .78, .06, INK, Basis(Vector3.BACK, .32))
	g.box(-.11, 2.27, 0, 1.85, .13, 2.18, CREAM)
	g.box(-.11, 2.37, 0, 1.56, .095, 1.89, "df9260")
	g.box(1.64, 1.27, 0, 1.57, .36, 1.98, "ec712d")
	g.box(1.67, 1.46, 0, 1.37, .045, 1.64, LIGHT)
	g.box(2.45, 1.12, 0, .16, .66, 2.10, INK)
	for i in 4:
		g.box(2.54, .99 + .103 * i, 0, .045, .04, 1.08, PLATE)
	for x in [-2.49, 2.54]:
		g.box(x, .67, 0, .18, .19, 2.42, METAL)
		g.box(x, .78, 0, .195, .065, 2.4, PLATE)
	for s in [-1, 1]:
		g.box(2.53, 1.19, .80 * s, .09, .36, .40, PLATE)
		g.box(2.59, 1.21, .80 * s, .06, .26, .29, GOLD)
		g.box(-2.49, 1.19, .87 * s, .08, .3, .24, "ff6334")
		g.box(-.77, 1.89, .979 * s, .14, .79, .08, LIGHT)
		g.box(.75, 1.89, .979 * s, .12, .79, .09, LIGHT, Basis(Vector3.BACK, .32))
		g.box(.02, 1.91, .98 * s, .065, .72, .06, INK)
		g.box(-.34, 2.06, .98 * s, .54, .14, .033, TEAL)
		g.box(.34, 2.03, .98 * s, .49, .23, .033, "87a99f")
		g.box(-.39, 1.34, 1.07 * s, .28, .07, .04, INK)
		g.box(-.02, 1.05, 1.087 * s, 1.46, .55, .038, "87382a")
		g.box(-.08, 1.07, 1.118 * s, 1.24, .48, .029, "b84824")
		g.box(.04, 1.03, 1.143 * s, .52, .35, .026, "e0a554")
		g.box(.115, 1.03, 1.165 * s, .17, .3, .02, INK, Basis(Vector3.BACK, .31))
		for i in range(5):
			g.box(-.59 + .24 * i, .846, 1.16 * s, .048, .051, .04, PLATE)
			g.box(1.28 + i * .13, 1.49, .45 * s, .062, .039, .52, HAIRLINE)
		g.box(-.697, 1.11, 1.145 * s, .074, .71, .035, METAL)
		g.box(-1.98, 1.28, 1.14 * s, .35, .29, .05, "824431", Basis(Vector3.BACK, .15))
		g.box(.44, 1.13, 1.174 * s, .062, .60, .05, METAL)
		g.box(.58, 1.83, 1.17 * s, .22, .28, .15, METAL)
		g.box(.58, 1.85, 1.26 * s, .18, .2, .03, PLATE)
		g.box(.0, .64, 1.18 * s, 1.81, .13, .34, METAL)
		g.box(-1.68, 1.25, 1.095 * s, 1.44, .075, .07, CREAM)
		for i in 3:
			g.box(-2.34 + .64 * i, 1.28, s * 1.13, .07, .51, .08, METAL)
		for x in [-1.59, 1.59]:
			g.box(x, 1.21, s * 1.10, 1.32, .15, .47, INK)
			g.box(x, 1.31, s * 1.10, 1.37, .065, .5, PAINT)
			for end in [-1, 1]:
				g.box(
					x + .69 * end, 1., s * 1.10, .16, .55, .46, INK, Basis(Vector3.BACK, -end * .4)
				)
			var t := Parts.new()
			t.tube(0, 0, 0, .57, .54, INK, Vector3.BACK, 20)
			for j in 14:
				var a := j * TAU / 14
				t.box(
					.557 * cos(a),
					.557 * sin(a),
					0,
					.095,
					.155,
					.55,
					"393444",
					Basis(Vector3.BACK, a)
				)
			t.tube(0, 0, .29 * s, .37, .06, METAL, Vector3.BACK)
			t.tube(0, 0, .33 * s, .277, .04, PLATE, Vector3.BACK)
			t.tube(0, 0, .36 * s, .185, .06, INK, Vector3.BACK, 8)
			t.tube(0, 0, .4 * s, .10, .035, PAINT, Vector3.BACK, 6)
			var wheel := t.bake(self, "Wheel")
			wheel.position = Vector3(x, .594, s * 1.075)
			tyres.append(wheel)
	# Roof rack, blanket, spots and radio whip
	for x in [-.72, .35]:
		g.box(x, 2.51, 0, .082, .12, 2.03, INK)
	g.box(-.29, 2.61, 0, 1., .26, 1.40, TEAL)
	for z in [-.47, .47]:
		g.box(-.29, 2.61, z, 1.03, .29, .082, "bd885b")
	for z in [-.77, -.43, .43, .77]:
		g.tube(.67, 2.47, z, .155, .18, INK, Vector3.RIGHT)
		g.tube(.77, 2.47, z, .113, .024, GOLD, Vector3.RIGHT)
	g.beam(Vector3(-.80, 2.31, -.88), Vector3(-1.15, 3.29, -.88), .033, INK)
	body = g.bake(self, "Cab and bed")


func roll(distance: float, time: float, speed: float):
	for t in tyres:
		t.rotate_z(-distance / .596)
	body.position.y = sin(time * 13.) * (.008 + absf(speed) * .0021)
	body.rotation.z = sin(time * 6.1) * speed * .0015
