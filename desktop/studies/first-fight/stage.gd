extends "../scene-kit/stage.gd"
## Looks at the first fight without playing it. Shared options are in scene-kit/stage.gd, these are its own:
##   -- --crabs=stances | loads | turn --shots=DIR       the crab by itself
##   -- --crabs=faces --shots=DIR                         their portraits before tools/ui-kit/pixels.py puts them in frames
const Crab = preload("res://battle/crab.gd")
const Flat = preload("res://world/scenic/plan.gd")
const Field = preload("res://battle/field.gd")


func make() -> Scene:
	return Scene.new() if option("crabs") != "" else Field.new()


func sheet() -> bool:
	if option("crabs") == "":
		return false
	if option("crabs") == "faces":
		_faces()
		return true
	place.tilt = deg_to_rad(24.0)
	place.to_sun = Vector3(0.72, 0.52, 0.42)
	place.light()
	place.plan = Flat.new()
	place.views = [["crabs", 0.0, 1.2]]
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(60, 60)
	m.mesh = p
	m.material_override = place.shader("ground.gdshader")
	(m.material_override as ShaderMaterial).set_shader_parameter("zone", 2)
	place.set_root.add_child(m)
	var spots := [Vector2(-8.0, -7.0), Vector2(0, -7.0), Vector2(8.0, -7.0), Vector2(-8.0, 5.0), Vector2(0, 5.0), Vector2(8.0, 5.0)]
	for i in 6:
		var kind := option("crabs")
		var c := Crab.new(place.pixel, true, ["door", "lid", "sign", "plank", "door", "lid"][i] if kind == "loads" else "door", 5 + i)
		place.set_root.add_child(c)
		c.position = Vector3(spots[i].x, 0, spots[i].y)
		c.rotation.y = 0.75
		if kind == "loads":
			c.set_stance("carry" if i < 4 else "bare")
			if i == 4:
				c.plate.hide()
				c.held = false
		elif kind == "turn":
			c.rotation.y = TAU * i / 6.0
			c.set_stance(option("stance", "carry"))
		else:
			c.set_stance(["carry", "shut", "rear", "run", "hurt", "flat"][i])
		place.surfaces.append_array(c.materials())
	return true


## Four heads, 44 pixels for each, 200 apart, on a ground that can be keyed out.
func _faces() -> void:
	place.raw = true
	place.tilt = deg_to_rad(16.0)
	place.to_sun = Vector3(0.62, 0.52, 0.72)
	place.light()
	place.views = [["faces", 0.0, 0.0]]
	(place.set_root.get_child(0) as WorldEnvironment).environment.background_color = Color(1, 0, 1)
	var close := 30.0                       # pixels to a metre
	place.cam.size = place.W / close
	for i in 4:
		var c := Crab.new(place.pixel, i == 0, ["door", "lid", "sign", "plank"][i], 5 + i)
		place.set_root.add_child(c)
		c.rotation.y = 0.42
		c.position = Vector3((-300.0 + i * 200.0) / close, 0, 0)
		c.set_stance("carry" if i else "shut")
		if i == 0:   # looks over the top of its door
			c.now.h = 1.05
			c.now.eye = 1.25
			c.now.plate = Vector3(0.12, 0.62, 1.22)
		else:
			c.now.plate = Vector3(0, 1.72, -0.30)
			c.now.turn = Vector3(0, -0.95, 0.0)
		c.tick(0.01)
		place.surfaces.append_array(c.materials())
