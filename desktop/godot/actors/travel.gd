extends RefCounted
const Map = preload("res://world/streets.gd")
const WorldMap = preload("res://world/world_map.gd")
const Plan = preload("res://world/scenic/plan.gd")
const YARD = Map.YARD
const WATER = Map.WATER
const RADII = Map.RADII
# The pickup is 5.6 m from bumper to tailgate and 2.4 m over the wings, see
# actors/pickup/car.gd. A capsule of that size stands for it on the plan.
const RADIUS := 1.2
const AXLE := 1.6
const HALF_LENGTH := AXLE + RADIUS
const HALF_TRACK := .93
# The road and grass shaders still draw the shade under a car in the units
# of an older model that was 6.14 long.
const BODY_SCALE := HALF_LENGTH * 2. / 6.14
const FOOT_RADIUS := WorldMap.FOOT_RADIUS
const SEAT_GAP := FOOT_RADIUS + .38
const TURN_SAMPLE := PI / 90.
const WALL_SKIN := .002
# Town trial on the 23.45 m garage-to-station route. Keep the old quick
# walk, aim for a four-second run and a drive under 60% of the run time.
const FOOT_SPEED := 3.65
const RUN_SPEED := 5.84
const CRUISE := 10.95
# Preserve the established acceleration, tight turns and parking controls.
const MANEUVER_SPEED := 7.3
const TURN_TIME := .25
const TURN_RATE := PI / TURN_TIME
const ACCEL := MANEUVER_SPEED / .28
const FINE_SPEED := 2.4
const SWEEP_STEP := PI / 24.
const SWEEP_PAD := AXLE * SWEEP_STEP * .5
const DECK_Y := sin(deg_to_rad(Map.PITCH))
var map: WorldMap
var person_map := "greystone"
var car_map := "greystone"
var yard := YARD
var water := WATER
var radii := RADII
var solids: Array[Rect2] = []
# What a built place has besides: turned blocks and edges only wheels mind,
# and the straight boxes round them.
var turned: Array = []
var hulls: Array[Rect2] = []
var crowd := PackedVector2Array()   # people walking about, whom the car must not run into
var car := Vector2(1.46, 3.12)
var person := Vector2(-2.11, 3.58)
var angle := 0.
var speed := 0.
var aboard := false
var walking := Vector2.ZERO
var running := false
var blocked := false
var backing := false
var motion := Vector2.ZERO
var pivot_target := 0.
var pivoting := false
var turning_back := false
var wall_turn := false


func _init(initial_map := "greystone"):
	var m: WorldMap = WorldMap.for_id(initial_map)
	if m == null:
		m = WorldMap.for_id("greystone")
	person_map = m.id
	car_map = m.id
	_bind_active_map(m)
	person = m.foot_spawn
	car = m.car_spawn
	angle = m.car_angle


func _bind_active_map(m: WorldMap) -> void:
	map = m
	yard = m.yard
	solids = m.obstacles.duplicate()
	turned = m.plan.blocks + m.plan.rails if m.plan else []
	hulls = solids.duplicate()
	for b: Array in turned:
		var c := cos(float(b[4]))
		var s := absf(sin(float(b[4])))
		var half := Vector2(b[2] * c + b[3] * s, b[2] * s + b[3] * c)
		hulls.append(Rect2(Vector2(b[0], b[1]) - half, half * 2.))
	water = m.water
	radii = m.radii


func set_maps(p_map_id: String, c_map_id: String) -> bool:
	var pm: WorldMap = WorldMap.for_id(p_map_id)
	var cm: WorldMap = WorldMap.for_id(c_map_id)
	if pm == null or cm == null:
		return false
	person_map = pm.id
	car_map = cm.id
	_bind_active_map(pm)
	return true


func forward() -> Vector2:
	return Vector2(cos(angle), -sin(angle))


func wet(p: Vector2) -> bool:
	if radii.x <= 0.0 or radii.y <= 0.0:
		return false
	return ((p - water) / radii).length_squared() < 1.


