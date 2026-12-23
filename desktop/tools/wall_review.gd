extends SceneTree
## For recording two builds with the same input. At 60 Hz the first section
## starts in the yard. The next two each start from a fixed legal position.
const Yard = preload("res://yard.gd")
var yard
var title := Label.new()
var frame := 0
var version := ""


func _initialize():
	version = OS.get_cmdline_user_args()[0]
	call_deferred("start")


func start():
	yard = Yard.new()
	yard.start_map = "greystone"
	root.add_child(yard)
	yard.set_process(false)
	for label in [yard.street, yard.scale_readout, yard.help]:
		label.hide()
	root.add_child(title)
	title.position = Vector2(30, 28)
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("ffeba9"))
	var pad = StyleBoxFlat.new()
	pad.bg_color = Color("1f1c2bee")
	pad.border_color = Color("eb9054")
	pad.border_width_left = 6
	pad.content_margin_left = 21
	pad.content_margin_right = 21
	pad.content_margin_top = 9
	pad.content_margin_bottom = 9
	title.add_theme_stylebox_override("normal", pad)
	title.add_theme_font_override("font", yard.help.get_theme_font("font"))


func _process(_delta: float) -> bool:
	if yard == null:
		return false
	frame += 1
	var m = yard.sim
	var direction := Vector2.ZERO
	var cue := "修理铺前   /   同一机位"
	if frame in [101, 241]:
		m.halt()
		m.aboard = true
		m.car = Vector2(0, 23.96) if frame == 101 else Vector2(-3, 20)
		m.angle = 0. if frame == 101 else -PI * .5
		yard.stage.reset(m)
		yard.stage.view = Vector2(0, m.car.y - 3.55)
	if frame >= 101 and frame < 241:
		cue = "沿墙停放"
		if frame >= 136 and frame < 196:
			direction = Vector2.UP
			cue = "按住 W   离开墙边"
		elif frame >= 196:
			cue = "松开 W"
	elif frame >= 241:
		cue = "车头朝墙"
		if frame >= 256 and frame < 321:
			direction = Vector2.DOWN
			cue = "按住 S   开到墙边"
		elif frame >= 321 and frame < 381:
			direction = Vector2.RIGHT
			cue = "按住 D   向右转"
		elif frame >= 381:
			cue = "松开 D"
	m.advance(direction, false, 1. / 60.)
	yard.stage.sync(m, 1. / 60., 32.)
	if not m.fits(m.car, m.angle):
		quit(3)
	if frame in [196, 381]:
		print(version, " ", frame, " ", m.car)
	title.text = version + "     " + cue
	if frame >= 426:
		print("Wall reel complete")
		quit()
	return false
