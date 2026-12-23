extends RefCounted
## Greystone Garage. A weigh house of grey stone and brick on the left, a boat shed on the right,
## and the wheelhouse of the tug that Mack's father ran, set on the weigh house roof.
const Kit = preload("res://world/scenic/mesh.gd")
const T = preload("res://world/scenic/tones.gd")
const Walls = preload("res://world/scenic/walls.gd")
const Ground = preload("plan.gd")
const Motor = preload("res://actors/pickup/motor.gd")
const HOUSE := Ground.HOUSE
const HEAD := 4.3      # clear height of the bay
const BAY := Vector2(-1.9, 3.15)
const DEEP := 2.6
const EAVE := Vector3(0, 4.80, 0.55)
const RIDGE := Vector3(0, 6.42, -2.75)
const DECK := 3.95
const HOOK := Vector3(2.62, HEAD - 0.42, 1.35)   # chain hoist on the beam
const LOOSE := 3.246                             # the roof sheet that lost its nails

var on_crate := Vector2i.ZERO
var lamps: Array = []
var signs: Array = []
var box_top: MeshInstance3D      # what stands on the crate beside the bay, until Mack needs the room
var motor: MeshInstance3D        # and what he needs it for


func build(root: Node3D, mat: Material, wind) -> void:
	for part in ["fallen_wing", "weigh_house", "wheelhouse", "bay", "bench", "roof", "ruin", "front", "hangings"]:
		var k := Kit.new(hash(part) % 9973)
		k.at = HOUSE
		call(part, k)
		if part == "front":
			box_top = k.cut(on_crate, Vector3.ZERO).bake(root, "box_top", mat)
		k.bake(root, part, mat)
	motor = Motor.build(root, mat, HOUSE * Transform3D(Kit.turn(0.2), Vector3(-2.35, 0.61, 1.55)))
	motor.hide()
	moving(root, mat, wind)


## What the wind can shift: the boat's screw, one loose roof sheet, the chain hoist, the lamps in the bay, the wind cups on the mast.
func moving(root: Node3D, mat: Material, wind) -> void:
	var on := func(p: Vector3, b := Basis.IDENTITY) -> Transform3D: return HOUSE * Transform3D(b, p)
	wind.spin(wind.part(root, mat, "screw", on.call(Vector3(-2.15, 4.95, 0.95)), func(k: Kit) -> void: propeller(k, Vector3.ZERO, 0.72, 0.3)), Kit.turn(0, PI / 2 - 0.05).y, 3.4, 0.55)
	var v := RIDGE - EAVE
	var n := Vector3(0, -v.z, v.y).normalized()
	var sheet: Node3D = wind.part(root, mat, "loose_sheet", on.call(EAVE + Vector3(LOOSE, 0, 0) + v * 0.50 + n * 0.06, Basis(Vector3.RIGHT, v.normalized(), n)), func(k: Kit) -> void:
		k.fluted(Vector3(0, -0.53 * v.length(), 0), Vector3(0.81, 0, 0), Vector3(0, 0.53 * v.length(), 0), "a43f2b", 0.5, 0.05))
	wind.flap(sheet, Vector3.LEFT, 0.30)
	wind.hang(wind.part(root, mat, "hoist", on.call(HOOK), func(k: Kit) -> void:
		for i in 11:
			k.box(Vector3(0.03 if i % 2 else -0.03, -0.36 - i * 0.085, 0), Vector3(0.05, 0.075, 0.05), "b99768", Kit.STEEL, 0.2)
		engine(k, Vector3(0, -1.86, 0), 0.35)), 2.2, 0.05)
	wind.hang(wind.part(root, mat, "hand_chain", on.call(HOOK + Vector3(0.26, -0.06, 0.1)), func(k: Kit) -> void:
		for i in 14:
			k.box(Vector3(0.02 if i % 2 else 0.0, -0.06 - i * 0.12, 0), Vector3(0.03, 0.07, 0.03), "a88659", Kit.STEEL, 0.1)), 1.4, 0.32)
	for p in [[Vector3(-0.55, 3.05, -0.75), Vector3(-0.45, 2.45, -0.55), "ffb765", 5.2, 5.0, true], [Vector3(1.75, 3.15, -1.55), Vector3(1.7, 2.4, -1.3), "ffab58", 3.4, 4.0, false]]:
		var drop: float = HEAD - p[0].y
		var lamp: Node3D = wind.part(root, mat, "pendant", on.call(Vector3(p[0].x, HEAD, p[0].z)), func(k: Kit) -> void:
			# Green enamel
			var o := Vector3(0, -drop, 0)
			k.beam(o + Vector3(0, 0.3, 0), Vector3.ZERO, 0.025, 0.025, T.DARK, Kit.RUBBER)
			k.lathe(o, [Vector2(0.36, 0), Vector2(0.30, 0.10), Vector2(0.12, 0.22), Vector2(0.06, 0.34), Vector2(0, 0.34)], "3f8f6e", Kit.PAINT, 0.35, Basis.IDENTITY, 16)
			k.lathe(o + Vector3(0, -0.05, 0), [Vector2(0, -0.05), Vector2(0.10, 0.0), Vector2(0.08, 0.08)], "ffe6a8", Kit.GLOW, 0, Basis.IDENTITY, 10))
		wind.hang(lamp, drop, 0.13)
		lamps.append([p[1], p[2], p[3], p[4], p[5], lamp])
	wind.spin(wind.part(root, mat, "wind_cups", on.call(Vector3(-3.73, 9.12, -2.82)), func(k: Kit) -> void:
		k.rod(Vector3(0, -0.10, 0), Vector3(0, 0.16, 0), 0.03, T.IRON, Kit.STEEL)
		for i in 3:
			var a := TAU * i / 3.0
			var end := Vector3(sin(a), 0, cos(a)) * 0.24 + Vector3(0, 0.12, 0)
			k.beam(Vector3(0, 0.12, 0), end, 0.03, 0.03, T.IRON, Kit.STEEL)
			k.lathe(end, [Vector2(0, -0.05), Vector2(0.055, -0.03), Vector2(0.07, 0.04)], "8a7f86", Kit.STEEL, 0.1, Kit.turn(a, 0, PI / 2), 8)), Vector3.UP, 16.0, 0.7)


func weigh_house(k: Kit) -> void:
	var holes := [Rect2(0.52, 1.28, 1.85, 1.42), Rect2(2.72, 0.0, 1.02, 2.72)]
	k.push(Transform3D(Basis.IDENTITY, Vector3(-6.1, 0, 0.6)))
	Walls.masonry(k, 4.05, 3.72, holes, 1.08, 0.78)
	Walls.window(k, 0.52, 1.28, 1.85, 1.42, 4, 2, T.DEEP)
	# What stands on the sill inside
	for i in 6:
		var h := k.r(0.14, 0.42)
		k.box(Vector3(0.74 + i * 0.29, 1.32 + h * 0.5, -0.15), Vector3(0.15, h, 0.05), k.pick(["5c3430", "7a4630", "41303a", "8c5a34"]), Kit.PAINT, 0.1)
	# The door came off a boat too: teal boards, a brass porthole, a coaming to step over
	k.box(Vector3(3.23, 1.36, -0.24), Vector3(1.0, 2.7, 0.08), T.DEEP, Kit.PAINT, 0.2)
	for i in 5:
		k.box(Vector3(2.83 + i * 0.2, 1.38, -0.18), Vector3(0.182, 2.58, 0.06), Color(T.TEAL).lerp(Color(T.DEEP), k.r(0.0, 0.35)), Kit.WOOD, 0.6)
	for y: float in [0.55, 2.35]:
		k.box(Vector3(3.23, y, -0.135), Vector3(0.94, 0.13, 0.04), T.DEEP, Kit.STEEL, 0.3)
	k.lathe(Vector3(3.23, 1.85, -0.14), [Vector2(0.27, 0), Vector2(0.27, 0.07), Vector2(0.19, 0.07)], T.BRASS, Kit.BRONZE, 0.3, Kit.turn(0, PI / 2), 16)
	k.lathe(Vector3(3.23, 1.85, -0.13), [Vector2(0.20, 0.02), Vector2(0, 0.02)], "ffc977", Kit.PANE, 0, Kit.turn(0, PI / 2), 16)
	k.box(Vector3(3.62, 1.22, -0.10), Vector3(0.06, 0.26, 0.09), T.BRASS, Kit.BRONZE, 0.2)
	k.box(Vector3(3.23, 0.07, 0.05), Vector3(1.24, 0.14, 0.46), T.STONE[1], Kit.STONE, 0.5)
	for x: float in [2.68, 3.78]:
		k.box(Vector3(x, 1.4, -0.02), Vector3(0.12, 2.8, 0.26), T.OAK, Kit.WOOD, 0.5)
	k.box(Vector3(3.23, 2.86, 0.01), Vector3(1.36, 0.20, 0.32), T.OAK, Kit.WOOD, 0.5)
	# Cornice and the deck above
	k.box(Vector3(2.03, 3.78, -0.02), Vector3(4.3, 0.16, 0.52), T.STONE[3], Kit.STONE, 0.6)
	for i in 6:
		k.box(Vector3(0.36 + i * 0.72, 3.90, -0.02), Vector3(0.70, 0.12, 0.60), k.pick(T.STONE), Kit.STONE, 0.6)
	k.pop()
	# Long side, full in the low sun
	k.push(Transform3D(Kit.turn(-PI / 2), Vector3(-6.1, 0, -4.1)))
	Walls.masonry(k, 4.7, 3.72, [Rect2(1.7, 1.5, 0.95, 1.0)], 1.08, 0.66)
	Walls.window(k, 1.7, 1.5, 0.95, 1.0, 2, 2, T.DEEP)
	k.box(Vector3(2.35, 3.80, -0.02), Vector3(4.8, 0.16, 0.5), T.STONE[3], Kit.STONE, 0.6)
	k.pop()
	# Deck boards laid across
	for i in 17:
		k.box(Vector3(-6.0 + i * 0.245, DECK, -1.75), Vector3(0.235, 0.09, 4.7), Color(T.PALE_OAK).lerp(Color("7d6a66"), k.r(0.1, 0.8)), Kit.WOOD, 0.8)


