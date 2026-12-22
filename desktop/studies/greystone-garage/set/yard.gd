extends RefCounted
## Everything round the shop: loading quay, weighing ramp, sea wall and its gap, side yard with its derrick, near things.
const Kit = preload("../../scene-kit/kit/mesh.gd")
const T = preload("../../scene-kit/kit/tones.gd")
const Walls = preload("../../scene-kit/kit/walls.gd")
const Garage = preload("garage.gd")
const ROAD := -0.9
const PAN := -1.7
const EDGE := 2.75     # front of the quay
const QUAY_END := 6.6  # where the quay drops to the gap
const WALL_Z := -6.1
const GAP := Vector2(6.9, 9.75)
const JIB := Vector3(-11.57, 9.9, -1.85)    # where the hoist rope leaves the derrick
const HINGE := Vector3(-10.08, 0.06, 0.36)  # of the yard gate

var lamps: Array = []
var dial: Dictionary   # needle of the weighbridge


func build(root: Node3D, mat: Material, wind) -> void:
	for part in ["quay", "ramp", "sea_wall", "side_yard", "derrick", "last_load", "gap", "pole", "near", "growth", "tarpaulin", "signals"]:
		var k := Kit.new(hash(part) % 9973)
		call(part, k)
		k.bake(root, part, mat)
	moving(root, mat, wind)


## What the wind can shift out here: the derrick's hook, the yard gate, its chain and lantern, the pennant. And the dial, which feels weight.
func moving(root: Node3D, mat: Material, wind) -> void:
	var on := func(p: Vector3, b := Basis.IDENTITY) -> Transform3D: return Transform3D(b, p)
	wind.hang(wind.part(root, mat, "hook", on.call(JIB), hook), 6.4, 0.07, 0.12)
	wind.hang(wind.part(root, mat, "gate", on.call(HINGE), gate), 5.0, -0.16, 0.5, Vector3.UP)
	wind.hang(wind.part(root, mat, "gate_chain", on.call(Vector3(-8.99, 1.45, 0.31)), func(k: Kit) -> void:
		for i in 9:
			k.box(Vector3(0.02 if i % 2 else -0.02, -0.03 - i * 0.075, 0), Vector3(0.055, 0.075, 0.04), "c9b08a", Kit.STEEL, 0.2)
		k.box(Vector3(0, -0.75, 0.01), Vector3(0.15, 0.14, 0.07), T.BRASS, Kit.BRONZE, 0.2)), 0.7, 0.30)
	# Lantern on the gate post, so the hand can be seen after dark
	var lantern: Node3D = wind.part(root, mat, "lantern", on.call(Vector3(-10.15, 2.20, 0.66)), func(k: Kit) -> void:
		k.lathe(Vector3(0, -0.34, 0), [Vector2(0.10, 0), Vector2(0.10, 0.03), Vector2(0.08, 0.20), Vector2(0.13, 0.23), Vector2(0.03, 0.33)], "ffc070", Kit.GLOW, 0.0, Basis.IDENTITY, 10, [T.IRON, "e0a050", T.IRON, T.IRON]))
	wind.hang(lantern, 0.5, 0.42)
	lamps.append([Vector3(-10.75, 1.95, 1.45), "ffc684", 2.6, 2.9, false, lantern])
	wind.fly(wind.part(root, mat, "pennant", on.call(Garage.HOUSE * Vector3(-3.62, 8.86, -2.8)), pennant), Vector3.BACK, 0.95)
	var face := Transform3D(Kit.turn(-0.62, 0, 0.02), Vector3(-2.15, 0, 2.1)) * Transform3D(Basis.IDENTITY, Vector3(0, 1.92, 0.10))
	dial = wind.needle(wind.part(root, mat, "needle", face, func(k: Kit) -> void:
		k.box(Vector3(0, 0.10, 0), Vector3(0.045, 0.36, 0.02), "b4492d", Kit.PAINT, 0.0)), Vector3.BACK, -0.75)


