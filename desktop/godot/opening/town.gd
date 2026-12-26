extends RefCounted
## Greystone seen from out on the salt, at night. Metres: the gap in the sea wall is x = 0, x runs west (right), z comes towards us, y = 0 is the salt.
## What stands along the wall and in which order comes from docs/design/greystone.md: the light keeper's fallen house, the water station,
## the brick clock tower with its wind generator, the noodle stall in the bus, the gap, the repair shop with the tug's wheelhouse on the roof
## and its derrick, the salvage yard, the inn. Behind them the bunkhouse and the roofs of Salt Lane. Nothing else.
const Kit = preload("res://world/scenic/mesh.gd")
const T = preload("res://world/scenic/tones.gd")
const Walls = preload("res://world/scenic/walls.gd")
const Garage = preload("res://world/places/garage/garage.gd")
const Yard = preload("res://world/places/garage/yard.gd")
const TOP := 1.7                       # where one walks behind the parapet
const ROAD := 0.8                      # and the street
const GAP := 1.3                       # half as wide as the gap
const HOOK := Vector3(-1.02, 4.0, -0.9)      # the same lamp as in wall.gd, from the other side
const HERS := Vector3(-0.34, TOP, -0.55)
const SHOP := Transform3D(Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD), Vector3(8.33, TOP, -6.35))      # places/garage has its own metres, seen from the street
const GLASS := "1c2344"
const PARTS := ["sea_wall", "steps", "davit", "stall", "clock_tower", "water_station", "keepers_house", "inn", "salvage"]

var lights: Array = []


func build(root: Node3D, mat: Material, wind) -> void:
	for part: String in PARTS:
		var k := Kit.new(hash(part) % 9973)
		call(part, k)
		k.bake(root, part, mat)
	var shop := Garage.new()
	for part: String in ["fallen_wing", "weigh_house", "wheelhouse", "roof", "ruin"]:
		var k := Kit.new(hash(part) % 9973)      # the same dice as there, so it is the same house
		k.at = Garage.HOUSE
		shop.call(part, k)
		_moved(k)
		k.bake(root, part, mat)
	var yard := Yard.new()
	for part: String in ["derrick", "pole"]:
		var k := Kit.new(hash(part) % 9973)
		yard.call(part, k)
		_moved(k)
		if part == "pole":
			_without(k, [Kit.RUBBER, Kit.CLOTH])      # its wires are too thin from here, and the posters are on the other side
			_wires(k)
		k.bake(root, part, mat)
	var k := Kit.new(5)
	k.at = Garage.HOUSE
	shop_back(k)
	_moved(k)
	k.bake(root, "shop_back", mat)
	wind.spin(wind.part(root, mat, "sails", Transform3D(Basis.IDENTITY, Vector3(-15.25, 15.55, -7.2)), sails), Vector3.BACK, 3.0, 0.35)


func _without(k: Kit, what: Array) -> void:
	var left := PackedInt32Array()
	for i in range(0, k.idx.size(), 3):
		if int(k.tag[k.idx[i] * 4]) not in what:
			left.append_array([k.idx[i], k.idx[i + 1], k.idx[i + 2]])
	k.idx = left


## From the pole to the repair shop and over to the clock tower, as places/garage strings them, only thick enough to be seen
func _wires(k: Kit) -> void:
	var arm := Vector3(-3.02, TOP + 7.7, -7.97)
	var mast := SHOP * (Garage.HOUSE * Vector3(-2.80, 8.05, -2.8))
	k.cable(arm + Vector3(0.9, 0, 0), mast, 0.95, 0.062, "2c2430", 26)
	k.cable(arm + Vector3(0.45, 0.02, 0), mast + Vector3(-0.3, -0.25, 0), 1.35, 0.062, "2c2430", 26)
	k.cable(arm + Vector3(0.9, -0.85, 0), SHOP * (Garage.HOUSE * Vector3(4.6, 6.0, -0.1)), 0.55, 0.062, "2c2430", 14)
	for i in 3:
		k.cable(arm + Vector3([-1.05, -0.55, -0.8][i], [0.02, 0.0, -0.82][i], 0), Vector3([-11.02, -11.52, -12.62][i], 9.5, -8.35), [1.15, 1.5, 1.0][i], 0.062, "2c2430", 20)


## From the street's metres into ours, and every lamp and window in it dark.
func _moved(k: Kit) -> void:
	k.pos = SHOP * k.pos
	k.nrm = Transform3D(SHOP.basis, Vector3.ZERO) * k.nrm
	for i in k.pos.size():
		if k.tag[i * 4] == Kit.PANE or k.tag[i * 4] == Kit.GLOW:
			k.tag[i * 4] = Kit.PAINT
			k.tag[i * 4 + 2] = 0.0
			k.col[i] = Color(GLASS)


func _window(k: Kit, x: float, y: float, w: float, h: float, cols: int, rows: int, frame: String) -> void:
	k.quad(Vector3(x, y, -0.16), Vector3(x + w, y, -0.16), Vector3(x + w, y + h, -0.16), Vector3(x, y + h, -0.16), GLASS, Kit.PAINT, 0.0)
	for i in cols + 1:
		k.box(Vector3(x + w * i / cols, y + h * 0.5, -0.10), Vector3(0.09 if i in [0, cols] else 0.06, h, 0.08), frame, Kit.PAINT, 0.4)
	for j in rows + 1:
		k.box(Vector3(x + w * 0.5, y + h * j / rows, -0.09), Vector3(w + 0.05, 0.09 if j in [0, rows] else 0.06, 0.08), frame, Kit.PAINT, 0.4)
	k.box(Vector3(x + w * 0.5, y - 0.07, 0.03), Vector3(w + 0.34, 0.13, 0.42), T.STONE[3], Kit.STONE, 0.4)
	k.box(Vector3(x + w * 0.5, y + h + 0.12, 0.0), Vector3(w + 0.40, 0.22, 0.24), T.STONE[1], Kit.STONE, 0.4)


