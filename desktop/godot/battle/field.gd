extends "res://world/scenic/scene.gd"
## The salt flat outside Greystone early in the morning, seen from low down: the pickup on the right, the crabs on the left.
## It holds the things and the camera. show.gd moves them, board.gd writes over them.
const Beast = preload("beast.gd")
const BigCrab = preload("big_crab.gd")
const SmallCrab = preload("small_crab.gd")
const Dust = preload("fx.gd")
const LOOK := Vector2(0.0, 1.35)
const CAR := Vector2(5.5, 1.5)
const HEADING := PI + 0.30                    # nose to the left and a little towards the viewer
const SPOTS := {"big": Vector2(-4.4, 0.62), "small_0": Vector2(-0.7, 3.3), "small_1": Vector2(-10.3, 3.5), "small_2": Vector2(-6.0, 5.3)}
const LOADS := {"big": "door", "small_0": "lid", "small_1": "ring", "small_2": "plank"}
const SMALL := 0.60
const COLOURS := {"sun_col": Color(1.0, 0.905, 0.735), "sky_col": Color(0.60, 0.665, 0.79), "side_col": Color(0.53, 0.56, 0.67), "bounce_col": Color(0.78, 0.74, 0.74), "sun_gain": 2.05, "fill_gain": 0.72}

var crabs := {}
var car: Pickup
var fx: Dust
var crust: ShaderMaterial
var pits: Array[Vector3] = []
var heats: Array[float] = []                  # how much each of them still glows
var hum := Vector4.ZERO                       # salt that dances to a note: x, z, how hard, how high
var glow := Vector4(0.5, 0.5, 0.3, 0.0)       # light of a blow on the picture: where, how far, how strong
var stark := false                            # for one picture, and as long as that stands still, there is only dark and light
var shake := 0.0
var freeze := 0.0                             # seconds that everything stands still for, on a heavy blow
var flash := 0.0
var hush := 0.0
var smoking := false
var rock := Vector4.ZERO                      # the car on its springs: pitch, roll and how fast they change
var zoom := 1.0
var focus := Vector2(0.5, 0.55)               # the point of the window that stays where it is while zooming
var calm := LOOK                              # where the camera wants to be
var _wait := 0.0


func _init() -> void:
	tilt = deg_to_rad(24.0)
	to_sun = Vector3(0.74, 0.50, 0.45)
	views = [["front", LOOK.x, LOOK.y]]
	uneven = 0.0


func build() -> void:
	light()
	dress()
	_backdrop()
	_grade()
	car = Pickup.new(pixel, true)
	set_root.add_child(car)
	car.stand(CAR, HEADING)
	for id: String in SPOTS:
		var c: Beast = BigCrab.new(tilt) if id == "big" else SmallCrab.new(LOADS[id], 5 + crabs.size(), tilt)
		set_root.add_child(c)
		c.scale = Vector3.ONE * (1.0 if id == "big" else SMALL)
		c.position = Vector3(SPOTS[id].x, 0, SPOTS[id].y)
		c.rotation.y = facing(SPOTS[id])
		c.set_stance("carry")
		surfaces.append_array(c.materials())
		crabs[id] = c
	fx = Dust.new(self)
	for m in surfaces:
		for key: String in COLOURS:
			m.set_shader_parameter(key, COLOURS[key])
	_hear()
	finish()


## Towards the car, turned a little to the viewer so that one sees its face.
func facing(from: Vector2) -> float:
	var d := CAR - from
	return atan2(d.x, d.y) - 0.42


func own(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://battle/" + path)
	surfaces.append(m)
	return m


func _backdrop() -> void:
	sky = own("sky.gdshader")
	for f in ["sky", "cloud", "far", "pan"]:
		sky.set_shader_parameter(f, load("res://battle/art/%s.png" % f))
	sky.set_shader_parameter("home", LOOK)
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(W / DENSITY * 1.02, H / DENSITY * 1.02)
	m.mesh = q
	m.material_override = sky
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(0, 0, -100)
	cam.add_child(m)


func _grade() -> void:
	post = own("morning.gdshader")
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	m.mesh = q
	m.extra_cull_margin = 1000.0
	m.material_override = post
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(0, 0, -2.0)
	cam.add_child(m)


func dress() -> void:
	crust = own("pan.gdshader")
	crust.set_shader_parameter("lean", sin(tilt))
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 28)
	ground.mesh = plane
	ground.position = Vector3(0, 0, 4.2)
	ground.material_override = crust
	set_root.add_child(ground)
	var k := Kit.new(23)
	# The salt workers mark sounded ground with stakes and whatever cloth they can spare
	for s in [[-11.3, -3.3, 1.5, 0.10, "c7563c"], [1.25, -3.7, 1.7, -0.07, "e6dcc0"], [3.2, -5.6, 1.4, 0.05, "c7563c"], [9.6, -3.0, 1.9, 0.09, "e6dcc0"], [-11.6, 5.6, 2.1, 0.12, "c7563c"]]:
		_stake(k, Vector3(s[0], 0, s[1]), s[2], s[3], s[4])
	_heap(k, Vector3(8.4, 0, -4.9), 0.95)
	_heap(k, Vector3(10.3, 0, -5.6), 1.25)
	_heap(k, Vector3(6.5, 0, -6.4), 0.70)
	_basket(k, Vector3(7.35, 0, -3.95), 0.3)
	_skiff(k, Vector3(-9.4, 0, -5.4), 0.5)
	_ridge(k, Vector3(-13.4, 0, -7.9), Vector3(-1.0, 0, -6.9), 30)
	_ridge(k, Vector3(2.0, 0, -8.3), Vector3(13.4, 0, -7.4), 26)
	k.bake(set_root, "Pan", pixel)