func quay(k: Kit) -> void:
	k.box(Vector3((QUAY_END - 14.6) * 0.5, -0.30, -1.0), Vector3(QUAY_END + 14.4, 0.42, 7.3), "6f5c5a", Kit.STONE, 0.1)
	# Paving: old weighbridge flags, no two level
	var z := -4.6
	while z < EDGE - 0.1:
		var d := minf(k.r(0.95, 1.45), EDGE - z)
		var x := -14.0 - k.r(0, 0.7)
		while x < QUAY_END - 0.05:
			var w := k.r(1.1, 2.3)
			var x1 := minf(x + w, QUAY_END)
			if x1 - x > 0.2:
				k.box(Vector3((x + x1) * 0.5, -0.10 + k.r(-0.018, 0.012), z + d * 0.5), Vector3(x1 - x - 0.03, 0.2, d - 0.03), Color(k.pick(T.STONE)).lerp(Color("a08c80"), k.r(0.2, 0.75)), Kit.STONE, 0.5, Kit.turn(0, k.r(-0.008, 0.008), k.r(-0.008, 0.008)))
			x = x1
		z += d
	k.box(Vector3(QUAY_END - 0.03, -0.46, -1.0), Vector3(0.24, 0.90, 7.4), T.STONE[2], Kit.STONE, 0.6)
	# Face of the quay in dressed blocks, coping stones, rope-worn
	k.push(Transform3D(Basis.IDENTITY, Vector3(-14.0, ROAD - 0.05, EDGE - 0.22)))
	k.ashlar(QUAY_END + 14.0, func(_x: float) -> float: return 0.70, 0.44, T.STONE, 0.36, 0.6, 1.3)
	k.pop()
	var x := -14.0
	while x < QUAY_END:
		var w := k.r(1.0, 1.6)
		var x1 := minf(x + w, QUAY_END + 0.06)
		if not (x1 > RAMP.x and x < RAMP.y):
			k.box(Vector3((x + x1) * 0.5, -0.07, EDGE - 0.16), Vector3(x1 - x - 0.03, 0.24, 0.62), k.pick(T.STONE), Kit.STONE, 0.7, Kit.turn(0, 0, k.r(-0.006, 0.006)))
		x = x1
	# Guard stones and a sagging chain keep the stone lorries off the edge
	var posts := [-9.9, -7.7, -5.5, 2.75, 4.55, 6.3]
	for i in posts.size():
		var o := Vector3(posts[i], 0.0, EDGE - 0.30)
		var lean := Kit.turn(k.r(-0.1, 0.1), 0, k.r(-0.05, 0.05))
		k.box(o + Vector3(0, 0.33, 0), Vector3(0.34, 0.70, 0.32), k.pick(T.STONE), Kit.STONE, 0.8, lean)
		k.box(o + Vector3(0, 0.72, 0), Vector3(0.26, 0.10, 0.25), "e4d6ba", Kit.STONE, 0.7, lean)
		k.box(o + Vector3(0, 0.52, 0), Vector3(0.36, 0.13, 0.34), T.OCHRE, Kit.PAINT, 0.9, lean)
		if i > 0 and posts[i] - posts[i - 1] < 3.0 and i != 1:
			k.cable(Vector3(posts[i - 1] + 0.16, 0.50, o.z), o + Vector3(-0.16, 0.50, 0), 0.24, 0.055, "7a4a3c", 12, Kit.STEEL)
	k.box(Vector3(-8.75, 0.05, EDGE - 0.42), Vector3(1.7, 0.05, 0.06), "7a4a3c", Kit.STEEL, 0.8, Kit.turn(0.12))
	# Chevrons on the face, either side of the ramp
	for side in [[-5.9, -4.15], [2.42, 4.9]]:
		var q: float = side[0]
		while q < side[1] - 0.2:
			k.quad(Vector3(q, ROAD + 0.08, EDGE + 0.012), Vector3(q + 0.24, ROAD + 0.08, EDGE + 0.012), Vector3(q + 0.50, -0.22, EDGE + 0.012), Vector3(q + 0.26, -0.22, EDGE + 0.012), T.OCHRE, Kit.PAINT, 0.95)
			q += 0.52
	# Dial of the old weighbridge. Everything the quarry sent out was charged here.
	k.push(Transform3D(Kit.turn(-0.62, 0, 0.02), Vector3(-2.15, 0, 2.1)))
	k.box(Vector3(0, 0.10, 0), Vector3(0.52, 0.20, 0.44), T.STONE[2], Kit.STONE, 0.6)
	k.box(Vector3(0, 0.86, 0), Vector3(0.24, 1.36, 0.20), T.DEEP, Kit.PAINT, 0.7)
	k.lathe(Vector3(0, 1.92, -0.10), [Vector2(0, 0), Vector2(0.44, 0), Vector2(0.46, 0.06), Vector2(0.46, 0.18), Vector2(0.40, 0.22), Vector2(0.38, 0.18), Vector2(0, 0.18)], T.DEEP, Kit.PAINT, 0.6, Kit.turn(0, PI / 2), 22, [T.DEEP, T.RUST, T.RUST, T.BRASS, T.BRASS, "f8e9c0"])
	for i in 12:
		var a := TAU * i / 12.0
		k.box(Vector3(sin(a) * 0.31, 1.92 + cos(a) * 0.31, 0.09), Vector3(0.035, 0.075, 0.02), T.DARK, Kit.PAINT, 0.0, Kit.turn(0, 0, -a))
	k.box(Vector3(0, 2.46, 0), Vector3(0.30, 0.10, 0.16), T.BRASS, Kit.BRONZE, 0.4)
	k.pop()
	# Steps down to the road by the office
	k.push(Transform3D(Basis.IDENTITY, Vector3(-3.05, 0, EDGE)))
	for i in 4:
		k.box(Vector3(0, ROAD + 0.225 * (3.5 - i) - 0.12, 0.18 + i * 0.36), Vector3(1.9, 0.24 + 0.02, 0.40), k.pick(T.STONE), Kit.STONE, 0.6)
	k.pop()
	# End steps towards the gap
	for i in 4:
		k.box(Vector3(QUAY_END + 0.18 + i * 0.34, ROAD + 0.225 * (3.5 - i) - 0.12, -0.6), Vector3(0.38, 0.26, 2.4), k.pick(T.STONE), Kit.STONE, 0.6)


const RAMP := Vector2(-1.75, 2.15)


func ramp(k: Kit) -> void:
	# Quarry lorries climbed here to be weighed. Setts for the hooves and tyres, two worn wheel tracks.
	var a := Vector3(0, 0.02, EDGE - 0.5)
	var b := Vector3(0, ROAD, EDGE + 2.5)
	var v := b - a
	var pitch := atan2(-v.y, v.z)
	var mid := (RAMP.x + RAMP.y) * 0.5
	var rows := 11
	for j in rows:
		var x := RAMP.x
		while x < RAMP.y - 0.1:
			var x1 := minf(x + k.r(0.26, 0.42), RAMP.y)
			if absf(absf((x + x1) * 0.5 - mid) - 0.92) > 0.34:
				k.box(a + v * ((j + 0.5) / rows) + Vector3((x + x1) * 0.5, -0.10, 0), Vector3(x1 - x - 0.03, 0.22, v.length() / rows - 0.03), Color(k.pick(T.STONE)).lerp(Color("8c7e80"), k.r(0.0, 0.6)), Kit.STONE, 0.6, Kit.turn(0, pitch + k.r(-0.015, 0.015), 0))
			x = x1
	k.box(a + v * 0.5 + Vector3(mid, -0.14, 0), Vector3(RAMP.y - RAMP.x, 0.22, v.length()), "8f8280", Kit.STONE, 0.3, Kit.turn(0, pitch, 0))
	# Rails of the old slip start inside the shed and run out through its back wall to the lake bed
	for sx: float in [mid - 0.92, mid + 0.92]:
		k.beam(Vector3(sx, 0.05, -3.9), Vector3(sx, 0.05, -1.55), 0.13, 0.10, "8a4a36", Kit.STEEL, 0.9)
	for sx: float in [mid - 0.92, mid + 0.92]:
		for j in 4:
			k.box(a + v * ((j + 0.5) / 4.0) + Vector3(sx, -0.095, 0), Vector3(0.62, 0.22, v.length() / 4.0 - 0.03), Color("a79c98").lerp(Color("c0b0a2"), k.r(0, 1)), Kit.STONE, 0.35, Kit.turn(0, pitch, 0))
	for sx: float in [RAMP.x - 0.14, RAMP.y + 0.14]:
		k.push(Transform3D(Basis.IDENTITY, Vector3(sx, 0, 0)))
		for j in 5:
			var t := (j + 0.5) / 5.0
			k.box(a + v * t + Vector3(0, -0.02, 0), Vector3(0.30, 0.36, v.length() / 5.0 - 0.02), k.pick(T.STONE), Kit.STONE, 0.7, Kit.turn(0, pitch, 0))
		k.pop()
	# The weighing plate: two iron leaves in a brass-edged pit, wired to the dial
	var z0 := 0.42
	var z1 := EDGE - 0.55
	k.box(Vector3(mid, 0.005, (z0 + z1) * 0.5), Vector3(3.62, 0.06, z1 - z0 + 0.16), "b98a4a", Kit.BRONZE, 0.3)
	for i in 2:
		var o := Vector3(mid - 0.86 + i * 1.72, 0.035, (z0 + z1) * 0.5)
		k.box(o, Vector3(1.68, 0.05, z1 - z0), "4f5a6c", Kit.PAINT, 0.30)
		for gx in 9:
			for gz in 9:
				k.box(o + Vector3(-0.72 + gx * 0.18, 0.03, -0.70 + gz * 0.175), Vector3(0.095, 0.02, 0.034), "8794a4", Kit.PAINT, 0.0, Kit.turn(0.78 if (gx + gz) % 2 else -0.78))
		k.box(o + Vector3(0, 0.032, 0), Vector3(0.34, 0.012, z1 - z0 - 0.05), "7f8b9a", Kit.PAINT, 0.35)
	for e: float in [z0 + 0.07, z1 - 0.07]:
		for i in 12:
			k.box(Vector3(mid - 1.62 + i * 0.295, 0.066, e), Vector3(0.15, 0.012, 0.13), "e0b050", Kit.PAINT, 0.62, Kit.turn(0.5))
	k.box(Vector3(-1.98, 0.05, 1.72), Vector3(0.42, 0.09, 0.13), "7a4a3c", Kit.STEEL, 0.7, Kit.turn(0.6))
	# Iron test weights with ring handles
	for w in [[2.72, 1.55, 0.40, 0.1], [3.22, 1.42, 0.40, -0.2], [2.98, 1.92, 0.30, 0.4]]:
		var h: float = w[2]
		k.push(Transform3D(Kit.turn(w[3]), Vector3(w[0], 0.0, w[1])))
		k.box(Vector3(0, h * 0.5 + 0.01, 0), Vector3(h, h, h * 0.86), "4a5264", Kit.PAINT, 0.4)
		k.box(Vector3(0, h * 0.5, h * 0.44), Vector3(h * 0.62, h * 0.34, 0.02), T.CREAM, Kit.PAINT, 0.7)
		k.lathe(Vector3(0, h + 0.09, -0.02), [Vector2(0.07, 0), Vector2(0.10, 0.02), Vector2(0.07, 0.04), Vector2(0.05, 0.02), Vector2(0.07, 0)], "8a5a3c", Kit.STEEL, 0.6, Kit.turn(0.2, PI / 2), 10)
		k.pop()


