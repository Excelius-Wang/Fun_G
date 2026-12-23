extends "res://world/scenic/scene.gd"
## NAME. What can be filled in is listed at the top of scene.gd.
const Ground = preload("plan.gd")
const Building = preload("building.gd")


func _init() -> void:
	plan = Ground.new()
	art = "res://world/places/garage/art"   # looking north over the dry pan; paint another set for another direction
	views = [["front", 0.0, 3.4]]


func dress() -> void:
	var building := Building.new()
	building.build(set_root, pixel)
	ground(0, Vector3(0, 0, 4.0), Vector2(60, 20.0), -40.0)
	for l in building.lamps:
		lamp(l[0], l)


func people() -> void:
	cal = person("cal", plan.spot)
