extends Control
## All text is resolved at draw time so a language change also updates an
## open conversation or journal. Screen coordinates are in the 1280x720 canvas.
const Order = preload("res://gameplay/pump_order.gd")
const GOLD := Color("ffcb77")
const PAPER := Color("fff0d0")
const INK := Color("161926")
const PALE := Color("a6d2c6")
const STRIPE := Color("c17b43")
const MENU := ["menu.continue", "menu.save", "menu.load", "menu.language", "menu.new", "menu.quit"]
var font: Font
var order: Order
var mode := ""
var who := ""
var page := {}
var index := 0
var portrait: Texture2D
var pin := Vector2.ZERO
var direction := ""
var active := true
var near := false
var toast := ""
var remaining := 0.
var overflow := false


func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func tell(key: String):
	toast = key
	remaining = 2.5


func open(kind: String):
	index = 0
	mode = kind
	who = ""
	page = {}


func talk(job: String, avatar: Texture2D):
	open("talk")
	who = job
	page = order.page(job)
	portrait = avatar


func options() -> Array:
	match mode:
		"menu":
			return MENU
		"reset":
			return ["menu.cancel", "menu.reset"]
		"unsaved":
			return ["menu.cancel", "menu.force"]
		"talk":
			return page.choices
	return []


func step(key: Key) -> String:
	if key == KEY_ESCAPE or (mode == "journal" and key == KEY_J):
		open("")
		return ""
	var rows := options()
	if rows.is_empty():
		return ""
	if key in [KEY_S, KEY_DOWN, KEY_W, KEY_UP]:
		index = posmod(index + (1 if key in [KEY_S, KEY_DOWN] else -1), rows.size())
		return ""
	if key >= KEY_1 and key < KEY_1 + rows.size():
		index = key - KEY_1
	elif key not in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		return ""
	return answer(rows[index][0]) if mode == "talk" else rows[index]


func answer(action: String) -> String:
	var reaction := order.choose(who, action)
	if reaction.is_empty():
		open("")
		return ""
	page = order.line(reaction, [["leave", "hud.reply"]])
	index = 0
	return "save"


func board(x: float, y: float, w: float, h: float):
	var rect := Rect2(x, y, w, h)
	draw_rect(Rect2(x + 4, y + 6, w, h), Color("141322aa"))
	draw_rect(rect, Color("191c29fa"))
	draw_rect(rect.grow(-4), Color("7e5941"), false, 1)
	draw_rect(Rect2(x + 8, y + 3, 54, 3), GOLD)
	draw_rect(Rect2(x + w - 62, y + h - 6, 54, 3), STRIPE)


func write_line(value: String, x: float, y: float, pt: int, color: Color, span: float):
	var text_size := pt
	while (
		text_size > 14
		and font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x > span
	):
		text_size -= 1
	if font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x > span:
		overflow = true
	draw_string(font, Vector2(x, y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, color)


func paragraph(key: String, x: int, y: int, w: int, h: int, pt: int):
	var words := tr(key)
	while pt > 16 and font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, w, pt).y > h:
		pt -= 1
	if font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, w, pt).y > h:
		overflow = true
	draw_multiline_string(font, Vector2(x, y), words, HORIZONTAL_ALIGNMENT_LEFT, w, pt, -1, PAPER)


func draw_row(x: int, y: int, w: int, i: int, key: String):
	var chosen := i == index
	draw_rect(Rect2(x, y, w, 36), GOLD if chosen else Color("303142"))
	write_line(str(i + 1), x + 12, y + 25, 17, INK if chosen else PALE, 22)
	write_line(tr(key), x + 42, y + 25, 18, INK if chosen else PAPER, w - 53)


func conversation():
	board(60, 502, 1160, 198)
	draw_rect(Rect2(84, 532, 104, 130), Color("39414a"))
	draw_rect(Rect2(84, 630, 104, 32), Color("504041"))
	draw_texture_rect_region(portrait, Rect2(85, 534, 102, 126), Rect2(15, 3, 34, 42))
	draw_rect(Rect2(84, 532, 104, 130), STRIPE, false, 2)
	var identity: Array = Order.PEOPLE[who]
	write_line(tr(identity[0]), 215, 551, 25, GOLD, 145)
	write_line(tr(identity[1]), 370, 550, 17, PALE, 320)
	paragraph(page.words, 215, 593, 545, 96, 20)
	draw_rect(Rect2(772, 524, 1, 148), Color("635049"))
	for i in page.choices.size():
		draw_row(792, 521 + i * 42, 404, i, page.choices[i][1])
	write_line(tr("hud.controls"), 794, 678, 16, PALE, 408)


func journal():
	board(260, 128, 760, 464)
	write_line(tr("journal.title"), 300, 193, 32, GOLD, 640)
	draw_rect(Rect2(301, 215, 671, 2), STRIPE)
	write_line(tr("journal.pump"), 302, 262, 21, PALE, 200)
	write_line(tr(order.task()), 506, 262, 19, GOLD, 468)
	paragraph("journal." + order.pump, 302, 304, 663, 93, 19)
	write_line(tr("journal.supper"), 302, 418, 21, PALE, 290)
	write_line(
		tr(order.errand() if order.supper != "none" else "journal.empty"), 302, 460, 20, PAPER, 660
	)
	write_line(tr("journal.return"), 302, 557, 17, PALE, 638)


func menu():
	board(367, 114, 546, 492)
	write_line(tr("menu.title"), 406, 170, 26, GOLD, 475)
	var rows := options()
	for i in rows.size():
		draw_row(404, 212 + i * 45, 471, i, rows[i])
	var hint := "menu.confirm" if mode == "reset" else "menu.auto"
	if mode == "unsaved":
		hint = toast
	paragraph(hint, 406, 514, 465, 52, 17)
	write_line(tr("menu.controls"), 406, 577, 16, PALE, 470)


func _draw():
	if mode == "talk":
		conversation()
	elif mode != "":
		draw_rect(Rect2(0, 0, 1280, 720), Color("100f1c80"))
		if mode == "journal":
			journal()
		else:
			menu()
	elif active:
		var goal := order.target()
		if goal != "":
			var title := (
				order.task() if goal != "stall" and order.supper != "carrying" else order.errand()
			)
			var caption := direction + "  " + tr(title)
			var span := minf(
				543, font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 42
			)
			draw_rect(Rect2(1256 - span, 24, span, 38), Color("171924e8"))
			draw_rect(Rect2(1252, 24, 4, 38), GOLD)
			write_line(caption, 1274 - span, 50, 17, GOLD, span - 28)
			if pin.x > 10 and pin.x < 1270 and pin.y > 80 and pin.y < 612:
				var ink := PALE if near else GOLD
				var diamond := PackedVector2Array(
					[
						pin + Vector2(-8, 0),
						pin + Vector2(0, -10),
						pin + Vector2(8, 0),
						pin + Vector2(0, 10)
					]
				)
				draw_colored_polygon(diamond, INK)
				draw_polyline(
					PackedVector2Array(
						[diamond[0], diamond[1], diamond[2], diamond[3], diamond[0]]
					),
					ink,
					2
				)
				draw_rect(Rect2(pin.x - 2, pin.y - 2, 4, 4), ink)
	if (
		remaining > 0
		and (active or mode != "")
		and (mode != "talk" or toast in ["save.error", "save.incompatible", "save.damaged"])
	):
		var caption := tr(toast)
		var span := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 30
		draw_rect(Rect2(640 - span * .5, 78, span, 35), Color("1c2934f3"))
		write_line(caption, 655 - span * .5, 102, 17, PALE, span - 20)
