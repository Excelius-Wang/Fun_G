extends Node
const Stage = preload("res://world/stage.gd")
const Travel = preload("res://actors/travel.gd")
const Map = preload("res://world/streets.gd")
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
	buffer.size = Vector2i(960, 540)
	buffer.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(buffer)
	buffer.add_child(stage)
	monitor.texture = buffer.get_texture()
	monitor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	monitor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	monitor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(monitor)
	var face := SystemFont.new()
	face.font_names = PackedStringArray(["PingFang SC", "Microsoft YaHei", "Noto Sans CJK SC"])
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
	stage.reset(sim)
	stage.sync(sim, 0, buffer.size.x / stage.cam.size)
	show_hud = replay.mode.is_empty()


func _unhandled_key_input(e: InputEvent):
	if not e.pressed or e.echo:
		return
	match e.physical_keycode:
		KEY_ESCAPE:
			get_tree().quit()
		KEY_E:
			sim.switch_seat()
			note = ""
		KEY_SPACE:
			if not sim.aboard:
				var place := Map.place(sim.person)
				if not place.is_empty():
					note = place[1] if note.is_empty() else ""
		KEY_H:
			show_hud = not show_hud
		KEY_T:
			stage.horizon.set_flood(not stage.horizon.flooded)
			scale_readout.text = "远景预览    /    " + ("回潮" if stage.horizon.flooded else "退水")
			transient = 1.7
		KEY_TAB:
			resolution(not at_high_res)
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
	buffer.size = Vector2i(960, 540) if high else Vector2i(640, 360)
	transient = 1.7
	scale_readout.text = "灰石镇    /    %d × %d" % [buffer.size.x, buffer.size.y]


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
	sim.advance(
		direction, braking, d, replay.mode.is_empty() and Input.is_physical_key_pressed(KEY_SHIFT)
	)
	stage.sync(sim, d, buffer.size.x / stage.cam.size)
	transient -= d
	help.visible = show_hud
	street.visible = show_hud
	var focus := sim.car if sim.aboard else sim.person
	var area := "北岸公路"
	if focus.y > 16.:
		area = "南街"
	elif focus.y > 7.0:
		if absf(focus.x - Map.GAP) < 2.:
			area = "盐工巷"
		else:
			area = "西街口" if focus.x < 0 else "东街口"
	elif focus.x < -24.:
		area = "西口客栈"
	elif focus.x > 25.:
		area = "货站路"
	elif focus.x > 13.:
		area = "配水站"
	elif focus.x < -11.:
		area = "拆车行"
	elif focus.x < 2.:
		area = "修理铺"
	street.text = "灰石镇    /    " + area
	scale_readout.visible = show_hud and transient > 0
	if sim.aboard:
		var cue := "按方向行驶" if not sim.backing else "窄处倒行"
		if sim.blocked:
			cue = "前方受阻，按侧向或反向离开"
		help.text = "%s     Shift  慢行     T  水位预览     空格  停车     E  下车     R  复位     H  隐藏" % cue
	else:
		var place := Map.place(sim.person)
		var prompt := "E  上车" if sim.near() else "靠近店铺查看"
		if not place.is_empty():
			street.text = "灰石镇    /    " + place[0]
			prompt = "空格  查看" + ("     E  上车" if sim.near() else "")
		if place.is_empty() or sim.walking.length_squared() > .01:
			note = ""
		help.text = (
			"W A S D  行走     %s     Shift  快走     T  水位预览     2  南墙试车     Tab  画面精度     R  复位     H  隐藏"
			% prompt
		)
		if not note.is_empty():
			help.text = note + "      空格  收起"
	if not replay.mode.is_empty():
		replay.check(self)
