extends Control
## Everything written over the picture shares one pixel, two of the scene's, so a screen is 704 by 396 of them.
## Paper carries words, dark plates carry names, keys and the choice, a lamp stands by what is chosen.
## Pictures come from tools/ui-kit/pixels.py. After on() places are counted in these pixels from there.
const K := 1280.0 / 1408.0         # a pixel of the scene in the 1280 by 720 of the captions
const P := 2.0 * K
const WIDE := 704
const HIGH := 396
const TEXT := 12                   # the only size the letters have
const LINE := 17
const ART := preload("res://shaders/ui_art.gdshader")
const CREAM := Color("f4e6c8")
const BRASS := Color("e7b568")
const INK := Color("3a261e")
const FADED := Color("7a5a48")
const RED := Color("9a3f26")
const NIGHT := Color("0e0c14")
# How much of each picture's edge stays as it is when it is stretched: left, top, right, bottom
const EDGES := {"slip": [6, 4, 6, 8], "pad": [24, 24, 24, 28], "cell": [6, 6, 6, 6], "cell_lit": [6, 6, 6, 6], "name": [4, 4, 4, 6], "ask_lit": [4, 4, 4, 4], "key": [3, 3, 3, 5], "tag": [4, 6, 18, 8], "tag_aside": [4, 6, 18, 8], "sign": [14, 14, 14, 16], "stamp": [5, 5, 5, 5]}
static var chinese: FontVariation
static var latin_face: FontVariation   # narrow quotes and dots
static var pics := {}
static var boxes := {}
var overflow := false              # a text did not fit its place
var clock := 0.0
var origin := Vector2.ZERO
var glows: Array = []              # where lamps burn this time: [middle, width, strength]
var light := Control.new()


static func faces():
	if chinese:
		return
	chinese = FontVariation.new()
	chinese.base_font = load("res://assets/ui/fonts/pixel.ttf")
	chinese.spacing_glyph = 1      # dense characters need air
	chinese.spacing_space = -2
	latin_face = FontVariation.new()
	latin_face.base_font = load("res://assets/ui/fonts/pixel_latin.ttf")
	latin_face.fallbacks = [chinese.base_font]
	latin_face.spacing_space = -2


static func letters() -> Font:
	return chinese if TranslationServer.get_locale().begins_with("zh") else latin_face


static func pic(title: String) -> Texture2D:
	if not pics.has(title):
		pics[title] = load("res://assets/ui/kit/%s.png" % title)
	return pics[title]


func _init():
	faces()


func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ShaderMaterial.new()
	m.shader = ART
	material = m
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	light.material = add
	light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	light.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	light.draw.connect(_burn)
	add_child(light)


func _burn():
	for g in glows:
		var across: float = g[1]
		light.draw_texture_rect(pic("glow"), Rect2(g[0] - Vector2(across, across) / 2, Vector2(across, across)), false, Color(1, 1, 1, g[2]))


## Begin a new drawing.
func wipe():
	overflow = false
	glows.clear()
	light.queue_redraw()


## To whole pixels of the scene.
static func grid(v: Vector2) -> Vector2:
	return (v / K).round() * K


## From here on places are counted from this one, itself given in the 1280 by 720 of the captions.
func on(at := Vector2.ZERO):
	origin = grid(at)
	draw_set_transform(origin, 0., Vector2(P, P))


func piece(title: String, at: Vector2, tone := Color.WHITE):
	draw_texture(pic(title), at.round(), tone)


## A sheet or plate of any size. Its shadow, if it has one, lies below.
func box(title: String, at: Vector2, size_now: Vector2, tone := Color.WHITE):
	if not boxes.has(title):
		var s := StyleBoxTexture.new()
		s.texture = pic(title)
		s.texture_margin_left = EDGES[title][0]
		s.texture_margin_top = EDGES[title][1]
		s.texture_margin_right = EDGES[title][2]
		s.texture_margin_bottom = EDGES[title][3]
		s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		boxes[title] = s
	boxes[title].modulate_color = tone
	draw_style_box(boxes[title], Rect2(at.round(), size_now.round() + Vector2(0, 0 if title in ["ask_lit", "key", "stamp", "cell", "cell_lit"] else 2)))


