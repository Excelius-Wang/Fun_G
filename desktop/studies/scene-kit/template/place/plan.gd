extends "res://world/scenic/plan.gd"
## NAME: where one can walk and drive. Numbers only.


func _init() -> void:
	spot = Vector2(-1.0, 2.6)
	yard = Rect2(-12.0, -6.0, 24.0, 14.0)
	blocks = [[0.0, -1.5, 2.7, 1.65, 0.0], [2.35, 0.65, 0.4, 0.4, 0.0]]
	settle()


func inside(p: Vector2) -> bool:
	return absf(p.x) < 10.0 and p.y > -4.0 and p.y < 5.0
