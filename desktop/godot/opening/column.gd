extends Node3D
## One of the white armoured cars. Everything else on this shore is patched and rusty. These are not even dusty: cut like porcelain, no mark on them anywhere.
## +Z is the nose. 7.8 long, 3 wide, six wheels half under skirts. kind: 0 a gun, 1 the one that carries whoever decides, with a dish, 2 a gun and chests on the deck, 3 a gun and a searchlight
const Kit = preload("res://world/scenic/mesh.gd")
const WHITE := "f6f8f9"
const PEARL := "dbe2e9"
const GREY := "97a4b5"
const SEAM := "2b3342"
const HOLE := "141822"
const ICE := "58bdf0"
const Shade = preload("res://world/scenic/shade.gdshader")
const CLEAN := -1.0                    # no dust, no chips, whatever the weather
## Slices from the nose to the tail: z, then half width and height of the skirt's edge, the belt, the shoulder, the edge of the roof
const SLICES := [
	[3.95, 0.62, 0.68, 0.82, 0.86, 0.74, 0.99, 0.58, 1.05], [3.25, 1.12, 0.60, 1.32, 0.93, 1.18, 1.20, 0.92, 1.34], [2.15, 1.30, 0.55, 1.50, 1.00, 1.36, 1.37, 1.08, 1.66],
	[1.45, 1.30, 0.55, 1.50, 1.02, 1.36, 1.43, 1.08, 1.80], [0.45, 1.30, 0.55, 1.50, 1.02, 1.36, 1.43, 1.08, 1.80], [-1.10, 1.30, 0.55, 1.50, 1.02, 1.36, 1.43, 1.08, 1.80],
	[-2.10, 1.30, 0.55, 1.50, 1.02, 1.36, 1.42, 1.06, 1.77], [-3.05, 1.30, 0.55, 1.50, 1.02, 1.33, 1.40, 1.02, 1.72], [-3.85, 1.10, 0.70, 1.26, 1.02, 1.10, 1.27, 0.82, 1.42],
]
const AXLES := [2.45, 0.02, -2.38]
const EYE := Vector3(0.50, 0.36, 1.12)

var wheels: Array[MeshInstance3D] = []
var turret: Node3D
var now := "ahead"
var mark := Vector2.ZERO                # whom the last one has a look at
var body := Node3D.new()
var hop := 0.0:                        # over a bump
	set(v):
		hop = v
		body.position.y = v
var _rest := 0.0                       # no two hold the gun quite the same way


