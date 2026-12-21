extends SceneTree
## Headless geometry proof. Show tagged surface UVs and static prop cutouts.
## No Metal lights, glass blending, post-processing, actors or lettering.
const Map = preload("res://world/streets.gd")
const Garage = preload("res://world/garage.gd")
const Showcase = preload("res://world/showcase.gd")
const Parts = preload("res://world/parts.gd")
const Terrace = preload("res://world/terrace.gd")
const WIDTH := 3712
const HEIGHT := 768
const SCALE := 2560.0 / 24.8
const PITCH := deg_to_rad(Map.PITCH)
var result := Image.create(WIDTH, HEIGHT, false, Image.FORMAT_RGB8)
var depth := PackedFloat32Array()
var failures := 0
var swatches := {
	Parts.Finish.IRON: Parts.TEX_METAL.get_image(),
	Parts.Finish.TIMBER: Parts.TEX_WOOD.get_image(),
	Parts.Finish.STONE: Parts.TEX_CONCRETE.get_image(),
	Parts.Finish.CANVAS: Parts.TEX_CONCRETE.get_image(),
}


class GeometryOnly extends "res://world/frontages.gd":
	var signs: Array[String] = []

	func label(_root: Node3D, _at: Vector3, words: String, _width: float, _ink: String = WHITE, _spin := 0.):
		signs.append(words)


func project(p: Vector3) -> Vector3:
	var y := p.y * Map.ELEVATION
	return Vector3(
		(p.x + 12.) * SCALE, 655.0 + (sin(PITCH) * p.z - cos(PITCH) * y) * SCALE,
		p.z * cos(PITCH) + y * sin(PITCH)
	)


func raster(a: Vector3, b: Vector3, c: Vector3, ink: Color, tex: Image,
		uv: Vector2, du: Vector2, dv: Vector2, cutout := false):
	var u := b - a
	var v := c - a
	var det := u.x * v.y - u.y * v.x
	if det <= .0001:
		return
	var lo := Vector3.ZERO.max(a.min(b).min(c)).ceil()
	var hi := Vector3(WIDTH - 1, HEIGHT - 1, 0).min(a.max(b).max(c)).floor()
	for y in range(int(lo.y), int(hi.y) + 1):
		for x in range(int(lo.x), int(hi.x) + 1):
			var s := ((x - a.x) * v.y - (y - a.y) * v.x) / det
			var t := (u.x * (y - a.y) - u.y * (x - a.x)) / det
			if s < 0 or t < 0 or s + t > 1:
				continue
			var i := y * WIDTH + x
			var z := a.z + s * u.z + t * v.z
			if z > depth[i]:
				var color := ink
				if tex:
					var p := uv + du * s + dv * t
					var px := posmod(floori(p.x * tex.get_width()), tex.get_width())
					var py := posmod(floori(p.y * tex.get_height()), tex.get_height())
					var sample := tex.get_pixel(px, py)
					if cutout:
						if sample.a < .45:
							continue
						color = sample
					else:
						var strength := .14 if is_equal_approx(ink.a, .75) else .59
						color *= Color.WHITE.lerp(sample.srgb_to_linear() / .85, strength)
				result.set_pixel(x, y, color)
				depth[i] = z


func check(ok: bool, what: String):
	if not ok:
		failures += 1
		push_error(what)


func inspect(node: MeshInstance3D, xf: Transform3D, cutout: Image = null):
	var arrays := node.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if not cutout:
		print(node.name, "  triangles ", idx.size() / 3)
	for j in points.size():
		points[j] = project(xf * points[j])
		if not cutout:
			var coord := uv[j]
			if absf(normals[j].y) > .7:
				coord = Vector2(coord.y, coord.x)
			else:
				coord.y *= -Map.ELEVATION
			uv[j] = coord / 3.2
	for i in range(0, idx.size(), 3):
		var j := idx[i]
		var k := idx[i + 1]
		var l := idx[i + 2]
		var tint := Color.WHITE
		var tex := cutout
		if not cutout:
			tint = arrays[Mesh.ARRAY_COLOR][j]
			var tag := roundi((1. - tint.a) * 16.)
			tex = swatches.get(tag)
			var shade := clampf(.72 + normals[j].dot(Vector3(-.4, .41, .21)), .3, 1.1)
			tint *= Color.from_hsv(0., 0., 1.12 if tag == Parts.Finish.AMBER else shade)
			tint.a = 1. - tag / 16.
		raster(points[j], points[k], points[l], tint, tex, uv[j], uv[k] - uv[j], uv[l] - uv[j], cutout != null)


