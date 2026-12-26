extends SceneTree
## The opening from the first picture to the pickup, played by somebody who sees everything and by somebody who sees nothing.
##   godot --headless --script tools/opening_checks.gd -- [--way=good|bad] [--lang=en]     without --way both, one after the other
const Opening = preload("res://opening/opening.gd")
const Player = preload("res://check/opening_player.gd")
const STEP := 1.0 / 30.0
const LONGEST := 600.0                 # seconds of the game. A step that waits for ever ends here
var failures := 0
var checks := 0


func expect(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", what)


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var ways := ["good", "bad"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--way="):
			ways = [a.trim_prefix("--way=")]
		elif a.begins_with("--lang="):
			TranslationServer.set_locale(a.trim_prefix("--lang="))
	_sounds()
	for way: String in ways:
		await _play(way)
	print("Opening checks: ", checks, " failures: ", failures)
	quit(1 if failures else 0)


## The run itself is silent, so a noise without a file would only be missed by ear.
func _sounds() -> void:
	var titles := RegEx.create_from_string("(hear|loop|once|rattle)\\(\"(\\w+)\"")
	for file in DirAccess.get_files_at("res://opening"):
		if not file.ends_with(".gd"):
			continue
		for m in titles.search_all(FileAccess.get_file_as_string("res://opening/" + file)):
			var n: Array = Opening.NOISES.get(m.get_string(2), [m.get_string(2), 1]) if m.get_string(1) == "hear" else [m.get_string(2), 1]
			var there := ResourceLoader.exists("res://world/scenic/sounds/%s%s.ogg" % [n[0], "_%d" % n[1] if n[1] > 1 else ""]) or m.get_string(1) != "hear" and ResourceLoader.exists("res://world/scenic/sounds/%s_1.ogg" % n[0])
			expect(there, "%s: there is a sound %s" % [file, m.get_string(2)])


func _play(way: String) -> void:
	seed(20261225)
	var story := Opening.new()
	story.live = false
	story.heard = false
	story.shown = false
	var end := [""]
	story.left.connect(func(how: String) -> void: end[0] = how)
	root.add_child(story)
	var player := Player.new()
	player.good = way == "good"
	var parts := []
	var lines := {}
	var idle := 0.0
	var longest := 0.0
	var where := ""
	var stuck := 0.0                       # how long he drives without getting anywhere
	var most_stuck := 0.0
	var mark := Vector2.INF
	var t := 0.0
	while end[0] == "" and t < LONGEST:
		player.hand(story, STEP)
		story.advance(STEP)
		t += STEP
		if story.part not in parts:
			parts.append(story.part)
		var said: String = story.words.line.get("key", "")
		if said != "":
			lines[said] = true
		# How long one can only watch: nobody speaks, nothing is asked, nobody can move. The name of the game may take its time, any key ends it
		idle = idle + STEP if said == "" and story.words.title < 0.0 and story.mode == "" and story.words.pour == null and story.words.hints.is_empty() and not (story.words.fight and story.words.fight.asking) else 0.0
		if story.mode != "drive" or story.engine <= 0.0 or story.words.hints.has("open.hint.engine") or story.sim.car.distance_to(mark) > 2.0:
			mark = story.sim.car
			stuck = 0.0
		stuck += STEP
		most_stuck = maxf(most_stuck, stuck)
		if idle > longest:
			longest = idle
			where = story.part
	expect(end[0] == "done", way + ": gets to the end, stopped in " + story.part)
	expect(parts == Opening.PARTS, way + ": goes through every part in order")
	expect(not story.words.overflow, way + ": every line fits its slip")
	expect(story.water >= 40.0 and story.water <= 100.0, way + ": there is still water to share, %.0f" % story.water)
	for key: String in lines:
		expect(tr(key) != key, "a text for " + key)
	expect(most_stuck < 8.0, way + ": the truck gets on, stood for %.1f s" % most_stuck)
	expect(longest < 10.0, way + ": never longer than ten seconds with nothing to read or to do, %.1f in %s" % [longest, where])
	print("%s: %.0f s, %d lines, water %.0f, longest pause %.1f s in %s" % [way, t, lines.size(), story.water, longest, where])
	story.queue_free()
	await process_frame