func _init(mat: Material, kind := 0) -> void:
	_rest = [-0.10, 0.0, 0.22, 0.06][kind % 4]
	add_child(body)
	var k := Kit.new(3 + kind)
	_hull(k)
	_deck(k, kind)
	k.bake(body, "White car", mat)
	for z: float in AXLES:
		for s: float in [-1.0, 1.0]:
			var w := Kit.new(5)
			var out := Kit.turn(0, 0, -s * PI / 2)
			w.lathe(Vector3.ZERO, [Vector2(0, -0.2), Vector2(0.50, -0.2), Vector2(0.58, -0.13), Vector2(0.58, 0.13), Vector2(0.50, 0.2), Vector2(0.35, 0.2), Vector2(0.31, 0.13), Vector2(0.13, 0.17), Vector2(0, 0.17)], "2c303b", Kit.CLAY, CLEAN, out, 20,
				["2c303b", "2c303b", "3a4050", "2c303b", "262a34", SEAM, GREY, PEARL])
			for n in 12:                       # the tread, and six nuts
				var a := TAU * n / 12.0
				w.box(out * Vector3(sin(a) * 0.575, 0.0, cos(a) * 0.575), Vector3(0.09, 0.27, 0.05), "20242d", Kit.CLAY, CLEAN, out * Basis(Vector3.UP, a))
				if n % 2 == 0:
					w.box(out * Vector3(sin(a) * 0.22, 0.155, cos(a) * 0.22), Vector3.ONE * 0.045, SEAM, Kit.CLAY, CLEAN)
			var m := w.bake(self, "Wheel", mat)
			m.position = Vector3(s * 1.45, 0.58, z)
			wheels.append(m)
	var under := MeshInstance3D.new()       # so much weight so low keeps every light off the salt below
	var flat := PlaneMesh.new()
	flat.size = Vector2(6.8, 10.8)
	under.mesh = flat
	var dark := ShaderMaterial.new()
	dark.shader = Shade
	dark.set_shader_parameter("opacity", 3.0)
	dark.render_priority = 1                # after the dust, or it would not be seen
	under.material_override = dark
	under.position = Vector3(0, 0.02, 0)
	add_child(under)
	for q: Array in [[0.0, 0.0, 4.6, 9.6], [1.5, AXLES[0], 1.5, 2.2], [1.5, AXLES[1], 1.5, 2.2], [1.5, AXLES[2], 1.5, 2.2], [-1.5, AXLES[0], 1.5, 2.2], [-1.5, AXLES[1], 1.5, 2.2], [-1.5, AXLES[2], 1.5, 2.2]]:
		var m := MeshInstance3D.new()       # and where a wheel stands it is darkest, or she would float
		var p := PlaneMesh.new()
		p.size = Vector2(q[2], q[3])
		m.mesh = p
		m.material_override = dark
		m.position = Vector3(q[0], 0.022, q[1])
		add_child(m)
	k = Kit.new(14 + kind)
	_turret(k, kind)
	turret = k.bake(body, "Turret", mat)
	turret.position = Vector3(0, 1.80, -0.28)
	turret.rotation.y = _rest


## A plate of armour as thick as a hand, with a deep joint all round it, light along its upper edge and shade along the lower.
static func _tile(k: Kit, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, tint: String, glaze := false) -> void:
	var n := (b - a).cross(d - a).normalized()
	n *= signf(n.dot(out))
	var mid := (a + b + c + d) / 4.0
	var q: Array[Vector3] = []
	for p: Vector3 in [a, b, c, d]:
		var along := (b - a).normalized() * signf((mid - p).dot(b - a))
		var up := (d - a).normalized() * signf((mid - p).dot(d - a))
		q.append(p + along * 0.030 + up * 0.026 + n * 0.045)
	k.plate(q[0], q[1], q[2], q[3], out, tint, Kit.CLAY, CLEAN)
	var high := (d - a).normalized() * 0.036
	var lift := n * 0.004
	k.plate(q[3] - high + lift, q[2] - high + lift, q[2] + lift, q[3] + lift, out, "ffffff", Kit.CLAY, CLEAN)
	k.plate(q[0] + lift, q[1] + lift, q[1] + high * 1.3 + lift, q[0] + high * 1.3 + lift, out, Color(tint).darkened(0.24).to_html(false), Kit.CLAY, CLEAN)
	if not glaze:
		return
	var wide := q[2] - q[3]                    # polished: what is light in the sky lies on it slanting, in two bands
	var tall := q[3] - q[0]
	for e: Array in [[k.r(0.12, 0.3), 0.13], [k.r(0.42, 0.6), 0.05]]:
		var from: Vector3 = q[0] + wide * e[0] + lift
		k.plate(from + tall * 0.12, from + wide * e[1] + tall * 0.12, from + wide * (e[1] + 0.10) + tall * 0.80, from + wide * 0.10 + tall * 0.80, out, Color(tint).lightened(0.45).to_html(false), Kit.CLAY, CLEAN)


## Points of a slice on one side, from the edge of the skirt up to the middle of the roof.
static func _ring(i: int, s: float) -> Array:
	var c: Array = SLICES[i]
	return [Vector3(s * c[1], c[2], c[0]), Vector3(s * c[3], c[4], c[0]), Vector3(s * c[5], c[6], c[0]), Vector3(s * c[7], c[8], c[0]), Vector3(0, c[8] + 0.02, c[0])]


