extends RefCounted
## Smoke, fire, sparks, bits of metal and light. Each one lives for a moment in one list that tick() moves on.
const Kit = preload("res://world/scenic/mesh.gd")
const LOOK = preload("fx.gdshader")
const SMOKE := [Color(0.97, 0.93, 0.86), Color(0.56, 0.57, 0.70)]     # salt dust
const POWDER := [Color(0.98, 0.90, 0.78), Color(0.60, 0.55, 0.64)]    # from a gun
const WAKE := [Color(1.0, 0.98, 0.94), Color(0.74, 0.75, 0.88)]       # salt thrown straight up
const SOOT := [Color(0.50, 0.46, 0.50), Color(0.20, 0.19, 0.28)]
const BLACK := [Color(0.62, 0.50, 0.50), Color(0.15, 0.11, 0.18)]     # from burnt powder
const FIRE := [Color(1.0, 0.98, 0.88), Color(1.0, 0.62, 0.20)]
const SALT := [Color(1.0, 0.99, 0.96), Color(0.72, 0.74, 0.90)]
const ARC := [Color(0.94, 1.0, 1.0), Color(0.40, 0.78, 1.0)]          # off a welding rod

var field
var live: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()


func _init(place) -> void:
	field = place
	rng.seed = 3


func r(a: float, b: float) -> float:
	return rng.randf_range(a, b)


func any(v: float) -> Vector3:
	return Vector3(r(-v, v), r(-v, v), r(-v, v))


func _card(kind: int, at: Vector3, size: Vector2, tones: Array = SMOKE) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var s := ShaderMaterial.new()
	s.shader = LOOK
	s.set_shader_parameter("kind", kind)
	s.set_shader_parameter("size", size)
	s.set_shader_parameter("seed", r(0.0, 9.0))
	s.set_shader_parameter("lit", tones[0])
	s.set_shader_parameter("dim", tones[1])
	s.set_shader_parameter("lean", sin(field.tilt))
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := QuadMesh.new()
	q.size = size
	m.mesh = q
	m.rotation.x = -field.tilt
	# Fire and sparks come a step towards the camera, so smoke and metal at the same place do not swallow them
	m.position = at + Vector3(0, sin(field.tilt), cos(field.tilt)) * {1: 2.2, 2: 1.6, 4: 1.6, 5: 1.6, 6: 2.0, 7: 1.8, 8: 2.4, 9: 1.7}.get(kind, 0.0)
	field.set_root.add_child(m)
	return m


## A ball of smoke that is pushed along, swells and falls apart.
func puff(at: Vector3, size: float, push := Vector3.ZERO, last := 0.8, tones: Array = SMOKE, wait := 0.0) -> void:
	var m := _card(0, at, Vector2(size, size), tones)
	m.visible = wait <= 0.0
	live.append({"node": m, "way": "puff", "v": push, "t": -wait, "last": last, "from": 0.45, "to": 1.15})


func cloud(at: Vector3, count: int, size: float, spread: Vector3, up := 0.8, last := 0.9, tones: Array = SMOKE) -> void:
	for i in count:
		var d := Vector3(r(-1, 1) * spread.x, r(0, 1) * spread.y, r(-1, 1) * spread.z)
		puff(at + d * 0.35, size * r(0.6, 1.25), d * 1.6 + Vector3(-0.35, up * r(0.4, 1.0), 0.1), last * r(0.7, 1.25), tones)


## One card that stays where it is and plays through its shapes. It may begin a little later.
func _once(kind: int, at: Vector3, size: Vector2, last: float, tones: Array, wait := 0.0) -> MeshInstance3D:
	var m := _card(kind, at, size, tones)
	m.visible = wait <= 0.0
	live.append({"node": m, "way": "stay", "v": Vector3.ZERO, "t": -wait, "last": last, "from": 1.0, "to": 1.0})
	return m


