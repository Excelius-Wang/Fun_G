extends SceneTree
## Runs one scene built from code: camera, light, pixel buffer, people, walking, stills and film.
## A scene extends this and fills in dress(), people(), floor_at(), inside(), blocks, views and routes.
##   (no option)          play: WASD, Shift walks slowly, 1-4 grey model, colour, light, finished, Esc quits
##   -- --shots=DIR [--only=a,b] [--stage=0..3] [--raw]   stills at native pixels
##   -- --frames=DIR --part=N                             quarter N of the film route
##   -- --walk                                            walks every route without a window, exits 1 if one is blocked
const Kit = preload("kit/mesh.gd")
const Actor = preload("res://actors/hd2d_actor.gd")
const W := 1408
const H := 792
const DENSITY := 57.0
const PITCH := deg_to_rad(38.0)
const TO_SUN := Vector3(-0.750, 0.650, -0.120)   # the pixel shader holds the same number
const DT := 0.05

var here: String   # folder of the scene
var home: String   # folder of this file
var buffer := SubViewport.new()
var set_root := Node3D.new()
var cam := Camera3D.new()
var pixel := ShaderMaterial.new()
var soft := ShaderMaterial.new()
var post := ShaderMaterial.new()
var final := ShaderMaterial.new()
var sky := ShaderMaterial.new()
var surfaces: Array[ShaderMaterial] = []
var age := 0.0
var cal: Actor
var look := Vector2.ZERO
var live := false

## What a scene sets. Metres on the plan, x to the right and z towards the camera.
var spot := Vector2(0, 2)            # where Cal starts
var art := "art"                     # sky.png, far.png and pan.png, from the scene's folder
var views := [["front", 0.0, 3.4]]   # name, x and height of the picture's middle
var blocks: Array = []               # centre x, centre z, half width, half depth, turn
var routes := {}                     # name: [start, [[x, z, run], ...]]; "film" is the one that is filmed
var most := 236                      # steps a route may take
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
	soft = shader("kit/pixel.gdshader")
	soft.set_shader_parameter("sway", 0.035)
	TranslationServer.set_locale(option("lang", "zh_CN"))
	if sheet():
		return
	dress()
	_backdrop()
	if option("raw") == "":
		_grade()
	set_stage(int(option("stage", "3")))
	people()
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


func _lamp(at: Vector3, l: Array) -> void:
	var o := OmniLight3D.new()
	o.position = at
	o.light_color = Color(l[1])
	o.light_energy = l[2]
	o.omni_range = l[3]
	o.omni_attenuation = 1.1
	o.shadow_enabled = l[4]
	o.shadow_bias = 0.06
	set_root.add_child(o)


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
	for f in ["sky", "far", "pan"]:
		sky.set_shader_parameter(f, picture(art + "/%s.png" % f))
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


func _smoke(at: Vector3, size: Vector2, lean: float) -> void:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	m.mesh = q
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.material_override = shader("kit/smoke.gdshader")
	(m.material_override as ShaderMaterial).set_shader_parameter("lean", lean)
	m.rotation.x = -PITCH
	m.position = at + m.basis.y * size.y * 0.5
	set_root.add_child(m)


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
	var speed := 5.2 if run else 2.6
	var v := want.limit_length(1.0) * speed
	var before := spot
	for axis: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
		var next := spot + v * axis * dt
		if clear(next) and absf(floor_at(next) - floor_at(spot)) < 0.25:
			spot = next
	var moved := (spot - before) / maxf(dt, 0.0001)
	cal.tick(moved, dt, run)
	cal.position = Vector3(spot.x, floor_at(spot), spot.y)


func follow(dt: float) -> void:
	var u := floor_at(spot) * cos(PITCH) - spot.y * sin(PITCH)
	var goal := Vector2(clampf(spot.x * 0.35, pan_x.x, pan_x.y), clampf(u + 3.0, pan_u.x, pan_u.y))
	look = look.lerp(goal, 1.0 - exp(-dt * 2.6)) if dt > 0.0 else goal
	place_camera()


func tick(dt: float) -> void:
	age += dt
	for m in surfaces:
		m.set_shader_parameter("clock", age)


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
	tick(3.0)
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
	if route.size() > 0:
		var goal := Vector2(route[0][0], route[0][1])
		if spot.distance_to(goal) < (0.30 if route[0][2] else 0.16):
			route.pop_front()
	var want := Vector2.ZERO
	var run := false
	if route.size() > 0:
		want = (Vector2(route[0][0], route[0][1]) - spot).normalized()
		run = route[0][2]
	walk(want, DT, run)
	follow(DT)
	tick(DT)


func _dry_run() -> int:
	var stuck := 0
	for name: String in routes:
		var route: Array = routes[name][1].duplicate()
		spot = routes[name][0]
		for n in most:
			_step(route)
		stuck += int(not route.is_empty())
		print("ROUTE %s %s, %d points left, at x %.2f z %.2f floor %.2f" % [name, "ok" if route.is_empty() else "BLOCKED", route.size(), spot.x, spot.y, floor_at(spot)])
	return stuck


func _film(out: String, part: int) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var route: Array = routes["film"][1].duplicate()
	spot = routes["film"][0]
	follow(0.0)
	for n in most:
		_step(route)
		if n * 4 / most == part and not FileAccess.file_exists(out.path_join("%04d.png" % n)):
			for i in 2:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join("%04d.png" % n))
	print("FRAMES ", part, " left ", route.size(), " at ", spot)


func _process(dt: float) -> bool:
	if live:
		var want := Vector2(
			float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
		walk(want, dt, not Input.is_physical_key_pressed(KEY_SHIFT))
		follow(dt)
		tick(dt)
		if Input.is_physical_key_pressed(KEY_ESCAPE):
			return true
		for n in 4:
			if Input.is_physical_key_pressed(KEY_1 + n):
				set_stage(n)
	return false
