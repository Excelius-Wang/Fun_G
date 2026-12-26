extends "res://world/scenic/scene.gd"
## The salt flat at night in the dust, from the exploring camera. It holds the things and the light;
## opening.gd says what happens. The rule of the place: a lamp of one's own shows the ground and blinds one for what is far.
const Ground = preload("ground.gd")
const Truck = preload("truck.gd")
const Figure = preload("figure.gd")
const Lamp = preload("lamp.gd")
const Carry = preload("carry.gd")
const MARKS := 640                     # how many prints of boots and wheels the salt keeps
const TUG_BEGINS := 27.0              # where her bow stands over the way
const Heap = preload("heap.gd")
const Tug = preload("tug.gd")
const Column = preload("column.gd")
const Beast = preload("res://battle/beast.gd")
const SmallCrab = preload("res://battle/small_crab.gd")
const BigCrab = preload("res://battle/big_crab.gd")
const Dust = preload("res://battle/fx.gd")
const DUSK := {"sun_col": Color(0.80, 0.84, 0.93), "sky_col": Color(0.66, 0.60, 0.62), "side_col": Color(0.58, 0.50, 0.51), "bounce_col": Color(0.56, 0.49, 0.47)}
const NIGHT := {"sun_col": Color(0.89, 0.87, 0.81), "sky_col": Color(0.44, 0.45, 0.54), "side_col": Color(0.38, 0.38, 0.48), "bounce_col": Color(0.42, 0.41, 0.48)}
const MOON := {"sun_col": Color(0.855, 0.85, 0.87), "sky_col": Color(0.36, 0.38, 0.55), "side_col": Color(0.31, 0.32, 0.49), "bounce_col": Color(0.35, 0.36, 0.48)}      # what the moon falls on is hardly blue, only the shade is: cracked white in blue light is ice
const FIRE := Color(1.0, 0.62, 0.30)
const GLOW := Color(1.0, 0.90, 0.75)    # the lamp at home, once the eyes are used to the dark
const WARM := Color("ffdcb2")            # salt is white: under a lamp it goes the colour of cream, not of sand
const SMALL := 0.62

var tug: Tug
var truck: Truck
var small: SmallCrab
var big: BigCrab
var cloak := 0.0                       # 1: of what carries the small lamp one sees only the light and the shadows of its legs
var legs := 2.0                        # how many of them
var _stride := 0.0
var _legs_at := Vector2.ZERO
var white: Array[Column] = []          # the white cars, nose to the left
var _pale: ShaderMaterial              # they are white even at night: each stands in the lamps of the next
var seek := 0.0                        # the search light of the last one
var seek_from := Vector3.ZERO
var fx: Dust
var crust: ShaderMaterial
var floor_mesh: MeshInstance3D
var figures: Array[Figure] = []
var props := Node3D.new()
# Light
var thick := 1.0
var moon := 0.0
var late := 0.0                        # 0 the last of the evening is still in the dust, 1 night
var lantern := 0.0                     # 1 burns
var lantern_on := true                 # what the player has set it to
var heads := 0.0
var heads_on := false
var home := 1.0                        # what one can see of the far lamp if nothing blinds one
var lure := 0.0                        # another lamp out there, that walks
var lure_at := Vector2.ZERO
var leak := 0.0                        # how hard the water runs out
var jet: Array[MeshInstance3D] = []
var pane := 0.0                        # the round window in the big crab's door
var crab_light := 0.0                  # the lamp the small one carries
var flash := 0.0
var flash_from := Vector2(-20, -20)    # where the gun is, on the plan
var flash_far := 13.0
var hush := 0.0
var shake := 0.0
var glare := 0.0                       # eyes get used to the dark slowly
var wake := Vector4.ZERO                # salt behind the white cars, see dust.gdshader
var eyes := 0.0                        # 1 they are used to the dark: the ground shows, holes glint, the lamp at home lays a way over the salt
var focus_at := Vector2.ZERO            # for tools: whom the camera follows
var lead := Vector2.ZERO               # the camera looks a little ahead
var held := Vector2.INF                # or at a place of its own
var wet: Array[Vector4] = []           # drops behind the truck
var lamp_node := Node3D.new()          # the lantern Cal carries
var _carry := Carry.new()
var _lamp: OmniLight3D
var _crab_lamp: OmniLight3D
var hung: Lamp                         # Nora's, in the gap
var _hung_light: OmniLight3D
var _hook := Vector3(Ground.HOME.x - 1.13, 2.30, Ground.HOME.y)
var _spot: SpotLight3D
var _spill: OmniLight3D
var _round: OmniLight3D                # so much light is in the dust that one always sees the truck one sits in
var rides := false                     # Cal sits in the truck
var cabin := 0.0                       # the bulb in the cab
var gust := 0.0                        # 1 the wind has pressed the flame down
var about := 0.0                       # how much farther than usual one sees around him: when he stands with somebody
var set_down := Vector2.INF            # the lantern stands on the ground here
var lamps := 2                         # how many headlamps the truck has
var _cold: Array[SpotLight3D] = []
var _eye: SpotLight3D
var _marks := MultiMesh.new()
var _dents: ShaderMaterial
var _next := 0
var _ruts := {}
var _pass: Array[OmniLight3D] = []     # what the white cars shed to their side. It goes by with them, over the ground and over the truck
var _lit_glass: MeshInstance3D
var close := 0.0                       # how near the big one is, 1 beside the truck
var _porthole: OmniLight3D             # what falls through the round window


func _init() -> void:
	plan = Ground.new()
	uneven = 0.0
	views = [["front", 0.0, 0.0]]
	pan_x = Vector2(-90, 90)