func _hull(k: Kit) -> void:
	k.box(Vector3(0, 0.72, 0), Vector3(2.0, 0.42, 6.9), "232833", Kit.CLAY, CLEAN)
	for s: float in [-1.0, 1.0]:
		var side := Vector3(s, 0, 0)
		for i in SLICES.size() - 1:
			var a := _ring(i, s)
			var b := _ring(i + 1, s)
			for j in 4:
				var out: Vector3 = [Vector3(s, -0.3, 0), Vector3(s, 0.5, 0), Vector3(s, 1.2, 0), Vector3.UP][j]
				if j == 3:
					k.plate(a[j], b[j], b[j + 1], a[j + 1], out, [WHITE, "eceff3", "f1f4f6"][(i * 2 + int(s > 0.0)) % 3], Kit.CLAY, CLEAN)
					continue
				k.plate(a[j], b[j], b[j + 1], a[j + 1], out, ["3c465a", "4d5a72", "6b7a93"][j], Kit.CLAY, CLEAN)
				if j == 2 and i == 4 or j == 1 and i == 5:                         # joints of one row do not meet those of the next, or it would be a grid
					continue
				var e := _ring(i + 2, s) if j == 2 and i == 3 or j == 1 and i == 4 else b
				_tile(k, a[j], e[j], e[j + 1], a[j + 1], out, [["7d8da6", "8797af"][i % 2], ["b4c2d5", "bfccdc", "adbbd0"][(i * 5 + 1) % 3], ["e3e9f0", "edf1f5", "dbe3ec"][(i * 2) % 3]][j], j > 0)
			# A flush bolt in every corner of the plates along the belt
			for e: Array in [[a, -0.10], [b, 0.10]]:
				for u: float in [0.22, 0.80]:
					var p: Vector3 = (e[0][1] as Vector3).lerp(e[0][2], u)
					if i > 0 and i < SLICES.size() - 2:
						k.box(p + Vector3(s * 0.008, 0, e[1]), Vector3(0.03, 0.04, 0.04), "6f7c90", Kit.CLAY, CLEAN)
		for i in [0, SLICES.size() - 1]:      # closes the ends
			var a := _ring(i, s)
			var out := Vector3(0, 0, 1.0 if i == 0 else -1.0)
			for j in 3:
				k.plate(Vector3(0, a[j].y, a[j].z), a[j], a[j + 1], Vector3(0, a[j + 1].y, a[j + 1].z), out, [GREY, PEARL, WHITE][j], Kit.CLAY, CLEAN)
		# Skirts: five leaves that hang a finger off the hull, the light runs along under them, and dark mouths over the wheels
		for leaf: Array in [[3.05, 2.98], [1.62, 0.90], [-0.80, -1.55]]:
			var mid: float = (leaf[0] + leaf[1]) * 0.5
			k.box(Vector3(s * 1.47, 0.80, mid), Vector3(0.05, 0.36, maxf(0.12, leaf[0] - leaf[1])), PEARL, Kit.CLAY, CLEAN, Kit.turn(0, 0, -s * 0.40))
		for z: float in AXLES:                 # a guard over each wheel, folded out of five leaves
			for n in 5:
				var a := (n - 2) * 0.50
				k.box(Vector3(s * 1.52, 0.58 + cos(a) * 0.70, z + sin(a) * 0.70), Vector3(0.36, 0.045, 0.37), [PEARL, WHITE, WHITE, WHITE, PEARL][n], Kit.CLAY, CLEAN, Basis(Vector3.RIGHT, a))
				k.box(Vector3(s * 1.695, 0.58 + cos(a) * 0.67, z + sin(a) * 0.67), Vector3(0.02, 0.09, 0.34), GREY, Kit.CLAY, CLEAN, Basis(Vector3.RIGHT, a))
		for q: Array in [[1.72, 0.76], [-0.70, -1.66], [-3.12, -3.70]]:      # its line of light, broken by the wheels
			k.beam(Vector3(s * 1.505, 1.03, q[0]), Vector3(s * 1.505, 1.03, q[1]), 0.03, 0.045, ICE, Kit.GLOW, 0.0)
		k.beam(Vector3(s * 0.90, 0.90, 3.92), Vector3(s * 1.34, 0.96, 3.30), 0.05, 0.06, ICE, Kit.GLOW, 0.0)      # and the lamps run round the cheek
		k.beam(Vector3(s * 0.90, 0.955, 3.93), Vector3(s * 1.35, 1.015, 3.29), 0.09, 0.03, SEAM, Kit.CLAY, CLEAN)
		# Lamps: two level slits under a sharp brow, one over the other
		for y: float in [0.79, 0.93]:
			k.box(Vector3(s * 0.46, y, 3.96), Vector3(0.44, 0.055, 0.08), ICE, Kit.GLOW, 0.0)
			k.box(Vector3(s * 0.46, y + 0.05, 3.97), Vector3(0.52, 0.03, 0.14), SEAM, Kit.CLAY, CLEAN)
		k.box(Vector3(s * 0.40, 0.60, 3.80), Vector3(0.10, 0.12, 0.22), GREY, Kit.CLAY, CLEAN)      # to be towed by. Nobody ever has
		k.box(Vector3(s * 1.02, 1.10, -3.86), Vector3(0.22, 0.09, 0.05), "ff5a48", Kit.GLOW, 0.0)
		# A rail to climb up by
		k.rod(Vector3(s * 1.30, 1.56, 1.20), Vector3(s * 1.30, 1.56, -0.86), 0.016, GREY, Kit.CLAY, CLEAN, 5)
		for z: float in [1.18, 0.16, -0.84]:
			k.rod(Vector3(s * 1.34, 1.44, z), Vector3(s * 1.30, 1.56, z), 0.014, GREY, Kit.CLAY, CLEAN, 4)
		# What a crew needs from outside: air for the engine, a door with its hinges, a step, glass to look through, a cable to be pulled out by
		var tilt := Kit.turn(0, 0, s * 0.37)
		k.box(Vector3(s * 1.475, 1.235, -2.52), Vector3(0.06, 0.30, 0.70), SEAM, Kit.CLAY, CLEAN, tilt)
		for n in 6:
			k.box(Vector3(s * 1.50, 1.235, -2.80 + n * 0.115), Vector3(0.05, 0.27, 0.045), [PEARL, WHITE][n % 2], Kit.CLAY, CLEAN, tilt)
		for e: Array in [[0.10, 0.02, 0.78], [-0.38, 0.30, 0.03], [0.40, 0.30, 0.03]]:      # the door: its sill and both joints
			k.box(Vector3(s * 1.485, 1.225 - (0.16 if e[2] > 0.1 else 0.0), -0.32 + e[0] - (0.10 if e[2] > 0.1 else 0.0)), Vector3(0.05, e[1], e[2]), SEAM, Kit.CLAY, CLEAN, tilt)
		for y: float in [1.15, 1.31]:
			k.box(Vector3(s * (1.53 - (y - 1.02) * 0.34), y, 0.13), Vector3(0.07, 0.06, 0.12), GREY, Kit.CLAY, CLEAN, tilt)
		k.rod(Vector3(s * 1.52, 1.24, -0.62), Vector3(s * 1.52, 1.24, -0.42), 0.022, SEAM, Kit.CLAY, CLEAN, 5)
		k.box(Vector3(s * 1.60, 0.60, -0.98), Vector3(0.20, 0.05, 0.42), SEAM, Kit.CLAY, CLEAN)
		for z: float in [1.02, -1.52]:
			k.box(Vector3(s * 1.47, 1.29, z), Vector3(0.07, 0.13, 0.36), SEAM, Kit.CLAY, CLEAN, tilt)
			k.box(Vector3(s * 1.505, 1.30, z), Vector3(0.03, 0.075, 0.28), "6fb6d8", Kit.CLAY, CLEAN, tilt)
		k.rod(Vector3(s * 1.37, 1.47, 2.05), Vector3(s * 1.42, 1.45, 1.50), 0.028, GREY, Kit.CLAY, CLEAN, 5)
		k.lathe(Vector3(s * 1.36, 1.44, 2.20), [Vector2(0.10, 0), Vector2(0.10, 0.05), Vector2(0.055, 0.05), Vector2(0.055, 0)], SEAM, Kit.CLAY, CLEAN, Basis.IDENTITY, 10)
		k.rod(Vector3(s * 1.30, 1.20, 3.02), Vector3(s * 1.52, 1.52, 3.10), 0.018, SEAM, Kit.CLAY, CLEAN, 4)      # and how wide it is, for whoever drives it
		k.box(Vector3(s * 1.52, 1.56, 3.10), Vector3(0.05, 0.10, 0.05), WHITE, Kit.CLAY, CLEAN)
	# The slit the driver looks through, under a lid
	k.beam(Vector3(-0.72, 1.56, 2.40), Vector3(0.72, 1.56, 2.40), 0.13, 0.09, HOLE, Kit.CLAY, CLEAN)
	k.beam(Vector3(-0.80, 1.63, 2.32), Vector3(0.80, 1.63, 2.32), 0.16, 0.035, PEARL, Kit.CLAY, CLEAN)
	k.box(Vector3(0, 0.70, 3.90), Vector3(0.50, 0.12, 0.16), SEAM, Kit.CLAY, CLEAN)