func static_props(parent: Node3D, xf: Transform3D):
	for child in parent.get_children():
		if child is MeshInstance3D and child.mesh is QuadMesh:
			var mat = child.material_override
			if mat.shader in [Terrace.FOLIAGE_SHADER, Showcase.PROP_SHADER, Showcase.FACADE_SHADER]:
				inspect(child, xf * child.transform, mat.get_shader_parameter("albedo_tex").get_image())
		elif child is Node3D:
			static_props(child, xf * child.transform)


func probe(mesh: ArrayMesh, at: Vector3, expected: float, title: String, xf := Transform3D.IDENTITY):
	# Sample at the specified entrance, from the street toward the back wall.
	var origin: Vector3 = xf * at
	var ray: Vector3 = xf.basis * Vector3.FORWARD
	var faces := mesh.get_faces()
	var distance := INF
	for i in range(0, faces.size(), 3):
		var hit = Geometry3D.ray_intersects_triangle(origin, ray, faces[i], faces[i + 1], faces[i + 2])
		if hit != null:
			distance = minf(distance, origin.distance_to(hit))
	print(title, "  ", snappedf(distance, .001), " m")
	check(absf(distance - expected) <= .025, title + " blocked or open to the sky")


func check_windows(workshop: ArrayMesh, shed: Transform3D):
	# The perpendicular jamb probes alone missed the west pier. Also test the
	# actual sight line through both upper panes in the complete street depth map.
	for i in 3:
		var mid := Garage.OFFICE_WEST + (i + .5) * Garage.OFFICE_PITCH
		var title := "Office bay %d" % (i + 1)
		probe(workshop, Vector3(mid, 1.62, .03), .317, title + " mullion", shed)
		for side: float in [-1., 1.]:
			var visible := 0
			for dx: float in [-.036, 0., .036]:
				for y: float in [1.31, 1.36, 1.41]:
					var point := project(shed * Vector3(mid + side * .118 + dx, y, -.45))
					var index := roundi(point.y) * WIDTH + roundi(point.x)
					if absf(depth[index] - point.z) < .015:
						visible += 1
			print(title, " left" if side < 0 else " right", " clear samples ", visible, "/9")
			check(visible >= 8, title + " obscured from the street")


func check_street_edges():
	# Measure the actual vertices with the same vertical scale used by Stage.
	for spec: Array in [
		["Dike", Terrace._build_coastal_overlook, Rect2(-2.2, -6.9, 3.75, 5.72), 1.25],
		["Highway", Terrace._build_east_harbor_terrace, Rect2(8.3, -6.2, 4.7, 4.75), INF],
		["Curb", Terrace._build_sidewalk_curb_relief, Rect2(-12.2, 1.5, 35., .61), .075],
	]:
		var parts := Parts.new()
		spec[1].call(parts)
		var height := 0.
		var inside := not parts.pos.is_empty()
		for p in parts.pos:
			inside = inside and spec[2].has_point(Vector2(p.x, p.z))
			height = maxf(height, p.y * Map.ELEVATION)
		print(spec[0], "  height ", snappedf(height, .0001), " m")
		check(inside and height <= spec[3], spec[0] + " exceeds its footprint or height")


