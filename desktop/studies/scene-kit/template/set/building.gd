extends RefCounted
## NAME: a plain hut that already runs. Replace it part by part, one function for each part of the building.
## Origin is the middle of the front wall on the ground, +Z faces the camera. One unit is a metre on the plan.
const Kit = preload("../../scene-kit/kit/mesh.gd")
const T = preload("../../scene-kit/kit/tones.gd")
const Walls = preload("../../scene-kit/kit/walls.gd")
const WIDE := 5.0
const HIGH := 2.9
const DEEP := 3.0
const DOOR := Rect2(1.35, 0.0, 1.0, 2.2)
const PANE := Rect2(3.0, 1.1, 1.3, 1.1)

var lamps: Array = []   # where, colour, strength, reach, casts shadows


func build(root: Node3D, mat: Material) -> void:
	for part in ["shell", "roof", "front", "hangings"]:
		var k := Kit.new(hash(part) % 9973)
		call(part, k)
		k.bake(root, part, mat)


func shell(k: Kit) -> void:
	k.push(Transform3D(Basis.IDENTITY, Vector3(-WIDE * 0.5, 0, 0)))
	Walls.masonry(k, WIDE, HIGH, [DOOR, PANE], 0.72, 0.6)
	Walls.window(k, PANE.position.x, PANE.position.y, PANE.size.x, PANE.size.y, 3, 2, T.DEEP)
	k.box(Vector3(DOOR.get_center().x, 1.1, -0.24), Vector3(1.0, 2.2, 0.08), T.TEAL, Kit.PAINT, 0.5)
	k.pop()
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * (WIDE * 0.5 - 0.15), HIGH * 0.5, -DEEP * 0.5), Vector3(0.3, HIGH, DEEP), T.BRICK[2], Kit.PLASTER, 0.5)
	k.box(Vector3(0, HIGH * 0.5, -DEEP), Vector3(WIDE, HIGH, 0.3), T.BRICK[4], Kit.PLASTER, 0.5)


func roof(k: Kit) -> void:
	var x := -WIDE * 0.5 - 0.3
	while x < WIDE * 0.5 + 0.2:
		var w := k.r(0.75, 0.95)
		k.fluted(Vector3(x, HIGH - 0.05 + k.r(0, 0.03), 0.55), Vector3(w + 0.06, 0, 0), Vector3(0, 1.05, -DEEP - 0.7), k.pick([T.RUST, T.TEAL, T.CREAM]), 0.6, 0.02)
		x += w


func front(k: Kit) -> void:
	k.box(Vector3(-0.65, 0.06, 0.35), Vector3(1.4, 0.12, 0.6), T.STONE[3], Kit.STONE, 0.4)
	k.crate(Vector3(2.35, 0, 0.65), Vector3(0.7, 0.6, 0.6), T.OAK, 0.2)
	# Sign: a picture, no lettering. Draw the shop's own with Kit.cutout
	k.box(Vector3(-0.65, 3.30, 0.66), Vector3(1.5, 0.8, 0.08), T.DEEP, Kit.PAINT, 0.4)
	Kit.cutout(k, [Vector2(-0.22, 0), Vector2(0, -0.28), Vector2(0.22, 0), Vector2(0, 0.28)], Vector3(-0.65, 3.30, 0.70), 0.0, 0.05, T.CREAM)
	lamps.append([Vector3(-0.65, 3.6, 1.5), "ffc277", 1.6, 2.4, false])


func hangings(k: Kit) -> void:
	# The wind moves whatever flex gives a reach in metres: none where it is nailed up, most at the loose edge
	k.flex = func(p: Vector3) -> float: return Kit.HUNG + clampf((2.55 - p.y) * 0.4, 0.0, 0.3)
	k.quad(Vector3(0.35, 2.05, 0.75), Vector3(2.05, 2.05, 0.75), Vector3(2.05, 2.55, 0.05), Vector3(0.35, 2.55, 0.05), T.RUST, Kit.CLOTH, 0.3)
