extends "../scene-kit/stage.gd"
## NAME. Shared options are listed in scene-kit/stage.gd. Nothing in here goes into the game, only place/ does.
const Place = preload("place/place.gd")


func _init() -> void:
	routes = {"film": [Vector2(-6.0, 3.5), [[-1.0, 2.6, true], [-0.65, 0.6, false], [4.5, 2.5, true]]]}


func make() -> Scene:
	return Place.new()