func fallen_wing(k: Kit) -> void:
	# The other half of the weigh house. It came down in the same storm that took the harbour cranes.
	k.at = Transform3D(Kit.turn(-0.50), Vector3(-10.75, -0.05, -4.75))
	var w := 4.3
	var top := func(x: float) -> float:
		return 1.7 + 4.5 * smoothstep(0.7, 3.4, x) + 0.32 * sin(x * 4.3) - 0.5 * smoothstep(3.9, 4.3, x)
	var open := func(x: float, y: float) -> bool:
		for h in [[2.55, 3.70, 1.25, 2.85], [2.70, 3.62, 3.75, 4.95], [0.95, 1.75, 1.15, 9.0]]:
			var arch := 0.0 if h[3] > 8.0 else 0.22 * sin(PI * clampf((x - h[0]) / (h[1] - h[0]), 0.0, 1.0))
			if x > h[0] and x < h[1] and y > h[2] and y < h[3] + arch:
				return true
		return false
	k.push(Transform3D(Basis.IDENTITY, Vector3(0, 0, 0)))
	k.ashlar(w, func(_x: float) -> float: return 1.05, 0.46, T.STONE, 0.37, 0.5, 1.0)
	k.pop()
	k.push(Transform3D(Basis.IDENTITY, Vector3(0, 1.1, 0)))
	k.brickwork(w, func(x: float) -> float: return top.call(x) - 1.1, 0.40, T.BRICK, func(x: float, y: float) -> bool: return open.call(x, y + 1.1))
	k.pop()
	# Grey concrete frame: posts, two floor beams, one of them hanging
	for p in [[0.12, 2.3], [2.18, 4.75], [4.12, 6.0]]:
		k.box(Vector3(p[0], p[1] * 0.5, 0.05), Vector3(0.40, p[1], 0.54), "a59c98", Kit.STONE, 0.7)
		k.box(Vector3(p[0] - 0.12, p[1] * 0.5, 0.33), Vector3(0.10, p[1] - 0.2, 0.03), "c9bba9", Kit.STONE, 0.5)
		for i in 3:
			var b := Vector3(p[0] - 0.12 + i * 0.12, p[1] - 0.05, 0.02)
			var bend := Vector3(k.r(-0.10, 0.10), k.r(0.18, 0.34), 0)
			k.beam(b, b + bend, 0.035, 0.035, "7a3f2e", Kit.STEEL, 0.9)
			k.beam(b + bend, b + bend + Vector3(k.r(-0.26, 0.20), k.r(0.10, 0.30), 0.04), 0.035, 0.035, "7a3f2e", Kit.STEEL, 0.9)
	k.box(Vector3(3.15, 3.42, 0.06), Vector3(2.3, 0.34, 0.60), "a59c98", Kit.STONE, 0.7)
	k.box(Vector3(3.15, 3.58, 0.10), Vector3(2.36, 0.07, 0.66), "cdbfad", Kit.STONE, 0.6)
	k.box(Vector3(1.30, 3.02, 0.06), Vector3(1.65, 0.30, 0.52), "a59c98", Kit.STONE, 0.7, Kit.turn(0, 0, 0.34))
	k.box(Vector3(3.12, 1.20, 0.10), Vector3(1.40, 0.14, 0.62), T.STONE[3], Kit.STONE, 0.6)
	# Limewash and a band of old harbour blue
	for r: Rect2 in Walls.around(1.9, 4.3, 1.1, 3.3, [Rect2(2.45, 1.0, 1.35, 2.2)]) + Walls.around(2.4, 4.3, 3.7, 5.0, [Rect2(2.6, 3.6, 1.12, 1.7)]):
		var a := r.position
		var b := r.end
		k.quad(Vector3(a.x, a.y, 0.235), Vector3(b.x, a.y, 0.235), Vector3(b.x, b.y, 0.235), Vector3(a.x, b.y, 0.235), T.LIME if a.y < 3.5 else "8fb0ac", Kit.PLASTER, 0.80, 4.0)
	# What is left of the frames
	k.box(Vector3(3.16, 4.36, -0.02), Vector3(0.05, 1.3, 0.07), T.DEEP, Kit.PAINT, 0.9)
	k.box(Vector3(3.40, 4.42, -0.02), Vector3(0.5, 0.05, 0.07), T.DEEP, Kit.PAINT, 0.9, Kit.turn(0, 0, -0.12))
	k.box(Vector3(3.12, 2.10, -0.02), Vector3(0.05, 1.6, 0.07), T.DEEP, Kit.PAINT, 0.9)
	# Rubble at the foot
	for i in 34:
		var s := k.r(0.12, 0.42)
		k.box(Vector3(k.r(-0.3, 2.6), s * 0.26, k.r(0.3, 1.3)), Vector3(s, s * 0.55, s * 0.7), k.pick(["a94f38", "95463a", "a59c98", "8b95a3", "c67a50"]), Kit.STONE if i % 2 else Kit.BRICK, 0.6, Kit.turn(k.r(-1.5, 1.5), k.r(-0.3, 0.3), k.r(-0.4, 0.4)))