## Two and a half metres of grey stone. Up to the height of a man it is paler: so high the salt water stood.
func sea_wall(k: Kit) -> void:
	for side in [[-40.0, -GAP], [GAP, 36.0]]:
		var w: float = side[1] - side[0]
		k.box(Vector3((side[0] + side[1]) * 0.5, 1.12, -0.28), Vector3(w - 0.02, 2.24, 0.38), "47464f", Kit.STONE, 0.3)
		k.push(Transform3D(Basis.IDENTITY, Vector3(side[0], 0, -0.25)))
		k.ashlar(w, func(_x: float) -> float: return 1.25, 0.52, ["a9a6a8", "b4adab", "9d9ea6", "a59c9c"], 0.42, 0.8, 1.7)
		k.pop()
		k.push(Transform3D(Basis.IDENTITY, Vector3(side[0], 1.27, -0.25)))
		k.ashlar(w, func(x: float) -> float: return 1.0 - 0.10 * maxf(0.0, sin(x * 0.7) - 0.7), 0.50, T.STONE, 0.33, 0.6, 1.3)
		k.pop()
		var x: float = side[0]
		while x < side[1] - 0.05:
			var l := minf(k.r(0.9, 1.6), side[1] - x)
			if l > 0.3:
				k.box(Vector3(x + l * 0.5, 2.34, -0.25), Vector3(l - 0.03, 0.14, 0.64), k.pick(T.STONE), Kit.STONE, 0.7, Kit.turn(0, 0, k.r(-0.008, 0.008)))
			x += l
	for x: float in [-37.0, -33.2, -29.4, -25.4, -21.5, -17.6, -13.4, -9.2, -5.0, -GAP - 0.22, GAP + 0.22, 2.95, 6.0, 9.0, 13.1, 16.6, 20.6, 24.7, 28.6]:
		k.box(Vector3(x, 2.12, -0.25), Vector3(0.62, 0.92, 0.72), k.pick(T.STONE), Kit.STONE, 0.7)
		k.box(Vector3(x, 2.64, -0.25), Vector3(0.76, 0.14, 0.84), "a9a2a6", Kit.STONE, 0.6)
	# Rings where boats were made fast, and the rust that ran down from them
	for x: float in [-23.4, -11.3, -7.1, 4.5, 11.0, 18.6]:
		k.lathe(Vector3(x, 1.42, 0.10), [Vector2(0.15, -0.02), Vector2(0.20, 0.0), Vector2(0.15, 0.02), Vector2(0.11, 0.0), Vector2(0.15, -0.02)], "7a4a3c", Kit.STEEL, 0.8, Kit.turn(0, PI / 2), 12)
		k.box(Vector3(x, 0.95, 0.02), Vector3(0.09, 0.75, 0.02), "7d5a52", Kit.STONE, 0.4)
	for x: float in [-35.0, -30.2, -19.6, -14.8, 7.6, 14.7, 22.5]:      # blown salt at the foot
		var w := k.r(1.6, 3.2)
		k.lathe(Vector3(x, 0, 0.1), [Vector2(w, 0), Vector2(w * 0.55, 0.11), Vector2(w * 0.2, 0.17), Vector2(0, 0.18)], "d9d2d6", Kit.SALT, 0.0, Basis.from_scale(Vector3(1.0, 1.0, 0.30)), 18)


func steps(k: Kit) -> void:
	k.box(Vector3(0, TOP - 0.10, -0.35), Vector3(GAP * 2.0 + 0.2, 0.2, 1.1), T.STONE[1], Kit.STONE, 0.7)
	for i in 8:
		k.box(Vector3(0, TOP - 0.10 - i * 0.215, 0.17 + i * 0.36), Vector3(GAP * 2.0 + 0.1, 0.24, 0.42), k.pick(["6d7280", "777c88", "62697a"]) if i < 5 else ["7a6656", "6b5a50", "74604e"][i - 5], Kit.STONE if i < 5 else Kit.WOOD, 0.6, Kit.turn(0, 0, k.r(-0.01, 0.01)))
		k.box(Vector3(k.r(-0.02, 0.02), TOP + 0.015 - i * 0.215, 0.36 + i * 0.36), Vector3(GAP * 2.0 + 0.04, 0.05, 0.10), "a9a2a6" if i < 5 else "a58a70", Kit.STONE if i < 5 else Kit.WOOD, 0.7)      # worn edges
		k.box(Vector3(0, (TOP - 0.2 - i * 0.215) * 0.5, 0.12 + i * 0.36), Vector3(GAP * 2.0 - 0.1, maxf(TOP - 0.22 - i * 0.215, 0.02), 0.34), "57536a", Kit.STONE, 0.4)
	for x: float in [-GAP - 0.20, GAP + 0.20]:
		for i in 2:
			k.box(Vector3(x, TOP + 0.10 - i * 0.43, 0.40 + i * 0.72), Vector3(0.40, 0.62, 0.78), k.pick(T.STONE), Kit.STONE, 0.7)
			k.box(Vector3(x, (TOP - 0.2 - i * 0.43) * 0.5, 0.40 + i * 0.72), Vector3(0.38, TOP - 0.2 - i * 0.43, 0.74), k.pick(T.STONE), Kit.STONE, 0.6)


