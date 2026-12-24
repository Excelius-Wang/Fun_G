extends Node3D
## Tinback crab. Two claws, six legs to walk on, and a hind pair turned up over the back that holds on to whatever it found,
## as real carrier crabs do. +Z is its front, the origin is on the ground under it.
## pose() moves it from one stance to another; its feet look after themselves and step when the body has moved on.
const Kit = preload("res://world/scenic/mesh.gd")
const T = preload("res://world/scenic/tones.gd")

signal foot(at: Vector3)

## Stances of the big one. h body height, nose up in radians, back how far it draws back, spread of the feet,
## claws: right claw in body space (the left one mirrored), gape 0 to 1, eye height 0 to 1,
## plate: middle, then turn as yaw, pitch, roll, all in the crab's own space on the ground.
const STANCES := {
	"carry": {"h": 0.86, "nose": 0.02, "back": 0.0, "spread": 1.0, "claw": Vector3(0.80, -0.16, 1.40), "gape": 0.25, "eye": 1.0, "plate": Vector3(0, 1.62, -0.46), "turn": Vector3(0, -1.28, PI / 2)},
	"flat": {"h": 0.16, "nose": 0.0, "back": 0.0, "spread": 0.45, "claw": Vector3(0.50, -0.02, 0.42), "gape": 0.0, "eye": 0.0, "plate": Vector3(0, 0.34, 0), "turn": Vector3(0, -PI / 2 + 0.05, PI / 2 - 0.12)},
	"shut": {"h": 0.58, "nose": -0.10, "back": -0.42, "spread": 1.05, "claw": Vector3(1.10, 0.06, 1.22), "gape": 0.05, "eye": 0.95, "plate": Vector3(0, 0.90, 1.14), "turn": Vector3(0, -0.06, 0.03)},
	"rear": {"h": 1.34, "nose": 1.12, "back": -0.30, "spread": 1.10, "claw": Vector3(1.50, 0.66, 0.98), "gape": 1.0, "eye": 1.0, "plate": Vector3(0, 2.62, -0.86), "turn": Vector3(0, -0.62, PI / 2)},
	"run": {"h": 1.06, "nose": 0.52, "back": 0.0, "spread": 0.95, "claw": Vector3(1.26, 0.46, 1.30), "gape": 0.9, "eye": 0.8, "plate": Vector3(0, 2.30, -0.92), "turn": Vector3(0, -0.90, PI / 2)},
	"strike": {"h": 0.92, "nose": 0.10, "back": 0.30, "spread": 1.0, "claw": Vector3(0.72, -0.22, 1.86), "gape": 0.0, "eye": 0.6, "plate": Vector3(0, 1.98, -0.80), "turn": Vector3(0, -1.05, PI / 2)},
	"hurt": {"h": 0.60, "nose": 0.42, "back": -0.55, "spread": 1.2, "claw": Vector3(1.16, 0.62, 0.62), "gape": 0.7, "eye": 0.25, "plate": Vector3(0, 1.95, -0.90), "turn": Vector3(0, -0.95, PI / 2 + 0.18)},
	"bare": {"h": 0.74, "nose": 0.05, "back": 0.0, "spread": 0.92, "claw": Vector3(0.46, -0.30, 0.98), "gape": 0.0, "eye": 1.0, "plate": Vector3(0, 1.62, -0.46), "turn": Vector3(0, -1.28, PI / 2)},
}
const LEGS := [Vector3(1.62, 0, 0.92), Vector3(1.86, 0, 0.02), Vector3(1.58, 0, -0.86)]   # where the right feet stand
const BULK := 1.28                    # the body against the legs
const HIPS := [Vector3(0.84, -0.06, 0.50), Vector3(0.98, -0.06, 0.02), Vector3(0.82, -0.06, -0.44)]
const THIGH := 0.98
const SHIN := 1.24
const RED := "b3452f"
const DEEP := "7a2f33"
const PALE := "f6dcb4"
const TIP := "3a2a35"
const YOUNG := Color("e8a062")

