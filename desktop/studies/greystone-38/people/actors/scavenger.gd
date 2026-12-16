extends RefCounted
## 1 source pixel = 1 world pixel at 960x540. Feet stay on the old baseline.
const Ink = preload("res://art/ink.gd")
const Heads = preload("res://actors/portraits.gd")
const Map = preload("res://world/streets.gd")
const PIXELS_PER_UNIT := 32.
const CYCLE_METRES := 1.68
const RUN_CYCLE_METRES := CYCLE_METRES * 1.5
const POSES := 20
const LINE := Color("201b2d")
const BOOT := Color("482e38")
const LEATHER := Color("8d4b35")
const TAN := Color("d68b48")
const BUCKLE := Color("ffe5a3")
const NAVY := Color("2b2c43")
const DENIM := Color("41415b")
const STITCH := Color("7f7080")
const CREAM := Color("ffe3a2")
const RUST := Color("82263b")
const RED := Color("df3f31")
const ORANGE := Color("ff873f")
const CLOTH := {
	"": ["1b3043", "21515c", "368080", "77b3a0", "d3c49b"],
	"garage": ["432938", "814638", "c3783b", "f1b251", "ffe3a3"],
	"stall": ["542333", "962e3d", "c74b38", "f78650", "ffe69b"],
	"station": ["242f4b", "294870", "426d91", "7bafb2", "cae1c4"]
}
var heads := Heads.new()
var job := ""
var c
var deep: Color
var fold: Color
var fabric: Color
var edge: Color
var rim: Color
var phase: float
var moving: bool
var running: bool
var side: float
var back: bool
var anchor: Vector2
var hip: Vector2
var lean: float
var contact: float
var twist: float
var view: int


func _init(id := ""):
	job = id
	var palette: Array = CLOTH[job]
	deep = Color(palette[0])
	fold = Color(palette[1])
	fabric = Color(palette[2])
	edge = Color(palette[3])
	rim = Color(palette[4])


func poly(origin: Vector2, coords: Array, color: Color):
	var points := PackedVector2Array()
	for i in range(0, coords.size(), 2):
		points.append(origin + Vector2(coords[i], coords[i + 1]))
	c.poly(points, color)


func box(o: Vector2, x: float, y: float, w: int, h: int, color: Color):
	c.rect(o.x + x, o.y + y, w, h, color)


func stroke(a: Vector2, b: Vector2, w: int, tint: Color):
	c.line(a, b, LINE, w + 2)
	c.line(a, b, tint, w)


