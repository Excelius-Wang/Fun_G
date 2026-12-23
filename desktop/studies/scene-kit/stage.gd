extends SceneTree
## Looks at one place built with godot/world/scenic: play, stills, film and checks. The place itself is the one the game shows.
## A scene's stage.gd extends this and gives its place and routes.
##   (no option)          play: WASD, Shift walks slowly, 1-4 grey model, colour, light, finished, Esc quits
##   -- --shots=DIR [--only=a,b] [--stage=0..3] [--raw]   stills at native pixels
##   -- --frames=DIR --part=N [--route=NAME] [--secs=N]   quarter N of a route
##   -- --frames=DIR --part=N --hold=VIEW [--secs=14]    the same for a camera that stands still
##   -- --sound with either of them and godot --write-movie  no pictures, only what is heard
##   -- --fps=60                                          steps a second in a film, 20 unless given
##   -- --at=SECONDS                                      what the clock says in a still, 3 unless given
##   -- --walk                                            walks every route without a window, exits 1 if one is blocked
const Scene = preload("res://world/scenic/scene.gd")
const Travel = preload("res://actors/travel.gd")
const W := Scene.W
const H := Scene.H
const DENSITY := Scene.DENSITY
const PITCH := Scene.PITCH

var DT := 0.05                       # one step of a film or a check, --fps sets it
var place: Scene
var routes := {}                     # name: [start, [[x, z, run, rest], ...]]; "film" is the one that is filmed, rest may be left out
var most := 236                      # steps a route may take
var rest := 0.0                      # how long a route stands still yet
var live := false


## The scene to look at.
func make() -> Scene:
	return Scene.new()


## Something else to look at instead of the scene, such as a prop sheet. True if it was built.
func sheet() -> bool:
	return false


func _initialize() -> void:
	_run()


