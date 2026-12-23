extends SceneTree
## Runs one scene built from code: camera, light, pixel buffer, people, walking, stills and film.
## A scene extends this and fills in dress(), people(), floor_at(), inside(), blocks, views and routes.
##   (no option)          play: WASD, Shift walks slowly, 1-4 grey model, colour, light, finished, Esc quits
##   -- --shots=DIR [--only=a,b] [--stage=0..3] [--raw]   stills at native pixels
##   -- --frames=DIR --part=N [--route=NAME] [--secs=N]   quarter N of a route
##   -- --frames=DIR --part=N --hold=VIEW [--secs=14]    the same for a camera that stands still
##   -- --sound with either of them and godot --write-movie  no pictures, only what is heard, --tune=off without the music
##   -- --fps=60                                          steps a second in a film, 20 unless given
##   -- --at=SECONDS                                      what the clock says in a still, 3 unless given
##   -- --walk                                            walks every route without a window, exits 1 if one is blocked
const Kit = preload("kit/mesh.gd")
const Wind = preload("kit/wind.gd")
const Folk = preload("kit/folk.gd")
const Birds = preload("kit/birds.gd")
const Sound = preload("kit/sound.gd")
const Actor = preload("res://actors/hd2d_actor.gd")
const Travel = preload("res://actors/travel.gd")   # Cal walks and runs at the game's own speeds
const BootDust = preload("res://shaders/hd2d_dust.gdshader")
const W := 1408
const H := 792
const DENSITY := 57.0
const PITCH := deg_to_rad(38.0)
const TO_SUN := Vector3(-0.750, 0.650, -0.120)   # the pixel shader holds the same number

var DT := 0.05     # one step of a film or a check, --fps sets it
var here: String   # folder of the scene
var home: String   # folder of this file
var buffer := SubViewport.new()
var set_root := Node3D.new()
var cam := Camera3D.new()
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
var puffs: Array[Dictionary] = []    # dust from his boots
var sound: Sound
var rattles: Array[Dictionary] = []
var banged := -9.0
var stride := 0                      # which foot is down
var rest := 0.0                      # how long a route stands still yet
var look := Vector2.ZERO
var live := false


## What a scene sets. Metres on the plan, x to the right and z towards the camera.
var spot := Vector2(0, 2)            # where Cal starts
var art := "art"                     # sky.png, far.png and pan.png, from the scene's folder
var views := [["front", 0.0, 3.4]]   # name, x and height of the picture's middle
var blocks: Array = []               # centre x, centre z, half width, half depth, turn
var routes := {}                     # name: [start, [[x, z, run, rest], ...]]; "film" is the one that is filmed, rest may be left out
var most := 236                      # steps a route may take
var beacon := Vector2.ZERO          # a lamp in far.png that still blinks
var uneven := 1.0                    # how badly the generator runs, 0 for a steady one
var pan_x := Vector2(-1.5, 1.9)      # how far the camera follows
var pan_u := Vector2(2.7, 4.7)


## Build the set, lamps and signs.
func dress() -> void:
	pass


## Put people and smoke in, after the light is set.
func people() -> void:
	pass


## Something else to look at instead of the scene, such as a prop sheet. True if it was built.
func sheet() -> bool:
	return false


## Height of the ground a person stands on.
func floor_at(_p: Vector2) -> float:
	return 0.0


## Outer limit of where a person can go.
func inside(p: Vector2) -> bool:
	return absf(p.x) < 10.0 and p.y > -1.0 and p.y < 6.0


func _initialize() -> void:
	here = (get_script() as Script).resource_path.get_base_dir()
	home = here
	var parent := (get_script() as Script).get_base_script()
	if parent:
		home = parent.resource_path.get_base_dir()
	_run()