func build() -> void:
	light()
	sun.directional_shadow_max_distance = 70.0
	dress()
	_grade()
	truck = Truck.new(pixel)
	set_root.add_child(truck)
	truck.stand(Ground.TRUCK, Ground.HEADING)
	small = SmallCrab.new("lamp" if SmallCrab.THINGS.has("lamp") else "lid", 5, tilt)
	big = BigCrab.new(tilt)
	for c: Beast in [small, big]:
		set_root.add_child(c)
		surfaces.append_array(c.materials())
		c.set_stance("carry")
		c.hide()
	small.scale = Vector3.ONE * SMALL
	fx = Dust.new(self)
	cal = person("cal", plan.spot)
	sun.shadow_bias = 0.08                 # it stands so low that round things would throw combs of shade on themselves
	sun.shadow_normal_bias = 1.8
	_brown(cal.shadow_mat)
	cal.shadow_node.position.z = -0.07     # right under him: on pale salt one sees every gap
	lamp_node.add_child(_lantern())
	set_root.add_child(lamp_node)
	_lamp = _omni(WARM, 7.5)
	_lamp.shadow_caster_mask = 1           # his own shadow would hide half of what he carries it for
	cal.mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in cal.get_children():
		if c is MeshInstance3D and c.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			c.layers = 2
	_crab_lamp = _omni(Color("ffddae"), 5.0)
	_crab_lamp.shadow_opacity = 0.55       # it hangs so close over its own back that the shade under it would be a black plate
	_spot = SpotLight3D.new()
	_spot.light_color = Color("ffe2b0")
	_spot.spot_range = 17.0
	_spot.spot_angle = 34.0
	_spot.spot_angle_attenuation = 2.2
	_spot.spot_attenuation = 0.8
	_spot.shadow_enabled = true
	_spot.shadow_bias = 0.05
	set_root.add_child(_spot)
	_spill = _omni(Color("ffdca4"), 4.6)   # what the lamps shed right before the bumper, or the light on the salt would hang loose
	_spill.shadow_enabled = false
	_round = _omni(Color("8fa2d8"), 9.0)
	_round.shadow_enabled = false
	_porthole = _omni(Color("ffa850"), 11.0)
	_porthole.shadow_enabled = false
	pixel.set_shader_parameter("netting", 0.0)
	pixel.set_shader_parameter("dirt", Color(0.86, 0.82, 0.76))      # what blows about here is salt, not the red sand of the town
	_hear()
	finish()


func _omni(tint: Color, far: float) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.light_color = tint
	o.omni_range = far
	o.omni_attenuation = 1.0
	o.light_energy = 0.0
	o.shadow_enabled = true
	o.shadow_bias = 0.06
	set_root.add_child(o)
	return o


func own(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://opening/" + path)
	surfaces.append(m)
	return m


func _grade() -> void:
	post = own("dust.gdshader")
	for f: String in ["billow_a", "billow_b", "strokes"]:
		post.set_shader_parameter(f, load("res://opening/art/%s.png" % f))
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
	crust = own("salt.gdshader")
	for f: String in ["crust", "crust_face", "crust_plate"]:
		crust.set_shader_parameter(f, load("res://opening/art/%s.png" % f))
	crust.set_shader_parameter("stakes", PackedVector2Array(Ground.STAKES.map(func(q: Array) -> Vector2: return Vector2(q[0], q[1]))))
	floor_mesh = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 40)
	floor_mesh.mesh = plane
	floor_mesh.material_override = crust
	floor_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # under a low lamp it would throw stripes on itself
	set_root.add_child(floor_mesh)
	_marks.transform_format = MultiMesh.TRANSFORM_3D
	_marks.use_custom_data = true
	var print_ := PlaneMesh.new()
	print_.size = Vector2.ONE
	_marks.mesh = print_
	_marks.instance_count = MARKS
	for i in MARKS:
		_marks.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -9, 0)))
	_dents = ShaderMaterial.new()
	_dents.shader = preload("marks.gdshader")
	_dents.render_priority = 1
	var all := MultiMeshInstance3D.new()
	all.multimesh = _marks
	all.material_override = _dents
	all.custom_aabb = AABB(Vector3(-300, -10, -100), Vector3(600, 20, 200))
	all.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_root.add_child(all)
	var k := Kit.new(23)
	for i in Ground.STAKES.size():
		var q: Array = Ground.STAKES[i]
		_stake(k, Vector3(q[0], 0, q[1]), 1.30 + 0.30 * fmod(i * 0.618, 1.0), q[2], q[3] == 1)
	k.bake(set_root, "Stakes", pixel)
	k = Kit.new(31)
	for r: Array in Ground.RIDGES:
		_ridge(k, Vector2(r[0], r[1]), r[2], r[3], r[4])
	for q: Array in Ground.STACKS:
		_stack(k, Vector3(q[0], 0, q[1]), q[2], q[3])
	for q: Array in Ground.PILES:
		_pile(k, Vector2(q[0], q[1]), q[2], q[3], q[4], q[5] == 1)
	_pressed(k)
	k.bake(set_root, "Flat", pixel)
	tug = Tug.new(pixel)
	set_root.add_child(tug)
	tug.stand(Ground.TUG, Ground.TUG_YAW)
	set_root.add_child(props)
	# The gap in the sea wall where Nora has hung her lamp
	k = Kit.new(41)
	Lamp.davit(k, Vector3(Ground.HOME.x, 0, Ground.HOME.y), _hook)
	k.bake(set_root, "Davit", pixel)
	hung = Lamp.new(pixel)
	hung.scale = Vector3.ONE * 1.6         # as on the wall
	hung.position = _hook
	set_root.add_child(hung)
	_hung_light = _omni(WARM, 9.0)
	_hung_light.position = _hook + Vector3(0, -0.15, 0.55)
	# Water that runs out of the tank: a thin jet, piece by piece along its bow
	for i in 26:
		var m := MeshInstance3D.new()
		m.mesh = BoxMesh.new()
		m.mesh.size = Vector3.ONE
		var w := StandardMaterial3D.new()
		w.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		w.albedo_color = Color("dff4ff") if i % 4 == 0 else Color("7fb4cc")
		m.material_override = w
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.hide()
		set_root.add_child(m)
		jet.append(m)