static func length(text: String) -> float:
	return letters().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT).x


## One line by its upper left corner. Returns how long it came out.
func write(text: String, at: Vector2, color := INK, span := 700.) -> float:
	var long := length(text)
	overflow = overflow or long > span + .5
	draw_string(letters(), at.round() + Vector2(0, 10), text, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT, color)
	return long


## The same straight over the street, with a dark edge around every letter.
func outlined(text: String, at: Vector2, color := CREAM, a := 1.) -> float:
	for by in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(0, 2), Vector2(1, 2)]:
		write(text, at + by, Color(NIGHT, a))
	return write(text, at, Color(color, a))


static func lines(text: String, across: float) -> TextParagraph:
	var p := TextParagraph.new()
	p.width = across
	p.add_string(text, letters(), TEXT)
	return p


## Several lines. Only the first `limit` letters show, and a word being typed never jumps to the next line. Returns the number of lines.
func flow(text: String, at: Vector2, across: float, color := INK, most := 99, limit := -1) -> int:
	var p := lines(text, across)
	var left := limit if limit >= 0 else text.length()
	overflow = overflow or p.get_line_count() > most
	for i in p.get_line_count():
		var span := p.get_line_range(i)
		write(text.substr(span.x, clampi(left - span.x, 0, span.y - span.x)).strip_edges(false, true), at + Vector2(0, LINE * i), color)
	return p.get_line_count()


## The width that gives the fewest lines of even length: a little over `best` if that saves one, otherwise as narrow as it can be.
static func fit(text: String, best: float, least := 170.) -> float:
	if lines(text, best + 33.).get_line_count() < lines(text, best).get_line_count():
		best += 33.
	var most := lines(text, best).get_line_count()
	while best > least and lines(text, best - 6.).get_line_count() <= most:
		best -= 6.
	return best


## A dark plate with a name on it. Returns its width.
func plate(text: String, at: Vector2, tone := Color.WHITE, color := CREAM) -> float:
	var across := ceilf(length(text)) + 12.
	box("name", at, Vector2(across, 18), tone)
	write(text, at + Vector2(6, 3), Color(color, tone.a))
	return across


## "Key  what it does" as key caps and a word, 18 high. Several keys stand side by side. Returns the width.
func chip(text: String, at := Vector2.ZERO, color := CREAM, edged := false, a := 1., only_measure := false) -> float:
	var parts := text.split("  ", true, 1)
	var x := at.x
	if parts.size() == 2:
		for cap in parts[0].split(" "):
			var long := ceilf(length(cap))
			var across := maxf(long + 7., 15.)
			if not only_measure:
				box("key", Vector2(x, at.y), Vector2(across, 18), Color(1, 1, 1, a))
				write(cap, Vector2(x + floorf((across - long + 1.) / 2.), at.y + 2), Color(INK, a))
			x += across + 1.
		x += 4.
	var word := parts[-1].strip_edges()
	if not only_measure:
		if edged:
			outlined(word, Vector2(x, at.y + 3), color, a)
		else:
			write(word, Vector2(x, at.y + 3), Color(color, a))
	return x + ceilf(length(word)) - at.x


func chip_length(text: String) -> float:
	return chip(text, Vector2.ZERO, CREAM, false, 1., true)


## A burning lamp, 12 by 14, by its upper left corner.
func lamp(at: Vector2, strength := .3, a := 1.):
	piece("lamp_small", at, Color(1, 1, 1, a))
	shine(at + Vector2(6, 8), 83., strength * a)


func shine(at: Vector2, across: float, strength: float):
	var flicker := 1.0 + .05 * sin(clock * 7.3) + .04 * sin(clock * 12.7 + 1.3)
	glows.append([origin + at * P, across * P * flicker, strength * flicker])


static func out_back(t: float) -> float:
	var u := clampf(t, 0., 1.) - 1.
	return 1. + 2.2 * u * u * u + 1.2 * u * u


static func out(t: float) -> float:
	return 1. - pow(1. - clampf(t, 0., 1.), 3.)
