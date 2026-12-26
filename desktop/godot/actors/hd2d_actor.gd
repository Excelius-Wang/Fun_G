extends Node3D
## Oldshore Production HD-2D Actor Rig (Character Factory v2.2 Engine Contract).
## Loads res://assets/actors/<cid>/{<cid>_manifest.json, <cid>_atlas.png, <cid>_normal.png}
## using single-atlas uv_rect sampling (zero VRAM duplication, 100% .pck export safe)
## with Scheme I-1 shadow-gated volumetric lighting + dual-layer twilight contact shadow.
const ACTOR_SHADER := preload("res://shaders/hd2d_actor.gdshader")
const SHADOW_SHADER := preload("res://shaders/hd2d_contact_shadow.gdshader")
const PIX_PER_UNIT := 114.0
const PITCH_DEG := 38.0

var char_id := "cal"
var display_name := "Cal"
var tier := "S"
var can_run := false
var facing := 1
var pose_dir := 1
var idle_clock := 0.0
var greeting := false
var stall_lamp := false
var breeze_phase := 0.0
var l3_trigger_at := 4.8

# Backwards-compatible properties checked by town_walk.gd & yard.gd
var texture: Texture2D
var frames: Array[Texture2D] = []
var run_frames: Array[Texture2D] = []

var mesh_node: MeshInstance3D
var shadow_node: MeshInstance3D
var actor_mat: ShaderMaterial
var shadow_mat: ShaderMaterial

var tile_w := 384
var tile_h := 320
var foot_y := 268.0
var cols := 8
var rows := 6
var anims: Dictionary = {}

var age := 0.0
var walk_dist := 0.0
var last_walk_fi := 2
var last_step_fi := -1
var idle_timer := 0.0
var next_blink := 2.4
var blink_rem := 0.0
var l3_playing := false
var l3_time := 0.0
var was_moving := false
var was_running := false
var run_duration := 0.0
var last_run_dir_x := 1.0
var settle_rem := 0.0
var settle_frame := 0
var shown := 0                          # which picture is up, and whether it is turned round
var mirrored := false
var nudge: Dictionary = {}             # pixels some pictures were cut off by, to the side and up: without this he jumps aside when he blinks and runs above the ground
var skid_rem := 0.0
var skid_dir_x := 1.0
var just_skidded := false
var just_skid_dir := 1.0
var just_stepped := false
var rng := RandomNumberGenerator.new()


func _init(cid := "cal"):
	char_id = cid


func _ready():
	rng.seed = hash(char_id) ^ 20261220
	_load_character(char_id)
	tick(Vector2.ZERO, 0.0, false)


func has_anim(k: String) -> bool:
	return anims.has(k) and (anims[k] as Array).size() > 0


func _load_character(cid: String) -> void:
	var base := "res://assets/actors/" + cid + "/"
	var mf_path := base + cid + "_manifest.json"
	var mf_text := FileAccess.get_file_as_string(mf_path)
	if mf_text.is_empty():
		push_error("Hd2dActor missing manifest: " + mf_path)
		return
	var mf: Dictionary = JSON.parse_string(mf_text)
	display_name = String(mf.get("display_name", cid))
	tier = String(mf.get("tier", "S"))
	tile_w = int(mf.get("tile_w", 384))
	tile_h = int(mf.get("tile_h", 320))
	foot_y = float(mf.get("foot_y", 268.0))
	cols = int(mf.get("cols", 8))
	rows = int(mf.get("rows", 6))
	anims = mf.get("anims", {})
	nudge = mf.get("nudge", {})

	var atlas_c: Texture2D = load(base + cid + "_atlas.png")
	var atlas_n: Texture2D = load(base + cid + "_normal.png")
	if atlas_c == null or atlas_n == null:
		push_error("Hd2dActor missing atlas/normal for " + cid)
		return

	var max_idx := 0
	for k in anims.keys():
		for idx in anims[k]:
			max_idx = maxi(max_idx, int(idx))
	frames.resize(max_idx + 1)
	for i in max_idx + 1:
		var at := AtlasTexture.new()
		at.atlas = atlas_c
		at.region = Rect2(float((i % cols) * tile_w), float((i / cols) * tile_h), float(tile_w), float(tile_h))
		frames[i] = at

	run_frames.clear()
	if has_anim("run_side"):
		for idx in anims["run_side"]:
			run_frames.append(frames[int(idx)])

	# Folded 38-deg billboard mesh (feet pinned exactly to y=0, zero floor-fold clipping)
	mesh_node = MeshInstance3D.new()
	mesh_node.name = "SpriteMesh"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pitch := deg_to_rad(PITCH_DEG)
	var a := foot_y / float(tile_h)
	for y_band in [[0.0, a], [a, 1.0]]:
		for xy in [
			Vector2(0.0, y_band[0]), Vector2(0.0, y_band[1]), Vector2(1.0, y_band[0]),
			Vector2(1.0, y_band[0]), Vector2(0.0, y_band[1]), Vector2(1.0, y_band[1]),
		]:
			var dy: float = foot_y - xy.y * float(tile_h)
			var floor_z: float = maxf(0.0, -dy) / sin(pitch)
			st.set_uv(xy)
			st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3((xy.x - 0.5) * float(tile_w), maxf(0.0, dy) / cos(pitch), floor_z) / PIX_PER_UNIT)
	mesh_node.mesh = st.commit()
	mesh_node.scale = Vector3.ONE
	actor_mat = ShaderMaterial.new()
	actor_mat.shader = ACTOR_SHADER
	actor_mat.set_shader_parameter("atlas_tex", atlas_c)
	actor_mat.set_shader_parameter("normal_tex", atlas_n)
	mesh_node.material_override = actor_mat
	add_child(mesh_node)

	shadow_node = MeshInstance3D.new()
	shadow_node.name = "ContactShadow"
	var sq := PlaneMesh.new()
	match cid:
		"mack":
			sq.size = Vector2(1.26, 0.82)
		"cal":
			sq.size = Vector2(1.18, 0.78)
		"finn":
			sq.size = Vector2(1.12, 0.74)
		_:
			sq.size = Vector2(1.04, 0.70)
	shadow_node.mesh = sq
	shadow_node.position = Vector3(0.0, 0.02, 0.05)
	shadow_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow_mat = ShaderMaterial.new()
	shadow_mat.shader = SHADOW_SHADER
	shadow_mat.render_priority = 2
	shadow_node.material_override = shadow_mat
	add_child(shadow_node)


