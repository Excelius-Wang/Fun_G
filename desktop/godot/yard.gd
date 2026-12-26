extends Node
const Stage = preload("res://world/stage.gd")
const Travel = preload("res://actors/travel.gd")
const Map = preload("res://world/streets.gd")
const WorldMap = preload("res://world/world_map.gd")
const Scene = preload("res://world/scenic/scene.gd")
const Order = preload("res://gameplay/pump_order.gd")
const Cargo = preload("res://gameplay/cargo_ledger.gd")
const Saves = preload("res://persistence/save_store.gd")
var order := Order.new()
var cargo := Cargo.new()
var locals := preload("res://world/locals.gd").new()
var book := preload("res://interface/fieldbook.gd").new()
var save_folder := "user://v06"
var saves: Saves
var start_map := WorldMap.START     # tools that look at the old street set this first
var sim: Travel
var stage := Stage.new()          # the old maps share this one
var place: Scene                   # the built place on screen, null on the old maps
var charts := {}                   # maps looked up for the way to somewhere else
var places := {}                   # built the first time one gets there, then kept
var buffer := SubViewport.new()
var monitor := TextureRect.new()
var hud := preload("res://interface/hud.gd").new()
var note := ""
var replay := preload("res://check/replay.gd").new()
var at_high_res := true
var show_hud := true
var fight: Node                    # a fight on trial, over the town
var opening: Node                  # how the game begins, over the town as well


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
	load("res://battle/board.gd").together = settings.get_value("fight", "together", false)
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
	add_child(hud)
	book.order = order
	book.cargo = cargo
	add_child(book)
	if not replay.mode.is_empty():
		start_map = "greystone"   # the recorded drive is one of the old street
	sim = Travel.new(start_map)
	var fresh := save_folder == "user://v06" and not saves.has(Saves.AUTO)      # checks bring a folder of their own
	restore(Saves.AUTO)
	arrive()
	if place == null:
		stage.sync(sim, 0, buffer.size.x / stage.cam.size)
	show_hud = replay.mode.is_empty()
	if OS.get_cmdline_user_args().has("--fight"):
		start_fight()
	if OS.get_cmdline_user_args().has("--opening"):
		start_opening(true)
	elif fresh:
		start_opening()


## Show the map the player is on now.
func arrive():
	note = ""
	stage.reset(sim)
	stage.sync_cargo(cargo)
	locals.visible = sim.person_map == "greystone"
	place = null
	if not sim.map.scene.is_empty():
		place = places.get(sim.person_map)
		if place == null:
			place = load(sim.map.scene).new()
			place.car_there = false   # Travel knows where it is
			places[sim.person_map] = place
			add_child(place)
			move_child(place, monitor.get_index() + 1)
			place.build()
		place.sync(sim, stage.mate, Vector2.ZERO, stage.show_partner, 0.)
		place.follow(sim.car if sim.aboard else sim.person, 0.)
	recount()
	hud.arrive(tr(sim.map.title_key), latin(sim.map.title_key))
	show_town(true)


## The map the player is on, or nothing of the town at all while a fight has the screen.
func show_town(on: bool):
	for p: Scene in places.values():
		p.show_on(on and p == place)
	monitor.visible = on and place == null
	buffer.render_target_update_mode = SubViewport.UPDATE_ALWAYS if monitor.visible else SubViewport.UPDATE_DISABLED
	hud.visible = on
	book.visible = on


## The first fight on trial. Nothing of it is kept, and afterwards everything in town is as it was.
func start_fight(brief := false):
	book.open("")
	if fight:
		fight.queue_free()
	show_town(false)
	fight = load("res://battle/fight.gd").new()
	fight.brief = brief
	fight.again.connect(start_fight.bind(true))
	fight.left.connect(end_fight)
	fight.board.switched.connect(keep.bind("fight", "together"))
	add_child(fight)


## The opening. A new game begins with it; on trial nothing of it is kept.
func start_opening(trial := false):
	book.open("")
	show_town(false)
	opening = load("res://opening/opening.gd").new()
	opening.left.connect(end_opening.bind(trial))
	add_child(opening)


func end_opening(how: String, trial: bool):
	opening.queue_free()
	opening = null
	if not trial:
		order.after_opening()
		if how == "done":              # he sits in the pickup already
			sim.person = sim.car + Vector2(0, Travel.RADIUS + 0.5).rotated(-sim.angle)
			sim.switch_seat()
		save(Saves.AUTO)
	arrive()
	if how == "leave":
		book.open("menu")


