extends "../scene-kit/stage.gd"
## Looks at the first fight without playing it. All options are in scene-kit/stage.gd.
const Field = preload("res://battle/field.gd")


func make() -> Scene:
	return Field.new()
