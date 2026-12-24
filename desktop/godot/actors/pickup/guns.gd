extends RefCounted
## Weapons that drop onto any vehicle's mount. The vehicle keeps the mount, the weapon brings everything above it.
## Origin of a head is the middle of the ring it sits on, +Z is where it fires.
const Kit = preload("res://world/scenic/mesh.gd")
const T = preload("res://world/scenic/tones.gd")
const RING_RADIUS := 0.54
const MARK := "e0a23c"      # every mating ring, large or small, is painted this colour
const OLIVE := "6f7050"
const PLATE := "7d7d56"
const PRIMER := "a4553a"
const SLATE := "5d6f88"
const STEEL := "4b4351"


## The half of the joint that belongs to the vehicle.
static func mount(k: Kit, o: Vector3) -> void:
	k.lathe(o + Vector3(0, -0.10, 0), [Vector2(RING_RADIUS + 0.06, 0), Vector2(RING_RADIUS + 0.06, 0.05), Vector2(RING_RADIUS, 0.05), Vector2(RING_RADIUS, 0.10), Vector2(RING_RADIUS - 0.12, 0.10), Vector2(RING_RADIUS - 0.12, 0.03), Vector2(0, 0.03)], MARK, Kit.PAINT, 0.35, Basis.IDENTITY, 24,
		[MARK, MARK, MARK, MARK, STEEL, "2a2631", "2a2631"])
	for i in 12:
		var a := TAU * i / 12.0
		k.box(o + Vector3(sin(a) * (RING_RADIUS + 0.03), -0.04, cos(a) * (RING_RADIUS + 0.03)), Vector3(0.05, 0.04, 0.05), "e9dcc4", Kit.STEEL, 0.0, Kit.turn(a))


static func collar(k: Kit) -> void:
	k.lathe(Vector3.ZERO, [Vector2(0, 0), Vector2(RING_RADIUS, 0), Vector2(RING_RADIUS, 0.09), Vector2(0, 0.09)], MARK, Kit.PAINT, 0.35, Basis.IDENTITY, 24)


## The small joint, for a machine gun. Also belongs to the vehicle.
static func small_seat(k: Kit, o: Vector3) -> void:
	k.lathe(o, [Vector2(0.17, 0), Vector2(0.17, 0.06), Vector2(0.10, 0.07), Vector2(0, 0.07)], MARK, Kit.PAINT, 0.3, Basis.IDENTITY, 14)


## Pass parts to have the barrel kept apart in parts.barrel, so it can slide when it fires; parts.pivot is where it goes.
static func head(k: Kit, kind: String, parts := {}, apart := false) -> void:
	collar(k)
	match kind:
		"howitzer":
			howitzer(k)
		"twin":
			twin(k)
		_:
			long_gun(k, parts, apart)