func davit(k: Kit) -> void:
	var o := Vector3(-2.15, TOP, -0.9)
	k.box(o + Vector3(0, 0.22, 0), Vector3(0.52, 0.46, 0.52), T.STONE[2], Kit.STONE, 0.7)
	k.rod(o + Vector3(0, 0.2, 0), o + Vector3(0, 2.72, 0), 0.10, "6a6468", Kit.STEEL, 0.5, 10)
	k.rod(o + Vector3(-0.06, 2.62, 0), Vector3(HOOK.x + 0.22, TOP + 2.68, HOOK.z), 0.07, "6a6468", Kit.STEEL, 0.5, 8)
	k.rod(o + Vector3(0, 1.95, 0), o + Vector3(0.62, 2.62, 0), 0.05, "6a6468", Kit.STEEL, 0.5, 6)
	k.lathe(o + Vector3(0, 2.70, 0), [Vector2(0.12, 0), Vector2(0.11, 0.08), Vector2(0, 0.12)], "5d4a48", Kit.STEEL, 0.6, Basis.IDENTITY, 10)
	k.rod(Vector3(HOOK.x, TOP + 2.66, HOOK.z), Vector3(HOOK.x, HOOK.y + 0.24, HOOK.z), 0.022, "3a3034", Kit.STEEL, 0.4, 5)


## An old coach of the north shore line with a stove in it, and the toll booth it leans on. From out here only their roofs.
func stall(k: Kit) -> void:
	var a := -11.3
	var b := -3.5
	var z := -3.6
	k.box(Vector3((a + b) * 0.5, 2.0, z - 1.2), Vector3(b - a, 2.4, 2.4), "3d8784", Kit.PAINT, 0.7)
	k.box(Vector3((a + b) * 0.5, 3.0, z + 0.01), Vector3(b - a, 0.14, 0.06), T.CREAM, Kit.PAINT, 0.7)
	for i in 9:                            # windows, two of them boarded up
		var x := a + 0.35 + i * 0.80
		k.box(Vector3(x + 0.33, 3.38, z + 0.01), Vector3(0.66, 0.60, 0.04), GLASS if i not in [2, 6] else "8a6a50", Kit.PAINT if i not in [2, 6] else Kit.WOOD, 0.1)
		k.box(Vector3(x - 0.05, 3.38, z + 0.03), Vector3(0.11, 0.66, 0.06), T.CREAM, Kit.PAINT, 0.6)
	k.box(Vector3((a + b) * 0.5, 3.78, z + 0.02), Vector3(b - a, 0.18, 0.08), "3d8784", Kit.PAINT, 0.6)
	# The roof: rounded, cream once, sheets let in where it leaked
	for i in 8:
		var x0 := lerpf(a, b, i / 8.0)
		var x1 := lerpf(a, b, (i + 1) / 8.0)
		var tone: String = [T.CREAM, T.CREAM, "b0563c", T.CREAM, "8a9aa0", T.CREAM, T.CREAM, "b0563c"][i]
		for s in [[0.06, 3.86, -0.30, 4.12], [-0.30, 4.12, -1.20, 4.24], [-1.20, 4.24, -2.10, 4.12]]:
			k.quad(Vector3(x0 + 0.01, s[1], z + s[0]), Vector3(x1 - 0.01, s[1], z + s[0]), Vector3(x1 - 0.01, s[3], z + s[2]), Vector3(x0 + 0.01, s[3], z + s[2]), tone, Kit.PAINT, 0.75)
	k.rod(Vector3(a + 0.4, 4.42, z - 0.6), Vector3(-6.6, 4.42, z - 0.6), 0.035, T.IRON, Kit.STEEL, 0.5, 6)      # the rack and what is still up there
	for i in 6:
		k.rod(Vector3(a + 0.5 + i * 0.8, 4.10, z - 0.6), Vector3(a + 0.5 + i * 0.8, 4.42, z - 0.6), 0.03, T.IRON, Kit.STEEL, 0.5, 5)
	k.box(Vector3(-10.2, 4.55, z - 1.1), Vector3(1.1, 0.55, 0.8), "8d5b3b", Kit.WOOD, 0.7, Kit.turn(0.1))
	k.box(Vector3(-8.9, 4.47, z - 1.0), Vector3(0.9, 0.42, 0.7), "6e7c84", Kit.PAINT, 0.7, Kit.turn(-0.2))
	k.tyre(Vector3(-7.6, 4.40, z - 1.1), 0.46, 0.24)
	k.rod(Vector3(-4.7, 4.1, z - 1.1), Vector3(-4.7, 5.65, z - 1.1), 0.13, T.IRON, Kit.STEEL, 0.7, 10)      # the stove
	k.lathe(Vector3(-4.7, 5.62, z - 1.1), [Vector2(0.16, 0), Vector2(0.16, 0.08), Vector2(0.27, 0.15), Vector2(0, 0.34)], T.RUST, Kit.PAINT, 0.7, Basis.IDENTITY, 10)
	# The booth
	k.box(Vector3(-12.35, 2.2, z - 1.0), Vector3(1.9, 2.8, 2.0), "9a8f8a", Kit.STONE, 0.7)
	for i in 3:
		k.fluted(Vector3(-13.5 + i * 0.78, 3.52, z + 0.35), Vector3(0.82, 0, 0), Vector3(0, 0.75, -1.35), [T.RUST, "6d6470", T.TEAL][i], 0.6)