func end_fight(_how := ""):
	fight.queue_free()
	fight = null
	show_town(true)


## The English name goes under the Chinese one on the sign of a place.
func latin(key: String) -> String:
	var english := TranslationServer.get_translation_object("en")
	return "" if TranslationServer.get_locale().begins_with("en") or english == null else String(english.get_message(key))


## Tell the story and the maps where the motor is by now.
func recount():
	var by_hand := cargo.count_at(Cargo.PACK, "pump_motor") > 0
	var on_truck := cargo.count_at(Cargo.TRUCK, "pump_motor") > 0
	order.motor = "none"
	if by_hand or on_truck:
		order.motor = "here" if by_hand or sim.car_map == locals.HOMES.garage else "away"
	stage.sync_cargo(cargo)
	if place:
		place.news(order, cargo)


func restore(slot: String):
	if not saves:
		return
	var result := saves.read(slot)
	if not result.is_empty():
		sim = result.travel
		order = result.order
		cargo = result.get("cargo", Cargo.new())
		book.order = order
		book.cargo = cargo
		book.open("")
		arrive()
	if not saves.message.is_empty():
		book.tell(saves.message)


func save(slot: String) -> bool:
	if not saves:
		return true
	var ok := saves.write(slot, sim, order, cargo)
	book.tell(saves.message)
	return ok


func _notification(what: int):
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_safely()


func quit_safely():
	if save(Saves.AUTO):
		leave()
	else:
		book.open("unsaved")


# The sound server needs a moment to let go of what is still playing.
func leave():
	show_town(false)
	if fight:
		fight.field.show_on(false)
	if opening:
		opening.place.show_on(false)
	await get_tree().create_timer(.1).timeout
	get_tree().quit()


func language():
	var locale := "en" if TranslationServer.get_locale().begins_with("zh") else "zh_CN"
	TranslationServer.set_locale(locale)
	get_window().title = tr("game.title")
	keep(locale, "interface", "language")


## Writes one thing the player prefers down with the others. Tools have no folder and leave no trace.
func keep(value: Variant, section: String, key: String):
	if saves == null:
		return
	var path := save_folder.path_join("settings.cfg")
	var prefs := ConfigFile.new()
	prefs.load(path)
	prefs.set_value(section, key, value)
	DirAccess.make_dir_recursive_absolute(save_folder)
	if prefs.save(path) != OK:
		book.tell("save.settings")


func enter_portal(portal: Dictionary) -> bool:
	if portal.is_empty() or not sim.use_portal(portal):
		return false
	arrive()
	save(Saves.AUTO)
	return true


func action(id: String):
	match id:
		"save", "cargo.changed":
			recount()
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
			var fresh := Travel.new(WorldMap.START)
			var story := Order.new()
			var fresh_cargo := Cargo.new()
			if saves and not saves.write(Saves.AUTO, fresh, story, fresh_cargo):
				book.tell(saves.message)
				return
			sim = fresh
			order = story
			cargo = fresh_cargo
			book.order = order
			book.cargo = cargo
			book.open("")
			arrive()
			start_opening()
		"menu.language":
			language()
		"menu.fight":
			start_fight()
		"menu.quit":
			quit_safely()
		"menu.force":
			leave()


