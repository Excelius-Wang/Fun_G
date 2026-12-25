extends SceneTree
## Plays the first fight by itself and takes pictures of it. Time runs in fixed steps, so every part shows the same fight.
##   -- --frames=DIR --total=N [--part=N --of=M] [--fps=30] [--every=1] [--way=tour|show|horn|long|brute|lose]
##                                                                               a film; --list says how many steps it takes
##   -- --shots=DIR --at=1.5,8,20                                                 stills at these seconds
##   -- --list                                                                    no pictures: when what happens
##   -- --lang=en                                                                 in the other language
##   -- --together                                                                both give their orders before a turn begins
##   -- --sound with godot --write-movie FILE.avi --fixed-fps 30                 no pictures, only what is heard
const Fight = preload("res://battle/fight.gd")
## What is ordered, a turn at a time: Mina, then Cal, as "act", or for a weapon "act on whom", the cannon as "plain" or "pierce".
const WAYS := {
	"tour": [["pierce big", "burst small_0"], ["guard", "plain big"]],                             # the shortest without harm
	"show": [["pierce big", "burst small_0"], ["guard", "swerve"], ["ring", "plain big"]],          # both rounds, the fan, a ram dodged, the horn
	"horn": [["ring", "plain big"], ["burst small_0", "guard"]],
	"long": [["plain small_0", "swerve"], ["mend", "swerve"], ["ring", "burst small_1"], ["burst big", "plain big"]],   # a bit of everything
	"brute": [["guard", "plain big"], ["burst small_0", "swerve"], ["mend", "plain big"], ["burst big", "pierce big"]],
	"crab": [["pierce big", "burst small_0"], ["guard", "guard"], ["ring", "plain big"]],           # all the big crab does: a hit behind its door, a ram, the horn, the end
	"lose": [["mend", "swerve"], ["guard", "plain small_1"], ["ring", "swerve"]],
}
var fight: Fight
var plan: Array = []
var wait := 0.0
var said := ""


func option(key: String, fallback := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a == "--" + key:
			return "yes"
		if a.begins_with("--" + key + "="):
			return a.split("=", true, 1)[1]
	return fallback


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	seed(20261224)
	TranslationServer.set_locale(option("lang", "zh_CN"))
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(1280, 720)
	plan = WAYS[option("way", "tour")].duplicate(true)
	fight = Fight.new()
	fight.live = false
	fight.heard = option("sound") != ""
	fight.brief = option("brief") != ""
	fight.board.together = option("together") != ""
	var before := Time.get_ticks_msec()
	root.add_child(fight)
	print("BUILT in ", Time.get_ticks_msec() - before, " ms")
	if fight.heard:
		for v: SubViewport in [fight.field.buffer] + fight.field.chain.values():
			v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var fps := float(option("fps", "30"))
	var dt := 1.0 / fps
	var out := option("frames", option("shots"))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	var marks: Array = Array(option("at").split(",", false)).map(func(t: String) -> int: return roundi(float(t) * fps))
	var of := int(option("of", "1"))
	var secs := float(option("secs", "0"))
	var fresh := true
	var n := 0
	var tail := roundi(1.6 * fps)
	var total := int(option("total", "0"))
	while tail > 0 and n < 200 * fps and (secs == 0.0 or n < secs * fps):
		_hand(dt)
		fight.advance(dt)
		if fight.board.pad_kind != "":
			tail -= 1
		var what := "%s %s %s" % [fight.board.asking, fight.board.actor, fight.board.line.get("key", "")]
		if what != said:
			said = what
			print("%6.2f  %s" % [n * dt, what])
		var wanted := n in marks if option("shots") != "" else option("frames") != "" and n % int(option("every", "1")) == 0 and n * of / maxi(total, 1) == int(option("part", "0"))
		if wanted:
			for i in (3 if fresh or option("one") == "" and option("shots") != "" else 1):   # glow and focus lag a frame or two behind
				await RenderingServer.frame_post_draw
			fresh = false
			root.get_texture().get_image().save_png(out.path_join("%05d.png" % n))
		elif option("sound") != "":
			await process_frame
		n += 1
	print("STEPS ", n, " overflow ", fight.board.overflow)
	quit()


## Presses the keys a player would, at a player's pace.
func _hand(dt: float) -> void:
	var b = fight.board
	wait -= dt
	if wait > 0.0:
		return
	if not b.line.is_empty():
		if b.typed >= tr(b.line.key).length() + 26:
			fight.press("ok")
			wait = 0.2
	elif b.asking != "":
		if b.asked < 0.7:
			return
		if plan.is_empty():
			plan.append(["guard", "swerve"])
		var goal: PackedStringArray = String(plan[0][0 if b.asking == "mina" else 1]).split(" ")
		var load := goal[0] if goal[0] in ["plain", "pierce"] else ""
		var row: int = b.ROWS[b.asking].find("shell" if load != "" else goal[0])
		wait = 0.40
		if b.aiming:
			if b.target == goal[1] or b.act() == "burst" and goal[1] in b.told.hits:
				_give(b)
			else:
				fight.press("left" if b.targets().find(goal[1]) < b.targets().find(b.target) else "right")
		elif mini(b.index, 2) != mini(row, 2):
			fight.press("down" if mini(row, 2) > mini(b.index, 2) else "up")
		elif b.index != row:
			fight.press("right" if row > b.index else "left")
		elif load != "" and b.load != load:
			fight.press("right" if load == "pierce" else "left")
		elif b.asked > 1.5:
			wait = 0.45
			if b.targets().size() > 1:
				fight.press("ok")
			else:
				_give(b)


func _give(b) -> void:
	var who: String = b.asking
	fight.press("ok")
	if who == "cal":
		plan.pop_front()
	wait = 0.3