func wheelhouse(k: Kit) -> void:
	k.push(Transform3D(Kit.turn(0.02, 0, 0.018), Vector3(-4.25, DECK + 0.05, -2.05)))
	var w := 1.62
	var d := 1.32
	# Bow-shaped front: three flats
	var plan := [Vector2(-w, -d), Vector2(-w, d * 0.62), Vector2(-w * 0.58, d), Vector2(w * 0.58, d), Vector2(w, d * 0.62), Vector2(w, -d)]
	for i in plan.size() - 1:
		var a := Vector3(plan[i].x, 0, plan[i].y)
		var b := Vector3(plan[i + 1].x, 0, plan[i + 1].y)
		var n := (b - a).cross(Vector3.UP).normalized() * -1.0
		if n.dot(a + b) < 0.0:
			n = -n
		var len := (b - a).length()
		var rake := n * 0.13
		var up := Vector3.UP
		k.quad(a, b, b + up * 0.24, a + up * 0.24, T.RUST, Kit.PAINT, 0.7)
		k.quad(a + up * 0.24, b + up * 0.24, b + up * 1.10, a + up * 1.10, T.CREAM, Kit.PAINT, 0.62)
		k.quad(a + up * 1.10, b + up * 1.10, b + up * 1.98 + rake, a + up * 1.98 + rake, "ffc774", Kit.PANE)
		k.quad(a + up * 1.98 + rake, b + up * 1.98 + rake, b + up * 2.22 + rake, a + up * 2.22 + rake, T.CREAM, Kit.PAINT, 0.55)
		var panes := maxi(1, roundi(len / 0.62))
		for j in panes + 1:
			var p := a.lerp(b, float(j) / panes)
			k.beam(p + up * 1.08 + n * 0.02, p + up * 2.0 + rake + n * 0.02, 0.085, 0.07, T.CREAM, Kit.PAINT, 0.5)
		k.beam(a + up * 1.10 + n * 0.05, b + up * 1.10 + n * 0.05, 0.07, 0.10, T.OAK, Kit.WOOD, 0.4)
		k.beam(a + up * 0.30 + n * 0.03, b + up * 0.30 + n * 0.03, 0.05, 0.05, T.DEEP, Kit.PAINT, 0.3)
		k.beam(a + up * 0.92 + n * 0.03, b + up * 0.92 + n * 0.03, 0.03, 0.09, T.TEAL, Kit.PAINT, 0.6)
		var rivets := int(len / 0.17)
		for j in rivets:
			var p := a.lerp(b, (j + 0.5) / rivets)
			k.box(p + up * 0.42 + n * 0.02, Vector3(0.035, 0.035, 0.035), Color(T.CREAM).lightened(0.2), Kit.PAINT, 0.0)
	# Someone lives here: curtain, mug, an oil lamp on the chart table
	k.box(Vector3(-0.75, 1.5, d - 0.10), Vector3(0.26, 0.8, 0.02), "a8432f", Kit.CLOTH, 0.2)
	k.box(Vector3(0.72, 1.5, d - 0.10), Vector3(0.26, 0.8, 0.02), "a8432f", Kit.CLOTH, 0.2)
	k.box(Vector3(0.05, 1.22, d - 0.12), Vector3(0.34, 0.2, 0.02), "6b3b30", Kit.PAINT, 0.1)
	# Cap with a sun visor, then the monkey island
	var cap := []
	for p: Vector2 in plan:
		cap.append(Vector2(p.x * 1.16, p.y * 1.15 + (0.10 if p.y > 0 else 0.0)))
	for lay in [[2.20, 2.34, T.RUST, 0.8], [2.34, 2.42, T.CREAM, 0.5]]:
		for i in cap.size():
			var a: Vector2 = cap[i]
			var b: Vector2 = cap[(i + 1) % cap.size()]
			k.quad(Vector3(a.x, lay[0], a.y), Vector3(b.x, lay[0], b.y), Vector3(b.x, lay[1], b.y), Vector3(a.x, lay[1], a.y), lay[2], Kit.PAINT, lay[3])
	for i in 6:
		var z0 := -d * 1.15 + i * 0.50
		var wide := 1.88 if i < 5 else 1.5
		k.box(Vector3(0, 2.43, z0 + 0.24), Vector3(wide * 2.0 - 0.06, 0.05, 0.485), Color(T.CREAM).lerp(Color(T.RUST), [0.0, 0.05, 0.75, 0.0, 0.1, 0.0][i]), Kit.PAINT, 0.62)
	# Mast, cross-tree, lamp, little wind charger
	k.rod(Vector3(0.55, 2.4, -0.75), Vector3(0.60, 5.05, -0.78), 0.065, T.CREAM, Kit.PAINT, 0.6, 8)
	k.rod(Vector3(-0.35, 4.05, -0.76), Vector3(1.5, 4.12, -0.76), 0.035, T.OAK, Kit.WOOD, 0.3, 6)
	for x: float in [-0.3, 1.45]:
		k.beam(Vector3(x, 4.08, -0.76), Vector3(x * 1.35 + 0.1, 2.45, 0.35), 0.022, 0.022, T.DARK, Kit.RUBBER)
	k.rod(Vector3(0.2, 2.45, -0.76), Vector3(0.58, 3.5, -0.76), 0.03, T.IRON, Kit.STEEL)
	k.lathe(Vector3(0.60, 3.28, -0.62), [Vector2(0.09, 0), Vector2(0.11, 0.05), Vector2(0.10, 0.24), Vector2(0.12, 0.27), Vector2(0.03, 0.36)], "ff9a50", Kit.GLOW, 0, Basis.IDENTITY, 10, [T.IRON, "ffb060", T.IRON, T.IRON])
	k.lathe(Vector3(-0.95, 2.45, 0.35), [Vector2(0.05, 0), Vector2(0.05, 0.3), Vector2(0, 0.3)], T.IRON, Kit.STEEL, 0.3, Basis.IDENTITY, 8)
	k.lathe(Vector3(-0.95, 2.92, 0.22), [Vector2(0, 0), Vector2(0.15, 0.03), Vector2(0.23, 0.16), Vector2(0.23, 0.36), Vector2(0.19, 0.36)], T.BRASS, Kit.BRONZE, 0.25, Kit.turn(0.35, PI / 2 - 0.1), 14)
	k.lathe(Vector3(-0.95, 2.92, 0.22), [Vector2(0.20, 0.33), Vector2(0, 0.33)], "ffe2a0", Kit.PANE, 0, Kit.turn(0.35, PI / 2 - 0.1), 14)
	# Stove pipe with a storm hat
	k.rod(Vector3(-1.25, 2.4, -0.75), Vector3(-1.25, 3.55, -0.75), 0.12, T.IRON, Kit.STEEL, 0.6, 10)
	k.lathe(Vector3(-1.25, 3.50, -0.75), [Vector2(0.16, 0), Vector2(0.16, 0.07), Vector2(0.24, 0.14), Vector2(0.0, 0.30)], T.RUST, Kit.PAINT, 0.7, Basis.IDENTITY, 10)
	k.pop()
	# Ship's rail round the deck, lifebuoy, ladder down to the bay roof
	var rail := [Vector3(-6.0, DECK, -0.55), Vector3(-6.0, DECK, 0.55), Vector3(-2.15, DECK, 0.55)]
	for i in 2:
		for y: float in [0.48, 0.92]:
			k.rod(rail[i] + Vector3(0, y, 0), rail[i + 1] + Vector3(0, y - (0.05 if i == 1 and y > 0.9 else 0.0), 0), 0.032, T.CREAM, Kit.PAINT, 0.7, 6)
	for x: float in [-6.0, -5.05, -4.1, -3.12, -2.18]:
		k.rod(Vector3(x, DECK, 0.55), Vector3(x + 0.01, DECK + 0.98, 0.55), 0.042, T.CREAM, Kit.PAINT, 0.8, 6)
	k.rod(Vector3(-6.0, DECK, -0.5), Vector3(-6.0, DECK + 0.95, -0.5), 0.042, T.CREAM, Kit.PAINT, 0.8, 6)
	var ring := Kit.turn(0.0, PI / 2 + 0.06, 0.1)
	for i in 8:
		var a0 := TAU * i / 8.0
		var f := func(u: float, v: float) -> Vector3:
			var a := a0 + u * TAU / 8.0
			var b := v * TAU
			return Vector3(-4.58, DECK + 0.50, 0.64) + ring * Vector3(sin(a) * (0.30 + 0.085 * cos(b)), 0.085 * sin(b), cos(a) * (0.30 + 0.085 * cos(b)))
		k.skin(f, 3, 8, Vector2(0.24, 0.5), "c24a2f" if i % 2 else "f0e2c0", Kit.PAINT, 0.35)
	# Planter tubs on the deck
	for p in [Vector3(-5.55, DECK + 0.05, 0.1), Vector3(-2.75, DECK + 0.05, 0.05)]:
		k.lathe(p, [Vector2(0.15, 0), Vector2(0.21, 0.30), Vector2(0.18, 0.30), Vector2(0, 0.27)], T.RUST, Kit.PAINT, 0.7, Basis.IDENTITY, 12)
		k.flex = func(q: Vector3) -> float: return Kit.ROOTED + clampf((q.y - DECK - 0.35) * 0.5, 0.0, 0.3)
		for i in 9:
			var a := k.r(0, TAU)
			var tip := Vector3(sin(a) * 0.16, k.r(0.35, 0.62), cos(a) * 0.12)
			k.beam(p + Vector3(sin(a) * 0.05, 0.25, 0), p + Vector3(0, 0.25, 0) + tip, 0.035, 0.02, k.pick(["7d9a5a", "94ad62", "5f8055"]), Kit.CLOTH, 0.0)
		k.flex = Callable()


