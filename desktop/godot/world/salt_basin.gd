extends RefCounted
## A flooded loading yard on the old lake floor. Dry banks, the causeway and
## the bases of the pump houses use a single map so the two tides line up.
const Ink = preload("res://art/ink.gd")
const W := 1600
const H := 448
const DUSK := Color("58546a")
const DEEP := Color("384358")
const RUST := Color("a9634d")
const GOLD := Color("ffd08b")
const SALT := Color("ffe0ad")
const SKIN := Color("f3c08b")
const CURRENT = preload("res://shaders/brine.gdshader")
var rng := RandomNumberGenerator.new()
var frame := Ink.new(W, H)
var water := Ink.new(W, H)
var works = preload("res://world/pump_yard.gd").new()


func paint(flood: bool) -> ShaderMaterial:
	rng.seed = 1687
	_bed(flood)
	rng.seed = 924
	_shelves(flood)
	_pipe_walk(flood)
	# The low side of the yard is inside a breached quay. Keep the
	# foundations at the same depth in both studies.
	for site in [
		[186, 151, 28, 61, -.08, 1],
		[259, 164, 37, 49, .02, 0],
		[1048, 149, 40, 36, -.12, 2],
		[1019, 161, 35, 81, -.19, 1],
		[1143, 153, 41, 44, .02, 2],
		[1179, 177, 52, 96, .058, 0],
		[1220, 181, 39, 50, .08, 2],
		[1440, 149, 29, 57, -.18, 1]
	]:
		works.stamp(frame, water, site, flood)
	rng.seed = 207
	_causeway()
	_beacon(697, 137, 44)
	_beacon(743, 164, 78)
	# The water mask also contains each building's mirrored silhouette.
	# Dry patches and walls should never move with the reflected light.
	var mat := ShaderMaterial.new()
	mat.shader = CURRENT
	mat.set_shader_parameter("bed", frame.texture())
	mat.set_shader_parameter("pool", water.texture())
	return mat


func _bed(flood: bool):
	var tone := [
		Color("f5ca9f"),
		Color("ffdfae"),
		Color("f2c99c"),
		Color("dfa47e"),
		Color("db9771"),
		Color("bd8063")
	]
	for y in range(111, 263):
		var t := clampf((y - 117.) / 19., 0., 4.99)
		var c: Color = tone[int(t)].lerp(tone[int(t) + 1], snappedf(fmod(t, 1.), .125))
		frame.rect(0, y, W, 1, c)
	frame.rect(0, 263, W, H - 263, Color("a16e55"))
	for i in 435:
		var y := rng.randi_range(115, 246)
		var x := rng.randi_range(0, W)
		var w := rng.randi_range(3, 46)
		frame.rect(x, y, w, 1, [SKIN, Color("d9a67f"), SALT, Color("e9af86")][i % 4])
	# Two shallow pools connected by narrower arms, with a silt fan at
	# the foot of the old railway. Draw each shoreline in broken contours.
	for x in W:
		var ripple := sin(.027 * x) + .45 * cos(.085 * x) + .19 * sin(.3 * x)
		var shelf := sin(.015 * x + 2.) * 9. + ripple * 3. + sin(x * .046) * 3.
		var top := roundi(126. + shelf * .45)
		var depth := (
			exp(-pow((x - 1116.) / 214., 2.)) * 57. + exp(-pow((x - 361.) / 187., 2.)) * 36.
		)
		var end := roundi(140. + shelf + depth)
		if not flood:
			top += 7
			# Salt records the highest tide in the now exposed mud.
			if depth > 10.:
				frame.rect(x, end - 3, 1, 3, Color("e1ac86"))
				frame.rect(x, end, 1, 2, Color("f9d4a2"))
				if sin(x * .058) > .05:
					frame.rect(x, end - 7, 1, 1, Color("f3c995"))
			end -= 46
		if end <= top:
			continue
		_pool(x, top, end)
		if end - top > 13:
			var edge := end + 1 + roundi(sin(.12 * x) * 1.25) + rng.randi_range(0, 1)
			frame.rect(x, edge, 1, 2, SALT)
			frame.rect(x, edge + 2, 1, 2, Color("cf9072"))
	# A narrow ribbon of residual water wrapping the sandbar.
	for x in range(355, 1169):
		var y := roundi(171. + 13. * sin((x - 438.) * .009) + 3. * cos(.022 * x))
		var h := roundi(8. + 8. * sin(x * .025) + (0. if flood else -11.))
		if h > 1:
			_pool(x, y, y + h)
	for i in 446:
		var x := rng.randi_range(0, W - 15)
		var y := rng.randi_range(124, 201)
		if water.image.get_pixel(x, y).a < .5:
			continue
		var hot := absf(x - 601.) < 36. + (y - 120) * .8
		var c := Color("fff1b0") if hot else Color("b2c7b6")
		var w := rng.randi_range(1, 12)
		if i % 3 == 0:
			c = Color("d5a580")
		if water.image.get_pixel(x + w, y).a > .5:
			water.rect(x, y, w, 1, c)


