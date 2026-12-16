extends RefCounted
const Parts=preload("res://world/parts.gd")
var g=Parts.new()
const DARK="29303c"
const RUST="a24c2b"
const TILE="eee1b2"
const BLUE="386675"
const RED="c43e28"
func box(x,y,z,w,h,d,c):g.box(x,y,z,w,h,d,c)
func beam(a,b,w,c):g.beam(a,b,w,c)
func draw(parent):
	for j in 4:
		box(10.5,.085+j*.147,-3.36-j*.411,4.72-j*.12,.156,.46,"bb9270")
		box(10.5,.153+j*.147,-3.151-j*.411,4.69-j*.12,.051,.07,"f6d492")
	for j in 3:
		for x in [8.2,12.72]:
			box(x,.29+j*.13,-3.41-j*.46,.32,.55+j*.26,.47,"6f544c")
			box(x,.60+j*.24,-3.41-j*.46,.36,.107,.57,"bd9264")
	# Ropes and the old wind-battered guard at the north edge.
	for i in range(6):
		var x=1.27+.79*i
		box(x,.34,-6.94,.76,.65,.49,"855e47")
		box(x,.74,-6.94,.736,.16,.54,"d7b68b")
		if i in [0,4,5]:
			box(x,.95,-6.94,.56,.31,.47,"bf8a5f")
	for x in [12.77]:
		box(x,1.22,-3.35,.16,2.42,.16,DARK)
		box(x,2.44,-3.35,.27,.22,.28,"eec765")
	# Faded shade cloth anchored to the old clock office on its sheltered side.
	for i in 23:
		var x=8.23+i*.202
		var t=float(i)/22.
		var ht=2.5-.19*sin(t*PI)
		var col=["a5412a","bd5c3b","c3623e","cc7742","b45536"][i%5]
		if i in [1,2,18,19]:col="e2c08c"
		g.box(x,ht,-4.14,.209,.047,2.12,col,Basis(Vector3.RIGHT,.22))
		box(x,ht-.29,-3.128,.21,.17,.04,col)
		if i%6==0:
			beam(Vector3(x,ht-.06,-3.13),Vector3(x,ht+.18,-4.83),.048,DARK)
	for x in [8.20,12.77]:
		box(x,1.09,-3.19,.089,2.25,.082,DARK)
		beam(Vector3(x,.53,-3.18),Vector3(x,.53,-4.03),.05,RUST)
	for j in range(3):
		var x=8.62+j*.29
		box(x,1.87,-3.152,.27,.55,.04,BLUE)
		box(x,1.72,-3.119,.23,.032,.028,TILE)
	# Water delivery notices on salvaged boards, well to one side of the court.
	g.xform=Transform3D(Basis(Vector3.UP,-.38),Vector3(11.42,0,-2.21))
	for x in [-.86,.86]:
		box(x,.93,.0,.093,1.88,.11,DARK)
		box(x,.28,.0,.13,.57,.15,RUST)
	box(0,1.25,0,2.04,.99,.14,"795238")
	box(0,1.88,.0,2.18,.13,.63,"386567")
	for i in 5:
		var x=-.73+.36*i
		var h=.064*sin(3.7*i)
		g.box(x,1.22+h,.091,.327,.56,.044,["f4d490","c69e62","e6c28b","e09659",TILE][i],Basis(Vector3.BACK,.105*sin(i)))
		for j in 3:box(x,1.39+h-j*.118,.124,.187,.035,.009,DARK)
	# Long plank bench under the shade edge.
	box(.12,.42,.6,1.89,.11,.49,"b06437")
	for x in [-.52,.72]:box(x,.21,.6,.15,.39,.48,DARK)
	g.xform=Transform3D.IDENTITY
	# A second bay by the repair shed. The width of the through lane stays intact.
	for i in 3:
		var x=-10.05+i*.52
		for layer in range(3 if i==0 else 1):
			g.tube(x,.136+layer*.237,.67,.419,.234,"302937",Vector3.UP,19)
			g.tube(x,.249+layer*.237,.67,.237,.021,"675245",Vector3.UP,16)
			g.tube(x,.262+layer*.237,.67,.157,.021,"1a212a",Vector3.UP,16)
	for i in range(8):
		var x=-8.81+.22*i
		box(x,.029,.84,.115,.023,.48,"b29d6e")
	for i in 11:
		var x=1.37+i*.41
		var y=-1.25+.005*i
		g.box(x,.04,-6.01,.195,.028,.18,"96805d",Basis(Vector3.UP,x))
	# A setback tool yard at the salt works. Keep only one surviving piece of the rear roof.
	for i in range(25):
		var x=-3.96+.19*i
		var tint=["6e463a","714840","a96543","995e39","8b644c"][i%5]
		var end=9.02+.034*i
		var d=12.03-end
		g.box(x,2.7+.017*i,(12.03+end)*.5,.194,.118,d+.15,tint,Basis(Vector3.RIGHT,-.03))
		g.box(x,2.78+.017*i,(12.03+end)*.5,.03,.044,d+.18,DARK)
		box(x,1.36,end,.195,2.72+.028*i,.12,"6a5b54" if i%5 else DARK)
	# Give the post office a raised unloading platform at the side, leading to a shaded porch.
	for j in 12:
		box(19.21,.25,13.62+.249*j,2.31,.43,.237,"82543b" if j%3 else "a16b48")
	for x in [18.21,20.23]:
		box(x,1.33,16.15,.134,2.61,.136,DARK)
		box(x,.22,16.14,.27,.53,.27,RUST)
	for j in 13:
		var x=17.96+j*.206
		g.box(x,2.74-.14*sin(j*PI/12.),14.79,.22,.094,3.31,BLUE if j%6!=2 else TILE,Basis(Vector3.RIGHT,.13))
		box(x,2.44-.14*sin(j*PI/12.),16.46,.212,.25,.07,BLUE if j%6!=2 else TILE)
	for j in 15:
		box(13.32+j*.304,.061,15.42+.108*sin(j),.26,.122,.26,"ae7952")
	box(17.61,.093,15.87,.43,.18,1.2,"b57546")
	box(17.87,.155,15.87,.29,.31,1.2,"cd9662")
	g.bake(parent,"Court")
