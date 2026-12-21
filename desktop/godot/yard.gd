extends Node
const Stage = preload("res://world/stage.gd")
const Travel = preload("res://actors/travel.gd")
const Map = preload("res://world/streets.gd")
const Order = preload("res://gameplay/pump_order.gd")
const Saves = preload("res://persistence/save_store.gd")
var order := Order.new()
var locals := preload("res://world/locals.gd").new()
var book := preload("res://interface/fieldbook.gd").new()
var save_folder := "user://v06"
var saves: Saves
var sim := Travel.new()
var stage := Stage.new()
var buffer := SubViewport.new()
var monitor := TextureRect.new()
var help := Label.new()
var scale_readout := Label.new()
var street := Label.new()
var note := ""
var replay := preload("res://check/replay.gd").new()
var at_high_res := true
var show_hud := true
var transient := 0.


func _ready():
	# Tool-driven scenes never share the player's slot.
	if (
		save_folder == "user://v06"
		and (
			not replay.mode.is_empty()
			or OS.get_cmdline_args().has("--script")
			or DisplayServer.get_name() == "headless"
		)
	):
		save_folder = ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--town-check=") or arg.begins_with("--town-reload="):
			var walk := preload("res://check/town_walk.gd").new()
			walk.output = arg.split("=", true, 1)[1]
			save_folder = walk.output.path_join("review-slots")
			add_child(walk)
			walk.call_deferred("start", arg.begins_with("--town-reload="))
	var settings := ConfigFile.new()
	if not save_folder.is_empty():
		saves = Saves.new(save_folder)
		settings.load(save_folder.path_join("settings.cfg"))
		get_tree().auto_accept_quit = false
	TranslationServer.set_locale(settings.get_value("interface", "language", "zh_CN"))
	get_window().title = tr("game.title")
	buffer.size = Vector2i(2560, 1440)
	buffer.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(buffer)
	buffer.add_child(stage)
	stage.add_child(locals)
	monitor.texture = buffer.get_texture()
	monitor.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	monitor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	monitor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(monitor)
	var face := SystemFont.new()
	face.font_names = PackedStringArray(["PingFang SC", "Noto Sans CJK SC", "WenQuanYi Zen Hei", "Microsoft YaHei"])
	face.font_weight = 600
	for label in [help, scale_readout, street]:
		label.add_theme_font_override("font", face)
		label.add_theme_font_size_override("font_size", 17)
		label.add_theme_color_override("font_color", Color("ffe5ad"))
		var panel := StyleBoxFlat.new()
		panel.bg_color = Color("201c29dc")
		panel.border_color = Color("df9247")
		panel.border_width_left = 4
		panel.content_margin_left = 14
		panel.content_margin_right = 16
		panel.content_margin_top = 7
		panel.content_margin_bottom = 7
		label.add_theme_stylebox_override("normal", panel)
		add_child(label)
	help.position = Vector2(24, 650)
	street.position = Vector2(24, 24)
	scale_readout.position = Vector2(24, 72)
	book.font = face
	book.order = order
	add_child(book)
	restore(Saves.AUTO)
	stage.reset(sim)
	stage.sync(sim, 0, buffer.size.x / stage.cam.size)
	show_hud = replay.mode.is_empty()


func restore(slot: String):
	if not saves:
		return
	var result := saves.read(slot)
	if not result.is_empty():
		sim = result.travel
		order = result.order
		book.order = order
		book.open("")
		note = ""
		stage.reset(sim)
	if not saves.message.is_empty():
		book.tell(saves.message)


func save(slot: String) -> bool:
	if not saves:
		return true
	var ok := saves.write(slot, sim, order)
	book.tell(saves.message)
	return ok


func _notification(what: int):
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_safely()


func quit_safely():
	if save(Saves.AUTO):
		get_tree().quit()
	else:
		book.open("unsaved")


