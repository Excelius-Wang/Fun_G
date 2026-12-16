extends SceneTree
const Parts=preload("res://world/parts.gd")
const Ink=preload("res://art/ink.gd")
const Actor=preload("res://actors/traveller.gd")
const Map=preload("res://world/streets.gd")
const DARK="212939"
const INK="394354"
const TIN="5d9c95"
const SHELL="e3d4a8"
const WINE="893a39"
const RUST="b64e30"
const LIGHT="ffcf61"
const SNOW="e2f3fb"
var vp:=SubViewport.new()
var rig:Node3D
var cam:Camera3D
var sun:DirectionalLight3D
var g=Parts.new()
var rng=RandomNumberGenerator.new()
var white:=false
var dry:=false
var coast:=false
var dest=OS.get_cmdline_user_args()[0]
var m:ShaderMaterial
var driver:=Vector2(-2.11,3.58)
var hauler:=Vector2(1.46,3.12)
var local:=Vector2(5.95,1.14)
var npcs:Array=[]
var banner
var day=0
func _initialize():call_deferred("begin")

func begin():
	vp.size=Vector2i(960,540)
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var opts=OS.get_cmdline_user_args()
	if "forest" in opts:await site("forest")
	if "frost" in opts:await site("frost")
	if "flats" in opts:await site("flats")
	if "coast" in opts:await site("coast")
	quit()

func rnd(a,b):return rng.randf_range(a,b)
func choose(c):return c[rng.randi()%c.size()]
func photo(label:String):
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	var im=vp.get_texture().get_image()
	im.save_png(dest.path_join(label+".png"))
	print("Saved ",label)

func site(area:String):
	if rig:
		rig.queue_free()
		await process_frame
	rig=Node3D.new()
	vp.add_child(rig)
	npcs.clear()
	white=area=="frost"
	dry=area=="flats"
	coast=area=="coast"
	rng.seed=1279
	cam=Camera3D.new()
	rig.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect=Camera3D.KEEP_WIDTH
	cam.far=126.
	cam.current=true
	sun=DirectionalLight3D.new()
	rig.add_child(sun)
	sun.shadow_enabled=true
	sun.shadow_bias=.032
	sun.shadow_normal_bias=.66
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=79.
	sun.look_at(Vector3(.86,-.77,-.51) if not white else Vector3(.92,-.47,-.33))
	var node=MeshInstance3D.new()
	var ground=PlaneMesh.new()
	ground.size=Vector2(144.,104.)
	node.mesh=ground
	var earth=ShaderMaterial.new()
	earth.shader=load("res://shaders/mile.gdshader")
	earth.set_shader_parameter("winter",float(white))
	earth.set_shader_parameter("salt",float(dry))
	earth.set_shader_parameter("rider",driver)
	earth.set_shader_parameter("car",hauler)
	earth.set_shader_parameter("local",local if not dry else Vector2(-60.,-60.))
	node.material_override=earth
	rig.add_child(node)
	if coast:
		node.position.y=-4.82
		earth.shader=load("res://shaders/sea.gdshader")
	g=Parts.new()
	landscape()
	if coast:rooftops()
	elif white:station()
	elif dry:salts()
	else:forest()
	var scene=g.bake(rig,"Mile")
	var truck=preload("res://actors/hauler.gd").new()
	rig.add_child(truck)
	truck.scale=Vector3.ONE*.82
	truck.position=Vector3(hauler.x,0,hauler.y)
	human(driver,"")
	truck.visible=not coast
	if not dry and not coast:human(local,"station" if white else "garage")
	var pane:=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2(2.,2.)
	pane.mesh=quad
	m=ShaderMaterial.new()
	m.shader=load("res://shaders/afterglow.gdshader")
	pane.material_override=m
	pane.extra_cull_margin=170
	pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cam.add_child(pane)
	pane.position.z=-.6
	m.set_shader_parameter("winter",float(white))
	m.set_shader_parameter("grove",float(not white and not dry))
	m.set_shader_parameter("opening",.52 if white else .81)
	m.set_shader_parameter("slide",-.84)
	m.set_shader_parameter("gleam",.3)
	setup(26.,35.,29.4)
	await photo(area)
	if "views" in OS.get_cmdline_user_args():
		setup(0.,35.,29.4)
		await photo(area+"-front")
		setup(45.,35.,29.4)
		await photo(area+"-iso")
		setup(26.,35.,36.8)
		await photo(area+"-cruise")
		setup(26.,35.,22.05)
		await photo(area+"-feet")
		setup(26.,52.,29.4)
		await photo(area+"-high")
		if coast:return
		npcs[0][0].visible=false
		earth.set_shader_parameter("rider",Vector2(-99.,-99.))
		setup(26.,35.,36.8)
		cam.position+=Vector3(5.1,0.,0.)
		await photo(area+"-road")
		if dry:
			var start=truck.position
			var delta=Vector3(8.,0.,0.)
			var d=cam.unproject_position(start+delta)-cam.unproject_position(start)
			print("before: ",d,"  angle ",rad_to_deg(d.angle()))
			scene.visible=false
			g=Parts.new()
			var rot=Basis(Vector3.UP,deg_to_rad(26.))
			salts(Transform3D(rot,start-rot*start))
			g.bake(rig,"Turn")
			truck.rotation.y=deg_to_rad(26.)
			earth.set_shader_parameter("aligned",1.)
			d=cam.unproject_position(start+rot*delta)-cam.unproject_position(start)
			print("after: ",d,"  angle ",rad_to_deg(d.angle()))
			await photo(area+"-aligned")