func sea_wall(k: Kit) -> void:
	# Two and a half metres above the road, breached where the salt carriers walk through
	var top := func(x: float) -> float:
		return 2.75 - 1.5 * smoothstep(19.4, 20.8, x) + 0.05 * sin(x * 3.0)
	k.push(Transform3D(Basis.IDENTITY, Vector3(-14.0, ROAD, WALL_Z)))
	k.ashlar(20.9, top, 1.0, T.STONE, 0.46, 0.7, 1.5)
	k.pop()
	var x := -14.0
	while x < 5.0:
		var w := k.r(1.1, 1.9)
		k.box(Vector3(x + w * 0.5, ROAD + 2.86 + k.r(-0.02, 0.02), WALL_Z), Vector3(w - 0.04, 0.26, 1.28), k.pick(T.STONE), Kit.STONE, 0.7, Kit.turn(k.r(-0.01, 0.01), 0, k.r(-0.008, 0.008)))
		x += w
	k.push(Transform3D(Basis.IDENTITY, Vector3(GAP.y, ROAD, WALL_Z)))
	k.ashlar(5.0, func(q: float) -> float: return 1.1 + 1.65 * smoothstep(0.1, 1.5, q), 1.0, T.STONE, 0.46, 0.7, 1.4)
	k.pop()
	for i in 4:
		k.box(Vector3(GAP.y + 1.5 + i * 1.3, ROAD + 2.86, WALL_Z), Vector3(1.24, 0.26, 1.28), k.pick(T.STONE), Kit.STONE, 0.7)
	# Tumbled blocks either side
	for p in [[6.7, ROAD + 0.2, -5.0, 0.8], [7.25, ROAD + 0.15, -5.6, 0.5], [9.6, ROAD + 0.22, -5.1, 0.7], [10.2, ROAD + 0.2, -4.6, 0.6], [6.4, ROAD + 0.62, -5.4, 0.6], [11.4, ROAD + 0.16, -3.9, 0.45]]:
		k.box(Vector3(p[0], p[1], p[2]), Vector3(p[3], p[3] * 0.62, p[3] * 0.75), k.pick(T.STONE), Kit.STONE, 0.7, Kit.turn(k.r(-1, 1), k.r(-0.2, 0.2), k.r(-0.25, 0.25)))


func gap(k: Kit) -> void:
	# Plank walk down to the pan, stakes the salt carriers use to mark sounded ground
	for i in 9:
		k.box(Vector3(8.35 + k.r(-0.05, 0.05), ROAD + 0.05 - i * 0.075, -5.0 - i * 0.34), Vector3(k.r(2.2, 2.6), 0.08, 0.31), Color("a87a58").lerp(Color("76655f"), k.r(0, 0.8)), Kit.WOOD, 0.8, Kit.turn(k.r(-0.03, 0.03)))
	# Night boards for the gap, leaning ready; a lamp on the last stone
	for i in 4:
		k.box(Vector3(10.7 + i * 0.05, ROAD + 0.95 + i * 0.03, -5.15 + i * 0.13), Vector3(0.36, 2.1, 0.07), Color("8a5a42").lerp(Color("6a5a5a"), k.r(0, 0.6)), Kit.WOOD, 0.8, Kit.turn(0.1, -0.22, 0.02))
	k.rod(Vector3(6.55, 1.0, -5.7), Vector3(6.55, 2.5, -5.7), 0.045, T.IRON, Kit.STEEL)
	k.lathe(Vector3(6.55, 2.45, -5.7), [Vector2(0.10, 0), Vector2(0.14, 0.04), Vector2(0.12, 0.30), Vector2(0.17, 0.34), Vector2(0.03, 0.46)], T.IRON, Kit.STEEL, 0.4, Basis.IDENTITY, 10, [T.IRON, "ffc97a", T.IRON, T.IRON])
	k.lathe(Vector3(6.55, 2.49, -5.7), [Vector2(0.145, 0.02), Vector2(0.13, 0.25)], "ffce84", Kit.GLOW, 0, Basis.IDENTITY, 10)
	lamps.append([Vector3(6.6, 2.4, -5.0), "ffb060", 1.6, 3.0, false])
	# Salt baskets put down for a breather
	for p in [[7.5, -3.4, 0.34], [8.15, -3.75, 0.30]]:
		k.lathe(Vector3(p[0], ROAD, p[1]), [Vector2(p[2] * 0.75, 0), Vector2(p[2], 0.34), Vector2(p[2] * 0.93, 0.34)], "b98a52", Kit.WOOD, 0.3, Basis.IDENTITY, 14)
		k.lathe(Vector3(p[0], ROAD + 0.28, p[1]), [Vector2(p[2] * 0.93, 0), Vector2(p[2] * 0.55, 0.20), Vector2(0, 0.30)], "f3ead8", Kit.SALT, 0.2, Basis.IDENTITY, 12)


