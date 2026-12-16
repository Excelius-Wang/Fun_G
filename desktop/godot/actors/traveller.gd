extends Sprite3D
## Five views plus reflection. Change stance by floor distance, not wall time.
const Artist = preload("res://actors/scavenger.gd")
const STEPS := Artist.POSES
const CYCLE_METRES := Artist.CYCLE_METRES
var frames: Array[ImageTexture] = []
var can_run := false
var run_frames: Array[ImageTexture] = []
var facing := 1
var pose_dir := 1
var painter := Artist.new()
var views := 5
var stride := 0.
var idle_clock := 0.


func _ready():
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	shaded = false
	alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	pixel_size = 1. / Artist.PIXELS_PER_UNIT
	offset = Vector2(0, 26)
	for dir in views:
		for walk in [false, true]:
			for frame in STEPS:
				frames.append(painter.draw_pose(dir, frame, walk))
		if can_run:
			for frame in STEPS:
				run_frames.append(painter.draw_pose(dir, frame, true, true))
	tick(Vector2.ZERO, 0.)


func tick(motion: Vector2, dt: float, running := false):
	var step := 0
	var use_run := can_run and running and motion.length_squared() > .001
	if motion.length_squared() > .001:
		if absf(motion.x) > .02:
			facing = 1 if motion.x > 0 else -1
		if absf(motion.x) < .02:
			pose_dir = 0 if motion.y > 0 else 4
		elif absf(motion.y) < .02:
			pose_dir = 2
		else:
			pose_dir = 1 if motion.y > 0 else 3
		var cycle := Artist.RUN_CYCLE_METRES if use_run else CYCLE_METRES
		stride = fmod(stride + dt * motion.length() / cycle, 1.)
		step = STEPS + int(stride * STEPS)
	else:
		idle_clock = fmod(idle_clock + dt, 2.)
		step = int(idle_clock * STEPS / 2.)
		stride = .25
	flip_h = facing < 0
	if use_run:
		texture = run_frames[pose_dir * STEPS + int(stride * STEPS)]
	else:
		texture = frames[pose_dir * STEPS * 2 + step]