## Blades of light out of one point. flat presses them down on the ground.
func star(at: Vector3, size: float, last := 0.16, tones: Array = FIRE, flat := 1.0, wait := 0.0) -> void:
	var m := _once(1, at, Vector2(size, size * flat), last, tones, wait)
	if flat == 1.0:
		m.material_override.set_shader_parameter("low", maxf(0.12, m.position.y / cos(field.tilt) / (size * 0.5)))


## A shell goes off: one white instant, then a stem of fire that twists up into a head, black smoke rolling away from its
## foot, and the salt it tore loose.
func blast(at: Vector3, size: float) -> void:
	var foot := Vector3(at.x, 0.0, at.z)
	var up := Vector3(0, cos(field.tilt), -sin(field.tilt))
	var back := -Vector3(0, sin(field.tilt), cos(field.tilt)) * size * 0.45      # behind whoever is hit, who stands dark before it
	star(foot + back + up * size * 0.26, size * 2.3, 0.20)
	star(foot, size * 2.7, 0.30, SALT, 0.36, 0.05)
	var tall := size * 1.22
	_once(5, foot + up * tall * 0.5, Vector2(size, tall), 0.86, FIRE, 0.06)
	for half: float in [-1.0, 1.0]:
		var m := _once(6, foot + Vector3(0, 0, -0.5 if half < 0.0 else 0.0), Vector2(size * 1.6, size * 0.80), 0.74, BLACK if half > 0.0 else [Color(0.66, 0.56, 0.58), Color(0.30, 0.23, 0.32)], 0.05)
		m.material_override.set_shader_parameter("side", half)
		if half > 0.0:      # its lower edge lies far before the foot, so all of it has to
			m.position += Vector3(0, sin(field.tilt), cos(field.tilt)) * size * 0.6
	for i in 9:      # salt goes straight up in thin jets, highest in the middle
		var u := (i - 4) / 4.0
		var v := Vector3(u * 2.6 + r(-0.4, 0.4), (9.5 - 5.0 * absf(u)) * (0.5 + size * 0.10), 0.0)
		for n in 3:
			puff(foot + Vector3(u * size * 0.20, 0.2, 0.2), size * (0.13 - 0.03 * n), v * (1.0 - 0.24 * n), r(0.45, 0.75), SMOKE, 0.06)
	for i in 12:
		ember(foot + up * size * r(0.2, 0.9) + Vector3(r(-0.3, 0.3) * size, 0, 0.3), r(0.35, 0.75))


## A glowing crumb that the hot air carries up.
func ember(at: Vector3, wait := 0.0) -> void:
	var s := r(0.05, 0.10)
	var m := _card(4, at, Vector2(s, s), [Color(1.0, 0.80, 0.36), Color(0.75, 0.16, 0.10)])
	m.visible = false
	live.append({"node": m, "way": "ember", "v": Vector3(r(-0.7, 0.2), r(1.2, 2.6), 0.0), "t": -wait, "last": r(0.7, 1.4), "from": r(0.0, 6.0), "to": 1.0})


## Fire out of a barrel along way, and out of the sides of its brake.
func tongue(at: Vector3, way: Vector3, long: float, last := 0.17, brake := true) -> void:
	_flame(at, way, long, long * 0.42, last)
	if brake:
		var back := Vector3(0, sin(field.tilt), cos(field.tilt))
		for s: float in [-1.0, 1.0]:
			_flame(at - way * 0.15, way.rotated(back, s * 1.75), long * 0.42, long * 0.22, last * 0.8)
	star(at + way * long * 0.12, long * 0.95, last * 0.7)


func _flame(at: Vector3, way: Vector3, long: float, wide: float, last: float) -> void:
	var m := _card(7, at + way * long * 0.5, Vector2(long, wide), FIRE)
	_lay(m, way)
	live.append({"node": m, "way": "still", "v": Vector3.ZERO, "t": 0.0, "last": last, "from": 1.0, "to": 1.0})


