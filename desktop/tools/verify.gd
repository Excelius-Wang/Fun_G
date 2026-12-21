extends SceneTree
const Travel = preload("res://actors/travel.gd")
const Streets = preload("res://world/streets.gd")
var count := 0
var errors := 0


func expect(value: bool, message: String):
	count += 1
	if not value:
		push_error(message)
		errors += 1


func spawn(p: Vector2, heading: float) -> Travel:
	var sim := Travel.new()
	sim.car = p
	sim.angle = heading
	sim.aboard = true
	return sim


func test_people():
	var sim := Travel.new()
	expect(sim.fits(sim.car, sim.angle) and sim.safe_on_foot(sim.person), "Spawn clearance")
	expect(sim.wet(sim.WATER) and not sim.wet(Vector2.ZERO), "Water extent")
	expect(sim.near(), "Start in reach")
	expect(not sim.open_ground(Vector2(-11.71, -2.4), Travel.FOOT_RADIUS), "Stairway footing")
	var parked := sim.car
	for i in 30:
		sim.advance(Vector2.LEFT, false, 1. / 60.)
	expect(sim.car == parked and not sim.switch_seat(), "Distance check and parked car")
	sim.person = Vector2(-7, 2.5)
	for i in 100:
		sim.advance(Vector2.UP, false, 1. / 60.)
	expect(sim.person.y >= 0 and sim.person.y < .5, "Garage front")
	expect(not Streets.place(sim.person).is_empty(), "Workshop note")
	for h in Streets.HOUSES:
		var p: Vector2 = h[1] + Vector2.DOWN
		expect(sim.open_ground(p, .34) and Streets.place(p)[0] == h[7], "Door " + h[0])
	sim = Travel.new()
	expect(sim.switch_seat(), "E boards from initial position")
	for i in 12:
		sim.advance(Vector2.RIGHT, false, 1. / 60.)
	expect(not sim.switch_seat() and sim.aboard, "Exit locked in motion")
	sim.advance(Vector2.RIGHT, true, 1. / 60.)
	expect(sim.speed == 0 and sim.switch_seat(), "Brake and exit")
	expect(sim.safe_on_foot(sim.person) and sim.near(), "Safe exit")
	sim = spawn(Vector2(-4., 23.82), 0)
	expect(sim.switch_seat() and sim.person.y < sim.car.y, "Exit opposite blocked door")


func test_running(hz: int):
	var dt := 1. / hz
	var start := Vector2(-6., 1.27)
	var sim := Travel.new()
	sim.person = start
	var frames := 0
	while sim.person.x < 17.45 and frames < 10 * hz:
		sim.advance(Vector2.RIGHT, false, dt, false)
		frames += 1
	var expected := (17.45 - start.x) / Travel.RUN_SPEED
	expect(sim.running and absf(frames * dt - expected) <= dt, "Default run to water station")
	var stopped := sim.person
	sim.advance(Vector2.ZERO, false, dt, false)
	expect(not sim.running and sim.person == stopped, "No drift on release")
	sim.person = start
	for i in hz:
		sim.advance(Vector2.ONE, false, dt, false)
	expect(absf(sim.person.distance_to(start) - Travel.RUN_SPEED) < .001, "No diagonal bonus")
	sim.advance(Vector2.LEFT, false, dt, true)
	expect(
		not sim.running and absf(sim.walking.length() - Travel.FOOT_SPEED) < .001, "Shift eases to walk"
	)
	sim = Travel.new()
	for i in hz:
		sim.advance(Vector2.RIGHT, false, dt, false)
	expect(sim.safe_on_foot(sim.person) and not sim.running and sim.near(), "Stop against car")
	sim.advance(Vector2.LEFT, false, dt, false)
	expect(sim.running and sim.switch_seat() and not sim.running, "Board from default run")
	sim.advance(Vector2.RIGHT, false, dt, true)
	expect(sim.aboard and sim.speed <= Travel.FINE_SPEED, "Shift slows the car too")


func test_street_pace(hz: int):
	# Same straight lane and finish line. The vehicle starts parked and has
	# to accelerate. Move the parked car out of the way on both foot trials.
	var ticks := {}
	for mode in ["walk", "run", "car"]:
		var sim := Travel.new()
		sim.aboard = mode == "car"
		sim.person = Vector2(-6., 3.12)
		sim.car = sim.person if sim.aboard else Vector2(-13., 3.12)
		for i in 10 * hz:
			sim.advance(Vector2.RIGHT, false, 1. / hz, mode == "walk")
			if (sim.car.x if sim.aboard else sim.person.x) >= 17.45:
				ticks[mode] = i + 1
				break
	expect(ticks.size() == 3, "All modes reach the station")
	if ticks.size() != 3:
		return
	print("Street ", hz, " Hz ticks ", ticks)
	expect(ticks.run < ticks.walk and ticks.car <= ticks.run * .6, "Street travel time hierarchy")
	var m := spawn(Vector2(Streets.GAP, 12.), -PI * .5)
	m.speed = Travel.CRUISE
	m.advance(Vector2.DOWN, false, 1. / hz)
	expect(m.speed <= Travel.MANEUVER_SPEED + .001, "Return to maneuver speed in salt lane")
	m = spawn(Vector2(0., 3.12), 0.)
	m.speed = Travel.CRUISE
	m.advance(Vector2.DOWN, false, 1. / hz)
	expect(m.speed <= Travel.MANEUVER_SPEED + .001, "Return to maneuver speed when turning")


