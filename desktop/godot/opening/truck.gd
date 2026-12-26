extends Node3D
## The old water truck. +Z is the nose, origin on the ground between the axles, the same footprint Travel keeps for a car.
## It answers to Travel like the pickup does: stand() and roll(). One headlamp of its own, the other is the emergency lamp once it is back.
const Kit = preload("res://world/scenic/mesh.gd")
const T = preload("res://world/scenic/tones.gd")
const FRONT := 1.62
const REAR := -1.42
const CAB := "a4513a"
const TANK := "b8b4a2"
const BLUE := "5b8496"
const TOP := 2.62                      # upper edge of the tank

var body := Node3D.new()
var wheels: Array[MeshInstance3D] = []
var lamp_part: MeshInstance3D          # the emergency lamp on its bracket
var burning: Array[MeshInstance3D] = []  # the glass of both lamps while they burn
var cab: MeshInstance3D                # light behind the windows, with three heads in it
var rock := Vector4.ZERO               # on its springs: nose, side and how fast they change
var holed := false
var sink := 0.0                        # how deep the nose is in the mud under the crust


func _init(mat: Material) -> void:
	add_child(body)
	var k := Kit.new(77)
	_chassis(k)
	_nose(k)
	_cab(k)
	_tank(k)
	k.bake(body, "Truck", mat)
	for z: float in [FRONT, REAR]:
		for s: float in [-1.0, 1.0]:
			var w := Kit.new(5)
			w.tyre(Vector3.ZERO, 0.52, 0.34 if z == FRONT else 0.50, Kit.turn(0, 0, -s * PI / 2), "2b2833", "b9a88a")
			var m := w.bake(self, "Wheel", mat)
			m.position = Vector3(s * (0.96 if z == FRONT else 0.90), 0.52, z)
			wheels.append(m)
	var l := Kit.new(9)
	l.box(Vector3(0, 0, 0), Vector3(0.40, 0.40, 0.22), "c4622e", Kit.PAINT, 0.75)
	l.lathe(Vector3(0, 0, 0.11), [Vector2(0.17, 0), Vector2(0.18, 0.05), Vector2(0.14, 0.05)], "3a3440", Kit.STEEL, 0.2, Kit.turn(0, PI / 2), 14)
	l.lathe(Vector3(0, 0, 0.11), [Vector2(0.14, 0.03), Vector2(0.07, 0.07), Vector2(0, 0.08)], "6d6a72", Kit.STEEL, 0.0, Kit.turn(0, PI / 2), 14)
	l.box(Vector3(0, 0.27, 0), Vector3(0.24, 0.05, 0.05), "3a3440", Kit.STEEL, 0.2)
	lamp_part = l.bake(body, "Emergency lamp", mat)
	lamp_part.position = Vector3(-0.74, 1.13, 2.46)
	lamp_part.hide()
	for s: float in [0.74, -0.74]:
		var g := Kit.new(11)
		g.lathe(Vector3(s, 1.13, 2.41 if s > 0.0 else 2.58), [Vector2(0.15, 0.08), Vector2(0.08, 0.12), Vector2(0, 0.13)] if s > 0.0 else [Vector2(0.14, 0.04), Vector2(0.07, 0.08), Vector2(0, 0.09)], "ffe0a0", Kit.GLOW, 0.0, Kit.turn(0, PI / 2), 14)
		burning.append(g.bake(body, "Glass", mat))
	var c := Kit.new(12)
	_glow(c)
	cab = c.bake(body, "Cab light", mat)


func _chassis(k: Kit) -> void:
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.46, 0.72, -0.15), Vector3(0.14, 0.20, 5.3), "342f3b", Kit.STEEL, 0.5)
		k.box(Vector3(s * 0.98, 0.66, 0.22), Vector3(0.36, 0.34, 0.92), "5d5563", Kit.PAINT, 0.6)   # tool box, step
		k.box(Vector3(s * 1.02, 0.46, 0.80), Vector3(0.34, 0.06, 0.46), "4a4048", Kit.STEEL, 0.5)
	for z: float in [FRONT, REAR]:
		k.rod(Vector3(-0.8, 0.52, z), Vector3(0.8, 0.52, z), 0.09, "4b4351", Kit.STEEL)
	k.box(Vector3(0, 0.62, -2.72), Vector3(2.0, 0.16, 0.14), T.RUST, Kit.PAINT, 0.7)


