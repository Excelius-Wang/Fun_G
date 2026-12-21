extends Node
## Keyboard-only round trip for both editor and native release. Always use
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
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	check(image.save_png(output.path_join(filename + ".png")) == OK, filename)
	check(not yard.book.overflow and yard.help.size.x < 1240, "layout " + filename)
	print("capture ", filename, " ", yard.sim.person, " ", yard.book.who)
	if slow:
		await wait_frames(115)


func walk(key: Key, x: float):
	var east := key == KEY_D
	var start_x: float = yard.sim.person.x
	var ticks := 0
	send(key, true)
	for i in 540:
		if yard.sim.person.x >= x if east else yard.sim.person.x <= x:
			break
		# Reassert held keys after a window focus change, as in corner_review.
		if not Input.is_physical_key_pressed(key):
			send(key, true)
		await wait_frames(1)
		ticks += 1
		if ticks == 6:
			check(
				yard.sim.running and yard.stage.walker.texture in yard.stage.walker.run_frames,
				"run animation"
			)
	print("Run route ", start_x, " to ", x, " frames=", ticks)
	send(key, false)
	var stopped: Vector2 = yard.sim.person
	await wait_frames(10)
	check(not yard.sim.running and yard.sim.person == stopped, "stop on release")
	check(absf(yard.sim.person.x - x) < .12, "run")


func meet(job: String):
	await tap(KEY_SPACE)
	await wait_frames(28)
	check(yard.book.who == job, "meet " + job)


func accept():
	await tap(KEY_1)
	if slow:
		await wait_frames(75)
	await tap(KEY_SPACE)


func start(reload_game: bool):
	yard = get_parent()
	slow = OS.get_cmdline_user_args().has("--linger")
	DirAccess.make_dir_recursive_absolute(output)
	await wait_frames(30)
	if reload_game:
		check(yard.order.pump == "filed" and yard.order.supper == "delivered", "reload story")
		check(TranslationServer.get_locale().begins_with("en"), "language preference")
		check(absf(yard.sim.person.x + 6.) < .12, "reload position")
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
		send(KEY_SHIFT, true)
		send(KEY_W, true)
		# Hold Shift to stroll cleanly onto the pavement in front of the parked truck.
		for i in 90:
			if yard.sim.person.y <= 1.3:
				break
			for held in [KEY_SHIFT, KEY_W]:
				if not Input.is_physical_key_pressed(held):
					send(held, true)
			await wait_frames(1)
		check(not yard.sim.running and yard.sim.person.y <= 1.3, "walk to pavement")
		send(KEY_W, false)
		send(KEY_SHIFT, false)
		await walk(KEY_A, -6.)
		await meet("garage")
		await capture("liang")
		await accept()
		check(yard.order.pump == "asked", "accept")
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
		await tap(KEY_DOWN)
		check(yard.order.supper == "message", "navigation without commitment")
		await tap(KEY_ENTER)
		check(yard.order.supper == "carrying", "pack")
		if slow:
			await wait_frames(70)
		await tap(KEY_SPACE)
		await walk(KEY_D, 17.45)
		await meet("station")
		await accept()
		check(yard.locals.boxes.visible and not yard.locals.bowls.visible, "delivery")
		await capture("tins")
		await walk(KEY_A, -6.)
		await meet("garage")
		await accept()
		check(yard.order.pump == "filed", "report")
		await tap(KEY_J)
		await capture("journal")
		await tap(KEY_J)
		await tap(KEY_I)
	check(not yard.book.overflow, "text fit")
	print("Town walk ok=", errors == 0, " reload=", reload_game, " failures=", errors)
	if errors > 0 or reload_game:
		get_tree().quit(0 if errors == 0 else 1)
	else:
		yard.notification(NOTIFICATION_WM_CLOSE_REQUEST)
