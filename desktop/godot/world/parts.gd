extends RefCounted
## Small batches of vertex-coloured shapes with automatic world-meter UVs (UV),
## per-face dimension UV2 (panel width/height in meters), and crisp lossless
## hand-crafted 32-bit HD-2D pixel-art architecture textures + normal maps.
const PAINT = preload("res://shaders/paint.gdshader")
const TEX_BRICK = preload("res://assets/world/arch_brick.png")
const NRM_BRICK = preload("res://assets/world/arch_brick_normal.png")
const TEX_METAL = preload("res://assets/world/arch_metal.png")
const NRM_METAL = preload("res://assets/world/arch_metal_normal.png")
const TEX_WOOD = preload("res://assets/world/arch_wood.png")
const NRM_WOOD = preload("res://assets/world/arch_wood_normal.png")
const TEX_CONCRETE = preload("res://assets/world/arch_concrete.png")
const NRM_CONCRETE = preload("res://assets/world/arch_concrete_normal.png")
# Opaque Parts use the spare vertex alpha channel for an optional material ID.
# Keep enum order in sync with paint.gdshader. Untagged geometry retains auto selection.
enum Finish { AUTO, IRON, TIMBER, STONE, CANVAS, ENAMEL, AMBER }

var pos := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var uvs := PackedVector2Array()
var uv2s := PackedVector2Array()
var indices := PackedInt32Array()
var xform := Transform3D.IDENTITY
var uv_offset := Vector2.ZERO
# Negative panel height tags exposed masonry and cladding within a mixed batch.
# Keep tools, task props and vehicles sheltered unless the builder opts in.
var exposed := false


static func coat(tint: String, finish: Finish) -> Color:
	return Color(Color(tint), 1.0 - float(finish) / 16.0)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint) -> void:
	var n := (b - a).cross(c - a).normalized()
	var w_u := (b - a).length()
	var w_v := (d - a).length()
	var i := pos.size()
	var col := Color(tint)
	var pts := [a, b, c, d]
	var q_uv: Array[Vector2]
	var sz: Vector2
	if w_u < 0.001 or w_v < 0.001:
		# World-consistent planar projection for cap triangles (clock dial, water tank lids, bowls)
		var ref_u := Vector3.RIGHT if abs(n.x) < 0.9 else Vector3.UP
		var tu := (ref_u - n * ref_u.dot(n)).normalized()
		var tv := n.cross(tu).normalized()
		q_uv = [
			Vector2(0.45, 0.45),
			Vector2(0.45 + (b - a).dot(tu), 0.45 + (b - a).dot(tv)),
			Vector2(0.45 + (c - a).dot(tu), 0.45 + (c - a).dot(tv)),
			Vector2(0.45 + (d - a).dot(tu), 0.45 + (d - a).dot(tv)),
		]
		sz = Vector2(0.05, 0.05)
	elif absf((b.y - a.y) / w_u) > .999 and absf(d.y - a.y) < .001:
		# Box sides whose first edge runs up (east and rear) still need
		# vertical V, so the shader applies elevation to the correct axis.
		q_uv = [Vector2(w_v, 0), Vector2(w_v, w_u), Vector2(0, w_u), Vector2.ZERO]
		sz = Vector2(w_v, w_u)
	else:
		q_uv = [Vector2(0.0, 0.0), Vector2(w_u, 0.0), Vector2(w_u, w_v), Vector2(0.0, w_v)]
		sz = Vector2(w_u, w_v)
	if exposed:
		sz.y = -sz.y
	for k in 4:
		pos.append(xform * pts[k])
		normals.append(xform.basis * n)
		colors.append(col)
		uvs.append(q_uv[k] + uv_offset)
		uv2s.append(sz)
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


