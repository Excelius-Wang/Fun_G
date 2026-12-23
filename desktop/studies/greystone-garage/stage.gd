extends "../scene-kit/stage.gd"
## The repair shop. Shared options are listed in scene-kit/stage.gd, these are its own:
##   -- --shots=DIR --armed | --empty                    turret fitted, or the stall after the pickup has left
##   -- --car[=mount|guns] --shots=DIR                    the car on its own, how a gun is fitted, three guns
const Garage = preload("set/garage.gd")
const Yard = preload("set/yard.gd")
const Car = preload("set/car.gd")


var yard := Yard.new()
var on_plate := false
var motor: Node


func _init() -> void:
	beacon = Vector2(0.55, 9.43)
	spot = Vector2(-3.05, 1.7)
	most = 480
	views = [["front", -0.6, 3.4], ["bay", 0.2, 1.4], ["gap", 1.9, 4.6], ["yard", -1.5, 2.8]]
	routes = {
		# From the road to the edge of the pan, then up to the canvas behind the gate and back
		"film": [Vector2(-4.4, 5.2), [[-1.2, 5.6, true], [0.3, 4.9, false], [0.3, 2.45, false], [1.8, 2.35, false], [1.95, 0.7, false], [5.6, 0.6, true], [6.3, -0.4, false], [8.9, -0.6, true], [8.9, -4.6, false], [8.5, -6.4, false]]],
		# Everything Cal can do on foot: runs the length of the quay and brakes, walks back, looks round, runs off and down the steps
		"cal": [Vector2(-9.4, 2.3), [[-6.0, 2.62, true], [3.0, 2.62, true, 1.1], [-3.4, 2.65, false, 6.6], [1.9, 2.6, true], [5.9, 2.3, true, 1.0], [5.9, -0.45, false], [9.0, -0.6, true, 2.4], [8.95, -0.6, false]]],
		"peek": [Vector2(-3.05, 1.7), [[-3.4, 1.75, false], [-6.9, 1.85, false], [-9.0, 1.5, false], [-9.12, 0.4, false], [-9.55, -0.02, false], [-9.12, 0.5, false], [-9.0, 1.5, false]]],
	}
	blocks = [
		[-1.1, -4.6, 6.3, 2.9, 0.157], [-5.9, -1.0, 2.15, 1.05, 0.157], [3.35, -1.95, 1.6, 0.85, 0.157], [0.5, -2.6, 2.6, 1.0, 0.157],
		[-4.4, -6.1, 11.4, 0.75, 0.0], [12.2, -6.1, 2.5, 0.75, 0.0], [-11.9, 0.42, 1.75, 0.10, 0.07], [-8.42, 0.18, 0.45, 0.08, 0.0], [-9.70, 0.95, 0.30, 0.30, 0.0], [-10.8, -2.1, 2.6, 1.7, 0.0],
		[-0.39, -0.75, 1.2, 2.92, 0.157], [1.75, -0.95, 0.65, 0.4, 0.35], [3.1, -1.35, 0.8, 0.4, 0.1], [4.4, -1.3, 0.65, 0.45, 0.0], [-2.15, 2.1, 0.22, 0.2, 0.0], [2.98, 1.65, 0.5, 0.42, 0.0], [-7.5, 0.95, 0.4, 0.35, 0.0],
		[-6.0, 0.35, 0.95, 0.35, 0.1], [-7.05, 0.5, 0.4, 0.4, 0.0], [-3.2, 0.25, 0.4, 0.35, 0.0], [5.4, -3.4, 1.3, 0.55, 0.0], [4.95, -2.45, 0.5, 0.4, 0.0], [5.3, -4.9, 1.0, 0.5, 0.0], [-8.35, -0.75, 0.7, 0.65, 0.12],
		[7.55, -3.5, 0.35, 0.3, 0.0], [8.0, -3.8, 0.3, 0.3, 0.0], [7.6, 5.4, 1.75, 0.5, 0.0], [11.3, 1.6, 0.25, 0.25, 0.0],
	]


func dress() -> void:
	var garage := Garage.new()
	garage.build(set_root, pixel, wind)
	yard.build(set_root, pixel, wind)
	ground(0, Vector3(0, Yard.ROAD, 12.0), Vector2(60, 20.0), Yard.EDGE)
	ground(1, Vector3(20.0 + Yard.QUAY_END, Yard.ROAD + 0.004, -2.0), Vector2(40, 9.0), Yard.EDGE)
	for l in garage.lamps:
		_lamp(Garage.HOUSE * (l[0] as Vector3), l)
	for l in yard.lamps:
		_lamp(l[0], l)
	for s in garage.signs:
		_sign(s, Garage.HOUSE)
	if option("empty") == "":
		Car.new().build(set_root, pixel, Garage.HOUSE * Garage.STALL, option("armed") != "", false, option("gun", "long"))


