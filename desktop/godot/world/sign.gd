extends Label3D
## Plate geometry stays put. Fit each inscription to its painted border.
var key: String
var max_width: float


func _notification(what: int):
	if what == NOTIFICATION_READY or (what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready()):
		text = tr(key)
		var span := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		pixel_size = max_width / maxf(span, 4. * font_size)
