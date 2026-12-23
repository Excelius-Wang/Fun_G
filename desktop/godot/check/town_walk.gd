extends Node
## Keyboard-only round trip from the shop through the old street to the depot and back with the motor, for both editor and native release. Always use
## a fresh directory. Reopen it on the second launch with --town-reload.
var output := ""
var yard
var errors := 0
var slow := false


func wait_frames(count: int):
	for i in count:
		await get_tree().process_frame


func send(key: Key, pressed: bool):
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func tap(key: Key):
	send(key, true)
	send(key, false)
	await wait_frames(3)


func check(ok: bool, label: String):
	if not ok:
		errors += 1
		print(
			"FAIL ", label, " at ", yard.sim.person, " ", yard.order.snapshot(), " ", yard.book.mode
		)


func capture(filename: String):
	await wait_frames(4)
	if DisplayServer.get_name() == "headless":   # the same walk without pictures
		check(not yard.book.overflow and not yard.hud.overflow, "layout " + filename)
		return
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	check(image.save_png(output.path_join(filename + ".png")) == OK, filename)
	check(not yard.book.overflow and not yard.hud.overflow, "layout " + filename)
	print("capture ", filename, " ", yard.sim.person, " ", yard.book.who)
	if slow:
		await wait_frames(115)


## Holds a key until the player is past a line: x for A and D, depth for W and S. Aboard it is the car that moves.
func walk(key: Key, line: float):
	var across := key in [KEY_A, KEY_D]
	var onward := key in [KEY_D, KEY_S]
	var ticks := 0
	send(key, true)
	for i in 540:
		var at: Vector2 = yard.sim.car if yard.sim.aboard else yard.sim.person
		var now := at.x if across else at.y
		if now >= line if onward else now <= line:
			break
		# Reassert held keys after a window focus change, as in corner_review.
		if not Input.is_physical_key_pressed(key):
			send(key, true)
		await wait_frames(1)
		ticks += 1
		if ticks == 6 and across and not yard.sim.aboard:   # there are no running pictures up and down yet
			var walker = yard.place.cal if yard.place else yard.stage.walker
			check(yard.sim.running and walker.texture in walker.run_frames, "run animation")
	send(key, false)
	await wait_frames(10)
	var stopped: Vector2 = yard.sim.car if yard.sim.aboard else yard.sim.person
	print("Route to ", line, " frames=", ticks, " at ", stopped)
	await wait_frames(3)
	check(not yard.sim.running and stopped == (yard.sim.car if yard.sim.aboard else yard.sim.person), "stop on release")
	check(absf((stopped.x if across else stopped.y) - line) < (.4 if yard.sim.aboard else .12), "route to %.2f" % line)


## Through a way out, by Enter.
func travel(map_id: String):
	await tap(KEY_ENTER)
	await wait_frames(4)
	check(yard.sim.person_map == map_id and (yard.place != null) == (map_id == "garage_yard"), "arrive at " + map_id)


func meet(job: String):
	await tap(KEY_SPACE)
	await wait_frames(28)
	check(yard.book.who == job, "meet " + job)


func accept():
	await listen()
	await tap(KEY_1)
	if slow:
		await wait_frames(75)
	await listen()
	await tap(KEY_SPACE)


## The first press only finishes the sentence that is being written.
func listen():
	if yard.book.typing():
		await tap(KEY_SPACE)
	check(not yard.book.typing(), "whole sentence")