func open_ground(p: Vector2, r: float) -> bool:
	return map.open_ground(p, r)


func fits_on(m: WorldMap, p: Vector2, yaw: float, pad := 0.) -> bool:
	var out := Vector2(cos(yaw), -sin(yaw)) * AXLE
	return (
		m.open_ground(p, RADIUS + pad)
		and m.open_ground(p + out, RADIUS + pad)
		and m.open_ground(p - out, RADIUS + pad)
	)


func fits(p: Vector2, yaw: float, pad := 0.) -> bool:
	var out := Vector2(cos(yaw), -sin(yaw)) * AXLE
	return (
		open_ground(p, RADIUS + pad)
		and open_ground(p + out, RADIUS + pad)
		and open_ground(p - out, RADIUS + pad)
	)


func _safe_on_foot_on(m: WorldMap, p: Vector2, check_car: bool) -> bool:
	if check_car:
		var rel := (p - car).rotated(angle).abs()
		var gap := .16 if m.plan else FOOT_RADIUS   # as close as to anything else there
		if rel.x <= HALF_LENGTH + gap and rel.y <= RADIUS + gap:
			return false
	return m.footing(p)


func safe_on_foot(p: Vector2) -> bool:
	return _safe_on_foot_on(map, p, person_map == car_map)


func near() -> bool:
	if person_map != car_map:
		return false
	var rel := (person - car).rotated(angle).abs()
	return rel.x < AXLE + RADIUS + 1.25 and rel.y < RADIUS + 1.14


func _find_safe_foot_on(m: WorldMap, preferred: Vector2, check_car: bool) -> Vector2:
	for offset: Vector2 in [
		Vector2.ZERO,
		Vector2(0.0, 0.8),
		Vector2(-0.9, 0.0),
		Vector2(0.9, 0.0),
		Vector2(0.0, -0.8),
		Vector2(-1.4, 0.8),
		Vector2(1.4, 0.8),
		# A parked car takes up that much room in front of a way in
		Vector2(-3.3, 0.0),
		Vector2(3.3, 0.0),
		Vector2(0.0, 1.8),
		Vector2(0.0, -1.8),
	]:
		var candidate := preferred + offset
		if _safe_on_foot_on(m, candidate, check_car):
			return candidate
	return Vector2.INF


func use_portal(portal: Dictionary) -> bool:
	var target_id := String(portal.get("target_map", ""))
	var dest: WorldMap = WorldMap.for_id(target_id)
	if dest == null:
		return false
	if aboard:
		if not bool(portal.get("allow_vehicle", false)) or not dest.vehicle_allowed:
			return false
		var dest_car: Vector2 = portal.get("target_car", dest.car_spawn)
		var dest_angle: float = float(portal.get("target_angle", dest.car_angle))
		if not fits_on(dest, dest_car, dest_angle):
			return false
		halt()
		person_map = dest.id
		car_map = dest.id
		_bind_active_map(dest)
		car = dest_car
		angle = dest_angle
		person = portal.get("target_foot", dest.foot_spawn)
		return true
	var preferred_foot: Vector2 = portal.get("target_foot", dest.foot_spawn)
	var dest_foot := _find_safe_foot_on(dest, preferred_foot, car_map == dest.id)
	if not dest_foot.is_finite():
		return false
	stop_on_foot()
	person_map = dest.id
	_bind_active_map(dest)
	person = dest_foot
	return true


func switch_seat() -> bool:
	if not aboard:
		if not near():
			return false
		aboard = true
		stop_on_foot()
		return true
	if absf(speed) > .7 or pivoting:
		return false
	var side := Vector2(0, RADIUS + SEAT_GAP)
	var end := Vector2(AXLE + RADIUS + SEAT_GAP, 0)
	for seat: Vector2 in [side, -side, -end, end]:
		var p := car + seat.rotated(-angle)
		# Never down over the edge of a quay
		if safe_on_foot(p) and absf(map.floor_at(p) - map.floor_at(car)) < .5:
			halt()
			aboard = false
			person = p
			return true
	return false