func side_yard(k: Kit) -> void:
	# Chain link on scaffold pipe, with a gate by the derrick left on the swing
	for run in [[Vector3(-13.6, 0, 0.55), Vector3(-10.15, 0, 0.30), 3], [Vector3(-8.90, 0, 0.22), Vector3(-7.95, 0, 0.15), 1]]:
		for i in int(run[2]):
			var a: Vector3 = run[0].lerp(run[1], float(i) / run[2])
			var b: Vector3 = run[0].lerp(run[1], float(i + 1) / run[2])
			Walls.mesh_panel(k, a, b, 1.95)
		k.rod(run[1], run[1] + Vector3(0, 2.1, 0), 0.07, "7e6a62", Kit.STEEL, 0.8, 7)
	k.rod(Vector3(-8.90, 0, 0.22), Vector3(-8.90, 2.1, 0.22), 0.07, "7e6a62", Kit.STEEL, 0.8, 7)
	k.beam(Vector3(-10.15, 2.08, 0.30), Vector3(-10.15, 2.20, 0.66), 0.045, 0.045, T.IRON, Kit.STEEL, 0.4)
	# Mack's own sign on the lid of a crate
	k.push(Transform3D(Kit.turn(0.07, 0, -0.05), Vector3(-11.55, 1.22, 0.47)))
	k.box(Vector3.ZERO, Vector3(0.98, 1.02, 0.04), "f4e8c8", Kit.PAINT, 0.25)
	for x: float in [-0.40, 0.40]:
		k.box(Vector3(x, 0.0, -0.01), Vector3(0.09, 1.10, 0.05), T.OAK, Kit.WOOD, 0.4)
	# He dipped his hand in red lead and slapped it on: keep off
	var red := "a8241a"
	k.push(Transform3D(Basis.from_scale(Vector3(1, 1.27, 1)), Vector3(0.02, -0.02, 0.022)))
	Kit.cutout(k, [Vector2(-0.10, -0.26), Vector2(0.08, -0.26), Vector2(0.15, -0.16), Vector2(0.15, 0.03), Vector2(-0.15, 0.03), Vector2(-0.15, -0.14)], Vector3.ZERO, 0.0, 0.008, red, 0.15)
	for f in [[-0.118, 0.19, -0.05], [-0.040, 0.27, -0.02], [0.040, 0.26, 0.02], [0.118, 0.17, 0.06]]:
		var x: float = f[0]
		Kit.cutout(k, [Vector2(x - 0.031, 0.045), Vector2(x + 0.031, 0.045), Vector2(x + 0.031 + f[2], 0.045 + f[1]), Vector2(x - 0.031 + f[2], 0.045 + f[1])], Vector3.ZERO, 0.0, 0.008, red, 0.15)
	Kit.cutout(k, [Vector2(0.15, -0.18), Vector2(0.31, 0.00), Vector2(0.26, 0.05), Vector2(0.15, -0.06)], Vector3.ZERO, 0.0, 0.008, red, 0.15)
	k.pop()
	k.pop()
	# Pallet under the covered load
	for i in 7:
		k.box(Vector3(-12.85 + i * 0.62, 0.13, -1.95), Vector3(0.5, 0.12, 2.7), k.pick([T.OAK, "7a5646", T.PALE_OAK]), Kit.WOOD, 0.8)
	# Tyres, drum, gas bottle along the fence
	for i in 4:
		k.tyre(Vector3(-13.0 + 0.04 * (i % 2), 0.15 + i * 0.27, -0.45), 0.47, 0.27, Kit.turn(i * 0.7))
	k.tyre(Vector3(-12.05, 0.45, -0.25), 0.46, 0.26, Kit.turn(0.3, PI / 2 - 0.25), "2b2833", "3d8784")
	k.drum(Vector3(-7.5, 0, 0.95), "4c8a80", T.CREAM)


func gate(k: Kit) -> void:
	var latch := Vector3(0.62, 0, 0.98)
	Walls.mesh_panel(k, Vector3.ZERO, latch, 1.80)
	k.rod(latch, latch + Vector3(0, 1.80, 0), 0.05, "a5877a", Kit.STEEL, 0.7, 7)
	k.rod(Vector3(0, 0.12, 0), latch + Vector3(0, 0.12, 0), 0.035, "a5877a", Kit.STEEL, 0.7, 6)
	k.rod(Vector3(0, 0.14, 0), latch + Vector3(0, 1.76, 0), 0.03, "a5877a", Kit.STEEL, 0.7, 6)


func hook(k: Kit) -> void:
	# Two falls of rope, block and hook resting just above the canvas
	var block := Vector3(0, 3.55 - JIB.y, 0)
	for dx: float in [-0.07, 0.07]:
		k.beam(Vector3(dx, 0, 0), block + Vector3(dx, 0.2, 0), 0.03, 0.03, "2c2430", Kit.RUBBER, 0.0)
	k.box(block, Vector3(0.36, 0.48, 0.22), T.RUST, Kit.PAINT, 0.7)
	k.box(block, Vector3(0.38, 0.13, 0.24), T.CREAM, Kit.PAINT, 0.6)
	var last := block + Vector3(0, -0.24, 0)
	for i in range(1, 9):
		var a := i / 8.0 * 4.3
		var p := block + Vector3(sin(a) * 0.17, -0.46 + cos(a) * 0.17, 0)
		k.beam(last, p, 0.07, 0.07, "8a8088", Kit.STEEL, 0.4)
		last = p


