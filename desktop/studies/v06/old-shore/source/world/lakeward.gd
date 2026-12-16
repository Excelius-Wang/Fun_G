extends RefCounted
# Former channel, now a road. The salt shelf has only a few pools left.
const Chalk = Color("ffefd0")
const Lilac = Color("958499")
const Bolt = Color("364559")
const Poppy = Color("c93629")
const Enamel = Color("eeede1")
var rng:=RandomNumberGenerator.new()

func shoal(p,water):
	rng.seed=572
	for y in range(111,225):
		var d:float=y-111
		var col=Color("fff3d8").lerp(Color("ebdec4"),clampf(d/42.,0.,1.))
		if d>31:col=Color("e6dfcc").lerp(Color("d3966e"),clampf((d-50.)/60.,0.,1.))
		water.rect(536,y,880,1,Color.TRANSPARENT)
		p.rect(536,y,880,1,col)
	for j in 550:
		var y:float=rng.randf_range(113.,210.)
		var x:float=rng.randf_range(536.,1400.)
		var w:float=rng.randf_range(2.,36.)
		var ink:Color=[Chalk,Color("cfada1"),Color("f5c790"),Color("fff1cf"),Color("e4b18c")][j%5]
		p.rect(x,y,w,1,ink)
	# Wind-scoured shelves and the last narrow bends of a channel.
	for x in range(536,1410):
		var o=sin(float(x)/49.)*4.+sin(float(x)/21.)*1.4+rng.randf_range(-.42,.5)
		var k=sin(x*.025)
		for j in 3:
			var z=123+j*21+o*(1+j*.3)
			var h=maxf(0.,2.+k*2.+sin(x*.048+j*4.)*3.5)
			if h>1:
				p.rect(x,z,1,h,Color("85b6b0") if j>0 else Color("bdd4c7"))
				p.rect(x,z-1,1,1,Chalk)
				p.rect(x,z+h,1,1,Color("caa190"))
	for i in range(65):
		var x=rng.randf_range(636,1303)
		var y=rng.randf_range(125,167)
		p.rect(x,y,rng.randf_range(1,19),1,Chalk)
	# Snapped twin ruts travel across the flats, never a solid road to the sky.
	for i in range(96):
		var t=i/96.
		var x=1034+i*2.87+sin(i*.063)*12.
		var y=117+i*.78
		var w=3.+i*.115
		p.rect(x-w,y,2*w+4,1,Color("ddaf8a"))
		p.rect(x-w-1,y,2.,1,Chalk)
		for side in [-1,1]:
			if rng.randf()>.13:p.rect(x+w*.58*side,y,1.+t*3.,1,Lilac.lerp(Color("7e5a59"),t))
	for item in [[1053,122,14],[1082,133,26],[1127,147,47],[1198,173,89]]:
		marker(p,item[0],item[1],item[2])
	# Two wayfarers on the old course.
	for obj in [[1116,138,1],[1155,150,2]]:
		var x=obj[0]
		var y=obj[1]
		var s=obj[2]
		p.rect(x-8*s,y,16*s,1,Lilac)
		p.rect(x-4*s,y-s*3,7*s,3*s,Bolt)
		p.rect(x-2*s,y-s*5,4*s,2*s,Color("616e72"))
		p.rect(x-2*s,y-s*5,4*s,1,Chalk)
		p.rect(x-4*s,y-s*2,3*s,1,Poppy)
		p.rect(x+2*s,y-s,1,1,Chalk)
		for j in 16:p.rect(x+rng.randf_range(4,14)*s,y-rng.randf_range(0,2)*s,rng.randf_range(1,7),1,Chalk)

func marker(p,x:int,y:int,h:int):
	var w=maxi(1,roundi(h*.071))
	var fade=clampf(1.-h/90.,0.,1.)*.66
	var fog=Color("eac5ae")
	var dark=Bolt.lerp(fog,fade)
	var red=Poppy.lerp(fog,fade)
	p.poly([Vector2(x-w,y),Vector2(x+6*w,y-1),Vector2(x+9*w,y+3),Vector2(x+1,y+4)],Color("957c80").lerp(fog,.32))
	for i in h:
		var r=roundi(w*(.5+.78*i/h))
		var ink=red if (5*i/h) % 2==0 else Enamel
		p.rect(x-r,y-h+i,r*2+1,1,ink)
		p.rect(x+1,y-h+i,r,1,ink.lerp(dark,.4))
		if i>h*.8 and rng.randf()>.32:p.rect(x-r,y-h+i,rng.randf_range(1.,r),1,Chalk)
	p.rect(x-w-2,y-3,2*w+5,4,dark)
	p.rect(x-w-2,y-4,2*w+5,1,Enamel)
	p.rect(x-w-3,y-h,2*w+7,3,dark)
	p.rect(x-w,y-h-w*2,w*2+1,w*2,dark)
	p.rect(x-w+1,y-h-w*2+1,2*w-1,w+2,Color("ffd580"))
	p.rect(x-w+2,y-h-w*2+2,w-1,w,Color("ffffcd"))
	p.rect(x-w-1,y-h-w*2-1,w*2+3,2,red)
	p.rect(x,y-h-3*w-1,1,w,dark)
	if h>40:
		p.rect(x-w-3,y-h-5,w*2+7,1,dark)
		for u in [-1,1]:
			p.rect(x+u*(w+3),y-h-5,1,6,dark)
		for i in range(3):
			p.rect(x-1,y-h+roundi(.17*h)+roundi(.2*h*i),2,4,dark)
