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
	for i in 32:await process_frame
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
	pose(26.,35.,29.4,-.68,1.16,2.6)
	await snapshot("noon")
	mat.set_shader_parameter("dusk",1.)
	stage.horizon.states[0].set_shader_parameter("dusk",1.)
	await snapshot("unlit")
	mat.set_shader_parameter("lantern",1.)
	yard.locals.tick(0,yard.sim,"","lamp",camera,stage.road)
	await snapshot("last")
	pose(26.,35.,13.1,4.55,.48,1.56)
	yard.locals.tick(0,yard.sim,"","lamp",camera,stage.road)
	await snapshot("food")
	mat.set_shader_parameter("dusk",0.)
	stage.horizon.states[0].set_shader_parameter("dusk",0.)
	await snapshot("booth")
	pose(26.,35.,29.4,-.68,.28,3.63)
	await snapshot("space")
	pose(26.,35.,29.4,-.68,1.16,2.6)
	mat.set_shader_parameter("amber",0.)
	await snapshot("flat")
	mat.set_shader_parameter("amber",1.)
	pose(26.,35.,29.4,-.68,1.16,2.6)
	mat.set_shader_parameter("lantern",0.)
	mat.set_shader_parameter("dusk",.42)
	await snapshot("half")
	pose(26.,35.,29.4,8.4,1.14,2.65)
	await snapshot("next")
	quit()