func _arch(k: Kit, s: float, z: float, r: float, w: float, tint: String) -> void:
	k.skin(func(u: float, v: float) -> Vector3:
		var a := PI * (0.04 + 0.92 * (1.0 - u if s > 0.0 else u))
		return Vector3(s * (0.72 + w * v), 0.52 + sin(a) * r, z + cos(a) * r * 1.06), 14, 3, Vector2(PI * r, w), tint, Kit.PAINT, 0.5)
	for i in 12:
		var a := PI * (0.04 + 0.92 * (i + 0.5) / 12.0)
		k.box(Vector3(s * (0.72 + w), 0.52 + sin(a) * r, z + cos(a) * r * 1.06), Vector3(0.05, 0.07, PI * r / 11.0), Color(tint).darkened(0.12), Kit.PAINT, 0.5, Kit.turn(0, PI / 2 - a))


## A round snout: the bonnet of a lorry nobody has built for two hundred years.
func _nose(k: Kit) -> void:
	var out := func(u: float, v: float) -> Vector3:
		var a := PI * u
		var z := lerpf(1.02, 2.52, v)
		var w := lerpf(0.74, 0.56, v * v)
		var h := lerpf(1.62, 1.42, v * v)
		return Vector3(cos(a) * w, 0.80 + pow(sin(a), 0.62) * (h - 0.80), z)
	k.skin(out, 18, 6, Vector2(2.6, 1.5), CAB, Kit.PAINT, 0.55)
	for i in 5:      # louvres in the flank
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(s * (0.71 - i * 0.012), 1.18, 1.28 + i * 0.15), Vector3(0.05, 0.24, 0.05), "2a2430", Kit.PAINT, 0.0)
	k.beam(Vector3(0, 1.62, 1.02), Vector3(0, 1.43, 2.50), 0.05, 0.04, T.CREAM, Kit.PAINT, 0.4)
	k.box(Vector3(0, 1.10, 2.50), Vector3(0.98, 0.66, 0.10), "231f2a", Kit.PAINT, 0.0)
	for i in 7:
		k.box(Vector3(-0.42 + i * 0.14, 1.10, 2.56), Vector3(0.05, 0.62, 0.05), "a39a98", Kit.STEEL, 0.35)
	k.box(Vector3(0, 1.44, 2.53), Vector3(1.06, 0.07, 0.12), T.CREAM, Kit.PAINT, 0.4)
	k.lathe(Vector3(0, 1.47, 2.48), [Vector2(0.05, 0), Vector2(0.07, 0.04), Vector2(0.03, 0.10), Vector2(0, 0.11)], T.BRASS, Kit.BRONZE, 0.1, Basis.IDENTITY, 8)
	for s: float in [-1.0, 1.0]:
		_arch(k, s, FRONT, 0.66, 0.46, CAB)
	# Its own lamp is left on one side, a bracket with torn wires on the other
	k.lathe(Vector3(0.74, 1.13, 2.38), [Vector2(0.10, -0.10), Vector2(0.19, 0.0), Vector2(0.20, 0.10), Vector2(0.15, 0.10)], "b98a4a", Kit.BRONZE, 0.3, Kit.turn(0, PI / 2), 14)
	k.lathe(Vector3(0.74, 1.13, 2.38), [Vector2(0.15, 0.08), Vector2(0.08, 0.12), Vector2(0, 0.13)], "6d6a72", Kit.STEEL, 0.0, Kit.turn(0, PI / 2), 14)
	k.box(Vector3(-0.74, 1.00, 2.38), Vector3(0.30, 0.05, 0.22), "4a4048", Kit.STEEL, 0.4)
	k.rod(Vector3(-0.62, 1.02, 2.36), Vector3(-0.56, 1.22, 2.44), 0.018, "8f3f2b", Kit.RUBBER, 0.0, 5)
	k.box(Vector3(0, 0.66, 2.70), Vector3(2.05, 0.20, 0.12), "8a7f86", Kit.STEEL, 0.6)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.52, 0.72, 2.60), Vector3(0.10, 0.12, 0.18), "4a4048", Kit.STEEL, 0.4)