func option(key: String, fallback := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a == "--" + key:
			return "yes"
		if a.begins_with("--" + key + "="):
			return a.split("=", true, 1)[1]
	return fallback


func spot() -> Vector2:
	return Vector2(place.cal.position.x, place.cal.position.z)


func put(at: Vector2) -> void:
	place.cal.position = Vector3(at.x, place.plan.floor_at(at), at.y)


func _run() -> void:
	await process_frame
	TranslationServer.set_locale(option("lang", "zh_CN"))
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	place = make()
	place.stage = int(option("stage", "3"))
	place.raw = option("raw") != ""
	root.add_child(place)
	if sheet():
		place.finish()
	else:
		place.build()
	seed(20261222)   # every part of a film must draw the same dust
	DT = 1.0 / float(option("fps", "20"))
	for i in roundi(float(option("at", "3.0")) / DT):
		place.tick(DT)
	if option("shots") != "":
		await _shots(option("shots"))
		quit()
	elif option("frames") != "":
		await _film(option("frames"), int(option("part", "0")))
		quit()
	elif option("walk") != "":
		_count()
		quit(_dry_run())
	else:
		live = true
		place.sound.start(place.age)


## What one frame costs, for the notes. The software renderer on this machine cannot give a frame rate.
func _count() -> void:
	var tris := 0
	var parts := 0
	for m in place.set_root.find_children("*", "MeshInstance3D", true, false):
		if (m as MeshInstance3D).mesh is ArrayMesh:
			parts += 1
			for i in m.mesh.get_surface_count():
				tris += m.mesh.surface_get_array_index_len(i) / 3
	print("COUNT triangles ", tris, " meshes ", parts)


func _shots(out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var only := option("only")
	for s in place.views:
		if only != "" and not s[0] in only.split(","):
			continue
		place.look = Vector2(s[1], s[2])
		place.place_camera()
		for i in 5:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(s[0] + ".png"))
		print("SHOT ", s[0])


func _step(route: Array) -> void:
	rest = maxf(0.0, rest - DT)
	if route.size() > 0 and rest == 0.0:
		var goal := Vector2(route[0][0], route[0][1])
		if spot().distance_to(goal) < (0.30 if route[0][2] else 0.16):
			var done: Array = route.pop_front()
			if done.size() > 3:
				rest = done[3]
	var want := Vector2.ZERO
	var run := false
	if route.size() > 0 and rest == 0.0:
		want = (Vector2(route[0][0], route[0][1]) - spot()).normalized()
		run = route[0][2]
	place.walk(want, DT, run)
	place.follow(spot(), DT)
	place.tick(DT)


## Nobody may walk through things. Walks every leg of a routine against the same blocks the player meets.
func _folk_run() -> int:
	var bad := 0
	for f: Array in place.plan.folk:
		var from: Vector2 = f[1]
		for s: Array in f[2]:
			if s[0] != "walk":
				continue
			var to := Vector2(s[1], s[2])
			for i in 41:
				var p := from.lerp(to, i / 40.0)
				for b in place.plan.blocks:
					var d := (p - Vector2(b[0], b[1])).rotated(float(b[4]))
					if absf(d.x) < float(b[2]) + 0.12 and absf(d.y) < float(b[3]) + 0.10:
						print("FOLK walks through the block at %.2f, %.2f on the way to %.2f, %.2f" % [b[0], b[1], to.x, to.y])
						bad = 1
						break
			from = to
	print("FOLK ", place.plan.folk.size(), " BLOCKED" if bad else " ok")
	return bad


func _dry_run() -> int:
	var stuck := _folk_run()
	for name: String in routes:
		var route: Array = routes[name][1].duplicate()
		put(routes[name][0])
		var took := 0.0
		for n in roundi(most * 0.05 / DT):
			took += DT * float(not route.is_empty())
			_step(route)
		stuck += int(not route.is_empty())
		var p := spot()
		print("ROUTE %s %s, %.1f s, %d points left, at x %.2f z %.2f floor %.2f" % [name, "ok" if route.is_empty() else "BLOCKED", took, route.size(), p.x, p.y, place.plan.floor_at(p)])
	return stuck


func _film(out: String, part: int) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var hold := option("hold")
	var path := option("route", "film")
	var total := roundi(float(option("secs", "14")) / DT)
	var fresh := true
	var route: Array = [] if hold != "" else routes[path][1].duplicate()
	if hold == "":
		put(routes[path][0])
		place.follow(spot(), 0.0)
	for v in place.views:
		if v[0] == hold:
			place.look = Vector2(v[1], v[2])
			place.place_camera()
	var ear := option("sound") != ""
	var trail: FileAccess
	if ear:
		trail = FileAccess.open(out.path_join("cal.txt"), FileAccess.WRITE)   # where he stands in each picture, for close-ups
		place.buffer.render_target_update_mode = SubViewport.UPDATE_DISABLED
		place.sound.start(place.age)
	for n in total:
		if hold != "":
			place.cal.tick(Vector2.ZERO, DT, false)
			place.tick(DT)
		else:
			_step(route)
		if ear:
			var at := place.at_pixel(place.cal.position)
			trail.store_line("%d %d" % [roundi(at.x), roundi(at.y)])
			await process_frame
		elif n % int(option("every", "1")) == 0 and n * int(option("of", "4")) / total == part and not FileAccess.file_exists(out.path_join("%04d.png" % n)):
			# Glow and focus lag the picture by a frame or two, so only the first one has to wait for them
			for i in (3 if fresh else 1):
				await RenderingServer.frame_post_draw
			fresh = false
			root.get_texture().get_image().save_png(out.path_join("%04d.png" % n))
	print("FRAMES ", part, " left ", route.size(), " at ", spot())


func _process(dt: float) -> bool:
	if live:
		var want := Vector2(
			float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
		want = Vector2(want.x, want.y / Travel.DECK_Y).normalized()   # as fast up the picture as across
		place.walk(want, dt, not Input.is_physical_key_pressed(KEY_SHIFT))
		place.follow(spot(), dt)
		place.tick(dt)
		if Input.is_physical_key_pressed(KEY_ESCAPE):
			return true
		if place.sound.tune:   # M held down takes the tune away, to hear the place alone
			place.sound.tune.stream_paused = Input.is_physical_key_pressed(KEY_M)
		for n in 4:
			if Input.is_physical_key_pressed(KEY_1 + n):
				place.set_stage(n)
	return false
