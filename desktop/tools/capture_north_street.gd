extends SceneTree
## Fast 3-shot same-camera Greystone north-street capture for A/B comparison on Linux Lavapipe or Mac Metal.
## Captures:
##   1. west.png  (Garage + Coastal Gap + Last Bus Noodles, same framing as start.png)
##   2. east.png  (Last Bus Noodles + East Gap + Water Station, same framing as tins.png)
##   3. drive.png (Zoomed-out driving pass across puddle showing all 3 north-street shops)
## Usage:
##   godot --path desktop/godot --rendering-driver vulkan --rendering-method mobile --audio-driver Dummy \
##     --resolution 1280x720 --script ../tools/capture_north_street.gd -- <out_dir>

const OUT_SIZE := Vector2i(1280, 720)
var out_dir := ""


func _initialize():
	call_deferred("_run")


func _snap_view(yard, focus: Vector2, cam_size: float):
	var target := focus
	target.x = signf(target.x) * maxf(0.0, absf(target.x) - 3.3)
	target.y = clampf(target.y - 3.55, -2.6, 20.4)
	yard.stage.view = target
	yard.stage.cam.size = cam_size


func _capture_shot(yard, filename: String, wait_n: int = 3):
	for _i in wait_n:
		await process_frame
		await RenderingServer.frame_post_draw
	var im: Image = root.get_texture().get_image()
	if im.get_size() != OUT_SIZE:
		im.resize(OUT_SIZE.x, OUT_SIZE.y, Image.INTERPOLATE_BILINEAR)
	var path := out_dir.path_join(filename)
	var err := im.save_png(path)
	if err != OK:
		push_error("Failed saving " + path)
		quit(1)
		return
	print("CAPTURED ", path, " size=", im.get_size())


func _run():
	var argv := OS.get_cmdline_user_args()
	out_dir = argv[0] if argv.size() > 0 else "/tmp/oldshore_north_shots"
	DirAccess.make_dir_recursive_absolute(out_dir)

	root.size = OUT_SIZE
	root.content_scale_size = OUT_SIZE
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP

	var packed: PackedScene = load("res://yard.tscn")
	var yard = packed.instantiate()
	yard.start_map = "greystone"
	root.add_child(yard)

	# Shot 1: West frontage (Garage + gap + Noodle Stall), exact start.png framing
	yard.sim.aboard = false
	yard.sim.person = Vector2(-2.11, 3.58)
	yard.sim.car = Vector2(1.46, 3.12)
	yard.sim.angle = 0.0
	yard.stage.reset(yard.sim)
	yard.stage.partner_pos = Vector2(-3.45, 3.72)
	_snap_view(yard, yard.sim.person, 24.8)
	await _capture_shot(yard, "west.png", 4)

	# Shot 2: East frontage (Noodle Stall + east gap + Water Station), exact tins.png framing
	yard.order.pump = "rubbing"
	yard.order.supper = "lamp"
	yard.sim.aboard = false
	yard.sim.person = Vector2(17.45, 1.30)
	yard.stage.partner_pos = Vector2(16.10, 1.44)
	yard.stage.walker.facing = -1
	yard.stage.partner.facing = 1
	_snap_view(yard, yard.sim.person, 24.8)
	await _capture_shot(yard, "east.png", 3)

	# Shot 3: Wide driving view across all 3 north-street shops & puddle
	yard.order.supper = "none"
	yard.sim.aboard = true
	yard.sim.car = Vector2(7.6, 3.12)
	yard.sim.angle = 0.0
	yard.stage.wakes[0] = Vector4(7.2, 3.45, 0.35, 0.85)
	yard.stage.wakes[1] = Vector4(6.4, 3.45, 0.55, 0.65)
	_snap_view(yard, yard.sim.car, 30.0)
	await _capture_shot(yard, "drive.png", 3)

	print("NORTH STREET CAPTURE PASS out=", out_dir)
	quit(0)