func halt():
	speed = 0.
	backing = false
	motion = Vector2.ZERO
	pivoting = false
	turning_back = false
	wall_turn = false


# Check the whole swept footprint before rotating so the vehicle never wedges
# halfway through a U-turn. The padding bounds motion between the samples.
func clear_arc(to: float, at: Vector2 = car) -> bool:
	var turn := angle_difference(angle, to)
	var count := maxi(1, ceili(absf(turn) / SWEEP_STEP))
	var radius_pad := minf(SWEEP_PAD, AXLE * absf(turn) / (2. * count))
	for i in count:
		if not fits(at, angle + turn * (float(i) + .5) / count, radius_pad):
			return false
	return true


func stop_on_foot():
	walking = Vector2.ZERO
	running = false


func advance(axis: Vector2, brake: bool, dt: float, shift := false):
	if dt <= 0.:
		return
	blocked = false
	var intent := Vector2(axis.x, axis.y / DECK_Y).normalized()
	if not aboard:
		var prev := person
		var step := intent * dt * (FOOT_SPEED if shift else RUN_SPEED)
		for delta in [Vector2(step.x, 0), Vector2(0, step.y)]:
			if safe_on_foot(person + delta) and map.climbs(person, person + delta):
				person += delta
		walking = (person - prev) / dt
		running = (not shift) and not walking.is_zero_approx()
		return
	if brake:
		halt()
		return
	if intent == Vector2.ZERO:
		speed = 0.
		motion = Vector2.ZERO
		backing = false
		if wall_turn:
			halt()
		elif pivoting:
			finish_turn(dt)
		return
	_drive_car(intent, dt, shift)


# Move the centre only as far as needed to keep both ends clear of the wall.
# This path is previewed from start to finish before the first correction.
func wall_step(p: Vector2, yaw: float) -> Vector2:
	var offset := Vector2(cos(yaw), -sin(yaw)) * AXLE
	var bound := offset.abs() + Vector2.ONE * (RADIUS + WALL_SKIN)
	var q := p.clamp(yard.position + bound, yard.end - bound)
	for i in [-1., 0., 1.]:
		for solid in solids:
			var probe: Vector2 = q + offset * i
			var diff := probe - probe.clamp(solid.position, solid.end)
			if diff.length_squared() < (RADIUS + WALL_SKIN) * (RADIUS + WALL_SKIN):
				q += diff.normalized() * (RADIUS + WALL_SKIN - diff.length())
		for block: Array in turned:
			var probe: Vector2 = q + offset * i
			var diff := probe - Plan.nearest(block, probe)
			if diff.length_squared() < (RADIUS + WALL_SKIN) * (RADIUS + WALL_SKIN):
				q += diff.normalized() * (RADIUS + WALL_SKIN - diff.length())
	return q


func corner_path(to: float, intent: Vector2, start := car, heading := angle) -> Vector2:
	var turn := angle_difference(heading, to)
	var count := maxi(1, ceili(absf(turn) / TURN_SAMPLE))
	var p := start
	for i in range(1, count + 1):
		var yaw := heading + turn * i / count
		var q := wall_step(p, yaw)
		var delta := q - p
		# Reject going through a thin barrier, shifting into traffic against
		# the requested direction or pushing sideways between two walls.
		if (
			delta.length() > AXLE * TURN_SAMPLE * 1.6 + WALL_SKIN
			or (q - start).dot(intent) < -WALL_SKIN * 2.
			or not fits(q, yaw)
		):
			return Vector2.INF
		p = q
	return p


func plan_turn(target: float, intent: Vector2) -> bool:
	var diff := absf(angle_difference(angle, target))
	pivoting = false
	turning_back = false
	backing = false
	wall_turn = false
	if diff <= .001:
		return true
	if clear_arc(target):
		turning_back = diff > PI * .51
	elif diff > PI * .5 and clear_arc(target + PI):
		backing = true
		target += PI
	elif diff <= PI * .75 and corner_path(target, intent).is_finite():
		wall_turn = true
	else:
		return false
	pivot_target = target
	pivoting = absf(angle_difference(angle, target)) > .001
	return true


