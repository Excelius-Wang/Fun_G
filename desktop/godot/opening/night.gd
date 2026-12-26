extends "res://world/places/garage/place.gd"
## The front of the repair shop on the night the water came, and the morning after. The house is the one in town;
## only the light is another, and the water truck stands on the road before it.
const Truck = preload("truck.gd")
const Figure = preload("figure.gd")
const T = preload("res://world/scenic/tones.gd")
const ROAD := -0.9
const TRUCK := Vector2(-3.7, 6.25)     # nose to the left, so its tap is on the right
const TAP := Vector3(0.34, 1.10, -3.02)
const LOOK := Vector2(0.9, -1.0)
const QUEUE := [Vector2(1.45, 7.05), Vector2(2.85, 7.15), Vector2(4.05, 7.15)]
const MOONLIT := {"sun_col": Color(0.62, 0.72, 1.0), "sky_col": Color(0.36, 0.40, 0.62), "side_col": Color(0.30, 0.31, 0.52), "bounce_col": Color(0.36, 0.33, 0.46), "sun_gain": 0.62, "fill_gain": 0.42}
const MORNING := {"sun_col": Color(1.0, 0.905, 0.735), "sky_col": Color(0.55, 0.61, 0.78), "side_col": Color(0.54, 0.53, 0.68), "bounce_col": Color(0.70, 0.56, 0.50), "sun_gain": 2.25, "fill_gain": 0.78}

var dawn := 0.0                        # 0 night, 1 the morning after
var truck: Truck
var finn: Actor
var neighbours: Figure                 # whoever's turn it is, one after the other
var folks: Array[Figure] = []
var nora: Figure
var older: Figure
var younger: Figure
var mack_man: Figure
var dog: Folk
var pouring := 0.0
var pour_to := Vector3.ZERO
var bowls: MeshInstance3D
var rumble := 0.0                      # what runs under the ground
var hush := 0.0                        # nothing is to be heard for a moment
var keys := Vector3.INF                # thrown keys on their way
var _key: MeshInstance3D
var _drops: Array[MeshInstance3D] = []


func _init() -> void:
	super()
	art = "/places/garage/art"
	views = [["front", LOOK.x, LOOK.y]]
	for b in [[TRUCK.x, TRUCK.y, 3.1, 1.15, 0.0], [5.25, 4.15, 0.36, 0.30, 0.0], [-0.10, 7.35, 0.75, 0.25, 0.0]]:
		plan.blocks.append(b)


func picture(file: String) -> Texture2D:
	return load(HOME.get_base_dir() + file)


