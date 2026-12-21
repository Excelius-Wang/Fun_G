extends RefCounted
## One shared plan for the two roads, frontages, street signs and collision.
## +X goes east, +Z goes south. All dimensions are local trial metres.
const ELEVATION := 1.14
const PITCH := 38.0
const MAIN := 2.75
const BACK := 20.0
const CROSS := 25.
const GAP := 10.5
const YARD := Rect2(-41, -2.6, 82, 28)
const WATER := Vector2(6.65, 3.47)
const RADII := Vector2(2.48, 1.03)
# id, frontage centre, length, depth, eaves, wall, trim, place, notice
const HOUSES := [
	["west", Vector2(-34, -.54), 10.4, 5.6, 3.5, "9a6550", "634045", "place.west", "notice.west"],
	[
		"market",
		Vector2(-16.85, -1.04),
		9.15,
		5.9,
		3.06,
		"8e523c",
		"b85c39",
		"place.market",
		"notice.market"
	],
	["tea", Vector2(4.66, -.21), 6.23, 3.46, 2.34, "37615c", "cc6336", "place.tea", "notice.tea"],
	[
		"water",
		Vector2(17.98, -.72),
		9.35,
		5.24,
		3.07,
		"437479",
		"427983",
		"place.water",
		"notice.water"
	],
	[
		"freight",
		Vector2(34., -.78),
		11.6,
		6.,
		4.29,
		"715052",
		"be843f",
		"place.freight",
		"notice.freight"
	],
	[
		"clinic",
		Vector2(-15.3, 15.72),
		11.17,
		5.20,
		3.03,
		"c49062",
		"548276",
		"place.clinic",
		"notice.clinic"
	],
	[
		"mill",
		Vector2(1.9, 15.84),
		11.83,
		5.63,
		3.12,
		"576362",
		"995045",
		"place.mill",
		"notice.mill"
	],
	[
		"mail",
		Vector2(17.6, 15.73),
		8.65,
		5.19,
		2.96,
		"81644a",
		"b45e34",
		"place.mail",
		"notice.mail"
	],
]
const EXTRAS := [
	Rect2(-10.9, -8., 9.1, 7.68),
	Rect2(-2.09, -1., 1.44, 1.51),
	Rect2(7.56, -4.2, .69, .70),
	Rect2(9.15, -2.6, 3.95, .57),
	Rect2(-13.02, -1.71, .52, .46),
	Rect2(-21.98, 8.6, 14.97, .68),
	Rect2(-5.7, 8.6, 14.36, .68),
	Rect2(8.12, 8.6, .54, 7.69),
	Rect2(12.34, 8.6, .54, 7.69),
	Rect2(12.34, 8.6, 9.54, .68),
	Rect2(-38., 9., 8.7, 5.78),
	Rect2(29.1, 8.55, 8., 6.7),
	Rect2(-9.9, 11., 4.3, 3.1),
	Rect2(-4.65, 10., 1., 5.2),
	Rect2(-12.5, -4.7, 2.8, 2.52)
]


static func obstacles() -> Array[Rect2]:
	var solids: Array[Rect2] = []
	solids.assign(EXTRAS)
	for h in HOUSES:
		solids.append(Rect2(h[1].x - h[2] * .5, h[1].y - h[3], h[2], h[3] + .26))
	return solids


static func roadway(x: float, z: float) -> bool:
	return (
		absf(z - MAIN) < 3.05
		or absf(z - BACK) < 3.
		or absf(absf(x) - CROSS) < 3.5
		or (absf(x - GAP) < 1.84 and z > 5. and z < 18.)
	)


static func place(pos: Vector2) -> Array:
	if absf(pos.x + 6.55) < 4.6 and pos.y < 2.1:
		return ["place.garage", "notice.garage"]
	for h in HOUSES:
		if absf(pos.x - h[1].x) < h[2] * .5 and pos.y > h[1].y and pos.y < h[1].y + 2.42:
			return [h[7], h[8]]
	# New Greystone v3 living quarters & lore landmarks (checked after HOUSES so existing door prompts stay untouched)
	if pos.x >= 28.8 and pos.x <= 37.6 and pos.y >= 15.2 and pos.y <= 18.8:
		return ["place.bunkhouse", "notice.bunkhouse"]
	if pos.x >= -13.2 and pos.x <= -11.05 and pos.y >= -1.8 and pos.y <= 1.2:
		return ["place.tarped_halftrack", "notice.tarped_halftrack"]
	if pos.x >= 12.2 and pos.x <= 15.0 and pos.y >= 15.6 and pos.y <= 18.2:
		return ["place.bounty_board", "notice.bounty_board"]
	return []
