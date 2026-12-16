extends RefCounted
const Map = preload("res://world/streets.gd")
const SHADER = preload("res://shaders/grass.gdshader")


static func plant(world: Node3D, pool: Vector2, radii: Vector2) -> ShaderMaterial:
	var rng := RandomNumberGenerator.new()
	rng.seed = 810
	var noise := FastNoiseLite.new()
	noise.frequency = .23
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in 80000:
		var x := rng.randf_range(-52., 52.)
		var z := rng.randf_range(-8.25, 36.0)
		var n := noise.get_noise_2d(x, z)
		var road := minf(absf(z - 2.75), absf(z - 20.))
		if Map.roadway(x, z) or ((Vector2(x, z) - pool) / radii).length() < 1.0:
			continue
		if z < 1.0 and x > -11.5 and x < .2 and z > -7.0 and n < .6:
			continue
		if n < .07 and rng.randf() > .059:
			continue
		var size := rng.randf_range(.08, .48) * clampf((road - 2.0) * .58, .4, 1.2)
		var hue := clampf(.5 + n * .85 + rng.randf_range(-.15, .15), 0, 1)
		var color := Color("394d48").lerp(Color("c3a04d"), hue)
		if rng.randf() < .023:
			color = Color("cf582b") if i % 2 else Color("f5d799")
		st.set_color(color)
		var root := Vector3(x, .009, z)
		var side := Vector3(rng.randf_range(.028, .089), 0, .0)
		st.set_uv(Vector2.ZERO)
		st.add_vertex(root - side)
		st.add_vertex(root + side)
		st.set_uv(Vector2.ONE)
		st.add_vertex(root + Vector3(rng.randf_range(-.16, .1), size, 0))
	var patch := MeshInstance3D.new()
	patch.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	patch.material_override = mat
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(patch)
	return mat