func bay(k: Kit) -> void:
	var w := BAY.y - BAY.x
	var mid := (BAY.x + BAY.y) * 0.5
	# Oiled slab, tongue of the old slip rails
	for i in 6:
		for j in 3:
			k.box(Vector3(BAY.x + (i + 0.5) * w / 6.0, -0.02, -0.42 - j * 0.94), Vector3(w / 6.0 - 0.02, 0.08, 0.92), Color("6d6468").lerp(Color("463c46"), k.r(0.1, 0.75)), Kit.STONE, 0.3)
	# Board walls, each board its own piece
	for i in 25:
		var x := BAY.x + (i + 0.5) * w / 25.0
		k.box(Vector3(x, HEAD * 0.5, -DEEP), Vector3(w / 25.0 - 0.012, HEAD, 0.10), Color("7b4a36").lerp(Color("4a2f33"), k.r(0.1, 0.8)), Kit.WOOD, 0.3)
	for i in 14:
		var z := -DEEP + (i + 0.5) * DEEP / 14.0
		k.box(Vector3(BAY.x + 0.02, HEAD * 0.5, z), Vector3(0.10, HEAD, DEEP / 14.0 - 0.012), Color("7b4a36").lerp(Color("4a2f33"), k.r(0.2, 0.9)), Kit.WOOD, 0.3)
		k.box(Vector3(BAY.y - 0.02, HEAD * 0.5, z), Vector3(0.10, HEAD, DEEP / 14.0 - 0.012), Color("8b563c").lerp(Color("4a2f33"), k.r(0.0, 0.7)), Kit.WOOD, 0.3)
	# Hull ribs of the boat shed still carry the roof
	for x: float in [BAY.x + 0.12, 0.55, BAY.y - 0.12]:
		var last := Vector3(x, 0, -DEEP + 0.16)
		for j in range(1, 7):
			var t := j / 6.0
			var p := Vector3(x, HEAD * sin(t * PI * 0.5), -DEEP + 0.16 + 1.1 * (1.0 - cos(t * PI * 0.5)))
			k.beam(last, p, 0.17, 0.20, T.OAK, Kit.WOOD, 0.4)
			last = p
	# Posts and lintel, hazard paint nearly gone
	for x: float in [BAY.x - 0.16, BAY.y + 0.16]:
		k.box(Vector3(x, HEAD * 0.5, 0.05), Vector3(0.34, HEAD, 0.38), T.OAK, Kit.WOOD, 0.6)
		k.box(Vector3(x, 0.24, 0.07), Vector3(0.46, 0.48, 0.48), T.STONE[0], Kit.STONE, 0.6)
		for i in 5:
			k.box(Vector3(x, 0.62 + i * 0.24, 0.245), Vector3(0.345, 0.12, 0.02), T.OCHRE, Kit.PAINT, 0.95)
	k.box(Vector3(mid, HEAD + 0.12, 0.08), Vector3(w + 0.9, 0.34, 0.42), T.OAK, Kit.WOOD, 0.6)
	k.box(Vector3(mid + 0.9, HEAD + 0.12, 0.33), Vector3(w + 2.9, 0.09, 0.09), T.IRON, Kit.STEEL, 0.6)
	# Berth number three: the steel slip door, rolled aside
	k.push(Transform3D(Kit.turn(0, 0, -0.008), Vector3(4.62, 0.05, 0.42)))
	for i in 4:
		for j in 3:
			k.box(Vector3(-1.05 + i * 0.70, 0.70 + j * 1.36, 0), Vector3(0.69, 1.34, 0.07), Color(T.TEAL).lerp(Color(T.DEEP), k.r(0.0, 0.3)), Kit.PAINT, 0.62)
	for x: float in [-1.42, -0.70, 0.0, 0.70, 1.42]:
		k.box(Vector3(x, 2.05, 0.05), Vector3(0.10, 4.1, 0.05), Color(T.DEEP), Kit.PAINT, 0.7)
	for y: float in [0.06, 1.38, 2.74, 4.08]:
		k.box(Vector3(0, y, 0.06), Vector3(2.92, 0.11, 0.06), Color(T.DEEP), Kit.PAINT, 0.7)
	for x: float in [-0.95, 0.95]:
		k.tyre(Vector3(x, 4.24, 0.02), 0.15, 0.08, Kit.turn(0, PI / 2), T.IRON)
		k.box(Vector3(x, 4.12, 0.06), Vector3(0.09, 0.26, 0.05), T.IRON, Kit.STEEL, 0.4)
	k.beam(Vector3(0.95, 1.65, 0.10), Vector3(0.95, 2.35, 0.10), 0.06, 0.06, T.CREAM, Kit.PAINT, 0.4)
	k.pop()
	signs.append({"text": "3", "at": Vector3(4.30, 2.05, 0.52), "h": 1.55, "w": 1.2, "col": "b3a684", "worn": true, "raw": true})
	# Beam trolley: an engine block swings over the apron
	k.box(Vector3(2.62, HEAD - 0.22, 0.0), Vector3(0.10, 0.26, 5.4), T.RUST, Kit.PAINT, 0.7)
	for y: float in [-0.10, -0.34]:
		k.box(Vector3(2.62, HEAD + y, 0.0), Vector3(0.30, 0.05, 5.4), T.RUST, Kit.PAINT, 0.7)
	k.box(HOOK + Vector3(0, 0.02, 0), Vector3(0.34, 0.20, 0.36), T.OCHRE, Kit.PAINT, 0.6)
	k.lathe(HOOK + Vector3(-0.14, -0.22, 0), [Vector2(0.17, 0), Vector2(0.19, 0.05), Vector2(0.19, 0.23), Vector2(0.17, 0.28)], T.OCHRE, Kit.PAINT, 0.6, Kit.turn(0, 0, -PI / 2), 14)
	k.tyre(Vector3(2.62, 0.14, 0.62), 0.46, 0.26, Kit.turn(0, 0.0), "2b2833", "b4492d")
	k.tyre(Vector3(2.66, 0.40, 0.60), 0.46, 0.26, Kit.turn(0.4, 0.03), "302c38", "d5c49c")
	# Creeper board and pan
	k.box(Vector3(-1.30, 0.12, -0.75), Vector3(0.9, 0.06, 0.42), T.PALE_OAK, Kit.WOOD, 0.4, Kit.turn(-0.3))
	k.lathe(Vector3(-1.05, 0.02, 0.35), [Vector2(0.24, 0), Vector2(0.30, 0.10), Vector2(0.26, 0.08), Vector2(0, 0.05)], T.IRON, Kit.STEEL, 0.3, Basis.IDENTITY, 14, [T.IRON, T.IRON, "1c1a22"])
	# Caged bulb over the slip door reaches the drums and the last load of stone
	k.beam(Vector3(5.55, 4.02, 0.50), Vector3(5.55, 4.10, 1.02), 0.05, 0.05, T.IRON, Kit.STEEL, 0.4)
	k.lathe(Vector3(5.55, 3.78, 1.02), [Vector2(0.24, 0.02), Vector2(0.20, 0.10), Vector2(0.08, 0.20), Vector2(0.04, 0.30)], "3f8f6e", Kit.PAINT, 0.35, Basis.IDENTITY, 14)
	k.lathe(Vector3(5.55, 3.72, 1.02), [Vector2(0, -0.04), Vector2(0.09, 0.02), Vector2(0.07, 0.10)], "e0b070", Kit.GLOW, 0.0, Basis.IDENTITY, 10)
	lamps.append([Vector3(5.5, 3.1, 1.7), "ffb868", 3.0, 4.4, false])
	# Working light over the nose of the pickup, and its own lamps on the weighing plate
	lamps.append([Vector3(-0.3, 3.0, 3.3), "ffc27c", 3.2, 4.2, false])
	lamps.append([Vector3(0.55, 0.8, 4.5), "ffb45c", 1.8, 2.4, false])


func engine(k: Kit, o: Vector3, yaw: float) -> void:
	k.push(Transform3D(Kit.turn(yaw, 0, 0.05), o))
	k.box(Vector3(0, 0.28, 0), Vector3(1.0, 0.42, 0.44), "7d8791", Kit.STEEL, 0.5)
	k.box(Vector3(0, 0.02, 0), Vector3(0.86, 0.14, 0.36), "5d5a66", Kit.STEEL, 0.6)
	for i in 4:
		var x := -0.36 + i * 0.24
		k.box(Vector3(x, 0.55, 0), Vector3(0.20, 0.13, 0.40), "a9afb0", Kit.STEEL, 0.3)
		for j in 3:
			k.box(Vector3(x, 0.50 + j * 0.05, 0), Vector3(0.215, 0.018, 0.44), "5d5a66", Kit.STEEL, 0.2)
		k.rod(Vector3(x, 0.40, 0.20), Vector3(x, 0.14, 0.34), 0.05, "a35a3a", Kit.STEEL, 0.7, 7)
	k.rod(Vector3(-0.45, 0.13, 0.35), Vector3(0.62, 0.09, 0.35), 0.06, "a35a3a", Kit.STEEL, 0.8, 8)
	k.lathe(Vector3(-0.51, 0.22, 0), [Vector2(0, 0), Vector2(0.24, 0), Vector2(0.24, 0.05), Vector2(0.16, 0.05), Vector2(0.10, 0.11), Vector2(0, 0.11)], "b4492d", Kit.PAINT, 0.5, Kit.turn(0, 0, PI / 2), 16)
	k.box(Vector3(0.28, 0.72, 0.02), Vector3(0.24, 0.20, 0.26), T.TEAL, Kit.PAINT, 0.5)
	for x: float in [-0.42, 0.42]:
		k.beam(Vector3(x, 0.6, 0), Vector3(0, 1.02, 0), 0.03, 0.03, "b99768", Kit.STEEL)
	k.pop()


