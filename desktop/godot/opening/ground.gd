extends "res://world/scenic/plan.gd"
## The salt flat in the dust. Cal comes from the lamp at the sea wall on the right and follows the stakes to the left.
## The water truck stands at the end of them. The way it can take goes up and away from there, and the stakes stop halfway:
## from then on only the lamp at home says where home is.
const HOME := Vector2(60.0, 4.0)       # Nora's lamp in the gap of the sea wall
const TRUCK := Vector2(-66.0, -9.0)    # where the water truck came to stand
const HEADING := PI + 0.42
const LOST := Vector2(-39.0, -50.0)    # the last stake of the truck's way
const TUG := Vector2(8.6, -5.0)        # the stern of the Stranded Tug. The stakes lead round it (docs/design/greystone.md), so he passes right below its side
const TUG_YAW := 0.05
## The diggers mark the way they have tried with bare stakes: x, z, lean, 0 standing or 1 down
const STAKES := [
	[53.0, 1.4, 0.05, 0], [46.6, -1.2, -0.08, 0], [40.0, 0.6, 0.11, 0], [33.2, -1.6, 0.02, 0], [26.4, -0.4, 0.20, 0], [19.6, -1.2, -0.05, 0],
	[12.6, 0.3, 0.09, 0], [5.8, -1.5, 0.04, 0], [-0.8, -0.4, 0.42, 0], [-6.4, -2.2, 0.0, 1],
	[-31.0, -3.6, -0.06, 0], [-37.6, -5.2, 0.10, 0], [-44.2, -6.4, 0.04, 0], [-50.8, -7.0, -0.12, 0], [-57.2, -9.0, 0.06, 0],
	[-62.5, -15.4, 0.05, 0], [-59.0, -21.6, -0.07, 0], [-55.4, -27.6, 0.09, 0], [-51.4, -33.4, 0.03, 0], [-47.6, -39.4, -0.10, 0], [-43.4, -45.0, 0.40, 0], [-39.0, -50.0, 0.0, 1],
]
## Where brine has eaten the crust from below: thin, damp and dark, never open water. A wheel through it costs water: x, z, half width, half depth
const POOLS := [
	[-53.0, -20.2, 2.8, 1.7], [-58.6, -32.0, 3.0, 1.8], [-44.0, -33.2, 3.0, 1.9], [-49.6, -46.6, 3.0, 1.8],
	[-32.0, -43.4, 3.4, 2.0], [-26.0, -47.6, 2.8, 1.7], [-21.0, -37.4, 3.6, 2.2], [-12.6, -41.0, 3.0, 1.9], [-9.4, -31.0, 3.2, 2.0], [-0.4, -36.0, 2.8, 1.8],
	[17.0, -17.6, 3.2, 1.9], [23.0, -22.0, 2.8, 1.7], [27.6, -10.4, 3.2, 1.9], [35.6, -13.4, 2.8, 1.7], [39.0, -4.2, 2.6, 1.6], [47.4, -8.4, 2.8, 1.6],
	[21.0, 6.6, 3.2, 1.6], [-14.6, 6.4, 3.4, 1.8], [-36.4, 1.4, 2.6, 1.4], [30.0, -5.6, 2.6, 1.5],
]

## Where the crust has been pushed up. Nothing lies out here but the tug: docs/design/greystone.md knows only that and the beacons
## x, z, half as long, turned by, how high
const RIDGES := [
	[-25.2, -4.5, 4.4, 0.08, 1.25], [-25.0, -24.2, 4.8, -0.22, 0.85], [24.5, 9.6, 4.8, -0.12, 0.70],      # the first one stands behind the small fight and catches its light
	[27.4, -5.0, 2.6, 0.30, 0.60], [-14.5, -34.6, 2.0, -0.5, 0.70], [-55.6, -13.4, 1.6, 0.6, 0.60], [-15.2, -6.2, 2.0, 0.15, 0.55], [18.4, -25.6, 2.0, -0.2, 0.60],
	[-24.0, 3.8, 2.4, 0.35, 0.45], [-20.0, -52.6, 2.4, -0.3, 0.60], [45.0, -5.4, 3.0, 0.10, 0.50], [-36.0, -36.5, 4.0, -0.2, 0.50], [-11.0, -28.6, 3.4, 0.25, 0.45], [8.0, -24.6, 4.0, 0.3, 0.50], [10.0, -12.6, 3.4, 0.2, 0.45], [-64.0, 4.2, 5.0, 0.05, 0.50],
]
## Old salt pried loose and piled up: x, z, turned by, rows
const STACKS := [[36.4, -4.2, 0.25, 4], [37.9, -4.6, -0.10, 3], [35.3, -4.9, 0.05, 2], [-38.4, -2.0, 0.30, 4], [-37.0, -2.6, -0.2, 2], [-3.0, -44.4, 0.1, 4], [-1.5, -44.9, 0.4, 3], [8.4, -31.0, -0.2, 4]]

## Salt shovelled together at the foot of the sea wall, waiting to be carried in. x, z, half as wide, turned by, how high, 1 the iron still stands there.
## Outside the strip one can walk on, and no farther from the wall than this: from up there one looks over an empty flat
const PILES := [[58.4, -8.6, 1.6, 0.10, 1.40, 0], [57.9, 10.4, 1.4, -0.14, 1.15, 1]]


var grinding := 0.0                    # seconds left in which the truck breaks its way over a ridge


func _init() -> void:
	spot = Vector2(50.0, 0.8)
	yard = Rect2(-82, -72, 152, 84)
	for r: Array in RIDGES:
		blocks.append([r[0], r[1], r[2], 0.6, r[3]])
	for r: Array in PILES:
		blocks.append([r[0], r[1], r[2], r[2] * 0.8, 0.0])
	blocks.append([TUG.x + 8.0, TUG.y - 0.3, 8.6, 2.9, TUG_YAW])
	blocks += [[36.6, -4.5, 1.9, 0.7, 0.0], [-37.8, -2.3, 1.4, 0.6, 0.0], [-2.3, -44.6, 1.4, 0.7, 0.0], [8.4, -31.0, 0.8, 0.5, 0.0]]


## On foot he keeps to the strip along the stakes.
func inside(p: Vector2) -> bool:
	return p.x < 56.0 and p.x > -76.0 and p.y < 4.8 and p.y > (-6.4 if p.x > -20.0 else -15.0)


func roomy(p: Vector2, r: float) -> bool:
	return grinding > 0.0 or super(p, r)


## Which of the thin places a wheel at a point stands on, -1 for none.
static func pool(p: Vector2) -> int:
	for i in POOLS.size():
		var q: Array = POOLS[i]
		if ((p - Vector2(q[0], q[1])) / Vector2(q[2], q[3])).length_squared() < 0.72:
			return i
	return -1