func tarpaulin(k: Kit) -> void:
	# Ten years under canvas. No barrel may show here: the opening must not give the turret away.
	var c := Vector3(-10.80, 0.16, -1.95)
	var flat := func(q: float, half: float, soft_edge: float) -> float:
		return 1.0 - smoothstep(half, half + soft_edge, absf(q))
	var h := func(x: float, z: float) -> float:
		var turret: float = 2.05 * flat.call(x + 0.35, 0.72 - 0.10 * z, 0.42) * flat.call(z, 0.74, 0.44)
		var hatch: float = 0.34 * flat.call(x + 0.62, 0.20, 0.16) * flat.call(z + 0.18, 0.22, 0.18)
		var boxes: float = 0.98 * flat.call(x - 1.15, 0.42, 0.55) * flat.call(z - 0.05, 0.62, 0.50)
		var plate: float = (1.42 - 0.40 * (x + 1.85)) * flat.call(x + 1.86, 0.18, 0.20) * flat.call(z + 0.05, 0.98, 0.26)
		return maxf(maxf(turret + hatch, boxes), plate) + 0.028 * sin(x * 7.0 + z * 4.0) + 0.02 * sin(z * 11.0 - x * 3.0)
	var f := func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 4.8
		var z := (0.5 - v) * 3.0
		return c + Vector3(x, maxf(h.call(x, z), 0.02), z)
	# Fills between the lashings and lifts a little along the hem. It never lifts enough to show what is under it
	var tied := [-1.86, -0.85, 0.12, 1.52]
	k.flex = func(p: Vector3) -> float:
		var near := 9.0
		for x: float in tied:
			near = minf(near, absf(p.x - c.x - x))
		return Kit.HUNG + smoothstep(0.06, 0.42, near) * (0.21 + 0.12 * (1.0 - smoothstep(0.1, 0.7, p.y)))
	k.skin(f, 72, 44, Vector2(4.8, 3.0), "a9824f", Kit.CLOTH, 0.3, func(u: float, v: float) -> Color:
		if u > 0.40 and u < 0.50 and v > 0.20 and v < 0.36:
			return Color("6f8a72")
		# Bleached where ten summers of sun hit the high edges, dark in the hanging folds
		var x := (u - 0.5) * 4.8
		var z := (0.5 - v) * 3.0
		var high := smoothstep(0.55, 0.95, float(h.call(x, z)) / (0.95 if x > 0.62 else (1.40 if x < -1.35 else 2.0)))
		var fold := 0.5 + 0.5 * sin(x * 17.0 + 1.4 * sin(z * 3.0))
		return Color("9a7448").lerp(Color("b58d58"), fold).lerp(Color("ecd09a"), high * 0.85))
	k.flex = Callable()
	# Lashings: two round the turret, one at the muzzle, one along the stack
	for l in [[-0.85, 0.0], [0.12, 0.0], [1.52, 0.0], [-1.86, 0.0]]:
		var last := Vector3.ZERO
		for i in 25:
			var z := lerpf(-1.42, 1.42, i / 24.0)
			var x: float = l[0] + 0.05 * sin(z * 2.0)
			var p := c + Vector3(x, h.call(x, z) + 0.035, z)
			if i > 0:
				k.beam(last, p, 0.045, 0.045, "e2c58d", Kit.CLOTH, 0.0)
			last = p


func derrick(k: Kit) -> void:
	# Harbour derrick brought in from the sea wall. Swings from the yard to a lorry standing on the quay.
	var o := Vector3(-8.35, 0, -0.75)
	var paint := "62b3a6"
	k.box(o + Vector3(0, 0.20, 0), Vector3(1.30, 0.44, 1.20), T.STONE[1], Kit.STONE, 0.8, Kit.turn(0.12))
	k.lathe(o + Vector3(0, 0.42, 0), [Vector2(0.50, 0), Vector2(0.50, 0.10), Vector2(0.40, 0.12), Vector2(0.40, 0.30), Vector2(0.46, 0.34), Vector2(0.46, 0.42), Vector2(0, 0.42)], "5d5563", Kit.STEEL, 0.7, Basis.IDENTITY, 18)
	for i in 18:
		var a := TAU * i / 18.0
		k.box(o + Vector3(sin(a) * 0.44, 0.63, cos(a) * 0.44), Vector3(0.07, 0.14, 0.08), "7a4a3c", Kit.STEEL, 0.7, Kit.turn(a))
	var top := o + Vector3(0.10, 7.7, 0)
	var foot := o + Vector3(0, 0.84, 0)
	# King post: two channels and lacing
	for dx: float in [-0.23, 0.23]:
		k.beam(foot + Vector3(dx, 0, 0), top + Vector3(dx * 0.62, 0, 0), 0.12, 0.24, paint, Kit.PAINT, 0.42)
	for i in 15:
		var t0 := i / 15.0
		var t1 := (i + 1) / 15.0
		var s := 1.0 if i % 2 else -1.0
		k.beam(foot.lerp(top, t0) + Vector3(-0.17 * s, 0, 0.10), foot.lerp(top, t1) + Vector3(0.17 * s, 0, 0.10), 0.06, 0.04, "a9d8c6", Kit.PAINT, 0.3)
	k.box(top + Vector3(0, 0.02, 0), Vector3(0.52, 0.24, 0.40), T.RUST, Kit.PAINT, 0.7)
	k.lathe(top + Vector3(0, 0.30, -0.06), [Vector2(0, 0), Vector2(0.19, 0), Vector2(0.15, 0.06), Vector2(0.19, 0.12), Vector2(0, 0.12)], T.IRON, Kit.STEEL, 0.5, Kit.turn(0, PI / 2), 14)
	# Jib over the covered load
	var heel := o + Vector3(-0.28, 1.25, -0.05)
	var tip := Vector3(-11.35, 9.9, -1.85)
	var along := (tip - heel).normalized()
	var side := along.cross(Vector3(0, 0, 1)).normalized()
	var wide := func(t: float) -> float: return 0.09 + 0.20 * sin(clampf(t, 0.0, 1.0) * PI)
	var n := 17
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		var band: Variant = paint if i < 12 else (T.CREAM if i % 2 else T.RUST)
		var p0 := heel.lerp(tip, t0)
		var p1 := heel.lerp(tip, t1)
		for s: float in [-1.0, 1.0]:
			for dz: float in [-0.11, 0.11]:
				k.beam(p0 + side * s * wide.call(t0) + Vector3(0, 0, dz), p1 + side * s * wide.call(t1) + Vector3(0, 0, dz), 0.095, 0.07, band, Kit.PAINT, 0.38)
		var s2 := 1.0 if i % 2 else -1.0
		k.beam(p0 + side * s2 * wide.call(t0) + Vector3(0, 0, 0.12), p1 - side * s2 * wide.call(t1) + Vector3(0, 0, 0.12), 0.05, 0.04, band, Kit.PAINT, 0.3)
	k.lathe(tip + Vector3(-0.02, 0.0, -0.08), [Vector2(0, 0), Vector2(0.24, 0), Vector2(0.18, 0.08), Vector2(0.24, 0.16), Vector2(0, 0.16)], T.IRON, Kit.STEEL, 0.5, Kit.turn(0, PI / 2), 16)
	# Topping lift and hoist rope. What hangs from the tip swings, see hook()
	for dz: float in [-0.10, 0.10]:
		k.cable(top + Vector3(0, 0.36, dz), tip + Vector3(0.1, 0.1, dz), 0.10, 0.035, "2c2430", 8)
	k.cable(top + Vector3(0.05, 0.3, 0), o + Vector3(0.36, 1.35, 0.15), 0.0, 0.035, "2c2430", 4)
	k.cable(top + Vector3(0, 0.2, 0), Vector3(-7.4, 1.9, -6.0), 0.12, 0.04, "2c2430", 8)
	# Hand winch on the post
	k.lathe(o + Vector3(0.10, 1.35, 0.20), [Vector2(0, 0), Vector2(0.24, 0), Vector2(0.24, 0.05), Vector2(0.14, 0.06), Vector2(0.14, 0.40), Vector2(0.24, 0.41), Vector2(0.24, 0.46), Vector2(0, 0.46)], "a06a48", Kit.STEEL, 0.7, Kit.turn(0, 0, -PI / 2), 14)
	k.lathe(o + Vector3(0.60, 1.35, 0.20), [Vector2(0, 0), Vector2(0.36, 0), Vector2(0.36, 0.06), Vector2(0, 0.06)], T.TEAL, Kit.PAINT, 0.7, Kit.turn(0, 0, -PI / 2), 18)
	k.rod(o + Vector3(0.70, 1.35, 0.20), o + Vector3(0.72, 1.74, 0.34), 0.035, T.IRON, Kit.STEEL)
	k.rod(o + Vector3(0.72, 1.74, 0.34), o + Vector3(0.94, 1.74, 0.34), 0.045, T.OAK, Kit.WOOD)


