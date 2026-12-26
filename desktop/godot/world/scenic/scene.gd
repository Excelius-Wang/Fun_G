extends Node
## One place built from code: camera, light, pixel buffer, people, wind and sound, drawn to the whole window.
## A place extends this, gives its plan and fills in dress(), people() and noises().
## The game moves the people with sync(), see yard.gd. desktop/studies/scene-kit/stage.gd takes stills and film of the same thing.
const Kit = preload("mesh.gd")
const Plan = preload("plan.gd")
const Wind = preload("wind.gd")
const Folk = preload("folk.gd")
const Birds = preload("birds.gd")
const Sound = preload("sound.gd")
const Actor = preload("res://actors/hd2d_actor.gd")
const Travel = preload("res://actors/travel.gd")   # Cal walks and runs at the game's own speeds
const Companion = preload("res://actors/companion.gd")
const Pickup = preload("res://actors/pickup/pickup.gd")
const Order = preload("res://gameplay/pump_order.gd")
const Cargo = preload("res://gameplay/cargo_ledger.gd")
const BootDust = preload("res://shaders/hd2d_dust.gdshader")
const PersonLook = preload("person.gdshader")
const Shade = preload("shade.gdshader")
const Blur = preload("blur.gdshader")
const HOME := "res://world/scenic"
const W := 1408
const H := 792
const DENSITY := 57.0
const PITCH := deg_to_rad(38.0)
const AIR := {"cal": [Vector3(0.98, 0.88, 0.90), 1.45]}   # Cal wears dark clothes, so he takes more of the light round him than others
const TO_SUN := Vector3(-0.750, 0.650, -0.120)   # the pixel shader holds the same number

var buffer := SubViewport.new()
var chain: Dictionary = {}           # small pictures for glow and focus
var screen := ColorRect.new()        # what the window shows
var set_root := Node3D.new()
var cam := Camera3D.new()
var sun := DirectionalLight3D.new()
var pixel := ShaderMaterial.new()
var post := ShaderMaterial.new()
var final := ShaderMaterial.new()
var sky := ShaderMaterial.new()
var surfaces: Array[ShaderMaterial] = []
var age := 0.0
var wind := Wind.new()
var lights: Array = []        # [light, strength]
var extras: Array[Actor] = []
var folk: Array[Folk] = []
var birds: Birds
var cal: Actor
var mina: Actor               # these two only in the game
var pickup: Pickup
var car_at := Vector2.INF     # where the pickup stands, INF if it is somewhere else
var car_angle := 0.0
var rolling := 0.0            # how fast it goes, 0 to 1, for the sound of its tyres
var puffs: Array[Dictionary] = []    # dust from boots
var sound: Sound
var rattles: Array[Dictionary] = []
var banged := -9.0
var strides := {}                    # which foot each of them has down
var look := Vector2.ZERO
var stage := 3                       # 0 grey model, 1 colour, 2 light, 3 finished
var raw := false                     # without grade, glow and focus
var car_there := true                # a place may show the pickup parked; the game puts its own there


## What a place sets. Metres on the plan, x to the right and z towards the camera.
var plan := Plan.new()
var tilt := PITCH                    # how far the camera looks down. People are cut for PITCH, a lower one is for a fight
var to_sun := TO_SUN
var art := "art"                     # sky.png, cloud.png, far.png and pan.png, from the place's folder
var views := [["front", 0.0, 3.4]]   # name, x and height of the picture's middle
var beacon := Vector2.ZERO           # a lamp in far.png that still blinks
var uneven := 1.0                    # how badly the generator runs, 0 for a steady one
var pan_x := Vector2(-1.5, 1.9)      # how far the camera follows
var pan_u := Vector2(2.7, 4.7)


## A scene that was only asked for its props was never put together, so nobody else lets go of these.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for part: Node in [buffer, screen, set_root, cam, sun]:
			if is_instance_valid(part) and not part.get_parent():
				part.free()


## Build the set, lamps and signs.
func dress() -> void:
	pass


## Put people and smoke in, after the light is set.
func people() -> void:
	pass


## The place's own sounds, after people() so it can use them. The wind, the birds and Cal's boots are already in.
func noises() -> void:
	pass