func _deck(k: Kit, kind: int) -> void:
	# The driver's lid with its hinge, two glasses before it
	k.lathe(Vector3(0.46, 1.80, 1.14), [Vector2(0.25, 0), Vector2(0.25, 0.04), Vector2(0.20, 0.065), Vector2(0, 0.065)], WHITE, Kit.CLAY, CLEAN, Basis.IDENTITY, 14, [SEAM, PEARL, WHITE])
	k.box(Vector3(0.46, 1.86, 0.90), Vector3(0.22, 0.05, 0.07), GREY, Kit.CLAY, CLEAN)
	for x: float in [0.32, 0.58]:
		k.box(Vector3(x, 1.80, 1.47), Vector3(0.12, 0.10, 0.09), SEAM, Kit.CLAY, CLEAN)
	k.box(Vector3(-0.50, 1.815, 1.12), Vector3(0.56, 0.03, 0.40), PEARL, Kit.CLAY, CLEAN)
	# Where the engine breathes: two beds of louvres sunk into the deck, and a round grid between them
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.66, 1.785, -2.12), Vector3(0.66, 0.035, 1.36), SEAM, Kit.CLAY, CLEAN)
		for n in 9:
			k.box(Vector3(s * 0.66, 1.815, -1.52 - n * 0.15), Vector3(0.58, 0.035, 0.075), [PEARL, GREY][n % 2], Kit.CLAY, CLEAN, Kit.turn(0, 0.35))
	k.lathe(Vector3(0, 1.78, -2.34), [Vector2(0.27, 0), Vector2(0.27, 0.045), Vector2(0.22, 0.045), Vector2(0.21, 0.01), Vector2(0, 0.01)], GREY, Kit.CLAY, CLEAN, Basis.IDENTITY, 16, [SEAM, WHITE, SEAM, HOLE])
	for a: float in [0.4, 1.45, 2.5]:
		k.beam(Vector3(sin(a) * 0.22, 1.815, -2.34 + cos(a) * 0.22), Vector3(-sin(a) * 0.22, 1.815, -2.34 - cos(a) * 0.22), 0.025, 0.02, GREY, Kit.CLAY, CLEAN)
	if kind == 2:                          # what they need for a long way
		for q: Array in [[0.98, -0.72, 0.62], [0.98, 0.10, 0.70], [-0.98, -0.40, 0.90]]:
			k.box(Vector3(q[0], 1.93, q[1]), Vector3(0.30, 0.24, q[2]), WHITE, Kit.CLAY, CLEAN)
			k.box(Vector3(q[0], 2.055, q[1]), Vector3(0.32, 0.03, q[2] + 0.03), PEARL, Kit.CLAY, CLEAN)
			k.box(Vector3(q[0] + 0.155 * signf(q[0]), 1.95, q[1]), Vector3(0.02, 0.08, 0.12), SEAM, Kit.CLAY, CLEAN)
	for q: Array in [[-0.92, -3.30, 1.75]] if kind != 1 else [[-0.92, -3.30, 1.75], [0.92, -3.30, 2.1], [0.92, -2.98, 1.3]]:      # aerials
		k.lathe(Vector3(q[0], 1.62, q[1]), [Vector2(0.07, 0), Vector2(0.05, 0.16), Vector2(0.02, 0.20)], GREY, Kit.CLAY, CLEAN, Basis.IDENTITY, 8)
		k.rod(Vector3(q[0], 1.78, q[1]), Vector3(q[0], 1.78 + q[2], q[1] - 0.10), 0.013, SEAM, Kit.CLAY, CLEAN, 4)