func test_handling(hz: int):
	var d := 1. / hz
	var sim := Travel.new()
	sim.aboard = true
	sim.speed = Travel.CRUISE
	var start := sim.car
	var largest := 0.
	var done := 0
	for i in hz:
		sim.advance(Vector2.LEFT, false, d)
		largest = maxf(largest, sim.car.x - start.x)
		if sim.motion.x < 0:
			done = i + 1
			break
	print("open turn ", hz, " Hz, first return frame ", done, ", drift ", largest)
	expect(
		done > 0 and done <= ceili(Travel.TURN_TIME * hz) + 1 and largest == 0.,
		"%d Hz turn in place" % hz
	)
	expect(sim.forward().x < -.99 and not sim.backing, "Facing follows request")
	var stop := sim.car
	sim.advance(Vector2.ZERO, false, d)
	expect(sim.car == stop and sim.speed == 0, "Release stops travel")
	sim = spawn(Vector2(Streets.GAP, 13.), -PI * .5)
	sim.speed = Travel.CRUISE
	sim.advance(Vector2.UP, false, d)
	expect(sim.car.y < 13. and sim.backing, "Immediate tail-first return")
	for i in hz:
		sim.advance(Vector2.UP, false, d)
	expect(
		(
			absf(sim.car.x - Streets.GAP) < .001
			and sim.car.y < 6.
			and sim.backing
			and not sim.pivoting
		),
		"No spin exiting alley"
	)
	sim.advance(Vector2.ZERO, false, d)
	expect(not sim.backing and sim.speed == 0., "Release reverse latch")
	for shift in [-1.1, 0., 1.1]:
		sim = spawn(Vector2(Streets.GAP + shift, 3.12), 0.)
		for j in 2 * hz:
			sim.advance(Vector2.DOWN, false, d)
		expect(
			sim.car.y > 14. and absf(sim.car.x - Streets.GAP) < .04,
			"Capture entrance at %d Hz offset %.1f" % [hz, shift]
		)
	sim = spawn(Vector2(0, 20), 0.)
	for j in hz:
		sim.advance(Vector2.RIGHT, false, d, true)
	expect(
		sim.speed <= Travel.FINE_SPEED + .01 and sim.car.x < Travel.FINE_SPEED + .01, "Crawl speed"
	)
	for j in 8 * hz:
		sim.advance(Vector2.RIGHT, false, d)
	expect(
		sim.blocked and sim.car.x <= Streets.YARD.end.x - Travel.AXLE - Travel.RADIUS + .0001,
		"Arena edge"
	)
	stop = sim.car
	for j in hz:
		sim.advance(Vector2.LEFT, false, d)
	expect(sim.car.x < stop.x - 1, "Leave dead end")
	sim = spawn(Vector2(25., 4.), 0.)
	for i in int(hz / 2):
		sim.advance(Vector2(1, 1), false, d)
	var off := sim.car - Vector2(25., 4.)
	expect(absf(off.x - off.y * Travel.DECK_Y) < .01, "Screen diagonal before the shed")
	for i in int(hz / 2):
		sim.advance(Vector2(1, 1), false, d)
	expect(
		sim.car.y > 9. and sim.fits(sim.car, sim.angle) and not sim.blocked,
		"Continue along shed after diagonal reaches corner"
	)


func drive_to(sim: Travel, goal: Vector2) -> bool:
	var diff := goal - sim.car
	var dir := (
		Vector2(signf(diff.x), 0.) if absf(diff.x) > absf(diff.y) else Vector2(0., signf(diff.y))
	)
	for i in 900:
		if dir.dot(goal - sim.car) < .08:
			sim.advance(Vector2.ZERO, false, 1. / 60.)
			return sim.car.distance_to(goal) < .2
		sim.advance(dir, false, 1. / 60.)
		if sim.blocked or not sim.fits(sim.car, sim.angle):
			return false
	return false