func leg(s: float):
	var t := fposmod(phase / TAU + (.5 if s < 0 else 0.), 1.)
	var u := clampf((t - contact) / (1. - contact), 0., 1.)
	var swing := sin(PI * u) if moving else 0.
	var stride := (RUN_CYCLE_METRES if running else CYCLE_METRES) * PIXELS_PER_UNIT
	var forward := (
		(.5 * contact - t if t < contact else contact * (smoothstep(0., 1., u) - .5)) * stride
	)
	if not moving:
		forward = -s * (.43 + 3.72 * side)
	var trail := swing * (1. - u) if running else 0.
	forward -= 8. * trail
	var dz := sin(deg_to_rad(Map.PITCH))
	var diagonal := Vector2(dz, 1.).normalized()
	var hx: float = [0., diagonal.x, 1., diagonal.x, 0.][view]
	var hz: float = [1., diagonal.y, 0., -diagonal.y, -1.][view]
	var pin := hip + Vector2(s * 3.1 * (1. - .72 * side), 0)
	var foot := Vector2(
		(
			32.
			+ (
				s
				* (4.95 if job == "garage" else (3.55 if job == "stall" else 4.32))
				* (1. - .82 * side)
			)
			+ forward * hx
		),
		65. + s * side + forward * dz * hz - 5. * swing - 15. * trail
	)
	var knee := (
		pin.lerp(foot, .49)
		+ Vector2(side * (1.3 + swing * 4. + trail * 4.), -swing * (3.7 if running else 1.5))
	)
	var near := s > 0.
	var pants := DENIM if near else NAVY
	if job == "stall":
		pants = Color("62404a") if near else Color("392a41")
	if job == "garage":
		pants = Color("534242") if near else Color("372a35")
	var ankle := foot.lerp(knee, .53)
	stroke(pin, knee, 5, pants)
	stroke(knee, foot, 4, NAVY)
	c.line(pin, knee, pants, 5)
	c.line(knee, knee.lerp(ankle, .7), pants, 4)
	c.line(pin + Vector2(-2, 0), knee - Vector2(2, 1), STITCH if near else DENIM)
	var thigh := pin.lerp(knee, .42)
	box(thigh, -2, 1, 4, 1, NAVY)
	box(thigh, -2, 0, 3, 1, STITCH if near else DENIM)
	box(thigh, -2, -1, 2, 1, pants)
	box(knee, -2, -2, 4, 2, NAVY)
	box(knee, -2, -2, 3, 1, STITCH if near else DENIM)
	box(knee, -1, 1, 3, 1, LINE)
	stroke(ankle, foot, 4, BOOT)
	box(ankle, -3, -1, 6, 2, LEATHER)
	box(ankle, -2, -1, 3, 1, TAN)
	c.line(ankle - Vector2(1, 0), foot - Vector2(1, 1), LEATHER)
	var toe := foot + Vector2(side * 3.4 + s * (1. - side) * 1.15, .3 + swing * (2. - 3. * u))
	c.line(foot - Vector2(1, 0), toe, LINE, 5)
	c.line(foot - Vector2(1, 0), toe, BOOT, 3)
	box(toe, -1, -1, 3, 1, LEATHER if near else BOOT)
	box(foot, -2, -1, 2, 1, TAN if near else LEATHER)
	box(toe, -1, 1, 3, 1, LEATHER if near else BOOT)
	box(ankle, -2, 1, 2, 1, LEATHER)


func sleeve(a: Vector2, b: Vector2, palm: Vector2, near: bool):
	var main := fabric if near else fold
	stroke(a, b, 5, main)
	c.oval(a, 3., 3., main)
	box(a, -2, -2, 4, 1, edge)
	box(a, -2, -2, 2, 1, rim)
	if job.is_empty() and near:
		box(a, -1, 0, 3, 3, Color("835248"))
		box(a, -1, 0, 2, 2, Color("ae7951"))
		box(a, -2, 0, 1, 1, CREAM)
		box(a, 0, 2, 1, 1, CREAM)
	c.line(a + Vector2(-2, 0), b - Vector2(2, 1), edge)
	stroke(b, palm, 4, fold if near else deep)
	c.line(b.lerp(palm, .25), b.lerp(palm, .8), main, 3)
	box(b, -2, -2, 5, 2, main)
	box(b, -2, -1, 4, 1, deep)
	box(b, -2, 0, 4, 1, edge)
	var cuff := palm.lerp(b, .33)
	box(cuff, -2, -1, 5, 2, Color("ad7852"))
	box(cuff, -2, -1, 3, 1, CREAM)
	c.oval(palm, 2.5, 2.5, LINE)
	c.oval(palm, 1.8, 1.8, BOOT if job.is_empty() else Color("c66b47"))
	box(palm, -1, -1, 2, 1, TAN if job.is_empty() else Color("ffca7e"))