var big := true
var load_kind := "door"
var skin_mat: ShaderMaterial
var plate_mat: ShaderMaterial
var body := Node3D.new()
var plate: Node3D
var eyes: Array[Node3D] = []
var claws: Array[Dictionary] = []
var legs: Array[Dictionary] = []
var hands: Array[Dictionary] = []    # the hind pair on the plate
var now := {}                         # the stance at this moment
var from := {}
var to := {}
var span := 1.0
var gone := 1.0
var ease_kind := "out"
var clock := 0.0
var mood := 1.0                       # how lively it is while standing
var shiver := 0.0                     # metres the plate shakes
var buried := false                   # only the plate shows, lying on the salt like something thrown away
var air := false                      # thrown: the legs go with the body
var held := true                      # false when the plate is off and lies or flies by itself
var floor_y := 0.0
var last := Vector3.ZERO
var rng := RandomNumberGenerator.new()


## surface is the scene's pixel material; each crab takes its own copies so that a blow lights up only this one.
func _init(surface: ShaderMaterial, is_big := true, carries := "door", seed_value := 5) -> void:
	big = is_big
	load_kind = carries
	rng.seed = seed_value
	clock = seed_value * 1.7
	skin_mat = surface.duplicate()
	plate_mat = surface.duplicate()
	_build()
	set_stance("carry")


## The young ones are paler.
func hue(c) -> Color:
	return Color(c) if big else Color(c).lerp(YOUNG, 0.34)


func materials() -> Array:
	return [skin_mat, plate_mat]


## ---- building

func _build() -> void:
	add_child(body)
	var k := Kit.new(rng.randi() % 900)
	k.push(Transform3D(Basis.from_scale(Vector3(BULK, BULK * 1.08, BULK)), Vector3.ZERO))
	_shell(k)
	k.pop()
	k.bake(body, "Shell", skin_mat)
	for s: float in [-1.0, 1.0]:
		var e := Kit.new(3)
		e.rod(Vector3.ZERO, Vector3(0, 0.40, 0.02), 0.055, "c96a3e", Kit.SHELL, 0.0, 7)
		e.lathe(Vector3(0, 0.37, 0.02), [Vector2(0, 0), Vector2(0.12, 0.02), Vector2(0.155, 0.10), Vector2(0.15, 0.19), Vector2(0.09, 0.28), Vector2(0, 0.31)], "f6e6c8", Kit.CLAY, 0.0, Basis.IDENTITY, 11, ["e0a274", "f6e6c8", "f6e6c8", "f6e6c8", "e0a274"])
		e.lathe(Vector3(0, 0.51, 0.10), [Vector2(0.105, 0.0), Vector2(0.10, 0.05), Vector2(0.06, 0.085), Vector2(0, 0.09)], "17131c", Kit.CLAY, 0.0, Basis(Vector3.RIGHT, PI / 2 - 0.1), 10)
		e.box(Vector3(0.035, 0.56, 0.19), Vector3(0.05, 0.05, 0.03), "ffffff", Kit.CLAY, 0.0)
		var eye := e.bake(body, "Eye", skin_mat)
		eye.position = Vector3(s * 0.26, 0.12, 0.80)
		eyes.append(eye)
		var c := {"side": s, "upper": _limb(0.56, 0.15, 0.12, RED), "fore": _limb(0.52, 0.13, 0.17, RED)}
		_claw(c, 1.75 if s > 0.0 else 1.30)   # one is bigger than the other
		claws.append(c)
		for i in 3:
			var l := {"side": s, "i": i, "thigh": _limb(THIGH, 0.145, 0.095, RED), "shin": _limb(SHIN, 0.105, 0.028, DEEP, true),
				"at": Vector3.ZERO, "from": Vector3.ZERO, "to": Vector3.ZERO, "t": 1.0, "pace": 0.12}
			legs.append(l)
		hands.append({"side": s, "upper": _limb(0.72, 0.075, 0.055, DEEP), "lower": _limb(0.78, 0.06, 0.03, DEEP, true)})
	plate = Node3D.new()
	add_child(plate)
	var p := Kit.new(rng.randi() % 900)
	match load_kind:
		"door":
			_door(p)
		"lid":
			_lid(p)
		"plank":
			_plank(p)
		_:
			_road_sign(p)
	p.bake(plate, "Plate", plate_mat)