func human(p,trade):
	var a=Actor.new()
	if trade!="":
		a.painter=preload("res://actors/neighbour.gd").new(trade)
		a.views=3
		a.facing=-1
	rig.add_child(a)
	a.pose_dir=1
	a.tick(Vector2.ZERO,0.)
	npcs.append([a,p])

func setup(yaw:float,dip:float,w:float):
	cam.rotation_degrees=Vector3(-dip,yaw,0.)
	cam.size=w
	cam.position=Vector3(-.68,2.6,1.16)+cam.basis.z*36.
	banner.pixel_size=w/960.
	for pair in npcs:
		pair[0].position=Vector3(pair[1].x,.05,pair[1].y)+cam.basis.z*.87

func landscape():
	var im=Ink.new(960,540)
	var sky=["3172a3","86badd","f0ebb5","ecbf8a"] if dry else (["5262ac","c0a1c5","faa88f","ffdfac"] if white else ["6ba8b5","a5c8bd","e7e3a5","ece6bb"])
	for y in range(540):
		var t=clampf(y/50.,0.,2.995)
		im.rect(0,y,960,1,Color(sky[int(t)]).lerp(Color(sky[int(t)+1]),snappedf(fmod(t,1.),.10)))
	for i in 68:
		im.rect(rnd(0,960),rnd(12,114),rnd(5,103),choose([1,1,2,3]),Color(choose(["ffc89f","fff1ce","f7dcce"] if white else ["f0e7b8","eee7c5","f9edce"])))
	im.oval(Vector2(542 if dry else 739,55 if dry else 68),23,23,Color("ffdd94") if white else Color("fff0b5"))
	im.oval(Vector2(542 if dry else 739,55 if dry else 68),21,21,Color("fffac8"))
	if white:
		for lay in range(3):
			var c=Color(["e0a4a6","aa87a7","706c9b"][lay])
			var sunlit=Color(["ffe1c7","edbec2","c8b9d0"][lay])
			for x in 960:
				var h=141+lay*33-abs(sin(x*.009+lay*1.1)*51.)-abs(sin(x*.024+lay*1.7)*18.)+sin(x*.12)*3.+rnd(-1.,1.)
				im.rect(x,h,1,540,c)
				var band=abs(sin(x*.269)*cos(x*.078+lay)*12.)+sin(x*.093)*4.
				im.rect(x,h,1,maxf(1.,band),sunlit)
				for k in range(1,4):
					if rng.randf()>.49:im.rect(x+k,h+band+k,2,1,sunlit)
		for x in range(670,984,81):
			var h=33
			var c=Color("635d80")
			im.line(Vector2(x-4,166),Vector2(x,166-h),c,2)
			im.line(Vector2(x+4,166),Vector2(x,166-h),c,2)
			im.rect(x-10,169-h,21,2,c)
			im.rect(x-7,175-h,15,2,c)
			if x<953:
				for i in range(81):im.rect(x+i,169-h+7*sin(i*PI/81.),1,1,c)
	else:
		for lay in range(4):
			var c=Color((["e2b595","c99879","d1a67a","f1d4a4"] if dry else ["aec8ab","7fac94","52857e","33666a"])[lay])
			for i in range(0,960,2):
				var h=111.+lay*32+sin(.017*i+lay*.76)*12+sin(i*.045)*2+sin(i*.006)*19
				im.rect(i,h,2,540,c)
				if not dry and rng.randf()>.5:
					var u=rnd(6,24)
					im.rect(i,h-u,1,u,c)
					im.oval(Vector2(i,h-u),rnd(4,12),rnd(3,11),c)
			if not dry and lay==1:
				for x in [685,853,877]:
					var h=rng.randi_range(43,92)
					im.rect(x,156-h,17,h,Color("749992"))
					im.rect(x,156-h,4,h,Color("a5b398"))
					for k in 8:im.rect(x+6,159-h+k*6,11,2,Color("90af97"))
					im.rect(x+3,149-h,3,8,c)
	if dry:
		for y in range(132,540):
			im.rect(0,y,960,1,Color("ffe7bb").lerp(Color("e9c49c"),clampf((y-135.)*.009,0.,1.)))
		for i in 560:im.rect(rnd(0,960),rnd(134,310),rnd(1,77),1,Color(choose(["fff8e0","b5bfaf","e2b499","cc9b89"])))
		for q in [[619,142,20],[705,151,34],[844,172,60]]:
			for y in q[2]:
				var a=roundi(q[2]*.067*(.7+.7*y/q[2]))
				im.rect(q[0]-a,q[1]-q[2]+y,2*a+1,1,Color("c95840" if int(y*5/q[2])%2==0 else "fff5cf"))
			im.rect(q[0]-4,q[1]-q[2]-2,9,3,Color("733746"))
			im.rect(q[0]-2,q[1]-q[2]-6,5,4,Color("fff6b5"))
	if coast:
		for y in 540:
			im.rect(0,y,960,1,Color("6aabab").lerp(Color("fae9ad"),clampf(snappedf(y/117.,.035),0.,1.)))
		for i in 80:im.rect(rnd(0,960),rnd(9,97),rnd(6,128),choose([1,2,3]),Color("f3e4b4"))
		for k in 3:
			for i in range(0,960,50):
				var x=i+rnd(-30,25)
				var y=rnd(10+24*k,94) if i<415 or i>750 else rnd(82,102)
				var col=Color(["c4c9ad","9dbab0","7da4a3"][k])
				var w=rnd(14,43)
				im.rect(x,y,w,150,col)
				im.rect(x,y,4,150,col.lightened(.24))
				im.rect(x+5,y-rnd(0,9),6,18,col)
				for j in 7:im.rect(x+5,y+3+j*5,w-7,2,col.darkened(.065))
	banner=Sprite3D.new()
	banner.texture=im.texture()
	banner.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	banner.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
	banner.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cam.add_child(banner)
	banner.position=Vector3(0,0,-90)