## A post that says: up to here it holds. Bare, as one sees them from the sea wall. Salt has climbed it.
func _stake(k: Kit, o: Vector3, high: float, lean: float, down: bool) -> void:
	k.push(Transform3D(Kit.turn(0.4, 0.0, 1.45 if down else lean), o + Vector3(0, 0.07 if down else 0.0, 0)))
	k.rod(Vector3(0, -0.1, 0), Vector3(0, high, 0), 0.056, "8a7264", Kit.WOOD, 0.7, 7)
	k.rod(Vector3(0, high, 0), Vector3(0.006, high + 0.03, 0), 0.042, "c2ab96", Kit.WOOD, 0.3, 7)
	if not down:
		k.lathe(Vector3(0, -0.03, 0), [Vector2(0.17, 0), Vector2(0.115, 0.05), Vector2(0.074, 0.15), Vector2(0.060, 0.36)], "efe6da", Kit.SALT, 0.1, Basis.IDENTITY, 9)
	k.pop()


## A slab of crust: some five corners, thick as a hand, chipped bright along its edge. at is its middle, lean how it lies.
func _slab(k: Kit, at: Vector3, size: float, tall: float, lean: Basis, tint: String) -> void:
	var n := 5 + int(k.r(0, 2.99))
	var top: Array[Vector3] = []
	for i in n:
		var a := TAU * (i + k.r(-0.34, 0.34)) / n
		top.append(Vector3(cos(a) * size, 0, sin(a) * size * 0.78) * k.r(0.70, 1.12) + Vector3(0, tall * 0.5, 0))
	var c := Color(tint)
	var its := k.r(0, 60)
	var face := func(corners: Array, tone: Color) -> void:       # as one piece: the shader would draw a frame round every quad
		var first: int = k.pos.size()
		for p: Vector3 in corners:
			k.vert(at + lean * p, lean.y, tone, Vector2(p.x + 9.0, p.z + 9.0), Vector2(18, 18), Kit.SALT, -1.0, its)
		for i in corners.size() - 2:
			k.idx.append_array(PackedInt32Array([first, first + i + 1, first + i + 2]))
	var inner: Array[Vector3] = []
	for p in top:
		inner.append(p * Vector3(0.86, 1.0, 0.84))
	face.call(inner, c.darkened(0.10))
	for i in n:
		var j := (i + 1) % n
		face.call([inner[i], top[i], top[j], inner[j]], c)
		var p := top[i] - Vector3(0, tall, 0)
		var q := top[j] - Vector3(0, tall, 0)
		var low := Vector3(0.94, 1, 0.94)
		var mid := Vector3(0, tall * 0.42, 0)
		k.quad(at + lean * (q * low + mid), at + lean * (p * low + mid), at + lean * top[i], at + lean * top[j], c.darkened(0.26), Kit.SALT, -1.0, its + i)
		k.quad(at + lean * (q * low), at + lean * (p * low), at + lean * (p * low + mid), at + lean * (q * low + mid), Color("8d796c").lerp(c, 0.22), Kit.SALT, -1.0, its + i + 7)


## Two fields of the pan have been pressed together here, and the crust has broken upwards: slabs that lean on one another, half in the ground, crumbs at their feet.
func _ridge(k: Kit, o: Vector2, half: float, yaw: float, high: float) -> void:
	var along := Vector2(cos(yaw), -sin(yaw))
	var tones := ["f4ede2", "e6dccf", "f8f3ea", "ddd2c5"]
	var t := -1.0
	while t < 1.0:
		var swell := high * (0.50 + 0.50 * sin(t * 6.0 + o.x)) * (1.0 - pow(absf(t), 4.0))
		var p := o + along * t * half + Vector2(-along.y, along.x) * (0.30 * sin(t * 3.7 + o.y) + k.r(-0.12, 0.12))
		var size := k.r(0.34, 0.62) * (0.50 + 0.80 * swell)
		for j in 2 + int(k.r(0, 1.9)):                              # one in front of the other
			var lying := k.r(0.45, 1.15) * (1.0 if k.r(0, 1) > 0.22 else -0.8)
			var here := p + Vector2(k.r(-0.4, 0.4), -0.16 + 0.24 * j)
			var its := size * (1.0 - 0.24 * j)
			_slab(k, Vector3(here.x, its * absf(sin(lying)) * 0.42 + 0.02, here.y), its, k.r(0.10, 0.15) + its * 0.12, Kit.turn(k.r(-0.8, 0.8), lying, k.r(-0.45, 0.45)), k.pick(tones))
		for j in 3:
			_slab(k, Vector3(p.x + k.r(-0.6, 0.6), 0.03, p.y + k.r(0.1, 0.75)), k.r(0.07, 0.19), 0.06, Kit.turn(k.r(-3, 3), k.r(-0.5, 0.5), k.r(-0.4, 0.4)), k.pick(tones))
		t += (size * k.r(0.9, 1.5) + 0.10) / half


## The crust its weight has pushed up along the side of the tug: slabs on edge against the plates, highest where the stern lies deepest.
func _pressed(k: Kit) -> void:
	var tones := ["f4ede2", "e6dccf", "f8f3ea", "ddd2c5"]
	var x := -1.4
	while x < 13.0:
		var deep := clampf(1.0 - x / 14.0, 0.0, 1.0)
		var heap := deep * (0.55 + 0.45 * sin(x * 1.35 + 0.6)) + 0.30 * smoothstep(0.55, 1.0, sin(x * 0.72 + 2.2))      # in heaps, with bare hull between them
		x += k.r(0.40, 0.75)
		if heap < 0.12:
			continue
		var wide := 1.50 * smoothstep(-1.6, 1.0, x)
		for j in 1 + int(heap * 4.0):                                          # the big ones lean on her plates, what broke off them lies before them
			var size := k.r(0.30, 0.52) * (0.65 + 0.95 * heap) * (1.0 - 0.17 * j)
			var at := Ground.TUG + Vector2(x + k.r(-0.35, 0.35), wide + 0.05 + 0.33 * j + k.r(-0.12, 0.12))
			_slab(k, Vector3(at.x, size * (0.62 - 0.10 * j), at.y), size, k.r(0.12, 0.19), Kit.turn(k.r(-0.9, 0.9), k.r(0.75, 1.25) if j < 2 else k.r(-0.5, 0.7), k.r(-0.45, 0.45)), k.pick(tones))
		for j in 2:
			var at := Ground.TUG + Vector2(x + k.r(-0.5, 0.5), wide + k.r(0.9, 2.1))
			_slab(k, Vector3(at.x, 0.03, at.y), k.r(0.06, 0.2), 0.06, Kit.turn(k.r(-3, 3), k.r(-0.4, 0.4), k.r(-0.4, 0.4)), k.pick(tones))