func _stake(k: Kit, o: Vector3, h: float, lean: float, cloth: String) -> void:
	k.push(Transform3D(Kit.turn(0.4, 0.0, lean), o))
	k.rod(Vector3(0, -0.1, 0), Vector3(0, h, 0), 0.055, "7a5a4a", Kit.WOOD, 0.5, 7)
	k.lathe(Vector3.ZERO, [Vector2(0.26, 0), Vector2(0.17, 0.07), Vector2(0.06, 0.12)], "eee6d6", Kit.SALT, 0.2, Basis.IDENTITY, 9)
	k.rod(Vector3(0, h - 0.30, 0), Vector3(0, h - 0.10, 0), 0.075, cloth, Kit.CLOTH, 0.2, 8)
	var top := h
	k.flex = func(p: Vector3) -> float: return Kit.HUNG + clampf(-p.x * 0.75, 0.0, 0.7)
	k.skin(func(u: float, v: float) -> Vector3: return Vector3(-0.06 - 0.52 * u, top - 0.13 - 0.17 * v * (1.0 - 0.45 * u) - 0.20 * u * u, 0.03 * sin(u * 6.0)), 8, 3, Vector2(0.52, 0.17), cloth, Kit.CLOTH, 0.2)
	k.skin(func(u: float, v: float) -> Vector3: return Vector3(-0.58 + 0.52 * u, top - 0.13 - 0.17 * v * (0.55 + 0.45 * u) - 0.20 * (1.0 - u) * (1.0 - u), 0.03 * sin((1.0 - u) * 6.0) - 0.004), 8, 3, Vector2(0.52, 0.17), Color(cloth).darkened(0.15), Kit.CLOTH, 0.2)
	k.flex = Callable()
	k.pop()


func _heap(k: Kit, o: Vector3, r: float) -> void:
	var seed_value := k.r(0, 50)
	k.skin(func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var e := 1.0 - v
		var b := 1.0 + 0.10 * sin(a * 3.0 + seed_value) + 0.05 * sin(a * 7.0 + seed_value * 2.0)
		return o + Vector3(sin(a) * r * e * b, r * 0.80 * pow(1.0 - e, 0.85), cos(a) * r * e * b), 22, 8, Vector2(r * 6.0, r * 1.2), "f2ece0", Kit.SALT, 0.1)


func _basket(k: Kit, o: Vector3, yaw: float) -> void:
	k.push(Transform3D(Kit.turn(yaw, 0.0, 0.10), o))
	for i in 5:
		k.lathe(Vector3(0, i * 0.11, 0), [Vector2(0.30 + i * 0.02, 0), Vector2(0.33 + i * 0.02, 0.05), Vector2(0.31 + i * 0.02, 0.10)], ["a8703e", "8f5c34"][i % 2], Kit.WOOD, 0.4, Basis.IDENTITY, 12)
	k.lathe(Vector3(0, 0.40, 0), [Vector2(0.37, 0), Vector2(0.24, 0.16), Vector2(0, 0.22)], "f6f0e2", Kit.SALT, 0.1, Basis.IDENTITY, 10)
	k.pop()
	k.rod(o + Vector3(0.45, 0.04, 0.25), o + Vector3(2.0, 0.10, 0.55), 0.03, "8d5b3b", Kit.WOOD, 0.3, 6)
	k.box(o + Vector3(0.42, 0.06, 0.24), Vector3(0.10, 0.08, 0.62), "8d5b3b", Kit.WOOD, 0.3, Kit.turn(0.2))


## Crust shoved up where two plates of the pan press on each other.
func _ridge(k: Kit, a: Vector3, b: Vector3, count: int) -> void:
	for i in count:
		var p := a.lerp(b, (i + k.r(0.0, 0.9)) / count) + Vector3(0, 0, k.r(-0.16, 0.16))
		var h := 0.10 + 0.42 * pow(k.r(0, 1), 2.2)
		k.box(p + Vector3(0, h * 0.3, 0), Vector3(k.r(0.35, 0.95), h, 0.10), k.pick(["f0ece2", "dfe2e8", "e9e2d4"]), Kit.SALT, 0.1, Kit.turn(k.r(-0.5, 0.5), k.r(-0.7, 0.2), k.r(-0.22, 0.22)))


