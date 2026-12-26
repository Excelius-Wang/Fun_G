extends Node3D
## Small birds on roofs and wires. A strong gust, a bang or somebody close puts them up; they wheel round and come back.
const DENSITY := 57.0
const PITCH := deg_to_rad(38.0)
const INK := {"#": "2b2236", "o": "544259", "w": "9c8088", "y": "b87a48"}
const LOOKS := [
	["............", "...##.......", "..#oo#......", ".y#o##......", "...wo##.....", "...wwoo##...", "....woo###..", ".....y..###.", ".....y......"],
	["............", ".....##.....", "....#oo#....", "....##o#y...", "...#oow.....", "..#ooww.....", ".##oow......", "###..y......", ".....y......"],
	["...#........", "...##..#....", "...###.##...", "....######..", ".##oo####...", "y#ooowww##..", "...wwww..##.", "............", "............"],
	["............", "............", "............", ".##..####...", "y#oo#######.", "..wwwwww.##.", "............", "............", "............"],
	["............", "............", ".##.........", "y#oo###.....", "..wooww####.", "...##ww..#..", "...###......", "....##......", ".....#......"],
]

var perches: Array = []
var birds: Array = []
var _rng := RandomNumberGenerator.new()


var looks: Array
## What each of them does while it sits, four things in turn: which picture, and 1 to face the other way. Bird after bird, from the start again when they run out
var habits := [[Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 0), Vector2i(1, 0)]]
var _tall := 0.0


## kind: other pictures and inks than the small ones above
func _init(spots: Array, count: int, look: Shader, kind := LOOKS, ink := INK) -> void:
	perches = spots
	looks = kind
	var w: int = looks[0][0].length()
	var h: int = looks[0].size()
	_tall = h / cos(PITCH) / DENSITY
	_rng.seed = 5
	var img := Image.create(w * looks.size(), h, false, Image.FORMAT_RGBA8)
	for f in looks.size():
		for y in h:
			for x in w:
				var c: String = looks[f][y][x]
				if ink.has(c):
					img.set_pixel(f * w + x, y, Color(ink[c]))
	var tex := ImageTexture.create_from_image(img)
	for i in count:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(w / DENSITY, _tall)
		m.mesh = q
		var s := ShaderMaterial.new()
		s.shader = look
		s.set_shader_parameter("atlas_tex", tex)
		s.set_shader_parameter("edge", 0.18)
		m.material_override = s
		add_child(m)
		birds.append({"habit": i, "node": m, "skin": s, "perch": i, "air": -1.0, "wait": _rng.randf_range(0.0, 1.0), "from": spots[i], "to": spots[i], "turn": _rng.randf_range(0, 9)})


signal voice(what: String, where: Vector3)   # "wings" when one takes off, "chirp" now and then


func startle(where: Vector3, reach: float) -> void:
	for b in birds:
		if b.air < 0.0 and (b.node.position as Vector3).distance_to(where) < reach:
			_up(b)


func _up(b: Dictionary) -> void:
	var free: Array = range(perches.size()).filter(func(i): return birds.all(func(o): return o.perch != i))
	b.from = perches[b.perch]
	b.perch = free[_rng.randi() % free.size()] if not free.is_empty() else b.perch
	b.to = perches[b.perch]
	b.air = 0.0
	b.span = _rng.randf_range(4.2, 6.5)
	b.wide = Vector3(_rng.randf_range(1.5, 3.4), _rng.randf_range(1.1, 2.0), _rng.randf_range(0.8, 1.8))
	b.way = 1.0 if _rng.randf() < 0.5 else -1.0
	voice.emit("wings", b.from)


func tick(dt: float, wind, walker: Vector3) -> void:
	for b in birds:
		var node: MeshInstance3D = b.node
		b.turn += dt
		if b.air < 0.0:
			var at: Vector3 = perches[b.perch]
			node.position = at + Vector3(0, _tall * 0.5, 0.02)
			var look: int = int(floor(b.turn * 0.6 + b.wait * 7.0)) % 4
			var pose: Vector2i = habits[b.habit % habits.size()][look]
			_show(b, pose.x, pose.y == 1)
			b.wait -= dt
			if fmod(b.turn, 5.3) < dt and wind.at(at) < 0.5:
				voice.emit("chirp", at)
			if b.wait < 0.0 and wind.at(at) > 0.80 or at.distance_to(walker) < 1.8:
				_up(b)
			continue
		b.air += dt / b.span
		if b.air >= 1.0:
			b.air = -1.0
			b.wait = _rng.randf_range(4.0, 12.0)
			continue
		var t: float = b.air
		var on: float = smoothstep(0.0, 1.0, t)
		var out: float = sin(t * PI)
		var ring: float = t * TAU * 1.5 * b.way
		var p: Vector3 = (b.from as Vector3).lerp(b.to, on) + Vector3(sin(ring) * b.wide.x, out * b.wide.y + 0.25 * out * sin(t * 21.0), (1.0 - cos(ring)) * 0.5 * b.wide.z) * minf(out * 1.6, 1.0)
		var left: bool = p.x < node.position.x
		node.position = p
		var glide: bool = sin(t * 21.0) < -0.70 and t < 0.85
		_show(b, 3 if glide else [2, 3, 4, 3][int(b.turn * 14.0) % 4], not left)


func _show(b: Dictionary, frame: int, flip: bool) -> void:
	b.skin.set_shader_parameter("uv_rect", Vector4(frame / float(looks.size()), 0.0, 1.0 / looks.size(), 1.0))
	b.skin.set_shader_parameter("flip", flip)
