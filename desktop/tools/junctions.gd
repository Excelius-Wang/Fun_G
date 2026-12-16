extends SceneTree
## Test both sides of each junction. Early exits start up to two metres
## short of the centre position at which the axles clear the last post.
const Travel = preload("res://actors/travel.gd")
const Map = preload("res://world/streets.gd")
var count := 0
var failed := 0


func drive(hz: int, origin: Vector2, incoming: Vector2, want: Vector2, seconds: int):
	var m := Travel.new()
	m.car = origin
	m.angle = -incoming.angle()
	m.aboard = true
	m.speed = Travel.CRUISE
	var safe := m.fits(m.car, m.angle)
	var still := 0
	for i in seconds * hz:
		var prev := m.car
		m.advance(want, false, 1. / hz)
		safe = (
			safe and m.fits(m.car, m.angle) and m.car.distance_to(prev) <= Travel.CRUISE / hz + .001
		)
		if m.car.distance_to(prev) < .0001:
			still += 1
	# An entry must pass the mid-block line. An exit must have moved
	# two metres down the new street. Never idle for a whole quarter-turn.
	var passed: bool = (
		(m.car.y - 12.) * want.y >= .3 if want.y else (m.car - origin).dot(want) >= 2.
	)
	count += 1
	if not safe or not passed or still > ceil(hz * Travel.TURN_TIME * .5):
		failed += 1
		push_error(
			(
				"Junction %d Hz %s toward %s ended %s stationary %d safe %s"
				% [hz, origin, want, m.car, still, safe]
			)
		)


func _init():
	for hz in [30, 60, 120]:
		for sy in [1., -1.]:
			for sx in [1., -1.]:
				for x in [Map.GAP, Map.CROSS, -Map.CROSS]:
					for dx in [-2., -1.6, -1.1, -.6, 0., .5, 1., 1.45, 1.9]:
						var start := Vector2(x + dx, 3.12 if sy > 0 else Map.BACK)
						drive(hz, start, Vector2(sx, 0), Vector2(0, sy), 2)
					for dx in [-.45, 0., .45]:
						for early in [0., .5, 1., 1.5, 2.]:
							var start := Vector2(x + dx, (17.6 if sy > 0 else 7.3) - sy * early)
							drive(hz, start, Vector2(0, sy), Vector2(sx, 0), 1)
	print("Junction checks: ", count, " failures: ", failed)
	quit(0 if failed == 0 else 1)
