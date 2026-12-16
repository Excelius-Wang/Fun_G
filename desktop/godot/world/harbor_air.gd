extends RefCounted
## Each strip belongs to the same parallax plane as its landmark. Only thin
## transparent strips change. No rebuilding the harbour textures per frame.
const Ink = preload("res://art/ink.gd")
const W := 1600
const H := 448
const WING := Color("514153")
var wind: Array[Sprite3D] = []
var birds := Ink.new(W, 74)
var lamps := Ink.new(W, 36)
var sky_tex: ImageTexture
var lamp_tex: ImageTexture
var painted := -1


func overlay(plane: Sprite3D, tex: ImageTexture, top: int, depth: float) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = tex
	s.pixel_size = 1. / 32.
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.position = Vector3(0, (H * .5 - top - tex.get_height() * .5) / 32., depth)
	plane.add_child(s)
	return s


func build(planes: Array[Sprite3D], clouds: Array):
	for j in clouds.size():
		var tex: ImageTexture = clouds[j].texture()
		for i in 2:
			wind.append(overlay(planes[0], tex, 0, .1 + j * .15))
	sky_tex = birds.texture()
	lamp_tex = lamps.texture()
	overlay(planes[1], sky_tex, 28, .5)
	overlay(planes[3], lamp_tex, 87, .25)


func tick(t: float):
	for i in wind.size():
		var drift := floorf(fposmod(t * (2.5 if i < 2 else 6.), W))
		wind[i].position.x = (drift - W * (i % 2)) / 32.
	var frame := floori(t * 15.)
	if frame == painted:
		return
	painted = frame
	birds.image.fill(Color.TRANSPARENT)
	lamps.image.fill(Color.TRANSPARENT)
	for v in [Vector3(114, 55, 22), Vector3(787, 62, -17), Vector3(1454, 78, 21)]:
		flock(v, t)
	for v in [Vector2(320, 116), Vector2(390, 93), Vector2(442, 108)]:
		if fposmod(t + v.x * .001, 3.6) < .35:
			lamps.rect(v.x - 3, v.y - 88, 6, 4, Color("f27142"))
			lamps.rect(v.x - 1, v.y - 87, 3, 2, Color("fff7d7"))
	sky_tex.update(birds.image)
	lamp_tex.update(lamps.image)


func flock(v: Vector3, t: float):
	var lead := fposmod(v.x + v.z * t, W)
	for j in range(5 if v.z > 0 else 3):
		var wing_side := 1 if j % 2 == 0 else -1
		var offset := float(j + 1) * .5
		var x := lead - signf(v.z) * offset * 16. + cos(t * 1.2 + j) * 2.
		var y := v.y - 28. + wing_side * offset * 4.8 + sin(t * .72 + j * .47) * 4.1
		var at := Vector2(roundf(x), roundf(y))
		var phase := t * 9. + v.x + j * 1.53
		# Alternate a few wing beats with a long glide.
		var tip := roundf(sin(phase) * 3.) if sin(.28 * phase + j) > .0 else -2.
		birds.rect(at.x - 1, at.y, 3, 1, WING)
		for s in [-1., 1.]:
			var elbow := at + Vector2(s * 2., minf(tip * .65, -1.))
			birds.line(at, elbow, WING)
			birds.line(elbow, at + Vector2(s * (5. - absf(tip) * .46), tip), WING)