func language():
	var locale := "en" if TranslationServer.get_locale().begins_with("zh") else "zh_CN"
	TranslationServer.set_locale(locale)
	get_window().title = tr("game.title")
	transient = 0.
	if saves:
		var prefs := ConfigFile.new()
		prefs.set_value("interface", "language", locale)
		DirAccess.make_dir_recursive_absolute(save_folder)
		if prefs.save(save_folder.path_join("settings.cfg")) != OK:
			book.tell("save.settings")


func action(id: String):
	match id:
		"save":
			save(Saves.AUTO)
		"menu.continue", "menu.cancel":
			book.open("")
		"menu.save":
			if save(Saves.MANUAL):
				book.open("")
		"menu.load":
			restore(Saves.MANUAL)
		"menu.new":
			book.open("reset")
		"menu.reset":
			var fresh := Travel.new()
			var story := Order.new()
			if saves and not saves.write(Saves.AUTO, fresh, story):
				book.tell(saves.message)
				return
			sim = fresh
			order = story
			book.order = order
			note = ""
			book.open("")
			stage.reset(sim)
		"menu.language":
			language()
		"menu.quit":
			quit_safely()
		"menu.force":
			get_tree().quit()


func _unhandled_key_input(e: InputEvent):
	if not e.pressed or e.echo:
		return
	var key: Key = e.physical_keycode if e.physical_keycode != KEY_NONE else e.keycode
	if key == KEY_I:
		language()
		return
	if not book.mode.is_empty():
		action(book.step(key))
		return
	match key:
		KEY_ESCAPE:
			book.open("menu")
		KEY_J:
			book.open("journal")
		KEY_K, KEY_F5:
			action("menu.save")
		KEY_L, KEY_F9:
			action("menu.load")
		KEY_E:
			sim.switch_seat()
			note = ""
		KEY_SPACE, KEY_Q:
			if not sim.aboard:
				var job := locals.nearby(sim)
				var place := Map.place(sim.person)
				if not note.is_empty():
					note = ""
				elif key == KEY_SPACE and not job.is_empty():
					book.talk(job, locals.actors[job].frames[0])
				elif not place.is_empty():
					note = order.notice(place)
		KEY_H:
			show_hud = not show_hud
		KEY_T:
			stage.horizon.set_flood(not stage.horizon.flooded)
			scale_readout.text = tr("area.tide" if stage.horizon.flooded else "area.dry")
			transient = 1.7
		KEY_TAB:
			resolution(not at_high_res)
		KEY_P:
			stage.show_partner = not stage.show_partner
		KEY_F:
			var win := get_window()
			win.mode = (
				Window.MODE_WINDOWED
				if win.mode == Window.MODE_FULLSCREEN
				else Window.MODE_FULLSCREEN
			)
		KEY_R, KEY_F2, KEY_2:
			sim = Travel.new()
			if e.physical_keycode in [KEY_2, KEY_F2]:
				sim.aboard = true
				sim.car = Vector2(0, Map.YARD.end.y - Travel.RADIUS - .03)
			note = ""
			stage.reset(sim)
			if sim.aboard:
				stage.view = Vector2(0, sim.car.y - 3.55)


func resolution(high: bool):
	at_high_res = high
	buffer.size = Vector2i(2560, 1440) if high else Vector2i(1280, 720)
	transient = 1.7
	scale_readout.text = tr("town") + "    /    %d × %d" % [buffer.size.x, buffer.size.y]


func axis(neg, neg2, pos, pos2) -> float:
	return (
		float(Input.is_physical_key_pressed(pos) or Input.is_physical_key_pressed(pos2))
		- float(Input.is_physical_key_pressed(neg) or Input.is_physical_key_pressed(neg2))
	)