func start(reload_game: bool):
	yard = get_parent()
	slow = OS.get_cmdline_user_args().has("--linger")
	DirAccess.make_dir_recursive_absolute(output)
	await wait_frames(30)
	if reload_game:
		check(yard.order.pump == "handed" and yard.order.supper == "delivered" and yard.cargo.total_count("pump_motor") == 0, "reload story")
		check(TranslationServer.get_locale().begins_with("en"), "language preference")
		check(yard.sim.person_map == "garage_yard" and yard.sim.car_map == "garage_yard" and yard.sim.car.y < 1. and yard.place.garage.motor.visible, "reload position")
		await tap(KEY_J)
		await capture("resume")
		await tap(KEY_J)
		await tap(KEY_L)
		check(yard.order.supper == "message" and yard.order.pump == "rubbing", "manual bookmark")
		await tap(KEY_I)
		await meet("stall")
		await accept()
		check(yard.locals.lamp.visible and yard.locals.bowls.visible, "wait branch")
		await capture("lamp")
		await tap(KEY_ESCAPE)
		await capture("menu")
	else:
		await capture("start")
		# From the quay up to Mack beside the lit bay
		await walk(KEY_D, -3.05)
		await walk(KEY_W, .85)
		await meet("garage")
		await capture("liang")
		await accept()
		check(yard.order.pump == "asked", "accept")
		await walk(KEY_D, -2.)
		await tap(KEY_E)
		check(not yard.sim.aboard and yard.note == "notice.not_lent", "the pickup is not lent yet")
		await capture("not_lent")
		await walk(KEY_A, -3.05)
		check(yard.note.is_empty(), "the note goes when one walks on")
		# Down the steps, along the road and into the old street
		await walk(KEY_S, 6.4)
		await walk(KEY_D, 9.9)
		await capture("road")
		await travel("greystone")
		await walk(KEY_W, 1.3)
		await walk(KEY_D, 17.45)
		await meet("station")
		await capture("lu")
		await accept()
		await walk(KEY_A, 4.65)
		await tap(KEY_K)
		await meet("stall")
		await capture("xu")
		if not slow:
			await tap(KEY_I)
			await capture("english")
			await tap(KEY_I)
		await listen()
		await tap(KEY_DOWN)
		check(yard.order.supper == "message", "navigation without commitment")
		await tap(KEY_ENTER)
		check(yard.order.supper == "carrying", "pack")
		if slow:
			await wait_frames(70)
		await listen()
		await tap(KEY_SPACE)
		await walk(KEY_D, 17.45)
		await meet("station")
		await accept()
		check(yard.locals.boxes.visible and not yard.locals.bowls.visible, "delivery")
		await capture("tins")
		await walk(KEY_A, -8.2)
		await travel("garage_yard")
		await walk(KEY_W, .85)
		await meet("garage")
		await accept()
		check(yard.order.pump == "filed", "report")
		await tap(KEY_J)
		await capture("journal")
		await tap(KEY_J)
		check(yard.order.target() == "depot" and yard.whereabouts("depot").is_finite(), "shown the way to the depot")
		# Out of the bay, down the ramp, west past the old street and on to the depot
		await walk(KEY_D, -2.)
		await tap(KEY_E)
		check(yard.sim.aboard, "board in the bay")
		await walk(KEY_S, 7.9)
		await capture("ramp")
		await walk(KEY_A, -3.6)
		await travel("greystone")
		check(yard.sim.aboard and yard.sim.car_map == "greystone", "pickup came along")
		await capture("old_street")
		await walk(KEY_A, -37.)
		await travel("west_depot")
		await walk(KEY_A, -5.)
		await tap(KEY_E)
		check(not yard.sim.aboard, "step out at the depot")
		await walk(KEY_W, -1.6)
		await walk(KEY_A, -9.6)
		await tap(KEY_SPACE)
		check(yard.book.mode == "cargo", "open the rack")
		await capture("rack")
		await tap(KEY_ENTER)
		check(yard.cargo.count_at("pack", "pump_motor") == 1 and yard.order.target() == "garage", "take the motor")
		await tap(KEY_ESCAPE)
		await walk(KEY_D, -5.)
		await walk(KEY_S, 1.3)
		await tap(KEY_B)
		await tap(KEY_ENTER)
		check(yard.cargo.count_at("truck", "pump_motor") == 1 and yard.stage.truck.motor.visible, "load the motor")
		await tap(KEY_ESCAPE)
		await tap(KEY_E)
		check(yard.sim.aboard, "board at the depot")
		await capture("loaded")
		await walk(KEY_D, 11.)
		await travel("greystone")
		await walk(KEY_D, -8.)
		await travel("garage_yard")
		check(yard.sim.aboard and yard.sim.fits(yard.sim.car, yard.sim.angle), "drive back to the shop")
		check(yard.place.pickup.motor.visible and yard.order.motor == "here", "motor came along")
		# Nose first up the ramp and into the bay
		await walk(KEY_A, .2)
		await walk(KEY_W, 0.)
		await tap(KEY_E)
		check(not yard.sim.aboard, "step out in the bay")
		await capture("back")
		# Nose in, the driver gets out on the far side: down the ramp and up the steps
		await walk(KEY_S, 5.6)
		await walk(KEY_A, -3.05)
		await walk(KEY_W, .85)
		await meet("garage")
		await capture("motor")
		await accept()
		check(yard.order.pump == "handed" and yard.cargo.total_count("pump_motor") == 0, "hand over")
		check(yard.place.garage.motor.visible and not yard.place.garage.box_top.visible and not yard.place.pickup.motor.visible, "motor stands on the crate")
		await capture("handed")
		await tap(KEY_I)
	check(not yard.book.overflow, "text fit")
	print("Town walk ok=", errors == 0, " reload=", reload_game, " failures=", errors)
	if errors > 0 or reload_game:
		get_tree().quit(0 if errors == 0 else 1)
	else:
		yard.notification(NOTIFICATION_WM_CLOSE_REQUEST)