func test_wall(hz: int):
	var dt := 1. / hz
	var southern_limit := Streets.YARD.end.y - Travel.RADIUS
	for side in [-1., 1.]:
		for gap in [.004, .24, .88]:
			var m := spawn(Vector2(0, southern_limit - gap), 0. if side > 0 else PI)
			var start := m.car
			var legal := true
			for i in ceili(.55 * hz):
				m.advance(Vector2.UP, false, dt)
				legal = legal and m.fits(m.car, m.angle) and absf(m.car.x - start.x) < .002
			expect(
				legal and m.car.y < start.y - 1. and m.forward().y < -.99,
				"Escape sideways parked car at south edge"
			)
		var nose := spawn(Vector2(24., 20.), -PI * .5)
		for i in hz:
			nose.advance(Vector2.DOWN, false, dt)
		var wall := nose.car
		expect(nose.blocked and nose.fits(nose.car, nose.angle), "Stop at the wall")
		var legal := true
		for i in hz:
			nose.advance(Vector2(side, 0), false, dt)
			legal = legal and nose.fits(nose.car, nose.angle)
		expect(legal and (nose.car.x - wall.x) * side > 2., "Leave wall to either side")
	var parallel := spawn(Vector2(0., southern_limit - .004), 0.)
	for i in ceili(.25 * hz):
		parallel.advance(Vector2.LEFT, false, dt)
	expect(
		parallel.backing and parallel.car.x < -.40 and parallel.fits(parallel.car, parallel.angle),
		"Immediate reverse beside south wall"
	)
	var slow := spawn(Vector2(0., southern_limit - .004), 0.)
	for i in hz:
		slow.advance(Vector2.UP, false, dt, true)
	expect(
		(
			slow.car.y < southern_limit - 1.
			and slow.forward().y < -.99
			and slow.fits(slow.car, slow.angle)
		),
		"Shift pulls away from wall"
	)
	var bend := spawn(Vector2(25., southern_limit - .01), 0.)
	for i in ceili(.10 * hz):
		bend.advance(Vector2.UP, false, dt)
	var p := bend.car
	for i in 10:
		bend.advance(Vector2.ZERO, false, dt)
	expect(bend.car.is_equal_approx(p) and not bend.pivoting, "No wall assist drift on release")
	var stopped := spawn(Vector2(25., southern_limit - .01), 0.)
	var parked := stopped.car
	for i in 15:
		stopped.advance(Vector2.DOWN, false, dt)
	expect(
		stopped.car.is_equal_approx(parked) and stopped.blocked,
		"No push when input aims through wall"
	)
	var tight := spawn(Vector2(Streets.GAP, 12.), -PI * .5)
	var start := tight.car
	for i in 15:
		tight.advance(Vector2.RIGHT, false, dt)
	expect(tight.blocked and tight.car.is_equal_approx(start), "Keep both rails solid")
	var shop := spawn(Vector2(.5, 15.73 + Travel.RADIUS + .45), 0.)
	for i in ceili(.65 * hz):
		shop.advance(Vector2.DOWN, false, dt)
	expect(
		shop.car.y > 18. and shop.fits(shop.car, shop.angle), "Can also pull away from shopfront"
	)


# Reproduction of the southeast storefront corner. A short overlap from
# two held keys used to cause a stationary pivot beside the post office.
func test_overlap():
	var m := spawn(Vector2(23.22593, 14.42675), -PI / 2.)
	var still := 0
	var safe := true
	for i in 137:
		var key := Vector2.DOWN if i < 26 else (Vector2(-1, 1) if i < 30 else Vector2.LEFT)
		var prev := m.car
		m.advance(key, false, 1. / 60.)
		if i >= 26 and m.car.distance_to(prev) < .0001:
			still += 1
		safe = safe and m.fits(m.car, m.angle)
	expect(still == 0 and m.car.x < 13. and safe, "Rolling two-key turn behind post office")
	for brake in [false, true]:
		m = spawn(Vector2(10.5, 16.), -PI / 2.)
		m.speed = Travel.CRUISE
		m.advance(Vector2.RIGHT, false, 1. / 60.)
		var stop := m.car
		for i in 15:
			m.advance(Vector2.RIGHT if brake else Vector2.ZERO, brake, 1. / 60.)
		expect(
			m.car.is_equal_approx(stop) and is_zero_approx(m.speed),
			"Cancel corner assist by release or brake"
		)
	m = spawn(Vector2(8.78, 3.12), 0.)
	for i in 150:
		m.advance(Vector2.DOWN, false, 1. / 60., true)
	expect(absf(m.car.x - 8.78) < .01 and m.blocked, "Shift keeps manual approach")


func test_route():
	var sim := Travel.new()
	sim.aboard = true
	var start := sim.car
	for p in [
		Vector2(25., 3.12), Vector2(25., 20.), Vector2(-25., 20.), Vector2(-25., 3.12), start
	]:
		expect(drive_to(sim, p), "Street circuit to " + str(p) + " at " + str(sim.car))


func _init():
	test_people()
	for hz in [30, 60, 120]:
		test_running(hz)
		test_street_pace(hz)
		test_handling(hz)
		test_wall(hz)
	test_overlap()
	test_route()
	print("Travel checks: ", count, " failures: ", errors)
	quit(1 if errors else 0)