func last_load(k: Kit) -> void:
	# Dressed grey stone, weighed and paid for, that no boat ever came back to fetch
	var rows := [[4.75, -3.35, 0.0, 1.25, 0.62, 0.9], [6.02, -3.45, 0.0, 1.05, 0.62, 0.86], [4.95, -2.45, 0.0, 0.95, 0.56, 0.72], [5.35, -3.42, 0.62, 1.15, 0.58, 0.84]]
	for b in rows:
		k.push(Transform3D(Kit.turn(k.r(-0.07, 0.07)), Vector3(b[0], b[2], b[1])))
		k.box(Vector3(0, b[4] * 0.5 + 0.08, 0), Vector3(b[3], b[4], b[5]), k.pick(["8b98a8", "98a4b2", "7f8d9e"]), Kit.STONE, 0.45)
		k.box(Vector3(-b[3] * 0.2, b[4] * 0.55 + 0.08, b[5] * 0.5 + 0.006), Vector3(0.05, 0.24, 0.012), T.CREAM, Kit.PAINT, 0.5)
		k.box(Vector3(-b[3] * 0.05, b[4] * 0.55 + 0.08, b[5] * 0.5 + 0.006), Vector3(0.05, 0.24, 0.012), T.CREAM, Kit.PAINT, 0.5)
		k.box(Vector3(b[3] * 0.12, b[4] * 0.55 + 0.08, b[5] * 0.5 + 0.006), Vector3(0.18, 0.05, 0.012), T.CREAM, Kit.PAINT, 0.5)
		for dx: float in [-0.32, 0.32]:
			k.box(Vector3(dx * b[3], 0.05, 0), Vector3(0.14, 0.10, b[5] + 0.14), T.OAK, Kit.WOOD, 0.7)
		k.pop()
	k.lathe(Vector3(5.35, 1.36, -3.42), [Vector2(0.10, 0), Vector2(0.14, 0.03), Vector2(0.10, 0.06), Vector2(0.07, 0.03), Vector2(0.10, 0)], "7a4a3c", Kit.STEEL, 0.6, Kit.turn(0.3, PI / 2), 12)
	# Boats lay on the far side of the sea wall, so the bollards stand on top of it
	for bx: float in [4.35, 6.05]:
		k.lathe(Vector3(bx, ROAD + 2.98, WALL_Z + 0.05), [Vector2(0.24, 0), Vector2(0.24, 0.06), Vector2(0.15, 0.12), Vector2(0.14, 0.40), Vector2(0.25, 0.48), Vector2(0.24, 0.58), Vector2(0.10, 0.64), Vector2(0, 0.64)], "3d4356", Kit.PAINT, 0.22, Kit.turn(0, 0, k.r(-0.05, 0.05)), 14)
	# Anchor against the sea wall, chain at its foot
	k.push(Transform3D(Kit.turn(0.12, -0.20, 0.10), Vector3(4.95, 0.0, -4.95)))
	k.rod(Vector3(0, 0.15, 0), Vector3(0, 2.15, 0), 0.09, "5a525e", Kit.STEEL, 0.8, 8)
	k.rod(Vector3(-0.55, 1.88, 0), Vector3(0.55, 1.88, 0), 0.06, "5a525e", Kit.STEEL, 0.8, 7)
	k.lathe(Vector3(0, 2.28, -0.03), [Vector2(0.11, 0), Vector2(0.15, 0.03), Vector2(0.11, 0.06), Vector2(0.08, 0.03), Vector2(0.11, 0)], "5a525e", Kit.STEEL, 0.6, Kit.turn(0, PI / 2), 12)
	for s: float in [-1.0, 1.0]:
		var p := Vector3(0, 0.15, 0)
		for i in range(1, 6):
			var a := i / 5.0 * 1.25
			var q := Vector3(s * sin(a) * 0.86, 0.15 + 0.62 * (1.0 - cos(a)), 0)
			k.beam(p, q, 0.13, 0.13, "5a525e", Kit.STEEL, 0.8)
			p = q
		k.box(p + Vector3(-s * 0.06, 0.06, 0), Vector3(0.10, 0.34, 0.30), "5a525e", Kit.STEEL, 0.8, Kit.turn(0, 0, -s * 0.7))
	k.pop()
	for i in 22:
		var a := i * 0.62
		var rr := 0.12 + i * 0.016
		k.box(Vector3(5.75 + sin(a) * rr, 0.07 + 0.05 * (i % 2), -4.75 + cos(a) * rr), Vector3(0.15, 0.06, 0.08), "7a4a3c", Kit.STEEL, 0.8, Kit.turn(a + PI / 2))


