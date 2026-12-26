extends "res://world/scenic/scene.gd"
## The dust has settled and one can see the whole way home: Greystone from out on the salt, the moon behind it, one lamp in the gap of the sea wall.
## The truck goes away from us towards it. The sky is empty enough for a name.
## One rule for everything out here: the eye is EYE metres above the salt, and whatever stands Z metres away is LENS / Z times as big as life.
const Truck = preload("truck.gd")
const Town = preload("town.gd")
const Lamp = preload("lamp.gd")
const Heap = preload("heap.gd")
const Beneath = preload("res://shaders/hd2d_contact_shadow.gdshader")
const LOOK := Vector2(0.0, 8.0)
const HOR := 4.75
const EYE := 2.82
const LENS := 14.0
const LEVEL := 0.16                    # the painted salt ends a little below the line the eye is level with
const WALL := 36.2                     # metres to the sea wall
const GAP := 2.6                       # and how far to the right of the middle the gap in it is
const MOON := Vector2(-6.75, 6.35)     # where paint_air.py has painted it, over the horizon
const COLOURS := {"sun_col": Color(0.74, 0.83, 1.0), "sky_col": Color(0.44, 0.51, 0.66), "side_col": Color(0.43, 0.48, 0.61), "bounce_col": Color(0.46, 0.49, 0.60), "sun_gain": 1.9, "fill_gain": 0.84}
const LEAN := 0.20                     # the row of posts and the truck beside it go so far aside for every metre away
const BESIDE := -4.0                   # it keeps to the left of them, so that one always sees the gap
const CLEAR := -0.9                    # and the posts to the left of the steps: from out here one of them would stand in the middle of the way up
const POSTS := [[27.6, -0.04, 1.30], [22.2, 0.07, 1.12], [16.6, -0.05, 1.34], [11.4, 0.03, 1.20]]
## Salt they have shovelled together at the foot of the wall: metres aside of the gap, away, half as wide, how high.
## No farther out than that: from up on the wall one looks over an empty flat, and there they must not be seen (docs/design/opening.md)
const HEAPS := [[4.4, 34.0, 1.25, 1.05], [7.3, 33.2, 1.70, 1.45], [10.6, 34.1, 1.15, 0.95], [14.6, 33.6, 1.45, 1.20], [-9.4, 33.9, 1.55, 1.30], [-12.8, 33.3, 1.20, 1.00]]
const PACE := 2.5                      # metres a second
const PICTURES := 6                    # of Nora, see studies/opening/art/far_people.py

var truck: Truck
var t := 0.0
var gone := 9.6                        # how far away it is
var hung: Lamp
var hazy: ShaderMaterial
var white: ShaderMaterial
var nora: ShaderMaterial
var _light: OmniLight3D
var _flame := Vector2.ZERO             # where the flame is in the picture


func _init() -> void:
	tilt = deg_to_rad(7.0)
	uneven = 0.0
	to_sun = Vector3(MOON.x, MOON.y - 0.6, -LENS)
	views = [["front", LOOK.x, LOOK.y]]


func build() -> void:
	light()
	dress()
	_backdrop()
	_grade()
	for m in surfaces:
		for key: String in COLOURS:
			m.set_shader_parameter(key, COLOURS[key])
	for q: Array in [["sky_col", Color(0.74, 0.74, 0.78)], ["side_col", Color(0.50, 0.51, 0.60)], ["bounce_col", Color(0.52, 0.52, 0.58)]]:
		white.set_shader_parameter(q[0], q[1])      # as white as the salt they come from
	hazy.set_shader_parameter("fill_gain", 1.3)      # there is more air before them
	_hear()
	finish()
	final.set_shader_parameter("shallow", 0.0)