## The brick clock tower. It told the harbour the time and the tide; now it carries the wind generator.
func clock_tower(k: Kit) -> void:
	k.push(Transform3D(Kit.turn(0.42), Vector3(-15.25, ROAD, -7.6)))
	var w := 3.5
	var h := 11.3
	k.box(Vector3(0, h * 0.5, 0), Vector3(w - 0.36, h, w - 0.36), "6a3a38", Kit.BRICK, 0.3)
	var clock := Vector2(w * 0.5, 9.55)
	for face: float in [0.0, -PI / 2]:
		k.push(Transform3D(Kit.turn(face), Kit.turn(face) * Vector3(-w * 0.5, 0, w * 0.5)))
		k.brickwork(w, func(_x: float) -> float: return h, 0.36, T.BRICK, func(x: float, y: float) -> bool:
			return Vector2(x, y).distance_to(clock) < 1.0 or absf(x - w * 0.5) < 0.34 and (y > 3.6 and y < 5.2 or y > 6.4 and y < 7.8), 0.17, 0.42)
		for y in [[3.6, 1.6], [6.4, 1.4]]:
			k.box(Vector3(w * 0.5, y[0] + y[1] * 0.5, -0.12), Vector3(0.70, y[1], 0.1), GLASS, Kit.PAINT, 0.0)
			k.box(Vector3(w * 0.5, y[0] - 0.08, 0.05), Vector3(1.0, 0.16, 0.5), T.STONE[3], Kit.STONE, 0.6)
			k.box(Vector3(w * 0.5, y[0] + y[1] + 0.10, 0.02), Vector3(1.0, 0.22, 0.42), T.STONE[1], Kit.STONE, 0.6)
		for y: float in [2.6, 8.15]:
			k.box(Vector3(w * 0.5, y, 0.03), Vector3(w + 0.16, 0.22, 0.42), "a9a2a6", Kit.STONE, 0.6)
		for i in 30:                       # dressed stone up the corners
			var l := 0.52 if i % 2 else 0.34
			for x: float in [l * 0.5 - 0.02, w - l * 0.5 + 0.02]:
				k.box(Vector3(x, 0.19 + i * 0.375, 0.02), Vector3(l, 0.35, 0.40), k.pick(T.STONE), Kit.STONE, 0.6)
		var o := Vector3(clock.x, clock.y, 0.02)
		k.lathe(o, [Vector2(1.10, 0), Vector2(1.10, 0.16), Vector2(0.93, 0.18), Vector2(0.91, 0.08), Vector2(0, 0.08)], "a9a2a6", Kit.PAINT, 0.3, Kit.turn(0, PI / 2), 26, ["8f8a92", "a9a2a6", "6a6472", "e6dcc6"])
		for i in 12:
			var way := Kit.turn(0, 0, -TAU * i / 12.0)
			k.box(o + way * Vector3(0, 0.74, 0.10), Vector3(0.10 if i % 3 == 0 else 0.06, 0.24 if i % 3 == 0 else 0.15, 0.03), "3a3440", Kit.PAINT, 0.0, way)
		for hand in [[-TAU * 8.8 / 12.0, 0.48, 0.12], [-TAU * 0.80, 0.70, 0.08]]:      # ten to nine
			var way := Kit.turn(0, 0, hand[0])
			k.box(o + way * Vector3(0, hand[1] * 0.42, 0.13), Vector3(hand[2], hand[1], 0.03), "2c2733", Kit.PAINT, 0.0, way)
		k.pop()
	k.box(Vector3(0, h + 0.14, 0), Vector3(w + 0.55, 0.30, w + 0.55), "a9a2a6", Kit.STONE, 0.6)
	k.box(Vector3(0, h - 0.12, 0), Vector3(w + 0.30, 0.22, w + 0.30), T.STONE[2], Kit.STONE, 0.6)
	for s in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
		k.box(Vector3(s[0] * (w * 0.5 + 0.04), h + 0.72, s[1] * (w * 0.5 + 0.04)), Vector3(0.50, 0.88, 0.50), k.pick(T.STONE), Kit.STONE, 0.7)
		k.box(Vector3(s[0] * (w * 0.5 + 0.04), h + 1.20, s[1] * (w * 0.5 + 0.04)), Vector3(0.62, 0.12, 0.62), "a9a2a6", Kit.STONE, 0.6)
	for x: float in [-1.15, -0.4, 0.4, 1.15]:
		k.box(Vector3(x, h + 0.55, w * 0.5 + 0.04), Vector3(0.22, 0.54, 0.24), k.pick(T.BRICK), Kit.BRICK, 0.5)
		k.box(Vector3(-w * 0.5 - 0.04, h + 0.55, x), Vector3(0.24, 0.54, 0.22), k.pick(T.BRICK), Kit.BRICK, 0.5)
	for q in [[0, 1], [-1, 0]]:
		k.box(Vector3(q[0] * (w * 0.5 + 0.04), h + 0.90, q[1] * (w * 0.5 + 0.04)), Vector3(w - 0.3 if q[0] == 0 else 0.34, 0.14, 0.34 if q[0] == 0 else w - 0.3), T.STONE[3], Kit.STONE, 0.6)
	k.pop()
	# Four legs that lean on each other
	var hub := Vector3(-15.25, 15.45, -7.6)
	for s in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
		k.beam(Vector3(-15.25 + s[0] * 0.75, ROAD + h + 0.3, -7.6 + s[1] * 0.75), hub + Vector3(s[0] * 0.10, -0.2, s[1] * 0.10), 0.10, 0.10, "7e6a62", Kit.STEEL, 0.7)
	for i in 3:
		var y0 := ROAD + h + 0.35 + i * 0.95
		var r0 := lerpf(0.75, 0.10, i / 3.1)
		var r1 := lerpf(0.75, 0.10, (i + 1) / 3.1)
		k.beam(Vector3(-15.25 - r0, y0, -6.9), Vector3(-15.25 + r1, y0 + 0.95, -6.9), 0.05, 0.05, "7e6a62", Kit.STEEL, 0.6)
		k.beam(Vector3(-15.25 + r0, y0, -6.9), Vector3(-15.25 - r1, y0 + 0.95, -6.9), 0.05, 0.05, "7e6a62", Kit.STEEL, 0.6)
	k.lathe(hub + Vector3(0, 0.08, -0.35), [Vector2(0, 0), Vector2(0.17, 0.04), Vector2(0.20, 0.40), Vector2(0.10, 0.72), Vector2(0, 0.74)], "8f8a92", Kit.PAINT, 0.5, Kit.turn(0, PI / 2), 12)
	k.cable(Vector3(-14.4, ROAD + h + 0.7, -6.3), Vector3(-3.95, 9.44, -7.97), 0.8, 0.062, "2c2430", 22)
	k.beam(Vector3(-13.6, 9.38, -8.3), Vector3(-10.8, 9.42, -8.3), 0.10, 0.12, "7e6a62", Kit.STEEL, 0.7)      # the arm that carries the wires of places/garage over to here
	k.beam(Vector3(-13.6, 8.2, -8.3), Vector3(-11.9, 9.36, -8.3), 0.07, 0.07, "7e6a62", Kit.STEEL, 0.7)
	for dx: float in [-0.9, -0.4, 0.7]:
		k.lathe(Vector3(-11.92 - dx, 9.44, -8.35), [Vector2(0.05, 0), Vector2(0.09, 0.05), Vector2(0.06, 0.10), Vector2(0.03, 0.18)], "8fb0a6", Kit.PAINT, 0.1, Basis.IDENTITY, 8)