func box(x,y,z,w,h,d,c):g.box(x,y,z,w,h,d,c)
func rod(a,b,w,c):g.beam(a,b,w,c)
func lamp(x,y,z):
	box(x,y,z,.24,.43,.24,LIGHT)
	for t in [-1,1]:box(x,y+t*.245,z,.34,.07,.34,DARK)
	var point=OmniLight3D.new()
	point.position=Vector3(x,y,z+.22)
	point.light_color=Color("ffb674")
	point.light_energy=1.2
	point.omni_range=2.2
	rig.add_child(point)

func link(x,y,z,x2,y2,z2,slack=.6):
	var a=Vector3(x,y,z)
	for i in range(1,22):
		var v=i/21.
		var b=Vector3(x,y,z).lerp(Vector3(x2,y2,z2),v)-Vector3.UP*sin(v*PI)*slack
		rod(a,b,.041,DARK)
		a=b

func rails(z,lo,hi):
	for i in range(lo,hi):
		box(i,.03,z,.26,.07,2.36,"60565b")
		if white:box(i,.076,z,.25,.055,1.43,"adbdd2")
	for s in [-1.,1.]:
		box((hi+lo)/2.,.09,z+s*.88,hi-lo,.13,.095,"6f5658")
		box((hi+lo)/2.,.17,z+s*.88,hi-lo,.045,.126,"bbbaca")

func station():
	# Broken freight line behind the heated platform.
	rails(-4.,-25,22)
	rails(8.8,-30,30)
	for i in range(27):
		var x=-23.+i*1.8
		box(x,.09,-8,1.8,rnd(.4,1.3),rnd(1.,2.7),"bfccdc")
	for x in [-15.,-9.6,-4.,8.6,14.6,21.]:
		var h=rnd(5.5,8.3)
		box(x,h*.5,-6.,.22,h,.22,INK)
		for k in [h-.1,h-.74]:
			box(x,k,-6,2.06,.15,.18,INK)
			box(x,k+.10,-6,2.1,.08,.19,SNOW)
			for s in [-1.,1.]:g.tube(x+s*.81,k+.13,-6,.095,.29,TIN)
	for j in [-.6,.62]:link(-8.8+j,5.8,-6.,9.2+j,6.34,-6.,1.64)
	# Platform building, timber boards under heavy stepped snow.
	box(-5.35,1.72,-2.66,8.66,3.44,4.9,"783e3c")
	box(-5.35,.18,-2.49,9.8,.36,6.03,INK)
	box(-5.35,.4,-2.49,9.86,.11,6.09,"bcc4d1")
	for n in 43:
		box(-9.46+n*.20,2.,-.188,.184,3.01,.129,choose(["964e39","9d5b4e","96493d","80433c"]))
	for x in [-8.37,-6.62,-3.04]:
		box(x,1.93,-.07,1.51,1.65,.23,DARK)
		for u in range(3):
			for v in range(2):
				box(x-.451+u*.45,1.58+v*.72,.06,.398,.66,.04,choose([LIGHT,"ffdf78","f49d51","f9bf68"]))
		box(x,1.12,.05,1.64,.19,.45,INK)
		box(x,1.23,.07,1.59,.11,.42,SNOW)
	box(-4.8,1.62,-.031,1.62,2.47,.291,DARK)
	box(-4.8,1.59,.09,1.38,2.27,.19,"426278")
	box(-4.8,2.18,.211,.83,.51,.075,LIGHT)
	for n in 3:box(-4.8,.10+n*.13,.99-n*.25,1.91,.19,.41,choose(["9e7a6c","a18e79"]))
	lamp(-3.84,2.39,.35)
	for x in [-9.54,-5.8,-1.22]:
		box(x,1.78,.54,.17,3.1,.17,INK)
		rod(Vector3(x,2.53,.53),Vector3(x,3.23,-1.04),.115,DARK)
	for s in [-1.,1.]:
		var tilt=Basis(Vector3.RIGHT,-.41*s)
		g.box(-5.32,4.27,-2.74-1.58*s,9.6,.27,3.72,INK,tilt)
		g.box(-5.32,4.52,-2.74-1.58*s,9.68,.43,3.81,SNOW,tilt)
	for i in range(53):
		var x=-10.+.18*i
		box(x,3.74,.55,.196,rnd(.19,.62),rnd(.38,.83),choose([SNOW,"cedfec","c3d7ed"]))
		if rng.randf()<.53:
			var length=rnd(.11,.67)
			box(x,3.51-length*.5,.78,.047,length,.071,"c4e3ee")
	for x in [-8.11,-2.32]:
		box(x,5.23,-2.,.64,2.52,.66,"663e46")
		for y in [5.5,6.4]:box(x,y,-2.,.88,.14,.88,DARK)
		box(x,6.56,-2.,.81,.19,.79,SNOW)
	# A smaller waiting room on the far platform. Illuminated side windows.
	box(5.44,1.45,-5.1,6.75,2.9,3.1,"5b7081")
	for i in 7:
		box(2.77+i*.88,1.62,-3.49,.73,1.22,.108,INK)
		box(2.77+i*.88,1.67,-3.419,.59,.97,.061, LIGHT if i in [1,2,5] else "455369")
		box(2.77+i*.88,1.76,-3.378,.65,.072,.04,INK)
	for y in [.44,2.62]:box(5.44,y,-3.36,6.93,.24,.21,WINE)
	box(5.44,3.01,-4.95,7.41,.24,4.,DARK)
	box(5.44,3.27,-4.95,7.56,.36,4.1,SNOW)
	for i in 3:box(4.+i*.65,3.72,-5,.29,rnd(.8,1.6),.32,INK)
	# Distribution conduits, offset coupling rings, canvas repairs and markers.
	for x in range(-26,25,3):
		box(x,.57,-1.67,.28,1.1,1.26,INK)
		box(x,.99,-1.67,.56,.23,1.62,"8b594c")
	for u in [0,1]:
		var z=-1.23-u*.85
		var y=1.51-u*.36
		for x in range(0,24,2):
			g.tube(x,y,z,.324,2.02,choose(["cc5c33","ae543f","c36946","cf7145"]),Vector3.RIGHT,16)
			box(x,y+.324,z,1.71,.12,.32,SNOW)
			if x%6==0:g.tube(x,y,z,.34,.87,"b0a087",Vector3.RIGHT)
			g.tube(x+1,y,z,.398,.16,INK,Vector3.RIGHT,18)
			g.tube(x+1,y,z,.413,.06,"797480",Vector3.RIGHT,18)
		g.tube(-.79,y*.5,z,.32,y,"bd704b")
	for x in [3.9,10.13,15.]:
		g.tube(x,2.18,-1.14,.13,1.5,"b36142")
		g.tube(x,2.92,-1.14,.22,.155,INK)
		lamp(x,3.25,-1.14)
	# Local service pipe descends at the edge of the road. Snow collects on top.
	for x in range(-13,8,2):
		g.tube(x,1.34,9.53,.38,2.,WINE,Vector3.RIGHT)
		g.tube(x+1.,1.34,9.53,.45,.19,DARK,Vector3.RIGHT)
		box(x,1.72,9.53,2.,.23,.52,SNOW)
		box(x,.50,9.53,.24,1.1,.61,INK)
	for i in 230:
		var x=rnd(-24,20)
		var z=choose([rnd(6,8),rnd(-.54,.52)])
		var d=rnd(.1,.71)
		box(x,.08,z,d*1.9,d*.73,d,choose(["c3d7f3","d0e2fa","ebeaf4"]))
	for i in 560:
		box(rnd(-19,19),rnd(.4,9.),rnd(-7.,11.),.043,.063,.047,SNOW)
	# Dark, cold halo at the horizon.
	for x in [9.9,12.75,16.2,-14.1,-18.5]:
		var h=rnd(3.7,6.8)
		box(x,.5*h,-6.9,2.6,h,3.3,"52617d")
		box(x,h,-6.9,2.83,.33,3.71,SNOW)
		for y in [1.12,2.86]:
			for j in [-1,1]:box(x+.58*j,y,-5.2,.73,.8,.112,choose(["38405e","afbcd7",LIGHT]))