## Slabs of old salt the diggers have pried loose and piled up to be fetched.
func _stack(k: Kit, o: Vector3, yaw: float, rows: int) -> void:
	for j in rows:
		var size := k.r(0.34, 0.46) - 0.02 * j
		_slab(k, o + Vector3(k.r(-0.07, 0.07), 0.065 + j * 0.118, k.r(-0.06, 0.06)), size, k.r(0.10, 0.125), Kit.turn(yaw + k.r(-3, 3), k.r(-0.05, 0.05), k.r(-0.05, 0.05)), k.pick(["f6f0e6", "ece3d6", "f9f5ee"]))
	for i in 3:                            # and what fell off it
		_slab(k, o + Vector3(k.r(-0.8, 0.8), 0.04, k.r(0.35, 0.7)), k.r(0.09, 0.17), 0.07, Kit.turn(k.r(-3, 3), k.r(-0.3, 0.3)), "ece3d6")


## What the diggers pried loose and shovelled together today, higher than a man's belt: a heap of it, and slabs leaning at its foot. Some left the iron standing there.
func _pile(k: Kit, o: Vector2, wide: float, yaw: float, high: float, iron: bool) -> void:
	var along := Vector2(cos(yaw), -sin(yaw))
	var tones := ["f4ede2", "e9e0d3", "f8f3ea", "ddd2c5"]
	Heap.build(k, Vector3(o.x, 0, o.y), wide * 1.08, high * 0.88)
	for i in 6 + int(wide * 3.0):
		var side := k.r(-1.05, 1.05)
		var p := o + along * wide * side + Vector2(0, wide * 0.86 * sqrt(maxf(0.0, 1.0 - side * side * 0.8)) + k.r(-0.05, 0.40))
		var size := k.r(0.10, 0.36)
		_slab(k, Vector3(p.x, size * 0.24, p.y), size, 0.05 + size * 0.24, Kit.turn(k.r(-3, 3), k.r(0.1, 0.9) if size > 0.22 else k.r(-0.35, 0.35), k.r(-0.4, 0.4)), k.pick(tones))
	if iron:
		var foot := o + along * wide * 0.7 + Vector2(0, 0.75)
		k.rod(Vector3(foot.x, 0, foot.y), Vector3(foot.x + 0.34, 1.34, foot.y - 0.30), 0.026, "4c4448", Kit.STEEL, 0.5, 6)


## A storm lantern: iron foot, glass, a hood and a wire to carry it by.
func _lantern() -> Node3D:
	var k := Kit.new(2)
	k.lathe(Vector3.ZERO, [Vector2(0, -0.17), Vector2(0.10, -0.17), Vector2(0.10, -0.10), Vector2(0.06, -0.09)], "5d4a48", Kit.STEEL, 0.4, Basis.IDENTITY, 10)
	k.lathe(Vector3.ZERO, [Vector2(0.06, -0.09), Vector2(0.088, 0.0), Vector2(0.06, 0.09)], "4a5566", Kit.STEEL, 0.0, Basis.IDENTITY, 10)      # cold glass, and over it the lit one
	k.lathe(Vector3.ZERO, [Vector2(0.09, 0.09), Vector2(0.07, 0.14), Vector2(0.03, 0.17), Vector2(0, 0.17)], "5d4a48", Kit.STEEL, 0.4, Basis.IDENTITY, 10)
	for s: float in [-1.0, 1.0]:
		k.rod(Vector3(s * 0.10, -0.10, 0), Vector3(s * 0.08, 0.12, 0), 0.012, "3a3034", Kit.STEEL, 0.0, 5)
	k.rod(Vector3(-0.07, 0.14, 0), Vector3(0, 0.27, 0), 0.010, "3a3034", Kit.STEEL, 0.0, 5)
	k.rod(Vector3(0.07, 0.14, 0), Vector3(0, 0.27, 0), 0.010, "3a3034", Kit.STEEL, 0.0, 5)
	var m := k.bake(Node3D.new(), "Lantern", pixel)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # its light stands beside it, not in it
	k = Kit.new(3)
	k.lathe(Vector3.ZERO, [Vector2(0.06, -0.09), Vector2(0.097, 0.0), Vector2(0.06, 0.09)], "ffd27a", Kit.GLOW, 0.0, Basis.IDENTITY, 10)
	_lit_glass = k.bake(m.get_parent(), "Flame", pixel)
	_lit_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m.get_parent()


func figure(sheet: String, cell: Vector2, foot: float, names: Array, at: Vector2) -> Figure:
	var f := Figure.new(load("res://opening/art/" + sheet), cell, foot, names, PersonLook, Shade)
	set_root.add_child(f)
	f.position = Vector3(at.x, 0, at.y)
	figures.append(f)
	_brown(f.shadow.material_override)
	return f


const NOSE := Vector3(-4.05, 0.90, 0.0)     # where the lamps of a white car are
const SLANT := 0.26                         # they come down from the right. Straight across they would be a side view stuck on


