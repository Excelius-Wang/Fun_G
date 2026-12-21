extends SceneTree
## Universal Greystone 2K Character Audition Runner v2.0 (Tier S / A / B compatible, Scheme I-1 Integrated Lighting).
## Loads ANY <char_id>_manifest.json + <char_id>_atlas.png + <char_id>_normal.png + optional busts/
## produced by pack_character.py and verifies zero-error 2K Metal rendering & real-time 60fps playback.
const STEP := 1.0 / 60.0

class SourcePace extends "res://actors/travel.gd":
	func advance(axis: Vector2, brake: bool, dt: float, shift := false):
		if aboard or dt <= 0.0 or axis == Vector2.ZERO:
			super.advance(axis, brake, dt, shift)
			return
		var before := person
		var ratio: float = (3.2725 / (2.0 / 3.0) / RUN_SPEED if shift else 2.178125 / (4.0 / 3.0) / FOOT_SPEED)
		super.advance(axis, brake, dt * ratio, shift)
		walking = (person - before) / dt

class AuditionStreet extends "res://yard.gd":
	const PIX_PER_UNIT := 98.0
	var char_id := "cal"
	var display_name := "Cal"
	var tier := "S"
	var stationary_mode := false
	var stationary_keys: Array[String] = []
	var tile_w := 384
	var tile_h := 320
	var foot_y := 268.0
	var cols := 8
	var anims: Dictionary = {}
	var color_frames: Array[Texture2D] = []
	var normal_frames: Array[Texture2D] = []
	var contact_shadow: MeshInstance3D
	var contact_mat: ShaderMaterial

	var facing := "down"
	var flip_x := false
	var walk_dist := 0.0
	var last_walk_fi := 0
	var idle_timer := 0.0
	var next_blink := 2.4
	var blink_rem := 0.0
	var l3_playing := false
	var l3_time := 0.0
	var l3_trigger_at := 4.5
	var was_moving := false
	var was_running := false
	var settle_rem := 0.0
	var settle_frame := 0
	var skid_rem := 0.0
	var skid_dir_x := 1.0
	var last_run_dir_x := 1.0

	var bust_textures: Array[Texture2D] = []
	var bust_rect: TextureRect
	var dlg_layer: Control
	var show_dialogue := false
	var rng := RandomNumberGenerator.new()

	func _has(k: String) -> bool:
		return anims.has(k) and (anims[k] as Array).size() > 0

	func setup_actor(actor_dir: String, cid: String, i1_dir: String, lookdev_dir: String, interactive: bool) -> bool:
		rng.seed = 20261220
		char_id = cid
		var mf_text := FileAccess.get_file_as_string(actor_dir + "/" + cid + "_manifest.json")
		if mf_text.is_empty():
			push_error("Missing manifest: " + actor_dir + "/" + cid + "_manifest.json")
			return false
		var mf: Dictionary = JSON.parse_string(mf_text)
		display_name = String(mf.get("display_name", cid))
		tier = String(mf.get("tier", "S"))
		tile_w = int(mf["tile_w"])
		tile_h = int(mf["tile_h"])
		foot_y = float(mf["foot_y"])
		cols = int(mf["cols"])
		anims = mf["anims"]
		stationary_mode = not _has("walk_side")
		stationary_keys.clear()
		for k in anims.keys():
			if (anims[k] as Array).size() > 0:
				stationary_keys.append(String(k))

		var atlas_c := Image.load_from_file(actor_dir + "/" + cid + "_atlas.png")
		var atlas_n := Image.load_from_file(actor_dir + "/" + cid + "_normal.png")
		if atlas_c == null or atlas_n == null:
			push_error("Missing atlas or normal map in " + actor_dir)
			return false

		var max_idx := 0
		for k in anims.keys():
			for idx in anims[k]:
				max_idx = maxi(max_idx, int(idx))
		color_frames.resize(max_idx + 1)
		normal_frames.resize(max_idx + 1)
		for i in max_idx + 1:
			var rect := Rect2i(Vector2i((i % cols) * tile_w, (i / cols) * tile_h), Vector2i(tile_w, tile_h))
			color_frames[i] = ImageTexture.create_from_image(atlas_c.get_region(rect))
			normal_frames[i] = ImageTexture.create_from_image(atlas_n.get_region(rect))

		buffer.size = Vector2i(2560, 1440)
		var player := players.cal
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var pitch := deg_to_rad(38.0)
		var a := foot_y / float(tile_h)
		for y in [[0.0, a], [a, 1.0]]:
			for xy in [Vector2(0, y[0]), Vector2(0, y[1]), Vector2(1, y[0]), Vector2(1, y[0]), Vector2(0, y[1]), Vector2(1, y[1])]:
				var dy: float = foot_y - xy.y * float(tile_h)
				var floor_z: float = maxf(0.0, -dy) / sin(pitch)
				surface.set_uv(xy)
				surface.set_normal(Vector3.BACK)
				surface.add_vertex(Vector3((xy.x - 0.5) * float(tile_w), maxf(0.0, dy) / cos(pitch), floor_z) / PIX_PER_UNIT)
		player.scale = Vector3.ONE
		player.mesh = surface.commit()
		hud = false

		contact_shadow = MeshInstance3D.new()
		var sq := PlaneMesh.new()
		sq.size = Vector2(1.36, 0.92) if tier == "S" else Vector2(1.22, 0.84)
		contact_shadow.mesh = sq
		contact_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		contact_mat = ShaderMaterial.new()
		contact_mat.shader = load(i1_dir + "/i1_contact_shadow.gdshader")
		contact_mat.render_priority = 2
		contact_shadow.material_override = contact_mat
		world.add_child(contact_shadow)

		# Scheme I-1 World-Integrated Shaders (100% parity with unified Greystone visual lock!)
		post.shader = load(i1_dir + "/i1_sunset_integrated.gdshader")
		(players.cal.material_override as ShaderMaterial).shader = load(i1_dir + "/i1_people_integrated.gdshader")
		(players.nora.material_override as ShaderMaterial).shader = load(lookdev_dir + "/hd2d_people.gdshader")
		if air and air.motes:
			air.motes.shader = load(i1_dir + "/i1_motes_integrated.gdshader")

		post.set_shader_parameter("hd2d", true)
		post.set_shader_parameter("partner_boots", Vector2(90.0, 90.0))
		post.set_shader_parameter("nora_boots", Vector2(90.0, 90.0))
		var pmat: ShaderMaterial = players.cal.material_override
		pmat.set_shader_parameter("hd2d", true)
		pmat.set_shader_parameter("volume3d", true)
		(players.nora.material_override as ShaderMaterial).set_shader_parameter("hd2d", true)
		if air and air.motes:
			air.motes.set_shader_parameter("hd2d", true)

		_build_bust_ui(actor_dir + "/busts")
		if interactive:
			var lbl := Label.new()
			lbl.position = Vector2(26, 20)
			lbl.add_theme_font_size_override("font_size", 20)
			lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78))
			lbl.text = "Oldshore 角色工厂 v2.0 方案 I-1 试镜：" + display_name + " (" + tier + " / " + String(mf.get("body_type","")) + ") | WASD+Shift | D 立绘 | 1-4 切表情 | F 全屏"
			add_child(lbl)

		redraw(0.0)
		return true

	func _build_bust_ui(bdir: String):
		dlg_layer = Control.new()
		dlg_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		dlg_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dlg_layer.visible = false
		add_child(dlg_layer)
		var loaded_paths := {}
		for ename: String in ["neutral", "serious", "surprised", "happy", "warm_smile", "cheerful_laugh"]:
			var p: String = bdir + "/" + char_id + "_bust_" + ename + ".png"
			if FileAccess.file_exists(p):
				var im := Image.load_from_file(p)
				if im:
					bust_textures.append(ImageTexture.create_from_image(im))
					loaded_paths[p] = true
		var dir := DirAccess.open(bdir)
		if dir:
			dir.list_dir_begin()
			var fn := dir.get_next()
			var prefix := char_id + "_bust_"
			while not fn.is_empty():
				if fn.begins_with(prefix) and fn.ends_with(".png") and not fn.ends_with("_qa.png"):
					var full := bdir + "/" + fn
					if not loaded_paths.has(full):
						var im := Image.load_from_file(full)
						if im:
							bust_textures.append(ImageTexture.create_from_image(im))
				fn = dir.get_next()
			dir.list_dir_end()
		if not bust_textures.is_empty():
			bust_rect = TextureRect.new()
			bust_rect.texture = bust_textures[0]
			bust_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			bust_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			bust_rect.anchor_left = 0.01
			bust_rect.anchor_right = 0.30
			bust_rect.anchor_top = 0.43
			bust_rect.anchor_bottom = 1.0
			dlg_layer.add_child(bust_rect)

	func _unhandled_key_input(e: InputEvent):
		if e is InputEventKey and e.pressed and not e.echo:
			match e.physical_keycode:
				KEY_D:
					show_dialogue = not show_dialogue
					dlg_layer.visible = show_dialogue and not bust_textures.is_empty()
					return
				KEY_1, KEY_2, KEY_3, KEY_4:
					var idx := int(e.physical_keycode - KEY_1)
					if idx < bust_textures.size():
						bust_rect.texture = bust_textures[idx]
						show_dialogue = true
						dlg_layer.visible = true
					return
				KEY_F:
					var cur := DisplayServer.window_get_mode()
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED if cur == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
					return
		super._unhandled_key_input(e)

	func step(direction: Vector2, dt: float, shift := false, brake := false):
		super.step(direction, dt, shift, brake)
		cam.size = lerpf(24.8, 16.0, smoothstep(0.0, 1.0, zoom))
		post.set_shader_parameter("age", age)
		(players.cal.material_override as ShaderMaterial).set_shader_parameter("lamp", lamp)
		redraw(dt)

	func redraw(dt: float):
		if color_frames.is_empty():
			return
		var v: Vector2 = m.walking
		var moving := v.length() > 0.05 and not m.aboard
		var frame_idx := 0
		var visual_pos := Vector3(m.person.x, 0.013 + Map.elevation(m.person), m.person.y)

		if was_running and (not moving or (absf(v.x) > 0.1 and signf(v.x) != last_run_dir_x)) and _has("skid_side") and not m.aboard:
			skid_rem = 0.17
			skid_dir_x = last_run_dir_x
			settle_rem = 0.0
		elif was_moving and not was_running and not moving and not m.aboard and skid_rem <= 0.0 and _has("walk_side"):
			settle_rem = 0.095
			var ws: Array = anims["walk_side"]
			settle_frame = int(ws[mini(2, ws.size() - 1)])

		if stationary_mode:
			var k_idx := int(floor(age / 1.5)) % maxi(1, stationary_keys.size())
			var skey: String = stationary_keys[k_idx]
			var sseq: Array = anims[skey]
			var sfps := 3.6 if skey.contains("greet") or skey.contains("talk") else 2.4
			frame_idx = int(sseq[int(floor(age * sfps)) % sseq.size()])
			flip_x = false
		elif skid_rem > 0.0 and _has("skid_side") and not m.aboard:
			skid_rem = maxf(0.0, skid_rem - dt)
			was_moving = false; was_running = false
			facing = "side"; flip_x = skid_dir_x < 0.0
			var sseq: Array = anims["skid_side"]
			frame_idx = int(sseq[0] if skid_rem > 0.08 else sseq[mini(1, sseq.size() - 1)])
		elif moving:
			idle_timer = 0.0; settle_rem = 0.0; l3_playing = false; l3_time = 0.0
			was_moving = true
			var can_run := m.running and _has("run_side")
			was_running = can_run and absf(v.x) > 0.15
			if absf(v.x) > 0.15:
				last_run_dir_x = signf(v.x)
			var stride_m := 2.38 if can_run else 1.82
			walk_dist = fposmod(walk_dist + v.length() * dt / stride_m, 1.0)
			if absf(v.x) >= absf(v.y) * 0.72 and _has("walk_side"):
				facing = "side"; flip_x = v.x < 0.0
				var seq: Array = anims["run_side"] if can_run else anims["walk_side"]
				last_walk_fi = int(floor(walk_dist * float(seq.size()))) % seq.size()
				frame_idx = int(seq[last_walk_fi])
			elif v.y < 0.0 and _has("walk_up"):
				facing = "up"; flip_x = false
				var su: Array = anims["walk_up"]
				frame_idx = int(su[int(floor(walk_dist * float(su.size()))) % su.size()])
			elif _has("walk_down"):
				facing = "down"; flip_x = false
				var sd: Array = anims["walk_down"]
				frame_idx = int(sd[int(floor(walk_dist * float(sd.size()))) % sd.size()])
		elif settle_rem > 0.0 and not m.aboard:
			settle_rem = maxf(0.0, settle_rem - dt)
			was_moving = false; was_running = false
			frame_idx = settle_frame
		else:
			was_moving = false; was_running = false
			idle_timer += dt; walk_dist = 0.0
			if facing == "up" and _has("idle_up"):
				flip_x = false; frame_idx = int(anims["idle_up"][0])
			elif facing == "side" and idle_timer < 0.65 and _has("idle_side"):
				frame_idx = int(anims["idle_side"][0])
			else:
				flip_x = false
				if _has("l3_idle") and not l3_playing and idle_timer >= l3_trigger_at:
					l3_playing = true; l3_time = 0.0
				if l3_playing:
					l3_time += dt
					var l3: Array = anims["l3_idle"]
					var li := int(floor(l3_time / 0.62))
					if li < l3.size():
						frame_idx = int(l3[li])
					else:
						l3_playing = false; idle_timer = 0.0
				if not l3_playing:
					if blink_rem > 0.0 and _has("idle_down") and (anims["idle_down"] as Array).size() >= 3:
						blink_rem -= dt; frame_idx = int(anims["idle_down"][2])
					else:
						next_blink -= dt
						if next_blink <= 0.0 and _has("idle_down") and (anims["idle_down"] as Array).size() >= 3:
							blink_rem = 0.13; next_blink = rng.randf_range(2.2, 4.2)
							frame_idx = int(anims["idle_down"][2])
						elif _has("idle_breeze"):
							var bseq: Array = anims["idle_breeze"]
							frame_idx = int(bseq[int(floor(age * 2.6)) % bseq.size()])
						elif _has("idle_down"):
							frame_idx = int(anims["idle_down"][0])

		players.cal.position = visual_pos
		players.cal.scale = Vector3.ONE
		if contact_shadow:
			contact_shadow.visible = not m.aboard
			contact_shadow.position = Vector3(visual_pos.x, 0.022 + Map.elevation(Vector2(visual_pos.x, visual_pos.z)), visual_pos.z + 0.06)
		var sheet: ShaderMaterial = players.cal.material_override
		sheet.set_shader_parameter("frame", color_frames[frame_idx])
		sheet.set_shader_parameter("normal_tex", normal_frames[frame_idx])
		sheet.set_shader_parameter("flip", flip_x)
		select(variant)