func _cab(k: Kit) -> void:
	var z0 := 0.02
	var z1 := 1.06
	for s: float in [-1.0, 1.0]:
		k.plate(Vector3(s * 0.98, 0.78, z0), Vector3(s * 0.98, 0.78, z1), Vector3(s * 0.96, 1.62, z1), Vector3(s * 0.96, 1.62, z0), Vector3(s, 0, 0), CAB, Kit.PAINT, 0.5)
		k.plate(Vector3(s * 0.96, 1.62, z0 + 0.10), Vector3(s * 0.96, 1.62, z1 - 0.06), Vector3(s * 0.86, 2.14, z1 - 0.20), Vector3(s * 0.86, 2.14, z0 + 0.10), Vector3(s, 0.1, 0), "24344a", Kit.PAINT, 0.0)
		k.plate(Vector3(s * 0.965, 1.68, 0.42), Vector3(s * 0.965, 1.68, 0.56), Vector3(s * 0.875, 2.08, 0.46), Vector3(s * 0.875, 2.08, 0.32), Vector3(s, 0.1, 0), "5f8f9c", Kit.PAINT, 0.0)
		for z: float in [z0 + 0.05, z1 - 0.03]:
			k.beam(Vector3(s * 0.97, 1.60, z), Vector3(s * 0.87, 2.18, z - (0.14 if z > 0.5 else 0.0)), 0.08, 0.10, CAB, Kit.PAINT, 0.4)
		k.box(Vector3(s * 1.00, 1.30, 0.24), Vector3(0.04, 0.05, 0.18), "cfc4b4", Kit.STEEL, 0.2)
		k.box(Vector3(s * 0.985, 1.05, 0.54), Vector3(0.02, 0.26, 0.60), T.CREAM, Kit.PAINT, 0.7)
		k.rod(Vector3(s * 0.96, 1.66, 1.08), Vector3(s * 1.20, 1.76, 1.10), 0.02, T.IRON, Kit.STEEL, 0.2, 6)
		k.box(Vector3(s * 1.22, 1.78, 1.10), Vector3(0.10, 0.24, 0.05), T.CREAM, Kit.PAINT, 0.4)
	k.plate(Vector3(-0.94, 1.60, z1), Vector3(0.94, 1.60, z1), Vector3(0.86, 2.14, z1 - 0.18), Vector3(-0.86, 2.14, z1 - 0.18), Vector3(0, 0.4, 1), "24344a", Kit.PAINT, 0.0)
	for u: float in [-0.62, 0.22]:
		k.plate(Vector3(u, 1.65, z1 + 0.01), Vector3(u + 0.16, 1.65, z1 + 0.01), Vector3(u + 0.30, 2.08, z1 - 0.13), Vector3(u + 0.14, 2.08, z1 - 0.13), Vector3(0, 0.4, 1), "5f8f9c", Kit.PAINT, 0.0)
	k.beam(Vector3(0, 1.60, z1 + 0.01), Vector3(0, 2.14, z1 - 0.17), 0.06, 0.05, CAB, Kit.PAINT, 0.3)
	k.box(Vector3(0, 1.20, z1 - 0.01), Vector3(1.94, 0.82, 0.06), CAB, Kit.PAINT, 0.5)
	k.box(Vector3(0, 1.45, z0), Vector3(1.94, 1.36, 0.06), Color(CAB).darkened(0.2), Kit.PAINT, 0.5)
	k.skin(func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 2.0
		return Vector3(x * 0.94, 2.16 + 0.13 * (1.0 - x * x) - 0.05 * absf(v - 0.5), lerpf(1.02, z0 - 0.04, v)), 10, 4, Vector2(1.9, 1.05), T.CREAM, Kit.PAINT, 0.62)
	k.box(Vector3(0, 2.13, 1.02), Vector3(1.90, 0.08, 0.16), T.CREAM, Kit.PAINT, 0.5)
	# What two people carry who live in it: a rolled blanket and a pan
	k.lathe(Vector3(-0.44, 2.38, 0.46), [Vector2(0.0, 0), Vector2(0.13, 0.01), Vector2(0.13, 0.86), Vector2(0, 0.87)], "7b6a52", Kit.CLOTH, 0.2, Kit.turn(0, 0, -PI / 2), 10)
	for x: float in [-0.26, 0.22]:
		k.lathe(Vector3(x, 2.38, 0.46), [Vector2(0.14, 0), Vector2(0.14, 0.05)], "4a3a34", Kit.RUBBER, 0.0, Kit.turn(0, 0, -PI / 2), 10)