func clump(x,y,z,s,depth,bright):
	var hue=choose(["3a753b","498343","4c883c","76a23e"]) if bright else choose(["18463b","225642","23593f","32704a"])
	g.tube(x,y,z,s,depth,hue,Vector3.UP,8)
	for i in 7:
		var a=i*TAU/7.
		var c=choose(["8bbd42","83ad46","b9c842","488852"]) if bright else choose(["428051","2b644a","3b7948","25604a"])
		var off=Vector3(s*.75*cos(a),.44*depth,s*.75*sin(a))
		g.tube(x+off.x,y+off.y,z+off.z,s*rnd(.32,.61),rnd(.1,.44)*depth,c,Vector3.UP,7)

func vine(x,y,z,length):
	rod(Vector3(x,y,z),Vector3(x-.065,y-length,z+.14),.033,"506339")
	for j in int(length*10):
		var v=j*.10
		var s=1 if j%2==0 else -1
		var tint=choose(["81b749","b7ca45","397643","3a8a51","236444"])
		g.box(x+.054*s-.065*v/length,y-v,z+.14*v/length,.15,.174,.044,tint,Basis(Vector3.BACK,.76*s))

func tree(x,z,h):
	g.tube(x,h*.39,z,.34,h*.79,"4c3935",Vector3.UP,9)
	for i in range(5):
		var a=i*TAU/5.
		var end=Vector3(x+h*.29*cos(a),h*rnd(.56,.94),z+h*.27*sin(a))
		rod(Vector3(x,h*.41,z),end,.195,"5e4430")
		clump(end.x,end.y,end.z,h*.243,h*.14,false)
		clump(end.x-.12,end.y+h*.073,end.z,h*.187,h*.12,i<3)
		if i%2==0:vine(end.x,end.y,end.z+1.,h*rnd(.15,.45))

