extends RefCounted
## Old shore coat, a rope strap and the surveyor's scarf. All artwork uses
## local pixel coordinates around the hip, in a 64 by 84 animation cell.
const Ink = preload("res://art/ink.gd")
const LINE = Color("211c2a")
const UMBER = Color("472938")
const HAIR = Color("34212e")
const CHESTNUT = Color("713738")
const RIM = Color("b76738")
const SKIN = Color("ef9864")
const SHADE = Color("b4573e")
const SUN = Color("ffce89")
const COAT = Color("35626a")
const FOLD = Color("213747")
const PATINA = Color("6c9687")
const SAND = Color("d7ad70")
const CLOTH = Color("a47758")
const STRING = Color("ffdc8e")
const RED = Color("b6362a")
const RUST = Color("792338")
const FIRE = Color("fa642e")
const BAG = Color("915334")
const BOOT = Color("593338")
const KNEE = Color("464059")
const METAL = Color("959285")
const HEM = Color("192633")
const Map = preload("res://world/streets.gd")
const CELL_H = 84
const PIXELS_PER_UNIT := 40.
const CYCLE_METRES := 1.68
const RUN_CYCLE_METRES := CYCLE_METRES * 1.5
const POSES := 20
const CONTACT := .45
# A foot crosses roughly the same distance under the hip during stance.
# The remaining frames allow both feet to leave the road.
const RUN_CONTACT := CONTACT * CYCLE_METRES / RUN_CYCLE_METRES
var c
var mid: Vector2
var side: float
var back: bool
var sway: float
var lift: float
var lean: float
var breeze: float
var moving: bool
var running: bool
var phase: float
var stride_px: float
var body_shift: float
var side_ground: float
var depth_ground: float


func stroke(a: Vector2, b: Vector2, w: int, tint: Color):
	c.line(a, b, LINE, w + 2)
	c.line(a, b, tint, w)


func shape(pts: Array, tint: Color):
	var xy := PackedVector2Array()
	for p in pts:
		xy.append(mid + p)
	c.poly(xy, tint)


func r(x: int, y: int, w: int, h: int, color: Color):
	c.rect(mid.x + x, mid.y + y, w, h, color)


func limb(a: Vector2, b: Vector2, thigh: float, cuff: float, color: Color):
	var cross := (b - a).normalized().orthogonal()
	for outline: float in [1., 0.]:
		var u := cross * (thigh + outline)
		var v := cross * (cuff + outline)
		c.poly([a - u, a + u, b + v, b - v], LINE if outline else color)


# One stance and one swing for each foot per cycle. During contact the shoe
# travels backwards by exactly the distance the body moved in the world.
func leg(signum: float):
	var t := fposmod(phase / TAU + (.5 if signum < 0. else 0.), 1.)
	var contact := RUN_CONTACT if running else CONTACT
	var planted := t < contact
	var u := clampf((t - contact) / (1. - contact), 0., 1.)
	var step := .5 * contact - t if planted else contact * (smoothstep(0., 1., u) - .5)
	var swing := sin(PI * u) if moving else 0.
	var travel := step * stride_px if moving else -signum * 2.3
	var heel_lift := 5. * swing
	if running:
		# Fold the heel back first, then swing the knee through before landing.
		travel -= 6. * swing * (1. - u)
		heel_lift += 14. * swing * (1. - u)
	var width := 4.4 * (1. - .72 * side)
	var hip := Vector2(32. + signum * width + body_shift, mid.y + 19.)
	var near := signum > 0.
	var ground := Vector2(
		32. + signum * width + travel * side_ground,
		64. + travel * depth_ground - heel_lift + signum * 1.65 * side
	)
	var knee := hip.lerp(ground, .5) + Vector2(side * (2.3 + 5.2 * swing), -1.7 * swing)
	if running:
		knee += Vector2(side * 4., -4. * u) * swing
	var trouser := KNEE if near else FOLD
	limb(hip, knee, 4.35, 3.18, trouser)
	limb(knee, ground - Vector2(0, 2), 3.25, 2.19, HEM)
	c.line(hip + Vector2(-2, 1), knee - Vector2(2, 2), CLOTH if near else COAT, 1)
	c.rect(knee.x - 2, knee.y - 1, 5, 3, BOOT if near else FOLD)
	c.rect(knee.x - 2, knee.y - 1, 4, 1, RIM if near else METAL)
	var heel := ground + Vector2(-2.2 * side, 0)
	var roll := sin(TAU * u) * 2.2 if moving else 0.
	var toe := ground + Vector2(4.8 * side + signum * 1.3 * (1. - side), .65 + roll)
	var ankle := knee.lerp(ground, .58)
	limb(ankle, ground, 3.23, 2.72, BOOT if near else HAIR)
	c.rect(ankle.x - 3, ankle.y, 6, 2, BAG)
	c.rect(ankle.x - 3, ankle.y, 2, 1, SUN)
	c.oval(ground, 3.5, 2.95, LINE)
	stroke(heel, toe, 4, BOOT)
	c.line(heel + Vector2(0, -1), toe - Vector2(1, 1), RIM if near else CHESTNUT)
	c.line(heel + Vector2(-1, 2), toe + Vector2(1, 2), LINE, 2)