## A weak bulb over the dashboard: the panes from inside, and dark against them whoever sits there.
func _glow(k: Kit) -> void:
	var z1 := 1.06
	k.plate(Vector3(-0.90, 1.63, z1 + 0.02), Vector3(0.90, 1.63, z1 + 0.02), Vector3(0.83, 2.10, z1 - 0.14), Vector3(-0.83, 2.10, z1 - 0.14), Vector3(0, 0.4, 1), "a06a3c", Kit.GLOW, 0.0)
	for s: float in [-1.0, 1.0]:
		k.plate(Vector3(s * 0.968, 1.65, 0.14), Vector3(s * 0.968, 1.65, 0.98), Vector3(s * 0.875, 2.10, 0.84), Vector3(s * 0.875, 2.10, 0.14), Vector3(s, 0.1, 0), "8f5a32", Kit.GLOW, 0.0)
		# From the side: brightest under the bulb, dark below the sill, and the one by the window with his cap on
		for q: Array in [[0.14, 0.98, 1.65, 1.74, "6b3220", 0.004], [0.14, 0.50, 1.96, 2.10, "d98a45", 0.004], [0.30, 0.74, 1.65, 1.80, "3a1d22", 0.010], [0.40, 0.62, 1.80, 1.97, "3a1d22", 0.010], [0.38, 0.72, 1.97, 2.01, "3a1d22", 0.010], [0.41, 0.61, 2.01, 2.05, "3a1d22", 0.010]]:
			var low: float = 0.968 - (q[2] - 1.65) * 0.207 + q[5]
			var top: float = 0.968 - (q[3] - 1.65) * 0.207 + q[5]
			k.plate(Vector3(s * low, q[2], q[0]), Vector3(s * low, q[2], q[1]), Vector3(s * top, q[3], q[1]), Vector3(s * top, q[3], q[0]), Vector3(s, 0.1, 0), q[4], Kit.GLOW if q[5] < 0.008 else Kit.CLOTH, 0.0)
	for h: Array in [[-0.50, 1.90, 0.24], [0.46, 1.84, 0.22]]:      # whoever drives sits higher
		k.lathe(Vector3(h[0], h[1] - 0.04, z1 - 0.10), [Vector2(0.0, -0.13), Vector2(0.075, -0.09), Vector2(0.105, 0.0), Vector2(0.095, 0.07), Vector2(0.05, 0.115), Vector2(0.0, 0.125)], "54302c", Kit.CLOTH, -1.0, Basis.IDENTITY, 12)
		k.lathe(Vector3(h[0], 1.63, z1 - 0.06), [Vector2(0.25, 0.0), Vector2(0.235, 0.06), Vector2(0.17, 0.115), Vector2(0.07, 0.15), Vector2(0.0, 0.16)], "54302c", Kit.CLOTH, -1.0, Basis.IDENTITY, 14)