func _process(dt: float):
	var d := minf(dt, .05)
	var direction := Vector2(
		axis(KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT), axis(KEY_W, KEY_UP, KEY_S, KEY_DOWN)
	)
	var braking := Input.is_physical_key_pressed(KEY_SPACE)
	if not replay.mode.is_empty():
		d = 1. / 60.
		direction = replay.drive(self)
		braking = replay.braking()
	var paused := not book.mode.is_empty()
	if not paused:
		sim.advance(
			direction,
			braking,
			d,
			replay.mode.is_empty() and Input.is_physical_key_pressed(KEY_SHIFT)
		)
	elif not sim.aboard:
		sim.stop_on_foot()
	var town_dt := d if book.mode in ["", "talk"] else 0.
	stage.in_dialogue = book.mode == "talk"
	if stage.in_dialogue:
		var speaker: Vector2 = locals.spots[book.who]
		stage.walker.facing = 1 if speaker.x >= sim.person.x else -1
		stage.walker.pose_dir = 3 if speaker.y + .4 < sim.person.y else 1
	stage.walker.stall_lamp = locals.lamp.visible
	stage.partner.stall_lamp = locals.lamp.visible
	stage.sync(sim, town_dt, buffer.size.x / stage.cam.size)
	locals.tick(town_dt, sim, book.who, order.supper, stage.cam, stage.road)
	if stage.post_mat:
		stage.post_mat.set_shader_parameter("stall_lamp", locals.lamp.visible)
		stage.post_mat.set_shader_parameter("nora_boots", locals.spots["stall"])
		stage.post_mat.set_shader_parameter("resident_a", locals.spots["garage"])
		stage.post_mat.set_shader_parameter("resident_b", locals.spots["station"])
	transient -= d
	book.remaining -= d
	book.active = show_hud and not paused
	help.visible = book.active
	street.visible = book.active
	scale_readout.visible = book.active and transient > 0
	if book.active:
		update_hud()
	book.queue_redraw()
	if not replay.mode.is_empty():
		replay.check(self)


func update_hud():
	var focus := sim.car if sim.aboard else sim.person
	var area := "area.road"
	if focus.y > 16.:
		area = "area.south"
	elif focus.y > 7.0:
		if absf(focus.x - Map.GAP) < 2.:
			area = "area.lane"
		else:
			area = "area.west" if focus.x < 0 else "area.east"
	elif focus.x < -24.:
		area = "place.west"
	elif focus.x > 25.:
		area = "area.freight"
	elif focus.x > 13.:
		area = "place.water"
	elif focus.x < -11.:
		area = "place.market"
	elif focus.x < 2.:
		area = "area.garage"
	street.text = tr("town") + "    /    " + tr(area)
	var job := locals.nearby(sim)
	var goal := order.target()
	if not goal.is_empty():
		var dest: Vector2 = locals.spots[goal]
		book.pin = (
			(
				(
					stage.cam.unproject_position(Vector3(dest.x, 0., dest.y))
					* Vector2(1280, 720)
					/ Vector2(buffer.size)
				)
				. round()
			)
			- Vector2(0, 126)
		)
		book.near = job == goal
		var delta := dest - focus
		if absf(delta.x) > absf(delta.y):
			book.direction = "→" if delta.x > 0 else "←"
		else:
			book.direction = "↓" if delta.y > 0 else "↑"
		if book.near:
			book.direction = "◆"
	var hints: Array[String] = []
	if sim.aboard:
		var cue := "hud.drive" if not sim.backing else "hud.back"
		hints.append(tr("hud.blocked" if sim.blocked else cue))
		hints.append(tr("hud.vehicle"))
	else:
		var place := Map.place(sim.person)
		if place.is_empty() or sim.walking.length_squared() > .01:
			note = ""
		if not place.is_empty():
			street.text = tr("town") + "    /    " + tr(place[0])
		if not note.is_empty():
			help.text = tr(note) + "    " + tr("hud.note")
			return
		hints.append(tr("hud.move"))
		if not job.is_empty():
			hints.append(tr("hud.talk").format({"person": tr(Order.PEOPLE[job][0])}))
		if not place.is_empty():
			hints.append(tr("hud.view" if job.is_empty() else "hud.inspect"))
		if sim.near():
			hints.append(tr("hud.car"))
	hints.append(tr("hud.tools"))
	help.text = "      ".join(hints)