func _grade() -> void:
	post = ShaderMaterial.new()
	post.shader = load("res://opening/night.gdshader")
	surfaces.append(post)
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
	super()
	truck = Truck.new(pixel)
	set_root.add_child(truck)
	truck.stand(TRUCK, PI)
	truck.position.y = ROAD
	truck.holed = true
	truck.cab.hide()
	for g in truck.burning:
		g.hide()
	# A storm lantern on the truck's tail, so that nobody spills
	lamp(Vector3(-0.30, ROAD + 2.1, 6.95), [Vector3.ZERO, "ffbe70", 2.4, 6.5, true])
	lamp(Vector3(4.4, ROAD + 1.5, 4.4), [Vector3.ZERO, "ffb45c", 1.7, 4.2, false])
	var k := Kit.new(77)
	k.rod(Vector3(-0.98, ROAD + 2.44, 6.40), Vector3(-0.40, ROAD + 2.58, 6.40), 0.035, "57505c", Kit.STEEL, 0.4, 6)
	k.rod(Vector3(-0.44, ROAD + 2.57, 6.40), Vector3(-0.44, ROAD + 2.30, 6.40), 0.014, T.IRON, Kit.STEEL, 0.0, 5)
	k.lathe(Vector3(-0.44, ROAD + 1.86, 6.40), [Vector2(0.15, 0), Vector2(0.15, 0.09), Vector2(0.11, 0.10), Vector2(0.12, 0.29), Vector2(0.16, 0.31), Vector2(0.10, 0.38), Vector2(0.03, 0.44)], "e89a4c", Kit.GLOW, 0.0, Basis.IDENTITY, 10, ["2c2632", "3a3240", "e89a4c", "2c2632", "3a3240", "2c2632"])
	# Where the two drivers sit: a crate and a drum on its side, and a box for a table
	k.box(Vector3(5.25, ROAD + 0.22, 4.15), Vector3(0.62, 0.44, 0.52), "a5714a", Kit.WOOD, 0.7, Kit.turn(0.1))
	k.box(Vector3(5.25, ROAD + 0.47, 4.15), Vector3(0.70, 0.06, 0.60), "c08a58", Kit.WOOD, 0.6, Kit.turn(0.1))
	for b in [[-0.62, 5.10], [6.75, 7.55]]:      # what is still waiting to be filled
		k.lathe(Vector3(b[0], ROAD, b[1]), [Vector2(0.17, 0), Vector2(0.23, 0.36), Vector2(0.25, 0.37), Vector2(0.21, 0.34)], "9aa0a8", Kit.STEEL, 0.4, Basis.IDENTITY, 14, ["9aa0a8", "c4c8cc", "3a3a48"])
	k.bake(set_root, "Tonight", pixel)
	k = Kit.new(78)
	for x: float in [5.11, 5.40]:
		k.lathe(Vector3(x, ROAD + 0.50, 4.15), [Vector2(0.05, 0), Vector2(0.10, 0.03), Vector2(0.13, 0.09), Vector2(0.11, 0.09)], "f2ead6", Kit.CLAY, 0.0, Basis.IDENTITY, 12, ["f2ead6", "3f77b8", "f2ead6"])
	bowls = k.bake(set_root, "Bowls", pixel)
	bowls.hide()
	k = Kit.new(79)
	k.lathe(Vector3.ZERO, [Vector2(0.03, -0.01), Vector2(0.05, 0.0), Vector2(0.03, 0.01), Vector2(0.02, 0.0), Vector2(0.03, -0.01)], "ffe08a", Kit.GLOW, 0.0, Kit.turn(0, PI / 2), 10)
	k.box(Vector3(0.09, -0.02, 0), Vector3(0.11, 0.025, 0.02), "ffe9b0", Kit.GLOW, 0.0)
	_key = k.bake(set_root, "Keys", pixel)
	_key.hide()
	for i in 14:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(2, 4) / DENSITY
		m.mesh = q
		var w := StandardMaterial3D.new()
		w.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		w.albedo_color = Color("eefaff") if i % 4 == 0 else Color("8fc4dc")
		m.material_override = w
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.hide()
		set_root.add_child(m)
		_drops.append(m)


func _drawn(sheet: String, cell: Vector2, names: Array, at: Vector2) -> Figure:
	var f := Figure.new(load("res://opening/art/%s.png" % sheet), cell, 160.0, names, PersonLook, Shade)
	set_root.add_child(f)
	f.position = Vector3(at.x, ground_at(at), at.y)
	folks.append(f)
	return f


func fx_drop(at: Vector3) -> void:
	_kick(at, 0.0, 1, Vector3(randf_range(-0.6, 0.6), 0.8, 0.2))


func ground_at(p: Vector2) -> float:
	return ROAD if p.y > 2.8 else plan.floor_at(p)


func people() -> void:
	cal = person("cal", Vector2(0.10, 6.35))
	cal.position.y = ROAD
	finn = person("finn", Vector2(2.35, 5.95))
	finn.position.y = ROAD
	for i in 3:
		var f := _drawn("neighbours", Vector2(108, 180), ["ask", "carry", "wait", "go", "stand", "thank"], QUEUE[i])
		f.pose(["wait", "stand", "ask"][i], true)
		f.bob = 0.4 + 0.07 * i
	nora = _drawn("nora", Vector2(120, 180), ["hang", "look", "give", "bowls"], Vector2(9.0, 4.7))
	nora.hide()
	older = _drawn("drivers", Vector2(108, 180), ["nurse", "shout", "plug", "eat", "stand", "point", "sit", "slurp"], Vector2(4.35, 4.35))
	older.pose("nurse", false)
	younger = _drawn("drivers", Vector2(108, 180), ["nurse", "shout", "plug", "eat", "stand", "point", "sit", "slurp"], Vector2(6.05, 4.30))
	younger.pose("stand", true)
	mack_man = _drawn("mack", Vector2(120, 180), ["under", "ground", "rag", "still", "throw"], Vector2(-0.10, 7.35))
	mack_man.hide()
	dog = townsperson("rusty", Vector2(4.75, 7.25), [["do", "wag", 2.4, "left"], ["do", "beg", 1.6], ["do", "stand", 1.0]])
	dog.ground = ground_at
	dog.position.y = ROAD
	smoke(Ground.HOUSE * Vector3(-5.5, 7.6, -2.8), Vector2(3.0, 3.4), -0.5)
	for p in [Ground.HOUSE * Vector3(-0.95, 6.22, 1.25), Vector3(-0.35, ROAD + 2.1, 6.9)]:
		flecks(p, 6, 1)


