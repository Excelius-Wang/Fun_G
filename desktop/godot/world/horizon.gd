extends RefCounted
## The ridge, receding salt pan and dry berth slide at different speeds.
## Between the beacons and the pumping yard the open flats carry the light.
const Ink = preload("res://art/ink.gd")
const W := 1600
const H := 448
const SCROLL := [.032, .096, .164, .248]
const RUST := Color("af6b57")
const ROCK := Color("955861")
const SHADOW := Color("5f4756")
const IRON := Color("5e4855")
const CREAM := Color("ffdf98")
const LIGHT := Color("ffbd75")
var flooded := false
var states: Array[ShaderMaterial] = []
var rng := RandomNumberGenerator.new()
var air := preload("res://world/harbor_air.gd").new()
var clouds := [Ink.new(W, 96), Ink.new(W, 96)]
var planes: Array[Sprite3D] = []


func layer(cam: Camera3D, p):
	var sprite := Sprite3D.new()
	sprite.texture = p.texture()
	sprite.pixel_size = 1. / 32.
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.position = Vector3(0, 2.5, -90 + planes.size() * 2)
	cam.add_child(sprite)
	planes.append(sprite)


func set_visible(show: bool) -> void:
	for sp in planes:
		sp.visible = show


func follow(x: float, y: float, px: float, t: float):
	air.tick(t)
	states[int(flooded)].set_shader_parameter("clock", t)
	for i in planes.size():
		planes[i].position.x = -snappedf(x * SCROLL[i], 1. / px)
		planes[i].position.y = 2.5 - snappedf(clampf(y, -5., 6.) * (i + 1) * .036, 1. / px)


func sky(p):
	var palette := [
		Color("608a95"), Color("95afb0"), Color("e7bb9f"), Color("ffc18c"), Color("ffda99"), CREAM
	]
	for y in 150:
		var b := clampf((y - 25.) / 17., 0., 4.99)
		var tint: Color = palette[int(b)].lerp(palette[int(b) + 1], floorf(fmod(b, 1.) * 5.) / 5.)
		p.rect(0, y, W, 1, tint)
	for v in [
		Vector3(78, 51, 190),
		Vector3(267, 70, 146),
		Vector3(372, 47, 233),
		Vector3(972, 34, 116),
		Vector3(1338, 53, 157),
		Vector3(1511, 63, 144)
	]:
		cloud(clouds[0 if v.y < 59 else 1], v.x, v.y, v.z)
	# Thin warm veil in the gap. Keep cloud edges outside the centre.
	for y in range(27, 110):
		var shade: Color = p.image.get_pixel(601, y)
		for x in range(490, 713):
			var d := Vector2(x - 601, y - 78).length()
			var t := snappedf((1. - smoothstep(18., 104., d)) * .62, .063)
			p.image.set_pixel(x, y, shade.lerp(Color("ffe2a7"), t))
	p.oval(Vector2(601, 78), 25, 25, Color("ffdb94"))
	p.oval(Vector2(601, 78), 22, 22, Color("fff7ce"))
	for j in 24:
		var x := rng.randi_range(0, W)
		var y := rng.randi_range(46, 93)
		if abs(x - 593) > 60:
			p.rect(x, y, rng.randi_range(6, 48), 1, CREAM if y > 72 else Color("fac38b"))
	for j in 2:
		var col: Color = [Color("f5c498"), Color("dfa387")][j]
		var noise := 0.
		for x in W:
			noise = clampf(noise + rng.randf_range(-.86, .86), -4., 4.)
			var wave := sin(x * .023 + j) * 9. + cos(x * .064 + j * 4.) * 4. + sin(x * .129) * 1.7
			var top := roundi(96. + (noise + wave) * .68 + j * 9. + sin(x * .011 + 1.2) * 6.)
			var valley := exp(-pow((x - 675.) / 224., 2.))
			top += roundi(valley * 8.)
			p.rect(x, top, 1, 146 - top, col.lerp(Color("ffdcaa"), valley * .74))
			if x % 3 == 0 and valley < .51:
				p.rect(x, top, 3, 1, LIGHT if not j else Color("e39770"))


