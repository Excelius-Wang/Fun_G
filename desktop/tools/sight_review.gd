extends SceneTree
## Manual visual checks for the near roof. Start both subjects behind the
## same building, then exercise the actual keyboard shortcut and reset.
const Yard = preload("res://yard.gd")
var yard
var output: String


func _initialize():
	output = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(output)
	call_deferred("review")


func snap(mark: String):
	for f in 48:
		await process_frame
	await RenderingServer.frame_post_draw
	var m = yard.sim
	if not m.fits(m.car, m.angle) or (not m.aboard and not m.safe_on_foot(m.person)):
		quit(2)
		return
	if yard.buffer.get_texture().get_image().save_png(output + "/" + mark + ".png") != OK:
		quit(3)


func review():
	yard = Yard.new()
	yard.start_map = "greystone"
	root.add_child(yard)
	yard.show_hud = false
	yard.sim.aboard = true
	yard.sim.car = Vector2(3., 7.32)
	await snap("under")
	yard.sim.aboard = false
	yard.sim.person = Vector2(-.93, 8.15)
	await snap("walkunder")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_2
	key.pressed = true
	yard._unhandled_key_input(key)
	await snap("parallel")
	if not yard.sim.aboard or yard.sim.car.y < 24.:
		quit(4)
		return
	key.physical_keycode = KEY_W
	Input.parse_input_event(key)
	await snap("away")
	var escaped: bool = yard.sim.car.y < 22.8 and yard.sim.forward().y < -.99
	var stop := key.duplicate()
	stop.pressed = false
	Input.parse_input_event(stop)
	await process_frame
	key.physical_keycode = KEY_R
	yard._unhandled_key_input(key)
	var ok: bool = escaped and not yard.sim.aboard and yard.sim.near()
	print("Roof and wall checks ok=", ok)
	quit(0 if ok else 5)