## Armour piercing: a low wedge and a barrel that reaches past the windscreen.
static func long_gun(k: Kit, parts := {}, apart := false) -> void:
	var low := [Vector2(-0.44, 0.60), Vector2(0.44, 0.60), Vector2(0.72, 0.12), Vector2(0.60, -0.70), Vector2(-0.60, -0.70), Vector2(-0.72, 0.12)]
	var waist := [Vector2(-0.48, 0.70), Vector2(0.48, 0.70), Vector2(0.82, 0.14), Vector2(0.66, -0.80), Vector2(-0.66, -0.80), Vector2(-0.82, 0.14)]
	var high := [Vector2(-0.34, 0.26), Vector2(0.34, 0.26), Vector2(0.56, -0.02), Vector2(0.48, -0.62), Vector2(-0.48, -0.62), Vector2(-0.56, -0.02)]
	k.tapered(low, waist, 0.06, 0.18, "5f6044", 0.45)
	k.tapered(waist, high, 0.18, 0.53, PLATE, 0.42)
	k.plate(Vector3(0.60, 0.24, 0.47), Vector3(0.80, 0.24, 0.12), Vector3(0.62, 0.47, 0.04), Vector3(0.45, 0.47, 0.25), Vector3(1, 0.3, 0.4), PRIMER, Kit.PAINT, 0.35)
	var g := Vector3(0, 0.33, 0.0)
	k.box(g + Vector3(0, 0, 0.62), Vector3(0.50, 0.28, 0.30), "57583f", Kit.PAINT, 0.4)
	var fwd := Basis(Vector3.RIGHT, PI / 2 - 0.03)
	var from := k.mark()
	k.lathe(g + Vector3(0, 0, 0.74), [Vector2(0.14, 0), Vector2(0.14, 0.40), Vector2(0.09, 0.44), Vector2(0.09, 1.10), Vector2(0.13, 1.13), Vector2(0.13, 1.42), Vector2(0.075, 1.45), Vector2(0.075, 2.20), Vector2(0.14, 2.22), Vector2(0.14, 2.50), Vector2(0.055, 2.50), Vector2(0.055, 2.40)], OLIVE, Kit.PAINT, 0.3, fwd, 12,
		[PLATE, PLATE, OLIVE, STEEL, STEEL, STEEL, OLIVE, "38343f", "38343f", "1d1a24", "1d1a24"])
	k.lathe(g + Vector3(0, 0, 0.74), [Vector2(0.09, 1.86), Vector2(0.09, 1.96)], T.CREAM, Kit.PAINT, 0.4, fwd, 12)
	if apart:
		parts.pivot = k.at * (g + Vector3(0, 0, 0.74))
		parts.barrel = k.cut(from, parts.pivot)
	k.box(Vector3(-0.40, 0.60, 0.10), Vector3(0.20, 0.18, 0.24), STEEL, Kit.PAINT, 0.3)
	k.box(Vector3(-0.40, 0.62, 0.23), Vector3(0.13, 0.08, 0.02), "c8722c", Kit.GLOW, 0.0)
	k.lathe(Vector3(-0.22, 0.53, -0.32), [Vector2(0.24, 0), Vector2(0.24, 0.08), Vector2(0.19, 0.11), Vector2(0, 0.11)], OLIVE, Kit.PAINT, 0.4, Basis.IDENTITY, 16)
	for s: float in [-1.0, 1.0]:
		for i in 3:
			k.rod(Vector3(s * (0.66 + i * 0.03), 0.44, 0.30 - i * 0.16), Vector3(s * (0.77 + i * 0.03), 0.57, 0.44 - i * 0.16), 0.05, "38343f", Kit.PAINT, 0.2, 8)