func cloud(p, x: int, y: int, w: int):
	var t := Color("aea1a0") if y < 60 else Color("d3967e")
	var clusters: Array[Vector3] = []
	for i in 12:
		var cx := x + int(w * (i / 11. - .5))
		var r := rng.randi_range(3, 10) + int(sin(i * PI / 11.) * w * .044)
		clusters.append(Vector3(cx, y - r * .43, r))
	for layer_id in 3:
		for blob in clusters:
			var r := blob.z
			var point := Vector2(blob.x, blob.y)
			match layer_id:
				0:
					p.oval(point, r * 1.74, r, Color("ffd19a"))
				1:
					p.oval(point + Vector2(-2, -2), r * 1.68, r * .98, t)
				2:
					p.oval(point + Vector2(5, r * .41), r * 1.46, r * .33, Color("eaa078"))
	p.rect(x - w * .5, y, w, 3, Color("f6b17e"))
	p.rect(x - w * .54, y + 3, w * 1.12, 1, CREAM)
	for i in 8:
		p.rect(
			x + rng.randi_range(-w / 2, w / 3),
			y + rng.randi_range(-6, 7),
			rng.randi_range(7, 42),
			1,
			Color("ffce8a")
		)


func _far_side(p):
	# Leave the warm middle of the lake open. Clusters at either end
	# suggest the extent of the old port without ringing it with towers.
	for district in [Vector2(220, 34), Vector2(1382, 31)]:
		for i in 15:
			var x := roundi(district.x + rng.randf_range(-88., 88.))
			var h := roundi(rng.randf_range(.11, 1.) * district.y)
			var w := rng.randi_range(4, 17)
			var mist := Color("c08b81").lerp(Color("f9bf91"), rng.randf_range(.08, .56))
			p.rect(x, 115 - h, w, h, mist)
			p.rect(x, 115 - h, 2, h, Color("efb287"))
			if i % 4 == 0:
				p.rect(x + w * .4, 109 - h, 2, 7, mist)
	for i in 4:
		var mist := Color("edb990").lerp(Color("f6cf9f"), i * .24)
		for x in range(0, W, 5):
			p.rect(x, 106 + i * 2 + sin(x * .065 + i) * 1.4, 6, 3, mist)
	# Distant White Salt Port crane silhouettes barely legible in warm dust haze (far right NE horizon).
	var crane_tint := Color("c79385")
	for cx in [1285, 1340, 1412]:
		p.rect(cx, 88, 2, 27, crane_tint)
		p.rect(cx + 8, 92, 2, 23, crane_tint)
		p.line(Vector2(cx, 89), Vector2(cx + 22, 81), crane_tint, 2)
		p.line(Vector2(cx + 10, 93), Vector2(cx + 22, 81), Color("d59f89"), 1)
	# The old railway thins into haze before the first collapsed span.
	for i in 8:
		var x := 161 + i * 39
		var y := 64 + i * 4
		var tint := Color("836674").lerp(Color("dd9b79"), i * .095)
		p.rect(x, y, 40, 3, tint)
		p.rect(x, y, 39, 1, Color("f5af7d"))
		p.rect(x + 6, y + 3, 4, 112 - y, tint)
		p.line(Vector2(x + 8, y + 11), Vector2(x + 16, y + 2), tint, 2)
		p.line(Vector2(x + 8, y + 11), Vector2(x, y + 2), tint, 2)
		if i % 2 == 0:
			p.rect(x + 8, y - 12, 1, 12, tint)
			p.rect(x + 6, y - 11, 6, 1, tint)
	p.line(Vector2(471, 93), Vector2(491, 108), Color("c58c7a"), 3)
	for i in 6:
		p.rect(461 + i * 3, 96, 1, rng.randi_range(3, 13), Color("b28379"))