## Outline of the shell seen from above, 0 at the front.
static func _rim(a: float) -> Vector2:
	var x := sin(a)
	var z := cos(a)
	var r := pow(pow(absf(x) / 1.0, 2.6) + pow(absf(z) / (0.66 if z > 0.0 else 0.60), 2.6), -1.0 / 2.6)
	# Teeth along the front edge towards the corners
	var f := absf(a if a < PI else a - TAU)
	if f > 0.62 and f < 1.62:
		var tooth := fmod((f - 0.62) * 5.0, 1.0)
		r += 0.075 * (1.0 - tooth) * smoothstep(0.0, 0.12, tooth)
	return Vector2(x, z) * r


func _shell(k: Kit) -> void:
	var height := func(p: Vector2, e: float) -> float:
		var h := 0.40 * pow(maxf(0.0, 1.0 - pow(e, 2.4)), 0.62)
		# Swellings over the stomach and the gills, with a groove between them
		h += 0.055 * exp(-p.distance_squared_to(Vector2(0, 0.06)) * 14.0) * (1.0 - e)
		for s: float in [-1.0, 1.0]:
			h += 0.05 * exp(-p.distance_squared_to(Vector2(s * 0.46, -0.10)) * 12.0) * (1.0 - e)
			h -= 0.035 * exp(-pow((p.x - s * 0.24 - s * 0.10 * p.y) / 0.045, 2.0)) * (1.0 - e)
		return h
	var top := func(u: float, v: float) -> Vector3:
		var e := clampf(1.0 - v, 0.0, 1.0)
		var p := _rim(fposmod(u, 1.0) * TAU) * e
		return Vector3(p.x, float(height.call(p, e)), p.y)
	var tone := func(u: float, v: float) -> Color:
		var e := 1.0 - v
		var c := hue(RED).lerp(hue("c96a3e"), smoothstep(0.55, 1.0, e))
		var p := _rim(fposmod(u, 1.0) * TAU) * e
		c = c.lerp(hue(DEEP), 0.75 * exp(-p.distance_squared_to(Vector2(0, -0.10)) * 5.0))
		return c
	k.skin(top, 56, 9, Vector2(4.6, 0.9), RED, Kit.SHELL, 0.9, tone)
	var under := func(u: float, v: float) -> Vector3:
		var e := clampf(1.0 - v, 0.0, 1.0)
		var p := _rim(fposmod(1.0 - u, 1.0) * TAU) * e
		return Vector3(p.x * 0.985, -0.27 * pow(maxf(0.0, 1.0 - pow(e, 3.0)), 0.7), p.y * 0.985)
	# The pale belly: rings of plates and the flap folded up between the legs
	var belly := func(u: float, v: float) -> Color:
		var e := 1.0 - v
		var p := _rim(fposmod(1.0 - u, 1.0) * TAU) * e
		if e > 0.90:
			return hue(RED)
		var c := Color("f2d8ba")
		if absf(p.x) < 0.20 - 0.10 * (p.y + 0.6) and p.y < 0.30:
			c = Color("e3a583") if fmod((p.y + 2.0) * 7.0, 1.0) > 0.22 else Color("a8604f")
		elif fmod(absf(p.x) * 4.6 + 0.35, 1.0) < 0.12:
			c = Color("c58d72")
		return c
	k.skin(under, 56, 9, Vector2(4.6, 0.9), PALE, Kit.CLAY, 0.0, belly)
	# Mouth plates and sockets
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.085, -0.07, 0.63), Vector3(0.15, 0.20, 0.08), PALE, Kit.SHELL, 0.0, Kit.turn(s * 0.12, -0.15))
		k.box(Vector3(s * 0.20, 0.085, 0.60), Vector3(0.15, 0.09, 0.12), DEEP, Kit.SHELL, 0.0)
		k.rod(Vector3(s * 0.08, 0.06, 0.64), Vector3(s * 0.24, 0.22, 1.02), 0.014, DEEP, Kit.SHELL, 0.0, 5)