func people() -> void:
	cal = _person("cal", spot)
	_person("mack", Vector2(-2.3, -0.35))
	# Day's end. Burt rakes up spilt salt, Clara brings the washing home along the quay, Garrick prices the pickup,
	# Toby and Rusty have been told not to touch what is behind the hand
	var out := [["walk", 5.2, 0.9], ["walk", 2.2, 1.0], ["walk", 1.95, 2.3], ["walk", 0.2, 2.45], ["walk", -1.45, 2.55], ["do", "stand", 5.0], ["walk", -3.0, 2.6], ["walk", -4.4, 2.0]]
	var home := [["walk", -3.0, 2.6], ["walk", 0.2, 2.45], ["walk", 1.95, 2.3], ["walk", 2.2, 1.0], ["walk", 5.2, 0.9]]
	_folk("burt", Vector2(10.05, -2.3), [["do", "rake", 7.5], ["do", "stand", 3.5]])
	_folk("garrick", Vector2(3.85, 1.9), [["do", "tap", 8.0, "left"], ["do", "stand", 3.0]])
	_folk("toby", Vector2(-11.95, 1.5), [["do", "stand", 1.7], ["do", "jump", 1.78], ["do", "stand", 2.9], ["do", "jump", 0.89]])
	_folk("rusty", Vector2(-10.75, 1.5), [["do", "stand", 1.5, "left"], ["do", "wag", 2.4], ["do", "beg", 1.7], ["do", "wag", 1.2]])
	_folk("clara", Vector2(6.1, -0.3), out + [["walk", -13.8, 2.1], ["do", "stand", 6.0], ["walk", -4.4, 2.0]] + home + [["walk", 6.2, -0.6], ["walk", 8.3, -0.6], ["walk", 13.5, 0.2], ["do", "stand", 6.0], ["walk", 8.3, -0.6], ["walk", 6.2, -0.6]])
	_smoke(Garage.HOUSE * Vector3(-5.5, 7.6, -2.8), Vector2(3.0, 3.4), -0.5)
	_smoke(Vector3(-8.65, 3.55, 8.4), Vector2(2.4, 2.8), -0.6)
	# The spare generator behind the bay, while the wind on the clock tower is kept for the pump
	_smoke(Garage.HOUSE * Vector3(3.92, 6.86, -1.43), Vector2(2.6, 2.6), -0.55, 2.0, Color("d8b4a8"))
	_flecks(Vector3(-0.6, -0.5, 0.5), 260)
	for p in [Garage.HOUSE * Vector3(-0.95, 6.22, 1.25), Garage.HOUSE * Vector3(2.05, 6.26, 1.25), Vector3(-10.15, 1.95, 0.72)]:
		_flecks(p, 5, 1)
	var perches := [Vector3(-8.25, 8.12, -0.70), Vector3(3.2, 2.12, -5.7), Vector3(9.95, 2.12, -5.7)]
	for p in [Vector3(0.45, 6.60, -2.7), Vector3(1.0, 6.60, -2.7), Vector3(2.9, 6.60, -2.7), Vector3(1.9, 5.98, 0.8), Vector3(-2.9, 8.18, -2.75), Vector3(5.0, 7.36, 0.1)]:
		perches.append(Garage.HOUSE * p)
	_birds(perches, 6)


func noises() -> void:
	var at := func(p: Vector3) -> Vector3: return Garage.HOUSE * p
	var engine: Vector3 = at.call(Vector3(3.92, 4.2, -2.6))
	motor = sound.loop("engine", -3.0, func() -> float: return 0.55 + 0.45 * mains(), engine)
	# Canvas: the awning over the counter and the sheet over the turret
	for p in [[at.call(Vector3(-4.6, 2.9, 1.7)), -13.0], [Vector3(-11.0, 1.6, -2.0), -9.0]]:
		sound.loop("cloth", p[1], func() -> float: return pow(smoothstep(0.22, 0.95, wind.at(p[0])), 1.4), p[0])
	_rattle("chain", -19.0, at.call(Garage.HOOK), 3, Vector2(1.6, 3.6), 0.60)
	_rattle("chain", -15.0, Vector3(-9.0, 1.2, 0.3), 3, Vector2(1.4, 3.4), 0.55)
	_rattle("creak", -10.0, Vector3(-9.6, 1.2, 0.4), 2, Vector2(1.6, 3.4), 0.42)
	_rattle("creak", -13.0, Vector3(-11.6, 6.0, -1.8), 2, Vector2(2.6, 5.0), 0.38)
	_rattle("tool", -18.0, Vector3(-2.3, 1.1, -0.35), 4, Vector2(1.1, 4.2), 0.0)
	for f in folk:
		f.frame.connect(func(what: String, i: int) -> void:
			if what == "rake" and i == 4:
				sound.once("rake", -9.0, f.position, 3)
			elif what == "jump" and i == 7:
				sound.once("stone", -17.0, f.position, 6)
			elif what == "walk" and i % 4 == 0:
				sound.once("stone", -21.0, f.position, 6))
	# No tune is chosen yet. --tune=FILE.ogg plays one on trial
	var tune := option("tune", "off")
	if tune != "off":
		sound.play(tune, -9.0)