func _unhandled_key_input(e: InputEvent):
	if not e.pressed or e.echo:
		return
	var key: Key = e.physical_keycode if e.physical_keycode != KEY_NONE else e.keycode
	if key == KEY_I:
		language()
		return
	if fight or opening:      # they listen for themselves
		return
	if not book.mode.is_empty():
		action(book.step(key))
		return
	match key:
		KEY_ESCAPE:
			book.open("menu")
		KEY_J:
			book.open("journal")
		KEY_B:
			book.open_cargo({}, sim.aboard or sim.near())
		KEY_K, KEY_F5:
			action("menu.save")
		KEY_L, KEY_F9:
			action("menu.load")
		KEY_E:
			note = ""
			# Standing at the shop it is Mack's until he lends it. An older save may have it elsewhere already
			if sim.aboard or order.lent() or sim.car_map != locals.HOMES.garage:
				sim.switch_seat()
			elif sim.near():
				note = "notice.not_lent"
		KEY_ENTER, KEY_KP_ENTER:
			var focus_p := sim.car if sim.aboard else sim.person
			var p_hit := sim.map.nearby_portal(focus_p, sim.aboard)
			if not p_hit.is_empty():
				enter_portal(p_hit)
		KEY_SPACE, KEY_Q:
			if not sim.aboard:
				var job := locals.nearby(sim)
				var container := sim.map.nearby_container(sim.person, false)
				var portal := sim.map.nearby_portal(sim.person, false)
				var spot := sim.map.place(sim.person)
				if not note.is_empty():
					note = ""
				elif key == KEY_SPACE and not job.is_empty():
					book.talk(job)
				elif key == KEY_SPACE and not container.is_empty():
					book.open_cargo(container, sim.near())
				elif key == KEY_SPACE and not portal.is_empty():
					enter_portal(portal)
				elif not spot.is_empty():
					note = order.notice(spot)
		KEY_H:
			show_hud = not show_hud
		KEY_T when place == null:
			stage.horizon.set_flood(not stage.horizon.flooded)
			book.tell("area.tide" if stage.horizon.flooded else "area.dry")
		KEY_TAB when place == null:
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
			# R starts over in the shop's yard, 2 puts the car against the south wall of the old street
			var street_test: bool = e.physical_keycode in [KEY_2, KEY_F2]
			sim = Travel.new("greystone" if street_test else WorldMap.START)
			if street_test:
				sim.aboard = true
				sim.car = Vector2(0, Map.YARD.end.y - Travel.RADIUS - .03)
			arrive()
			if sim.aboard:
				stage.view = Vector2(0, sim.car.y - 3.55)


func resolution(high: bool):
	at_high_res = high
	buffer.size = Vector2i(2560, 1440) if high else Vector2i(1280, 720)
	book.tell("%d × %d" % [buffer.size.x, buffer.size.y])


func axis(neg, neg2, pos, pos2) -> float:
	return (
		float(Input.is_physical_key_pressed(pos) or Input.is_physical_key_pressed(pos2))
		- float(Input.is_physical_key_pressed(neg) or Input.is_physical_key_pressed(neg2))
	)


func _process(dt: float):
	if fight or opening:
		return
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
	sim.crowd = place.crowd() if place else PackedVector2Array()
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
	if place:
		var pace: Vector2 = stage.step_partner_follow(sim, town_dt)
		place.sync(sim, stage.mate, pace, stage.show_partner, town_dt, locals.spots[book.who] if stage.in_dialogue else Vector2.INF)
		tell(d, paused)
		return
	if stage.in_dialogue:
		var speaker: Vector2 = locals.spots[book.who]
		stage.walker.facing = 1 if speaker.x >= sim.person.x else -1
		stage.walker.pose_dir = 3 if speaker.y + .4 < sim.person.y else 1
	stage.walker.stall_lamp = locals.lamp.visible
	stage.partner.stall_lamp = locals.lamp.visible
	stage.sync(sim, town_dt, buffer.size.x / stage.cam.size)
	locals.visible = sim.person_map == "greystone"
	if locals.visible:
		locals.tick(town_dt, sim, book.who, order.supper, stage.cam, stage.road)
	if stage.post_mat:
		stage.post_mat.set_shader_parameter("stall_lamp", locals.lamp.visible)
		stage.post_mat.set_shader_parameter("nora_boots", locals.spots["stall"])
		stage.post_mat.set_shader_parameter("resident_a", Vector2(99., 99.))   # Mack has moved to his yard
		stage.post_mat.set_shader_parameter("resident_b", locals.spots["station"])
	tell(d, paused)


## Everything written over the picture.
func tell(d: float, paused: bool):
	book.remaining -= d
	if book.mode == "talk":   # the words go over the speaker, the answers under Cal
		var talker: Vector2 = locals.spots[book.who]
		book.voices.head = in_picture(Vector3(talker.x, sim.map.floor_at(talker) + (2.15 if place else 2.55), talker.y))
		book.voices.feet = over(sim.person, 0)
	book.active = show_hud and not paused
	hud.visible = book.active
	if book.active:
		update_hud(d)
	book.queue_redraw()
	if not replay.mode.is_empty():
		replay.check(self)


## Where to go for the next step: the person or thing itself, or the way out that gets there soonest. INF if there is none.
func whereabouts(goal: String) -> Vector2:
	if goal.is_empty():
		return Vector2.INF
	var at := sim.car if sim.aboard else sim.person
	if goal == "depot":
		for box in chart("west_depot").containers:
			if box.id == "depot_motor_crate":
				return way_to(sim.person_map, at, "west_depot", box.pos)[0]
	return way_to(sim.person_map, at, locals.HOMES[goal], locals.spots[goal])[0]


