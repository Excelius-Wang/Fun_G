extends SceneTree
const Yard = preload("res://yard.gd")
var yard
var stage
var camera: Camera3D
var sun: DirectionalLight3D
var dest:=OS.get_cmdline_user_args()[0]

func _initialize():
	call_deferred("start")

func snapshot(title: String):
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	var im=yard.buffer.get_texture().get_image()
	im.save_png(dest.path_join(title+".png"))
	print("wrote ",title)

func pose(yaw: float,pitch:float,span:float,x:float,z:float,height:float):
	camera.rotation_degrees=Vector3(-pitch,yaw,0.)
	camera.size=span
	camera.position=Vector3(x,height,z)+camera.basis.z*36.
	var m=yard.sim
	stage.walker.position=Vector3(m.person.x,.05,m.person.y)+camera.basis.z*.87
	yard.locals.tick(0,m,"","none",camera,stage.road)
	for material in stage.cover:
		material.set_shader_parameter("sight",Vector4(0,100,0,0))

func start():
	yard=Yard.new()
	yard.save_folder=""
	root.add_child(yard)
	yard.show_hud=false
	stage=yard.stage
	camera=stage.cam
	for c in stage.get_children():
		if c is DirectionalLight3D:sun=c
	for i in 1:await process_frame
	yard.set_process(false)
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
	sun.look_at(Vector3(.83,-.69,-.53))
	mat.set_shader_parameter("opening",.78)
	mat.set_shader_parameter("slide",-.84)
	var m=yard.sim
	var dt=1./60.
	m.person = Vector2(-5.96,3.58)
	pose(26.,35.,29.4,-.68,1.16,2.6)
	var orig=camera.position
	var c=0.
	var pp=960./29.4
	for n in 720:
		if n==309 and not m.switch_seat():
			print("boarding failed")
			quit(1)
			return
		var moving=(n>=179 and n<244) or (n>=345 and n<607)
		m.advance(Vector2.RIGHT if moving else Vector2.ZERO,false,dt,m.aboard)
		c=lerpf(c,maxf(0.,m.car.x-1.46),1.-exp(-4.*dt))
		stage.sync(m,dt,pp)
		var dusk=smoothstep(65.,342.,float(n))
		var lamp=smoothstep(258.,280.,float(n))
		mat.set_shader_parameter("dusk",dusk)
		mat.set_shader_parameter("lantern",lamp)
		stage.horizon.states[0].set_shader_parameter("dusk",dusk)
		yard.locals.tick(dt,m,"","lamp" if n>=258 else "none",camera,stage.road)
		var translate=Vector3.RIGHT*c
		var right=camera.basis.x
		var up=camera.basis.y
		camera.position=orig+right*snappedf(translate.dot(right),1./pp)+up*snappedf(translate.dot(up),1./pp)
		for i in stage.horizon.planes.size():
			var plane=stage.horizon.planes[i]
			plane.position.x=-snappedf(c*stage.horizon.SCROLL[i],1./pp)
			plane.position.y=2.5
		for material in stage.cover:
			material.set_shader_parameter("sight",Vector4(0,100,0,0))
		var t=float(n)/60.
		var curtain=smoothstep(.8,4.35,t)*(1.-smoothstep(7.9,13.7,t)*.7)
		mat.set_shader_parameter("slide",-2.25+t*.34-.11*c)
		mat.set_shader_parameter("opening",curtain)
		if n in [12,230,295,407,620]:
			await RenderingServer.frame_post_draw
			yard.buffer.get_texture().get_image().save_png(dest.path_join("move%d.png"%n))
		await process_frame
	print("angle demo complete ",m.car)
	quit()