## What Cal's boots land on: "stone" or "sand".
func underfoot(_p: Vector2) -> String:
	return "sand"


## A foot comes down, for a place where that leaves a mark. moved is the way he goes, left says which foot.
func trod(_at: Vector2, _moved: Vector2, _left: bool) -> void:
	pass


## How things stand in the story, on arrival and whenever that changes. After sync(), so the pickup is there.
func news(_order: Order, cargo: Cargo) -> void:
	pickup.motor.visible = cargo.count_at(Cargo.TRUCK, "pump_motor") > 0


## Anything else of the place's own that moves.
func stir(_dt: float) -> void:
	pass


## Once, when it is in the tree.
func build() -> void:
	light()
	dress()
	_backdrop()
	if not raw:
		_grade()
	set_stage(stage)
	people()
	_hear()
	if cal == null:
		cal = person("cal", plan.spot)
	finish()


## The way to the window. By itself for a sheet of props, which has no place round it.
func finish() -> void:
	_screen()
	look = Vector2(views[0][1], views[0][2])
	place_camera()


## Where a point of the place lies in the picture, in its own pixels.
func at_pixel(p: Vector3) -> Vector2:
	return Vector2((p.x - look.x) * DENSITY + W * 0.5, (look.y - p.y * cos(tilt) + p.z * sin(tilt)) * DENSITY + H * 0.5)


## The buffer, the camera and the low sun, with nothing in it yet.
func light() -> void:
	buffer.size = Vector2i(W, H)
	buffer.own_world_3d = true
	buffer.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	buffer.positional_shadow_atlas_size = 2048
	add_child(buffer)
	buffer.add_child(set_root)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("e8b48c")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	set_root.add_child(env)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = W / DENSITY
	cam.rotation.x = -tilt
	cam.near = 1.0
	cam.far = 120.0
	set_root.add_child(cam)
	cam.current = true
	set_root.add_child(sun)
	sun.basis = Basis.looking_at(-to_sun)
	sun.shadow_enabled = true
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 0.5
	sun.shadow_blur = 0.35
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 90.0
	pixel = shader("pixel.gdshader")