func sails(k: Kit) -> void:
	for i in 3:
		k.push(Transform3D(Kit.turn(0, 0, TAU * i / 3.0 + 0.35), Vector3.ZERO))
		k.quad(Vector3(-0.05, 0.12, 0.02), Vector3(0.13, 0.12, 0.02), Vector3(0.05, 1.85, 0.02), Vector3(-0.05, 1.85, 0.02), T.CREAM, Kit.PAINT, 0.5)
		k.quad(Vector3(0.13, 0.12, 0.01), Vector3(-0.05, 0.12, 0.01), Vector3(-0.05, 1.85, 0.01), Vector3(0.05, 1.85, 0.01), T.CREAM, Kit.PAINT, 0.5)
		k.pop()
	k.lathe(Vector3(0, 0, -0.04), [Vector2(0.16, 0), Vector2(0.14, 0.12), Vector2(0, 0.20)], T.RUST, Kit.PAINT, 0.4, Kit.turn(0, PI / 2), 10)


## The pumps, and the rusty tank on its legs that everybody drinks from.
func water_station(k: Kit) -> void:
	k.push(Transform3D(Basis.IDENTITY, Vector3(-23.4, ROAD, -5.0)))
	Walls.masonry(k, 5.0, 3.7, [Rect2(1.0, 2.1, 0.9, 0.9), Rect2(3.0, 2.1, 0.9, 0.9)], 1.6, 0.8)
	for x: float in [1.0, 3.0]:
		_window(k, x, 2.1, 0.9, 0.9, 2, 2, T.DEEP)
	k.box(Vector3(2.5, 3.82, -1.6), Vector3(5.5, 0.26, 4.0), "a9a2a6", Kit.STONE, 0.7)
	k.box(Vector3(4.3, 4.25, -1.4), Vector3(0.7, 0.62, 0.7), "6e7c84", Kit.PAINT, 0.8)
	k.pop()
	var o := Vector3(-27.1, ROAD, -8.4)
	var r := 2.35
	var deck := 7.7
	for s in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
		k.beam(o + Vector3(s[0] * 2.0, 0, s[1] * 2.0), o + Vector3(s[0] * 1.55, deck, s[1] * 1.55), 0.26, 0.26, "7d5a4c", Kit.STEEL, 0.9)
	for i in 3:                            # ties and crosses, one lap for each third
		var y0 := deck * i / 3.0
		var y1 := deck * (i + 1) / 3.0
		var w0 := lerpf(2.0, 1.55, i / 3.0)
		var w1 := lerpf(2.0, 1.55, (i + 1) / 3.0)
		for z: float in [1.0, -1.0]:
			k.beam(o + Vector3(-w1, y1 - 0.1, z * w1), o + Vector3(w1, y1 - 0.1, z * w1), 0.16, 0.16, "7d5a4c", Kit.STEEL, 0.9)
			k.beam(o + Vector3(-w0, y0 + 0.2, z * w0), o + Vector3(w1, y1 - 0.2, z * w1), 0.07, 0.07, "7d5a4c", Kit.STEEL, 0.9)
			k.beam(o + Vector3(w0, y0 + 0.2, z * w0), o + Vector3(-w1, y1 - 0.2, z * w1), 0.07, 0.07, "7d5a4c", Kit.STEEL, 0.9)
	k.lathe(o + Vector3(0, deck, 0), [Vector2(r + 0.55, 0), Vector2(r + 0.55, 0.16), Vector2(r, 0.16)], "8d5b3b", Kit.WOOD, 0.8, Basis.IDENTITY, 24)
	k.lathe(o + Vector3(0, deck + 0.16, 0), [Vector2(r, 0), Vector2(r, 1.1), Vector2(r, 2.2), Vector2(r, 3.3), Vector2(r + 0.14, 3.34), Vector2(r + 0.14, 3.44), Vector2(r * 0.55, 4.05), Vector2(0.35, 4.42), Vector2(0.35, 4.62), Vector2(0, 4.66)],
		"9a5a44", Kit.PAINT, 0.95, Basis.IDENTITY, 24, ["8e4a38", "a9705a", "9a5a44", "6d4a48", "6d4a48", "8a7a7c", "9a8a88", "6d4a48", "8a7a7c"])
	for i in 13:                           # seams
		var a := -PI * 0.5 + PI * i / 12.0
		k.box(o + Vector3(sin(a) * r, deck + 1.8, cos(a) * r), Vector3(0.07, 3.3, 0.07), "6d3f36", Kit.STEEL, 0.9, Kit.turn(a))
	for y: float in [1.26, 2.36]:
		k.lathe(o + Vector3(0, deck + y - 0.05, 0), [Vector2(r + 0.05, 0), Vector2(r + 0.05, 0.11)], "6d3f36", Kit.STEEL, 0.9, Basis.IDENTITY, 24)
	for i in 11:                           # a rail to hold on to
		var a := -PI * 0.5 + PI * i / 10.0
		k.rod(o + Vector3(sin(a) * (r + 0.5), deck + 0.16, cos(a) * (r + 0.5)), o + Vector3(sin(a) * (r + 0.5), deck + 1.12, cos(a) * (r + 0.5)), 0.03, "7e6a62", Kit.STEEL, 0.6, 5)
		if i:
			var c := -PI * 0.5 + PI * (i - 1) / 10.0
			for y: float in [0.66, 1.12]:
				k.rod(o + Vector3(sin(c) * (r + 0.5), deck + y, cos(c) * (r + 0.5)), o + Vector3(sin(a) * (r + 0.5), deck + y, cos(a) * (r + 0.5)), 0.025, "7e6a62", Kit.STEEL, 0.6, 5)
	for x: float in [0.75, 1.20]:          # the ladder
		k.rod(o + Vector3(x, 0, r + 0.1), o + Vector3(x, deck + 1.1, r + 0.1), 0.035, "8f8a92", Kit.STEEL, 0.6, 5)
	for i in 24:
		k.rod(o + Vector3(0.75, 0.3 + i * 0.35, r + 0.1), o + Vector3(1.20, 0.3 + i * 0.35, r + 0.1), 0.025, "8f8a92", Kit.STEEL, 0.6, 5)
	# The thick pipe from the pumps up into the tank
	var bend := [o + Vector3(6.6, 3.9, 2.0), o + Vector3(6.6, 9.4, 2.0), o + Vector3(6.35, 9.85, 2.0), o + Vector3(5.9, 10.0, 2.0), o + Vector3(1.9, 10.0, 1.4)]
	for i in bend.size() - 1:
		k.rod(bend[i], bend[i + 1], 0.24, "8a5a48", Kit.STEEL, 0.9, 10)
	for p: Vector3 in [o + Vector3(6.6, 5.4, 2.0), o + Vector3(6.6, 7.6, 2.0)]:
		k.lathe(p, [Vector2(0.24, 0), Vector2(0.36, 0), Vector2(0.36, 0.16), Vector2(0.24, 0.16)], "6d4a48", Kit.STEEL, 0.8, Basis.IDENTITY, 12)


