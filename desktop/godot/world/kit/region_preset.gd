extends RefCounted
## Region visual preset for Scene Factory v1.0 (calibrated to approved V2 color balance).
## Keeps wall/roof/ruin palettes inside Oldshore's dusty sunset + deep twilight aesthetic
## across 3 wasteland decay tiers: 0.40 (Living Town), 0.60 (Outer Fringe), 0.90 (Ruined Depot).

const ROAD_SHADER := preload("res://shaders/basin.gdshader")
const TEX_ROAD := preload("res://assets/world/arch_road.png")
const NRM_ROAD := preload("res://assets/world/arch_road_normal.png")
const TEX_SIDEWALK := preload("res://assets/world/arch_sidewalk.png")
const NRM_SIDEWALK := preload("res://assets/world/arch_sidewalk_normal.png")

const DECAY_TOWN := 0.40
const DECAY_FRINGE := 0.60
const DECAY_RUIN := 0.90

var id := "oldshore_arid"
var mortar := "a28b75"
var lime := "c8ae92"
var concrete := "7b746f"
var shale := "6c5f5a"
var brick_a := "96523e"
var brick_b := "7a4d45"
var oxide := "8f4533"
var iron := "3d363e"
var steel := "4e5861"
var timber := "9b6340"
var dark_wood := "5b3b30"
var teal_paint := "456d6f"
var faded_cream := "ceb48c"
var amber_glow := "f0b868"
var warm_lamp := Color("ffd094")


static func oldshore_arid():
	return new()


func make_ground(
	parent: Node3D,
	title: String,
	size: Vector2,
	offset: Vector3,
	vehicle_scale: float,
	water_pos: Vector2,
	water_radii: Vector2
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = ROAD_SHADER
	mat.set_shader_parameter("tex_road", TEX_ROAD)
	mat.set_shader_parameter("nrm_road", NRM_ROAD)
	mat.set_shader_parameter("tex_sidewalk", TEX_SIDEWALK)
	mat.set_shader_parameter("nrm_sidewalk", NRM_SIDEWALK)
	mat.set_shader_parameter("vehicle_scale", vehicle_scale)
	mat.set_shader_parameter("puddle", water_pos)
	mat.set_shader_parameter("radii", water_radii)
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = title
	var plane := PlaneMesh.new()
	plane.size = size
	mesh_node.mesh = plane
	mesh_node.position = offset
	mesh_node.material_override = mat
	parent.add_child(mesh_node)
	return mat


func add_warm_light(
	parent: Node3D,
	title: String,
	at: Vector3,
	col: Color,
	energy: float,
	radius: float,
	atten := 1.48
) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = title
	l.position = at
	l.light_color = col
	l.light_energy = energy
	l.omni_range = radius
	l.omni_attenuation = atten
	l.shadow_enabled = false
	parent.add_child(l)
	return l