func check_organic(props: Node3D):
	var cards := 0
	var organic := props.get_node("CoastalOrganicLayer")
	for child in organic.get_children():
		var mat: ShaderMaterial = child.material_override
		if mat.shader == Terrace.FOLIAGE_SHADER:
			cards += 1
			var albedo: Texture2D = mat.get_shader_parameter("albedo_tex")
			check(albedo.get_size().is_equal_approx(child.mesh.size * 40.), "Scrub density")
			check(child.position.z < 0., "Scrub on walking surface")
	check(cards == 5, "Expected five scrub clumps")
	for title in ["RamenSteamA", "RamenSteamB", "KitchenPotSteam"]:
		var steam := organic.get_node_or_null(title)
		check(steam != null and steam.material_override.shader == Terrace.STEAM_SHADER, title)
	check(props.get_node_or_null("OverlookLampLight") is OmniLight3D, "Missing dike light")
	check(not props.has_node("EastTerraceLampLight"), "Redundant terrace light")


func _init():
	check_street_edges()
	var block := Node3D.new()
	var shed: Transform3D = Garage.new().build(block)
	var fronts := GeometryOnly.new()
	fronts.draw(block, shed)
	for key in ["place.garage", "sign.harbor", "place.tea", "place.water"]:
		check(key in fronts.signs, "Missing sign " + key)
	preload("res://world/reclaimed.gd").new().build(block, shed)
	Showcase.build_showcase(block, shed)
	Terrace.build_architecture(block, shed)
	for shader in [Parts.PAINT, preload("res://shaders/basin.gdshader")]:
		var params: Array = shader.get_shader_uniform_list()
		print(shader.resource_path, " uniforms ", params.size())
		check(not params.is_empty(), "Shader param list unavailable")
	result.fill(Color("817980"))
	depth.resize(WIDTH * HEIGHT)
	depth.fill(-INF)
	for node in block.get_children():
		if node is MeshInstance3D and node.material_override is ShaderMaterial and node.material_override.shader == Parts.PAINT:
			inspect(node, node.transform)
	static_props(block, Transform3D.IDENTITY)
	var props := Node3D.new()
	Showcase.build_street_props(props, shed)
	Terrace.build_organic(props, shed)
	check_organic(props)
	static_props(props, Transform3D.IDENTITY.scaled(Vector3(1., 1. / Map.ELEVATION, 1.)))
	props.free()
	var workshop: ArrayMesh = block.get_node("Workshop").mesh
	var street: ArrayMesh = block.get_node("The two streets").mesh
	probe(workshop, Vector3(2.2, 2.62, .03), 2.48, "Bay", shed)
	check_windows(workshop, shed)
	probe(workshop, Vector3(-.44, 1.18, .045), .35, "Office door", shed)
	probe(street, Vector3(21.175, 1.09, -.666), .36, "Pump house door")
	probe(street, Vector3(3.09, 1.661, -.21), 1.946, "Galley")
	probe(street, Vector3(7.0, 1.09, -.18), .32, "Noodle door")
	probe(street, Vector3(16.225, 1.888, -.72), .289, "Control room transom")
	probe(block.get_node("Control room glazing").mesh, Vector3(16.3, 1.43, -.72), .45, "Glazing")
	var out := OS.get_cmdline_user_args()[0]
	# --path makes the project directory the working directory. Keep repository
	# build paths outside res://, just like absolute paths passed by the Mac run.
	if out.begins_with("desktop/build/"):
		out = ProjectSettings.globalize_path("res://").path_join("../..").path_join(out).simplify_path()
	if out.is_absolute_path():
		check(DirAccess.make_dir_recursive_absolute(out) == OK, "Could not create output directory")
	check(result.save_png(out.path_join("north.png")) == OK, "Could not write the full frontage")
	for region in [["garage", 0, 1168], ["tea", 1320, 820], ["water", 2530, 1178],
			["dike", 965, 475], ["highway", 2050, 590]]:
		var crop := result.get_region(Rect2i(region[1], 0, region[2], HEIGHT))
		check(crop.save_png(out.path_join(region[0] + ".png")) == OK, "Could not write " + region[0])
	block.free()
	print("Geometry failures: ", failures)
	quit(1 if failures else 0)