func _pool(x: int, top: int, end: int):
	for y in range(top, end):
		var depth := snappedf(clampf((y - 118.) / 73., 0., 1.), .05)
		var c := Color("edd8b6").lerp(Color("61929d"), sqrt(depth))
		var gleam := clampf(1. - absf(x - 601.) / (77. + (y - 109.) * 1.52), 0., 1.)
		c = c.lerp(Color("ffd192"), snappedf(gleam, .18))
		if y == end - 1 or y == top:
			c = Color("e9d7ab")
		elif y >= end - 3:
			c = Color("acc0a9")
		water.image.set_pixel(x, y, c)


func _shelves(flood: bool):
	for point: Vector3 in [
		Vector3(59, 167, 108),
		Vector3(316, 142, 79),
		Vector3(1183, 133, 128),
		Vector3(1363, 155, 143),
		Vector3(1502, 179, 110)
	]:
		var width := int(point.z)
		var n := 3 if flood else 6
		for i in n:
			var mid := point.x + sin(i * .7) * width * .12
			var y := point.y + i * 2
			var size := width * (1. - pow(i / float(n), 2.))
			_bank(mid - size * .5, y, size, 2, SALT if i == n - 1 else Color("edbb8e"))
		for j in 14:
			var x := rng.randi_range(point.x - width * .33, point.x + width * .43)
			var ht := rng.randi_range(1, 6)
			_bank(x, point.y - ht + 1, rng.randi_range(3, 9), ht, Color("b97c65"))
	# A broken parapet emerging from the eastern basin.
	for j in 19:
		if j in [3, 4, 12, 13]:
			continue
		var x := 1298 + j * 10
		var y := 182 - j
		_bank(x, y, 10, 4, Color("835d57"))
		_bank(x, y, 10, 1, SKIN)
		if j % 3 == 1:
			_bank(x + 2, y - 6, 2, 7, DEEP)


func _bank(x: float, y: float, w: float, h: float, c: Color):
	frame.rect(x, y, w, h, c)
	water.rect(x, y, w, h, Color.TRANSPARENT)