func option(key: String, fallback := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a == "--" + key:
			return "yes"
		if a.begins_with("--" + key + "="):
			return a.split("=", true, 1)[1]
	return fallback


func shader(file: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(home.path_join(file))
	surfaces.append(m)
	return m


func picture(file: String) -> ImageTexture:
	return ImageTexture.create_from_image(Image.load_from_file(here.path_join(file)))


func _build() -> void:
	buffer.size = Vector2i(W, H)
	buffer.own_world_3d = true
	buffer.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	buffer.positional_shadow_atlas_size = 2048
	root.add_child(buffer)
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
	cam.rotation.x = -PITCH
	cam.near = 1.0
	cam.far = 120.0
	set_root.add_child(cam)
	cam.current = true
	var sun := DirectionalLight3D.new()
	set_root.add_child(sun)
	sun.basis = Basis.looking_at(-TO_SUN)
	sun.shadow_enabled = true
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 0.5
	sun.shadow_blur = 0.35
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 90.0
	pixel = shader("kit/pixel.gdshader")
	TranslationServer.set_locale(option("lang", "zh_CN"))
	if sheet():
		return
	dress()
	_backdrop()
	if option("raw") == "":
		_grade()
	set_stage(int(option("stage", "3")))
	people()
	_hear()
	if cal == null:
		cal = _person("cal", spot)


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
	var s := shader("kit/ground.gdshader")
	s.set_shader_parameter("zone", zone)
	s.set_shader_parameter("kerb_z", kerb_z)
	m.material_override = s
	set_root.add_child(m)


## Where, colour, strength, reach, casts shadows, and the swinging part it hangs from if there is one.
func _lamp(at: Vector3, l: Array) -> OmniLight3D:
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
func _sign(s: Dictionary, frame := Transform3D.IDENTITY) -> void:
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
	sky = shader("kit/backdrop.gdshader")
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
	post = shader("kit/grade.gdshader")
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	m.mesh = q
	m.extra_cull_margin = 1000.0
	m.material_override = post
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(0, 0, -2.0)
	cam.add_child(m)


func _person(id: String, at: Vector2) -> Actor:
	var p := Actor.new(id)
	set_root.add_child(p)
	p.actor_mat.shader = load(home.path_join("kit/person.gdshader"))
	p.position = Vector3(at.x, floor_at(at), at.y)
	if id == "cal":
		p.can_run = true          # without this he walks at running speed
		p.l3_trigger_at = 4.6
	else:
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


## puffs is for an engine: how many a second.
func _smoke(at: Vector3, size: Vector2, lean: float, puffs := 0.0, tint := Color("edc2ad")) -> void:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	m.mesh = q
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var s := shader("kit/smoke.gdshader")
	s.set_shader_parameter("lean", lean)
	s.set_shader_parameter("puffs", puffs)
	s.set_shader_parameter("tint", tint)
	m.material_override = s
	m.rotation.x = -PITCH
	m.position = at + m.basis.y * size.y * 0.5 + m.basis.x * size.x * 0.2 * signf(lean)
	set_root.add_child(m)


## A townsperson from folk/ with a routine, see kit/folk.gd.
func _folk(id: String, at: Vector2, routine: Array) -> Folk:
	var f := Folk.new(id, home, load(home.path_join("kit/person.gdshader")), load("res://shaders/hd2d_contact_shadow.gdshader"))
	set_root.add_child(f)
	f.position = Vector3(at.x, floor_at(at), at.y)
	f.ground = floor_at
	f.routine = routine
	f.tick(0.01)
	folk.append(f)
	if not routine.any(func(s: Array) -> bool: return s[0] == "walk"):
		blocks.append([at.x, at.y, 0.22, 0.16, 0.0])
	return f


func _birds(perches: Array, count: int) -> void:
	birds = Birds.new(perches, count, load(home.path_join("kit/person.gdshader")))
	set_root.add_child(birds)
	wind.bang.connect(func(where: Vector3) -> void: birds.startle(where, 4.0))


## Dust in the air over the whole set, or moths round one lamp.
func _flecks(at: Vector3, count: int, kind := 0) -> void:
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
	var s := shader("kit/flecks.gdshader")
	s.set_shader_parameter("kind", kind)
	n.material_override = s
	n.position = at
	set_root.add_child(n)


func place_camera() -> void:
	# Hold the camera on the pixel grid so still things never shimmer
	var u := snappedf(look.y, 1.0 / DENSITY)
	var x := snappedf(look.x, 1.0 / DENSITY)
	var up := Vector3(0, cos(PITCH), -sin(PITCH))
	var back := Vector3(0, sin(PITCH), cos(PITCH))
	cam.position = Vector3(x, 0, 0) + up * u + back * 40.0
	if sky.shader:
		sky.set_shader_parameter("look", Vector2(x, u))
	if post.shader:
		post.set_shader_parameter("look", Vector2(x, u))


func clear(p: Vector2) -> bool:
	if not inside(p):
		return false
	for b in blocks:
		var d := (p - Vector2(b[0], b[1])).rotated(float(b[4]))
		if absf(d.x) < float(b[2]) + 0.22 and absf(d.y) < float(b[3]) + 0.16:
			return false
	return true


func walk(want: Vector2, dt: float, run: bool) -> void:
	var speed := Travel.RUN_SPEED if run else Travel.FOOT_SPEED
	var v := want.limit_length(1.0) * speed
	var before := spot
	for axis: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
		var next := spot + v * axis * dt
		if clear(next) and absf(floor_at(next) - floor_at(spot)) < 0.25:
			spot = next
	var moved := (spot - before) / maxf(dt, 0.0001)
	cal.tick(moved, dt, run)
	cal.position = Vector3(spot.x, floor_at(spot), spot.y)
	if cal.just_skidded:
		_boot_dust(cal.just_skid_dir * 0.18, 3, Vector3(cal.just_skid_dir * 1.1, 0.25, 0.06))
		sound.once("skid", -9.0, cal.position)
	elif cal.just_stepped:
		var side := -signf(moved.x)
		_boot_dust(side * 0.16, 2, Vector3(side * 0.85, 0.22, 0.05))
	_age_dust(dt)
	var foot := int(cal.walk_dist * 2.0)
	if moved.length() > 0.3 and foot != stride:
		sound.once(underfoot(spot), -7.0 if run else -12.0, cal.position, 6)
	stride = foot


## What Cal's boots land on: "stone" or "sand".
func underfoot(_p: Vector2) -> String:
	return "sand"


## The scene's own sounds, after people() so it can use them. The wind, the birds and Cal's boots are already in.
func noises() -> void:
	pass


## Sounds again and again while the wind at a place is above a strength. 0 for something that does not need wind.
func _rattle(title: String, db: float, at: Vector3, kinds: int, gap: Vector2, over := 0.5) -> void:
	rattles.append({"title": title, "db": db, "at": at, "kinds": kinds, "gap": gap, "over": over, "wait": gap.x})


func _hear() -> void:
	sound = Sound.new(home.path_join("sound"))
	set_root.add_child(sound)
	buffer.audio_listener_enable_3d = true
	var near := func() -> float: return wind.at(cal.position if cal else Vector3.ZERO)
	sound.loop("wind", -4.0, func() -> float: return 0.30 + 0.70 * near.call())
	sound.loop("gust", -12.0, func() -> float: return smoothstep(0.15, 1.0, near.call()))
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


## The same puffs as in the game, see world/stage.gd there.
func _boot_dust(dx: float, count: int, push: Vector3) -> void:
	for i in count:
		var m := MeshInstance3D.new()
		m.mesh = QuadMesh.new()
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var s := ShaderMaterial.new()
		s.shader = BootDust
		s.set_shader_parameter("puff_color", Color(0.92, 0.74, 0.46, 0.62))
		s.render_priority = 5
		m.material_override = s
		m.position = cal.position + Vector3(dx + randf_range(-0.10, 0.10), randf_range(0.08, 0.16), 0.04 + randf_range(-0.08, 0.08))
		set_root.add_child(m)
		puffs.append({"node": m, "push": push + Vector3(randf_range(-0.32, 0.32), randf_range(0.24, 0.52), randf_range(-0.18, 0.18)),
			"age": 0.0, "last": randf_range(0.24, 0.34), "from": randf_range(0.10, 0.14), "to": randf_range(0.22, 0.30)})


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


func follow(dt: float) -> void:
	var u := floor_at(spot) * cos(PITCH) - spot.y * sin(PITCH)
	var goal := Vector2(clampf(spot.x * 0.35, pan_x.x, pan_x.y), clampf(u + 3.0, pan_u.x, pan_u.y))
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


## Anything else of the scene's own that moves.
func stir(_dt: float) -> void:
	pass


## Lamp glow and focus happen at window size, over the finished pixels.
func _screen() -> void:
	var small := Vector2i(352, 198)
	var chain := {}
	for step in [["glow_x", buffer, Vector2(1, 0), 0.70, small], ["glow", "glow_x", Vector2(0, 1), 0.0, small], ["soft_x", buffer, Vector2(1, 0), 0.0, Vector2i(704, 396)], ["soft", "soft_x", Vector2(0, 1), 0.0, Vector2i(704, 396)]]:
		var v := SubViewport.new()
		v.size = step[4]
		v.disable_3d = true
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var r := ColorRect.new()
		r.size = Vector2(step[4])
		var m := ShaderMaterial.new()
		m.shader = load(home.path_join("kit/blur.gdshader"))
		var from: SubViewport = buffer if step[1] is SubViewport else chain[step[1]]
		m.set_shader_parameter("src", from.get_texture())
		m.set_shader_parameter("dir", step[2])
		m.set_shader_parameter("gate", step[3])
		m.set_shader_parameter("grid", Vector2(step[4]) * (1.0 if String(step[0]).begins_with("glow") else 2.0))
		r.material = m
		v.add_child(r)
		root.add_child(v)
		chain[step[0]] = v
	var view := ColorRect.new()
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	final.shader = load(home.path_join("kit/final.gdshader"))
	final.set_shader_parameter("pixels", buffer.get_texture())
	final.set_shader_parameter("soft", (chain["soft"] as SubViewport).get_texture())
	final.set_shader_parameter("glow", (chain["glow"] as SubViewport).get_texture())
	final.set_shader_parameter("strength", 0.0 if option("raw") != "" or option("stage", "3") != "3" else 1.0)
	view.material = final
	root.add_child(view)


func _run() -> void:
	await process_frame
	_build()
	_screen()
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	look = Vector2(views[0][1], views[0][2])
	place_camera()
	seed(20261222)   # every part of a film must draw the same dust
	DT = 1.0 / float(option("fps", "20"))
	for i in roundi(float(option("at", "3.0")) / DT):
		tick(DT)
	if option("shots") != "":
		await _shots(option("shots"))
		quit()
	elif option("frames") != "":
		await _film(option("frames"), int(option("part", "0")))
		quit()
	elif option("walk") != "":
		_count()
		quit(_dry_run())
	else:
		live = true
		if sound:
			sound.start(age)


## What one frame costs, for the notes. The software renderer on this machine cannot give a frame rate.
func _count() -> void:
	var tris := 0
	var parts := 0
	for m in set_root.find_children("*", "MeshInstance3D", true, false):
		if (m as MeshInstance3D).mesh is ArrayMesh:
			parts += 1
			for i in m.mesh.get_surface_count():
				tris += m.mesh.surface_get_array_index_len(i) / 3
	print("COUNT triangles ", tris, " meshes ", parts)


func _shots(out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var only := option("only")
	for s in views:
		if only != "" and not s[0] in only.split(","):
			continue
		look = Vector2(s[1], s[2])
		place_camera()
		for i in 5:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(s[0] + ".png"))
		print("SHOT ", s[0])


func _step(route: Array) -> void:
	rest = maxf(0.0, rest - DT)
	if route.size() > 0 and rest == 0.0:
		var goal := Vector2(route[0][0], route[0][1])
		if spot.distance_to(goal) < (0.30 if route[0][2] else 0.16):
			var done: Array = route.pop_front()
			if done.size() > 3:
				rest = done[3]
	var want := Vector2.ZERO
	var run := false
	if route.size() > 0 and rest == 0.0:
		want = (Vector2(route[0][0], route[0][1]) - spot).normalized()
		run = route[0][2]
	walk(want, DT, run)
	follow(DT)
	tick(DT)


## Nobody may walk through things. Walks every leg of a routine against the same blocks the player meets.
func _folk_run() -> int:
	var bad := 0
	for f in folk:
		var from := Vector2(f.position.x, f.position.z)
		for s: Array in f.routine:
			if s[0] != "walk":
				continue
			var to := Vector2(s[1], s[2])
			for i in 41:
				var p := from.lerp(to, i / 40.0)
				for b in blocks:
					var d := (p - Vector2(b[0], b[1])).rotated(float(b[4]))
					if absf(d.x) < float(b[2]) + 0.12 and absf(d.y) < float(b[3]) + 0.10:
						print("FOLK walks through the block at %.2f, %.2f on the way to %.2f, %.2f" % [b[0], b[1], to.x, to.y])
						bad = 1
						break
			from = to
	print("FOLK ", folk.size(), " BLOCKED" if bad else " ok")
	return bad


func _dry_run() -> int:
	var stuck := _folk_run()
	for name: String in routes:
		var route: Array = routes[name][1].duplicate()
		spot = routes[name][0]
		var took := 0.0
		for n in roundi(most * 0.05 / DT):
			took += DT * float(not route.is_empty())
			_step(route)
		stuck += int(not route.is_empty())
		print("ROUTE %s %s, %.1f s, %d points left, at x %.2f z %.2f floor %.2f" % [name, "ok" if route.is_empty() else "BLOCKED", took, route.size(), spot.x, spot.y, floor_at(spot)])
	return stuck


func _film(out: String, part: int) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var hold := option("hold")
	var path := option("route", "film")
	var total := roundi(float(option("secs", "14")) / DT)
	var fresh := true
	var route: Array = [] if hold != "" else routes[path][1].duplicate()
	if hold == "":
		spot = routes[path][0]
		follow(0.0)
	for v in views:
		if v[0] == hold:
			look = Vector2(v[1], v[2])
			place_camera()
	var ear := option("sound") != ""
	var trail: FileAccess
	if ear:
		trail = FileAccess.open(out.path_join("cal.txt"), FileAccess.WRITE)   # where he stands in each picture, for close-ups
		if sound.tune and option("tune") == "off":
			sound.tune.stream = null
		buffer.render_target_update_mode = SubViewport.UPDATE_DISABLED
		sound.start(age)
	for n in total:
		if hold != "":
			cal.tick(Vector2.ZERO, DT, false)
			tick(DT)
		else:
			_step(route)
		if ear:
			trail.store_line("%d %d" % [roundi((spot.x - look.x) * DENSITY + W * 0.5), roundi((look.y - floor_at(spot) * cos(PITCH) + spot.y * sin(PITCH)) * DENSITY + H * 0.5)])
			await process_frame
		elif n % int(option("every", "1")) == 0 and n * int(option("of", "4")) / total == part and not FileAccess.file_exists(out.path_join("%04d.png" % n)):
			# Glow and focus lag the picture by a frame or two, so only the first one has to wait for them
			for i in (3 if fresh else 1):
				await RenderingServer.frame_post_draw
			fresh = false
			root.get_texture().get_image().save_png(out.path_join("%04d.png" % n))
	print("FRAMES ", part, " left ", route.size(), " at ", spot)


func _process(dt: float) -> bool:
	if live:
		var want := Vector2(
			float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
		want = Vector2(want.x, want.y / Travel.DECK_Y).normalized()   # as fast up the picture as across
		walk(want, dt, not Input.is_physical_key_pressed(KEY_SHIFT))
		follow(dt)
		tick(dt)
		if Input.is_physical_key_pressed(KEY_ESCAPE):
			return true
		if sound and sound.tune:   # M held down takes the tune away, to hear the place alone
			sound.tune.stream_paused = Input.is_physical_key_pressed(KEY_M)
		for n in 4:
			if Input.is_physical_key_pressed(KEY_1 + n):
				set_stage(n)
	return false