func turn_at_wall(intent: Vector2, dt: float, precision: bool):
	# Cap wheel-end travel by the requested street speed even on a slow frame.
	var cap := FINE_SPEED if precision else MANEUVER_SPEED
	var yaw := rotate_toward(angle, pivot_target, dt * cap / AXLE)
	var next := corner_path(yaw, intent)
	if not next.is_finite():
		halt()
		blocked = true
		return
	# Use the available part of the step to travel along the wall. Recheck
	# the remaining sweep at that position before committing the movement.
	var shift := next - car
	var lateral := shift - intent * shift.dot(intent)
	var limit := minf(cap, absf(speed) + ACCEL * dt) * dt
	var available := sqrt(maxf(0., limit * limit - lateral.length_squared()))
	var dest := next + intent * maxf(0., available - shift.dot(intent))
	if fits(dest, yaw) and corner_path(pivot_target, intent, dest, yaw).is_finite():
		next = dest
	motion = (next - car) / dt
	speed = motion.length()
	car = next
	angle = wrapf(yaw, -PI, PI)
	pivoting = absf(angle_difference(angle, pivot_target)) > .0001
	wall_turn = pivoting


# Project nearby walls onto the axis perpendicular to the requested road.
# Find a strip that can take the full vehicle. A corner at most one vehicle
# width away can be rounded. A long wall or a blind alley stays closed.
func opening(intent: Vector2) -> Vector2:
	var side := Vector2(absf(intent.y), absf(intent.x))
	var gap := RADIUS + SWEEP_PAD + WALL_SKIN
	var reach := 2. * (AXLE + RADIUS) + RADIUS
	var spans: Array[Vector2] = []
	for block in hulls:
		var delta := block.get_center() - car
		var length := absf(intent.dot(block.size)) * .5
		var along := intent.dot(delta)
		if along + length < 0. or along - length > reach:
			continue
		var mid := side.dot(delta)
		var half := side.dot(block.size) * .5 + gap
		spans.append(Vector2(mid - half, mid + half))
	# A post can overlap the shadow of a much wider building. Check both
	# sides before choosing the nearer gap so a short rail can't mislead us.
	var left := clear_strip(spans, -1.)
	var right := clear_strip(spans, 1.)
	var shift := left if absf(left) < absf(right) else right
	if absf(shift) > 2. * RADIUS:
		return Vector2.ZERO
	var lo: float = -INF
	var hi: float = INF
	for span in spans:
		if span.y <= shift:
			lo = maxf(lo, span.y)
		if span.x >= shift:
			hi = minf(hi, span.x)
	if hi - lo < 2. * RADIUS:
		shift = (lo + hi) * .5
	elif absf(forward().dot(intent)) < .1:
		# Sweep radius minus the perpendicular clearance of a post next
		# to the vehicle. The diagonal to the post is AXLE + gap.
		var room := sqrt(AXLE * (AXLE + 2. * gap)) - gap
		shift = clampf(0., lo + room, hi - room)
	return side * clampf(shift, -2. * RADIUS, 2. * RADIUS)


func clear_strip(spans: Array[Vector2], toward: float) -> float:
	var candidate := 0.
	for i in spans.size():
		var start := candidate
		for span in spans:
			if candidate > span.x and candidate < span.y:
				candidate = span.x if toward < 0. else span.y
		if absf(candidate) > 2. * RADIUS or start == candidate:
			break
	return candidate


# When two keys overlap at a wall, keep the component that leads along it.
# Test ahead by a wheel radius to avoid toggling between diagonal and slide.
func slide_axis(intent: Vector2) -> Vector2:
	if intent.x == 0. or intent.y == 0.:
		return intent
	var probe := RADIUS * .5
	if fits(car + intent * probe, -intent.angle()) and clear_arc(-intent.angle()):
		return intent
	var x := Vector2(signf(intent.x), 0.)
	var y := Vector2(0., signf(intent.y))
	var first := y if absf(forward().y) > absf(forward().x) else x
	for axis: Vector2 in [first, x + y - first]:
		if fits(car + axis * probe, -axis.angle()):
			return axis
	return intent