func own(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://opening/" + path)
	surfaces.append(m)
	return m


func _quad(m: ShaderMaterial, size: Vector2, z: float) -> void:
	var n := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	n.mesh = q
	n.extra_cull_margin = 1000.0
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position = Vector3(0, 0, z)
	cam.add_child(n)


func _backdrop() -> void:
	sky = own("title.gdshader")
	for f in [["sky_tex", "sky_night"], ["cloud_tex", "cloud_night"], ["salt_tex", "salt_night"]]:
		sky.set_shader_parameter(f[0], load("res://opening/art/%s.png" % f[1]))
	sky.set_shader_parameter("home", LOOK)
	sky.set_shader_parameter("hor", HOR)
	sky.set_shader_parameter("moon", MOON)
	sky.set_shader_parameter("eye", EYE)
	sky.set_shader_parameter("lens", LENS)
	_quad(sky, Vector2(W, H) / DENSITY * 1.02, -100.0)


func _grade() -> void:
	post = own("dusk.gdshader")
	post.set_shader_parameter("ember", Color(0.75, 0.90, 1.35))
	post.set_shader_parameter("lamp", Vector4(_flame.x, _flame.y, 0.62, 1.0))
	post.set_shader_parameter("grains", 0.10)
	post.set_shader_parameter("gloom", 1.0)
	post.set_shader_parameter("hor", HOR)
	post.set_shader_parameter("moon", Vector4(MOON.x, MOON.y - LEVEL, LENS, 1.0))
	post.set_shader_parameter("eye", Vector3(EYE, LEVEL, WALL))
	var posts := PackedVector4Array()
	for p in POSTS:
		posts.append(Vector4(_row(p[0]) + CLEAR, p[0], p[2], 1))
	posts.resize(8)
	post.set_shader_parameter("posts", posts)
	_quad(post, Vector2(2, 2), -2.0)


## The row of posts: so far aside where it is z metres away.
func _row(z: float) -> float:
	return GAP - LEAN * (WALL - 1.7 - z)


## Where the truck drives: along the posts, but nobody steers as straight as a rail.
func _way(z: float) -> float:
	return _row(z) + BESIDE + 0.55 * sin(z * 0.36 + 0.6)


## Stands a thing on the salt, so many metres aside and away, as big as it is from there.
func _out_there(n: Node3D, m: float, z: float) -> void:
	var far := LENS / z
	var deep := -5.0 - 0.11 * z
	n.scale = Vector3.ONE * far
	n.position = Vector3(m * far, (HOR + LEVEL - EYE * far + deep * sin(tilt)) / cos(tilt), deep)


func dress() -> void:
	var town := Node3D.new()
	set_root.add_child(town)
	var plan_ := Town.new()
	plan_.build(town, pixel, wind)
	_out_there(town, GAP, WALL)
	var back := Node3D.new()
	set_root.add_child(back)
	hazy = own("../world/scenic/pixel.gdshader")
	plan_.behind(back, hazy)
	_out_there(back, GAP, WALL * 1.75)
	back.position.z = -22.0
	back.position.y = (HOR + LEVEL - (EYE - Town.ROAD) * LENS / (WALL * 1.75) - 22.0 * sin(tilt)) / cos(tilt)
	hung = Lamp.new(pixel)
	town.add_child(hung)
	hung.position = Town.HOOK
	hung.scale = Vector3.ONE * 1.25        # two pixels of glass would be too little
	var flame := town.position + Town.HOOK * town.scale.x
	_flame = Vector2(flame.x, flame.y * cos(tilt) - flame.z * sin(tilt))
	_light = OmniLight3D.new()
	_light.omni_range = 4.6
	_light.light_color = Color("ff9a4a")
	_light.shadow_enabled = true
	_light.light_cull_mask = 1             # not the truck and not the posts: they only look close to it from here
	_light.position = flame + Vector3(0.0, -0.04, 0.16)
	set_root.add_child(_light)
	var pictures: Texture2D = load("res://opening/art/nora_far.png")
	nora = own("far_card.gdshader")
	nora.set_shader_parameter("tex", pictures)
	nora.set_shader_parameter("count", float(PICTURES))
	var card := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(pictures.get_width() / float(PICTURES), pictures.get_height() / cos(tilt)) / DENSITY
	card.mesh = q
	card.material_override = nora
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	card.position = town.position + Town.HERS * town.scale.x + Vector3(0, q.size.y * 0.5, 0)
	card.position = Vector3((roundf(card.position.x * DENSITY - 0.5) + 0.5) / DENSITY, card.position.y, card.position.z)
	set_root.add_child(card)
	for i in POSTS.size():
		var k := Kit.new(71 + i)
		var n := Node3D.new()
		_post(k, POSTS[i][1], POSTS[i][2], maxf(0.045, 0.9 / DENSITY * float(POSTS[i][0]) / LENS))
		k.bake(n, "Post", pixel).layers = 2
		set_root.add_child(n)
		_out_there(n, _row(POSTS[i][0]) + CLEAR, POSTS[i][0])
	white = own("../world/scenic/pixel.gdshader")
	var dark := ShaderMaterial.new()
	dark.shader = Beneath
	dark.set_shader_parameter("outer", Vector3(0.030, 0.034, 0.070))
	dark.set_shader_parameter("inner", Vector3(0.012, 0.014, 0.034))
	for i in HEAPS.size():
		var h: Array = HEAPS[i]
		var k := Kit.new(91 + i)
		var n := Node3D.new()
		Heap.build(k, Vector3.ZERO, h[2], h[3])
		k.bake(n, "Heap", white).layers = 2
		var under := MeshInstance3D.new()      # the moon stands behind it to the left
		var flat := PlaneMesh.new()
		flat.size = Vector2(h[2] * 3.6, h[2] * 4.4)
		under.mesh = flat
		under.material_override = dark
		under.position = Vector3(h[2] * 0.45, 0.01, h[2] * 0.9)
		n.add_child(under)
		set_root.add_child(n)
		_out_there(n, GAP + h[0], h[1])
	truck = Truck.new(pixel)
	set_root.add_child(truck)
	truck.holed = true
	truck.cab.show()
	for m: MeshInstance3D in truck.find_children("*", "MeshInstance3D", true, false):
		m.layers = 2


## A post the salt diggers drove in where the crust holds.
func _post(k: Kit, lean: float, high: float, thick: float) -> void:
	k.rod(Vector3(0, -0.1, 0), Vector3(lean, high, 0), thick, "8a6a50", Kit.WOOD, 0.8, 6)


## Where the lamp hangs, in pixels from the left edge.
func over_lamp() -> float:
	return W * 0.5 + _flame.x * DENSITY


func noises() -> void:
	sound.loop("idle", -9.0, func() -> float: return clampf(0.8 - t * 0.08, 0.15, 0.8), Vector3.ZERO)


func stir(dt: float) -> void:
	t += dt
	gone = minf(9.6 + PACE * t, WALL - 4.5)
	var aside := _way(gone)
	truck.tick(dt)
	_out_there(truck, aside, gone)
	# One looks at it from the middle of the picture: what is seen of its side depends on where it is, not only on where it goes
	var goes := atan((_way(gone + 0.5) - _way(gone - 0.5)) * 1.0)
	var turned := goes - atan2(aside, gone)
	truck.rotation.y = atan2(sin(turned), -cos(turned))
	truck.roll(dt * PACE, age, PACE)
	nora.set_shader_parameter("now", float(int(t * 3.2) % PICTURES))
	_light.light_energy = 3.6 * (1.0 + 0.05 * sin(age * 8.7))
	var trail := PackedVector4Array()
	for i in 16:
		var z := lerpf(6.0, gone - 1.45, i / 15.0)      # up to the rear axle
		trail.append(Vector4(_way(z), z, lerpf(0.20, 0.30, i / 15.0), 1))
	sky.set_shader_parameter("trail", trail)
	post.set_shader_parameter("car", Vector4(aside, gone, goes, 1.0))


func follow(_spot: Vector2, _dt: float, _below := 1.6) -> void:
	look = LOOK
	place_camera()