func pole(k: Kit) -> void:
	var x := 11.25
	k.rod(Vector3(x, ROAD, 1.6), Vector3(x + 0.12, 8.3, 1.5), 0.15, "5a3a38", Kit.WOOD, 0.5, 9)
	for y: float in [7.5, 6.7]:
		k.box(Vector3(x + 0.1, y, 1.62), Vector3(2.3, 0.15, 0.15), "5f4240", Kit.WOOD, 0.6, Kit.turn(0, 0, 0.03))
		for dx: float in [-1.0, -0.5, 0.6, 1.05]:
			k.lathe(Vector3(x + 0.1 + dx, y + 0.09 + dx * 0.03, 1.62), [Vector2(0.05, 0), Vector2(0.09, 0.05), Vector2(0.06, 0.10), Vector2(0.09, 0.15), Vector2(0.03, 0.22)], "8fb0a6", Kit.PAINT, 0.1, Basis.IDENTITY, 9)
	k.box(Vector3(x - 0.02, 4.9, 1.86), Vector3(0.56, 0.86, 0.46), "6e7c84", Kit.PAINT, 0.8)
	for i in 4:
		k.box(Vector3(x - 0.02, 4.62 + i * 0.18, 2.10), Vector3(0.50, 0.05, 0.05), "56626c", Kit.PAINT, 0.5)
	var mast := Garage.HOUSE * Vector3(-2.80, 8.05, -2.8)
	k.cable(Vector3(x - 0.9, 7.68, 1.62), mast, 0.95, 0.035, "2c2430", 26, Kit.RUBBER, 0.16)
	k.cable(Vector3(x - 0.4, 7.70, 1.62), mast + Vector3(-0.3, -0.25, 0), 1.25, 0.035, "2c2430", 26, Kit.RUBBER, 0.20)
	k.cable(Vector3(x - 0.9, 6.85, 1.62), Garage.HOUSE * Vector3(4.6, 6.0, -0.1), 0.55, 0.03, "2c2430", 14, Kit.RUBBER, 0.12)
	for dx: float in [-0.9, -0.4, 0.7, 1.15]:
		k.cable(Vector3(x + dx, 7.7, 1.62), Vector3(x + dx + 9.0, 7.9, 2.0), 1.3, 0.035, "2c2430", 12, Kit.RUBBER, 0.14)
	k.cable(mast, Vector3(-16.0, 9.6, -3.5), 0.8, 0.035, "2c2430", 20, Kit.RUBBER, 0.16)
	# Posters gone pale, one corner loose
	k.flex = func(p: Vector3) -> float: return Kit.HUNG + clampf((1.5 - p.y) * 0.16, 0.0, 0.1)
	k.box(Vector3(x - 0.02, 1.35, 1.74), Vector3(0.30, 0.42, 0.02), "e6d5ae", Kit.CLOTH, 0.4, Kit.turn(0, 0, 0.05))
	k.box(Vector3(x + 0.03, 0.95, 1.74), Vector3(0.26, 0.32, 0.02), "b86a4a", Kit.CLOTH, 0.4, Kit.turn(0, 0, -0.04))


func near(k: Kit) -> void:
	# South side roofs, half in shade, cut by the frame
	k.push(Transform3D(Kit.turn(-0.10), Vector3(-10.6, ROAD, 8.6)))
	k.box(Vector3(0, 1.2, 0.4), Vector3(6.6, 2.4, 3.4), "6b4a42", Kit.WOOD, 0.6)
	var v := Vector3(0, 1.15, -2.7)
	for i in 8:
		k.fluted(Vector3(-3.7 + i * 0.94, 2.35, 1.5), Vector3(0.98, k.r(-0.02, 0.02), 0), v, k.pick([T.TEAL, "7b4038", T.RUST, "5f6f78"]), k.r(0.4, 0.85))
	k.beam(Vector3(-3.8, 3.56, -1.22), Vector3(3.9, 3.56, -1.22), 0.30, 0.10, "7b4038", Kit.PAINT, 0.8)
	k.quad(Vector3(3.8, 3.5, -1.2), Vector3(-3.7, 3.5, -1.2), Vector3(-3.7, 2.4, -2.6), Vector3(3.8, 2.4, -2.6), "7b4038", Kit.PAINT, 0.4)
	k.rod(Vector3(2.0, 2.9, -0.2), Vector3(2.0, 4.5, -0.2), 0.17, T.IRON, Kit.STEEL, 0.7, 12)
	k.lathe(Vector3(2.0, 4.4, -0.2), [Vector2(0.22, 0), Vector2(0.22, 0.12), Vector2(0.30, 0.16), Vector2(0.0, 0.36)], "7b4038", Kit.PAINT, 0.7, Basis.IDENTITY, 12)
	for i in 3:
		k.tyre(Vector3(-0.4 + i * 1.0, 3.2 - i * 0.05, 0.1), 0.42, 0.24, Kit.turn(0, 0.40))
	k.pop()
	# Toll island stump with worn chevrons
	k.push(Transform3D(Kit.turn(0.05), Vector3(7.6, ROAD, 5.4)))
	k.box(Vector3(0, 0.20, 0), Vector3(3.4, 0.40, 0.9), "8f8a90", Kit.STONE, 0.7)
	for i in 6:
		k.box(Vector3(-1.45 + i * 0.58, 0.21, 0.455), Vector3(0.28, 0.36, 0.02), T.OCHRE, Kit.PAINT, 0.9)
	k.box(Vector3(-1.2, 0.95, 0), Vector3(0.44, 1.1, 0.44), "7f8a99", Kit.STONE, 0.7)
	k.box(Vector3(-1.2, 1.56, 0), Vector3(0.56, 0.14, 0.56), "98a0ab", Kit.STONE, 0.7)
	k.beam(Vector3(-1.05, 1.25, 0.26), Vector3(1.75, 0.62, 0.30), 0.09, 0.13, T.CREAM, Kit.PAINT, 0.8)
	for i in 4:
		k.beam(Vector3(-0.7 + i * 0.7, 1.17 - i * 0.157, 0.265), Vector3(-0.38 + i * 0.7, 1.10 - i * 0.157, 0.268), 0.10, 0.14, T.RUST, Kit.PAINT, 0.8)
	k.pop()