func arm(s: float):
	var facing := -1. if back else 1.
	var wide := 8. if job == "garage" else 6.6
	var swing := -s * twist
	var a := anchor + Vector2(s * wide * (1. - side * .77) + swing * side, 4. + s * .7 * side)
	var elbow := a + Vector2(s * (1.74 - side) + side * (swing * 4. - 1.8), 7.6 - absf(swing) * .5)
	var palm := (
		elbow
		+ Vector2(
			side * (2.45 + swing * 3.) - s * .41,
			6.1 - 2.7 * maxf(swing, 0.) - swing * facing * (1. - side)
		)
	)
	if running:
		elbow = a + Vector2(s * 1.5 + side * (swing * 6.6 - 1.9), 6. - absf(swing) * 1.87)
		palm = elbow + Vector2(5. * side - s * 2.9 * (1. - side), .95 - swing * 5.)
	if not moving and job.is_empty() and s > 0. and side < .8:
		# Let the free hand rest on the belt, elbow out a little.
		elbow = a + Vector2(3., 7.)
		palm = anchor + Vector2(6., 14.)
	if not moving and not job.is_empty():
		elbow = a + Vector2(s * 2., 7.)
		palm = anchor + Vector2(s * 4.6 + 3.6 * side, 14. - s * 1.5 - sin(phase) * 1.3)
	sleeve(a, elbow, palm, s > 0 or side < .5)
	if not moving and not job.is_empty() and s > 0:
		work(palm)


func work(_hand: Vector2):
	pass


func coat():
	var o := anchor
	var w := 7. - side * 1.8
	var flare := side * (2.4 if moving else 1.) + sin(phase - .4) * .75
	if running:
		flare += 3.
	var length := 18. if running else 20.
	poly(
		o,
		[
			-w - 1,
			2,
			-4,
			-1,
			4,
			-1,
			w + 1,
			3,
			w,
			13,
			w + 1,
			length,
			1,
			18,
			-2,
			21,
			-w - 3 - flare,
			length + 1,
			-w,
			11
		],
		LINE
	)
	poly(
		o,
		[
			-w,
			3,
			-4,
			0,
			4,
			0,
			w,
			3,
			w - 1,
			12,
			w,
			length - 1,
			1,
			16,
			-2,
			20,
			-w - 2 - flare,
			length,
			-w + 1,
			10
		],
		fold
	)
	poly(o, [-w, 3, -3, 1, 4, 0, w, 4, 1, 9, -w + 1, 15], fabric)
	poly(o, [-w + 1, 12, -3, 13, -4 - flare, 19, -w - 2 - flare, length], fabric)
	box(o, -w, 4, 3, 2, edge)
	box(o, -w, 7, 1, 5, edge)
	var centre := roundf(side * 4.5)
	if back:
		poly(o, [-w, 3, 0, 0, w, 2, w - 1, 7, 1, 9, -w, 6], edge)
		poly(o, [-w, 4, 0, 2, w, 3, w - 1, 6, 1, 8, -w, 5], fabric)
		box(o, -3, 8, 5, 2, deep)
		box(o, -3, 8, 4, 1, rim)
	else:
		poly(o, [centre - 3, 2, centre + 3, 2, centre + 2, 16, centre - 2, 16], deep)
		poly(o, [centre - 2, 2, centre + 2, 2, centre + 1, 13, centre - 1, 13], Color("b9986e"))
		poly(o, [-w, 2, centre - 3, 2, centre - 2, 11, centre - 4, 7, -w, 5], rim)
		box(o, centre - 4, 6, 2, 2, edge)
		box(o, centre - 1, 9, 2, 1, CREAM)
	var belt := hip + Vector2(0, -3)
	box(belt, -w, 0, roundi(2. * w), 3, BOOT)
	box(belt, -w, 0, roundi(2. * w), 1, LEATHER)
	if not back:
		box(belt, centre - 1, 0, 3, 2, TAN)
		box(belt, centre - 1, 0, 2, 1, BUCKLE)


func pack():
	var p := (
		hip
		+ Vector2(-6. - 1.9 * side + sin(phase - .6) * (.85 if moving else .17), -.7 - absf(twist))
	)
	if back:
		p.x += 4.
	var high := anchor + Vector2(5. - side * 2., 3.)
	stroke(high, p, 2, LEATHER)
	c.line(high - Vector2(1, 0), p - Vector2(1, 0), TAN)
	box(p, -4, 4, 6, 2, BOOT)
	box(high, -3, 2, 2, 2, BUCKLE)
	poly(p, [-5, -4, 4, -5, 6, -1, 5, 5, -4, 6, -6, 4], LINE)
	poly(p, [-4, -3, 4, -4, 5, 0, 4, 4, -3, 5, -5, 3], BOOT)
	box(p, -4, -2, 8, 5, LEATHER)
	box(p, -4, -3, 8, 2, TAN)
	box(p, -4, -3, 4, 1, CREAM)
	box(p, -4, 0, 8, 1, BOOT)
	box(p, 0, -2, 2, 6, BOOT)
	box(p, 0, 0, 2, 2, BUCKLE)


