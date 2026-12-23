extends Node3D
## The pickup as it drives: wheels turn, belts run, the body rocks and leans with the ground under its axles.
## Travel says where it is and which way it heads. Local +Z is the nose.
const Car = preload("car.gd")
const Motor = preload("motor.gd")

var car := Car.new()
var body: Node3D
var gone := 0.0     # metres the belts have run
var motor: MeshInstance3D


func _init(mat: Material, armed := false, gun := "long") -> void:
	car.rolling = true
	body = car.build(self, mat, Transform3D.IDENTITY, armed, false, gun)
	motor = Motor.build(body, mat, Transform3D(Car.Kit.turn(0.12), Car.RING + Vector3(0, 0.08, 0)))
	motor.hide()


## Puts it on the ground. floor_at gives the height at a point, flat ground without one.
func stand(at: Vector2, heading: float, floor_at := Callable()) -> void:
	var way := Vector2(cos(heading), -sin(heading))
	var front := 0.0
	var back := 0.0
	if floor_at.is_valid():
		front = floor_at.call(at + way * Car.WHEEL.z)
		back = floor_at.call(at + way * Car.TRACK.z)
	var length := Car.WHEEL.z - Car.TRACK.z
	position = Vector3(at.x, lerpf(back, front, -Car.TRACK.z / length), at.y)
	rotation = Vector3(-atan2(front - back, length), heading + PI * 0.5, 0.0)


func roll(distance: float, time: float, speed: float) -> void:
	for w in car.wheels:
		w.rotate_x(distance / Car.WHEEL.y)
	gone = fposmod(gone + distance, car.link)
	var phase := int(gone / car.link * Car.PHASES) % Car.PHASES
	for side: Array in car.belts:
		for i in side.size():
			side[i].visible = i == phase
	body.position.y = sin(time * 13.0) * minf(0.012, absf(speed) * 0.002)
