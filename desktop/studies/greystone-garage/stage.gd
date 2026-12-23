extends "../scene-kit/stage.gd"
## The repair shop. Shared options are listed in scene-kit/stage.gd, these are its own:
##   -- --shots=DIR --armed | --empty                    turret fitted, or the stall after the pickup has left
##   -- --car[=mount|guns] --shots=DIR                    the car on its own, how a gun is fitted, three guns
##   -- --tune=FILE.ogg                                   plays music on trial
const Place = preload("res://world/places/garage/place.gd")
const Car = preload("res://actors/pickup/car.gd")
const Kit = preload("res://world/scenic/mesh.gd")
const Flat = preload("res://world/scenic/plan.gd")


func _init() -> void:
	most = 480
	routes = {
		# From the road to the edge of the pan, then up to the canvas behind the gate and back
		"film": [Vector2(-4.4, 5.2), [[-1.2, 5.6, true], [0.3, 4.9, false], [0.3, 2.45, false], [1.8, 2.35, false], [1.95, 0.7, false], [5.6, 0.6, true], [6.3, -0.4, false], [8.9, -0.6, true], [8.9, -4.6, false], [8.5, -6.4, false]]],
		# Everything Cal can do on foot: runs the length of the quay and brakes, walks back, looks round, runs off and down the steps
		"cal": [Vector2(-9.4, 2.3), [[-6.0, 2.62, true], [3.0, 2.62, true, 1.1], [-3.4, 2.65, false, 6.6], [1.9, 2.6, true], [5.9, 2.3, true, 1.0], [5.9, -0.45, false], [9.0, -0.6, true, 2.4], [8.95, -0.6, false]]],
		"peek": [Vector2(-3.05, 1.7), [[-3.4, 1.75, false], [-6.9, 1.85, false], [-9.0, 1.5, false], [-9.12, 0.4, false], [-9.55, -0.02, false], [-9.12, 0.5, false], [-9.0, 1.5, false]]],
	}


func make() -> Scene:
	var p := Place.new()
	p.car_there = option("empty") == ""
	p.armed = option("armed") != ""
	p.gun = option("gun", "long")
	p.tune = option("tune")
	if p.car_there:   # in the game it is Travel that keeps people out of the car
		p.plan.blocks.append([-0.39, -0.75, 1.2, 2.92, 0.157])
	return p


## The car by itself: with and without its turret, from the sides a player will see.
func sheet() -> bool:
	if option("car") == "":
		return false
	place.light()
	place.plan = Flat.new()
	place.views = [["car", 0.0, 0.7]]
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(60, 60)
	m.mesh = p
	m.material_override = place.shader("ground.gdshader")
	(m.material_override as ShaderMaterial).set_shader_parameter("kerb_z", -40.0)
	place.set_root.add_child(m)
	var car := Car.new()
	match option("car"):
		"mount":
			# Two plates, both seats open, turret on the hook, machine gun bolted on last
			for v in [[-6.2, -3.6, false, "", 0.0], [6.2, -3.6, true, "", 0.0], [-6.2, 6.6, true, "long", 1.35], [6.2, 6.6, true, "long", 0.0]]:
				car.bonnet_gun = v[4] == 0.0 and v[3] != ""
				car.build(place.set_root, place.pixel, Transform3D(Kit.turn(-1.15), Vector3(v[0], 0, v[1])), v[2], false, v[3], v[4])
		"guns":
			for i in 3:
				var gun: String = ["long", "howitzer", "twin"][i]
				car.build(place.set_root, place.pixel, Transform3D(Kit.turn(-0.75), Vector3(-8.0 + i * 8.0, 0, -4.2)), true, false, gun)
				car.build(place.set_root, place.pixel, Transform3D(Kit.turn(-PI / 2), Vector3(-7.8 + i * 8.0, 0, 5.4)), true, false, gun)
		_:
			for v in [[-7.6, -5.0, 0.60, false], [0.6, -5.4, -PI / 2, false], [8.2, -5.0, PI - 0.6, false], [-7.6, 5.2, 0.60, true], [0.6, 5.0, PI / 2, true], [8.2, 5.2, -0.60, false, true]]:
				car.build(place.set_root, place.pixel, Transform3D(Kit.turn(v[2]), Vector3(v[0], 0, v[1])), v[3], v.size() > 4)
	place.cal = place.person("cal", Vector2(-3.6, -3.6) if option("car") == "yes" else Vector2(0.0, 0.4))
	if option("car") == "yes":
		place.person("mack", Vector2(-3.6, 6.4))
	if not place.raw:
		place._grade()
	place.set_stage(place.stage)
	_count()
	return true