## The white cars on their way to the left, one behind the other from at.
func column(count: int, at: Vector2, gap := 10.5) -> void:
	_pale = pixel.duplicate()
	surfaces.append(_pale)
	for i in count:
		var c := Column.new(_pale, i if i < 3 else 3)
		set_root.add_child(c)
		c.stand(at + Vector2(gap * i, -gap * i * tan(SLANT)), PI + SLANT)
		c.mark = Vector2(truck.position.x, truck.position.z)
		for m: Node in c.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).layers = 2
		white.append(c)
		var s := SpotLight3D.new()
		s.light_color = Color("cfeaff")
		s.spot_range = 20.0
		s.spot_angle = 28.0
		s.spot_attenuation = 0.6
		s.shadow_enabled = i < 2
		s.basis = Basis.looking_at(Vector3(-cos(SLANT), -0.07, sin(SLANT)))
		set_root.add_child(s)
		_cold.append(s)
	for i in 3:
		var o := OmniLight3D.new()
		o.light_color = Color("dde6ec")
		o.omni_range = 9.0
		o.omni_attenuation = 0.6
		o.shadow_enabled = i < 2           # where one car hands over to the next, both throw the shadow, or it would jump
		o.shadow_opacity = 0.62            # the dust all round it is bright as well
		o.light_cull_mask = 1              # not on the cars themselves: white on white they would look like ghosts
		set_root.add_child(o)
		_pass.append(o)
	var belly := MeshInstance3D.new()        # no light gets through under the truck: between axles and wheels it would leave white slits on the salt
	belly.mesh = BoxMesh.new()
	(belly.mesh as BoxMesh).size = Vector3(1.8, 1.0, 5.0)
	belly.position = Vector3(0, 0.5, -0.2)
	belly.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	truck.add_child(belly)
	_eye = SpotLight3D.new()
	_eye.light_color = Color("e2f4ff")
	_eye.spot_range = 24.0
	_eye.spot_angle = 24.0
	_eye.spot_attenuation = 0.4
	_eye.shadow_enabled = true
	set_root.add_child(_eye)


## The shade under somebody in lamplight: a blue one would turn green on the salt.
func _brown(shade: ShaderMaterial) -> void:
	shade.set_shader_parameter("outer", Vector3(0.105, 0.045, 0.048))
	shade.set_shader_parameter("inner", Vector3(0.050, 0.022, 0.028))


## How bright and what colour it is for somebody at a point. People and beasts are flat pictures, so they are told.
func light_at(p: Vector2, tall := 1.0) -> Vector3:
	var night := Vector3(0.56, 0.49, 0.47).lerp(Vector3(0.17, 0.18, 0.27), late).lerp(Vector3(0.44, 0.48, 0.64), moon)
	var sum := night
	if lantern > 0.0:
		var d := p.distance_to(Vector2(lamp_node.position.x, lamp_node.position.z))
		sum += Vector3(1.0, 0.70, 0.42) * lantern * 0.74 * exp(-d * d * 0.055)
	if crab_light > 0.0 and small.visible:
		var d := p.distance_to(Vector2(small.position.x, small.position.z))
		sum += Vector3(1.0, 0.74, 0.36) * crab_light * 0.75 * exp(-d * d * 0.045)
	if heads > 0.0:
		var way := Vector2(cos(truck.rotation.y - PI / 2), -sin(truck.rotation.y - PI / 2))
		var o := p - Vector2(truck.position.x, truck.position.z) - way * 2.6
		var along := o.dot(way)
		var side := absf(o.dot(Vector2(-way.y, way.x)))
		sum += Vector3(1.0, 0.90, 0.70) * heads * smoothstep(1.0, 0.5, side / (1.0 + maxf(along, 0.0) * 0.5)) * smoothstep(-1.0, 0.6, along) * exp(-maxf(along, 0.0) * 0.07) * 1.1
	for c in white:
		if not c.visible:
			continue
		var way := Vector2(-cos(SLANT), sin(SLANT))
		var o := p - Vector2(c.position.x, c.position.z) - way * 3.6
		var along := o.dot(way)
		sum += Vector3(0.62, 0.80, 0.95) * smoothstep(1.0, 0.5, absf(o.dot(Vector2(-way.y, way.x))) / (1.2 + maxf(along, 0.0) * 0.5)) * smoothstep(-1.0, 0.6, along) * exp(-maxf(along, 0.0) * 0.06)
	return sum * (1.0 - 0.72 * minf(1.0, flash) * tall) + Vector3(0.9, 0.40, 0.16) * flash * 0.16