## The tank: an oval barrel in three straps, a stripe of blue and a drop of water so faded that one has to know it is there.
func _tank(k: Kit) -> void:
	var o := Vector3(0, 1.70, -2.66)
	k.push(Transform3D(Basis.from_scale(Vector3(1.16, 0.90, 1.0)), o))
	var rot := Kit.turn(0, PI / 2)
	k.lathe(Vector3.ZERO, [Vector2(0, -0.02), Vector2(0.62, 0.0), Vector2(0.90, 0.08), Vector2(1.0, 0.22), Vector2(1.0, 0.86), Vector2(1.0, 1.62), Vector2(1.0, 2.36), Vector2(0.90, 2.50), Vector2(0.62, 2.58), Vector2(0, 2.60)], TANK, Kit.PAINT, 0.62, rot, 26)
	for z: float in [0.40, 1.28, 2.18]:
		k.lathe(Vector3(0, 0, z), [Vector2(1.0, -0.05), Vector2(1.035, -0.04), Vector2(1.035, 0.04), Vector2(1.0, 0.05)], T.RUST if z != 1.28 else "7a7480", Kit.PAINT, 0.7, rot, 26)
	k.pop()
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 1.155, 1.70, -1.36), Vector3(0.03, 0.22, 2.10), BLUE, Kit.PAINT, 0.75)
		k.box(Vector3(s * 0.62, 0.92, -1.36), Vector3(0.16, 0.24, 2.5), "4a4048", Kit.STEEL, 0.5)
		_arch(k, s, REAR, 0.66, 0.46, "6d6570")
		# the drop
		for i in 6:
			var h := 0.05 + 0.055 * i
			k.box(Vector3(s * 1.175, 2.0 - i * 0.055, -1.36), Vector3(0.012, 0.056, h if i < 5 else 0.20), T.CREAM, Kit.PAINT, 0.5)
	k.lathe(Vector3(0, 2.56, -1.10), [Vector2(0.30, 0), Vector2(0.30, 0.10), Vector2(0.33, 0.10), Vector2(0.33, 0.15), Vector2(0.10, 0.19), Vector2(0, 0.19)], "7a7480", Kit.STEEL, 0.5, Basis.IDENTITY, 16)
	k.rod(Vector3(-0.14, 2.77, -1.10), Vector3(0.14, 2.77, -1.10), 0.025, T.RUST, Kit.STEEL, 0.3, 6)
	k.box(Vector3(0.0, 2.58, -1.95), Vector3(0.62, 0.05, 1.10), "6d6570", Kit.STEEL, 0.5)
	for i in 5:      # ladder at the back
		k.rod(Vector3(-0.62, 0.98 + i * 0.30, -2.80), Vector3(-0.26, 0.98 + i * 0.30, -2.80), 0.022, "57505c", Kit.STEEL, 0.4, 6)
	for x: float in [-0.62, -0.26]:
		k.rod(Vector3(x, 0.86, -2.80), Vector3(x, 2.40, -2.76), 0.026, "57505c", Kit.STEEL, 0.4, 6)
	k.lathe(Vector3(0.34, 1.14, -2.70), [Vector2(0.09, 0), Vector2(0.09, 0.22), Vector2(0.12, 0.22), Vector2(0.12, 0.28), Vector2(0.06, 0.28)], T.BRASS, Kit.BRONZE, 0.3, Kit.turn(0, -PI / 2), 12)
	k.lathe(Vector3(0.34, 1.32, -2.82), [Vector2(0.12, 0), Vector2(0.14, 0.02), Vector2(0.12, 0.04), Vector2(0.10, 0.02), Vector2(0.12, 0)], T.RUST, Kit.PAINT, 0.4, Basis.IDENTITY, 12)
	var hose := []      # coiled at the side
	for i in 27:
		var a := i * 0.72
		hose.append(Vector3(1.12 + 0.012 * i * 0.3, 1.16 + sin(a) * 0.24, -0.34 + cos(a) * 0.24))
	k.hose(hose, 0.045, "39506a")


func stand(at: Vector2, heading: float, _floor := Callable()) -> void:
	position = Vector3(at.x, 0, at.y)
	rotation = Vector3(0, heading + PI * 0.5, 0)


func roll(distance: float, time: float, speed: float) -> void:
	for w in wheels:
		w.rotate_x(distance / 0.52)
	body.position.y = sin(time * 15.0) * minf(0.016, absf(speed) * 0.003)


## A knock: nose up is positive, then to the side.
func kick(nose: float, side: float) -> void:
	rock.z -= nose * 9.0
	rock.w += side * 9.0


func tick(dt: float) -> void:
	var left := minf(dt, 0.1)
	while left > 0.0:
		var h := minf(left, 1.0 / 120.0)
		rock.z += (-88.0 * rock.x - 7.0 * rock.z) * h
		rock.w += (-88.0 * rock.y - 7.0 * rock.w) * h
		rock.x += rock.z * h
		rock.y += rock.w * h
		left -= h
	body.rotation = Vector3(rock.x + sink * 0.13, 0, rock.y + sink * 0.05)


## Where a point of the truck lies in the world.
func at(p: Vector3) -> Vector3:
	return transform * (body.transform * p)


const HOLE := Vector3(1.17, 1.46, -2.02)