func forest():
	rails(-2.6,-24,24)
	for x in [-16.,-11.,-5.,2.,9.,14.,18.]:tree(x,-8.4,rnd(5.7,8.7))
	for k in 170:
		clump(rnd(-23,20),.13,rnd(-9,-5),rnd(.39,1.21),rnd(.2,1.3),rng.randf()<.28)
	# A retired commuter coach, opened along one side to light the planting beds.
	var x=-3.4
	box(x,.54,-2.57,12.4,.48,2.55,DARK)
	for cx in [-8.,-7.,.38,1.38]:
		g.tube(cx,.48,-1.31,.455,.24,DARK,Vector3.BACK,14)
		g.tube(cx,.48,-1.168,.24,.055,"747276",Vector3.BACK)
	box(x,1.27,-2.57,12.32,1.,3.03,"b44929")
	box(x,1.64,-2.57,12.33,.29,3.06,"f3be5e")
	box(x,2.48,-2.57,12.29,1.59,2.91,"e3d9b6")
	box(x,3.38,-2.57,12.45,.29,3.18,"5c8370")
	box(x,3.59,-2.57,12.2,.17,2.7,"77a498")
	for i in 12:
		var q=-9.04+i*1.01
		box(q,2.46,-1.063,.823,1.106,.13,INK)
		box(q,2.46,-.971,.745,.946,.09,choose(["345054","4f8881","bdd4a1","467770"]))
		box(q,2.7,-.901,.83,.062,.087,"d6d8ae")
		if i%3==1:
			box(q,2.38,-.85,.8,.35,.11,"27494a")
			g.box(q,2.52,-.76,.78,.05,.46,"628871",Basis(Vector3.RIGHT,.23))
		if i%4==0:vine(q,3.56,-.847,rnd(.7,1.44))
	for x0 in [-6.61,-.52]:
		box(x0,1.96,-.991,1.5,2.72,.32,TEAL())
		box(x0,1.97,-.806,1.22,2.7,.1,"223636")
		for i in range(3):box(x0,.154+i*.16,.19-i*.326,1.5,.23,.35,"87593a")
	for u in [-1,1]:
		box(2.81,2.47,-2.57+.655*u,.097,1.17,1.14,DARK)
		box(2.89,2.56,-2.57+.655*u,.08,.883,1.026,"75a6a2")
		g.tube(2.86,1.265,-2.57+.853*u,.153,.095,SHELL,Vector3.RIGHT)
	for i in 5:
		box(-8.33+i*2.41,3.86,-2.62,1.89,.51,1.06,"844731")
		for j in 3:
			clump(-8.91+i*2.41+j*.66,4.21,-2.62,.455,.41,true)
	# Greenhouse ribs repeat at human scale and extend into the next bay.
	for j in range(7):
		var a=Vector3(-13.8+3.42*j,4.49,.0)
		box(a.x,2.25,a.z,.186,4.5,.17,TEAL())
		box(a.x,.41,0,.43,.84,.4,"866346")
		box(a.x,4.51,-3.27,.15,.168,6.73,TEAL())
		for i in 11:
			var theta=(i+1.)/11.*PI
			var b=Vector3(a.x,4.53+sin(theta)*3.6,-3.31+3.32*cos(theta))
			rod(a,b,.131,choose(["366554","418979","7f996e"]))
			if j<6 and i%2==0:rod(a,a+Vector3(3.42,0,0),.074,SHELL)
			if j<6 and rng.randf()>.33:
				var f=Vector3(3.4,0,0)
				g.quad(a,b,b+f,a+f,choose(["679c96","81aaaa","447f75","76b698"]))
			a=b
		if j<6:
			box(a.x+1.71,4.5,0,3.49,.214,.214,TEAL())
			for k in 5:
				clump(a.x+.35+k*.67,4.55,-.031,.56,.27,true)
				if k%2==0:vine(a.x+.208+k*.67,4.49,.175,rnd(.45,1.7))
	for i in 6:
		var q=-9.1+.96*i
		g.box(q,3.19,.036,.975,.08,1.83,choose(["e8a750","f1c366","d67e31"]),Basis(Vector3.RIGHT,.24))
		g.box(q,2.86,.927,.967,.28,.08,"af602b")
	for x0 in [-8.84,-4.65,-2.7,1.6,7.2,9.5]:
		box(x0,.39,.057,1.664,.61,1.01,"753d2b")
		for h in [.27,.547]:box(x0,h,.58,1.72,.18,.08,"c07d41")
		for i in 3:
			clump(x0-.52+i*.51,.817,.06,.42,.44,true)
		for i in 9:
			g.tube(x0+rnd(-.79,.79),rnd(.82,1.11),.46,.089,.17,choose(["ffb72a","dd4122","fc6529"]),Vector3.UP,6)
	for x0 in [-11.,3.89,12.21]:
		box(x0,2.,-.1,.153,4.,.153,DARK)
		lamp(x0,3.24,.166)
	link(-10.,4.22,.57,4.,3.8,.61,.79)
	for i in 13:
		var u=(i+.5)/13.
		var tint=choose(["f1b447","df5633",SHELL,"6fa399"])
		g.box(-10.+14.*u,4.01-.42*u-.79*sin(u*PI),.62,.32,.42,.034,tint,Basis(Vector3.BACK,rnd(-.27,.27)))
	for i in 460:
		var xx=rnd(-23.,20.)
		var zz=choose([rnd(5.83,11.54),rnd(-1.14,.22)])
		if i%4==0:clump(xx,.13,zz,rnd(.18,.571),rnd(.2,.7),rng.randf()>.49)
		else:
			box(xx,.23,zz,.069,.467,.07,"467c3c")
			box(xx,.46,zz,.158,.16,.162,choose(["eec947","ffdeb0","f78042"]))
	for i in 530:
		var xx=rnd(-16.,14.)
		var zz=rnd(.14,6.27)
		if abs(zz-3.1)>1.54 or rng.randf()>.81:
			g.box(xx,.013,zz,rnd(.05,.18),.019,rnd(.042,.108),choose(["caa04e","7b9c38","d7aa6d","acbc34"]),Basis(Vector3.UP,rnd(-1.,1.)))
	for x0 in [-15.8,-10.4,8.35,12.75]:
		tree(x0,-3.7,rnd(5.02,7.51))
	for xx in range(-13,16,2):
		box(xx,1.09,8.,.121,2.16,.121,INK)
		box(xx+1,1.37,8.,2.03,.087,.12,SHELL)
		for j in range(3):clump(xx+j*.67,1.19,8.,.59,.52,j==1)
	tree(-12.,11.1,5.79)
	tree(14.8,10.2,6.46)