func noises() -> void:
	var at: Vector3 = Ground.HOUSE * Vector3(3.92, 4.2, -2.6)
	motor = sound.loop("engine", -9.0, func() -> float: return (0.55 + 0.45 * mains()) * (1.0 - hush), at)
	sound.loop("pour", -3.0, func() -> float: return pouring, Vector3(0.9, 0.4, 6.5))
	sound.loop("hum", -2.0, func() -> float: return rumble)
	rattle("chain", -19.0, Ground.HOUSE * Garage.HOOK, 3, Vector2(1.6, 3.6), 0.60)
	rattle("creak", -13.0, Vector3(-9.6, 1.2, 0.4), 2, Vector2(1.6, 3.4), 0.42)


## Everybody goes to where he is in the morning.
func morning() -> void:
	dawn = 1.0
	for f in folks:
		f.hide()
	finn.hide()
	bowls.hide()
	dog.hide()
	mack_man.show()
	mack_man.pose("under", false)
	cal.position = Vector3(3.4, ROAD, 6.9)


func stir(dt: float) -> void:
	if motor:
		motor.pitch_scale = clampf(0.55 + 0.48 * mains(), 0.6, 1.0)
	for m in surfaces:
		for key: String in MOONLIT:
			if MOONLIT[key] is Color:
				m.set_shader_parameter(key, (MOONLIT[key] as Color).lerp(MORNING[key], dawn))
			else:
				m.set_shader_parameter(key, lerpf(MOONLIT[key], MORNING[key], dawn))
	post.set_shader_parameter("dawn", dawn)
	for f in folks:
		f.tick(dt)
		f.skin.set_shader_parameter("air", air_at(f.position))
		f.skin.set_shader_parameter("edge", lerpf(0.10, 0.8, dawn))
	for a: Actor in [cal, finn]:
		a.actor_mat.set_shader_parameter("air", air_at(a.position))
		a.actor_mat.set_shader_parameter("edge", lerpf(0.10, 0.8, dawn))
	dog.skin.set_shader_parameter("air", air_at(dog.position))
	truck.tick(dt)
	var from := truck.position + truck.transform.basis * TAP
	for i in _drops.size():
		var t := fmod(age * 2.2 + i / float(_drops.size()), 1.0)
		_drops[i].visible = pouring > 0.05
		var p := from.lerp(pour_to, t)
		_drops[i].position = Vector3(p.x, lerpf(from.y, pour_to.y, t * t), p.z + 0.05) + Vector3(sin(i * 9.1), 0, 0) * 0.02
	_key.visible = keys.is_finite()
	if keys.is_finite():
		_key.position = keys
		_key.rotation = Vector3(0, 0, age * 14.0)


func air_at(p: Vector3) -> Vector3:
	var a := Vector3(0.30, 0.32, 0.50)
	for l in [[-0.35, 6.9, 0.10], [4.4, 4.4, 0.14], [-0.3, 3.0, 0.10]]:
		var d := Vector2(p.x - l[0], p.z - l[1]).length_squared()
		a += Vector3(0.62, 0.42, 0.22) * exp(-d * l[2])
	return a.lerp(Vector3(0.72, 0.68, 0.84), dawn)


func follow(_spot: Vector2, dt: float, _below := 1.6) -> void:
	look = look.lerp(LOOK, 1.0 - exp(-dt * 2.0)) if dt > 0.0 else LOOK
	place_camera()


func underfoot(_p: Vector2) -> String:
	return "stone"