## Claws meet here. way is where they reach for.
func snip(at: Vector3, size: float, way: Vector3) -> void:
	var m := _card(8, at, Vector2(size, size), FIRE)
	_lay(m, way)
	live.append({"node": m, "way": "still", "v": Vector3.ZERO, "t": 0.0, "last": 0.17, "from": 1.0, "to": 1.0})


## Turns a card so that its right side lies along way and it still faces the viewer.
func _lay(m: Node3D, way: Vector3) -> void:
	var back := Vector3(0, sin(field.tilt), cos(field.tilt))
	var x := (way - back * way.dot(back)).normalized()
	m.basis = Basis(x, back.cross(x), back)


## Light on everything near, for as long as a flash.
func light(at: Vector3, strength: float, reach: float, last := 0.14, tint := Color(1.0, 0.72, 0.38)) -> void:
	var o := OmniLight3D.new()
	o.light_color = tint
	o.light_energy = strength
	o.omni_range = reach
	o.omni_attenuation = 1.0
	o.position = at
	field.set_root.add_child(o)
	live.append({"node": o, "way": "light", "v": Vector3.ZERO, "t": 0.0, "last": last, "from": strength, "to": 0.0})


## A line of light from a to b, facing the viewer.
func streak(a: Vector3, b: Vector3, wide := 0.09, last := 0.06) -> void:
	var d := b - a
	var m := _card(2, (a + b) * 0.5, Vector2(d.length(), wide))
	var x := d.normalized()
	var y := Vector3(0, sin(field.tilt), cos(field.tilt)).cross(x).normalized()
	m.basis = Basis(x, y, x.cross(y))
	live.append({"node": m, "way": "still", "v": Vector3.ZERO, "t": 0.0, "last": last, "from": 1.0, "to": 1.0})


## One wave of sound on its way from a to b.
func wave(a: Vector3, b: Vector3, size: float, last: float) -> void:
	var m := _card(3, a, Vector2(size * 0.5, size))
	var from: Vector2 = field.at_pixel(a)
	var to: Vector2 = field.at_pixel(b)
	m.basis = m.basis * Basis(Vector3.BACK, -(to - from).angle())
	live.append({"node": m, "way": "wave", "v": (b - a) / last, "t": 0.0, "last": last, "from": 0.6, "to": 1.3, "basis": m.basis})


func sparks(at: Vector3, count: int, speed: float, way := Vector3.UP, tones: Array = FIRE) -> void:
	for i in count:
		var s := r(0.05, 0.11)
		live.append({"node": _card(4, at, Vector2(s, s), tones), "way": "fall", "v": (way + any(0.8)).normalized() * speed * r(0.4, 1.1), "t": 0.0, "last": r(0.25, 0.6), "from": 1.0, "to": 0.5})


## Solid bits that tumble, bounce and sink away. kind is a material of the kit.
func bits(at: Vector3, count: int, speed: float, size: float, tints: Array, kind: int, way := Vector3.UP) -> void:
	for i in count:
		var k := Kit.new(rng.randi() % 999)
		var s := size * r(0.5, 1.2)
		var plate := kind == Kit.SALT      # the crust breaks off in slabs
		k.box(Vector3.ZERO, Vector3(s * r(0.7, 1.7), s * (0.24 if plate else r(0.4, 1.0)), s * (r(0.7, 1.4) if plate else r(0.3, 0.9))), tints[i % tints.size()], kind, 0.3)
		var m := k.bake(field.set_root, "Bit", field.pixel)
		m.position = at + any(size)
		live.append({"node": m, "way": "bounce", "v": (way + any(0.75)).normalized() * speed * r(0.5, 1.15), "spin": any(9.0), "t": 0.0, "last": r(1.1, 1.9), "from": 1.0, "to": 1.0, "low": s * 0.3})