## High explosive: a fat short barrel cocked at the sky behind a flat shield, shells in the open at the back.
static func howitzer(k: Kit) -> void:
	k.lathe(Vector3(0, 0.08, 0), [Vector2(0.62, 0), Vector2(0.62, 0.08), Vector2(0, 0.08)], STEEL, Kit.STEEL, 0.5, Basis.IDENTITY, 18)
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(s * 0.34, 0.12, -0.42), Vector3(s * 0.34, 0.50, 0.06), 0.09, 0.26, PRIMER, Kit.PAINT, 0.5)
		k.beam(Vector3(s * 0.34, 0.12, 0.36), Vector3(s * 0.34, 0.56, 0.02), 0.09, 0.26, PRIMER, Kit.PAINT, 0.5)
		k.lathe(Vector3(s * 0.30, 0.52, 0.02), [Vector2(0.15, 0), Vector2(0.15, 0.12), Vector2(0.07, 0.15), Vector2(0, 0.15)], T.CREAM, Kit.PAINT, 0.4, Kit.turn(0, 0, -s * PI / 2), 14)
		# Shield, one leaf either side of the barrel
		k.box(Vector3(s * 0.57, 0.52, 0.36), Vector3(0.54, 0.80, 0.06), T.RUST, Kit.PAINT, 0.55, Kit.turn(s * 0.30, -0.22))
		k.box(Vector3(s * 0.585, 0.70, 0.385), Vector3(0.30, 0.07, 0.05), "1d1a24", Kit.PAINT, 0.0, Kit.turn(s * 0.30, -0.22))
		k.box(Vector3(s * 0.57, 0.24, 0.45), Vector3(0.52, 0.09, 0.05), T.CREAM, Kit.PAINT, 0.4, Kit.turn(s * 0.30, -0.22))
	k.box(Vector3(0, 0.16, 0.52), Vector3(0.52, 0.20, 0.06), T.RUST, Kit.PAINT, 0.5, Kit.turn(0, -0.22))
	var up := Basis(Vector3.RIGHT, PI / 2 - 0.42)
	var g := Vector3(0, 0.52, 0.02)
	k.lathe(g, [Vector2(0, -0.44), Vector2(0.24, -0.44), Vector2(0.26, -0.38), Vector2(0.26, 0.24), Vector2(0.20, 0.30), Vector2(0.20, 0.92), Vector2(0.27, 0.95), Vector2(0.27, 1.20), Vector2(0.17, 1.20), Vector2(0.15, 1.02), Vector2(0, 1.02)], STEEL, Kit.PAINT, 0.4, up, 16,
		["38343f", "38343f", PRIMER, PRIMER, "57505c", "57505c", T.CREAM, T.CREAM, "1d1a24", "17141c", "17141c"])
	for x: float in [-0.13, 0.13]:
		k.rod(g + up * Vector3(x, 0.05, -0.27), g + up * Vector3(x, 0.74, -0.27), 0.065, "8a7f86", Kit.STEEL, 0.4, 9)
	# Three fat shells in a rack
	k.box(Vector3(-0.10, 0.18, -0.62), Vector3(0.96, 0.10, 0.34), T.IRON, Kit.STEEL, 0.5)
	for i in 3:
		k.lathe(Vector3(-0.44 + i * 0.32, 0.20, -0.62), [Vector2(0.115, 0), Vector2(0.115, 0.30), Vector2(0.10, 0.38), Vector2(0.03, 0.52), Vector2(0, 0.52)], "c98a3c", Kit.PAINT, 0.3, Basis.IDENTITY, 12, [T.BRASS, T.RUST, T.CREAM, T.CREAM, T.CREAM])


## Quick firing: two thin barrels far apart with a drum on each side.
static func twin(k: Kit) -> void:
	var low := [Vector2(-0.24, 0.50), Vector2(0.24, 0.50), Vector2(0.36, 0.20), Vector2(0.36, -0.62), Vector2(-0.36, -0.62), Vector2(-0.36, 0.20)]
	var high := [Vector2(-0.16, 0.22), Vector2(0.16, 0.22), Vector2(0.26, 0.06), Vector2(0.26, -0.56), Vector2(-0.26, -0.56), Vector2(-0.26, 0.06)]
	k.tapered(low, low, 0.06, 0.38, "46546a", 0.4)
	k.tapered(low, high, 0.38, 0.78, SLATE, 0.45)
	k.box(Vector3(0, 0.56, 0.33), Vector3(0.20, 0.13, 0.05), "c8722c", Kit.GLOW, 0.0, Kit.turn(0, -0.5))
	k.rod(Vector3(-0.66, 0.44, 0.04), Vector3(0.66, 0.44, 0.04), 0.10, STEEL, Kit.STEEL, 0.4, 10)
	var fwd := Basis(Vector3.RIGHT, PI / 2 - 0.10)
	for s: float in [-1.0, 1.0]:
		var o := Vector3(s * 0.54, 0.46, 0.0)
		k.box(o + Vector3(0, 0, -0.16), Vector3(0.22, 0.26, 0.74), SLATE, Kit.PAINT, 0.45)
		k.lathe(o + Vector3(0, 0, 0.20), [Vector2(0.10, 0), Vector2(0.10, 0.62), Vector2(0.05, 0.66), Vector2(0.05, 1.50), Vector2(0.10, 1.68), Vector2(0.06, 1.68), Vector2(0.04, 1.58)], STEEL, Kit.PAINT, 0.3, fwd, 10, ["6d6570", "57505c", STEEL, "38343f", "1d1a24", "1d1a24"])
		for i in 4:
			k.lathe(o + Vector3(0, 0, 0.20), [Vector2(0.115, 0.08 + i * 0.14), Vector2(0.115, 0.13 + i * 0.14)], "2a2631", Kit.PAINT, 0.1, fwd, 10)
		k.lathe(o + Vector3(s * 0.12, 0.10, -0.22), [Vector2(0, 0), Vector2(0.33, 0), Vector2(0.33, 0.20), Vector2(0.27, 0.23), Vector2(0.10, 0.21), Vector2(0, 0.21)], T.CREAM, Kit.PAINT, 0.5, Kit.turn(0, 0, -s * PI / 2), 18, [SLATE, SLATE, T.CREAM, T.RUST, T.CREAM])


