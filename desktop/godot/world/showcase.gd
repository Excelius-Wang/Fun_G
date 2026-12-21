extends RefCounted
## The clock dial and street props use pixel cutouts. All shop volumes, roofing
## and canvas are baked with the other architectural Parts.

const FACADE_SHADER := preload("res://shaders/hd2d_facade.gdshader")
const PROP_SHADER := preload("res://shaders/hd2d_prop.gdshader")
const SHADOW_SHADER := preload("res://shaders/hd2d_contact_shadow.gdshader")
const PITCH_DEG := 38.0


static func make_prop_sprite(
	parent: Node3D,
	title: String,
	prefix: String,
	pos: Vector3,
	size_m: Vector2,
	with_shadow := true,
	cast_shadows := true
) -> Node3D:
	## Creates a 1:1 human-scale upright 2.5D pixel prop card (feet pinned cleanly at y=0,
	## vertical tilt compensated by 1/cos(38 deg) so pixel aspect matches our characters!).
	var holder := Node3D.new()
	holder.name = title
	holder.position = pos
	parent.add_child(holder)

	var mi := MeshInstance3D.new()
	mi.name = "Sprite"
	var q := QuadMesh.new()
	var h_proj := size_m.y / cos(deg_to_rad(PITCH_DEG))
	q.size = Vector2(size_m.x, h_proj)
	mi.mesh = q
	mi.position = Vector3(0.0, h_proj * 0.5, 0.0)
	if not cast_shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var sm := ShaderMaterial.new()
	sm.shader = PROP_SHADER
	sm.set_shader_parameter("albedo_tex", load("res://assets/world/" + prefix + ".png"))
	sm.set_shader_parameter("normal_tex", load("res://assets/world/" + prefix + "_normal.png"))
	mi.material_override = sm
	holder.add_child(mi)

	if with_shadow:
		var sh := MeshInstance3D.new()
		sh.name = "ContactShadow"
		var sq := PlaneMesh.new()
		sq.size = Vector2(size_m.x * 1.18, maxf(0.42, size_m.x * 0.72))
		sh.mesh = sq
		sh.position = Vector3(0.0, 0.02, 0.04)
		sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sh_mat := ShaderMaterial.new()
		sh_mat.shader = SHADOW_SHADER
		sh_mat.set_shader_parameter("opacity", 0.44)
		sh_mat.render_priority = 2
		sh.material_override = sh_mat
		holder.add_child(sh)
	return holder


static func build_showcase(built: Node3D, _shed: Transform3D) -> void:
	# The dial sits just in front of the bronze casing in reclaimed.gd.
	var dial := MeshInstance3D.new()
	dial.name = "ShowcaseClockFace"
	var face := QuadMesh.new()
	face.size = Vector2(1.62, 1.62)
	dial.mesh = face
	dial.position = Vector3(2.73, 6.42, .15)
	dial.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = FACADE_SHADER
	mat.set_shader_parameter("albedo_tex", preload("res://assets/world/showcase_clock.png"))
	mat.set_shader_parameter("normal_tex", preload("res://assets/world/showcase_clock_normal.png"))
	mat.set_shader_parameter("emission_tex", preload("res://assets/world/showcase_clock_emission.png"))
	mat.set_shader_parameter("emission_strength", 0.0)
	mat.set_shader_parameter("normal_strength", 0.48)
	dial.material_override = mat
	built.add_child(dial)


static func build_street_props(world_root: Node3D, shed: Transform3D) -> void:
	## Places curated 1:1 human-scale 2.5D hand-pixeled storytelling props in world space (scale.y = 1.0)
	## cleanly outside walking lanes so office windows, workbay & coastal view corridor breathe wide open!
	var props := Node3D.new()
	props.name = "ShowcaseStreetProps"
	world_root.add_child(props)

	# Greystone Garage: tuck drum, tires & toolbox cleanly so all 3 office windows shine unobstructed!
	var p_drum := shed * Vector3(-4.18, 0.24, 0.88)
	var p_tires := shed * Vector3(-3.45, 0.24, 1.06)
	var p_tool := shed * Vector3(0.32, 0.24, 0.96)
	make_prop_sprite(props, "GarageOilDrum", "prop_oil_drum", p_drum, Vector2(0.64, 0.94), true, true)
	make_prop_sprite(props, "GarageTires", "prop_tires", p_tires, Vector2(0.80, 0.62), true, true)
	make_prop_sprite(props, "GarageToolbox", "prop_toolbox", p_tool, Vector2(0.66, 0.52), true, false)

	# Last Bus Noodles & Water Station crisp 2.5D signpost & duty toolbox
	make_prop_sprite(props, "HarborBusPost", "prop_bus_post", Vector3(1.22, 0.015, 0.44), Vector2(0.76, 1.78), true, true)
	make_prop_sprite(props, "WaterToolbox", "prop_toolbox", Vector3(18.22, 0.015, 0.12), Vector2(0.64, 0.50), true, false)
