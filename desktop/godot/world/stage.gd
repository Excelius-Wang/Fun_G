extends Node3D
const Travel = preload("res://actors/travel.gd")
const Garage = preload("res://world/garage.gd")
const Meadow = preload("res://world/meadow.gd")
const Rig = preload("res://actors/hauler.gd")
const Walker = preload("res://actors/traveller.gd")
const ROAD = preload("res://shaders/basin.gdshader")
const Parts = preload("res://world/parts.gd")
const Map = preload("res://world/streets.gd")
var cam := Camera3D.new()
var truck := Rig.new()
var walker := Walker.new()
var road := ShaderMaterial.new()
var plants: ShaderMaterial
var cover: Array[ShaderMaterial] = []
var view := Vector2.ZERO
var horizon := preload("res://world/horizon.gd").new()
var elapsed := 0.
var in_dialogue := false
var framing := 0.
var pump: MeshInstance3D
var wakes := PackedVector4Array()
var marks := PackedVector4Array()
var next_mark := 0
var next_wave := 0
var previous := Vector2.ZERO
var dust: Array[MeshInstance3D] = []
var next_dust := 0
var rng := RandomNumberGenerator.new()


func _ready():
	rng.seed = 91
	wakes.resize(10)
	marks.resize(64)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.look_at(Vector3(1, -1.13, .62))
	sun.shadow_enabled = true
	sun.shadow_bias = .04
	sun.shadow_normal_bias = .8
	sun.directional_shadow_max_distance = 72.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.light_angular_distance = 0.
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = 30.
	cam.rotation.x = deg_to_rad(-Map.PITCH)
	cam.far = 120
	cam.current = true
	horizon.build(cam)
	road.shader = ROAD
	road.set_shader_parameter("vehicle_scale", Travel.BODY_SCALE)
	road.set_shader_parameter("puddle", Travel.WATER)
	road.set_shader_parameter("radii", Travel.RADII)
	var basin := MeshInstance3D.new()
	var tile := PlaneMesh.new()
	tile.size = Vector2(120., 54.)
	basin.mesh = tile
	basin.position.z = 18.42
	basin.material_override = road
	add_child(basin)
	var built := Node3D.new()
	built.name = "Reoccupied blocks"
	built.scale.y = Map.ELEVATION
	add_child(built)
	var shed: Transform3D = Garage.new().build(built)
	preload("res://world/frontages.gd").new().draw(built, shed)
	var ruins := preload("res://world/reclaimed.gd").new()
	ruins.build(built, shed)
	pump = ruins.salt_pump(built)
	preload("res://world/salvage.gd").new().debris(self)
	# Only static roof and salvage meshes can cut away. The player and
	# their truck use the same paint shader but separate materials.
	for node in built.get_children() + get_children():
		if node is MeshInstance3D:
			var surface = node.material_override
			if surface is ShaderMaterial and surface.shader == Parts.PAINT:
				cover.append(surface)
	plants = Meadow.plant(self, Travel.WATER, Travel.RADII)
	truck.scale = Vector3.ONE * Travel.BODY_SCALE
	add_child(truck)
	walker.can_run = true
	add_child(walker)
	plants.set_shader_parameter("vehicle_scale", Travel.BODY_SCALE)
	var pebbles := Parts.new()
	for i in 385:
		var x := rng.randf_range(-49, 49)
		var z := rng.randf_range(-8., 35.)
		if Map.roadway(x, z) or (x < 0. and x > -11. and z < 0.):
			continue
		var r := rng.randf_range(.048, .35)
		pebbles.tube(
			x, 0, z, r, r * 1.45, ["9c6250", "db9462", "825350", "cc7957"][i % 4], Vector3.UP, 6
		)
	pebbles.bake(self, "Salt stones")
	for i in 36:
		var puff := MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = Vector3(1, .74, .9)
		puff.mesh = m
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color("ecaa76")
		puff.material_override = mat
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puff.hide()
		add_child(puff)
		dust.append(puff)


func reset(m: Travel):
	view = Vector2.ZERO
	previous = m.car
	walker.pose_dir = 1
	walker.facing = 1
	wakes.fill(Vector4.ZERO)
	marks.fill(Vector4.ZERO)
	for p in dust:
		p.hide()


func emit(p: Vector2, water: bool):
	var puff := dust[next_dust]
	next_dust = (next_dust + 1) % dust.size()
	puff.position = Vector3(p.x, .15, p.y)
	puff.rotation = Vector3(rng.randf(), rng.randf(), rng.randf())
	puff.scale = Vector3.ONE * (.079 if water else .126)
	puff.material_override.albedo_color = Color("abe9e3") if water else Color("ffa961")
	puff.set_meta(
		"velocity",
		Vector3(rng.randf_range(-.7, .7), 2.4 if water else .67, rng.randf_range(-.8, .8))
	)
	puff.set_meta("age", 0.)
	puff.set_meta("wet", water)
	puff.show()


