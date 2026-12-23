extends "signs.gd"
## Someone talks to Cal. The words stand on a slip from his delivery pad over the speaker's head, his answers on another at his feet,
## and the street stays in the light between them.
const Order := preload("res://gameplay/pump_order.gd")
const FACE := 48
const LONGEST := 306                   # a line of words
const STEP := 19                       # from one answer to the next
const WORDS := FACE + 14               # where words begin on a slip

var book: Control
var head := Vector2(620, 330)          # over the speaker, where the slip points
var feet := Vector2(560, 470)          # Cal's, where his answers begin
var who := ""
var words := ""
var rows: Array = []
var mood := 0
var here := 0.0                        # 0 nobody is talking, 1 the slip is there
var asked := 0.0                       # seconds since the answers came out
var given := {}                        # the answer just given, for a moment
var lamp_y := INF                      # the lamp and the lit tag move from answer to answer
var fitted := ""                       # the words `run` was measured for
var run := float(LONGEST)


func _ready():
	super()
	set_process(true)
	hide()


func begin(person: String):
	who = person
	mood = 0
	here = 0.
	given = {}
	_take()


func answered(index: int):
	if rows.size() > 1:
		given = {"text": tr(rows[index][1]), "at": _row(index), "wide": _mine().size.x / P - WORDS - 21, "t": 0.}
	mood = 1
	here = .45
	_take()


func _take():
	words = book.page.words
	rows = book.page.choices
	asked = 0.
	lamp_y = INF


func asking() -> bool:
	return book.mode == "talk" and not book.typing() and rows.size() > 1


func _process(dt: float):
	var d := minf(dt, .05)
	var on: bool = book.mode == "talk"
	here = move_toward(here, 1. if on else 0., d / (.15 if on else .09))
	visible = here > 0.
	if not visible:
		return
	clock += d
	asked = asked + d if asking() else 0.
	var soon := 1. - exp(-d * 26.)
	if asked > 0.:
		var aim: float = STEP * mini(book.index, rows.size() - 1)
		lamp_y = aim if lamp_y == INF else lerpf(lamp_y, aim, soon)
	if not given.is_empty():
		given.t += d
		if given.t > .16:
			given = {}
	queue_redraw()


## The slip: long enough for the words, over the speaker, never off the screen.
func _slip() -> Rect2:
	var text := tr(words)
	if fitted != text:
		fitted = text
		run = fit(text, LONGEST)
	var said := lines(text, run)
	overflow = overflow or said.get_line_count() > 4
	var size_now := Vector2(maxf(ceilf(said.get_size().x), 130.) + WORDS + 12., maxf(FACE + 8., LINE * said.get_line_count() + 16.)) * P
	return Rect2(grid(Vector2(clampf(head.x - size_now.x * .36, 24., 1256. - size_now.x), maxf(head.y - 13. - size_now.y, 40.))), size_now)


## Cal's own slip, below him.
func _mine() -> Rect2:
	var most := 90.
	for r in rows:
		most = maxf(most, ceilf(length(tr(r[1]))))
	overflow = overflow or most > 320.
	var size_now := Vector2(WORDS + 12. + most + 21., maxf(FACE + 8., STEP * rows.size() + 10.)) * P
	return Rect2(grid(Vector2(clampf(feet.x - size_now.x * .3, 24., 1256. - size_now.x), minf(feet.y + 19., 700. - size_now.y))), size_now)


## Upper left corner of an answer, the plate around it included.
func _row(i: int) -> Vector2:
	var mine := _mine()
	return mine.position + Vector2(WORDS + 14, floorf((mine.size.y / P - STEP * rows.size()) / 2.) + STEP * i) * P


func _draw():
	wipe()
	var slip := _slip()
	var size_now := slip.size / P
	var tone := Color(1, 1, 1, minf(1., here * 1.6))
	on(slip.position + Vector2(0, 12. * (1. - out(here))))   # it floats up from the speaker
	box("slip", Vector2.ZERO, size_now, tone)
	piece("slip_tail", Vector2(roundf(clampf((head.x - origin.x) / P, 24., size_now.x - 24.)) - 6., size_now.y - 2.), tone)
	piece("face_%s_%d" % [who, mood], Vector2(4, floorf((size_now.y - FACE) / 2.)), tone)
	plate(tr(Order.PEOPLE[who][0]), Vector2(WORDS - 6, -13), tone)
	var top := floorf((size_now.y - LINE * lines(tr(words), run).get_line_count()) / 2.) + 3.
	flow(tr(words), Vector2(WORDS, top), run, Color(INK, tone.a), 4, int(book.typed_chars))
	if not book.typing() and rows.size() == 1:   # nothing to choose: the lamp waits at the end of the slip
		lamp(Vector2(size_now.x - 14., size_now.y - 13. + roundf(sin(clock * 3.2))), .3)
	if asked > 0.:
		_answers()
	if not given.is_empty():   # the answer stays a moment after its slip is gone
		var u: float = given.t / .16
		on(given.at + Vector2(0, -8. * u))
		_plate(given.text, Vector2.ZERO, given.wide, 1. - u * u)
	draw_set_transform(Vector2.ZERO)


func _answers():
	var a := out(asked / .12)
	var fade := Color(1, 1, 1, a)
	var mine := _mine()
	var size_now := mine.size / P
	on(mine.position + Vector2(0, -8. * (1. - a)))
	box("slip", Vector2.ZERO, size_now, fade)
	piece("slip_tail_up", Vector2(roundf(clampf((feet.x - origin.x) / P, 24., size_now.x - 24.)) - 6., -7.), fade)
	piece("face_cal_0", Vector2(4, floorf((size_now.y - FACE) / 2.)), fade)
	var first := ((_row(0) - mine.position) / P).round()
	var wide := size_now.x - first.x - 7.
	_plate("", first + Vector2(0, roundf(lamp_y)), wide, a)
	for i in rows.size():
		write(tr(rows[i][1]), first + Vector2(7, STEP * i + 3), Color(CREAM if absf(STEP * i - lamp_y) < STEP / 2. else INK, a))
	lamp(first + Vector2(-15, roundf(lamp_y) + 1.), .16, a)


func _plate(text: String, at: Vector2, wide: float, a: float):
	box("ask_lit", at, Vector2(wide, STEP - 1), Color(1, 1, 1, a))
	write(text, at + Vector2(7, 3), Color(CREAM, a))
