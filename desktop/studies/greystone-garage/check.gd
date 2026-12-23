extends SceneTree
## Headless: do the four places on the car keep out of each other's way? Exits 1 if not.
const Kit = preload("res://world/scenic/mesh.gd")
const Car = preload("res://actors/pickup/car.gd")
const Guns = preload("res://actors/pickup/guns.gd")
var bad := 0


func _initialize() -> void:
	var root := Node3D.new()
	get_root().add_child(root)
	for armed: bool in [false, true]:
		for six: bool in [false, true]:
			var car := Car.new()
			car.carrying = false
			car.build(root, null, Transform3D.IDENTITY, armed, six, "")
	var rooms := {"left": Car.SIDE_ROOM, "right": AABB(Vector3(-Car.SIDE_ROOM.end.x, Car.SIDE_ROOM.position.y, Car.SIDE_ROOM.position.z), Car.SIDE_ROOM.size), "tail": Car.TAIL_ROOM}
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for name: String in rooms:
			# Fixings stand 6 cm into the room on purpose, that is what equipment bolts to
			var room: AABB = rooms[name]
			room = AABB(room.position + Vector3(0, 0.06, 0), room.size - Vector3(0, 0.06, 0))
			var inside := 0
			var at := points(m)
			var idx: PackedInt32Array = m.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
			for i in range(0, idx.size(), 3):
				var a := at[idx[i]]
				var b := at[idx[i + 1]]
				var c := at[idx[i + 2]]
				# Long thin pieces can cross a room without a corner in it, so walk over the face
				if AABB(a, Vector3.ZERO).expand(b).expand(c).grow(0.001).intersects(room):
					for u in 25:
						for w in 25 - u:
							inside += int(room.has_point(a + (b - a) * (u / 24.0) + (c - a) * (w / 24.0)))
			expect(inside == 0, "%s room is empty (%d points)" % [name, inside])
	var stack := Vector2(0.93, -0.86).distance_to(Vector2(Car.RING.x, Car.RING.z)) - 0.10
	for kind: String in ["long", "howitzer", "twin"]:
		var low := 9.0
		var wide := 0.0
		var k := Kit.new(1)
		Guns.head(k, kind)
		var shape := k.bake(root, "Head", null)
		for v in points(shape):
			low = minf(low, v.y)
			if v.y + Car.RING.y + Car.MOUNT < 2.16:
				wide = maxf(wide, Vector2(v.x, v.z).length())
		expect(low + Car.RING.y + Car.MOUNT >= Car.SIDE_ROOM.end.y, "%s turns above the side rooms" % kind)
		expect(wide < stack, "%s clears the exhaust stack turning, %.2f of %.2f" % [kind, wide, stack])
	print("CHECK failures ", bad)
	quit(int(bad > 0))


func points(m: MeshInstance3D) -> PackedVector3Array:
	var all := PackedVector3Array()
	for i in m.mesh.get_surface_count():
		all.append_array(m.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX])
	return all


func expect(ok: bool, text: String) -> void:
	bad += int(not ok)
	print("ok   " if ok else "FAIL ", text)