func tail():
	var start := anchor + Vector2(-4, 0)
	var last := start
	var length := 14. if not moving else 20.
	for n in 1 + int(length):
		var t := n / length
		var bend := sin(5.6 * t - phase) * 2.2 + sin(10. * t - phase * 2.) * .7
		var drop := 7.4 if not moving else (-1.8 if running else 3.4)
		var point := start + Vector2(-n, t * (drop + bend) - sin(t * PI) * 1.3)
		c.line(last + Vector2.DOWN, point + Vector2.DOWN, RUST, 4 if t < .72 else 2)
		c.line(last, point, RED, 3 if t < .8 else 1)
		c.line(last - Vector2.DOWN, point - Vector2.DOWN, ORANGE)
		if n == int(length) - 3:
			box(point, 0, -1, 1, 3, CREAM)
		last = point


func collar():
	var o := anchor
	poly(o, [-7, -2, -2, -1, 6, -2, 7, 2, 2, 6, -6, 3], RUST)
	poly(o, [-7, -1, -3, 0, 6, -2, 5, 1, 1, 4, -6, 2], RED)
	box(o, -6, 0, 4, 1, ORANGE)
	box(o, -3, 1, 4, 1, ORANGE)
	box(o, 3, 1, 3, 1, RUST)
	box(o, -7, 0, 2, 2, CREAM)


func draw_pose(dir: int, frame: int, walk: bool, run := false) -> ImageTexture:
	c = Ink.new(64, 84)
	view = dir
	moving = walk
	running = run
	side = [0., .63, 1., .63, 0.][dir]
	back = dir >= 3
	phase = TAU * frame / POSES
	contact = .30 if run else .45
	twist = cos(phase + PI * (.5 - contact)) if walk else -.11
	var bob := .91 * cos(phase * 2. - TAU * contact) if walk else 0.
	if run:
		bob *= 1.94
	var sway := (1. - side) * sin(phase) * .85 if walk else 0.
	lean = side * (3. if run else (1. if walk else 0.))
	hip = Vector2(32. + sway, 43. + bob).round()
	anchor = hip + Vector2(lean, -16.)
	if not moving and sin(phase) > .55:
		anchor.y -= 1
	if job == "stall":
		anchor.y += 2
	if job == "garage":
		anchor.y -= 1
	if not moving and job.is_empty():
		anchor.x -= roundf(1. - side)
	if job.is_empty():
		tail()
	leg(-1.)
	if side > .82 or back and side > .5:
		arm(-1.)
	leg(1.)
	coat()
	if side <= .82 and not (back and side > .5):
		arm(-1.)
	if not back:
		pack()
	arm(1.)
	if back:
		pack()
	box(anchor, -3, -4, 7, 6, BOOT)
	box(anchor, -2, -3, 5, 5, Color("a45040"))
	box(anchor, 0, -3, 3, 5, Color("da7b4d"))
	if job.is_empty():
		poly(anchor, [-10, 2, -7, -3, -3, 0, 4, -2, 7, -3, 9, 3, 5, 6, -4, 4], BOOT)
		poly(anchor, [-9, 2, -7, -2, -1, 2, 3, 3, 7, -2, 8, 2, 5, 6, 1, 3, -6, 4], Color("c28c5c"))
		box(anchor, -7, -1, 2, 1, CREAM)
		box(anchor, -8, 1, 3, 1, CREAM)
		box(anchor, 6, 1, 2, 1, CREAM)
	var face := anchor + Vector2(roundf(side * .88), 1. if job == "garage" else 0.)
	heads.stamp(c, face, dir, job, not moving and frame == 17, not moving and frame in [6, 7, 8, 9])
	collar()
	return c.texture()