## Ribs and keel of a skiff the lake left behind.
func _skiff(k: Kit, o: Vector3, yaw: float) -> void:
	k.push(Transform3D(Kit.turn(yaw, 0.06, 0.12), o))
	k.beam(Vector3(-1.9, 0.08, 0), Vector3(1.9, 0.12, 0), 0.12, 0.14, "6e564c", Kit.WOOD, 0.7)
	for i in 7:
		var x := -1.5 + i * 0.5
		var wide := 0.62 * (1.0 - pow(absf(x) / 2.3, 2.4))
		for s: float in [-1.0, 1.0]:
			if (i == 2 and s > 0.0) or i == 5:
				continue
			var tall := 0.62 + 0.10 * sin(i * 2.1 + s)
			k.beam(Vector3(x, 0.10, s * 0.06), Vector3(x, 0.24, s * wide * 0.8), 0.08, 0.07, "7f6455", Kit.WOOD, 0.7)
			k.beam(Vector3(x, 0.24, s * wide * 0.8), Vector3(x + 0.03, 0.24 + tall, s * wide * 1.1), 0.08, 0.07, "7f6455", Kit.WOOD, 0.7)
	k.beam(Vector3(-1.6, 0.52, -0.52), Vector3(0.6, 0.58, -0.66), 0.05, 0.16, "4f8f8a", Kit.WOOD, 0.8)
	k.beam(Vector3(1.9, 0.10, 0), Vector3(2.25, 0.95, 0), 0.10, 0.12, "6e564c", Kit.WOOD, 0.7)
	k.pop()


## Where a point lies in the 1280 by 720 of the captions, the camera's zoom included.
func over(p: Vector3) -> Vector2:
	var full := Vector2(1280, 720)
	var at := at_pixel(p) * 1280.0 / W
	return (at - focus * full) * zoom + focus * full


## A shell has torn the crust here.
func pit(at: Vector3, size: float) -> void:
	pits.append(Vector3(at.x, at.z, size))
	heats.append(1.0)
	if pits.size() > 8:
		pits.pop_front()
		heats.pop_front()
	var all := pits.duplicate()
	while all.size() < 8:
		all.append(Vector3.ZERO)
	crust.set_shader_parameter("pits", PackedVector3Array(all))


## The light of a blow falls on everything around it.
func shine_at(at: Vector3, how: float, far := 0.42, tint := Color(1.0, 0.72, 0.36)) -> void:
	var p := at_pixel(at) / Vector2(W, H)
	glow = Vector4(p.x, p.y, far, how)
	post.set_shader_parameter("glow_col", tint)


## A knock to the car: nose up is positive, then towards the viewer.
func kick(pitch: float, roll: float) -> void:
	rock.z -= pitch * 14.0
	rock.w += roll * 14.0


func stir(dt: float) -> void:
	flash = maxf(0.0, flash - dt * 9.0)
	post.set_shader_parameter("flash", flash)
	post.set_shader_parameter("hush", hush)
	glow.w = maxf(0.0, glow.w - dt * (0.8 + glow.w * 3.5))
	post.set_shader_parameter("glow", glow)
	post.set_shader_parameter("stark", 1.0 if stark else 0.0)
	stark = false
	crust.set_shader_parameter("hum", hum)
	if not heats.is_empty() and heats.max() > 0.0:
		for i in heats.size():
			heats[i] = maxf(0.0, heats[i] - dt * 0.45)
		crust.set_shader_parameter("heat", PackedFloat32Array(heats + [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]).slice(0, 8))
	var left := minf(dt, 0.1)
	while left > 0.0:      # a stiff spring wants small steps
		var h := minf(left, 1.0 / 120.0)
		rock.z += (-150.0 * rock.x - 11.0 * rock.z) * h
		rock.w += (-150.0 * rock.y - 11.0 * rock.w) * h
		rock.x += rock.z * h
		rock.y += rock.w * h
		left -= h
	if car:
		car.body.rotation = Vector3(rock.x, 0, rock.y)
		car.body.position.y = sin(age * 41.0) * 0.004 + absf(rock.x) * 0.25
		_wait -= dt
		if _wait <= 0.0:
			_wait = 0.10 if smoking else 0.42
			var from := car.transform * (Vector3(0.1, 1.5, 1.7) if smoking else Vector3(-0.72, 0.62, -2.75))
			fx.puff(from, 0.9 if smoking else 0.34, Vector3(-0.4, 1.7, 0) if smoking else Vector3(0.7, 0.35, -0.1), 1.3 if smoking else 0.8, Dust.SOOT if smoking else Dust.POWDER)
	for c: Beast in crabs.values():
		if c.visible:
			c.tick(dt)
	if fx:
		fx.tick(dt)
	shake = maxf(0.0, shake - dt * (1.2 + shake * 4.0))
	var jolt := Vector2(sin(age * 83.0), cos(age * 71.0)) * shake * shake * 0.55
	look = calm + jolt
	place_camera()
	screen.pivot_offset = screen.size * focus
	screen.scale = Vector2.ONE * zoom


func noises() -> void:
	sound.loop("idle", -10.0, func() -> float: return 0.0 if smoking else 0.35 + 0.65 * rolling, Vector3(CAR.x, 0.8, CAR.y))
	sound.loop("cloth", -20.0, func() -> float: return smoothstep(0.2, 1.0, wind.at(Vector3(3.2, 0, -5.6))))