func shader(file: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(HOME.path_join(file))
	surfaces.append(m)
	return m


## A picture of the place's own. The game's are imported, a study's are still loose files.
func picture(file: String) -> Texture2D:
	var path := file if file.is_absolute_path() else ((get_script() as Script).resource_path.get_base_dir().path_join(file))
	return load(path) if path.begins_with("res://") else ImageTexture.create_from_image(Image.load_from_file(path))


func set_stage(n: int) -> void:
	for m in surfaces:
		m.set_shader_parameter("stage", n)


## Loose ground. Zone 0 is road, 1 packed sand, 2 dry salt pan.
func ground(zone: int, at: Vector3, size: Vector2, kerb_z: float) -> void:
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = size
	m.mesh = p
	m.position = at
	var s := shader("ground.gdshader")
	s.set_shader_parameter("zone", zone)
	s.set_shader_parameter("kerb_z", kerb_z)
	m.material_override = s
	set_root.add_child(m)


## Where, colour, strength, reach, casts shadows, and the swinging part it hangs from if there is one.
func lamp(at: Vector3, l: Array) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = at
	o.light_color = Color(l[1])
	o.light_energy = l[2]
	o.omni_range = l[3]
	o.omni_attenuation = 1.1
	o.shadow_enabled = l[4]
	o.shadow_bias = 0.06
	if l.size() > 5:
		o.position = (l[5] as Node3D).transform.affine_inverse() * at
		(l[5] as Node3D).add_child(o)
	else:
		set_root.add_child(o)
	lights.append([o, float(l[2])])
	return o


## Lamplight at this moment: a slow unevenness, and now and then the engine stumbles.
func mains() -> float:
	var f := fmod(age, 11.3) - 8.2
	var dip := 0.42 * exp(-pow((f - 0.25) / 0.13, 2.0)) + 0.24 * exp(-pow((f - 0.72) / 0.10, 2.0))
	return 1.0 - uneven * (0.03 + 0.03 * sin(age * 12.566) + 0.03 * sin(age * 1.9) + dip)


## Letters or numbers painted on something. Shop signs are pictures, so this is for road signs and bay numbers.
func sign_at(s: Dictionary, frame := Transform3D.IDENTITY) -> void:
	var label := Label3D.new()
	var face := SystemFont.new()
	face.font_names = PackedStringArray(["PingFang SC", "Microsoft YaHei", "Noto Sans CJK SC", "WenQuanYi Zen Hei"])
	face.font_weight = 700
	face.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	face.hinting = TextServer.HINTING_NORMAL
	label.font = face
	label.text = s.text if s.get("raw", false) else tr(s.text)
	label.font_size = roundi(float(s.h) * DENSITY * cos(PITCH) * 1.1)
	label.pixel_size = 1.0 / DENSITY
	label.outline_size = 0
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.modulate = Color(s.col)
	label.shaded = false
	var span := face.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x / DENSITY
	var t := Transform3D(Kit.turn(0, 0, s.get("roll", 0.0)), s.at)
	label.transform = frame * t
	label.scale = Vector3(minf(1.0, float(s.w) / span) if span > float(s.w) else 1.0, 1.0 / cos(PITCH), 1.0)
	if s.get("worn", false):
		label.modulate = Color(s.col).darkened(0.25)
	set_root.add_child(label)


func _backdrop() -> void:
	sky = shader("backdrop.gdshader")
	for f in ["sky", "cloud", "far", "pan"]:
		sky.set_shader_parameter(f, picture(art + "/%s.png" % f))
	sky.set_shader_parameter("beacon", beacon)
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(W / DENSITY * 1.02, H / DENSITY * 1.02)
	m.mesh = q
	m.material_override = sky
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(0, 0, -100)
	cam.add_child(m)


func _grade() -> void:
	post = shader("grade.gdshader")
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	m.mesh = q
	m.extra_cull_margin = 1000.0
	m.material_override = post
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(0, 0, -2.0)
	cam.add_child(m)


func person(id: String, at: Vector2, idle := true) -> Actor:
	var p := Actor.new(id)
	set_root.add_child(p)
	p.actor_mat.shader = PersonLook
	if AIR.has(id):
		p.actor_mat.set_shader_parameter("air", AIR[id][0])
		p.actor_mat.set_shader_parameter("bright", AIR[id][1])
	p.shadow_mat.shader = Shade
	p.shadow_node.position.y = 0.03   # flagstones lie up to two centimetres off level
	p.position = Vector3(at.x, plan.floor_at(at), at.y)
	p.can_run = id in ["cal", "mina"]   # without this they walk at running speed
	if id == "cal":
		p.l3_trigger_at = 4.6
	elif idle:
		extras.append(p)
	# A flat sprite is edge-on to this sun, so a second card turned to the light throws the shadow
	var c := MeshInstance3D.new()
	c.mesh = p.mesh_node.mesh
	c.material_override = p.actor_mat
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	c.rotation.y = PI * 0.5 + 0.16
	c.scale.y = cos(PITCH) * 1.15
	c.position = Vector3(0.42, 0, 0.05)
	p.add_child(c)
	return p


## rate is for an engine: how many a second.
func smoke(at: Vector3, size: Vector2, lean: float, rate := 0.0, tint := Color("edc2ad")) -> void:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	m.mesh = q
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var s := shader("smoke.gdshader")
	s.set_shader_parameter("lean", lean)
	s.set_shader_parameter("puffs", rate)
	s.set_shader_parameter("tint", tint)
	m.material_override = s
	m.rotation.x = -tilt
	m.position = at + m.basis.y * size.y * 0.5 + m.basis.x * size.x * 0.2 * signf(lean)
	set_root.add_child(m)


## A townsperson with a routine, see folk.gd.
func townsperson(id: String, at: Vector2, routine: Array) -> Folk:
	var f := Folk.new(id, PersonLook, Shade)
	set_root.add_child(f)
	f.position = Vector3(at.x, plan.floor_at(at), at.y)
	f.ground = plan.floor_at
	f.busy = in_the_way
	f.routine = routine
	f.tick(0.01)
	folk.append(f)
	return f


func flock(perches: Array, count: int) -> void:
	birds = Birds.new(perches, count, PersonLook)
	set_root.add_child(birds)
	wind.bang.connect(func(where: Vector3) -> void: birds.startle(where, 4.0))


## Dust in the air over the whole set, or moths round one lamp.
func flecks(at: Vector3, count: int, kind := 0) -> void:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	m.mesh = q
	m.instance_count = count
	for i in count:
		m.set_instance_transform(i, Transform3D.IDENTITY)
	var n := MultiMeshInstance3D.new()
	n.multimesh = m
	n.custom_aabb = AABB(Vector3(-20, -3, -12), Vector3(40, 14, 24))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var s := shader("flecks.gdshader")
	s.set_shader_parameter("kind", kind)
	n.material_override = s
	n.position = at
	set_root.add_child(n)


func place_camera() -> void:
	# Hold the camera on the pixel grid so still things never shimmer
	var u := snappedf(look.y, 1.0 / DENSITY)
	var x := snappedf(look.x, 1.0 / DENSITY)
	var up := Vector3(0, cos(tilt), -sin(tilt))
	var back := Vector3(0, sin(tilt), cos(tilt))
	cam.position = Vector3(x, 0, 0) + up * u + back * 40.0
	if sky.shader:
		sky.set_shader_parameter("look", Vector2(x, u))
	if post.shader:
		post.set_shader_parameter("look", Vector2(x, u))


## Cal's own way of walking, for a place that is not in the game yet. True if he moved.
func walk(want: Vector2, dt: float, run: bool) -> void:
	var v := want.limit_length(1.0) * (Travel.RUN_SPEED if run else Travel.FOOT_SPEED)
	var spot := Vector2(cal.position.x, cal.position.z)
	var before := spot
	for axis: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
		var next := spot + v * axis * dt
		if plan.clear(next) and plan.climbs(spot, next):
			spot = next
	step(cal, spot, (spot - before) / maxf(dt, 0.0001), dt, run)
	_age_dust(dt)


## Puts somebody on a point: his legs, the dust from his boots and the sound of them.
func step(who: Actor, at: Vector2, moved: Vector2, dt: float, run: bool) -> void:
	who.tick(moved, dt, run)
	who.position = Vector3(at.x, plan.floor_at(at), at.y)
	if who.just_skidded:
		_boot_dust(who, who.just_skid_dir * 0.18, 3, Vector3(who.just_skid_dir * 1.1, 0.25, 0.06))
		sound.once("skid", -9.0, who.position)
	elif who.just_stepped:
		var side := -signf(moved.x)
		_boot_dust(who, side * 0.16, 2, Vector3(side * 0.85, 0.22, 0.05))
	var foot := int(who.walk_dist * 2.0)
	if moved.length() > 0.3 and foot != strides.get(who, 0):
		sound.once(underfoot(at), (-7.0 if run else -12.0) - (0.0 if who == cal else 5.0), who.position, 6)
		trod(at, moved, foot % 2 == 0)
	strides[who] = foot


## One frame of the game. Travel and the companion have already decided where everybody is.
## talk_to is whom Cal is speaking with, INF for nobody.
func sync(m: Travel, mate: Companion, mate_pace: Vector2, along: bool, dt: float, talk_to := Vector2.INF) -> void:
	if mina == null:
		mina = person("mina", mate.pos, false)
		mina.breeze_phase = 0.42
		mina.l3_trigger_at = 5.2
		pickup = Pickup.new(pixel)
		set_root.add_child(pickup)
	var here := m.car_map == m.person_map
	pickup.visible = here
	car_at = m.car if here else Vector2.INF
	car_angle = m.angle
	if here:
		pickup.stand(m.car, m.angle, plan.floor_at)
		pickup.roll(m.speed * dt, age, m.speed)
		rolling = clampf(absf(m.speed) / Travel.MANEUVER_SPEED, 0.0, 1.0)
		if rolling > 0.25 and randf() < rolling * dt * 22.0:
			var tail := m.car - m.forward() * signf(m.speed) * Travel.AXLE + Vector2(0, randf_range(-1, 1) * Travel.HALF_TRACK).rotated(-m.angle)
			_kick(Vector3(tail.x, plan.floor_at(tail), tail.y), 0.0, 1, Vector3(randf_range(-0.4, 0.4), 0.3, 0.1), 2.2)
	cal.visible = not m.aboard
	mina.visible = along and not m.aboard
	if m.aboard:
		cal.position = pickup.position
	else:
		step(cal, m.person, m.walking, dt, m.running)
		if talk_to.is_finite():
			cal.facing = 1 if talk_to.x >= m.person.x else -1
			cal.pose_dir = 3 if talk_to.y + 0.4 < m.person.y else 1
		if along:
			step(mina, mate.pos, mate_pace, dt, mate.running)
	_age_dust(dt)
	for p in extras:
		var near := not m.aboard and Vector2(p.position.x, p.position.z).distance_to(m.person) < 3.5
		p.greeting = near
		if near:
			p.facing = 1 if m.person.x >= p.position.x else -1
	tick(dt)
	if m.aboard:
		follow(m.car + m.motion * 0.38, dt, 3.0)   # looks as far ahead as the camera trails behind
	else:
		follow(m.person, dt, 1.6 if not talk_to.is_finite() else 5.6)   # room for the answers below


## Whether a townsperson on the way from a to b would walk into Cal or the pickup.
func in_the_way(a: Vector2, b: Vector2) -> bool:
	if car_at.is_finite():
		# Measured like Travel does. Stepping away is always allowed, or the two would wait for each other.
		var gap := Travel.spacing(b, car_at, car_angle)
		if gap < Travel.RADIUS + 0.25 and gap < Travel.spacing(a, car_at, car_angle):
			return true
	if cal == null or not cal.visible:
		return false
	var c := Vector2(cal.position.x, cal.position.z)
	return b.distance_to(c) < 0.6 and b.distance_to(c) < a.distance_to(c)


## Where the walking townspeople are, so that Travel stops the car for them.
func crowd() -> PackedVector2Array:
	var all := PackedVector2Array()
	for f in folk:
		all.append(Vector2(f.position.x, f.position.z))
	return all


## On screen or put away. Nothing is drawn or heard of a place that is put away.
func show_on(on: bool) -> void:
	screen.visible = on
	for v: SubViewport in [buffer] + chain.values():
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if on and not sound.on and DisplayServer.get_name() != "headless":
		sound.start(age)
	elif not on and sound.on:
		sound.stop()


## Sounds again and again while the wind at a place is above a strength. 0 for something that does not need wind.
func rattle(title: String, db: float, at: Vector3, kinds: int, gap: Vector2, over := 0.5) -> void:
	rattles.append({"title": title, "db": db, "at": at, "kinds": kinds, "gap": gap, "over": over, "wait": gap.x})


func _hear() -> void:
	sound = Sound.new()
	set_root.add_child(sound)
	buffer.audio_listener_enable_3d = true
	var near := func() -> float: return wind.at(cal.position if cal else Vector3.ZERO)
	sound.loop("wind", -4.0, func() -> float: return 0.30 + 0.70 * near.call())
	sound.loop("gust", -12.0, func() -> float: return smoothstep(0.15, 1.0, near.call()))
	sound.loop("sand", -9.0, func() -> float: return rolling)
	sound.loop("sand", -21.0, func() -> float: return smoothstep(0.25, 1.0, near.call()))
	wind.bang.connect(func(where: Vector3) -> void:
		if age - banged > 0.55:      # one clear bang says more than a rattle
			banged = age
			sound.once("bang", -9.0, where, 3))
	if birds:
		birds.voice.connect(func(what: String, where: Vector3) -> void: sound.once(what, -9.0 if what == "wings" else -17.0, where, 1 if what == "wings" else 3))
	noises()


func _listen(dt: float) -> void:
	for r in rattles:
		r.wait -= dt
		if r.wait <= 0.0 and wind.at(r.at) >= r.over:
			sound.once(r.title, r.db, r.at, r.kinds)
			r.wait = randf_range(r.gap.x, r.gap.y)
	sound.tick(cal.position if cal else Vector3(look.x, 0, 0), dt)


var puff := Color(0.92, 0.74, 0.46, 0.62)      # by day. A place in the dark says what it is there


## The same puffs as in the game, see world/stage.gd there.
func _boot_dust(who: Actor, dx: float, count: int, push: Vector3) -> void:
	_kick(who.position, dx, count, push)


func _kick(at: Vector3, dx: float, count: int, push: Vector3, size := 1.0) -> void:
	for i in count:
		var m := MeshInstance3D.new()
		m.mesh = QuadMesh.new()
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var s := ShaderMaterial.new()
		s.shader = BootDust
		s.set_shader_parameter("puff_color", puff)
		s.render_priority = 5
		m.material_override = s
		m.position = at + Vector3(dx + randf_range(-0.10, 0.10), randf_range(0.08, 0.16), 0.04 + randf_range(-0.08, 0.08))
		set_root.add_child(m)
		puffs.append({"node": m, "push": push + Vector3(randf_range(-0.32, 0.32), randf_range(0.24, 0.52), randf_range(-0.18, 0.18)),
			"age": 0.0, "last": randf_range(0.24, 0.34), "from": randf_range(0.10, 0.14) * size, "to": randf_range(0.22, 0.30) * size})


func _age_dust(dt: float) -> void:
	for p in puffs.duplicate():
		p.age += dt
		var u: float = p.age / p.last
		if u >= 1.0:
			p.node.queue_free()
			puffs.erase(p)
			continue
		p.node.position += p.push * dt * (1.0 - u * 0.55)
		p.node.scale = Vector3.ONE * lerpf(p.from, p.to, smoothstep(0.0, 1.0, u))
		p.node.material_override.set_shader_parameter("alpha_scale", (1.0 - u) * (1.0 - u * 0.45))


## below is how much of the picture is kept clear under his feet.
func follow(spot: Vector2, dt: float, below := 1.6) -> void:
	var u := plan.floor_at(spot) * cos(tilt) - spot.y * sin(tilt)
	var goal := Vector2(clampf(spot.x * 0.35, pan_x.x, pan_x.y), minf(clampf(u + 3.0, pan_u.x, pan_u.y), u + H / DENSITY * 0.5 - below))
	look = look.lerp(goal, 1.0 - exp(-dt * 2.6)) if dt > 0.0 else goal
	place_camera()


func tick(dt: float) -> void:
	wind.step(dt)
	age = wind.age
	var power := mains()
	var now := {"clock": age, "blown": wind.blown, "gusts": wind.gusts, "mains": power, "walker": cal.position if cal else Vector3(0, -99, 0)}
	for m in surfaces:
		for key: String in now:
			m.set_shader_parameter(key, now[key])
	for l in lights:
		l[0].light_energy = l[1] * power
	for p in extras:
		p.tick(Vector2.ZERO, dt, false)
	for f in folk:
		f.tick(dt)
	if birds:
		birds.tick(dt, wind, now.walker)
	stir(dt)
	if sound:
		_listen(dt)


## Lamp glow and focus happen at window size, over the finished pixels.
func _screen() -> void:
	var small := Vector2i(352, 198)
	for step in [["glow_x", buffer, Vector2(1, 0), 0.70, small], ["glow", "glow_x", Vector2(0, 1), 0.0, small], ["soft_x", buffer, Vector2(1, 0), 0.0, Vector2i(704, 396)], ["soft", "soft_x", Vector2(0, 1), 0.0, Vector2i(704, 396)]]:
		var v := SubViewport.new()
		v.size = step[4]
		v.disable_3d = true
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var r := ColorRect.new()
		r.size = Vector2(step[4])
		var m := ShaderMaterial.new()
		m.shader = Blur
		var from: SubViewport = buffer if step[1] is SubViewport else chain[step[1]]
		m.set_shader_parameter("src", from.get_texture())
		m.set_shader_parameter("dir", step[2])
		m.set_shader_parameter("gate", step[3])
		m.set_shader_parameter("grid", Vector2(step[4]) * (1.0 if String(step[0]).begins_with("glow") else 2.0))
		r.material = m
		v.add_child(r)
		add_child(v)
		chain[step[0]] = v
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	final.shader = load(HOME.path_join("final.gdshader"))
	final.set_shader_parameter("pixels", buffer.get_texture())
	final.set_shader_parameter("soft", (chain["soft"] as SubViewport).get_texture())
	final.set_shader_parameter("glow", (chain["glow"] as SubViewport).get_texture())
	final.set_shader_parameter("strength", 0.0 if raw or stage != 3 else 1.0)
	screen.material = final
	add_child(screen)
