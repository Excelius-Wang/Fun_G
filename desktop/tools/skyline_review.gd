extends SceneTree
## Leave the camera alone for six seconds, then visit both ends of
## the north road through the same key input as a player.
const Yard = preload("res://yard.gd")
const SHOTS = {24: "clock", 100: "wind", 204: "dry", 348: "dusk", 658: "west", 1188: "east"}
var yard
var frame := 0
var held := 0
var out := ""
var first := PackedByteArray()
var changed := false
var fixed := true
var safe := true
var dried := false
var restored := false
var first_pool := PackedByteArray()
var altered := false
var mirrored := false
var first_walls := PackedByteArray()
var stable := false
var saw_west := false
var start: Vector3


func _initialize():
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out = args[0]
		DirAccess.make_dir_recursive_absolute(out)
	call_deferred("begin")


func begin():
	yard = Yard.new()
	yard.start_map = "greystone"
	root.add_child(yard)
	yard.show_hud = false


func hold(next: int):
	if held == next and (next == 0 or Input.is_physical_key_pressed(next)):
		return
	for code in [held, next]:
		if code == 0:
			continue
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = code == next
		Input.parse_input_event(event)
	Input.flush_buffered_events()
	held = next


func _process(_dt: float) -> bool:
	if not yard:
		return false
	frame += 1
	var m = yard.sim
	if frame == 24:
		start = yard.stage.cam.position
	if frame > 24 and frame < 360:
		fixed = fixed and start.is_equal_approx(yard.stage.cam.position)
	if frame in SHOTS:
		shot(SHOTS[frame])
	if frame == 658:
		saw_west = m.car.x < -20.
	safe = safe and m.fits(m.car, m.angle)
	if frame in [137, 260]:
		hold(KEY_T)
	elif frame == 365:
		hold(KEY_E)
	elif frame == 368:
		hold(0)
	elif frame > 380 and frame < 640:
		hold(KEY_A if m.car.x > -21. else 0)
	elif frame > 690 and frame < 1150:
		hold(KEY_D if m.car.x < 23. else 0)
	else:
		hold(0)
	if frame >= 1200:
		var ok: bool = (
			fixed
			and changed
			and safe
			and saw_west
			and m.car.x > 22.
			and dried
			and restored
			and altered
			and stable
			and mirrored
		)
		print(
			"Skyline check ok=",
			ok,
			" fixed=",
			fixed,
			" animated=",
			changed,
			" water=",
			dried and restored and altered,
			" facade=",
			stable,
			" reflections=",
			mirrored,
			" west=",
			saw_west,
			" end=",
			m.car
		)
		quit(0 if ok else 2)
	return false


func shot(id: String):
	await RenderingServer.frame_post_draw
	var img: Image = yard.buffer.get_texture().get_image()
	# Check the birds crossing the open sky above the two beacons.
	var sky := img.get_region(Rect2i(383, 0, 137, 43)).get_data()
	var pool := img.get_region(Rect2i(694, 103, 165, 25)).get_data()
	var walls := img.get_region(Rect2i(840, 54, 40, 41)).get_data()
	if id == "dry":
		stable = first_walls == walls
		dried = not yard.stage.horizon.flooded
		altered = first_pool != pool
	if id == "dusk":
		restored = yard.stage.horizon.flooded
	if id == "clock":
		first_walls = walls
		first_pool = pool
		first = sky
	if id == "wind":
		changed = first != sky
		mirrored = first_pool != pool
	if not out.is_empty() and img.save_png(out + "/" + id + ".png") != OK:
		quit(3)
