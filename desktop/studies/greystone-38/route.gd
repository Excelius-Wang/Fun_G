extends SceneTree
## Fixed-input comparison. Both builds use the same unmodified travel rules.
const Yard = preload("res://yard.gd")
const DT := 1. / 60.
const STILLS := {
	0: "street",
	124: "garage",
	191: "run",
	426: "puddle",
	503: "crossing",
	702: "station",
	807: "turn",
	942: "alley"
}
var yard
var out: String
var movie: FileAccess
var trace: FileAccess
var passed := true
var wet := false
var crossed := false
var walked := false
var station := false


func _initialize():
	call_deferred("start")


func start():
	var args := OS.get_cmdline_user_args()
	out = args[0]
	yard = Yard.new()
	yard.save_folder = ""
	root.add_child(yard)
	yard.set_process(false)
	yard.show_hud = false
	yard.sim.person = Vector2(-2.11, 3.58)
	yard.stage.reset(yard.sim)
	var test_only := DisplayServer.get_name() == "headless"
	var film := args.has("film")
	if film:
		movie = FileAccess.open(out.path_join("frames.rgb"), FileAccess.WRITE)
		if not movie:
			quit(2)
			return
	trace = FileAccess.open(out.path_join("path.txt"), FileAccess.WRITE)
	if not test_only:
		for i in 6:
			await process_frame
	for i in 960:
		step_route(i)
		if not passed:
			break
		if test_only:
			continue
		if i in STILLS or film:
			await process_frame
			await RenderingServer.frame_post_draw
			var shot: Image = yard.buffer.get_texture().get_image()
			if i in STILLS:
				passed = passed and shot.save_png(out.path_join(STILLS[i] + ".png")) == OK
			if film:
				shot.convert(Image.FORMAT_RGB8)
				movie.store_buffer(shot.get_data())
	if film:
		movie.close()
	trace.close()
	var alley: bool = absf(yard.sim.car.x - 10.5) < .21 and yard.sim.car.y > 11.5
	passed = passed and wet and walked and crossed and yard.sim.aboard and station and alley
	print(
		"38 degree route ok=",
		passed,
		" walk=",
		walked,
		" wet=",
		wet,
		" crossing=",
		crossed,
		" station=",
		station,
		" alley=",
		alley
	)
	quit(0 if passed else 1)


func step_route(i: int):
	var m = yard.sim
	var motion := Vector2.ZERO
	var shift := false
	if i >= 30 and i < 73 and m.person.y > 1.30:
		motion = Vector2.UP
	if i >= 73 and i < 145 and m.person.x > -6.:
		motion = Vector2.LEFT
	if i == 152:
		walked = yard.locals.nearby(m) == "garage"
	if i >= 163 and i < 248 and m.person.x < 1.46:
		motion = Vector2.RIGHT
		shift = true
	if i == 253 or i == 558:
		m.switch_seat()
	if i >= 280 and i < 552 and m.car.x < 16.12:
		motion = Vector2.RIGHT
		shift = m.car.x < 9.92
	if i >= 567 and i < 619 and m.person.x < 18.91:
		motion = Vector2.RIGHT
	if i >= 619 and i < 695 and m.person.y > 1.30:
		motion = Vector2.UP
	if i == 702:
		station = yard.locals.nearby(m) == "station"
	if i >= 720 and i < 755 and m.person.y < 3.12:
		motion = Vector2.DOWN
	if i == 760:
		m.switch_seat()
	if i >= 778 and i < 850 and m.car.x > 10.54:
		motion = Vector2.LEFT
	if i >= 852 and m.car.y < 12.8:
		motion = Vector2.DOWN
	m.advance(motion, false, DT, shift)
	wet = wet or (m.aboard and m.wet(m.car))
	crossed = crossed or (m.aboard and m.car.x > 10.5)
	var cam: Camera3D = yard.stage.cam
	yard.stage.sync(m, DT, yard.buffer.size.x / cam.size)
	yard.locals.tick(DT, m, "", yard.order.supper, cam, yard.stage.road)
	var at := Vector3(0, 0, 3.12)
	var east := cam.unproject_position(at + Vector3.RIGHT * 8.) - cam.unproject_position(at)
	var south := cam.unproject_position(at + Vector3.BACK * 8.) - cam.unproject_position(at)
	passed = (
		cam.projection == Camera3D.PROJECTION_ORTHOGONAL
		and cam.global_rotation_degrees.is_equal_approx(Vector3(-38, 0, 0))
		and is_equal_approx(cam.size, 30.)
		and absf(east.y) < .001
		and east.x > 0.
		and absf(south.x) < .001
		and south.y > 0.
		and m.fits(m.car, m.angle)
		and (m.aboard or m.safe_on_foot(m.person))
	)
	var state := str(
		i, " ", m.person, " ", m.car, " ", m.angle, " ", m.aboard, " ", cam.global_transform
	)
	trace.store_line(state)
	if i in STILLS or not passed or i in [152, 253, 558, 719, 760, 850, 959]:
		print(state)
