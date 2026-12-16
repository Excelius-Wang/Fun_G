extends RefCounted
## Small batches of vertex-coloured shapes. One draw surface per moving assembly.
const PAINT = preload("res://shaders/paint.gdshader")
var pos := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()
var xform := Transform3D.IDENTITY


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint) -> void:
	var n := (b - a).cross(c - a).normalized()
	var i := pos.size()
	var col := Color(tint)
	for v in [a, b, c, d]:
		pos.append(xform * v)
		normals.append(xform.basis * n)
		colors.append(col)
	indices.append_array(PackedInt32Array([i, i + 2, i + 1, i, i + 3, i + 2]))


func panel(o: Vector3, u: Vector3, v: Vector3, tint) -> void:
	quad(o - u - v, o + u - v, o + u + v, o - u + v, tint)


func box(
	x: float, y: float, z: float, w: float, h: float, d: float, col, rot := Basis.IDENTITY
) -> void:
	var o := Vector3(x, y, z)
	var a: Vector3 = rot.x * (w / 2.0)
	var b: Vector3 = rot.y * (h / 2.0)
	var c: Vector3 = rot.z * (d / 2.0)
	panel(o + a, b, c, col)
	panel(o - a, c, b, col)
	panel(o + b, c, a, col)
	panel(o - b, a, c, col)
	panel(o + c, a, b, col)
	panel(o - c, b, a, col)


func beam(a: Vector3, b: Vector3, r: float, col) -> void:
	var delta := b - a
	var o := (a + b) / 2.0
	var up := Vector3.RIGHT if abs(delta.normalized().y) > 0.96 else Vector3.UP
	box(o.x, o.y, o.z, r, r, delta.length() + 0.01, col, Basis.looking_at(delta, up))


func tube(
	x: float, y: float, z: float, r: float, h: float, col, axis := Vector3.UP, count := 12
) -> void:
	var o := Vector3(x, y, z)
	var n := axis * h * 0.5
	var u := Vector3.RIGHT if abs(axis.x) < 0.01 else Vector3.UP
	var v := axis.cross(u)
	var p := u * r
	for j in range(1, count + 1):
		var angle := TAU * j / count
		var q := (u * cos(angle) + v * sin(angle)) * r
		quad(o + p - n, o + q - n, o + q + n, o + p + n, col)
		quad(o + n, o + p + n, o + q + n, o + n, col)
		quad(o - n, o + q - n, o + p - n, o - n, col)
		p = q


func bake(parent: Node3D, title: String, surface: Material = null) -> MeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = mesh
	if surface == null:
		surface = ShaderMaterial.new()
		surface.shader = PAINT
	node.material_override = surface
	parent.add_child(node)
	return node