func underfoot(p: Vector2) -> String:
	return "stone" if p.x < Yard.QUAY_END + 1.4 and p.y > -5.0 else "sand"


func stir(_dt: float) -> void:
	if motor:   # when the lamps dip, the engine has stumbled
		motor.pitch_scale = clampf(0.55 + 0.48 * mains(), 0.6, 1.0)
	# The dial reads the pickup, and Cal too when he stands on the plate
	if yard.dial and cal:
		var on := absf(cal.position.x - 0.2) < 1.8 and cal.position.z > 0.3 and cal.position.z < 2.3
		if on and not on_plate and sound:
			sound.once("plate", -13.0, Vector3(0.2, 0.0, 1.3))
		on_plate = on
		yard.dial.aim = (-0.1 if option("empty") != "" else -0.75) - (0.42 if on else 0.0)


func floor_at(p: Vector2) -> float:
	if option("car") != "":
		return 0.0
	var e := Yard.EDGE
	if p.x <= Yard.QUAY_END and p.y <= e:
		if p.x > Yard.RAMP.x and p.x < Yard.RAMP.y and p.y > e - 0.5:
			return -0.92 * (p.y - e + 0.5) / 3.0
		return 0.0
	if p.x > Yard.RAMP.x and p.x < Yard.RAMP.y and p.y < e + 2.5:
		return -0.92 * (p.y - e + 0.5) / 3.0
	if p.x > -4.05 and p.x < -2.05 and p.y < e + 1.44:
		return Yard.ROAD * (p.y - e) / 1.44
	if p.x < Yard.QUAY_END + 1.4 and p.y > -1.85 and p.y < 0.65 and p.x > Yard.QUAY_END:
		return Yard.ROAD * (p.x - Yard.QUAY_END) / 1.4
	if p.y < -5.0:
		return maxf(Yard.PAN, Yard.ROAD + (p.y + 5.0) * 0.22)
	return Yard.ROAD


func inside(p: Vector2) -> bool:
	return not (p.x < -12.8 or p.x > 11.6 or p.y > 6.4 or p.y < -9.0 or (p.y < -5.2 and (p.x < 7.3 or p.x > 9.4)))


## The car by itself: with and without its turret, from the sides a player will see.
func sheet() -> bool:
	if option("car") == "":
		return false
	views = [["car", 0.0, 0.7]]
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(60, 60)
	m.mesh = p
	m.material_override = shader("kit/ground.gdshader")
	(m.material_override as ShaderMaterial).set_shader_parameter("kerb_z", -40.0)
	set_root.add_child(m)
	var car := Car.new()
	match option("car"):
		"mount":
			# Two plates, both seats open, turret on the hook, machine gun bolted on last
			for v in [[-6.2, -3.6, false, "", 0.0], [6.2, -3.6, true, "", 0.0], [-6.2, 6.6, true, "long", 1.35], [6.2, 6.6, true, "long", 0.0]]:
				car.bonnet_gun = v[4] == 0.0 and v[3] != ""
				car.build(set_root, pixel, Transform3D(Kit.turn(-1.15), Vector3(v[0], 0, v[1])), v[2], false, v[3], v[4])
		"guns":
			for i in 3:
				var gun: String = ["long", "howitzer", "twin"][i]
				car.build(set_root, pixel, Transform3D(Kit.turn(-0.75), Vector3(-8.0 + i * 8.0, 0, -4.2)), true, false, gun)
				car.build(set_root, pixel, Transform3D(Kit.turn(-PI / 2), Vector3(-7.8 + i * 8.0, 0, 5.4)), true, false, gun)
		_:
			for v in [[-7.6, -5.0, 0.60, false], [0.6, -5.4, -PI / 2, false], [8.2, -5.0, PI - 0.6, false], [-7.6, 5.2, 0.60, true], [0.6, 5.0, PI / 2, true], [8.2, 5.2, -0.60, false, true]]:
				car.build(set_root, pixel, Transform3D(Kit.turn(v[2]), Vector3(v[0], 0, v[1])), v[3], v.size() > 4)
	cal = _person("cal", Vector2(-3.6, -3.6) if option("car") == "yes" else Vector2(0.0, 0.4))
	if option("car") == "yes":
		_person("mack", Vector2(-3.6, 6.4))
	if option("raw") == "":
		_grade()
	set_stage(int(option("stage", "3")))
	_count()
	return true