func _causeway():
	# The upper road kinks around a washout. It grows wider towards town.

	for y in range(117, 228):
		var d: float = y - 117
		var x := 686. + d * .99 + sin(d * .075) * 9.
		var width := 3. + d * .25 + sin(.36 * d) * d * .015
		x += sin(.18 * d) * d * .024
		_bank(x - width, y + 2, 2. * width + rng.randi_range(2, 5), 1, Color("af8269"))
		_bank(x - width, y, 2. * width, 1, Color("dbab80"))
		_bank(x - width, y, 1. + d * .022, 1, SALT)
		for s in [-1., 1.]:
			if rng.randi_range(0, 8) > 0:
				_bank(x + width * .51 * s, y, 1. + d * .022, 1, Color("a37565"))
		if d > 15.:
			_bank(x + rng.randf_range(-width, width), y, 1. + d * .039, 1, Color("c79876"))
		if y in [123, 129, 138, 152, 171, 196, 224]:
			_bank(x - width, y - 3. - d * .045, 1. + d * .028, 4. + d * .045, DUSK)
			_bank(x - width, y - 3. - d * .045, 1. + d * .028, 1, GOLD)

	# Two abandoned trucks, their roofs still above the salt.
	for q in [Vector2(776, 196), Vector2(794, 201)]:
		_bank(q.x - 7, q.y - 4, 16, 5, DUSK)
		_bank(q.x - 5, q.y - 8, 9, 4, RUST)
		_bank(q.x - 6, q.y - 9, 12, 1, SKIN)
		_bank(q.x + 1, q.y - 7, 4, 3, DEEP)


func _beacon(x: int, y: int, h: int):
	var w := roundi(h * .084)
	for i in h:
		var half := roundi(w * (.56 + .58 * i / h))
		var cream := int(6. * i / h) % 2 == 1
		_bank(x - half, y - h + i, 2 * half + 1, 1, SALT if cream else Color("be573e"))
		_bank(x + 1, y - h + i, half, 1, Color("c39c82") if cream else Color("854854"))
	_bank(x - w - 3, y - 3, w * 2 + 7, 4, DUSK)
	_bank(x - w - 3, y - h - 2, w * 2 + 7, 4, DEEP)
	_bank(x - w + 1, y - h - 8, w * 2 - 1, 7, RUST)
	_bank(x - w + 2, y - h - 7, w * 2 - 3, 5, Color("fff4a1"))
	_bank(x - w, y - h - 9, 2 * w + 1, 2, DEEP)
	_bank(x, y - h - 15, 1, 6, DUSK)
	for s in [-1., 1.]:
		_bank(x + s * (w + 2), y - h - 6, 1, 6, DUSK)


func _pipe_walk(flood: bool):
	# A fallen pipe rack connects the two pump sheds. Running it into
	# the water and out again lets the viewer infer the floor level.
	for x in range(960, 1285):
		var drop := minf(19., absf(x - 1040.) * .27)
		var y := roundi(122. + drop)
		if x > 1081:
			y = roundi(148. - minf(32., (x - 1081) * .39))
		if x > 1210:
			y = roundi(137. + (x - 1210) * .37)
		if x < 991:
			y = roundi(152. - (x - 960) * .64)
		if (x >= 1085 and x < 1097) or (x >= 1249 and x < 1258):
			continue
		var line := 146 + roundi((x - 1040) * .105) + (17 if not flood else 0)
		if x % 18 == 0 and line > y:
			_bank(x, y, 3, line - y, Color("78646b"))
			_bank(x, y, 1, line - y, Color("cb8f6b"))
			if flood:
				for k in 9:
					var xx := x + int(sin(k * 2.3) * 2.)
					if water.image.get_pixel(xx, line + k).a > .5:
						water.rect(xx, line + k, 2, 1, Color("697582"))
		if y < line:
			_bank(x, y, 1, 3, Color("83585a"))
			_bank(x, y, 1, 1, Color("e1a377"))
			if x < 1075 or x > 1107:
				_bank(x, y - 5, 1, 1, Color("8c6260"))
				if x % 8 == 0:
					_bank(x, y - 5, 1, 5, Color("8c6260"))
	# One old service cable survives over the missing span.
	for j in 105:
		var u := j / 104.
		var y := roundi(109. + 17. * u + 10. * sin(PI * u))
		_bank(1030 + j, y, 1, 1, Color("886867"))
	_bank(1050, 118, 2, 12, Color("886867"))
	_bank(1133, 123, 2, 8, Color("886867"))
