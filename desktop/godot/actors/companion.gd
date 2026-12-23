extends RefCounted
## Whoever walks along follows the player's own footsteps, so no path has to be found.
const Travel = preload("res://actors/travel.gd")
const BEHIND := 1.32
var pos := Vector2(1.36, 0.16)
var moving := false
var running := false
var trail: Array[Vector2] = []


func reset(m: Travel) -> void:
	pos = m.person + Vector2(1.36, 0.14)
	if not m.safe_on_foot(pos):
		pos = m.person + Vector2(-1.36, 0.14)
	if not m.safe_on_foot(pos):
		pos = m.person + Vector2(0.0, 0.9)
	trail.clear()
	trail.append(pos)
	trail.append(m.person)
	moving = false
	running = false


## One step. Gives the speed for the legs. Starting and stopping have different thresholds, so nothing jitters.
func follow(m: Travel, dt: float, along := true) -> Vector2:
	if not m.aboard:
		if trail.is_empty() or trail[trail.size() - 1].distance_to(m.person) >= 0.06:
			trail.append(m.person)
			if trail.size() > 160:
				trail.pop_front()
	if not along or m.aboard:
		pos = m.car + Vector2(-1.2, 0.2)
		moving = false
		running = false
		return Vector2.ZERO
	var to := point_behind(BEHIND, m.person + Vector2(BEHIND, 0.14)) - pos
	var dist := to.length()
	if moving:
		if dist < 0.07:
			moving = false
	elif dist > 0.20:
		moving = true
	if not moving:
		running = false
		return Vector2.ZERO
	var leader_moves := m.walking.length_squared() > 0.04
	if (m.running and leader_moves) or dist > 1.25:
		running = true
	elif dist < 0.50:
		running = false
	var pace := Travel.RUN_SPEED if running else Travel.FOOT_SPEED
	var catch_up := clampf((dist - 0.30) * 2.0, 0.0, 1.35) if running else clampf((dist - 0.25) * 1.4, 0.0, 0.65)
	var step := to.normalized() * minf(dist, (pace + catch_up) * dt)
	pos += step
	return step / maxf(dt, 0.001)


func point_behind(back: float, fallback: Vector2) -> Vector2:
	if trail.is_empty():
		return fallback
	var gone := 0.0
	for i in range(trail.size() - 1, 0, -1):
		var length := trail[i].distance_to(trail[i - 1])
		if gone + length >= back:
			return trail[i].lerp(trail[i - 1], (back - gone) / maxf(0.001, length))
		gone += length
	return trail[0]