func growth(k: Kit) -> void:
	# Sand banked in the corners the wind cannot sweep
	for d in [[-12.8, 0.0, -5.0, 3.2, 1.2, 0.42], [5.6, 0.0, -3.4, 2.2, 1.6, 0.34], [-9.5, ROAD, EDGE + 0.45, 3.4, 0.9, 0.34], [4.4, ROAD, EDGE + 0.42, 2.6, 0.9, 0.30], [10.9, ROAD, -4.7, 2.0, 1.6, 0.46], [6.9, ROAD, -4.9, 1.5, 1.2, 0.42], [-6.9, 0.0, 1.25, 1.2, 0.8, 0.12]]:
		var f := func(u: float, v: float) -> Vector3:
			var x := (u - 0.5) * 2.0
			var z := (0.5 - v) * 2.0
			var h := maxf(0.0, 1.0 - x * x - z * z)
			return Vector3(float(d[0]) + x * float(d[3]) * 0.5, float(d[1]) - 0.02 + float(d[5]) * h * h * (1.0 + 0.2 * sin(x * 7.0 + z * 3.0)), float(d[2]) + z * float(d[4]) * 0.5)
		k.skin(f, 12, 10, Vector2(d[3], d[4]), "d9a77e", Kit.SALT, 0.2)
	# Salt-tolerant scrub: straw, ash green, a little plum
	var spots := []
	for i in 26:
		spots.append(Vector3(k.r(-13.5, 6.4), 0.0, k.r(-5.4, -4.9)))
	for i in 34:
		spots.append(Vector3(k.r(-13.5, 11.8), ROAD, EDGE + k.r(0.05, 0.4)))
	for i in 34:
		spots.append(Vector3(pow(k.rng.randf(), 0.6) * 1.6 * (1 if i % 2 else -1) + 8.8 + (1.9 if i % 2 else -1.4), ROAD, k.r(-5.6, 0.8)))
	for i in 12:
		spots.append(Vector3(k.r(5.8, 11.6), ROAD, k.r(4.6, 6.4)))
	for i in 8:
		spots.append(Vector3(k.r(-13.4, -10.6), 0.0, k.r(0.5, 0.9)))
	for p: Vector3 in spots:
		if p.z > EDGE and ((p.x > RAMP.x - 0.4 and p.x < RAMP.y + 0.4) or (p.x > -4.1 and p.x < -2.0)):
			continue
		if p.z < 1.0 and p.x > 7.6 and p.x < 9.7:
			continue
		var big := k.r(0.5, 1.0)
		var root := p.y
		k.flex = func(q: Vector3) -> float: return Kit.ROOTED + clampf((q.y - root) * 0.75, 0.0, 0.8)
		var kind := k.rng.randi() % 5
		var tones: Array = [["c8a660", "e0c07a", "a98850"], ["8f9a6a", "a9b27a", "727f5c"], ["c8a660", "d8b46a", "9a7f50"], ["8a5a68", "a56f72", "6f4a5c"], ["9aa07a", "b6b184", "7b8564"]][kind]
		for i in 9 + int(big * 7.0):
			var a := k.r(0, TAU)
			var h := big * k.r(0.28, 0.72)
			var out := Vector3(sin(a), 0, cos(a) * 0.7) * k.r(0.05, 0.34) * big
			var b := p + out * 0.3
			var tip := b + out + Vector3(0, h, 0)
			var side := Vector3(0.020, 0, 0)
			var c: String = tones[k.rng.randi() % 3]
			k.quad(b - side, b + side, tip + side * 0.6, tip - side * 0.6, c, Kit.CLOTH, 0.0)


func pennant(k: Kit) -> void:
	# A torn signal pennant on the wheelhouse mast. Drawn standing out, let down by the wind when it drops
	var f := func(u: float, v: float) -> Vector3:
		u = 1.0 - u
		return Vector3(-u * 1.5, (v - 0.5) * 0.62 * (1.0 - 0.55 * u) - 0.10 * u * u + 0.05 * sin(u * 8.0), 0.08 * sin(u * 7.0))
	k.flex = func(p: Vector3) -> float: return Kit.HUNG + 0.20 * clampf(-p.x / 1.5, 0.0, 1.0)
	k.skin(f, 14, 4, Vector2(1.5, 0.6), "c4502f", Kit.CLOTH, 0.3, func(u: float, _v: float) -> Color: return Color("efdcb0") if u > 0.38 and u < 0.64 else Color("c4502f"))


func signals(k: Kit) -> void:
	# The tug's signal flags, strung from the derrick to the mast. A gust can be seen running along them
	var a := Vector3(-8.25, 8.02, -0.78)
	var b := Garage.HOUSE * Vector3(-3.65, 7.95, -2.83)
	var line := func(t: float) -> Vector3: return a.lerp(b, t) - Vector3(0, 4.0 * 0.32 * t * (1.0 - t), 0)
	var tall := 0.50
	k.flex = func(p: Vector3) -> float:
		var t := clampf((p.x - a.x) / (b.x - a.x), 0.0, 1.0)
		return Kit.HUNG + 0.16 * t * (1.0 - t) + clampf((line.call(t).y - p.y) * 0.62, 0.0, 0.4)
	k.cable(a, b, 0.32, 0.03, "2c2430", 20)
	var inks := [["c4502f", "efdcb0"], ["35767a", "efdcb0"], ["e0b050", "2f4a5c"], ["efdcb0", "c4502f"], ["2f4a5c", "efdcb0"], ["c4502f", "e0b050"], ["35767a", "e0b050"]]
	for i in 7:
		var t0 := 0.08 + i * 0.123
		var t1 := t0 + 0.092
		var kind := i % 4
		var f := func(u: float, v: float) -> Vector3: return line.call(lerpf(t0, t1, u)) - Vector3(0, (1.0 - v) * tall + 0.02, 0)
		k.skin(f, 8, 8, Vector2(0.45, tall), "ffffff", Kit.CLOTH, 0.2, func(u: float, v: float) -> Color:
			var on: bool = [absf(u - 0.5) < 0.17, absf(u - 0.5) + absf(v - 0.5) < 0.36, v < 0.5, maxf(absf(u - 0.5), absf(v - 0.5)) < 0.22][kind]
			return Color(inks[i][1 if on else 0]))