func bench(k: Kit) -> void:
	var z := -DEEP + 0.42
	# Bench along the back, drawers under it
	k.box(Vector3(-0.55, 0.98, z), Vector3(2.5, 0.12, 0.72), T.PALE_OAK, Kit.WOOD, 0.8)
	k.box(Vector3(-0.55, 0.50, z - 0.04), Vector3(2.4, 0.84, 0.56), T.SOOT, Kit.WOOD, 0.3)
	for i in 5:
		for j in 2:
			k.box(Vector3(-1.52 + i * 0.485, 0.30 + j * 0.38, z + 0.26), Vector3(0.45, 0.34, 0.05), k.pick([T.OAK, "7c4b34", "9a6844"]), Kit.WOOD, 0.4)
			k.box(Vector3(-1.52 + i * 0.485, 0.32 + j * 0.38, z + 0.30), Vector3(0.12, 0.05, 0.04), T.BRASS, Kit.BRONZE, 0.1)
	# Vice, tins, a kettle on its ring
	k.box(Vector3(0.42, 1.16, z + 0.22), Vector3(0.18, 0.24, 0.30), "476a78", Kit.PAINT, 0.4)
	k.rod(Vector3(0.26, 1.13, z + 0.40), Vector3(0.58, 1.13, z + 0.40), 0.022, "b9b2ac", Kit.STEEL)
	for i in 7:
		var h := k.r(0.14, 0.30)
		k.lathe(Vector3(-1.62 + i * 0.17, 1.04, z + k.r(-0.12, 0.12)), [Vector2(0.065, 0), Vector2(0.065, h), Vector2(0.05, h + 0.02), Vector2(0, h + 0.02)], k.pick(["b4492d", "e0c27e", "4c8a80", "c98033", "8a92a0"]), Kit.PAINT, 0.4, Basis.IDENTITY, 9)
	k.lathe(Vector3(-0.22, 1.04, z + 0.08), [Vector2(0.10, 0), Vector2(0.17, 0.04), Vector2(0.15, 0.18), Vector2(0.06, 0.24), Vector2(0.03, 0.29)], "5f8f8a", Kit.PAINT, 0.4, Basis.IDENTITY, 12)
	# Shadow board: every tool has its outline and one outline is empty
	k.box(Vector3(-0.55, 1.78, -DEEP + 0.09), Vector3(2.4, 1.12, 0.05), "c09a62", Kit.WOOD, 0.5)
	var y := 1.80
	var face := -DEEP + 0.14
	for i in 6:
		var h := 0.62 - i * 0.07
		var x := -1.60 + i * 0.17
		k.box(Vector3(x, y, face), Vector3(0.045, h, 0.03), "9aa3ad", Kit.STEEL, 0.1)
		k.box(Vector3(x, y + h * 0.5, face), Vector3(0.105, 0.09, 0.035), "b7bec4", Kit.STEEL, 0.1)
		k.box(Vector3(x, y - h * 0.5, face), Vector3(0.09, 0.07, 0.035), "b7bec4", Kit.STEEL, 0.1)
	k.box(Vector3(-0.50, y - 0.06, face), Vector3(0.05, 0.60, 0.03), "a86a3c", Kit.WOOD, 0.1)
	k.box(Vector3(-0.50, y + 0.26, face + 0.01), Vector3(0.26, 0.12, 0.06), "6a7480", Kit.STEEL, 0.1)
	k.box(Vector3(-0.17, y + 0.02, face), Vector3(0.36, 0.17, 0.02), "b7bec4", Kit.STEEL, 0.1, Kit.turn(0, 0, 0.35))
	k.box(Vector3(-0.36, y - 0.10, face), Vector3(0.11, 0.17, 0.04), "b4492d", Kit.PAINT, 0.2)
	k.box(Vector3(0.18, y, face - 0.012), Vector3(0.06, 0.52, 0.02), "7a5638", Kit.WOOD, 0.0)
	k.box(Vector3(0.18, y + 0.24, face - 0.012), Vector3(0.22, 0.10, 0.02), "7a5638", Kit.WOOD, 0.0)
	for i in 3:
		k.lathe(Vector3(0.44 + i * 0.05, y + 0.05 - i * 0.05, face), [Vector2(0.15 - i * 0.02, 0), Vector2(0.17 - i * 0.02, 0.03), Vector2(0.15 - i * 0.02, 0.06)], k.pick([T.RUST, "caa24f", T.TEAL]), Kit.RUBBER, 0.1, Kit.turn(0, PI / 2), 14)
	# Racks on the right: boxes, jars, a spare gear, coil springs
	for j in 4:
		var h := 0.18 + j * 0.60
		k.box(Vector3(2.02, h, -DEEP + 0.36), Vector3(1.9, 0.07, 0.58), T.OAK, Kit.WOOD, 0.5)
		var x := 1.16
		while x < 2.88 and j < 3:
			var w := k.r(0.16, 0.38)
			var bh := k.r(0.18, 0.44)
			match k.rng.randi() % 4:
				0, 1:
					k.box(Vector3(x + w * 0.5, h + 0.04 + bh * 0.5, -DEEP + 0.40), Vector3(w, bh, 0.42), k.pick(["b4492d", "3d8784", "d3b67c", "8a5638", "6a7480", "c98033"]), Kit.PAINT, 0.5)
					k.box(Vector3(x + w * 0.5, h + 0.04 + bh * 0.55, -DEEP + 0.62), Vector3(w * 0.6, bh * 0.3, 0.02), "f0e2c0", Kit.PAINT, 0.1)
				2:
					k.lathe(Vector3(x + 0.1, h + 0.04, -DEEP + 0.44), [Vector2(0.09, 0), Vector2(0.09, 0.22), Vector2(0.06, 0.26), Vector2(0.06, 0.30), Vector2(0, 0.30)], k.pick(["d88b3c", "8fae7a", "c8b48c"]), Kit.PAINT, 0.1, Basis.IDENTITY, 10)
					w = 0.2
				3:
					k.lathe(Vector3(x + 0.17, h + 0.21, -DEEP + 0.46), [Vector2(0.05, 0), Vector2(0.17, 0), Vector2(0.17, 0.08), Vector2(0.05, 0.08)], "8a92a0", Kit.STEEL, 0.4, Kit.turn(0, PI / 2), 12)
					w = 0.36
			x += w + 0.035
	for x: float in [1.10, 2.94]:
		k.box(Vector3(x, 1.0, -DEEP + 0.36), Vector3(0.09, 2.0, 0.60), T.OAK, Kit.WOOD, 0.4)
	# Welding bottles on their trolley
	for i in 2:
		k.lathe(Vector3(2.62 - i * 0.30, 0.10, -0.55 - i * 0.05), [Vector2(0.13, 0), Vector2(0.14, 0.03), Vector2(0.14, 1.02), Vector2(0.09, 1.17), Vector2(0.05, 1.19), Vector2(0.05, 1.30), Vector2(0, 1.30)], ["3f8f9a", "c24a2f"][i], Kit.PAINT, 0.5, Basis.IDENTITY, 12)
	k.box(Vector3(2.47, 0.08, -0.55), Vector3(0.74, 0.06, 0.40), T.IRON, Kit.STEEL, 0.5)


