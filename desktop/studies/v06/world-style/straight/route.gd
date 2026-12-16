extends SceneTree
## Inject keyboard events through Godot's input queue. The live Yard scene
## owns steering, collisions, the camera and every physics update.
const Yard = preload("res://yard.gd")
var yard
var title = Label.new()
var version: String
var frame := 0
var keys := []
var stalls := 0
var safe := true
var reached := 0
var out: String
var last := Vector2.ZERO


func _initialize():
	var args := OS.get_cmdline_user_args()
	version = args[0]
	out = args[1] if args.size() > 1 else ""
	if not out.is_empty():
		DirAccess.make_dir_recursive_absolute(out)
	call_deferred("start")


func start():
	yard = Yard.new()
	yard.save_folder=""
	root.add_child(yard)
	yard.show_hud = false
	root.add_child(title)
	title.position = Vector2(40, 944)
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color("ffeba9"))
	var pad := StyleBoxFlat.new()
	pad.bg_color = Color("1f1c2bee")
	pad.border_color = Color("eb9054")
	pad.border_width_left = 6
	pad.content_margin_left = 18
	pad.content_margin_right = 18
	pad.content_margin_top = 9
	pad.content_margin_bottom = 9
	title.add_theme_stylebox_override("normal", pad)
	title.add_theme_font_override("font", yard.help.get_theme_font("font"))


	var stage=yard.stage
	var camera=stage.cam
	print("Camera ",camera.rotation_degrees," span ",camera.size)
	var ref=Vector3(-6.,0,3.12)
	for axis in [Vector3.RIGHT,Vector3.BACK]:
		print("axis ",axis," maps ",camera.unproject_position(ref+8.*axis)-camera.unproject_position(ref))
	if version=="study":
		var quad:=QuadMesh.new()
		quad.size=Vector2(2,2)
		var fx:=MeshInstance3D.new()
		fx.mesh=quad
		fx.extra_cull_margin=180
		var mat:=ShaderMaterial.new()
		mat.shader=load("res://shaders/afterglow.gdshader")
		fx.material_override=mat
		fx.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		camera.add_child(fx)
		fx.position.z=-.6
		for c in stage.get_children():
			if c is DirectionalLight3D:c.look_at(Vector3(.83,-.69,-.53))
		mat.set_shader_parameter("opening",.78)
		mat.set_shader_parameter("slide",-.84)
	yard.sim.person=Vector2(-8.02,3.58)
	yard.stage.reset(yard.sim)

func send(code: int, on: bool):
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = on
	Input.parse_input_event(event)


func hold(next: Array):
	for k in keys:
		if not k in next:
			send(k, false)
	for k in next:
		if not k in keys or not Input.is_physical_key_pressed(k):
			send(k, true)
	keys = next
	Input.flush_buffered_events()


func park(p: Vector2, yaw: float):
	hold([])
	yard.sim = Yard.Travel.new()
	var m = yard.sim
	m.aboard = true
	m.car = p
	m.angle = yaw
	yard.stage.reset(m)
	yard.stage.view = Vector2(signf(p.x) * maxf(0., absf(p.x) - 3.3), p.y - 3.55)


var startz:=0.
var fdrift:=0.
var cdrift:=0.
var problem:=0
var aboard_ok:=false
var east_ok:=false
var through_ok:=false
func _process(_dt:float)->bool:
	if not yard:return false
	var m=yard.sim
	var seq=[]
	var note="正向俯视     /     灰石镇"
	if frame<34: startz=m.person.y
	elif frame<92:
		seq=[KEY_D]
		note="D    向右走"
	elif frame<122:
		seq=[KEY_D,KEY_SHIFT]
		note="Shift + D    向右跑"
	elif frame<154:
		if frame==138:seq=[KEY_E]
		note="E    上车"
	elif frame<216:
		seq=[KEY_D]
		note="D    沿主街向右"
	elif frame<345:
		seq=[KEY_S]
		note="S    向下进巷"
	elif frame<412:
		seq=[KEY_D]
		note="D    出巷右转"
	else:note="松开方向键    停车"
	if frame<123:fdrift=maxf(fdrift,absf(m.person.y-startz))
	if frame==154:aboard_ok=m.aboard
	if frame>=154 and frame<=216:cdrift=maxf(cdrift,absf(m.car.y-3.12))
	if frame==345:through_ok=m.car.y>17.
	if frame==412:east_ok=m.car.x>15.
	if m.blocked:problem+=1
	if m.aboard:safe=safe and m.fits(m.car,m.angle)
	else:safe=safe and m.safe_on_foot(m.person)
	if frame in [34,92,122,154,216,243,273,345,374,412]:
		print("frame ",frame," foot ",m.person," car ",m.car," angle ",m.angle," aboard ",m.aboard)
		shot(frame)
	hold(seq)
	title.text=note
	frame+=1
	if frame==447:
		print("max drift walk ",fdrift," car ",cdrift," blocked ",problem," legal ",safe," boarded ",aboard_ok," passed alley ",through_ok," exit ",east_ok)
		quit(0 if safe and aboard_ok and through_ok and east_ok and problem==0 and fdrift<.0001 and cdrift<.0001 else 1)
	return false

func shot(i:int):
	await RenderingServer.frame_post_draw
	yard.buffer.get_texture().get_image().save_png(out+"/frame%d.png"%i)
