extends SceneTree
## Same keyboard route as test_street_pace. Record with --fixed-fps 60.
const Yard = preload("res://yard.gd")
const START := Vector2(-6., 3.12)
const FINISH := 17.45
const HZ := 60
const TITLES := ["步行", "奔跑", "汽车起步"]
var yard
var time_label := Label.new()
var mode := -1
var steps := 0
var lead := 0
var tail := 0


func _initialize():
	call_deferred("start")


func start():
	yard = Yard.new()
	yard.start_map = "greystone"
	yard.save_folder = ""
	root.add_child(yard)
	yard.show_hud = false
	time_label.position = Vector2(26, 26)
	time_label.add_theme_font_override("font", yard.book.font)
	time_label.add_theme_font_size_override("font_size", 22)
	time_label.add_theme_color_override("font_color", Color("ffdf9e"))
	time_label.add_theme_stylebox_override("normal", yard.help.get_theme_stylebox("normal"))
	root.add_child(time_label)
	next_trial()


func press(key: Key, down: bool):
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func next_trial():
	mode += 1
	if mode == TITLES.size():
		quit()
		return
	yard.sim = Yard.Travel.new()
	var m = yard.sim
	m.aboard = mode == 2
	m.person = START
	m.car = START if m.aboard else Vector2(-13., START.y)
	yard.stage.reset(m)
	yard.stage.view = Vector2(-2.7, START.y - 3.55)
	steps = 0
	lead = 24


func _process(_dt: float) -> bool:
	if not yard:
		return false
	if tail > 0:
		tail -= 1
		if tail == 0:
			next_trial()
		return false
	var sim = yard.sim
	var x: float = sim.car.x if sim.aboard else sim.person.x
	time_label.text = "%s     /     23.45 米      %5.2f 秒" % [TITLES[mode], float(steps) / HZ]
	if lead > 0:
		lead -= 1
	elif x >= FINISH:
		press(KEY_D, false)
		press(KEY_SHIFT, false)
		print("Pace ", time_label.text, "  frames=", steps)
		tail = 42
	elif steps > HZ * 10:
		quit(1)
	else:
		if mode == 1 and not Input.is_physical_key_pressed(KEY_SHIFT):
			press(KEY_SHIFT, true)
		if not Input.is_physical_key_pressed(KEY_D):
			press(KEY_D, true)
		steps += 1
	return false
