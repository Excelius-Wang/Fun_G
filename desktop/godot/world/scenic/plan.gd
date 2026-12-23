extends RefCounted
## Where one can go in a built place: blocks, limits and heights. Numbers only, so a test needs no window.
const STEP := 0.25            # anything higher is a wall, not a step
var spot := Vector2(0, 2)     # where Cal starts
var yard := Rect2(-10, -4, 20, 10)   # nothing gets out of this
var blocks: Array = []        # centre x, centre z, half width, half depth, turn
var rails: Array = []         # the same, but only wheels mind them: edges, kerbs, stairs
var folk: Array = []          # id, place, routine; see folk.gd


## Height of the ground.
func floor_at(_p: Vector2) -> float:
	return 0.0


## Outer limit of where a person can go.
func inside(p: Vector2) -> bool:
	return absf(p.x) < 10.0 and p.y > -1.0 and p.y < 6.0


## Room for a person's feet. grow adds to the space kept from a block.
func clear(p: Vector2, grow := Vector2(0.22, 0.16)) -> bool:
	if not inside(p):
		return false
	for b in blocks:
		var d := (p - Vector2(b[0], b[1])).rotated(float(b[4]))
		if absf(d.x) < float(b[2]) + grow.x and absf(d.y) < float(b[3]) + grow.y:
			return false
	return true


## One step from a to b, not up or down a wall.
func climbs(a: Vector2, b: Vector2) -> bool:
	return absf(floor_at(a) - floor_at(b)) < STEP


## The point of a block that is nearest to p.
static func nearest(b: Array, p: Vector2) -> Vector2:
	var half := Vector2(b[2], b[3])
	var c := Vector2(b[0], b[1])
	return c + (p - c).rotated(float(b[4])).clamp(-half, half).rotated(-float(b[4]))


## Room for a wheel or a bumper: a circle.
func roomy(p: Vector2, r: float) -> bool:
	for list: Array in [blocks, rails]:
		for b: Array in list:
			if nearest(b, p).distance_squared_to(p) < r * r:
				return false
	return true


## People who stand still are in the way like anything else.
func settle() -> void:
	for f: Array in folk:
		if not (f[2] as Array).any(func(s: Array) -> bool: return s[0] == "walk"):
			blocks.append([f[1].x, f[1].y, 0.22, 0.16, 0.0])