## The light keeper lived out here. A storm took half the roof.
func keepers_house(k: Kit) -> void:
	k.push(Transform3D(Kit.turn(0.16), Vector3(-36.6, ROAD, -3.4)))
	var top := func(x: float) -> float: return 3.0 + 1.9 * smoothstep(1.7, 0.6, x) * smoothstep(-0.4, 0.6, x) + 1.1 * smoothstep(3.6, 4.6, x) - 0.5 * smoothstep(5.0, 5.4, x) + 0.22 * sin(x * 5.0)
	k.ashlar(5.4, top, 0.46, T.STONE, 0.36, 0.5, 0.95)
	k.box(Vector3(2.7, 1.2, -0.05), Vector3(5.3, 2.4, 0.3), "57536a", Kit.STONE, 0.3)
	for i in 5:                            # rafters over what is left, bare on the right
		var x := 0.35 + i * 1.12
		k.beam(Vector3(x, 2.9 + (0.0 if i < 3 else -0.3), 0.25), Vector3(x + 0.1 * i, 4.9 - (0.0 if i < 3 else 0.35 * i - 0.6), -2.4), 0.12, 0.16, T.OAK, Kit.WOOD, 0.6)
	k.beam(Vector3(0.1, 4.95, -2.4), Vector3(4.4, 4.75, -2.4), 0.14, 0.18, T.OAK, Kit.WOOD, 0.6)
	for i in 2:
		k.fluted(Vector3(0.1 + i * 0.95, 3.0, 0.32), Vector3(1.0, 0, 0), Vector3(0.02, 1.95, -2.7), ["6d6470", T.RUST][i], 0.8)
	k.pop()
	k.rod(Vector3(-35.4, 4.0, -5.2), Vector3(-35.4, 6.5, -5.2), 0.16, T.IRON, Kit.STEEL, 0.7, 9)