func reset_state():
	walk_dist = 0.0
	idle_timer = 0.0
	l3_playing = false
	l3_time = 0.0
	was_moving = false
	was_running = false
	run_duration = 0.0
	settle_rem = 0.0
	skid_rem = 0.0
	last_step_fi = -1
	facing = 1
	pose_dir = 1


func trigger_skid(dir_x: float):
	if not has_anim("skid_side"):
		return
	skid_rem = 0.17
	skid_dir_x = 1.0 if dir_x >= 0.0 else -1.0
	settle_rem = 0.0
	was_moving = false
	was_running = false


func _apply_frame(frame_idx: int, flip_h: bool, lift := 0.0):
	if frames.is_empty():
		return
	var fi := clampi(frame_idx, 0, frames.size() - 1)
	texture = frames[fi]
	shown = fi
	mirrored = flip_h
	if mesh_node:
		var n: Array = nudge.get(str(fi), [0, 0])
		mesh_node.position = Vector3(-n[0] if flip_h else n[0], -n[1] / cos(deg_to_rad(PITCH_DEG)), 0) / PIX_PER_UNIT
	if actor_mat:
		var c := fi % cols
		var r := fi / cols
		actor_mat.set_shader_parameter(
			"uv_rect",
			Vector4(float(c) / float(cols), float(r) / float(rows), 1.0 / float(cols), 1.0 / float(rows))
		)
		actor_mat.set_shader_parameter("flip", flip_h)
		actor_mat.set_shader_parameter("stall_lamp", stall_lamp)
	if shadow_mat:
		shadow_mat.set_shader_parameter("lift", lift)


