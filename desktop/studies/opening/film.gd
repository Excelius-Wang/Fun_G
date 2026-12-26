extends SceneTree
## Plays the opening by itself and takes pictures of it, in fixed steps.
##   -- --shots=DIR --at=1.5,8 [--from=wall|walk|truck|drive|crab|home|night|morning]     stills at these seconds
##   -- --frames=DIR --total=N [--part=N --of=M] [--every=1]           a film; without either it only prints when what happens
##   -- --until=N [--fps=30] [--lang=en] [--way=good|bad]              bad: a player who overlooks everything
##   -- --sound with godot --write-movie FILE.avi --fixed-fps 30       no pictures, only what is heard
const Opening = preload("res://opening/opening.gd")
const Player = preload("res://check/opening_player.gd")
var story: Opening
var ended := ""
var over := false
var player := Player.new()


func option(key: String, fallback := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a == "--" + key:
			return "yes"
		if a.begins_with("--" + key + "="):
			return a.split("=", true, 1)[1]
	return fallback


func shown_at_all() -> bool:
	return option("shots") + option("frames") != ""


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	seed(20261225)
	TranslationServer.set_locale(option("lang", "zh_CN"))
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(1280, 720)
	player.good = option("way", "good") == "good"
	story = Opening.new()
	story.live = false
	story.heard = option("sound") != ""
	story.from = option("from", "wall")
	story.left.connect(func(how: String) -> void:
		over = true
		ended = how)
	story.shown = shown_at_all()
	root.add_child(story)
	var fps := float(option("fps", "30"))
	var dt := 1.0 / fps
	var shots := option("shots")
	var frames := option("frames")
	if shots + frames != "":
		DirAccess.make_dir_recursive_absolute(shots + frames)
	var marks: Array = Array(option("at").split(",", false)).map(func(t: String) -> int: return roundi(float(t) * fps))
	var total := int(option("total", "0"))
	var until := float(option("until", "400")) * fps
	var said := ""
	var warm := false                      # the first picture a run draws has no shadows yet, and joined to another run it would flash
	var n := 0
	while not over and n < until and (marks.is_empty() or n <= marks.max()):
		player.hand(story, dt)
		story.advance(dt)
		var what := "%s %s %s lamp=%s heads=%s" % [story.part, story.mode, story.words.line.get("key", ""), story.flat and story.flat.lantern_on, story.flat and story.flat.heads_on]
		if what != said:
			said = what
			print("%6.2f  %-60s at %.0f,%.0f water %.0f" % [n * dt, what, story.me().x, story.me().y, story.water])
		if shots != "" and n in marks:
			for i in 3:
				await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(shots.path_join("%05d.png" % n))
		elif frames != "" and n % int(option("every", "1")) == 0 and n * int(option("of", "1")) / maxi(total, 1) == int(option("part", "0")):
			for i in 1 if warm else 3:
				await RenderingServer.frame_post_draw
			warm = true
			root.get_texture().get_image().save_png(frames.path_join("%05d.png" % n))
		elif option("sound") != "":
			await process_frame
		n += 1
	if not over:
		print("STUCK at ", story.me(), " car ", story.sim.car, " near ", story.sim.near(), " hints ", story.words.hints, " still ", story.words.still, " mode ", story.mode, " pressed ", story.pressed, " axis ", story.axis)
	print("STEPS ", n, " ended ", over, " ", ended, " overflow ", story.words.overflow)
	quit()