## A tapering joint along +Y with a knob at the root.
func _limb(length: float, thick: float, thin: float, tint: String, pointed := false) -> MeshInstance3D:
	var k := Kit.new(rng.randi() % 900)
	var pts := [Vector2(0, -thick * 0.7), Vector2(thick * 0.95, -thick * 0.2), Vector2(thick * 1.12, thick * 0.5), Vector2(thick * 0.86, length * 0.18), Vector2(lerpf(thick, thin, 0.55), length * 0.62), Vector2(thin, length)]
	var tones := ["e0a274", "e0a274", tint, tint, tint]
	if pointed:
		pts[-2] = Vector2(lerpf(thick, thin, 0.62), length * 0.70)
		pts.insert(5, Vector2(thin * 1.6, length * 0.88))
		pts[-1] = Vector2(0.004, length)
		tones = ["e0a274", "e0a274", RED, tint, TIP, TIP]
	k.lathe(Vector3.ZERO, pts, hue(tint), Kit.SHELL, 0.35, Basis.IDENTITY, 7, tones.map(hue))
	return k.bake(self, "Limb", skin_mat)


## Palm with a fixed finger, and the finger that moves. Along +Y, the thumb towards +X of its own frame.
func _claw(c: Dictionary, size: float) -> void:
	var palm := Kit.new(rng.randi() % 900)
	palm.push(Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.62) * size), Vector3.ZERO))
	palm.lathe(Vector3.ZERO, [Vector2(0.05, -0.05), Vector2(0.17, 0.03), Vector2(0.245, 0.20), Vector2(0.23, 0.36), Vector2(0.12, 0.46), Vector2(0, 0.48)], RED, Kit.SHELL, 0.5, Basis.IDENTITY, 9, [DEEP, RED, RED, "c96a3e", "c96a3e"].map(hue))
	palm.lathe(Vector3(-0.10, 0.36, 0), [Vector2(0.105, 0), Vector2(0.085, 0.16), Vector2(0.045, 0.30), Vector2(0.004, 0.40)], PALE, Kit.SHELL, 0.2, Kit.turn(0, 0, -0.16), 7, ["c96a3e", PALE, TIP])
	palm.pop()
	c.palm = palm.bake(self, "Palm", skin_mat)
	var thumb := Kit.new(4)
	thumb.push(Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.62) * size), Vector3.ZERO))
	thumb.lathe(Vector3.ZERO, [Vector2(0.09, -0.03), Vector2(0.09, 0.08), Vector2(0.065, 0.22), Vector2(0.004, 0.42)], PALE, Kit.SHELL, 0.2, Basis.IDENTITY, 7, ["c96a3e", PALE, TIP])
	thumb.pop()
	c.thumb = thumb.bake(c.palm, "Thumb", skin_mat)
	c.thumb.position = Vector3(0.13, 0.34, 0) * size


## ---- what it carries. Drawn standing up, middle at the origin, +Z is the outside.