func _stranded(p):
	# The keel rests on a tongue of dry salt. This ship has not floated
	# for generations, even when the lower foundations fill with brine.
	for j in 18:
		var w := 196 - j * 6
		p.rect(
			383 - w * .5 + sin(j * .8) * 8.,
			169 + j,
			w,
			1,
			Color("deb48b") if j > 6 else Color("ae7862")
		)
	p.poly(
		[
			Vector2(313, 143),
			Vector2(407, 149),
			Vector2(469, 129),
			Vector2(447, 167),
			Vector2(327, 171)
		],
		IRON
	)
	p.poly(
		[
			Vector2(321, 158),
			Vector2(404, 163),
			Vector2(454, 149),
			Vector2(447, 167),
			Vector2(328, 171)
		],
		RUST
	)
	p.line(Vector2(313, 143), Vector2(407, 149), LIGHT)
	p.line(Vector2(407, 149), Vector2(469, 129), LIGHT)
	for i in 15:
		p.rect(332 + i * 5, 151 + i * .2, 3, 2, LIGHT if i % 3 else ROCK)
		p.rect(333 + i * 5, 154 + i * .2, 1, rng.randi_range(3, 11), ROCK)
	p.oval(Vector2(449, 143), 3, 3, RUST)
	p.oval(Vector2(449, 143), 2, 2, IRON)
	p.line(Vector2(350, 132), Vector2(339, 105), RUST, 9)
	p.line(Vector2(335, 105), Vector2(344, 102), SHADOW, 3)
	for i in 2:
		var x := 330 + 14 * i
		var y := 135 - 12 * i
		var w := 59 - 18 * i
		p.rect(x, y, w, 12, ROCK)
		p.rect(x - 3, y - 2, w + 6, 3, IRON)
		p.rect(x - 3, y - 3, w + 6, 1, CREAM)
		for j in range(3, w - 4, 6):
			p.rect(x + j, y + 3, 4, 5, IRON)
			p.rect(x + j, y + 3, 3, 2, LIGHT if j % 4 == 1 else Color("887382"))
	for mast in [Vector2(320, 116), Vector2(390, 93), Vector2(442, 108)]:
		var y := 135 if mast.x > 423 else 145
		p.line(mast, Vector2(mast.x + 4, y), IRON, 2)
		p.rect(mast.x - 5, mast.y + 6, 12, 2, SHADOW)
		p.line(mast + Vector2(0, 4), Vector2(mast.x - 21, y), SHADOW)
		p.line(mast + Vector2(0, 4), Vector2(mast.x + 24, y), SHADOW)
	for j in 56:
		p.rect(
			rng.randi_range(308, 453),
			rng.randi_range(166, 189),
			rng.randi_range(3, 21),
			1,
			Color("d8a884") if j % 3 else CREAM
		)


func _bank(p):
	for x in range(W):
		var y := roundi(216. + 4. * sin(x * .026) + 6. * sin(x * .013) + 2. * cos(x * .087))
		p.rect(x, y, 1, H - y, Color("bd8668"))
		p.rect(x, y, 1, 3, Color("d9a67d"))
		var ridge := roundi(204. + 9. * sin(x * .011) + 3. * sin(x * .035))
		if y > ridge:
			p.rect(x, ridge, 1, y - ridge, Color("d79973"))
			p.rect(x, ridge, 1, 1, Color("ecc18a"))
	for i in 243:
		var x := rng.randi_range(0, W)
		var y := rng.randi_range(217, 243) + sin(x * .026) * 5.
		p.rect(
			x,
			y,
			rng.randi_range(2, 14),
			rng.randi_range(2, 7),
			[ROCK, SHADOW, RUST, Color("cd946d")][i % 4]
		)


func set_flood(enabled: bool):
	flooded = enabled
	planes[2].material_override = states[int(enabled)]


func build(cam: Camera3D):
	rng.seed = 479
	var p := Ink.new(W, H)
	sky(p)
	layer(cam, p)
	p = Ink.new(W, H)
	_far_side(p)
	layer(cam, p)
	# Give the two tide studies precisely the same position and projection.
	layer(cam, Ink.new(W, H))
	for wet in [false, true]:
		states.append(preload("res://world/salt_basin.gd").new().paint(wet))
	set_flood(false)
	p = Ink.new(W, H)
	_stranded(p)
	_bank(p)
	layer(cam, p)
	air.build(planes, clouds)