func TEAL():
	return "2f6863"




func salts(lane:=Transform3D.IDENTITY):
	# Freighter aground off the former approach. Narrow projecting bow and
	# a raked stem above the white salt line.
	for i in 54:
		var u=float(i)/54.
		var y=.08+.137*i
		var end=-6.92+u*2.94
		var tint=choose(["723539","813e38","874740"]) if i<22 else choose(["284354","2a4351","294854"])
		if i in [19,20,47,48]:tint="cbbd96"
		if i<7:tint=choose(["d5b994","d3ac85","c2a58c","d6c89e"])
		var side=-2.39+u*.74
		var bow=Vector3(end,y,-5.27)
		var aft=Vector3(end-5.,y,side)
		rod(aft,bow,.157,tint)
		rod(Vector3(-32.,y,side),aft,.16,tint)
		rod(bow,Vector3(end-6.,y,-8.1),.155,tint)
		if i>=7:
			for j in range(3):
				var point=aft.lerp(bow,rnd(.09,.96))
				box(point.x+.089,point.y,point.z+.052,rnd(.045,.18),.09,.027,choose(["9e5c46","5d4644","738485"]))
	box(-20.,7.45,-5.06,21.01,.21,6.92,"c79665")
	g.quad(Vector3(-10.65,7.52,-8.21),Vector3(-10.65,7.52,-1.65),Vector3(-9.,7.52,-1.65),Vector3(-4.03,7.52,-5.27),"af7c52")
	for start in [Vector3(-9.07,7.5,-1.68),Vector3(-10.06,7.5,-8.1)]:
		var end=Vector3(-4.12,7.5,-5.27)
		rod(start+Vector3.UP*.73,end+Vector3.UP*.73,.07,SHELL)
		rod(start+Vector3.UP*.39,end+Vector3.UP*.39,.04,RUST)
		for i in 7:
			var t=start.lerp(end,i/6.)
			rod(t,t+Vector3.UP*.77,.065,INK)
	for j in range(3):
		box(-10.22+j*1.48,7.65,-4.91,1.36,.33,1.94,"754332")
		box(-10.22+j*1.48,7.87,-4.91,1.4,.13,2.03,"a85b39")
	box(-14.,8.38,-4.76,4.1,1.7,4.28,"e3c594")
	for i in 5:box(-15.53+.74*i,8.62,-2.62,.54,.72,.08,INK)
	box(-14.,9.32,-4.76,4.45,.26,4.57,"803c2e")
	for i in range(8):
		var x=-10.34-1.124*i
		g.tube(x,5.34,-1.72,.274,.21,"ae8460",Vector3.BACK,16)
		g.tube(x,5.34,-1.58,.196,.21,DARK,Vector3.BACK,16)
		rod(Vector3(x,7.5,-1.74),Vector3(x,8.37,-1.74),.057,DARK)
		if i>0:rod(Vector3(x,8.33,-1.74),Vector3(x+1.12,8.33,-1.74),.074,SHELL)
	for x in [-9.5,-5.4]:
		var y=6.92
		var z=-4.94 if x>-6 else -1.71
		g.tube(x,y,z,.33,.31,DARK,Vector3(.5,0.,.82))
	for i in 21:
		var v=i/21.
		var p=Vector3(-5.38+.86*v,6.92-6.48*v,-4.91+1.42*v)
		g.tube(p.x,p.y,p.z,.122,.28,"41323a",Vector3.UP,6)
		g.tube(p.x,p.y,p.z,.066,.304,"8e6b5a",Vector3.RIGHT,6)
	for j in 48:
		var x=rnd(-20.,-5.)
		var z=rnd(-2.22,-.52)
		g.box(x,.08,z,rnd(.27,1.45),rnd(.23,.64),rnd(.22,.83),choose(["f1d4ae","ffe6c9","dca476"]),Basis(Vector3.UP,rnd(.1,1.37)))
	g.xform=lane
	for q in ([[8.9,-2.44,7.9],[-7.41,9.3,4.6],[17.,-2.3,4.7]] if lane!=Transform3D.IDENTITY else [[7.62,-4.44,7.9],[-7.41,9.3,4.6],[17.,-8.,4.7]]):
		var x=q[0]
		var z=q[1]
		var h=q[2]
		g.tube(x,.24,z,1.12,.52,"a37a66",Vector3.UP,16)
		g.tube(x,.52,z,.97,.22,"e4cba4")
		for i in 36:
			g.tube(x,.67+h*(i+.5)/36.,z,.78-.361*i/36.,h*.0283,VERM(i),Vector3.UP,16)
		for dx in [-.22,.22]:
			box(x+dx,h*.5+.56,z+.765,.045,h,.062,INK)
		for i in int(h/.32):box(x,.76+i*.32,z+.786,.52,.05,.077,INK)
		g.tube(x,h+.77,z,1.06,.25,WINE,Vector3.UP,16)
		g.tube(x,h+1.35,z,.49,.95,LIGHT)
		for i in range(12):
			var t=i*TAU/12.
			var a=Vector3(x+.96*cos(t),h+1.68,z+.96*sin(t))
			var b=Vector3(x+.96*cos(t+TAU/12.),h+1.68,z+.96*sin(t+TAU/12.))
			rod(a,b,.075,INK)
			box(a.x,h+1.25,a.z,.054,.86,.054,DARK)
		g.tube(x,h+1.99,z,.71,.23,RUST)
		g.tube(x,h+2.227,z,.48,.26,WINE)
		g.tube(x,h+2.89,z,.044,1.28,DARK)
		rod(Vector3(x,h+3.31,z),Vector3(x-1.34,h+3.12,z),.105,RUST)
	for i in 421:
		var x=rnd(-26.,26.)
		var z=choose([rnd(-6.,.15),rnd(6.9,13.)])
		var a=rnd(.05,.33)
		g.box(x,.051,z,a*1.55,a*.78,a,choose(["fff6dc","c6a386","d4b99e","b59c8a"]),Basis(Vector3.UP,rnd(0,2.85)))
	for i in range(-24,24,4):
		box(i,.42,6.76,.142,.85,.15,INK)
		box(i,.68,6.76,.148,.25,.16,SHELL)
		box(i,.88,6.76,.165,.2,.17,RUST)