func roof(k: Kit) -> void:
	var v := RIDGE - EAVE
	var n := Vector3(0, -v.z, v.y).normalized()
	var x0 := -2.62
	var x1 := 4.75
	# Rafters and battens, visible where the iron has gone
	for i in 13:
		var x := lerpf(x0 + 0.1, x1 - 0.1, i / 12.0)
		k.beam(EAVE + Vector3(x, 0, 0) - n * 0.17 - v * 0.02, RIDGE + Vector3(x, 0, 0) - n * 0.17, 0.10, 0.17, T.OAK, Kit.WOOD, 0.5)
	for t: float in [0.03, 0.27, 0.51, 0.75, 0.97]:
		k.beam(EAVE + Vector3(x0, 0, 0) + v * t - n * 0.06, EAVE + Vector3(x1, 0, 0) + v * t - n * 0.06, 0.08, 0.06, T.PALE_OAK, Kit.WOOD, 0.5)
	k.quad(EAVE + Vector3(x0, 0, 0) - n * 0.34, EAVE + Vector3(x1, 0, 0) - n * 0.34, RIDGE + Vector3(x1, 0, 0) - n * 0.34, RIDGE + Vector3(x0, 0, 0) - n * 0.34, "3b2a30", Kit.WOOD, 0.1)
	# Sheets, two courses. Letters: red lead, teal hull paint, cream from the old boat, bare iron
	var upper := "RTTRCCRTRR"
	var lower := "TRCR.CCTRT"
	var paint := {"R": [T.RUST, "a43f2b", "c25a34"], "T": [T.TEAL, "35767a", "4d9488"], "C": [T.CREAM, "dcc697"], "I": ["6d6470"]}
	var w := (x1 - x0) / upper.length()
	for row in 2:
		var line: String = [upper, lower][row]
		for i in line.length():
			if line[i] == ".":
				continue
			var tone: String = k.pick(paint[line[i]])
			var t0 := [0.46, -0.035][row] as float
			var t1 := [1.0, 0.50][row] as float
			t0 += k.r(-0.012, 0.012)
			var lift := 0.0
			var bend := 0.0
			if row == 1 and i == 3:
				bend = 0.20
			if row == 1 and i == 8:   # hung on its own hinge, see moving()
				continue
			if row == 0 and i == 6:
				lift = 0.07
			var skew := k.r(-0.018, 0.018)
			k.fluted(EAVE + Vector3(x0 + i * w - 0.03, 0, 0) + v * t0 + n * (0.05 if row == 1 else 0.075), Vector3(w + 0.07, skew, 0), v * (t1 - t0), Color(tone).lerp(Color("8a6a62"), k.r(0.0, 0.12)), k.r(0.10, 0.62), lift, bend)
	# A whole hull plate from the old boat, riveted down with its waterline stripe
	k.push(Transform3D(Basis(Vector3.RIGHT, v.normalized(), n), EAVE + Vector3(1.28, 0, 0) + v * 0.24 + n * 0.12))
	k.box(Vector3(0, 0, 0), Vector3(1.75, 1.55, 0.05), T.CREAM, Kit.PAINT, 0.62, Kit.turn(0, 0, 0.05))
	k.box(Vector3(0, -0.42, 0.012), Vector3(1.75, 0.30, 0.05), T.TEAL, Kit.PAINT, 0.62, Kit.turn(0, 0, 0.05))
	k.box(Vector3(0, -0.66, 0.012), Vector3(1.75, 0.14, 0.05), T.RUST, Kit.PAINT, 0.62, Kit.turn(0, 0, 0.05))
	for i in 10:
		for y: float in [-0.70, 0.72]:
			var p := Kit.turn(0, 0, 0.05) * Vector3(-0.80 + i * 0.178, y, 0.04)
			k.box(p, Vector3(0.05, 0.05, 0.04), "f7ecc8", Kit.PAINT, 0.0)
	k.pop()
	# Roof light glazed with a boat's windows
	k.push(Transform3D(Basis(Vector3.RIGHT, v.normalized(), n), EAVE + Vector3(-0.72, 0, 0) + v * 0.66 + n * 0.10))
	k.box(Vector3(0, 0, 0.02), Vector3(1.55, 0.98, 0.18), T.DEEP, Kit.PAINT, 0.5)
	for i in 3:
		k.quad(Vector3(-0.68 + i * 0.46, -0.38, 0.125), Vector3(-0.26 + i * 0.46, -0.38, 0.125), Vector3(-0.26 + i * 0.46, 0.38, 0.125), Vector3(-0.68 + i * 0.46, 0.38, 0.125), "ffbe66", Kit.PANE)
		k.box(Vector3(-0.47 + i * 0.46, 0.02, 0.135), Vector3(0.03, 0.78, 0.02), T.DEEP, Kit.PAINT, 0.2)
	k.pop()
	# Ridge cap in short lengths, some slipped
	for i in 8:
		var x := x0 + (i + 0.5) * (x1 - x0) / 8.0
		k.beam(RIDGE + Vector3(x - 0.48, 0.13 + k.r(-0.02, 0.03), 0.02), RIDGE + Vector3(x + 0.48, 0.13 + k.r(-0.02, 0.03), 0.02), 0.30, 0.09, k.pick([T.RUST, "7b4038", T.IRON, T.RUST]), Kit.PAINT, 0.8)
	# Back slope, enough to throw a shadow
	k.quad(RIDGE + Vector3(x1, 0.02, 0), RIDGE + Vector3(x0, 0.02, 0), RIDGE + Vector3(x0, -1.6, -3.4), RIDGE + Vector3(x1, -1.6, -3.4), "7b4038", Kit.PAINT, 0.5)
	# Striped board from a pilot boat, nailed up as a fascia
	for i in 26:
		var x := x0 + 0.05 + i * 0.283
		var c := T.CREAM if i % 2 else (T.TEAL if i < 15 else T.RUST)
		var y := EAVE.y - 0.16
		var z := EAVE.z + 0.115
		k.quad(Vector3(x, y - 0.11, z), Vector3(x + 0.275, y - 0.11, z), Vector3(x + 0.405, y + 0.11, z), Vector3(x + 0.13, y + 0.11, z), c, Kit.PAINT, 0.55)
	k.beam(EAVE + Vector3(x0, -0.29, 0.10), EAVE + Vector3(x1, -0.29, 0.10), 0.05, 0.05, T.BRASS, Kit.BRONZE, 0.6)
	# Fascia and half a gutter
	k.beam(EAVE + Vector3(x0, -0.16, 0.06), EAVE + Vector3(x1, -0.16, 0.06), 0.08, 0.27, T.DEEP, Kit.PAINT, 0.6)
	k.rod(EAVE + Vector3(x0 + 0.1, -0.05, 0.20), EAVE + Vector3(0.7, -0.10, 0.20), 0.075, "7b4038", Kit.PAINT, 0.8, 8)
	k.rod(EAVE + Vector3(0.7, -0.10, 0.20), EAVE + Vector3(1.5, -0.42, 0.24), 0.075, "7b4038", Kit.PAINT, 0.8, 8)
	# Stove pipes, a plank walk, stones and an old tyre that hold the iron down
	for p in [[3.35, 0.70, 1.35], [3.92, 0.60, 0.95]]:
		var b := EAVE + Vector3(p[0], 0, 0) + v * float(p[1])
		k.box(b + n * 0.08, Vector3(0.62, 0.06, 0.62), T.IRON, Kit.STEEL, 0.6, Basis(Vector3.RIGHT, n, Vector3.RIGHT.cross(n)))
		k.rod(b, b + Vector3(0, p[2], 0), 0.17, T.IRON, Kit.STEEL, 0.7, 12)
		k.lathe(b + Vector3(0, p[2] - 0.08, 0), [Vector2(0.21, 0), Vector2(0.21, 0.12), Vector2(0.15, 0.12), Vector2(0.15, 0.02), Vector2(0, 0.02)], "8e4a38", Kit.PAINT, 0.7, Basis.IDENTITY, 12, ["8e4a38", "8e4a38", T.DARK, "17141c"])
	k.tyre(EAVE + Vector3(2.55, 0, 0) + v * 0.72 + n * 0.17, 0.50, 0.26, Basis(Vector3.RIGHT, n, Vector3.RIGHT.cross(n)))
	for p in [[-1.95, 0.30], [0.35, 0.86], [2.35, 0.40], [3.0, 0.10], [-1.55, 0.62]]:
		k.box(EAVE + Vector3(p[0], 0, 0) + v * float(p[1]) + n * 0.17, Vector3(k.r(0.2, 0.34), 0.18, 0.24), k.pick(T.STONE), Kit.STONE, 0.5, Kit.turn(k.r(-0.6, 0.6), 0.45))
	k.push(Transform3D(Basis(Vector3.RIGHT, v.normalized(), n), EAVE + Vector3(0.25, 0, 0) + v * 0.52 + n * 0.12))
	for x: float in [-0.13, 0.13]:
		k.box(Vector3(x, 0, 0.02), Vector3(0.07, 3.9, 0.06), T.PALE_OAK, Kit.WOOD, 0.8)
	for i in 10:
		k.box(Vector3(0, -1.78 + i * 0.39, 0.06), Vector3(0.40, 0.07, 0.05), T.PALE_OAK, Kit.WOOD, 0.8)
	k.pop()