func tick(motion: Vector2, dt: float, running := false):
	if frames.is_empty():
		return
	age += dt
	idle_clock = fmod(idle_clock + dt, 2.0)
	just_skidded = false
	just_stepped = false

	# Stationary Tier A NPC path (Nora, Mack, Finn)
	if not has_anim("walk_side"):
		var seq_key := "greet_talk" if (greeting and has_anim("greet_talk")) else (
			"cook_idle" if has_anim("cook_idle") else (
				"work_idle" if has_anim("work_idle") else String(anims.keys()[0])
			)
		)
		var seq: Array = anims[seq_key]
		var fps := 4.0 if (greeting and seq_key == "greet_talk") else 2.2
		var fidx := int(seq[int(floor(age * fps)) % seq.size()])
		_apply_frame(fidx, greeting and facing < 0, 0.0)
		return

	var moving := motion.length_squared() > 0.0025
	var use_run := can_run and running and moving and has_anim("run_side")
	var frame_idx := 0
	var flip_h := facing < 0
	var lift := 0.0

	if was_running and run_duration >= 0.22 and (not moving or (absf(motion.x) > 0.1 and signf(motion.x) != last_run_dir_x)) and has_anim("skid_side"):
		skid_rem = 0.17
		skid_dir_x = last_run_dir_x
		settle_rem = 0.0
		run_duration = 0.0
		just_skidded = true
		just_skid_dir = skid_dir_x
	elif was_moving and not moving and skid_rem <= 0.0:
		settle_rem = 0.095
		if pose_dir == 2 and has_anim("walk_side"):
			var ws: Array = anims["walk_side"]
			settle_frame = int(ws[2] if last_walk_fi < 4 else ws[mini(6, ws.size() - 1)])
		elif pose_dir >= 3 and has_anim("walk_up"):
			settle_frame = int(anims["walk_up"][1])
		elif has_anim("walk_down"):
			settle_frame = int(anims["walk_down"][1])

	if skid_rem > 0.0 and not moving and has_anim("skid_side"):
		skid_rem = maxf(0.0, skid_rem - dt)
		was_moving = false
		was_running = false
		pose_dir = 2
		facing = -1 if skid_dir_x < 0.0 else 1
		flip_h = facing < 0
		var sseq: Array = anims["skid_side"]
		frame_idx = int(sseq[0] if skid_rem > 0.08 else sseq[mini(1, sseq.size() - 1)])
	elif moving:
		skid_rem = 0.0
		settle_rem = 0.0
		idle_timer = 0.0
		l3_playing = false
		l3_time = 0.0
		was_moving = true
		was_running = use_run and absf(motion.x) > 0.12
		run_duration = (run_duration + dt) if was_running else 0.0
		if absf(motion.x) > 0.05:
			facing = 1 if motion.x > 0.0 else -1
			last_run_dir_x = float(facing)
		var stride_m := 2.38 if use_run else 1.82
		walk_dist = fposmod(walk_dist + motion.length() * dt / stride_m, 1.0)
		if absf(motion.x) >= absf(motion.y) * 0.72:
			pose_dir = 2
			flip_h = facing < 0
			var seq: Array = anims["run_side"] if use_run else anims["walk_side"]
			var fi := int(floor(walk_dist * float(seq.size()))) % seq.size()
			frame_idx = int(seq[fi])
			last_walk_fi = fi
			if use_run:
				if fi == 3 or fi == 7:
					lift = 0.05
				if (fi == 0 or fi == 4) and fi != last_step_fi:
					just_stepped = true
			last_step_fi = fi
		elif motion.y < 0.0 and has_anim("walk_up"):
			pose_dir = 4
			flip_h = false
			var su: Array = anims["walk_up"]
			frame_idx = int(su[int(floor(walk_dist * float(su.size()))) % su.size()])
			last_step_fi = -1
		elif has_anim("walk_down"):
			pose_dir = 0
			flip_h = false
			var sd: Array = anims["walk_down"]
			frame_idx = int(sd[int(floor(walk_dist * float(sd.size()))) % sd.size()])
			last_step_fi = -1
	elif settle_rem > 0.0:
		settle_rem = maxf(0.0, settle_rem - dt)
		was_moving = false
		was_running = false
		frame_idx = settle_frame
		flip_h = (pose_dir == 2) and (facing < 0)
	else:
		was_moving = false
		was_running = false
		run_duration = 0.0
		last_step_fi = -1
		idle_timer += dt
		walk_dist = 0.0
		if pose_dir >= 3 and has_anim("idle_up"):
			flip_h = false
			frame_idx = int(anims["idle_up"][0])
		elif pose_dir == 2 and idle_timer < 0.55 and has_anim("idle_side"):
			flip_h = facing < 0
			frame_idx = int(anims["idle_side"][0])
		else:
			flip_h = false
			if not l3_playing and idle_timer >= l3_trigger_at and has_anim("l3_idle"):
				l3_playing = true
				l3_time = 0.0
			if l3_playing:
				l3_time += dt
				var l3: Array = anims["l3_idle"]
				if l3_time < 0.28:
					frame_idx = int(l3[0])
				elif l3_time < 1.35:
					frame_idx = int(l3[mini(1, l3.size() - 1)])
				elif l3_time < 2.25:
					frame_idx = int(l3[mini(2, l3.size() - 1)])
				elif l3_time < 2.60:
					frame_idx = int(l3[mini(3, l3.size() - 1)])
				else:
					l3_playing = false
					idle_timer = 0.0
					frame_idx = int(anims["idle_breeze"][0]) if has_anim("idle_breeze") else 0
			else:
				if blink_rem > 0.0 and has_anim("idle_down") and (anims["idle_down"] as Array).size() >= 3:
					blink_rem -= dt
					frame_idx = int(anims["idle_down"][2])
				else:
					next_blink -= dt
					if next_blink <= 0.0 and has_anim("idle_down") and (anims["idle_down"] as Array).size() >= 3:
						blink_rem = 0.13
						next_blink = rng.randf_range(2.0, 4.0)
						frame_idx = int(anims["idle_down"][2])
					elif has_anim("idle_breeze"):
						var bseq: Array = anims["idle_breeze"]
						frame_idx = int(bseq[int(floor(age * 2.6 + breeze_phase)) % bseq.size()])
					elif has_anim("idle_down"):
						frame_idx = int(anims["idle_down"][0])

	_apply_frame(frame_idx, flip_h, lift)