## Throws a part of something that was there already. It bounces, comes to lie as `rest` and stays.
func throw(node: Node3D, v: Vector3, spin: Vector3, rest: Basis, landed := Callable()) -> void:
	node.reparent(field.set_root)
	var ends := PackedVector3Array()      # the corners of the thing, so that it comes down on whichever is lowest
	for m: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var box := m.get_aabb()
		for i in 8:
			ends.append(m.transform * box.get_endpoint(i))
	live.append({"node": node, "way": "throw", "v": v, "spin": spin, "t": 0.0, "last": 9.0, "from": 1.0, "to": 1.0, "ends": ends, "rest": rest, "scale": node.basis.get_scale(), "landed": landed, "knocks": 0, "tips": 0.0})


## A thrown thing: turns over in the air, comes down on a corner or an edge, then tips over faster and faster until it lies flat.
func _tumble(f: Dictionary, n: Node3D, dt: float) -> void:
	f.v.y -= 11.0 * dt
	n.position += f.v * dt
	if f.knocks == 0:
		n.basis = Basis.from_euler(f.spin * dt) * n.basis
	else:
		f.tips += dt
		n.basis = n.basis.orthonormalized().slerp(f.rest, 1.0 - exp(-dt * (1.0 + 22.0 * f.tips))) * Basis.from_scale(f.scale)
	var low := 0.0
	for p: Vector3 in f.ends:
		low = minf(low, (n.basis * p).y)
	if n.position.y > -low:
		return
	n.position.y = -low
	if f.v.y < -1.6:
		f.knocks += 1
		f.v = Vector3(f.v.x * 0.5, -f.v.y * 0.24, f.v.z * 0.5)
		if f.landed.is_valid():
			f.landed.call(n.position, f.knocks, false)
	else:
		f.v = Vector3(f.v.x * exp(-dt * 9.0), 0.0, f.v.z * exp(-dt * 9.0))
	if f.knocks > 0 and n.basis.orthonormalized().get_rotation_quaternion().angle_to((f.rest as Basis).get_rotation_quaternion()) < 0.05:
		n.basis = Basis(f.rest) * Basis.from_scale(f.scale)
		live.erase(f)
		if f.landed.is_valid():
			f.landed.call(n.position, f.knocks + 1, true)


func tick(dt: float) -> void:
	for f in live.duplicate():
		if f.has("seen"):
			f.t += dt
		f.seen = true          # each is shown once as it begins, however slow the picture is
		if f.t < 0.0:
			continue
		var u: float = f.t / f.last
		var n: Node3D = f.node
		n.visible = true
		if u >= 1.0:
			live.erase(f)
			if f.way != "throw":
				n.queue_free()
			continue
		if n is MeshInstance3D and n.material_override is ShaderMaterial and (n.material_override as ShaderMaterial).shader == LOOK:
			n.material_override.set_shader_parameter("age", u)
		match f.way:
			"puff":
				n.position += f.v * dt
				f.v *= exp(-dt * 2.6)
				n.scale = Vector3.ONE * lerpf(f.from, f.to, 1.0 - pow(1.0 - u, 2.5))
			"stay":
				n.scale = Vector3.ONE * lerpf(f.from, f.to, u)
			"light":
				(n as OmniLight3D).light_energy = f.from * (1.0 - u) * (1.0 - u)
			"wave":
				n.position += f.v * dt
				n.basis = f.basis * Basis.from_scale(Vector3.ONE * lerpf(f.from, f.to, u))
			"ember":
				f.v.x += sin(f.t * 9.0 + f.from) * 7.0 * dt
				n.position += f.v * dt
			"fall":
				f.v.y -= 9.0 * dt
				n.position += f.v * dt
				n.scale = Vector3.ONE * lerpf(f.from, f.to, u)
			"throw":
				_tumble(f, n, dt)
			"bounce":
				f.v.y -= 11.0 * dt
				n.position += f.v * dt
				n.basis = Basis.from_euler(f.spin * dt) * n.basis
				if n.position.y < f.low and f.v.y < 0.0:
					n.position.y = f.low
					f.v = Vector3(f.v.x * 0.55, -f.v.y * 0.38, f.v.z * 0.55)
					f.spin *= 0.55
				if u > 0.75:
					n.scale = Vector3.ONE * (1.0 - u) * 4.0