func arm(signum: float):
	var swing := -signum * sway
	var spread := signum * (8. - side * 4.4)
	var shoulder := mid + Vector2(spread + side * swing * 1.6, 6. + signum * body_shift * .6)
	var elbow := (
		shoulder
		+ Vector2(signum * (2.4 - side) + side * (swing * 4. - 2.4), 8.7 + swing * (1. - side))
	)
	var palm := elbow + Vector2(side * (3.7 + swing * 4.4), 6.8 - maxf(0., swing) * 3.2)
	if running:
		elbow = shoulder + Vector2(signum * 2. + side * (swing * 7. - 3.), 7. - 2. * absf(swing))
		palm = elbow + Vector2(side * 6. - signum * 3.5, 1. - swing * 6.)
	var key := signum > 0.
	limb(shoulder, elbow, 3.83, 2.78, COAT if key else FOLD)
	c.oval(elbow, 3., 3., FOLD)
	limb(elbow, palm, 2.91, 2.01, PATINA if key else COAT)
	c.line(shoulder + Vector2(-2, 0), elbow - Vector2(2, 2), PATINA if key else COAT)
	c.rect(elbow.x - 2, elbow.y, 4, 1, CLOTH)
	c.rect(palm.x - 2, palm.y - 2, 5, 2, SAND if key else BAG)
	c.oval(palm + Vector2(0, 1), 2.65, 3., LINE)
	c.oval(palm, 2., 2., BOOT)
	c.rect(palm.x - 1, palm.y, 2, 1, RIM)


