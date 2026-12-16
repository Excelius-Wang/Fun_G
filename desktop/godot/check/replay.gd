extends RefCounted
## All drives use ordinary directional commands and the same collision checks as play.
const SHOTS = {
	19: "fine",
	38: "yard",
	83: "walk",
	135: "foot",
	208: "water",
	253: "corner",
	346: "alley",
	389: "reverse",
	555: "shops",
	664: "clinic",
	681: "pivot",
	860: "south",
	985: "mail",
	1049: "wall",
	1066: "peel",
	1098: "escape",
	1279: "waterworks",
	1350: "hud"
}
const FINAL := 1364
const WARMUP := 120
var frame := 0
var output := ""
var mode := ""
var wet_seen := false
var drove_back := false
var turned := false
var passed_south := false
var met_wall := false
var left_wall := false
var wall_x := 0.
var safe := true
var perf := PackedFloat64Array()
var old_usec := 0


func _init():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--proof="):
			mode = "proof"
			output = arg.trim_prefix("--proof=")
			DirAccess.make_dir_recursive_absolute(output)
		elif arg in ["--tour", "--bench", "--bench-fine"]:
			mode = arg.trim_prefix("--")


func drive(yard) -> Vector2:
	frame += 1
	var m = yard.sim
	if frame == 1:
		yard.resolution(mode != "bench")
	if mode == "proof":
		if frame in [26, 45]:
			yard.resolution(frame == 45)
		yard.show_hud = frame >= 1334
	if mode.begins_with("bench"):
		var now := Time.get_ticks_usec()
		if frame > WARMUP:
			perf.append((now - old_usec) / 1000.)
		old_usec = now
	var direction := Vector2.ZERO
	if frame >= 44 and frame < 89:
		direction = Vector2.LEFT
	if frame >= 94 and frame < 139:
		direction = Vector2.RIGHT
	if frame in [150, 1308]:
		m.switch_seat()
	if frame >= 163 and frame < 260 and m.car.x < 10.45:
		direction = Vector2.RIGHT
	if frame >= 264 and frame < 355 and m.car.y < 13.10:
		direction = Vector2.DOWN
	if frame >= 363 and frame < 402 and m.car.y > 10.15:
		direction = Vector2.UP
	if frame >= 405 and frame < 515 and m.car.y < 20.:
		direction = Vector2.DOWN
	if frame >= 519 and frame < 673:
		direction = Vector2.LEFT
	if frame >= 673 and frame < 995 and m.car.x < 25.:
		direction = Vector2.RIGHT
	if frame >= 997 and frame < 1052:
		direction = Vector2.DOWN
	if frame >= 1056 and frame < 1088:
		direction = Vector2.RIGHT
	if frame >= 1101 and frame < 1304 and m.car.y > 3.1:
		direction = Vector2.UP
	if frame >= 1318 and frame < 1344:
		direction = Vector2.LEFT
	return direction


func braking() -> bool:
	return frame in [261, 515, 995, 1304]


func check(yard):
	var tree: SceneTree = yard.get_tree()
	for a in yard.stage.wakes:
		if a.w > 0.:
			wet_seen = true
	var m = yard.sim
	if frame > 363 and frame < 402 and m.backing and m.car.y < 12.:
		drove_back = true
	if m.car.y > 19.5:
		passed_south = true
	if frame > 687 and frame < 734 and m.forward().x > .99 and m.motion.x > 0.:
		turned = true
	if frame >= 997 and frame <= 1051 and m.blocked and m.car.y > 22.7:
		met_wall = true
		wall_x = m.car.x
	if frame == 1098:
		left_wall = met_wall and m.car.x > wall_x + .5 and m.forward().x > .99
	safe = safe and m.fits(m.car, m.angle)
	if mode == "proof" and frame in SHOTS:
		var title: String = SHOTS[frame]
		await RenderingServer.frame_post_draw
		var shot: Image = (
			yard.get_viewport().get_texture().get_image()
			if title == "hud"
			else yard.buffer.get_texture().get_image()
		)
		if shot.save_png(output + "/" + title + ".png") != OK:
			tree.quit(2)
			return
		print(
			"proof ",
			title,
			" ",
			shot.get_size(),
			" car=",
			m.car,
			" person=",
			m.person,
			" backing=",
			m.backing
		)
	if frame != FINAL:
		return
	var ok: bool = (
		wet_seen
		and drove_back
		and turned
		and passed_south
		and left_wall
		and safe
		and not m.aboard
		and m.car.x >= 24.8
		and m.car.y < 3.25
	)
	if not perf.is_empty():
		perf.sort()
		var slow := 0
		for sample in perf:
			if sample > 1000. / 60.:
				slow += 1
		print(
			"bench ",
			yard.buffer.size,
			" output=",
			yard.get_viewport().get_texture().get_image().get_size(),
			" intervals_ms p50=",
			perf[ceili(.5 * perf.size()) - 1],
			" p95=",
			perf[ceili(.95 * perf.size()) - 1],
			" max=",
			perf[-1],
			" over_60fps_budget=",
			slow,
			" n=",
			perf.size(),
			" draw_calls_end=",
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			" gpu_mb_end=",
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.
		)
	print(
		"checked ",
		mode,
		" ok=",
		ok,
		" wake=",
		wet_seen,
		" alley=",
		drove_back,
		" south=",
		passed_south,
		" turn=",
		turned,
		" wall=",
		left_wall,
		" safe=",
		safe,
		" position=",
		m.car
	)
	tree.quit(0 if ok else 3)