## The back of the repair shop, which nobody sees from the street. In the shop's own metres.
func shop_back(k: Kit) -> void:
	var x0 := -2.62
	var x1 := 4.75
	k.push(Transform3D(Kit.turn(PI), Vector3(x1, 0, -4.2)))
	var boards := Rect2(2.1, 0.0, 2.9, 3.55)      # boats went in and out here once
	Walls.masonry(k, x1 - x0, 5.6, [boards, Rect2(0.55, 2.7, 0.95, 0.9), Rect2(5.75, 2.7, 0.95, 0.9)], 1.9, 0.86)
	for x: float in [0.55, 5.75]:
		_window(k, x, 2.7, 0.95, 0.9, 2, 2, T.DEEP)
	k.box(Vector3(3.55, 1.78, -0.34), Vector3(3.1, 3.7, 0.10), "1a1824", Kit.WOOD, 0.0)
	for i in 10:
		k.box(Vector3(2.24 + i * 0.29, 1.78 - 0.04 * (i % 3), -0.10), Vector3(0.27, 3.5, 0.07), Color(["3d8784", "8d5b3b", "8d5b3b", "e9d6aa", "8d5b3b", "7d6a66", "3d8784", "8d5b3b", "b4492d", "7d6a66"][i]).lerp(Color("5b5560"), 0.35), Kit.WOOD, 0.8)
	for y: float in [1.2, 2.9]:
		k.box(Vector3(3.55, y, -0.03), Vector3(3.0, 0.20, 0.07), T.OAK, Kit.WOOD, 0.7, Kit.turn(0, 0, 0.02))
	k.box(Vector3(3.55, 3.68, 0.02), Vector3(3.3, 0.24, 0.36), T.STONE[3], Kit.STONE, 0.6)
	k.rod(Vector3(5.35, 0, 0.12), Vector3(5.35, 5.5, 0.12), 0.07, "7b4038", Kit.PAINT, 0.8, 7)
	k.pop()
	# The slope towards the sea, in the same scrap as the other one
	var eave := Vector3(0, 5.55, -4.55)
	var v := Vector3(0, 6.46, -2.75) - eave
	var row := "RRTRCCRTTR"
	var w := (x1 - x0) / row.length()
	for i in row.length():
		var tone: String = {"R": T.RUST, "T": T.TEAL, "C": T.CREAM}[row[i]]
		k.fluted(Vector3(x1 - i * w + 0.03, eave.y - k.r(0.0, 0.06), eave.z), Vector3(-w - 0.07, 0, 0), v, Color(tone).lerp(Color("8a6a62"), k.r(0.0, 0.2)), k.r(0.3, 0.7))
	k.beam(Vector3(x0, eave.y - 0.10, eave.z), Vector3(x1, eave.y - 0.10, eave.z), 0.09, 0.22, T.DEEP, Kit.PAINT, 0.6)
	# The weigh house, and the side of the wheelhouse that looks at the sea again
	k.push(Transform3D(Kit.turn(PI), Vector3(-2.05, 0, -4.1)))
	Walls.masonry(k, 4.05, 3.72, [Rect2(1.5, 1.6, 0.95, 1.0)], 1.08, 0.80)
	_window(k, 1.5, 1.6, 0.95, 1.0, 2, 2, T.DEEP)
	k.box(Vector3(2.03, 3.80, 0.0), Vector3(4.3, 0.16, 0.5), T.STONE[3], Kit.STONE, 0.6)
	k.pop()
	k.push(Transform3D(Kit.turn(0.02, 0, 0.018), Vector3(-4.25, Garage.DECK + 0.05, -2.05)) * Transform3D(Kit.turn(PI), Vector3(1.62, 0, -1.32)))
	for lay in [[0.0, 0.24, T.RUST, 0.7], [0.24, 1.10, T.CREAM, 0.62], [1.10, 1.98, GLASS, 0.0], [1.98, 2.22, T.CREAM, 0.55]]:
		k.quad(Vector3(0, lay[0], 0), Vector3(3.24, lay[0], 0), Vector3(3.24, lay[1], 0), Vector3(0, lay[1], 0), lay[2], Kit.PAINT, lay[3])
	for i in 5:
		k.box(Vector3(i * 0.81, 1.54, 0.02), Vector3(0.10, 0.92, 0.07), T.CREAM, Kit.PAINT, 0.5)
	k.box(Vector3(1.62, 0.92, 0.02), Vector3(3.24, 0.10, 0.04), T.TEAL, Kit.PAINT, 0.6)
	k.pop()
	for y: float in [0.48, 0.92]:          # the ship's rail goes all the way round
		k.rod(Vector3(-6.0, Garage.DECK + y, -4.05), Vector3(-2.1, Garage.DECK + y, -4.05), 0.035, T.CREAM, Kit.PAINT, 0.7, 6)
	for i in 5:
		k.rod(Vector3(-6.0 + i * 0.97, Garage.DECK, -4.05), Vector3(-6.0 + i * 0.97, Garage.DECK + 0.98, -4.05), 0.045, T.CREAM, Kit.PAINT, 0.8, 6)


## Two storeys, from the days when the toll was counted there. Its back.
func inn(k: Kit) -> void:
	k.push(Transform3D(Kit.turn(-0.10), Vector3(24.6, ROAD, -8.5)))
	Walls.masonry(k, 10.5, 6.6, [Rect2(1.2, 4.0, 1.0, 1.3), Rect2(4.0, 4.0, 1.0, 1.3), Rect2(6.8, 4.0, 1.0, 1.3)], 3.3, 0.8)
	for x: float in [1.2, 4.0, 6.8]:
		_window(k, x, 4.0, 1.0, 1.3, 2, 3, T.DEEP)
		k.box(Vector3(x - 0.32, 4.65, 0.06), Vector3(0.50, 1.35, 0.06), "5f7a62", Kit.WOOD, 0.7)
		k.box(Vector3(x + 1.32, 4.65, 0.06), Vector3(0.50, 1.35, 0.06), "5f7a62", Kit.WOOD, 0.7)
	k.box(Vector3(5.2, 3.42, 0.04), Vector3(10.7, 0.20, 0.3), T.OAK, Kit.WOOD, 0.7)
	for i in 12:
		k.fluted(Vector3(-0.35 + i * 0.94, 6.45, 0.55), Vector3(0.98, 0, 0), Vector3(0, 2.55, -4.2), [T.RUST, "6d6470", T.RUST, T.TEAL, "6d6470", T.RUST][i % 6], k.r(0.4, 0.85))
	k.beam(Vector3(-0.4, 6.38, 0.52), Vector3(11.0, 6.38, 0.52), 0.12, 0.22, T.OAK, Kit.WOOD, 0.6)
	for x: float in [1.6, 8.2]:
		k.push(Transform3D(Basis.IDENTITY, Vector3(x - 0.45, 7.2, -2.0)))
		k.box(Vector3(0.45, 1.3, -0.45), Vector3(0.8, 2.6, 0.8), "6a3a38", Kit.BRICK, 0.4)
		k.brickwork(0.9, func(_x: float) -> float: return 2.6, 0.10, T.BRICK, Callable(), 0.17, 0.36)
		k.box(Vector3(0.45, 2.68, -0.45), Vector3(1.1, 0.16, 1.1), T.STONE[2], Kit.STONE, 0.6)
		k.lathe(Vector3(0.45, 2.76, -0.45), [Vector2(0.20, 0), Vector2(0.17, 0.42), Vector2(0, 0.42)], "a94f38", Kit.CLAY, 0.4, Basis.IDENTITY, 10)
		k.pop()
	k.pop()