func stir(dt: float) -> void:
	lantern = move_toward(lantern, 1.0 - 0.93 * gust if lantern_on else 0.0, dt / (0.10 if not lantern_on or gust > 0.0 else 0.28))
	heads = move_toward(heads, 1.0 if heads_on else 0.0, dt / 0.12)
	var carried := cal.visible or set_down.is_finite()
	var own_light := maxf(heads * float(rides), lantern * 0.80 * float(carried))
	glare = own_light if own_light > glare else move_toward(glare, own_light, dt * (1.5 + 4.0 * gust))
	eyes = move_toward(eyes, home * (1.0 - moon), dt / 2.2) if glare < 0.15 else move_toward(eyes, 0.0, dt / 0.25)
	var hand := Vector3(set_down.x, 0.18, set_down.y) if set_down.is_finite() else _carry.hang(lamp_node, cal, dt)
	if set_down.is_finite():
		lamp_node.position = hand
		lamp_node.rotation.z = 0.0
	lamp_node.visible = carried
	_lamp.shadow_opacity = 0.55 if set_down.is_finite() else 1.0
	puff = Color(0.30, 0.27, 0.38, 0.45).lerp(Color(0.86, 0.68, 0.44, 0.55), clampf(maxf(lantern, moon * 0.4), 0.0, 1.0))
	_lit_glass.visible = lantern > 0.05
	_lamp.position = hand + Vector3(0, 0.50 if not set_down.is_finite() else 1.6, 0.40)
	_lamp.light_energy = lantern * (4.1 + 0.25 * sin(age * 8.7) + 0.2 * sin(age * 13.1)) * float(carried)
	_crab_lamp.position = small.position + Vector3(0.1, 1.35, 0.7)
	_crab_lamp.light_energy = crab_light * 4.2 * float(small.visible)
	truck.tick(dt)
	_dents.set_shader_parameter("now", age)
	_dents.set_shader_parameter("by", Vector3(hand.x, hand.z, 4.4 * lantern * float(carried) + 0.001))
	_dents.set_shader_parameter("late", maxf(late * 0.85, moon))
	_dents.set_shader_parameter("clear", maxf(maxf(eyes, moon), 1.0 - thick))
	_rut(truck, 1.35, 0.78, 0.30)
	if white.size() > 0 and white[-1].visible:
		_rut(white[-1], 2.4, 1.45, 0.40)
	var nose := truck.at(Vector3(0.0, 1.13, 2.7))
	_spot.position = nose
	_spot.basis = Basis.looking_at(truck.transform.basis * truck.body.basis * Vector3(0, -0.075, 1))
	_spot.light_energy = heads * (9.0 if lamps == 2 else 5.0) * lerpf(0.62, 1.0, thick)
	for i in 2:
		truck.burning[i].visible = heads > 0.4 and i < lamps
	truck.cab.visible = cabin > 0.5
	_spill.position = truck.at(Vector3(0.0, 0.95, 4.1))
	_spill.light_energy = heads * (2.6 if lamps == 2 else 1.5) * maxf(moon, 0.35)
	_round.position = truck.position + Vector3(1.0, 4.2, 3.4)
	_round.light_energy = (0.75 if rides else 0.45) * (1.0 - 0.6 * moon) + heads * 0.35
	_porthole.position = big.position + Vector3(0.6, 3.6, 2.2)
	# Far off there is only the round window. What carries it comes out of the dust as it comes near
	close = smoothstep(9.5, 4.2, Vector2(big.position.x - truck.position.x, big.position.z - truck.position.z).length()) * float(big.visible)
	_porthole.light_energy = pane * close * 3.4 * (1.0 - minf(1.0, flash))
	var beams := PackedVector4Array()
	var way := truck.rotation.y - PI * 0.5
	for s: float in ([-0.74, 0.74] if lamps == 2 else [0.74]) if heads > 0.0 else []:
		var p := truck.at(Vector3(s, 1.13, 2.55))
		beams.append(Vector4(p.x, p.z, way, heads * (0.62 if lamps == 2 else 0.8)))
	for i in white.size():
		var c := white[i]
		var p := c.position + Basis(Vector3.UP, SLANT) * NOSE
		_cold[i].position = p
		_cold[i].light_energy = 9.0 * float(c.visible)
		if beams.size() < 6 and c.visible and absf(p.x - look.x) < 34.0:
			var low := _on_the_ground(p)
			beams.append(Vector4(low.x, low.y, PI + SLANT, -0.9))
	if _eye:
		var by := white.duplicate()          # the three next to the truck
		by.sort_custom(func(c: Column, d: Column) -> bool: return absf(c.position.x - truck.position.x) < absf(d.position.x - truck.position.x))
		for i in _pass.size():
			_pass[i].visible = i < by.size() and by[i].visible
			if _pass[i].visible:
				_pass[i].position = by[i].position + Vector3(0.0, 2.7, 2.3)
				_pass[i].light_energy = 3.0
		var to := truck.at(Truck.HOLE)       # it has seen exactly what it has done
		_eye.position = seek_from
		_eye.light_energy = seek * 16.0
		if seek > 0.0:
			_eye.basis = Basis.looking_at(to - seek_from)
			var a := _on_the_ground(seek_from)
			var b := _on_the_ground(to) - a
			beams.resize(mini(beams.size(), 5))
			beams.append(Vector4(a.x, a.y, atan2(-b.y, b.x), -1.15 * seek))
	while beams.size() < 6:
		beams.append(Vector4.ZERO)
	post.set_shader_parameter("beams", beams)
	post.set_shader_parameter("lantern", Vector4(hand.x, hand.z, 3.4, lantern * float(carried)))
	if small.visible and crab_light > 0.0 or cabin <= 0.0:
		post.set_shader_parameter("crab_lamp", Vector4(small.position.x + 0.1, small.position.z, 2.6, crab_light * float(small.visible)))
	else:                                  # the bulb in the cab does the same for the dust round its panes
		var bulb := truck.at(Vector3(0, 0, 0.9))
		post.set_shader_parameter("crab_lamp", Vector4(bulb.x, bulb.z - 0.85, 1.7, -0.60 * cabin))
	var now_at := Vector2(small.position.x, small.position.z)
	_stride += minf(now_at.distance_to(_legs_at), 0.3) * 3.4 + dt * 0.5
	_legs_at = now_at
	small.card.visible = cloak < 0.98      # no claw may stick out of the dust before he has called
	post.set_shader_parameter("cloak", Vector4(cloak * float(small.visible), legs, _stride, 0.0))
	post.set_shader_parameter("thick", thick)
	post.set_shader_parameter("lee", Vector4(Ground.TUG.x, Ground.TUG.x + 17.0, Ground.TUG.y + 1.6, 1.0))
	post.set_shader_parameter("late", late)
	post.set_shader_parameter("moon", moon)
	post.set_shader_parameter("hush", hush)
	post.set_shader_parameter("wake", wake)
	post.set_shader_parameter("slant", Vector2(truck.position.x, tan(SLANT)))
	var mine := truck.position if rides else cal.position
	post.set_shader_parameter("mine", Vector4(mine.x, mine.z - (0.0 if cal.visible else 1.2), (1.7 if cal.visible else 5.0) + 1.6 * eyes + about, 1.0))
	post.set_shader_parameter("eyes", eyes)
	post.set_shader_parameter("close", close)
	_far_lamps()
	_pour()
	_burn(dt)
	fx.tick(dt)
	for c: Beast in [small, big]:
		if c.visible:
			c.tick(dt)
			var l := light_at(Vector2(c.position.x, c.position.z), 1.0)
			if c == big:
				l += Vector3(0.46, 0.27, 0.13) * pane * close * (1.0 - minf(1.0, flash))
			l += Vector3(0.26, 0.16, 0.08) * eyes
			c.sheet_mat.set_shader_parameter("tint", l)
	for c in white:
		c.tick(dt)
	for f in figures:
		f.tick(dt)
		var l := light_at(Vector2(f.position.x, f.position.z))
		f.skin.set_shader_parameter("air", l)
	cal.actor_mat.set_shader_parameter("air", light_at(Vector2(cal.position.x, cal.position.z)) + Vector3(0.50, 0.39, 0.27) * eyes)
	cal.actor_mat.set_shader_parameter("edge", moon * 0.25 + eyes * 1.3)
	cal.actor_mat.set_shader_parameter("bright", 1.3)
	floor_mesh.position = Vector3(snappedf(look.x, 4.0), 0, snappedf(-look.y / sin(tilt), 4.0))
	for i in range(wet.size() - 1, -1, -1):
		wet[i].w = minf(1.0, wet[i].w + dt * 2.0)
	var near := Ground.POOLS.duplicate()   # the shader knows a dozen, the nearest
	var mid := Vector2(look.x, -look.y / sin(tilt))
	near.sort_custom(func(a: Array, b: Array) -> bool: return mid.distance_squared_to(Vector2(a[0], a[1])) < mid.distance_squared_to(Vector2(b[0], b[1])))
	var holes := PackedVector4Array(near.slice(0, 12).map(func(p: Array) -> Vector4: return Vector4(p[0], p[1], p[2], p[3])))
	crust.set_shader_parameter("pools", holes)
	var drops := PackedVector4Array(wet)
	while drops.size() < 40:
		drops.append(Vector4.ZERO)
	crust.set_shader_parameter("drops", drops)
	crust.set_shader_parameter("moon", moon)
	crust.set_shader_parameter("murk", thick)
	for l: OmniLight3D in [_lamp, _crab_lamp, _spill, _round, _porthole]:      # a surface takes eight of them, and the dark ones count
		l.visible = l.light_energy > 0.001