## The next point to head for and the metres altogether, through as many maps as it takes.
func way_to(map_id: String, at: Vector2, goal_map: String, goal: Vector2, seen: Array = []) -> Array:
	if map_id == goal_map:
		return [goal, at.distance_to(goal)]
	var best := [Vector2.INF, INF]
	for portal in chart(map_id).portals:
		var mine: bool = portal.allow_vehicle if sim.aboard else not portal.get("wheels_only", false)
		if not mine or portal.target_map in seen:
			continue
		var door := at.clamp(portal.zone.position, portal.zone.end)
		var far: float = at.distance_to(door) + way_to(portal.target_map, portal.target_car if sim.aboard else portal.target_foot, goal_map, goal, seen + [map_id])[1]
		if far < best[1]:
			best = [door, far]
	return best


func chart(map_id: String) -> WorldMap:
	if not charts.has(map_id):
		charts[map_id] = WorldMap.for_id(map_id)
	return charts[map_id]


## A point of the map in the 1280 by 720 of the captions.
func in_picture(p: Vector3) -> Vector2:
	if place:
		return place.at_pixel(p) * 1280. / Scene.W
	return stage.cam.unproject_position(p) * Vector2(1280, 720) / Vector2(buffer.size)


func update_hud(d: float):
	var focus := sim.car if sim.aboard else sim.person
	var moving := absf(sim.speed) > .05 if sim.aboard else sim.walking.length_squared() > .01
	var job := locals.nearby(sim)
	var goal := order.target()
	var dest := whereabouts(goal)
	var now := {"task": "", "aside": "", "goal": Vector2.INF, "arrow": Vector2.ZERO}
	if not goal.is_empty():
		var errand_first := goal == "stall" or order.supper == "carrying"
		now.task = tr(order.errand() if errand_first else order.task())
		if order.supper == "message" and not errand_first:   # one that can wait hangs below
			now.aside = tr(order.errand())
	if dest.is_finite():
		now.goal = over(dest, HEAD if goal in locals.spots and dest == locals.spots[goal] else ROAD)
		var delta := dest - focus
		if job != goal and delta.length() > 1.7:
			now.arrow = Vector2(signf(delta.x), 0) if absf(delta.x) > absf(delta.y) else Vector2(0, signf(delta.y))
	var prompts: Array[String] = []
	var keys: Array[String] = []
	var at := focus
	var rise := HEAD
	var portal := sim.map.nearby_portal(focus, sim.aboard)
	if sim.aboard:
		if sim.blocked or sim.backing:
			prompts.append(tr("hud.blocked" if sim.blocked else "hud.back"))
		if not portal.is_empty():
			prompts.append(tr("hud.portal_drive").format({"dest": tr(portal.label_key)}))
		keys.append(tr("hud.drive"))
		keys.append_array(tr("hud.vehicle").split("     "))
	else:
		var container := sim.map.nearby_container(sim.person, false)
		var spot := sim.map.place(sim.person)
		if moving:
			note = ""
		if not job.is_empty():
			prompts.append(tr("hud.talk").format({"person": tr(Order.PEOPLE[job][0])}))
			at = locals.spots[job]
		elif not container.is_empty():
			prompts.append(tr("hud.container").format({"box": tr(container.label_key)}))
			at = container.pos
			rise = THING
		elif not portal.is_empty():
			prompts.append(tr("hud.portal").format({"dest": tr(portal.label_key)}))
		if not spot.is_empty():
			prompts.append(tr("hud.view" if prompts.is_empty() else "hud.inspect").format({"place": tr(spot[0])}))
		if sim.near():
			if prompts.is_empty():
				at = sim.car
			prompts.append(tr("hud.car"))
		keys.append_array(tr("hud.move").split("     "))
	keys.append(tr("hud.cargo"))
	keys.append_array(tr("hud.tools").split("     "))
	now.merge({"prompts": prompts, "prompt_at": over(at, rise), "keys": keys, "note": note})
	hud.tick(d, moving, now)


## How far a hint hangs over a head, over a thing, or over the road itself.
const HEAD := 126
const THING := 64
const ROAD := 14


## A place on the ground in the 1280 by 720 of the captions, lifted by one of the heights above.
func over(at: Vector2, rise: int) -> Vector2:
	return in_picture(Vector3(at.x, sim.map.floor_at(at), at.y)).round() - Vector2(0, rise)