# Somebody right in front. Driving away from people always works.
func hits(dest: Vector2) -> bool:
	for p in crowd:
		var room := spacing(p, dest, angle)
		if room < RADIUS + .3 and room < spacing(p, car, angle):
			return true
	return false


# From the line between the axles of a car to a point.
static func spacing(p: Vector2, at: Vector2, heading: float) -> float:
	var rel := (p - at).rotated(heading)
	return Vector2(maxf(absf(rel.x) - AXLE, 0.), rel.y).length()


func take_step(delta: Vector2, dt: float) -> bool:
	var dest := car + delta
	if not fits(dest, angle) or hits(dest) or (pivoting and not clear_arc(pivot_target, dest)):
		return false
	car = dest
	motion = delta / dt
	speed = motion.length() * (-1. if backing else 1.)
	return true


func _drive_car(intent: Vector2, dt: float, precision: bool):
	intent = slide_axis(intent)
	var correction := Vector2.ZERO
	if not precision and (intent.x == 0. or intent.y == 0.):
		correction = opening(intent)
	var target := -intent.angle()
	# Reserve cruise for open road. On a bend, while reversing, or without
	# enough room to step out on both sides, keep the original handling.
	var cap := MANEUVER_SPEED
	if precision:
		cap = FINE_SPEED
	elif (
		correction.is_zero_approx()
		and absf(angle_difference(angle, target)) < .001
		and fits(car, angle, SEAT_GAP)
	):
		cap = CRUISE
	var magnitude := minf(cap, absf(speed) + ACCEL * dt)
	var distance := magnitude * dt
	# If the tail is still between the rails, advance along them until the
	# turn actually fits. Releasing the key cancels this on the next frame.
	if (
		correction.length_squared() > .0001
		and (absf(intent.dot(forward())) < .1 or motion.dot(correction) > 0.)
		and not clear_arc(target)
	):
		halt()
		if take_step(correction.limit_length(distance), dt):
			return
	# Keep backing out until release, even as more space becomes available.
	var same_request := (
		absf(angle_difference(pivot_target, target + (PI if backing else 0.))) < .001
	)
	if not (same_request and (pivoting or backing)) and not plan_turn(target, intent):
		halt()
		blocked = true
		return
	if wall_turn:
		turn_at_wall(intent, dt, precision)
		return
	if pivoting:
		finish_turn(dt)
		if pivoting and turning_back:
			speed = 0.
			motion = Vector2.ZERO
			return
	var step := intent * distance
	if pivoting and not precision and speed > FINE_SPEED and not backing:
		# Ease into a moving turn, but keep a standing start exact.
		step = forward().lerp(intent, .45).normalized() * distance
	if not correction.is_zero_approx():
		# Blend cross-street and forward travel without granting extra speed.
		var bend := correction.limit_length(distance / sqrt(2.))
		step = bend + intent * sqrt(maxf(0., distance * distance - bend.length_squared()))
	if take_step(step, dt):
		return
	if not correction.is_zero_approx() and take_step(correction.limit_length(distance), dt):
		return
	# Something beside the tail keeps it from lining up yet. Slip past that first.
	if not correction.is_zero_approx():
		var past := wall_step(car + intent * distance, angle) - car
		if past.dot(intent) > distance * .5 and past.length() < distance * 1.5 and take_step(past, dt):
			return
	speed = 0.
	motion = Vector2.ZERO
	if not pivoting:
		halt()
		blocked = true


func finish_turn(dt: float):
	angle = rotate_toward(angle, pivot_target, dt * TURN_RATE)
	if absf(angle_difference(angle, pivot_target)) < .0001:
		angle = wrapf(pivot_target, -PI, PI)
		pivoting = false