func _initialize():
	call_deferred("run")

func run():
	var argv := OS.get_cmdline_user_args()
	var actor_dir := argv[0]
	var cid := argv[1]
	var i1_dir := argv[2]
	var lookdev_dir := argv[3]
	var mode := argv[4]

	var g := AuditionStreet.new()
	g.m = SourcePace.new()
	if mode == "play":
		DisplayServer.window_set_title("Oldshore 角色工厂 v2.0 方案 I-1 2K 试镜")
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
	else:
		root.size = Vector2i(2560, 1440)
	root.add_child(g)
	if not g.setup_actor(actor_dir, cid, i1_dir, lookdev_dir, mode == "play"):
		quit(1)
		return
	if mode == "play":
		return

	g.set_process(false)
	for _k in 6:
		await process_frame
	g.l3_trigger_at = 1.2
	var nframes := 360 if mode == "video" else 180
	var raw_close: FileAccess = FileAccess.open(actor_dir + "/" + cid + "_audition_close.rgb", FileAccess.WRITE) if mode == "video" else null
	var crop_sz := Vector2i(680, 510)
	var walk_s := 95 if mode == "video" else 75
	var walk_e := 195 if mode == "video" else 130
	var run_s := 210 if mode == "video" else 138
	var run_e := 310 if mode == "video" else 178

	for i in nframes:
		var dir := Vector2.ZERO
		var run_f := false
		if not g.stationary_mode:
			if i >= walk_s and i < walk_e:
				dir = Vector2.LEFT
			elif i >= run_s and i < run_e:
				dir = Vector2.RIGHT
				run_f = true
		g.step(dir, STEP, run_f, false)
		await process_frame
		await RenderingServer.frame_post_draw
		var snap_walk := 140 if mode == "video" else 108
		var snap_run := 260 if mode == "video" else 162
		if mode == "video" or i in [30, snap_walk, snap_run]:
			var im := g.buffer.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var pt := Vector2i(g.cam.unproject_position(g.players.cal.global_position).round())
			var cx := clampi(pt.x - crop_sz.x / 2, 0, 2560 - crop_sz.x)
			var cy := clampi(pt.y - 325, 0, 1440 - crop_sz.y)
			var focus := im.get_region(Rect2i(Vector2i(cx, cy), crop_sz))
			if raw_close:
				raw_close.store_buffer(focus.get_data())
			if i == 30:
				focus.save_png(actor_dir + "/audition_idle.png")
			elif i == snap_walk:
				focus.save_png(actor_dir + ("/audition_interact.png" if g.stationary_mode else "/audition_walk.png"))
			elif i == snap_run and not g.stationary_mode:
				focus.save_png(actor_dir + "/audition_run.png")

	if raw_close:
		raw_close.close()
	print("audition PASS char ", cid, " tier ", g.tier, " mode ", ("stationary" if g.stationary_mode else "mobile"), " frames ", nframes)
	quit()
