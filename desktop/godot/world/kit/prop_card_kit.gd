extends RefCounted
## Scene Factory v1.0 Route-B 2.5D Prop Card Kit (empirically verified in Stage 1 A/B test).
## Wraps Showcase.make_prop_sprite for crisp 52 art-px/m normal-mapped hero props and
## container pickups, plus subtle ground beacons that toggle cleanly when emptied.

const Showcase = preload("res://world/showcase.gd")
const FACADE_SHADER := preload("res://shaders/hd2d_facade.gdshader")
const BLANK_EMISSION := preload("res://assets/world/showcase_clock_emission.png")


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


static func place_wall_patch(
	parent: Node3D,
	title: String,
	prefix: String,
	pos: Vector3,
	width_m: float,
	normal_strength := 0.58,
	yaw := 0.0
) -> MeshInstance3D:
	## Mounts a flush 2.5D normal-mapped architectural attachment (breaker box, dispatch rack,
	## faded emblem, vent) onto a 3D wall using hd2d_facade.gdshader so it inherits real
	## sunset shadows, hemisphere twilight ambient, and building sight-cutaway occlusion.
	var tex: Texture2D = load("res://assets/world/" + prefix + ".png")
	var nrm: Texture2D = load("res://assets/world/" + prefix + "_normal.png")
	var aspect := float(tex.get_height()) / maxf(1.0, float(tex.get_width()))
	var mi := MeshInstance3D.new()
	mi.name = title
	var q := QuadMesh.new()
	q.size = Vector2(width_m, width_m * aspect)
	mi.mesh = q
	mi.position = pos
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = FACADE_SHADER
	mat.set_shader_parameter("albedo_tex", tex)
	mat.set_shader_parameter("normal_tex", nrm)
	mat.set_shader_parameter("emission_tex", BLANK_EMISSION)
	mat.set_shader_parameter("emission_strength", 0.0)
	mat.set_shader_parameter("normal_strength", normal_strength)
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func place_facade_skin(
	parent: Node3D,
	title: String,
	prefix: String,
	pos: Vector3,
	size_xy: Vector2,
	normal_strength := 0.54,
	yaw := 0.0
) -> MeshInstance3D:
	## Mounts a 40 art px/m full-building AI-to-pixel cutout facade skin flush onto a 3D wall
	## shell (hd2d_facade.gdshader). Transparent alpha cutouts expose real 3D recessed window/door
	## cavities behind the skin so sunlight still casts real 3D reveal shadows.
	var tex: Texture2D = load("res://assets/world/" + prefix + ".png")
	var nrm: Texture2D = load("res://assets/world/" + prefix + "_normal.png")
	var mi := MeshInstance3D.new()
	mi.name = title
	var q := QuadMesh.new()
	q.size = size_xy
	mi.mesh = q
	mi.position = pos
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = FACADE_SHADER
	mat.set_shader_parameter("albedo_tex", tex)
	mat.set_shader_parameter("normal_tex", nrm)
	mat.set_shader_parameter("emission_tex", BLANK_EMISSION)
	mat.set_shader_parameter("emission_strength", 0.0)
	mat.set_shader_parameter("normal_strength", normal_strength)
	mi.material_override = mat
	parent.add_child(mi)
	return mi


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