## The point of the ground that shows where p does, as the dust counts it: at the height of a knee.
func _on_the_ground(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z - (p.y - 0.45) * cos(tilt) / sin(tilt))


## Lamps far away show at their place, or as far towards it as the picture goes. One's own lamp blinds one for them.
func _far_lamps() -> void:
	var clear := pow(1.0 - clampf(glare, 0.0, 1.0), 1.6) * (1.0 - minf(1.0, flash))
	var close := smoothstep(27.0, 14.0, look.distance_to(Vector2(_hook.x, -_hook.z * sin(tilt))))      # it is not far any more: nothing blinds one for it
	hung.rotation.z = 0.06 * sin(age * 2.3)
	_hung_light.visible = close > 0.0
	_hung_light.light_energy = home * close * 3.2 * (1.0 + 0.05 * sin(age * 8.7))
	post.set_shader_parameter("far", PackedVector4Array([_far(Vector2(_hook.x, _hook.z), _hook.y, home * maxf(clear, 0.75 * close)), _far(lure_at, 0.9, lure * clear)]))
	crust.set_shader_parameter("shine", Vector4(Ground.HOME.x, Ground.HOME.y, home * clear * eyes, 0))
	if pane > 0.0 and big.visible:
		var at := (at_pixel(big.position) + big.window() * Vector2(1, -1)) / Vector2(W, H)
		post.set_shader_parameter("pane", Vector4(at.x, at.y, 0.35, pane * (1.0 - 0.8 * glare)))
	else:
		post.set_shader_parameter("pane", Vector4.ZERO)


func _far(at: Vector2, high: float, how: float) -> Vector4:
	var o := at_pixel(Vector3(at.x, high, at.y)) / Vector2(W, H) - Vector2(0.5, 0.5)
	var over := maxf(absf(o.x) / 0.42, absf(o.y) / 0.40)
	if over > 1.0:
		o /= over
	var away := look.distance_to(Vector2(at.x, -at.y * sin(tilt)))
	return Vector4(0.5 + o.x, 0.5 + o.y, lerpf(1.7, 0.62, clampf((away - 10.0) / 90.0, 0.0, 1.0)), how)


## Whether a point is on the picture, with a little to spare.
func shows(p: Vector2, spare := 0.0) -> bool:
	var o := at_pixel(Vector3(p.x, 0.5, p.y)) / Vector2(W, H)
	return o.x > -spare and o.x < 1.0 + spare and o.y > -spare and o.y < 1.0 + spare


## Out of the hole in a bow, broken into drops, a little of it blown back.
func _pour() -> void:
	var from := truck.at(Truck.HOLE)
	var fast := (truck.transform.basis * Vector3(1, 0.10, -0.1)).normalized() * 2.5 * leak
	var n := jet.size() - 5                # the last five jump up again where it lands
	var falls := (fast.y + sqrt(fast.y * fast.y + 18.4 * from.y)) / 9.2
	var bow := func(t: float) -> Vector3: return from + fast * t + Vector3(0, -4.6 * t * t, 0)
	var by := maxf(moon * 0.85, seek)      # it has no light of its own: as bright as whatever falls on it
	for c in white:
		by = maxf(by, float(c.visible) * exp(-pow((c.position.x - from.x) * 0.16, 2.0)))
	by = 0.24 + 0.76 * clampf(maxf(by, flash * 0.5), 0.0, 1.0)
	for i in jet.size():
		jet[i].visible = leak > 0.0
		if leak <= 0.0:
			continue
		var beat := fposmod(i * 0.37 - age * 9.0, 1.0)
		if i < n:
			var a: Vector3 = bow.call(falls * i / n)
			var b: Vector3 = bow.call(falls * (i + 1.0) / n)
			jet[i].basis = Basis.looking_at(b - a, Vector3(0.1, 1, 0.2)) * Basis.from_scale(Vector3(2.2, 2.2, 0.0) / DENSITY + Vector3(0, 0, a.distance_to(b) * (1.15 if i < n * 0.7 or beat > 0.3 else 0.6)))
			jet[i].position = (a + b) * 0.5
		else:
			var t := fposmod(age * 3.2 + i * 0.21, 1.0)
			jet[i].basis = Basis.from_scale(Vector3.ONE * 2.0 / DENSITY)
			jet[i].position = (bow.call(falls) as Vector3) + Vector3(sin(i * 2.4) * 0.22 * t, 0.03 + 0.55 * t * (1.0 - t), cos(i * 2.4) * 0.20 * t)
		(jet[i].material_override as StandardMaterial3D).albedo_color = (Color("e8f6fb") if beat < 0.25 else Color("a4cbd8") if beat < 0.6 else Color("6f9fb4")) * by