func _turret(k: Kit, kind: int) -> void:
	k.lathe(Vector3.ZERO, [Vector2(0.98, 0), Vector2(0.98, 0.05), Vector2(0.90, 0.05), Vector2(0.90, 0.09)], SEAM, Kit.CLAY, CLEAN, Basis.IDENTITY, 24, [GREY, PEARL, SEAM])
	if kind == 1:                          # a low cabin, glass all round, and a dish that listens
		k.tapered([Vector2(-0.80, -1.10), Vector2(0.80, -1.10), Vector2(0.98, -0.10), Vector2(0.62, 1.00), Vector2(-0.62, 1.00), Vector2(-0.98, -0.10)], [Vector2(-0.62, -0.92), Vector2(0.62, -0.92), Vector2(0.76, -0.10), Vector2(0.48, 0.72), Vector2(-0.48, 0.72), Vector2(-0.76, -0.10)], 0.09, 0.60, WHITE, CLEAN)
		for s: float in [-1.0, 1.0]:
			k.beam(Vector3(s * 0.875, 0.38, 0.0), Vector3(s * 0.62, 0.38, 0.84), 0.05, 0.12, HOLE, Kit.CLAY, CLEAN)
			k.beam(Vector3(s * 0.875, 0.38, -0.20), Vector3(s * 0.74, 0.38, -0.96), 0.05, 0.12, HOLE, Kit.CLAY, CLEAN)
		k.beam(Vector3(-0.46, 0.38, 0.86), Vector3(0.46, 0.38, 0.86), 0.05, 0.12, HOLE, Kit.CLAY, CLEAN)
		k.lathe(Vector3(0.10, 0.60, -0.30), [Vector2(0.09, 0), Vector2(0.07, 0.30)], GREY, Kit.CLAY, CLEAN, Basis.IDENTITY, 10)
		k.lathe(Vector3(0.10, 0.92, -0.26), [Vector2(0.05, 0), Vector2(0.30, 0.07), Vector2(0.46, 0.20), Vector2(0.43, 0.21), Vector2(0.27, 0.10), Vector2(0, 0.05)], PEARL, Kit.CLAY, CLEAN, Kit.turn(0.5, 0.75), 18, [GREY, GREY, SEAM, PEARL, WHITE])
		var up := Kit.turn(0.5, 0.75)       # what it catches meets in front of it. Without that it is a mirror
		var ear := Vector3(0.10, 0.92, -0.26) + up.y * 0.66
		for n in 3:
			var a := TAU * n / 3.0
			k.rod(Vector3(0.10, 0.92, -0.26) + up * Vector3(sin(a) * 0.42, 0.20, cos(a) * 0.42), ear, 0.018, SEAM, Kit.CLAY, CLEAN, 5)
		k.box(ear, Vector3(0.11, 0.15, 0.11), SEAM, Kit.CLAY, CLEAN, up)
		return
	k.tapered([Vector2(-0.74, -1.16), Vector2(0.74, -1.16), Vector2(1.06, -0.14), Vector2(0.50, 1.18), Vector2(-0.50, 1.18), Vector2(-1.06, -0.14)], [Vector2(-0.54, -0.88), Vector2(0.54, -0.88), Vector2(0.76, -0.14), Vector2(0.32, 0.70), Vector2(-0.32, 0.70), Vector2(-0.76, -0.14)], 0.09, 0.56, WHITE, CLEAN)
	k.lathe(Vector3(-0.30, 0.56, -0.30), [Vector2(0.27, 0), Vector2(0.27, 0.10), Vector2(0.23, 0.15), Vector2(0, 0.15)], PEARL, Kit.CLAY, CLEAN, Basis.IDENTITY, 16, [GREY, PEARL, WHITE])
	k.box(Vector3(-0.30, 0.71, -0.55), Vector3(0.18, 0.05, 0.08), SEAM, Kit.CLAY, CLEAN)
	k.box(Vector3(0.32, 0.64, -0.10), Vector3(0.24, 0.18, 0.30), PEARL, Kit.CLAY, CLEAN)      # what the gunner sees through
	k.box(Vector3(0.32, 0.65, 0.055), Vector3(0.17, 0.09, 0.02), HOLE, Kit.CLAY, CLEAN)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.62, 0.32, -0.92), Vector3(0.28, 0.24, 0.40), PEARL, Kit.CLAY, CLEAN, Kit.turn(s * 0.28))
		k.box(Vector3(s * 0.80, 0.36, 0.46), Vector3(0.10, 0.16, 0.52), PEARL, Kit.CLAY, CLEAN, Kit.turn(s * -0.34))      # what they sit on
		for n in 3:                        # smoke
			var a := s * (0.55 + n * 0.20)
			var p := Vector3(s * (0.74 + n * 0.055), 0.40, 0.62 - n * 0.16)
			k.rod(p, p + Vector3(sin(a), 0.32, cos(a)) * 0.17, 0.050, SEAM, Kit.CLAY, CLEAN, 7)
	if kind == 3:
		k.rod(Vector3(0.50, 0.36, 0.78), Vector3(0.50, 0.36, 1.10), 0.17, GREY, Kit.CLAY, CLEAN, 14)
		k.rod(Vector3(0.50, 0.36, 1.10), EYE, 0.135, ICE, Kit.GLOW, 0.0, 14)
	k.box(Vector3(0, 0.32, 1.04), Vector3(0.46, 0.34, 0.44), PEARL, Kit.CLAY, CLEAN)
	k.lathe(Vector3(0, 0.32, 1.22), [Vector2(0.15, 0), Vector2(0.15, 0.20), Vector2(0.115, 0.24), Vector2(0.115, 0.90), Vector2(0.085, 0.94), Vector2(0.085, 1.70), Vector2(0.115, 1.72), Vector2(0.115, 2.02), Vector2(0.078, 2.05), Vector2(0.078, 2.62), Vector2(0.125, 2.63), Vector2(0.125, 2.98), Vector2(0.06, 2.98), Vector2(0.06, 2.90)],
		WHITE, Kit.CLAY, CLEAN, Kit.turn(0, PI / 2 - 0.02), 12, [GREY, SEAM, WHITE, SEAM, WHITE, SEAM, PEARL, SEAM, WHITE, SEAM, GREY, SEAM, HOLE])


func stand(at: Vector2, heading: float) -> void:
	position = Vector3(at.x, 0, at.y)
	rotation.y = heading + PI * 0.5


func pose(what: String) -> void:
	now = what


func roll(distance: float) -> void:
	for w in wheels:
		w.rotate_x(distance / 0.58)


## The turret follows whoever it looks at.
func tick(dt: float) -> void:
	var want := _rest
	if now == "us":
		var to := to_local(Vector3(mark.x, 0, mark.y)) - turret.position
		want = atan2(to.x, to.z)
	turret.rotation.y = rotate_toward(turret.rotation.y, want, dt * 3.4)


## Where its searchlight is.
func eye() -> Vector3:
	return turret.global_transform * EYE
