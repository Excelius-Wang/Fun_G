extends SceneTree
## Headless Offscreen Metal 60fps Real-Time Gameplay Video Recorder for Oldshore (desktop/godot/).
## Captures BOTH:
##   1) 1920x1080 @ 60fps full production viewport (world + HUD + driving + all 3 dual-bust dialogues)
##   2) 800x450 native-2K close-up tracking crop around Cal/party (for integer 2x 1600x900 @ 60fps close-up MP4)
## Usage:
##   <offscreen-godot> --headless --rendering-driver metal --rendering-method mobile --fixed-fps 60 \
##     --path desktop/godot --script ../tools/record_greystone_v2.gd -- <out_dir>

const FULL_SIZE := Vector2i(1920, 1080)
const CLOSE_SIZE := Vector2i(800, 450)

var yard
var raw_full: FileAccess
var raw_close: FileAccess
var close_center := Vector2(1280.0, 720.0)
var close_initialized := false
var total_frames := 0
var out_dir := ""


func _initialize():
	call_deferred("_run")


func _send(key: Key, pressed: bool):
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	ev.keycode = key
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _tap(key: Key):
	_send(key, true)
	await _record_frames(2)
	_send(key, false)
	await _record_frames(2)


func _release_all():
	for k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SHIFT, KEY_SPACE, KEY_E]:
		if Input.is_physical_key_pressed(k):
			_send(k, false)


func _record_one():
	await process_frame
	await RenderingServer.frame_post_draw
	var full_im := root.get_texture().get_image()
	if full_im.get_size() != FULL_SIZE:
		full_im.resize(FULL_SIZE.x, FULL_SIZE.y, Image.INTERPOLATE_BILINEAR)
	full_im.convert(Image.FORMAT_RGB8)
	raw_full.store_buffer(full_im.get_data())

	var buf_im: Image = yard.buffer.get_texture().get_image()
	buf_im.convert(Image.FORMAT_RGB8)
	var focus_node: Node3D = yard.stage.truck if yard.sim.aboard else yard.stage.walker
	var world_p: Vector3 = focus_node.global_position + Vector3(0.0, 1.05, 0.0)
	var target_pt: Vector2 = yard.stage.cam.unproject_position(world_p)
	if not close_initialized:
		close_center = target_pt
		close_initialized = true
	else:
		close_center = close_center.lerp(target_pt, 0.14)
	var cx := clampi(int(round(close_center.x)) - CLOSE_SIZE.x / 2, 0, buf_im.get_width() - CLOSE_SIZE.x)
	var cy := clampi(int(round(close_center.y)) - CLOSE_SIZE.y / 2, 0, buf_im.get_height() - CLOSE_SIZE.y)
	var crop: Image = buf_im.get_region(Rect2i(Vector2i(cx, cy), CLOSE_SIZE))
	raw_close.store_buffer(crop.get_data())
	total_frames += 1


func _record_frames(n: int):
	for _i in n:
		await _record_one()


func _walk_to_y(target_y: float, run: bool, max_f := 180):
	var south: bool = target_y > yard.sim.person.y
	var k := KEY_S if south else KEY_W
	if run:
		_send(KEY_SHIFT, true)
	_send(k, true)
	for _i in max_f:
		if (south and yard.sim.person.y >= target_y) or (not south and yard.sim.person.y <= target_y):
			break
		await _record_one()
	_send(k, false)
	if run:
		_send(KEY_SHIFT, false)


func _walk_to_x(target_x: float, run: bool, max_f := 420):
	var east: bool = target_x > yard.sim.person.x
	var k := KEY_D if east else KEY_A
	if run:
		_send(KEY_SHIFT, true)
	_send(k, true)
	for _i in max_f:
		if (east and yard.sim.person.x >= target_x) or (not east and yard.sim.person.x <= target_x):
			break
		await _record_one()
	_send(k, false)
	if run:
		_send(KEY_SHIFT, false)


