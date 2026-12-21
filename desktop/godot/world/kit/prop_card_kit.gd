extends RefCounted
## Scene Factory v1.0 Route-B 2.5D Prop Card Kit (empirically verified in Stage 1 A/B test).
## Wraps Showcase.make_prop_sprite for crisp 52 art-px/m normal-mapped hero props and
## container pickups, plus subtle ground beacons that toggle cleanly when emptied.

const Showcase = preload("res://world/showcase.gd")


static func place_prop(
	parent: Node3D,
	title: String,
	prefix: String,
	pos: Vector3,
	size_m: Vector2,
	with_shadow := true,
	cast_shadows := true
) -> Node3D:
	return Showcase.make_prop_sprite(parent, title, prefix, pos, size_m, with_shadow, cast_shadows)


static func place_portal_marker(
	parent: Node3D,
	title: String,
	pos: Vector3,
	size_xz: Vector2,
	col := Color("e6b05c")
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = title
	var q := PlaneMesh.new()
	q.size = size_xz
	mi.mesh = q
	mi.position = Vector3(pos.x, 0.025, pos.z)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(col.r, col.g, col.b, 0.32)
	mi.material_override = mat
	parent.add_child(mi)
	return mi
