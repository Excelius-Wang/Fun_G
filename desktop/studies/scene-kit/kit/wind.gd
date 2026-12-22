extends RefCounted
## One wind for a whole scene. It comes in gusts with a rest between them, and a gust takes time to cross
## the set, so things stir one after another. Shaders work from the same gusts, see wind() in common.gdshaderinc.
## Heavy things that hang, turn or bang are parts of their own: draw them with part(), then hang() or spin() them.
const Kit = preload("mesh.gd")
const WAY := Vector2(-0.929, 0.371)  # where it blows to, on the plan. Leftwards, as Cal's scarf does in every picture of him
const PACE := 8.0                    # metres a second at the front of a gust
const SLICE := 1.0 / 60.0
const ACROSS := Vector3(-0.371, 0, -0.929)  # turning about this swings a hanging thing downwind

signal bang(where: Vector3)

var age := 0.0
var blown := 0.0                     # metres of air gone by: loose sand, smoke and cloud travel on this
var gusts := PackedVector4Array([Vector4(1.7, 0.95, 1.6, 0), Vector4(-99, 0, 1, 0), Vector4(-99, 0, 1, 0)])   # start, strength, hold
var parts: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _left := 0.0


func _init(seed_value := 11) -> void:
	_rng.seed = seed_value


## 0.1 is a breath, 1 is the strongest gust.
func at(p: Vector3) -> float:
	var k := age - Vector2(p.x, p.z).dot(WAY) / PACE
	var w := 0.12 + 0.04 * sin(age * 0.7 + p.x * 0.4)
	for g in gusts:
		var f := k - g.x
		if f > 0.0:
			w = maxf(w, g.y * smoothstep(0.0, 0.9, f) * exp(-maxf(f - g.z, 0.0) * 0.9))
	return w


func step(dt: float) -> void:
	_left += dt
	while _left >= SLICE:
		_left -= SLICE
		age += SLICE
		var last := gusts[0]
		if age > last.x + last.z + 2.5:
			gusts[2] = gusts[1]
			gusts[1] = last
			gusts[0] = Vector4(last.x + last.z + _rng.randf_range(5.0, 8.0), _rng.randf_range(0.55, 1.0), _rng.randf_range(0.7, 2.0), 0)
		blown += (0.8 + 5.2 * at(Vector3.ZERO)) * SLICE
		for m in parts:
			_move(m)


## A piece of the set that moves by itself. Draw it round its own pivot.
func part(root: Node3D, mat: Material, title: String, frame: Transform3D, draw: Callable) -> MeshInstance3D:
	var k := Kit.new(hash(title) % 9973)
	draw.call(k)
	var node := k.bake(root, title, mat)
	node.transform = frame
	return node


## Swings from its pivot. A longer drop swings slower. give is how far the wind can push it, in radians.
func hang(node: Node3D, drop: float, give: float, loss := 0.35, axis := ACROSS) -> void:
	parts.append({"way": "hang", "node": node, "frame": node.transform, "drop": drop, "give": give, "loss": loss, "axis": axis, "a": 0.0, "v": 0.0})


## Turns about its own axis, picks up speed in a gust and runs down after it.
func spin(node: Node3D, axis: Vector3, drive: float, loss := 0.5) -> void:
	parts.append({"way": "spin", "node": node, "frame": node.transform, "axis": axis, "drive": drive, "loss": loss, "a": 0.0, "v": 0.0})


## Hinged sheet: a strong gust gets under it, then it drops back and bangs.
func flap(node: Node3D, axis: Vector3, most: float) -> void:
	parts.append({"way": "flap", "node": node, "frame": node.transform, "axis": axis, "most": most, "a": 0.0, "v": 0.0})


## Flag on a mast: hangs by droop radians in still air, stands out in a gust.
func fly(node: Node3D, axis: Vector3, droop: float) -> void:
	parts.append({"way": "fly", "node": node, "frame": node.transform, "axis": axis, "droop": droop, "a": droop, "v": 0.0})


## Needle of a dial. Not blown about, but it trembles on a spring: set its "aim".
func needle(node: Node3D, axis: Vector3, aim: float) -> Dictionary:
	parts.append({"way": "needle", "node": node, "frame": node.transform, "axis": axis, "aim": aim, "a": aim, "v": 0.0})
	return parts[-1]


func _move(m: Dictionary) -> void:
	var node: Node3D = m.node
	var frame: Transform3D = m.frame
	var w := at(frame.origin)
	var a: float = m.a
	var v: float = m.v
	match m.way:
		"hang":
			var lean: float = m.give * w * (1.0 + 0.5 * sin(age * 1.7 + frame.origin.x))
			v += (-9.8 / m.drop * (a - lean) - m.loss * v) * SLICE
			a += v * SLICE
			node.basis = Basis(m.axis, a) * frame.basis
		"spin":
			v += (m.drive * maxf(w - 0.22, 0.0) - m.loss * v) * SLICE
			v = move_toward(v, 0.0, 0.05 * SLICE)
			a = fmod(a + v * SLICE, TAU)
			node.basis = frame.basis * Basis(m.axis, a)
		"flap":
			var lift: float = m.most * smoothstep(0.5, 0.95, w) * (0.75 + 0.45 * sin(age * 9.0) * sin(age * 3.1))
			v += ((lift - a) * 160.0 - 9.0 * v) * SLICE
			a += v * SLICE
			if a < 0.0:
				if v < -0.6:
					bang.emit(node.global_position)
				a = 0.0
				v *= -0.3
			node.basis = frame.basis * Basis(m.axis, a)
		"fly":
			var to := lerpf(m.droop, 0.0, smoothstep(0.12, 0.7, w)) + 0.05 * w * sin(age * 7.0)
			v += ((to - a) * 26.0 - 6.0 * v) * SLICE
			a += v * SLICE
			node.basis = frame.basis * Basis(m.axis, a)
		"needle":
			v += ((m.aim - a) * 90.0 - 4.0 * v) * SLICE
			a += v * SLICE
			node.basis = frame.basis * Basis(m.axis, a)
	m.a = a
	m.v = v
