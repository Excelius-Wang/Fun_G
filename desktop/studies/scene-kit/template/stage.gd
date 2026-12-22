extends "../scene-kit/stage.gd"
## NAME. Shared options are listed in scene-kit/stage.gd.
const Building = preload("set/building.gd")


func _init() -> void:
	art = "../greystone-garage/art"   # looking north over the dry pan; paint another set for another direction
	spot = Vector2(-1.0, 2.6)
	views = [["front", 0.0, 3.4]]
	blocks = [[0.0, -1.5, 2.7, 1.65, 0.0], [2.35, 0.65, 0.4, 0.4, 0.0]]
	routes = {"film": [Vector2(-6.0, 3.5), [[-1.0, 2.6, true], [-0.65, 0.6, false], [4.5, 2.5, true]]]}


func dress() -> void:
	var building := Building.new()
	building.build(set_root, pixel, soft)
	ground(0, Vector3(0, 0, 4.0), Vector2(60, 20.0), -40.0)
	for l in building.lamps:
		_lamp(l[0], l)


func people() -> void:
	cal = _person("cal", spot)


func inside(p: Vector2) -> bool:
	return absf(p.x) < 10.0 and p.y > -4.0 and p.y < 5.0
