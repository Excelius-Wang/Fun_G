extends TextureRect
## The table by Cal's bunk, close by. Three things to look at, and the lamp to put out.
const THINGS := [["box", Vector2(148, 196)], ["card", Vector2(182, 62)], ["lamp", Vector2(608, 88)]]
var look := ShaderMaterial.new()
var lit := 1.0
var hum := 0.0
var ember := 0.0
var at := 0


func _init() -> void:
	texture = load("res://opening/art/table.png")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	look.shader = load("res://opening/table.gdshader")
	material = look


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func tick(dt: float) -> void:
	ember = 1.0 if lit > 0.5 else maxf(0.0, ember - dt / 3.5)
	look.set_shader_parameter("ember", ember)
	look.set_shader_parameter("lit", lit)
	look.set_shader_parameter("hum", hum)


func thing() -> String:
	return THINGS[at][0]


## Where the marker stands, in the 1280 by 720 of the captions.
func mark() -> Vector2:
	return THINGS[at][1] * 1280.0 / 704.0
