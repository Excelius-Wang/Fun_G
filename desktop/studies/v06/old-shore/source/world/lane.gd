extends RefCounted
const BLACK="202934"
const PALE="f3ebcf"
const LIME="d3cfb3"
const VERMILION="d33621"
const RUST="814043"
const TEAL="25696e"
const TIN="75aba4"
const MINERAL="2d4a62"

func shed(g):
	# The canopy uses one folded, patched sail with a broad oxidised blue hem.
	for i in 21:
		var x=-3.974+i*.182
		var h=.048*sin(.82*i)+.02*sin(i*3.)
		var cloth=[LIME,PALE,"d4d0a4","e6d7a5","e6d7a5","decb99","d4d2b1"][i%7]
		if i in [3,4,5,6,18]:cloth=TEAL
		g.box(x,2.95+h,.84,.192,.069,1.74,cloth,Basis(Vector3.RIGHT,.24))
		g.box(x,2.63+h,1.65,.19,.21,.062,cloth)
		g.box(x,2.54+h,1.68,.19,.066,.062,MINERAL)
	# Round tyre mounted on a welded fork, two scraps once painted with road markings.
	for x in [-.96,.46]:
		g.box(x,4.54,.79,.12,1.57,.13,BLACK)
		g.beam(Vector3(x,5.,.8),Vector3(x,4.29,-.47),.08,BLACK)
	for s in [-1.,1.]:
		g.box(-.25+s*1.53,4.69,1.11,1.92,.61,.16,MINERAL)
		g.box(-.25+s*1.54,4.73,1.22,1.76,.42,.095,TIN)
		for j in 3:
			g.box(-.25+s*(1.36+j*.36),4.74,1.28,.16,.39,.056,PALE,Basis(Vector3.BACK,-.43*s))
	g.tube(-.25,4.72,1.26,1.04,.41,BLACK,Vector3.BACK,24)
	g.tube(-.25,4.72,1.49,.69,.07,"edcc96",Vector3.BACK,22)
	g.tube(-.25,4.72,1.55,.54,.06,VERMILION,Vector3.BACK,22)
	g.tube(-.25,4.72,1.6,.22,.07,BLACK,Vector3.BACK)
	for i in 24:
		var a=i*TAU/24
		g.box(-.25+cos(a),4.72+sin(a),1.28,.14,.15,.44,"333845",Basis(Vector3.BACK,a))
		if i%4==0:
			g.tube(-.25+.39*cos(a),4.72+.39*sin(a),1.61,.088,.09,BLACK,Vector3.BACK,6)
	# A repair panel on the far side. Leave a little of its original paint.
	for j in 8:
		g.box(4.38,2.2,-3.27+j*.36,.075,1.24,.35,[TIN,TEAL,TEAL,TIN][j%4])
		g.box(4.42,2.,-3.27+j*.36,.036,.21,.35,PALE)
	for y in [1.55,2.86]:g.box(4.41,y,-2.08,.12,.09,2.93,BLACK)