## Machine gun worked from inside the cab: a low yoke, a camera eye and a big drum, nothing for a hand to hold.
## Origin on a small seat.
static func machine_gun(k: Kit) -> void:
	k.lathe(Vector3(0, 0.07, 0), [Vector2(0.15, 0), Vector2(0.15, 0.05), Vector2(0.10, 0.07), Vector2(0, 0.07)], STEEL, Kit.STEEL, 0.3, Basis.IDENTITY, 14)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.135, 0.21, 0.0), Vector3(0.05, 0.22, 0.20), PRIMER, Kit.PAINT, 0.45)
	k.box(Vector3(0, 0.25, -0.08), Vector3(0.20, 0.19, 0.60), PLATE, Kit.PAINT, 0.4)
	k.box(Vector3(0, 0.355, -0.10), Vector3(0.14, 0.04, 0.44), "9a8f96", Kit.STEEL, 0.4)
	var fwd := Basis(Vector3.RIGHT, PI / 2 + 0.09)   # rests nose down, or it lines up with the big barrel from the side
	k.lathe(Vector3(0, 0.26, 0.20), [Vector2(0.085, 0), Vector2(0.085, 0.50), Vector2(0.045, 0.52), Vector2(0.045, 0.72), Vector2(0.075, 0.74), Vector2(0.075, 0.84), Vector2(0, 0.84)], "9a8f96", Kit.STEEL, 0.4, fwd, 10, ["a89c9c", "8a7f86", "8a7f86", T.CREAM, T.CREAM, "1d1a24"])
	for i in 4:
		k.lathe(Vector3(0, 0.26, 0.20), [Vector2(0.094, 0.05 + i * 0.12), Vector2(0.094, 0.09 + i * 0.12)], "2a2631", Kit.PAINT, 0.0, fwd, 10)
	# Drum on the outer side, belt over the top
	k.lathe(Vector3(-0.17, 0.24, -0.12), [Vector2(0, 0), Vector2(0.19, 0), Vector2(0.19, 0.15), Vector2(0.14, 0.17), Vector2(0, 0.17)], T.CREAM, Kit.PAINT, 0.5, Kit.turn(0, 0, PI / 2), 16, [T.RUST, T.CREAM, T.RUST, T.CREAM])
	k.beam(Vector3(-0.22, 0.41, -0.08), Vector3(-0.03, 0.385, -0.02), 0.05, 0.13, T.BRASS, Kit.BRONZE, 0.2)
	# Camera eye
	k.box(Vector3(0.21, 0.34, 0.02), Vector3(0.13, 0.13, 0.20), "38343f", Kit.PAINT, 0.3)
	k.box(Vector3(0.21, 0.345, 0.125), Vector3(0.08, 0.06, 0.02), "c8722c", Kit.GLOW, 0.0)