## Door off the stranded tug: rounded corners, a hole where the porthole was, a wheel and six dogs.
func _door(k: Kit) -> void:
	var half := Vector2(0.70, 0.96)
	var r := 0.24
	var eye := Vector2(0.0, 0.44)
	var hole := 0.235
	var edge := func(a: float) -> Vector2:   # from the porthole outwards to the rounded edge
		var d := Vector2(sin(a), cos(a))
		var lo := 0.0
		var hi := 3.0
		for i in 22:
			var m := (lo + hi) * 0.5
			var p := (eye + d * m).abs() - (half - Vector2(r, r))
			if Vector2(maxf(p.x, 0), maxf(p.y, 0)).length() + minf(maxf(p.x, p.y), 0.0) < r:
				lo = m
			else:
				hi = m
		return eye + d * lo
	var n := 40
	var size := half * 2.0
	for face: float in [1.0, -1.0]:
		var seed_value := k.r(0, 64)
		var z := 0.055 * face
		for i in n:
			var pts: Array = []
			for a: float in [TAU * i / n, TAU * (i + 1) / n]:
				var d := Vector2(sin(a), cos(a))
				pts.append([eye + d * hole, edge.call(a)])
			var q := [pts[0][0], pts[0][1], pts[1][1], pts[1][0]]
			if face > 0.0:
				q.reverse()
			var base: int = k.pos.size()
			for p: Vector2 in q:
				k.vert(Vector3(p.x, p.y, z), Vector3(0, 0, face), Color(T.CREAM) if face > 0.0 else Color("8f6a5a"), p + half, size, Kit.PAINT, 0.62 if face > 0.0 else 0.9, seed_value)
			k.idx.append_array(PackedInt32Array([base, base + 2, base + 1, base, base + 3, base + 2]))
	for i in n:   # the edge all round
		var a: Vector2 = edge.call(TAU * i / n)
		var b: Vector2 = edge.call(TAU * (i + 1) / n)
		k.plate(Vector3(a.x, a.y, -0.055), Vector3(b.x, b.y, -0.055), Vector3(b.x, b.y, 0.055), Vector3(a.x, a.y, 0.055), Vector3(a.x + b.x, a.y + b.y, 0), T.RUST, Kit.STEEL, 0.6)
	# Raised rib a hand inside the edge, in the tug's teal
	for i in n:
		var a: Vector2 = eye + (edge.call(TAU * i / n) - eye) * 0.86
		var b: Vector2 = eye + (edge.call(TAU * (i + 1) / n) - eye) * 0.86
		k.beam(Vector3(a.x, a.y, 0.065), Vector3(b.x, b.y, 0.065), 0.055, 0.05, T.TEAL, Kit.PAINT, 0.35)
	k.lathe(Vector3(eye.x, eye.y, -0.07), [Vector2(hole, 0.0), Vector2(hole + 0.085, 0.0), Vector2(hole + 0.085, 0.17), Vector2(hole + 0.02, 0.19), Vector2(hole - 0.01, 0.16), Vector2(hole - 0.01, 0.0)], T.BRASS, Kit.BRONZE, 0.3, Basis(Vector3.RIGHT, PI / 2), 20)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		k.box(Vector3(eye.x + sin(a) * (hole + 0.05), eye.y + cos(a) * (hole + 0.05), 0.125), Vector3(0.04, 0.04, 0.03), "7a5a34", Kit.STEEL, 0.0, Kit.turn(0, 0, -a))
	# Hand wheel
	var hub := Vector3(0, -0.34, 0.06)
	k.rod(hub, hub + Vector3(0, 0, 0.17), 0.05, T.IRON, Kit.STEEL, 0.3, 8)
	for i in 14:
		var a := TAU * i / 14.0
		var b := TAU * (i + 1) / 14.0
		k.beam(hub + Vector3(sin(a) * 0.22, cos(a) * 0.22, 0.16), hub + Vector3(sin(b) * 0.22, cos(b) * 0.22, 0.16), 0.05, 0.05, T.RUST, Kit.PAINT, 0.3)
	for i in 3:
		var a := PI * i / 3.0 + 0.3
		k.beam(hub + Vector3(sin(a) * 0.21, cos(a) * 0.21, 0.155), hub - Vector3(sin(a) * 0.21, cos(a) * 0.21, -0.155), 0.035, 0.035, T.RUST, Kit.PAINT, 0.3)
	for s: float in [-1.0, 1.0]:   # the dogs that once clamped it
		for y: float in [-0.62, 0.0, 0.66]:
			k.box(Vector3(s * 0.62, y, 0.09), Vector3(0.24, 0.06, 0.06), T.IRON, Kit.STEEL, 0.5, Kit.turn(0, 0, k.r(-0.35, 0.35)))
	for y: float in [-0.52, 0.52]:   # torn hinges
		k.box(Vector3(-0.74, y, 0.0), Vector3(0.12, 0.18, 0.10), T.RUST, Kit.STEEL, 0.8)