func coat():
	var wind := Vector2(-2. * side - absf(sway) * 2.8, sin(phase - .74) * 1.4)
	if running:
		wind += Vector2(-4. * side, -3.)
	shape(
		[
			Vector2(-7, 0),
			Vector2(7, 0),
			Vector2(10, 8),
			Vector2(7, 15),
			Vector2(11, 26),
			Vector2(3, 25),
			Vector2(-1, 22),
			Vector2(-4, 28) + wind,
			Vector2(-12, 25) + wind,
			Vector2(-7, 12)
		],
		LINE
	)
	shape(
		[
			Vector2(-5, 2),
			Vector2(5, 2),
			Vector2(8, 8),
			Vector2(5, 15),
			Vector2(9, 24),
			Vector2(3, 22),
			Vector2(0, 18),
			Vector2(-5, 26) + wind,
			Vector2(-10, 24) + wind,
			Vector2(-5, 13)
		],
		COAT
	)
	shape(
		[
			Vector2(0, 3),
			Vector2(5, 4),
			Vector2(5, 15),
			Vector2(9, 24),
			Vector2(3, 22),
			Vector2(0, 17)
		],
		FOLD
	)
	c.line(mid + Vector2(-5, 9), mid + Vector2(-9, 23) + wind, PATINA, 2)
	c.line(mid + Vector2(-9, 24) + wind, mid + Vector2(-5, 25) + wind, SAND)
	r(-6, 14, 13, 4, LINE)
	r(-6, 15, 12, 1, BAG)
	r(2, 14, 3, 3, STRING)
	shape(
		[
			Vector2(-11, 6),
			Vector2(-6, 0),
			Vector2(4, 0),
			Vector2(10, 4),
			Vector2(9, 9),
			Vector2(5, 6),
			Vector2(1, 10),
			Vector2(-5, 8),
			Vector2(-9, 11)
		],
		CLOTH
	)
	shape(
		[
			Vector2(-11, 5),
			Vector2(-5, 0),
			Vector2(6, 0),
			Vector2(9, 5),
			Vector2(2, 4),
			Vector2(-3, 7)
		],
		SAND
	)
	r(-8, 4, 6, 1, STRING)
	var buckle := mid + Vector2(-5. + side * 2., 16)
	stroke(mid + Vector2(6, 3), buckle, 2, BOOT)
	c.line(mid + Vector2(5, 3), buckle - Vector2(1, 1), RIM)
	r(-2, 10, 3, 2, STRING)


func satchel():
	var base := mid + Vector2(-7. - side * 1.6 + sin(phase - .65) * 1.6, 17. - absf(lift) * 1.4)
	if back:
		base.x += 3
	c.oval(base, 6, 5, LINE)
	c.rect(base.x - 5, base.y - 4, 10, 9, BOOT)
	c.rect(base.x - 4, base.y - 3, 8, 7, BAG)
	c.rect(base.x - 5, base.y - 4, 10, 3, CLOTH)
	c.rect(base.x - 4, base.y - 4, 7, 1, SUN)
	c.rect(base.x - 5, base.y - 1, 10, 2, UMBER)
	c.rect(base.x - 1, base.y - 2, 2, 4, HAIR)
	c.rect(base.x - 1, base.y - 1, 2, 2, STRING)


func face():
	var anchor := mid
	mid.x += roundf(side * 2.)
	# Tousled hair, tied up on the left, one long forelock.
	c.oval(mid + Vector2(0, -6), 7., 8., LINE)
	c.oval(mid + Vector2(-1, -7), 6., 7., HAIR)
	shape(
		[
			Vector2(-4, -11),
			Vector2(-11, -8),
			Vector2(-8, -6),
			Vector2(-12, -2),
			Vector2(-6, -3),
			Vector2(-9, 1),
			Vector2(-2, -2)
		],
		HAIR
	)
	r(-7, -11, 3, 2, RUST)
	r(-9, -8, 3, 1, RIM)
	r(-5, -14, 8, 2, CHESTNUT)
	r(-4, -15, 5, 1, LINE)
	r(-2, -14, 4, 1, RIM)
	if not back:
		var dx := roundi(side * 3.)
		c.oval(mid + Vector2(dx, -5), 5.8 - side, 5.5, SHADE)
		r(dx - 3, -8, 8, 6, SKIN)
		r(dx + 3, -6, 3, 2, SUN)
		r(dx - 2, -4, 3, 2, SUN)
		r(dx + 1, -2, 3, 1, SHADE)
		var eye_height := 1 if not moving and breeze > 5.6 else 2
		r(dx + 2, -6, 2, eye_height, LINE)
		r(dx + 1, -7, 4, 1, HAIR)
		if side < .9:
			r(dx - 3, -6, 1, eye_height, LINE)
			r(dx - 4, -7, 3, 1, HAIR)
		r(dx - 5, -6, 2, 3, SHADE)
		r(dx - 5, -5, 1, 1, SUN)
		shape(
			[
				Vector2(-6, -9),
				Vector2(-4, -13),
				Vector2(2, -13),
				Vector2(8, -11),
				Vector2(6, -9),
				Vector2(8, -8),
				Vector2(3, -9),
				Vector2(1, -7),
				Vector2(0, -10),
				Vector2(-4, -5)
			],
			HAIR
		)
		r(-3, -12, 6, 1, CHESTNUT)
		r(-5, -11, 3, 2, CHESTNUT)
		r(-4, -11, 2, 1, RIM)
		r(-5, -9, 2, 3, HAIR)
	else:
		r(-4, -8, 8, 4, HAIR)
		r(-6, -11, 5, 2, CHESTNUT)
		r(2, -10, 3, 1, CHESTNUT)
		r(-5, -4, 7, 3, LINE)
		if side > .35:
			r(5, -5, 2, 2, SKIN)
	mid = anchor
	shape(
		[
			Vector2(-8, -2),
			Vector2(0, -1),
			Vector2(8, -3),
			Vector2(8, 2),
			Vector2(4, 6),
			Vector2(-5, 3)
		],
		RUST
	)
	shape(
		[
			Vector2(-8, -2),
			Vector2(2, -1),
			Vector2(8, -3),
			Vector2(7, 1),
			Vector2(1, 4),
			Vector2(-6, 2)
		],
		RED
	)
	r(-6, -1, 6, 2, FIRE)
	r(1, 1, 4, 1, FIRE)
	r(-6, 1, 2, 2, STRING)