## A gun goes off somewhere in the dust: hard low light from there, long shadows towards everybody else.
func _burn(dt: float) -> void:
	flash = maxf(0.0, flash - dt * (1.1 + flash * 2.2))
	var p := at_pixel(Vector3(flash_from.x, 1.6, flash_from.y)) / Vector2(W, H)
	post.set_shader_parameter("flash", Vector4(p.x, p.y, flash_far, flash))
	var centre := Vector2(look.x, -look.y / sin(tilt))
	var to := flash_from - centre
	if flash > 0.02:
		sun.basis = Basis.looking_at(-Vector3(to.x, to.length() * 0.30, to.y).normalized())
	elif eyes > 0.02:                      # the lamp at home, low and far: whatever stands here throws a long shadow away from it
		to = Ground.HOME - centre
		sun.basis = Basis.looking_at(-Vector3(to.x, to.length() * 0.21, to.y).normalized())
	else:
		sun.basis = Basis.looking_at(-Vector3(0.52, 0.74, 0.44))      # the moon stands over home and a little on our side, or every slab would turn us its black back
	var hues := {}
	for key: String in NIGHT:
		hues[key] = (DUSK[key] as Color).lerp(NIGHT[key], late).lerp(MOON[key], moon)
	for m in surfaces:
		for key: String in hues:
			m.set_shader_parameter(key, hues[key])
		m.set_shader_parameter("sun_col", FIRE if flash > 0.02 else GLOW if eyes > 0.02 else MOON.sun_col)
		m.set_shader_parameter("sun_gain", 3.0 * minf(1.0, flash) if flash > 0.02 else (1.25 if m == crust else 1.7) * eyes if eyes > 0.02 else (0.49 if m == crust else 0.98) * moon)
		m.set_shader_parameter("fill_gain", lerpf((lerpf(1.90, 0.24, late) if m == crust else 0.42) + 0.16 * eyes * late, 0.40 if m == crust else 0.90, moon) * (1.0 - 0.6 * minf(1.0, flash)))
	if _pale:
		for q: Array in [["sky_col", Color(0.82, 0.87, 0.93)], ["side_col", Color(0.31, 0.38, 0.51)], ["bounce_col", Color(0.10, 0.13, 0.22)]]:
			_pale.set_shader_parameter(q[0], q[1])
		_pale.set_shader_parameter("fill_gain", 0.80)


## The camera keeps whoever the player moves near the middle.
func follow(spot: Vector2, dt: float, _below := 1.6) -> void:
	var at := held if held.is_finite() else spot + lead
	var beside := 0.0 if held.is_finite() or rides or moon > 0.0 else smoothstep(TUG_BEGINS + 8.0, TUG_BEGINS - 1.0, at.x) * smoothstep(Ground.TUG.x - 7.0, Ground.TUG.x + 2.0, at.x)
	var goal := Vector2(at.x, 0.55 - at.y * sin(tilt) + 2.5 * beside)      # below the tug the camera looks up her side
	look = look.lerp(goal, 1.0 - exp(-dt * 2.8)) if dt > 0.0 else goal
	shake = maxf(0.0, shake - dt * (1.0 + shake * 3.0))
	var was := look
	look += Vector2(sin(age * 83.0), cos(age * 71.0)) * shake * shake * 0.5
	place_camera()
	look = was


func underfoot(_p: Vector2) -> String:
	return "sand"


func trod(at: Vector2, moved: Vector2, left: bool) -> void:
	var way := moved.normalized()
	_lay(at + Vector2(-way.y, way.x) * (0.085 if left else -0.085) - way * 0.05, way, Vector2(0.15, 0.36), 0.0, 0.85)


## A mark in the salt. The oldest one goes.
func _lay(at: Vector2, way: Vector2, size: Vector2, kind: float, deep: float) -> void:
	_marks.set_instance_transform(_next, Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.y)) * Basis.from_scale(Vector3(size.x, 1, size.y)), Vector3(at.x, 0.012, at.y)))
	_marks.set_instance_custom_data(_next, Color(age, kind, randf(), deep))
	_next = (_next + 1) % MARKS


## Both back wheels of whatever drives here, from the last place it left one.
func _rut(who: Node3D, back: float, half: float, wide: float) -> void:
	var p := who.position - who.transform.basis.z * back
	var at := Vector2(p.x, p.z)
	var last: Vector2 = _ruts.get(who, at)
	_ruts[who] = _ruts.get(who, at)
	var way := at - last
	if way.length() > 3.0:
		_ruts[who] = at
	elif way.length() > 0.42:
		_ruts[who] = at
		for s: float in [-1.0, 1.0]:
			_lay((at + last) * 0.5 + Vector2(-way.y, way.x).normalized() * s * half, way.normalized(), Vector2(wide, way.length() * 1.04), 1.0, 0.55)


func noises() -> void:
	sound.loop("leak", -8.0, func() -> float: return minf(1.0, leak * 1.4), Vector3.ZERO)
	sound.loop("sand", -7.0, func() -> float: return 0.55 * thick)
	sound.loop("gust", -9.0, func() -> float: return 0.35 * thick)
