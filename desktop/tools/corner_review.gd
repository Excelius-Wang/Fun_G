extends SceneTree
## Inject keyboard events through Godot's input queue. The live Yard scene
## owns steering, collisions, the camera and every physics update.
const Yard = preload("res://yard.gd")
var yard
var title = Label.new()
var version: String
var frame := 0
var keys := []
var stalls := 0
var safe := true
var reached := 0
var out: String
var last := Vector2.ZERO


func _initialize():
	var args := OS.get_cmdline_user_args()
	version = args[0]
	out = args[1] if args.size() > 1 else ""
	if not out.is_empty():
		DirAccess.make_dir_recursive_absolute(out)
	call_deferred("start")


func start():
	yard = Yard.new()
	yard.start_map = "greystone"
	root.add_child(yard)
	yard.show_hud = false
	root.add_child(title)
	title.position = Vector2(28, 28)
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color("ffeba9"))
	var pad := StyleBoxFlat.new()
	pad.bg_color = Color("1f1c2bee")
	pad.border_color = Color("eb9054")
	pad.border_width_left = 6
	pad.content_margin_left = 18
	pad.content_margin_right = 18
	pad.content_margin_top = 9
	pad.content_margin_bottom = 9
	title.add_theme_stylebox_override("normal", pad)
	title.add_theme_font_override("font", yard.help.get_theme_font("font"))


func send(code: int, on: bool):
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = on
	Input.parse_input_event(event)


func hold(next: Array):
	for k in keys:
		if not k in next:
			send(k, false)
	for k in next:
		if not k in keys or not Input.is_physical_key_pressed(k):
			send(k, true)
	keys = next
	Input.flush_buffered_events()


func park(p: Vector2, yaw: float):
	hold([])
	yard.sim = Yard.Travel.new()
	var m = yard.sim
	m.aboard = true
	m.car = p
	m.angle = yaw
	yard.stage.reset(m)
	yard.stage.view = Vector2(signf(p.x) * maxf(0., absf(p.x) - 3.3), p.y - 3.55)


func _process(_dt: float) -> bool:
	if not yard:
		return false
	var i := frame / 190
	var n := frame % 190
	if i >= 4:
		hold([])
		print("Corner reel reached=", reached, "/4 safe=", safe)
		quit(0 if safe and (version == "v0.3" or reached == 4) else 1)
		return false
	if n == 0:
		stalls = 0
		match i:
			1:
				park(Vector2(10.5, 11.), -PI * .5)
			2:
				park(Vector2(-3, 23.95), 0.)
			3:
				park(Vector2(18., 3.1), 0.)
	var next: Array = []
	var m = yard.sim
	var change: int = [88, 70, 34, 61][i]
	if i == 0 and n == 6:
		next = [KEY_E]
	if n >= 20 and n < change:
		next = [KEY_S] if i == 1 else [KEY_D]
	if n >= change and n < 169:
		match i:
			0:
				next = [KEY_S]
			1:
				next = [KEY_D]
			2:
				next = [KEY_D, KEY_S]
			3:
				next = [KEY_D, KEY_S] if n < change + 7 else [KEY_S]
	if n == change:
		print("case ", i + 1, " key at ", m.car, " facing ", m.forward())
	if n > change and n <= 169 and last.distance_to(m.car) < .0001:
		stalls += 1
	if n == 169:
		var done: bool = [m.car.y > 10., m.car.x > 14., m.car.x > 3., m.car.y > 10.][i]
		if done:
			reached += 1
		print("case ", i + 1, " end ", m.car, " still=", stalls, " reached=", done)
	if not out.is_empty() and n == 170:
		shot(i)
	safe = safe and m.fits(m.car, m.angle)
	last = m.car
	hold(next)
	var names: PackedStringArray = []
	for k in next:
		names.append(OS.get_keycode_string(k))
	title.text = (
		version
		+ "    "
		+ ["提前拐进盐工巷", "出巷右转", "沿南墙斜按", "东街口换键"][i]
		+ "     "
		+ (" + ".join(names) if names.size() else "松开")
	)
	frame += 1
	return false


func shot(i: int):
	await RenderingServer.frame_post_draw
	yard.buffer.get_texture().get_image().save_png(out + "/case%d.png" % (i + 1))