## Enamel pot lid.
func _lid(k: Kit) -> void:
	var out := Basis(Vector3.RIGHT, PI / 2)
	k.lathe(Vector3(0, 0, -0.06), [Vector2(0, -0.01), Vector2(0.60, -0.01), Vector2(0.66, 0.0), Vector2(0.67, 0.05), Vector2(0.58, 0.07), Vector2(0.44, 0.17), Vector2(0.20, 0.24), Vector2(0, 0.25)], "dfe6e2", Kit.PAINT, 0.42, out, 24, ["8c98a0", "8c98a0", "2d5a86", "2d5a86", "e9ece2", "e9ece2", "e9ece2"])
	k.lathe(Vector3(0, 0, 0.18), [Vector2(0.05, 0), Vector2(0.05, 0.08), Vector2(0.13, 0.11), Vector2(0.13, 0.19), Vector2(0, 0.22)], "2b2833", Kit.PAINT, 0.2, out, 12)


## Warning sign with a bend in the road on it, bent itself.
func _road_sign(k: Kit) -> void:
	k.push(Transform3D(Kit.turn(0, 0, 0.0), Vector3(0, -0.12, 0)))
	var tri := [Vector2(-0.80, -0.46), Vector2(0.80, -0.46), Vector2(0.0, 0.92)]
	for lay in [[1.0, -0.03, 0.02, "b4492d"], [0.76, 0.02, 0.035, "f0c25a"]]:
		var mid := Vector2(0, 0.0)
		var pts: Array = []
		for p: Vector2 in tri:
			for d: float in [-0.13, 0.13]:   # blunt corners
				var a := p.angle_to_point(Vector2.ZERO) + PI
				pts.append(mid + (p + Vector2(cos(a + PI / 2), sin(a + PI / 2)) * d * 0.7 - p.normalized() * 0.05) * float(lay[0]))
		var n := pts.size()
		var base: int = k.pos.size()
		for p: Vector2 in pts:
			k.vert(Vector3(p.x, p.y, lay[2]), Vector3(0, 0, 1), Color(lay[3]), p + Vector2(0.8, 0.5), Vector2(1.6, 1.4), Kit.PAINT, 0.55, 7.0)
		for i in range(1, n - 1):
			k.idx.append_array(PackedInt32Array([base, base + i + 1, base + i]))
		for i in n:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[(i + 1) % n]
			k.plate(Vector3(a.x, a.y, lay[1]), Vector3(b.x, b.y, lay[1]), Vector3(b.x, b.y, lay[2]), Vector3(a.x, a.y, lay[2]), Vector3(a.x + b.x, a.y + b.y, 0), "7d8088", Kit.STEEL, 0.5)
		if lay[0] == 1.0:
			var back: int = k.pos.size()
			for p: Vector2 in pts:
				k.vert(Vector3(p.x, p.y, lay[1]), Vector3(0, 0, -1), Color("8a8f97"), p + Vector2(0.8, 0.5), Vector2(1.6, 1.4), Kit.STEEL, 0.7, 9.0)
			for i in range(1, n - 1):
				k.idx.append_array(PackedInt32Array([back, back + i, back + i + 1]))
	for s in [[Vector2(-0.06, -0.24), Vector2(-0.06, 0.02)], [Vector2(-0.06, 0.02), Vector2(0.10, 0.20)], [Vector2(0.10, 0.20), Vector2(0.10, 0.36)]]:
		k.beam(Vector3(s[0].x, s[0].y, 0.045), Vector3(s[1].x, s[1].y, 0.045), 0.13, 0.03, "2c2733", Kit.PAINT, 0.3)
	k.pop()


## Two boards of a dinghy with a rope still through them.
func _plank(k: Kit) -> void:
	for i in 3:
		var y := -0.40 + i * 0.36
		k.box(Vector3(k.r(-0.10, 0.10), y, 0), Vector3(1.55 - 0.18 * i, 0.32, 0.08), ["3d8784", "4f9a92", "3d8784"][i], Kit.WOOD, 0.8, Kit.turn(0, 0, k.r(-0.04, 0.04)))
	for x: float in [-0.45, 0.42]:
		k.box(Vector3(x, -0.04, 0.06), Vector3(0.14, 1.06, 0.07), T.OAK, Kit.WOOD, 0.5)
	k.rod(Vector3(-0.60, 0.26, 0.05), Vector3(-0.78, 0.02, 0.10), 0.035, "d8b47a", Kit.CLOTH, 0.0, 6)