func _run():
	var argv := OS.get_cmdline_user_args()
	out_dir = argv[0] if argv.size() > 0 else "/tmp/oldshore_v2_video"
	DirAccess.make_dir_recursive_absolute(out_dir)

	root.size = FULL_SIZE
	root.content_scale_size = Vector2i(1280, 720)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP

	var packed: PackedScene = load("res://yard.tscn")
	yard = packed.instantiate()
	yard.start_map = "greystone"
	root.add_child(yard)

	# Warm up Metal pipelines and settle camera before Frame 0
	for _i in 20:
		await process_frame
		await RenderingServer.frame_post_draw

	raw_full = FileAccess.open(out_dir.path_join("gameplay_1080p.rgb"), FileAccess.WRITE)
	raw_close = FileAccess.open(out_dir.path_join("closeup_800x450.rgb"), FileAccess.WRITE)
	if raw_full == null or raw_close == null:
		push_error("Failed to open raw video outputs in " + out_dir)
		quit(1)
		return

	# 1. Opening scenic hold (2.0s): Cal + Mina + Mack + Nora all live in 2K Greystone
	await _record_frames(120)

	# 2. Walk north onto sidewalk, sprint west to Mack (skid + Mina follow-queue + Mack greeting)
	await _walk_to_y(1.32, false, 100)
	await _record_frames(8)
	await _walk_to_x(-5.65, true, 160)
	await _record_frames(46)

	# 3. Talk to Mack (focused_nod -> accept -> hearty_laugh + Cal happy)
	await _tap(KEY_SPACE)
	print("STEP Mack talk who=", yard.book.who, " at ", yard.sim.person)
	if yard.book.who != "garage":
		push_error("Expected Mack talk at garage, got " + yard.book.who)
		quit(1)
		return
	await _record_frames(145)
	await _tap(KEY_1)
	await _record_frames(105)
	await _tap(KEY_SPACE)
	await _record_frames(16)

	# 4. Sprint east back to the truck, board with E, drive east past Last Bus Noodles to Water Station
	await _walk_to_x(-0.7, true, 180)
	await _record_frames(8)
	await _walk_to_y(2.65, false, 100)
	await _record_frames(10)
	if not yard.sim.near():
		await _walk_to_x(0.2, false, 80)
	await _tap(KEY_E)
	print("STEP Boarded aboard=", yard.sim.aboard, " car=", yard.sim.car)
	await _record_frames(24)

	if yard.sim.aboard:
		_send(KEY_D, true)
		for _i in 240:
			if yard.sim.car.x >= 13.6:
				break
			await _record_one()
		_send(KEY_D, false)
		_send(KEY_SPACE, true)
		for _i in 80:
			if absf(yard.sim.speed) < 0.08:
				break
			await _record_one()
		_send(KEY_SPACE, false)
		await _record_frames(18)
		await _tap(KEY_E)
		print("STEP Disembarked aboard=", yard.sim.aboard, " person=", yard.sim.person)
		await _record_frames(22)

	# 5. Walk cleanly around the front bumper of the parked truck, then north to Finn!
	await _walk_to_x(17.55, true, 180)
	await _record_frames(6)
	await _walk_to_y(1.32, false, 160)
	await _record_frames(40)
	await _tap(KEY_SPACE)
	print("STEP Finn talk who=", yard.book.who, " at ", yard.sim.person)
	if yard.book.who != "station":
		push_error("Expected Finn talk at station, got " + yard.book.who)
		quit(1)
		return
	await _record_frames(145)
	await _tap(KEY_1)
	await _record_frames(105)
	await _tap(KEY_SPACE)
	await _record_frames(16)

	# 6. Glorious sprint west to Last Bus Noodles (shows long sprint + Mina follow + shadow transitions!)
	await _walk_to_x(4.65, true, 260)
	await _record_frames(48)

	# 7. Talk to Nora (warm_smile -> leave late-shift lamp -> cheerful_laugh + lantern turns ON live!)
	await _tap(KEY_SPACE)
	print("STEP Nora talk who=", yard.book.who, " at ", yard.sim.person)
	if yard.book.who != "stall":
		push_error("Expected Nora talk at stall, got " + yard.book.who)
		quit(1)
		return
	await _record_frames(145)
	await _tap(KEY_1)
	await _record_frames(105)
	await _tap(KEY_SPACE)

	# 8. Closing golden lantern hold (2.5s)
	await _record_frames(150)

	_release_all()
	raw_full.close()
	raw_close.close()
	if not yard.locals.lamp.visible:
		push_error("Expected late-shift lamp visible at end of tour")
		quit(1)
		return
	print("RECORD PASS frames=", total_frames, " duration_s=", snappedf(total_frames / 60.0, 0.01), " lamp=", yard.locals.lamp.visible)
	quit(0)