func VERM(i):
	return "cd4831" if int(i/7)%2==0 else "fde9c6"


func tower(x,z,w,d,h,col):
	box(x,(h-6.)*.5,z,w,h+6.,d,col)
	box(x,h-.091,z,w+.27,.18,d+.25,"ab9c86")
	for i in 5:
		var y=h-.76-i*2.13
		if y< -5.:continue
		box(x,y+.43,z,w+.15,.12,d+.15,INK)
		for j in range(int(w/1.32)):
			var u=x-w/2.+.75+1.32*j
			box(u,y-.42,z+d*.5+.04,1.033,1.35,.13,choose(["234458","223142","3d697b","608a8c"]))
			box(u,y-.41,z+d*.5+.16,1.04,.069,.06,col)
			box(u,y-1.11,z+d*.5+.055,1.22,.13,.31,"ae9374")
		for j in range(int(d/1.4)):
			var v=z-d/2.+.94+1.4*j
			box(x+w/2.+.03,y-.39,v,.1,1.29,.97,choose([DARK,INK,"487885"]))
		for j in 18:
			box(x+rnd(-w*.48,w*.48),y+rnd(-1.23,.48),z+d*.5+.04,rnd(.08,.27),rnd(.05,.34),.044,choose([INK,"4b7074","895343"]))
	for j in 28:
		box(x+rnd(-w*.52,w*.56),-4.75,z+d*.5+rnd(.065,.52),rnd(.07,.69),.018,.07,"acead5")

