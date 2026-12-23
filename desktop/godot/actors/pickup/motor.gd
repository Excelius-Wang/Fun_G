extends RefCounted
## The pump motor from the depot, the same green one as on the rack there. Stands on its feet, shaft towards +X.
const Kit = preload("res://world/scenic/mesh.gd")
const GREEN := "4d7f6d"
const AXIS := 0.27


static func build(root: Node3D, mat: Material, place: Transform3D) -> MeshInstance3D:
	var k := Kit.new(77)
	var along := Kit.turn(0, 0, -PI / 2)   # a lathe turns round Y, the motor lies down
	for x: float in [-0.20, 0.20]:
		k.box(Vector3(x, 0.04, 0), Vector3(0.12, 0.08, 0.46), "56514f", Kit.STEEL, 0.5)
	k.rod(Vector3(-0.28, AXIS, 0), Vector3(0.28, AXIS, 0), 0.195, GREEN, Kit.PAINT, 0.5, 18)
	for i in 16:
		var a := TAU * i / 16.0
		k.box(Vector3(0, AXIS + cos(a) * 0.205, sin(a) * 0.205), Vector3(0.50, 0.05, 0.022), GREEN, Kit.PAINT, 0.45, Kit.turn(0, a))
	# Fan cowl behind, end bell and bare shaft in front
	k.lathe(Vector3(-0.44, AXIS, 0), [Vector2(0, 0), Vector2(0.17, 0), Vector2(0.225, 0.04), Vector2(0.225, 0.17), Vector2(0, 0.17)], "3d6257", Kit.PAINT, 0.6, along, 18)
	k.lathe(Vector3(0.28, AXIS, 0), [Vector2(0.225, 0), Vector2(0.225, 0.05), Vector2(0.10, 0.11), Vector2(0, 0.11)], "a4553a", Kit.PAINT, 0.5, along, 18)
	k.rod(Vector3(0.38, AXIS, 0), Vector3(0.52, AXIS, 0), 0.036, "c3c6c2", Kit.STEEL, 0.1, 9)
	# Terminal box with its maker's plate
	k.box(Vector3(0.04, AXIS + 0.27, 0), Vector3(0.24, 0.14, 0.19), "5b8d7a", Kit.PAINT, 0.4)
	k.box(Vector3(0.04, AXIS + 0.27, 0.10), Vector3(0.13, 0.06, 0.01), "d8c6a6", Kit.STEEL, 0.1)
	var m: MeshInstance3D = k.bake(root, "Motor", mat)
	m.transform = place
	return m