func scarf():
	var last := mid + Vector2(-4, 0)
	for j in range(1, 19):
		var t := float(j) / 18.
		var y := t * (3.5 if moving else 6.) + (1.6 + absf(sway)) * sin(t * 6. - breeze) * t
		if running:
			y -= t * (7. + sin(phase * 2. - t * 3.) * 2.)
		var p := mid + Vector2(-4. - t * (24. if moving else 17.), y)
		c.line(last + Vector2.DOWN, p + Vector2.DOWN, RUST, 4 if j < 15 else 2)
		c.line(last, p, RED, 3 if j < 15 else 1)
		c.line(last - Vector2.DOWN, p - Vector2.DOWN, FIRE)
		if j == 14:
			c.rect(p.x, p.y - 1, 1, 4, SUN)
		last = p


func draw_pose(dir: int, frame: int, walk: bool, run := false) -> ImageTexture:
	c = Ink.new(64, CELL_H)
	var pitch := sin(deg_to_rad(Map.PITCH))
	var diagonal := Vector2(pitch, 1.).normalized()
	side_ground = [0., diagonal.x, 1., diagonal.x, 0.][dir]
	depth_ground = [pitch, diagonal.y * pitch, 0., -diagonal.y * pitch, -pitch][dir]
	side = [0., .64, 1., .64, 0.][dir]
	back = dir >= 3
	moving = walk
	running = run
	phase = TAU * frame / POSES
	stride_px = PIXELS_PER_UNIT * (RUN_CYCLE_METRES if running else CYCLE_METRES)
	breeze = phase
	sway = cos(phase - .12) if walk else -.13
	lift = sin(phase - .32) if walk else 0.
	lean = side * 2. if walk else 0.
	body_shift = (1. - side) * sin(phase) * 1.23 if walk else 0.
	var bob := 1.25 * cos(phase * 2. - .61) if walk else sin(phase) * .6
	if running:
		sway = cos(phase + PI * (.5 - RUN_CONTACT))
		lean = side * 4.
		bob = 2.4 * cos(phase * 2. - TAU * RUN_CONTACT)
	mid = Vector2(32. + roundf(lean + body_shift), 20. + roundf(bob))
	scarf()
	leg(-1)
	arm(-1)
	leg(1)
	coat()
	satchel()
	arm(1)
	if running:
		mid.x += roundf(side * 2.)
	face()
	return c.texture()