func booth(g):
	# Two rounded ends of the lane island, broken off at the old ticket office.
	g.box(4.54,.115,.34,6.6,.21,1.39,"ac9178")
	for x in [1.24,7.84]:
		g.tube(x,.12,.34,.7,.215,"cfbaa0",Vector3.UP,18)
		for i in range(6):
			g.box(x-.49+i*.2,.235,.56,.166,.026,.59,VERMILION if i%2==0 else LIME,Basis(Vector3.UP,.3))
	for i in 19:g.box(1.37+.354*i,.12,1.04,.354,.19,.044,BLACK if i%2==0 else "d1aa55")
	# The old ticket window now serves noodles.
	g.box(4.10,1.39,.245,4.50,2.59,.51,"284949")
	g.box(4.10,1.42,.53,4.39,1.46,.065,BLACK)
	g.box(4.10,1.48,.576,4.15,1.18,.052,"854031")
	g.box(4.10,1.48,.61,4.09,.95,.052,"432d35")
	g.box(4.10,.55,.53,4.55,.83,.14,TEAL)
	for j in range(21):
		var x=2.12+j*.196
		g.box(x,.51,.64,.186,.55,.054,[TEAL,TEAL,TIN,"377877","377877"][j%5])
	for x in [1.92,2.8,4.81,6.27]:
		g.box(x,1.49,.67,.105,1.69,.124,LIME)
	for x in [2.32,5.54]:
		g.box(x,1.46,.68,.72,.94,.064,"ffc061" if x<3 else "417577")
		g.box(x,1.48,.73,.72,.063,.056,BLACK)
		g.box(x,1.51,.732,.045,.93,.053,BLACK)
	g.box(3.99,.86,.78,4.42,.14,.9,"824137")
	g.box(4.,.957,.78,4.58,.109,1.02,"ecd69f")
	g.box(4.,.846,1.28,4.62,.085,.053,"faf0c6")
	for j in 8:
		g.box(3.+.18*j,1.45,.646,.105,.21+.04*(j%3),.068,[VERMILION,PALE,TEAL,"e29b43"][j%4])
	g.box(3.74,1.327,.69,1.73,.065,.17,"d89d61")
	g.box(3.86,1.693,.694,1.91,.098,.085,"ffdd85")
	# A stack of old toll slips on the ledge.
	for j in 5:
		g.box(4.8,1.025+j*.021,1.,.345,.026,.39,LIME if j%2 else PALE,Basis(Vector3.UP,j*.078))
	g.tube(2.36,1.22,1.,.24,.37,"758489")
	g.tube(2.36,1.426,1.,.273,.066,LIME)
	g.tube(2.36,1.507,1.,.091,.093,BLACK)
	for j in 4:
		g.box(4.8,1.122,.87+.076*j,.32,.015,.025,"8d5541",Basis(Vector3.UP,.28))
	g.tube(5.079,1.164,.98,.105,.28,"9f4136")
	for j in range(5):
		g.box(5.03+j*.024,1.44,.966,.018,.45,.021,PALE,Basis(Vector3.BACK,.34-.12*j))
	for x in [3.16,4.15]:
		g.tube(x,.518,1.74,.29,.125,RUST)
		g.tube(x,.59,1.74,.25,.043,"da7848")
		for k in [-1.,1.]:
			g.beam(Vector3(x,.55,1.74),Vector3(x+.21*k,.07,1.74),.08,BLACK)
	# Broad overhanging canopy with two-tone, enamelled trim.
	for f in [[2.47,6.15,.19,2.,BLACK],[2.61,6.25,.24,2.13,TEAL],[2.77,6.32,.11,2.15,PALE],[2.88,6.,.125,2.02,TIN]]:
		g.box(4.31,f[0],.43,f[1],f[2],f[3],f[4])
	for j in 14:
		g.box(1.63+.406*j,2.956,.46,.031,.032,1.86,"538688")
	for x in [1.56,7.02]:
		g.box(x,1.39,.32,.145,2.5,.15,MINERAL)
		g.beam(Vector3(x,1.7,.32),Vector3(x,2.43,1.42),.09,TIN)
	# Old red-white lifting arm pinned under the overhang as a curtain rail.
	var a=Vector3(1.53,2.22,1.33)
	g.box(1.54,1.16,1.25,.5,2.19,.48,"cf5f31")
	for j in 13:
		g.box(1.63+j*.39,2.22,1.34,.39,.175,.12,PALE if j%2 else VERMILION)
	g.tube(a.x,a.y,1.48,.23,.18,BLACK,Vector3.BACK)
	g.tube(a.x,a.y,1.59,.13,.05,LIME,Vector3.BACK)
	for j in 6:
		var x=2.325+j*.666
		var y=1.91+.045*cos(j*3.)
		g.box(x,y+.079,1.38,.636,.361,.038,"23445a" if j!=2 else TEAL)
		g.box(x,y-.043,1.407,.631,.05,.028,LIME)
		for k in [-1.,1.]:
			g.box(x+k*.173,2.126,1.409,.054,.183,.039,TIN)
	# Dead lane lamps and their shrouds. No active go/stop instruction.
	g.box(7.17,2.1,.94,.15,3.81,.14,BLACK)
	g.box(7.17,3.26,.99,.65,1.39,.32,"243140")
	for j in [2.99,3.56]:
		g.tube(7.17,j,1.19,.249,.13,"6a625c",Vector3.BACK,14)
		g.tube(7.17,j,1.267,.198,.034,"352d39",Vector3.BACK,14)
		g.box(7.17,j+.24,1.27,.513,.077,.43,BLACK)