## Cars nobody came back for, one on the other, and the arm that lifts them.
func salvage(k: Kit) -> void:
	for c in [[20.9, 1.9, "b4492d", 0.05], [21.1, 3.1, "8a9aa0", -0.07], [23.4, 1.9, "5f7a62", -0.03]]:
		k.push(Transform3D(Kit.turn(0.2 * float(c[3]) * 10.0, 0, c[3]), Vector3(c[0], c[1], -4.2)))
		k.box(Vector3(0, 0.30, 0), Vector3(3.1, 0.62, 1.5), c[2], Kit.PAINT, 0.85)
		k.box(Vector3(-0.15, 0.82, 0), Vector3(1.7, 0.50, 1.35), Color(c[2]).darkened(0.15), Kit.PAINT, 0.85)
		for x: float in [-0.60, 0.25]:
			k.box(Vector3(x, 0.84, 0.69), Vector3(0.70, 0.34, 0.02), GLASS, Kit.PAINT, 0.0)
		k.pop()
	var foot := Vector3(24.9, ROAD, -6.0)
	k.beam(foot, foot + Vector3(-0.2, 3.6, 0), 0.34, 0.34, "b98a3a", Kit.PAINT, 0.9)
	k.beam(foot + Vector3(-0.1, 3.3, 0), foot + Vector3(-3.7, 5.6, 0.6), 0.26, 0.30, "b98a3a", Kit.PAINT, 0.9)
	k.rod(foot + Vector3(-0.2, 1.6, 0.2), foot + Vector3(-1.6, 4.1, 0.4), 0.09, "8f8a92", Kit.STEEL, 0.7, 7)
	k.rod(foot + Vector3(-3.6, 5.5, 0.6), foot + Vector3(-3.6, 4.2, 0.6), 0.03, T.DARK, Kit.RUBBER, 0.0, 5)
	k.lathe(foot + Vector3(-3.6, 3.9, 0.6), [Vector2(0.30, 0), Vector2(0.34, 0.14), Vector2(0.10, 0.30), Vector2(0, 0.30)], T.IRON, Kit.STEEL, 0.6, Basis.IDENTITY, 10)


## Behind them, further off: the bunkhouse, two storeys of concrete with iron shutters, and the low roofs of Salt Lane. In metres of their own.
func behind(root: Node3D, mat: Material) -> void:
	var k := Kit.new(77)
	var far := func(c: String) -> Color: return Color(c).lerp(Color("5c6478"), 0.55)
	k.box(Vector3(-22.0, 3.9, 0), Vector3(17.0, 7.8, 8.0), far.call("8d8a90"), Kit.STONE, 0.5)
	k.box(Vector3(-22.0, 7.95, 0), Vector3(17.6, 0.35, 8.6), far.call("a9a2a6"), Kit.STONE, 0.6)
	for i in 6:
		for y: float in [4.9, 1.6]:
			k.box(Vector3(-29.0 + i * 2.8, y, 4.03), Vector3(1.5, 1.7, 0.08), far.call("5a5f70"), Kit.CORR, 0.5)
	k.lathe(Vector3(-27.0, 8.1, 1.0), [Vector2(0.9, 0), Vector2(0.9, 1.5), Vector2(0, 1.7)], far.call("7d5a4c"), Kit.PAINT, 0.8, Basis.IDENTITY, 14)
	for h in [[-11.6, 7.0, 3.6, 1.7, T.RUST], [-4.4, 6.4, 3.2, 1.5, "6d6470"], [3.4, 7.6, 3.5, 1.8, T.TEAL], [38.0, 8.0, 3.4, 1.8, T.RUST], [-37.5, 7.0, 3.3, 1.6, "6d6470"]]:
		k.box(Vector3(h[0], h[2] * 0.5, 0), Vector3(h[1] - 0.5, h[2], 5.0), far.call("8a8f97"), Kit.STONE, 0.6)
		var n := int(h[1] / 1.0)
		for i in n:
			k.fluted(Vector3(h[0] - h[1] * 0.5 + i * h[1] / n, h[2] - 0.1, 2.9), Vector3(h[1] / n + 0.04, 0, 0), Vector3(0, h[3], -2.9), far.call(h[4] if i % 3 else "6d6470"), k.r(0.4, 0.8))
		k.box(Vector3(h[0] + h[1] * 0.28, h[2] + h[3] * 0.8, 0.6), Vector3(0.7, 1.9, 0.7), far.call("95463a"), Kit.BRICK, 0.5)
		k.box(Vector3(h[0], h[2] + h[3] - 0.06, 0.02), Vector3(h[1] + 0.2, 0.22, 0.34), far.call("a9a2a6"), Kit.STEEL, 0.5)      # the ridge and the gutter: bare corrugated edges would be a comb from here
		k.box(Vector3(h[0], h[2] - 0.16, 3.0), Vector3(h[1] + 0.2, 0.20, 0.16), far.call("6d6470"), Kit.STEEL, 0.5)
		for i in 2:                        # dark windows: everybody is out by the wall or behind closed shutters
			var x: float = h[0] + (i - 0.5) * h[1] * 0.46
			k.box(Vector3(x, h[2] - 1.28, 2.54), Vector3(1.36, 1.50, 0.10), far.call("b8aca6"), Kit.PAINT, 0.4)
			k.box(Vector3(x, h[2] - 1.28, 2.60), Vector3(1.04, 1.18, 0.06), far.call("2f3550"), Kit.PAINT, 0.2)
			k.box(Vector3(x, h[2] - 1.28, 2.64), Vector3(0.10, 1.18, 0.04), far.call("b8aca6"), Kit.PAINT, 0.3)
	k.bake(root, "behind", mat)