func rooftops():
	tower(-13.,-3.,6.3,6.1,4.73,"567587")
	tower(-8.,3.3,9.6,6.7,0.,"726257")
	tower(2.,-8.,8.7,7.,0.,"5c8893")
	tower(-6.,-9.,4.47,6.,-2.17,"4e7772")
	tower(7.8,3.41,8.8,5.9,0.,"976051")
	tower(14.,-6.,5.8,6.7,2.56,"6a7f83")
	tower(2.11,12.,6.2,4.6,-.75,"6a7378")
	for v in [[-9.67,1.3,4.25],[2.66,-8.03,3.35]]:
		var x=v[0]
		var z=v[1]
		var w=v[2]
		box(x,1.41,z,w,2.88,2.28,"4f6e74")
		box(x-.38,1.12,z+1.15,1.28,2.31,.11,DARK)
		box(x-.38,1.67,z+1.225,.73,.56,.11,LIGHT)
		for j in 17:
			box(x-w*.63+j*.077*w,2.94,z,.082*w,.15,3.65,choose(["9a4336","c0593b","dc7854","b0552e"]))
		for i in 2:
			box(x+w*.39,2.3,z+1.25,.05,1.21,.06,RUST)
			box(x+w*.39,.4+i*.87,z+1.25,.69,.74,.27,"679b9b")
		for j in 21:
			box(x+rnd(-1.3,1.3),.005,z+2.32+rnd(-.98,.98),rnd(.06,.7),.014,.04,choose(["91604b",INK]))
	for x in [-7.36,-4.02,3.72,7.1]:
		box(x,1.55,1.34,.1,3.1,.1,INK)
		box(x,2.96,1.34,.39,.24,.36,LIGHT)
	link(-7.36,2.67,1.34,-4.02,2.79,1.34)
	link(-4.02,2.91,1.34,3.72,2.9,1.34)
	link(3.72,2.76,1.34,7.1,2.72,1.34)
	link(-4.02,2.58,1.34,3.72,2.62,1.34,1.07)
	for j in 6:
		var x=-7.13+.52*j
		var y=2.59-.59*sin(j*.54)
		box(x,y-.47,1.36,.525,rnd(.72,1.11),.03,choose([RUST,SHELL,TIN,"c98b32"]))
	for n in 2:
		g.xform=Transform3D(Basis(Vector3.UP,PI*.5*n),Vector3(0. if n==0 else 1.1,0,3.58))
		var base=-3.33 if n==0 else 1.
		var count=24 if n==0 else 26
		for sign_ in [-1.,1.]:
			var z=sign_*1.06
			box(base+count*.145,-.22,z,count*.29,.34,.192,"754236")
			for i in range(0,count+1,4):
				var x=base+i*.29
				if n==0 and z<0 and x>-.19 and x<2.39:continue
				box(x,.42,z,.084,.97,.084,INK)
				box(x,.89,z,.1,.16,.1,LIGHT)
				if i>=4 and not(n==0 and z<0 and x<3.3 and x>-.2):
					box(x-.58,.77,z,1.16,.07,.07,"a44731")
					box(x-.58,.39,z,1.16,.045,.045,INK)
			if n==0 and z<0:
				box(-1.61,.77,z,3.14,.07,.07,"a44731")
				box(2.84,.77,z,1.35,.07,.07,"a44731")
		for i in count:
			var x=base+i*.29
			box(x,-.058,0.,.275,.156,rnd(2.19,2.38),choose(["e6b275","ad744c","796255","956948"]))
			for s in [-1,1]:box(x,.023,s*.91,.055,.031,.06,INK)
			box(x,.026,rnd(-.85,.85),.047,.028,.48,"714f3c")
	g.xform=Transform3D.IDENTITY
	for x in [-5.,5.15,7.7,9.]:
		for j in 3:
			box(x+.23*j,.28,5.81,.76,.54,.62,choose(["8d5334","8f5431",TIN]))
			for k in 7:
				box(x+.23*j+rnd(-.3,.3),.64,5.8+rnd(-.20,.20),.24,rnd(.24,.57),.34,choose(["738537","aac44c","496444"]))
	for x in [-6.17,6.8]:
		for j in 2:
			g.tube(x+j*.73,.55,4.88,.336,1.1,"24747f")
			g.tube(x+j*.73,.86,4.88,.345,.052,INK)
			g.tube(x+j*.73,1.11,4.88,.32,.03,"95b6af")
	for x in [1.]:
		g.tube(x,1.5,-10.,.74,3.,TIN)
		for j in range(4):g.tube(x,.58+j*.76,-10.,.78,.069,DARK)
	for x in [-11.9,11.]:
		rod(Vector3(x,0.,.78),Vector3(x,5.7,.78),.081,DARK)
		for y in [5.5,5.1,4.7]:
			box(x,y,.79,1.66,.067,.063,INK)
		for i in 6:box(x-.63+i*.24,5.5,.78,.052,.052,.73,DARK)
	box(-2.13,.031,3.6,.72,.021,.31,INK)


	for x in [-11.8,-7.53]:
		box(x,.99,3.92,.073,2.,.073,INK)
		box(x,.38,3.98,.18,.78,.18,RUST)
	for j in range(19):
		var x=-11.94+.25*j
		var col=SHELL if j%4<2 else "2e8987"
		g.box(x,2.18,3.33,.255,.067,1.92,col,Basis(Vector3.RIGHT,.25))
		box(x,1.84,4.26,.25,.22,.058,col)
		if j%4==1:lamp(x,1.59,4.1)
	box(-9.64,.43,4.12,4.29,.84,.71,"87503d")
	for i in 28:
		box(rnd(-11.56,-7.64),rnd(.87,1.04),rnd(3.97,4.31),.19,.26,.18,choose(["caaa6d",RUST,TIN,"e49749",DARK]))
	for x in [7.55,9.7]:
		for z in [1.31,3.45]:
			box(x,1.18,z,.19,2.4,.19,INK)
		rod(Vector3(x,.22,1.31),Vector3(x,2.31,3.45),.13,INK)
		rod(Vector3(x,2.31,1.31),Vector3(x,.22,3.45),.13,INK)
	rod(Vector3(7.55,.17,3.45),Vector3(9.7,2.41,3.45),.17,INK)
	rod(Vector3(7.55,2.41,3.45),Vector3(9.7,.17,3.45),.17,INK)
	box(8.61,2.32,2.4,3.24,.18,3.2,INK)
	g.tube(8.61,3.9,2.4,1.42,3.04,"96634a",Vector3.UP,28)
	for j in range(39):
		var a=TAU*j/39.
		box(8.61+cos(a)*1.405,3.88,2.4+sin(a)*1.405,.13,3.,.135,choose(["744832","82523c","996044","9f7040"]))
	for j in range(4):g.tube(8.61,2.62+j*.87,2.4,1.49,.114,INK,Vector3.UP,32)
	for j in 10:g.tube(8.61,5.42+j*.085,2.4,1.66-j*.147,.091,"3e726e",Vector3.UP,32)
	for j in 20:box(7.99,.41+.235*j,3.95,.79,.037,.042,"db7c3d")
	for x in [7.63,8.36]:box(x,2.76,3.95,.05,5.17,.056,RUST)
	for k in range(4):
		for l in range(3):
			box(-14.54+1.08*k,5.025,-3.94+l*.88,1.042,.097,.845,"284762")
			for h in 4:box(-14.54+1.08*k,5.079,-4.28+l*.88+h*.21,1.016,.018,.024,TIN)
	for x in [-14.54,-11.3]:
		box(x,4.86,-3.,.16,.39,1.65,INK)
