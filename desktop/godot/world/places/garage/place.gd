extends "res://world/scenic/scene.gd"
## The repair shop in the low sun: the quay, the house with its lit bay, the side yard, the gap in the sea wall.
const Ground = preload("plan.gd")
const Garage = preload("garage.gd")
const Yard = preload("yard.gd")
const Car = preload("res://actors/pickup/car.gd")

var yard := Yard.new()
var garage := Garage.new()
var on_plate := false
var motor: Node
var armed := false
var gun := "long"
var tune := ""                       # no tune is chosen yet, this plays one on trial


func _init() -> void:
	plan = Ground.new()
	beacon = Vector2(0.55, 9.43)
	views = [["front", -0.6, 3.4], ["bay", 0.2, 1.4], ["gap", 1.9, 4.6], ["yard", -1.5, 2.8]]


func dress() -> void:
	garage.build(set_root, pixel, wind)
	yard.build(set_root, pixel, wind)
	ground(0, Vector3(0, Ground.ROAD, 12.0), Vector2(60, 20.0), Ground.EDGE)
	ground(1, Vector3(20.0 + Ground.QUAY_END, Ground.ROAD + 0.004, -2.0), Vector2(40, 9.0), Ground.EDGE)
	for l in garage.lamps:
		lamp(Ground.HOUSE * (l[0] as Vector3), l)
	for l in yard.lamps:
		lamp(l[0], l)
	for s in garage.signs:
		sign_at(s, Ground.HOUSE)
	if car_there:   # for pictures; in the game the pickup comes with sync()
		car_at = Ground.PARKED
		car_angle = Ground.HEADING
		Car.new().build(set_root, pixel, Ground.HOUSE * Ground.STALL, armed, false, gun)


func people() -> void:
	cal = person("cal", plan.spot)
	person("mack", Ground.MACK)
	for f: Array in plan.folk:
		townsperson(f[0], f[1], f[2])
	smoke(Ground.HOUSE * Vector3(-5.5, 7.6, -2.8), Vector2(3.0, 3.4), -0.5)
	smoke(Vector3(-8.65, 3.55, 8.4), Vector2(2.4, 2.8), -0.6)
	# The spare generator behind the bay, while the wind on the clock tower is kept for the pump
	smoke(Ground.HOUSE * Vector3(3.92, 6.86, -1.43), Vector2(2.6, 2.6), -0.55, 2.0, Color("d8b4a8"))
	flecks(Vector3(-0.6, -0.5, 0.5), 260)
	for p in [Ground.HOUSE * Vector3(-0.95, 6.22, 1.25), Ground.HOUSE * Vector3(2.05, 6.26, 1.25), Vector3(-10.15, 1.95, 0.72)]:
		flecks(p, 5, 1)
	var perches := [Vector3(-8.25, 8.12, -0.70), Vector3(3.2, 2.12, -5.7), Vector3(9.95, 2.12, -5.7)]
	for p in [Vector3(0.45, 6.60, -2.7), Vector3(1.0, 6.60, -2.7), Vector3(2.9, 6.60, -2.7), Vector3(1.9, 5.98, 0.8), Vector3(-2.9, 8.18, -2.75), Vector3(5.0, 7.36, 0.1)]:
		perches.append(Ground.HOUSE * p)
	flock(perches, 6)


func noises() -> void:
	var at := func(p: Vector3) -> Vector3: return Ground.HOUSE * p
	var engine: Vector3 = at.call(Vector3(3.92, 4.2, -2.6))
	motor = sound.loop("engine", -3.0, func() -> float: return 0.55 + 0.45 * mains(), engine)
	# Canvas: the awning over the counter and the sheet over the turret
	for p in [[at.call(Vector3(-4.6, 2.9, 1.7)), -13.0], [Vector3(-11.0, 1.6, -2.0), -9.0]]:
		sound.loop("cloth", p[1], func() -> float: return pow(smoothstep(0.22, 0.95, wind.at(p[0])), 1.4), p[0])
	rattle("chain", -19.0, at.call(Garage.HOOK), 3, Vector2(1.6, 3.6), 0.60)
	rattle("chain", -15.0, Vector3(-9.0, 1.2, 0.3), 3, Vector2(1.4, 3.4), 0.55)
	rattle("creak", -10.0, Vector3(-9.6, 1.2, 0.4), 2, Vector2(1.6, 3.4), 0.42)
	rattle("creak", -13.0, Vector3(-11.6, 6.0, -1.8), 2, Vector2(2.6, 5.0), 0.38)
	rattle("tool", -18.0, Vector3(-2.3, 1.1, -0.35), 4, Vector2(1.1, 4.2), 0.0)
	for f in folk:
		f.frame.connect(func(what: String, i: int) -> void:
			if what == "rake" and i == 4:
				sound.once("rake", -9.0, f.position, 3)
			elif what == "jump" and i == 7:
				sound.once("stone", -17.0, f.position, 6)
			elif what == "walk" and i % 4 == 0:
				sound.once("stone", -21.0, f.position, 6))
	if tune != "":
		sound.play(tune, -9.0)


func underfoot(p: Vector2) -> String:
	return "stone" if p.x < Ground.QUAY_END + 1.4 and p.y > -5.0 else "sand"


func news(order: Order, cargo: Cargo) -> void:
	super(order, cargo)
	garage.motor.visible = order.pump == "handed"
	garage.box_top.visible = not garage.motor.visible


func stir(_dt: float) -> void:
	if motor:   # when the lamps dip, the engine has stumbled
		motor.pitch_scale = clampf(0.55 + 0.48 * mains(), 0.6, 1.0)
	# The dial reads the axles on the plate, and Cal too when he stands on it
	if yard.dial and cal:
		var on := cal.visible and _on_plate(Vector2(cal.position.x, cal.position.z))
		if on and not on_plate and sound:
			sound.once("plate", -13.0, Vector3(0.2, 0.0, 1.3))
		on_plate = on
		yard.dial.aim = -0.1 - (0.42 if on else 0.0)
		if car_at.is_finite():
			for axle: float in [Car.WHEEL.z, Car.TRACK.z]:
				yard.dial.aim -= 0.65 * float(_on_plate(car_at + Vector2(cos(car_angle), -sin(car_angle)) * axle))


func _on_plate(p: Vector2) -> bool:
	return absf(p.x - 0.2) < 1.8 and p.y > 0.3 and p.y < 2.3