## ---- moving

func set_stance(title: String) -> void:
	now = STANCES[title].duplicate()
	to = now.duplicate()
	from = now.duplicate()
	gone = 1.0
	span = 1.0
	_place(0.0)
	for l in legs:
		l.at = _home(l)
		l.t = 1.0
	_place(0.0)


## Moves into a stance within so many seconds. kind: out, in, back (overshoots) or snap.
func pose(title: String, seconds: float, kind := "out") -> void:
	from = now.duplicate()
	to = STANCES[title].duplicate()
	span = maxf(seconds, 0.001)
	gone = 0.0
	ease_kind = kind


func _ease(t: float) -> float:
	match ease_kind:
		"in":
			return t * t * t
		"back":
			var u := t - 1.0
			return 1.0 + 2.6 * u * u * u + 1.6 * u * u
		"snap":
			return 1.0 - pow(1.0 - t, 5.0)
	return 1.0 - pow(1.0 - t, 3.0)


func tick(dt: float) -> void:
	clock += dt
	if gone < 1.0:
		gone = minf(1.0, gone + dt / span)
		var e := _ease(gone)
		for key: String in to:
			now[key] = lerp(from[key], to[key], e)
	_place(dt)


## Where a foot belongs, on the ground.
func _home(l: Dictionary) -> Vector3:
	var p: Vector3 = LEGS[l.i] * Vector3(l.side, 1, 1) * Vector3(now.spread, 1, now.spread) + Vector3(0, 0, now.back)
	var w := transform * p
	if not air:
		w.y = floor_y
	return w


static func _along(a: Vector3, b: Vector3, hint := Vector3.UP) -> Transform3D:
	var y := (b - a).normalized()
	var x := y.cross(hint)
	if x.length_squared() < 1e-5:
		x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	return Transform3D(Basis(x, y, x.cross(y)), a)


## Two joints from a to b bending towards bend. Returns where the knee is and where the end really came to.
static func _reach(a: Vector3, b: Vector3, one: float, two: float, bend: Vector3) -> Array:
	var d := b - a
	var far := clampf(d.length(), absf(one - two) + 0.02, one + two - 0.01)
	var way := d.normalized()
	var cos_a := (one * one + far * far - two * two) / (2.0 * one * far)
	var side := (bend - way * bend.dot(way)).normalized()
	return [a + way * one * cos_a + side * one * sqrt(maxf(0.0, 1.0 - cos_a * cos_a)), a + way * far]


## Nothing but the plate to be seen, or the whole crab.
func bury(on: bool) -> void:
	buried = on
	for n in get_children():
		if n != plate:
			n.visible = not on


## Runs to a place on the ground, taking its feet along. Gives back how far it went this frame.
func go(at: Vector2, heading := NAN) -> void:
	position = Vector3(at.x, position.y, at.y)
	if not is_nan(heading):
		rotation.y = heading