func chamfer_box(
	x: float,
	y: float,
	z: float,
	w: float,
	h: float,
	d: float,
	col,
	bevel := 0.045,
	rot := Basis.IDENTITY
) -> void:
	## True 3D sculpted beveled prism (18 beveled faces + 8 corner bevels) so masonry,
	## stone stair treads, timber beams & railings catch genuine golden sunset rim specular!
	var b := minf(bevel, minf(w, minf(h, d)) * 0.28)
	if b < 0.004:
		box(x, y, z, w, h, d, col, rot)
		return
	var o := Vector3(x, y, z)
	var hx := w * 0.5
	var hy := h * 0.5
	var hz := d * 0.5
	var ix := hx - b
	var iy := hy - b
	var iz := hz - b
	var ux: Vector3 = rot.x
	var uy: Vector3 = rot.y
	var uz: Vector3 = rot.z
	var pt := func(px: float, py: float, pz: float) -> Vector3:
		return o + ux * px + uy * py + uz * pz
	# 6 main inset faces
	panel(o + ux * hx, uy * iy, uz * iz, col)
	panel(o - ux * hx, uz * iz, uy * iy, col)
	panel(o + uy * hy, uz * iz, ux * ix, col)
	panel(o - uy * hy, ux * ix, uz * iz, col)
	panel(o + uz * hz, ux * ix, uy * iy, col)
	panel(o - uz * hz, uy * iy, ux * ix, col)
	# 4 top horizontal bevel strips (catch warm golden sunset rim light!)
	quad(pt.call(-ix, hy, iz), pt.call(ix, hy, iz), pt.call(ix, iy, hz), pt.call(-ix, iy, hz), col)
	quad(pt.call(ix, hy, -iz), pt.call(-ix, hy, -iz), pt.call(-ix, iy, -hz), pt.call(ix, iy, -hz), col)
	quad(pt.call(ix, hy, iz), pt.call(ix, hy, -iz), pt.call(hx, iy, -iz), pt.call(hx, iy, iz), col)
	quad(pt.call(-ix, hy, -iz), pt.call(-ix, hy, iz), pt.call(-hx, iy, iz), pt.call(-hx, iy, -iz), col)
	# 4 vertical corner bevel strips (break up razor-sharp 90-deg silhouettes!)
	quad(pt.call(ix, -iy, hz), pt.call(hx, -iy, iz), pt.call(hx, iy, iz), pt.call(ix, iy, hz), col)
	quad(pt.call(-hx, -iy, iz), pt.call(-ix, -iy, hz), pt.call(-ix, iy, hz), pt.call(-hx, iy, iz), col)
	quad(pt.call(hx, -iy, -iz), pt.call(ix, -iy, -hz), pt.call(ix, iy, -hz), pt.call(hx, iy, -iz), col)
	quad(pt.call(-ix, -iy, -hz), pt.call(-hx, -iy, -iz), pt.call(-hx, iy, -iz), pt.call(-ix, iy, -hz), col)
	# 4 bottom bevel strips (catch warm ground bounce GI!)
	quad(pt.call(-ix, -iy, hz), pt.call(ix, -iy, hz), pt.call(ix, -hy, iz), pt.call(-ix, -hy, iz), col)
	quad(pt.call(ix, -iy, -hz), pt.call(-ix, -iy, -hz), pt.call(-ix, -hy, -iz), pt.call(ix, -hy, -iz), col)
	quad(pt.call(hx, -iy, iz), pt.call(hx, -iy, -iz), pt.call(ix, -hy, -iz), pt.call(ix, -hy, iz), col)
	quad(pt.call(-hx, -iy, -iz), pt.call(-hx, -iy, iz), pt.call(-ix, -hy, iz), pt.call(-ix, -hy, -iz), col)
	# 4 upper corner bevel triangles (degenerate quads, zero gaps on top corners!)
	quad(pt.call(ix, hy, iz), pt.call(hx, iy, iz), pt.call(ix, iy, hz), pt.call(ix, hy, iz), col)
	quad(pt.call(-ix, hy, iz), pt.call(-ix, iy, hz), pt.call(-hx, iy, iz), pt.call(-ix, hy, iz), col)
	quad(pt.call(ix, hy, -iz), pt.call(ix, iy, -hz), pt.call(hx, iy, -iz), pt.call(ix, hy, -iz), col)
	quad(pt.call(-ix, hy, -iz), pt.call(-hx, iy, -iz), pt.call(-ix, iy, -hz), pt.call(-ix, hy, -iz), col)


func catenary(
	a: Vector3, b: Vector3, sag: float, r: float, col, segments := 10
) -> Array[Vector3]:
	## Builds a graceful hanging cable between a and b and returns sampled suspension points.
	var pts: Array[Vector3] = []
	var prev := a
	pts.append(a)
	for i in range(1, segments + 1):
		var t := float(i) / float(segments)
		var p := a.lerp(b, t) - Vector3(0.0, 4.0 * sag * t * (1.0 - t), 0.0)
		beam(prev, p, r, col)
		pts.append(p)
		prev = p
	return pts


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
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = mesh
	if surface == null:
		var sm := ShaderMaterial.new()
		sm.shader = PAINT
		sm.set_shader_parameter("tex_brick", TEX_BRICK)
		sm.set_shader_parameter("nrm_brick", NRM_BRICK)
		sm.set_shader_parameter("tex_metal", TEX_METAL)
		sm.set_shader_parameter("nrm_metal", NRM_METAL)
		sm.set_shader_parameter("tex_wood", TEX_WOOD)
		sm.set_shader_parameter("nrm_wood", NRM_WOOD)
		sm.set_shader_parameter("tex_concrete", TEX_CONCRETE)
		sm.set_shader_parameter("nrm_concrete", NRM_CONCRETE)
		surface = sm
	node.material_override = surface
	parent.add_child(node)
	return node