func ruin(k: Kit) -> void:
	# Gable of the old customs shed. The frame has gone, the sky comes through.
	k.push(Transform3D(Basis.IDENTITY, Vector3(3.30, 0, 0.02)))
	var top := func(x: float) -> float:
		return 5.35 + 2.15 * smoothstep(0.45, 1.5, x) + 0.24 * sin(x * 5.2) - 1.1 * smoothstep(2.35, 2.75, x)
	var hole := func(x: float, y: float) -> bool:
		return x > 1.12 and x < 2.02 and y > 5.25 and y < 6.45 + 0.26 * sin((x - 1.12) / 0.90 * PI)
	k.brickwork(2.75, top, 0.36, T.BRICK, hole)
	k.push(Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.02)))
	k.box(Vector3(1.37, 2.4, 0), Vector3(2.70, 4.8, 0.30), "8d7566", Kit.STONE, 0.2)
	k.box(Vector3(0.62, 4.98, 0), Vector3(1.1, 0.5, 0.28), "8d7566", Kit.STONE, 0.2)
	k.box(Vector3(2.36, 5.6, 0), Vector3(0.62, 1.5, 0.28), "8d7566", Kit.STONE, 0.2)
	k.box(Vector3(1.57, 4.98, 0), Vector3(0.9, 0.46, 0.28), "8d7566", Kit.STONE, 0.2)
	k.pop()
	# Stone quoins climb the outer corner
	for i in 15:
		var w := 0.50 if i % 2 else 0.34
		if i * 0.36 > 5.0:
			break
		k.box(Vector3(2.78 - w * 0.5, 0.18 + i * 0.36, 0.02), Vector3(w, 0.34, 0.46), k.pick(T.STONE), Kit.STONE, 0.6)
	k.box(Vector3(1.57, 5.20, 0.04), Vector3(1.16, 0.15, 0.50), T.STONE[3], Kit.STONE, 0.6)
	k.quad(Vector3(0.0, 4.3, 0.205), Vector3(2.7, 4.3, 0.205), Vector3(2.7, 6.6, 0.205), Vector3(0.0, 6.6, 0.205), T.LIME, Kit.PLASTER, 1.0, 9.0)
	for p in [[0.15, 0.5], [1.9, 0.75], [2.2, 0.42], [2.05, 0.95]]:
		var b := Vector3(p[0], top.call(p[0]) - 0.1, -0.02)
		k.beam(b, b + Vector3(k.r(-0.1, 0.1), p[1] * 0.6, 0), 0.035, 0.035, "7a3f2e", Kit.STEEL, 0.9)
		k.beam(b + Vector3(0, p[1] * 0.6, 0), b + Vector3(k.r(-0.35, 0.3), p[1], 0.05), 0.035, 0.035, "7a3f2e", Kit.STEEL, 0.9)
	k.pop()


func front(k: Kit) -> void:
	# Sign cut from a hull plank, propped on the eave, two swan-neck lamps. No lettering: a wrench on a wheel
	k.push(Transform3D(Kit.turn(0, 0, 0.012), Vector3(0.55, 5.42, 0.74)))
	k.box(Vector3(0, 0, 0), Vector3(4.55, 1.04, 0.10), T.DEEP, Kit.PAINT, 0.45)
	for i in 3:
		k.box(Vector3(0, -0.33 + i * 0.33, 0.03), Vector3(4.42, 0.31, 0.07), Color(T.DEEP).lerp(Color("1c3540"), k.r(0.0, 0.5)), Kit.WOOD, 0.4)
	for y: float in [-0.50, 0.50]:
		k.box(Vector3(0, y, 0.07), Vector3(4.6, 0.07, 0.06), T.BRASS, Kit.BRONZE, 0.5)
	for x: float in [-2.26, 2.26]:
		k.box(Vector3(x, 0, 0.07), Vector3(0.07, 1.04, 0.06), T.BRASS, Kit.BRONZE, 0.5)
	for x: float in [-1.5, 1.5]:
		k.beam(Vector3(x, 0.3, -0.06), Vector3(x, -0.35, -0.9), 0.06, 0.06, T.IRON, Kit.STEEL, 0.6)
		k.hose([Vector3(x, 0.5, 0.0), Vector3(x, 1.02, 0.08), Vector3(x, 1.24, 0.24), Vector3(x, 1.18, 0.42)], 0.026, T.IRON, Kit.STEEL)
		k.lathe(Vector3(x, 1.03, 0.46), [Vector2(0.19, 0), Vector2(0.14, 0.09), Vector2(0.05, 0.17), Vector2(0, 0.17)], T.RUST, Kit.PAINT, 0.4, Kit.turn(0, 0.25), 12)
		k.lathe(Vector3(x, 1.00, 0.45), [Vector2(0, -0.01), Vector2(0.09, 0.02), Vector2(0.07, 0.06)], "ffe6a8", Kit.GLOW, 0, Basis.IDENTITY, 8)
	emblem(k)
	k.pop()
	lamps.append([Vector3(-0.95, 5.75, 1.45), "ffc277", 1.9, 2.2, false])
	lamps.append([Vector3(2.05, 5.78, 1.45), "ffc277", 1.9, 2.2, false])
	# Bench, stool, tea things by the door
	k.push(Transform3D(Kit.turn(0.03), Vector3(-5.0, 0, 1.18)))
	k.box(Vector3(0, 0.50, 0), Vector3(1.55, 0.08, 0.40), T.PALE_OAK, Kit.WOOD, 0.8)
	for x: float in [-0.6, 0.6]:
		k.box(Vector3(x, 0.24, 0), Vector3(0.10, 0.48, 0.36), T.OAK, Kit.WOOD, 0.5)
	k.box(Vector3(-0.35, 0.58, 0.0), Vector3(0.52, 0.10, 0.36), "b4492d", Kit.CLOTH, 0.2)
	k.lathe(Vector3(0.45, 0.54, 0.05), [Vector2(0.06, 0), Vector2(0.06, 0.13), Vector2(0.05, 0.13), Vector2(0, 0.11)], "e9d6aa", Kit.PAINT, 0.2, Basis.IDENTITY, 9)
	k.pop()
	# Scallions in a tyre
	k.tyre(Vector3(-6.0, 0.14, 1.35), 0.42, 0.28)
	k.flex = func(q: Vector3) -> float: return Kit.ROOTED + clampf((q.y - 0.25) * 0.6, 0.0, 0.4)
	for i in 16:
		var a := k.r(0, TAU)
		var p := Vector3(-6.0 + sin(a) * k.r(0, 0.22), 0.2, 1.35 + cos(a) * k.r(0, 0.2))
		k.beam(p, p + Vector3(k.r(-0.12, 0.12), k.r(0.35, 0.65), 0.04), 0.032, 0.02, k.pick(["7fa45c", "9cba66", "5d8656"]), Kit.CLOTH, 0.0)
	k.flex = Callable()
	# Meter box, conduit, and a slate with today's jobs
	k.box(Vector3(-2.42, 2.3, 0.72), Vector3(0.40, 0.56, 0.20), "6e8f86", Kit.PAINT, 0.7)
	k.box(Vector3(-2.42, 2.34, 0.83), Vector3(0.22, 0.20, 0.02), "20262e", Kit.STEEL, 0.1)
	k.rod(Vector3(-2.42, 2.58, 0.70), Vector3(-2.42, 3.7, 0.70), 0.035, T.IRON, Kit.STEEL)
	k.box(Vector3(-5.72, 2.05, 0.68), Vector3(0.34, 0.74, 0.05), "2c3338", Kit.PAINT, 0.1)
	for i in 4:
		k.box(Vector3(-5.74, 2.28 - i * 0.14, 0.71), Vector3(0.22 - 0.05 * (i % 2), 0.025, 0.01), "d9d4c4", Kit.PAINT, 0.0)
	# Lamp over the door
	k.hose([Vector3(-2.88, 3.12, 0.62), Vector3(-2.88, 3.28, 0.78), Vector3(-2.88, 3.24, 0.98)], 0.025, T.IRON, Kit.STEEL)
	# Drums, cans, jack, floor clutter at the bay posts
	k.drum(Vector3(3.70, 0, 0.95), "b4492d", T.CREAM)
	k.drum(Vector3(4.48, 0, 1.02), "3d8784", "", Kit.turn(0.5))
	k.drum(Vector3(4.08, 1.06, 0.98), "d08a35", "", Kit.turn(1.2))
	k.drum(Vector3(5.35, 0.36, 1.25), "8e4a38", T.CREAM, Kit.turn(0.4, PI / 2))
	k.crate(Vector3(-2.35, 0, 1.55), Vector3(0.74, 0.60, 0.60), T.OAK, 0.2)
	on_crate = k.mark()
	k.crate(Vector3(-2.28, 0.61, 1.52), Vector3(0.50, 0.38, 0.44), "a8703f", -0.15)
	for i in 3:
		k.lathe(Vector3(-2.44 + i * 0.13, 1.0, 1.52 + 0.05 * (i % 2)), [Vector2(0.045, 0), Vector2(0.045, 0.16), Vector2(0.02, 0.21), Vector2(0.02, 0.27), Vector2(0, 0.27)], ["6f9d74", "c98033", "6f9d74"][i], Kit.PAINT, 0.0, Basis.IDENTITY, 8)


