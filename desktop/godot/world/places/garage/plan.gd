extends "res://world/scenic/plan.gd"
## The ground of the repair shop: a stone quay in front of it, a ramp and two flights of steps down to the road,
## and a gap in the sea wall that leads to the dry pan.
const ROAD := -0.9
const PAN := -1.7
const EDGE := 2.75     # front of the quay
const QUAY_END := 6.6  # where the quay drops to the gap
const RAMP := Vector2(-1.75, 2.15)
const HOUSE := Transform3D(Basis(Vector3(0.98769, 0, -0.15643), Vector3(0, 1, 0), Vector3(0.15643, 0, 0.98769)), Vector3(-1.1, 0, -1.7))
const STALL := Transform3D(Basis.IDENTITY, Vector3(0.55, 0.03, 1.25))   # where the pickup stands, nose out
const PARKED := Vector2(-0.361, -0.551)   # the same on the plan
const HEADING := 0.157 - PI * 0.5
const MACK := Vector2(-2.3, -0.35)
const SHED := [-10.6, 8.2, 3.9, 2.3, -0.10]   # the roofs across the road


func _init() -> void:
	spot = Vector2(-4.5, 1.75)
	yard = Rect2(-13.6, -9.4, 27.6, 20.8)
	blocks = [
		_house(-6.3, -2.06, -5.8, 0.0), _house(3.3, 6.3, -5.8, 0.0), _house(-2.06, 3.3, -5.8, -1.95), [-5.9, -1.0, 2.15, 1.05, 0.157], [3.35, -1.95, 1.6, 0.85, 0.157],
		[-4.4, -6.1, 11.4, 0.75, 0.0], [12.2, -6.1, 2.5, 0.75, 0.0], [-11.9, 0.42, 1.75, 0.10, 0.07], [-8.42, 0.18, 0.45, 0.08, 0.0], [-9.70, 0.95, 0.30, 0.30, 0.0], [-10.8, -2.1, 2.6, 1.7, 0.0],
		[1.75, -0.95, 0.65, 0.4, 0.35], [3.1, -1.35, 0.8, 0.4, 0.1], [4.4, -1.3, 0.65, 0.45, 0.0], [-2.15, 2.1, 0.22, 0.2, 0.0], [2.98, 1.65, 0.5, 0.42, 0.0], [-7.5, 0.95, 0.4, 0.35, 0.0],
		[-6.0, 0.35, 0.95, 0.35, 0.1], [-7.05, 0.5, 0.4, 0.4, 0.0], [-3.2, 0.25, 0.4, 0.35, 0.0], [5.4, -3.4, 1.3, 0.55, 0.0], [4.95, -2.45, 0.5, 0.4, 0.0], [5.3, -4.9, 1.0, 0.5, 0.0], [-8.35, -0.75, 0.7, 0.65, 0.12],
		[7.55, -3.5, 0.35, 0.3, 0.0], [8.0, -3.8, 0.3, 0.3, 0.0], [7.6, 5.4, 1.75, 0.5, 0.0], [11.3, 1.6, 0.25, 0.25, 0.0],
		[MACK.x, MACK.y, 0.22, 0.16, 0.0], SHED,
	]
	# A car comes down the ramp and nowhere else, and stays this side of the sea wall
	rails = [
		[-8.0, EDGE, 6.0, 0.12, 0.0], [4.52, EDGE, 2.1, 0.12, 0.0], [QUAY_END, -1.0, 0.12, 3.75, 0.0],
		[RAMP.x - 0.14, 3.45, 0.14, 1.2, 0.0], [RAMP.y + 0.14, 3.45, 0.14, 1.2, 0.0],   # tyres roll over the last low bit of the kerb
		[-3.05, 3.5, 1.0, 0.72, 0.0], [7.3, -0.6, 0.72, 1.25, 0.0], [8.35, -5.3, 1.6, 0.25, 0.0],
	]
	# Day's end. Burt rakes up spilt salt, Clara brings the washing home along the quay, Garrick prices the pickup,
	# Toby and Rusty have been told not to touch what is behind the hand
	var out := [["walk", 5.2, 0.9], ["walk", 2.2, 1.0], ["walk", 1.95, 2.3], ["walk", 0.2, 2.45], ["walk", -1.45, 2.55], ["walk", -2.75, 2.6], ["do", "stand", 5.0], ["walk", -4.4, 2.0]]
	var home := [["walk", -3.0, 2.6], ["walk", 0.2, 2.45], ["walk", 1.95, 2.3], ["walk", 2.2, 1.0], ["walk", 5.2, 0.9]]
	folk = [
		["burt", Vector2(10.05, -2.3), [["do", "rake", 7.5], ["do", "stand", 3.5]]],
		["garrick", Vector2(3.85, 1.9), [["do", "tap", 8.0, "left"], ["do", "stand", 3.0]]],
		["toby", Vector2(-11.95, 1.5), [["do", "stand", 1.7], ["do", "jump", 1.78], ["do", "stand", 2.9], ["do", "jump", 0.89]]],
		["rusty", Vector2(-10.75, 1.5), [["do", "stand", 1.5, "left"], ["do", "wag", 2.4], ["do", "beg", 1.7], ["do", "wag", 1.2]]],
		["clara", Vector2(6.1, -0.3), out + [["walk", -13.8, 2.1], ["do", "stand", 6.0], ["walk", -4.4, 2.0]] + home + [["walk", 6.2, -0.6], ["walk", 8.3, -0.6], ["walk", 13.5, 0.2], ["do", "stand", 6.0], ["walk", 8.3, -0.6], ["walk", 6.2, -0.6]]],
	]
	settle()


## A block given in the house's own measures: from and to along its front, from and to in depth.
static func _house(x0: float, x1: float, z0: float, z1: float) -> Array:
	var c := HOUSE * Vector3((x0 + x1) * 0.5, 0, (z0 + z1) * 0.5)
	return [c.x, c.z, (x1 - x0) * 0.5, (z1 - z0) * 0.5, 0.157]


func floor_at(p: Vector2) -> float:
	var e := EDGE
	if p.x <= QUAY_END and p.y <= e:
		if p.x > RAMP.x and p.x < RAMP.y and p.y > e - 0.5:
			return -0.92 * (p.y - e + 0.5) / 3.0
		return 0.05 if p.y > e - 0.47 else 0.0   # the row of coping stones
	if p.x > RAMP.x and p.x < RAMP.y and p.y < e + 2.5:
		return -0.92 * (p.y - e + 0.5) / 3.0
	if p.x > -4.05 and p.x < -2.05 and p.y < e + 1.44:
		return ROAD * (p.y - e) / 1.44
	if p.x < QUAY_END + 1.4 and p.y > -1.85 and p.y < 0.65 and p.x > QUAY_END:
		return ROAD * (p.x - QUAY_END) / 1.4
	if p.y < -5.0:
		return maxf(PAN, ROAD + (p.y + 5.0) * 0.22)
	return ROAD


func inside(p: Vector2) -> bool:
	return not (p.x < -12.8 or (p.x < -6.4 and p.y > EDGE + 0.1) or p.x > 12.4 or p.y > 8.6 or p.y < -9.0 or (p.y < -5.2 and (p.x < 7.3 or p.x > 9.4)))