func tracks(m: Travel, dt: float):
	for i in wakes.size():
		var w := wakes[i]
		wakes[i] = Vector4(w.x, w.y, w.z + dt * .92, maxf(0, w.w - dt * .82))
	for i in marks.size():
		marks[i].w = maxf(0, marks[i].w - dt * .17)
	if previous.distance_to(m.car) > .26:
		for side in [-1., 1.]:
			var direction := -1. if m.backing else 1.
			var p := (
				m.car
				+ Vector2(-Travel.AXLE * direction, side * Travel.HALF_TRACK).rotated(-m.angle)
			)
			marks[next_mark] = Vector4(p.x, p.y, m.angle, 1.)
			next_mark = (next_mark + 1) % marks.size()
			var front := p + m.forward() * 2. * Travel.AXLE * direction
			emit(p, m.wet(p))
			if m.wet(front):
				wakes[next_wave] = Vector4(front.x, front.y, 0., 1.)
				next_wave = (next_wave + 1) % wakes.size()
				emit(front, true)
		previous = m.car
	for puff in dust:
		if not puff.visible:
			continue
		var age: float = puff.get_meta("age") + dt
		var velocity: Vector3 = puff.get_meta("velocity")
		var wet: bool = puff.get_meta("wet")
		if wet:
			velocity.y -= age * 9.
		puff.position += velocity * dt
		puff.scale += Vector3.ONE * (.07 if wet else .29) * dt
		puff.material_override.albedo_color.a = maxf(0., .8 - age * (1.85 if wet else 1.12))
		puff.set_meta("age", age)
		if age > .73 or puff.position.y < 0.:
			puff.hide()
	road.set_shader_parameter("tracks", marks)
	road.set_shader_parameter("wakes", wakes)


func sync(m: Travel, dt: float, px: float):
	elapsed += dt
	pump.rotation.z = -elapsed * .84 + .24 * sin(elapsed * 1.16)
	truck.position = Vector3(m.car.x, 0, m.car.y)
	truck.rotation.y = m.angle
	truck.roll(m.speed * dt / Travel.BODY_SCALE, elapsed, m.speed)
	# A billboard's head recedes along the camera's up axis. Pull the drawing
	# plane towards the lens without moving its footprint on screen.
	walker.position = Vector3(m.person.x, .05, m.person.y) + cam.basis.z * .87
	walker.visible = not m.aboard
	walker.tick(m.walking, dt, m.running)
	plants.set_shader_parameter("walker", m.person if not m.aboard else Vector2(99, 99))
	plants.set_shader_parameter("truck", m.car)
	plants.set_shader_parameter("angle", m.angle)
	road.set_shader_parameter("car", Vector3(m.car.x, m.car.y, m.angle))
	road.set_shader_parameter("feet", m.car if m.aboard else m.person)
	plants.set_shader_parameter("clock", elapsed)
	road.set_shader_parameter("clock", elapsed)
	tracks(m, dt)
	var subject := m.car if m.aboard else m.person
	var span := m.forward() * Travel.AXLE if m.aboard else Vector2.ZERO
	for surface in cover:
		surface.set_shader_parameter("sight", Vector4(subject.x, subject.y, span.x, span.y))
		surface.set_shader_parameter("up_axis", cam.basis.y)
	var target := m.car + m.motion * .13 if m.aboard else m.person
	target.x = signf(target.x) * maxf(0., absf(target.x) - 3.3)
	target.y = clampf(target.y - 3.55, -2.6, 20.4)
	# Make room for the conversation without hiding the speakers behind the text.
	framing = move_toward(framing, 1. if in_dialogue else 0., dt * 5.)
	target.y = lerpf(target.y, subject.y + .7, smoothstep(0., 1., framing))
	view = view.lerp(target, 1. - exp(-7.5 * dt))
	# Snap only the projected camera. Physics stays continuous.
	# Open a view of the lake from the high road. Keep the familiar
	# camera framing as the driver heads into the alley and south street.
	var overlook := 1.88 * (1. - smoothstep(0., 8., view.y))
	var focus := Vector3(0, 1.56, 0) + cam.basis.y * snappedf(overlook, 1. / px)
	cam.position = (
		focus
		+ cam.basis.z * 36.
		+ Vector3.RIGHT * snappedf(view.x, 1. / px)
		+ cam.basis.y * snappedf(view.y * cam.basis.y.z, 1. / px)
	)
	horizon.follow(view.x, view.y, px, elapsed)
