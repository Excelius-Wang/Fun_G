extends SceneTree
const Yard=preload("res://yard.gd")
const House=preload("res://house.gd")
var yard
var stage
var cam:Camera3D
var room=House.new()
var street=[]
var cut:ShaderMaterial
var fx:ShaderMaterial
var pose:Vector3=Vector3(17.6,0.,15.73)
var dest:=OS.get_cmdline_user_args()[0]
var avatar
var base:Node3D
var shade
var env=Environment.new()
var sun:DirectionalLight3D
func _initialize():call_deferred("setup")
func setup():
	yard=Yard.new()
	yard.save_folder=""
	root.add_child(yard)
	yard.show_hud=false
	yard.set_process(false)
	stage=yard.stage
	cam=stage.cam
	avatar=stage.walker
	yard.sim.car=Vector2(14.20,19.62)
	yard.sim.person=Vector2(17.6,16.94)
	stage.sync(yard.sim,0.,32.)
	for node in stage.get_children():
		if node is DirectionalLight3D:
			sun=node
			sun.look_at(Vector3(.84,-1.28,-.51))
		elif node is Node3D and node!=cam and node!=avatar and node.visible:
			street.append(node)
	for child in cam.get_children():
		if child is Node3D:street.append(child)
	for material in stage.cover:
		material.set_shader_parameter("sight",Vector4(0,100,0,0))
	stage.add_child(room)
	room.position=pose
	room.build()
	cut=room.front.material_override
	var shadow=preload("res://world/parts.gd").new()
	shadow.tube(0.,0.,0.,.291,.023,"312332",Vector3.UP,12)
	shade=shadow.bake(stage,"Boot shadow")
	shade.scale.z=.61
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("15131e")
	cam.environment=env
	var pane=MeshInstance3D.new()
	var quad=QuadMesh.new()
	quad.size=Vector2(2,2)
	pane.mesh=quad
	fx=ShaderMaterial.new()
	fx.shader=load("res://shaders/afterglow.gdshader")
	pane.extra_cull_margin=180
	pane.material_override=fx
	pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cam.add_child(pane)
	pane.position.z=-.6
	fx.set_shader_parameter("opening",.73)
	fx.set_shader_parameter("slide",-.84)
	fx.set_shader_parameter("ink_amount",.46)
	fx.set_shader_parameter("gleam",.31)
	stage.road.set_shader_parameter("feet",Vector2(-80.,-80.))
	avatar.pose_dir=1
	avatar.tick(Vector2.ZERO,0.)
	for i in 6:await process_frame
	var data=OS.get_cmdline_user_args()
	if "film" in data:
		await record()
	else:
		for shot in [["door",20.,false,false,0.,1.28],["open",30.,true,false,.85,-1.63],["street",16.,true,false,.85,-1.63],["inside",16.,true,true,.85,-1.63],["drawer",16.,true,true,1.54,-1.32]]:
			scene(shot[1],shot[2],shot[3],shot[4],shot[5])
			room.chest_lid.rotation.x=-1.26 if shot[0]=="drawer" else 0.
			for i in 4:await process_frame
			await RenderingServer.frame_post_draw
			var im=yard.buffer.get_texture().get_image()
			im.save_png(dest.path_join(shot[0]+".png"))
			print("saved ",shot[0])
	quit()
func scene(span,opened,exclusive,x,z):
	for c in street:c.visible=not exclusive
	room.front.visible=not opened
	room.inside.visible=opened
	room.chest_lid.visible=opened
	fx.set_shader_parameter("isolate",float(exclusive))
	fx.set_shader_parameter("indoors",float(opened))
	cam.size=span
	cam.position=pose+Vector3(0,1.42,-1.92 if opened else -.38)+cam.basis.z*36.
	avatar.position=pose+Vector3(x,.24 if opened else .06,z)+cam.basis.z*.87
	shade.position=pose+Vector3(x,.26 if opened else .027,z)

func ramp(lo,hi,i):return clampf((i-lo)/float(hi-lo),0.,1.)
func room_frame(n:int,isolated:bool):
	var k1=ramp(16,54,n)
	var k2=ramp(62,92,n)
	var k3=ramp(94,126,n)
	var k4=ramp(178,210,n)
	var k5=ramp(212,242,n)
	var k6=ramp(251,302,n)
	var x=1.523*(k3-k4)
	var z=2.16-1.8*k1-1.55*(k2-k5)+1.8*k6
	var foot=Vector2(x,z)
	var blend=smoothstep(46.,87.,n)*(1.-smoothstep(220.,259.,n))
	var open=n>=58 and n<246
	var visibility=smoothstep(46.,60.,n)*(1.-smoothstep(245.,258.,n))
	var pull=(1. if open else 0.) if isolated else blend
	var cover=0.
	if isolated:
		cover=maxf(smoothstep(47.,57.,n)*(1.-smoothstep(58.,68.,n)),smoothstep(235.,245.,n)*(1.-smoothstep(246.,256.,n)))
	var h=smoothstep(51.,72.,n)*(1.-smoothstep(232.,253.,n))
	scene(lerpf(20.,16.,pull),open,isolated and open,x,z)
	cam.position=pose+Vector3(0,1.42,lerpf(-.38,-1.92,pull))+cam.basis.z*36.
	cam.position.x=snappedf(cam.position.x,cam.size/960.)
	if not isolated:
		room.front.visible=visibility<1.
		room.inside.visible=visibility>.0
		room.chest_lid.visible=room.inside.visible
		cut.set_shader_parameter("dissolve",visibility)
	else:cut.set_shader_parameter("dissolve",0.)
	fx.set_shader_parameter("curtain",cover)
	fx.set_shader_parameter("indoors",pull)
	avatar.position.y=pose.y+.055+.213*h+cam.basis.z.y*.87
	shade.position.y=pose.y+.029+.216*h
	room.chest_lid.rotation.x=-1.32*smoothstep(135.,149.,n)
	stage.road.set_shader_parameter("clock",n/60.)
	return foot
func record():
	for kind in ["cut","peel"]:
		var last=Vector2(0.,2.16)
		avatar.pose_dir=4
		avatar.facing=1
		avatar.idle_clock=0.
		var fp=FileAccess.open(dest.path_join(kind+".rgb"),FileAccess.WRITE)
		for n in 314:
			var ft:Vector2=room_frame(n,kind=="cut")
			avatar.tick((ft-last)*60.,1./60.)
			last=ft
			await process_frame
			await RenderingServer.frame_post_draw
			var im=yard.buffer.get_texture().get_image()
			if n in [25,66,112,165,240]:im.save_png(dest.path_join(kind+str(n)+".png"))
			im.convert(Image.FORMAT_RGB8)
			fp.store_buffer(im.get_data())
		fp.close()
		print("render ",kind)