func _place(dt: float) -> void:
	var breath := sin(clock * 2.3) * 0.022 * mood
	var frame := Transform3D(Basis.from_euler(Vector3(-float(now.nose), 0.02 * sin(clock * 1.1) * mood, 0)), Vector3(0, float(now.h) + breath, now.back))
	body.transform = frame
	# Eyes look about, one a little after the other
	for i in 2:
		var s: float = [-1.0, 1.0][i]
		var look := sin(clock * 0.9 + i * 0.5) * 0.22 * mood
		eyes[i].position = Vector3(s * 0.26, 0.12 - 0.36 * (1.0 - float(now.eye)), 0.80 - 0.14 * (1.0 - float(now.eye)))
		eyes[i].rotation = Vector3(0.12 + 0.06 * sin(clock * 1.7 + i), 0, -s * 0.16 + look * 0.5)
	# Legs
	var inverse := transform.affine_inverse()
	for l in legs:
		var home := _home(l)
		if air or buried:
			l.at = home
			l.t = 1.0
		elif l.t < 1.0:
			l.t = minf(1.0, l.t + dt / float(l.pace))
			var u: float = l.t
			l.at = (l.from as Vector3).lerp(home if l.t < 1.0 else l.to, u) + Vector3(0, sin(u * PI) * 0.30 * scale.y, 0)
			if l.t >= 1.0:
				l.at = home
				foot.emit(l.at)
		elif (l.at as Vector3).distance_to(home) > 0.34 * scale.x and _may_lift(l):
			var speed := global_position.distance_to(last) / maxf(dt, 0.001) if dt > 0.0 else 0.0
			l.from = l.at
			l.to = home
			l.t = 0.0
			l.pace = clampf(0.16 - speed * 0.012, 0.05, 0.16) * lerpf(0.75, 1.0, float(big))
		var hip: Vector3 = frame * ((HIPS[l.i] as Vector3) * Vector3(l.side, 1, 1))
		var got := _reach(hip, inverse * (l.at as Vector3), THIGH, SHIN, Vector3(l.side * 0.5, 1.0, 0))
		l.thigh.transform = _along(hip, got[0])
		l.shin.transform = _along(got[0], got[1])
	last = global_position if is_inside_tree() else position
	# Claws
	for c in claws:
		var s: float = c.side
		var goal: Vector3 = now.claw * Vector3(s, 1, 1) + Vector3(0.02 * sin(clock * 1.3 + s), 0.03 * sin(clock * 1.9 + s * 1.4), 0) * mood
		var root: Vector3 = frame * Vector3(s * 0.74, -0.03, 0.62)
		var got := _reach(root, frame * goal, 0.56, 0.52, frame.basis * Vector3(s, -0.25, 0.1))
		c.upper.transform = _along(root, got[0])
		c.fore.transform = _along(got[0], got[1])
		var ahead: Vector3 = frame.basis * Vector3(-s * 0.55, 0.25 + 0.6 * float(now.gape), 1.0).normalized()
		var t := _along(got[1], got[1] + ahead, frame.basis * Vector3(0, 0, 1) if absf(ahead.y) > 0.9 else Vector3.UP)
		# The flat of the claw faces up, the thumb on the inner side
		c.palm.transform = Transform3D(t.basis * Basis(Vector3.UP, 0.0 if s > 0.0 else PI), t.origin)
		c.thumb.rotation.z = -0.12 - 0.75 * clampf(float(now.gape) + 0.10 * sin(clock * 2.6 + s) * mood, 0.0, 1.1)
	# The plate, and the pair of legs that hold it
	if held:
		var rattle := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * shiver
		plate.transform = Transform3D(Basis.from_euler(Vector3(now.turn.y, now.turn.x, 0) + rattle * 2.0) * Basis(Vector3.BACK, now.turn.z), (now.plate as Vector3) + Vector3(0, breath, 0) + rattle)
	for h in hands:
		var s: float = h.side
		var root: Vector3 = frame * Vector3(s * 0.60, 0.12, -0.54)
		var grip: Vector3 = plate.transform * _grip(s) if held else frame * Vector3(s * 0.95, 0.55 + 0.05 * sin(clock * 3.0 + s), -0.75)
		var got := _reach(root, grip, 0.72, 0.78, Vector3(s * 0.7, 0.5, -0.8))
		h.upper.transform = _along(root, got[0])
		h.lower.transform = _along(got[0], got[1])


func _grip(s: float) -> Vector3:
	match load_kind:
		"door":
			return Vector3(0.12, s * 0.70, -0.06) * Vector3(1, -1, 1)
	return Vector3(s * 0.42, -0.10, -0.05)


## Neighbours never lift together.
func _may_lift(l: Dictionary) -> bool:
	for o in legs:
		if o.t < 1.0 and (o.side == l.side and absi(o.i - l.i) == 1 or o.side != l.side and o.i == l.i):
			return false
	return true
