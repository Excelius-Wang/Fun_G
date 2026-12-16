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
	yard.sim.person=Vector2(-5.94,1.32)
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


var ix:=0
var start_frame:=0
var still:=0
var total_stops:=0
var schedule=[
	[KEY_D,-.90,"D    从修车铺出发"],
	[KEY_W,-4.75,"W    穿过水塔下的小巷"],
	[KEY_D,5.40,"D    绕到面摊背后"],
	[KEY_S,-2.90,"S    从旧电线杆旁经过"],
	[KEY_D,8.91,"D    到钟楼台阶下"],
	[KEY_S,1.10,"S    回到街边"],
	[KEY_D,16.38,"D    走到配水站"]
]
func _process(_dt:float)->bool:
	if not yard:return false
	var p:Vector2=yard.sim.person
	if frame==0:print("starting at ",p)
	if frame in [19,94,167,216,266,307,360,407,430]:
		shot(frame)
	if frame<28:title.text="灰石镇    /    从面摊后面走"
	elif ix>=schedule.size():
		title.text="配水站"
		hold([])
		if frame>start_frame+36:
			print("finish ",p," stuck frames ",total_stops," safe=",safe," local=",yard.locals.nearby(yard.sim))
			quit(0 if safe and total_stops==0 and yard.locals.nearby(yard.sim)=="station" else 1)
	else:
		var action=schedule[ix]
		var key:int=action[0]
		var at:float=p.x if key==KEY_D else p.y
		if (at<=action[1] if key==KEY_W else at>=action[1]):
			print("segment ",ix," end ",p," frame ",frame)
			hold([])
			ix+=1
			start_frame=frame
			still=0
		else:
			hold([key,KEY_SHIFT])
			title.text=action[2]
			if last.distance_to(p)<.0002 and frame>start_frame+2 and frame>29:
				still+=1
				total_stops+=1
			if still>4:
				print("STUCK ",p," phase=",ix," n=",frame)
				quit(1)
	safe=safe and yard.sim.safe_on_foot(p)
	last=p
	frame+=1
	return false

func shot(i:int):
	await RenderingServer.frame_post_draw
	yard.buffer.get_texture().get_image().save_png(out+"/p%d.png"%i)