## Upright shapes are drawn 1.27 taller so they look round from the travelling camera.
static func emblem(k: Kit) -> void:
	k.push(Transform3D(Basis.from_scale(Vector3(1, 1.27, 1)), Vector3(0, 0, 0.10)))
	var hub := Vector3(1.46, 0, 0)
	var out := Kit.turn(0, PI / 2)
	k.lathe(hub, [Vector2(0.62, 0), Vector2(0.62, 0.10), Vector2(0.57, 0.15), Vector2(0.50, 0.15), Vector2(0.47, 0.08), Vector2(0, 0.08)], "2b2833", Kit.RUBBER, 0.2, out, 28, ["2b2833", "3a3642", "3a3642", "1d4a50", "1d4a50"])
	for i in 14:
		var a := TAU * i / 14.0
		k.box(hub + Vector3(sin(a) * 0.61, cos(a) * 0.61, 0.07), Vector3(0.13, 0.09, 0.13), "2b2833", Kit.RUBBER, 0.1, Kit.turn(0, 0, -a))
	# Open jaw closing on the hub nut: a heavy cheek and two blunt prongs
	var cream := "f6dfae"
	Kit.cutout(k, [Vector2(-0.42, -0.13), Vector2(-0.18, -0.33), Vector2(-0.18, 0.33), Vector2(-0.42, 0.13)], hub, 0.16, 0.24, cream)
	for e: float in [-1.0, 1.0]:
		var prong := [Vector2(-0.18, 0.33 * e), Vector2(-0.18, 0.17 * e), Vector2(0.27, 0.17 * e), Vector2(0.24, 0.32 * e), Vector2(0.05, 0.37 * e)]
		if e > 0.0:
			prong.reverse()
		prong.reverse()
		Kit.cutout(k, prong, hub, 0.16, 0.24, cream)
	var nut: Array = []
	for i in 6:
		nut.append(Vector2(cos(TAU * i / 6.0), sin(TAU * i / 6.0)) * 0.16)
	Kit.cutout(k, nut, hub + Vector3(0.05, 0, 0), 0.08, 0.20, "a85a22")
	# Shank, and the ring at the other end
	Kit.cutout(k, [Vector2(-1.62, -0.10), Vector2(1.12, -0.13), Vector2(1.12, 0.13), Vector2(-1.62, 0.10)], Vector3.ZERO, 0.02, 0.20, cream)
	Kit.cutout(k, [Vector2(-1.30, -0.035), Vector2(0.80, -0.045), Vector2(0.80, 0.045), Vector2(-1.30, 0.035)], Vector3.ZERO, 0.20, 0.205, "b98a5a")
	k.lathe(Vector3(-1.80, 0, 0.02), [Vector2(0.15, 0), Vector2(0.15, 0.20), Vector2(0.31, 0.20), Vector2(0.31, 0)], cream, Kit.PAINT, 0.4, out, 18)
	k.pop()


static func propeller(k: Kit, o: Vector3, rad: float, spin: float) -> void:
	k.push(Transform3D(Kit.turn(0, PI / 2 - 0.05), o))
	k.lathe(Vector3.ZERO, [Vector2(0.17, -0.12), Vector2(0.18, 0.05), Vector2(0.13, 0.18), Vector2(0.05, 0.26), Vector2(0, 0.27)], T.BRASS, Kit.BRONZE, 0.3, Basis.IDENTITY, 14)
	for b in 4:
		var a0 := spin + TAU * b / 4.0
		for flip: float in [1.0, -1.0]:
			var f := func(u: float, v: float) -> Vector3:
				var rr := lerpf(0.13, rad, v)
				var width := 1.35 * sin(PI * pow(clampf(v * 0.86 + 0.12, 0.0, 1.0), 0.8)) * (1.0 - 0.35 * v)
				var a := a0 + (u - 0.5) * width * flip + 0.25 * v
				return Vector3(sin(a) * rr, (u - 0.5) * flip * 0.34 * (1.0 - 0.6 * v) + 0.012 * flip, cos(a) * rr)
			k.skin(f, 7, 8, Vector2(rad * 0.9, rad), T.BRASS, Kit.BRONZE, 0.35)
	k.pop()


func hangings(k: Kit) -> void:
	# Striped awning, let out twice and patched once
	var stripes := func(u: float, v: float) -> Color:
		var i := int(floor(u * 11.0))
		var c := Color("c4502f") if i % 2 == 0 else Color("efdcb0")
		if u > 0.60 and u < 0.74 and v > 0.30 and v < 0.62:
			c = Color("4c8a80")
		return c
	# Laced to its frame front and back, so the belly fills. The scallops hang free
	k.flex = func(p: Vector3) -> float: return Kit.HUNG + 0.17 * sin(clampf((p.z - 0.66) / 0.74, 0.0, 1.0) * PI)
	for i in 44:
		var u0 := i / 44.0
		var u1 := (i + 1) / 44.0
		var f := func(u: float, v: float) -> Vector3:
			var x := lerpf(-5.85, -2.65, lerpf(u0, u1, u))
			var t := 1.0 - v
			var sag := 0.10 * sin(t * PI) + 0.035 * sin(x * 7.0) * t
			return Vector3(x, 3.62 - 0.52 * t - sag * 0.6, 0.66 + 0.74 * t)
		k.skin(f, 1, 7, Vector2(0.075, 1.3), "ffffff", Kit.CLOTH, 0.3, func(u: float, v: float) -> Color: return stripes.call(lerpf(u0, u1, 0.5), v))
	k.flex = func(p: Vector3) -> float: return Kit.HUNG + clampf((3.10 - p.y) * 1.5, 0.0, 0.3)
	for i in 11:
		var x := lerpf(-5.85, -2.65, (i + 0.5) / 11.0)
		var c: Color = stripes.call((i + 0.5) / 11.0, 0.0)
		k.quad(Vector3(x - 0.14, 2.90, 1.42), Vector3(x + 0.14, 2.90, 1.42), Vector3(x + 0.145, 3.10, 1.405), Vector3(x - 0.145, 3.10, 1.405), c.darkened(0.08), Kit.CLOTH, 0.2)
	k.flex = Callable()
	for x: float in [-5.80, -2.70]:
		k.rod(Vector3(x, 1.95, 0.64), Vector3(x, 3.10, 1.38), 0.035, T.IRON, Kit.STEEL, 0.4, 6)
	lamps.append([Vector3(-4.6, 2.0, 1.35), "ffb868", 3.0, 3.2, false])
	# Washing on the deck: overalls and two shirts
	var line := [Vector3(-2.2, DECK + 1.7, 0.35), Vector3(-3.6, DECK + 1.62, 0.35)]
	k.beam(line[0], line[1], 0.02, 0.02, T.DARK, Kit.RUBBER)
	k.rod(Vector3(-2.18, DECK, 0.35), Vector3(-2.18, DECK + 1.75, 0.35), 0.03, T.OAK, Kit.WOOD, 0.3, 6)
	k.flex = func(p: Vector3) -> float: return Kit.HUNG + clampf((DECK + 1.64 - p.y) * 0.62, 0.0, 0.5)
	for g in [[-2.55, 0.46, 0.66, "4a6f8a"], [-3.08, 0.40, 0.50, "d8c69c"]]:
		var gx: float = g[0]
		var f := func(u: float, v: float) -> Vector3:
			return Vector3(gx + (u - 0.5) * float(g[1]) * (1.0 + 0.1 * v), DECK + 1.64 - (1.0 - v) * float(g[2]), 0.36 + 0.05 * sin(u * 9.0) * (1.0 - v))
		k.skin(f, 6, 5, Vector2(g[1], g[2]), g[3], Kit.CLOTH, 0.3)
