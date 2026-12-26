extends "res://interface/signs.gd"
## Everything written over the opening: what people say, a key when somebody stands there and does not know, how much water is left,
## and the orders of the first small fight. Same paper, plates and lamp as in town and in a fight.
const LONGEST := 306.0
const SPEED := 30.0                    # letters a second
const FACES := {"cal": "face_cal_%d", "nora": "face_stall_%d", "mack": "face_garage_%d", "finn": "face_station_%d", "driver": "face_driver_0", "mate": "face_mate_0",
	"clara": "face_clara_0", "burt": "face_burt_0", "toby": "face_toby_0"}
const EMBER := Color("ff9060")
const GREEN := Color("bfe0a0")
const SPENT := Color("c2b8bf")
signal read
signal picked(row: String)

var place                              # what is on the screen now, for where things are in the picture
var line := {}
var typed := 0.0
var where := {}                        # who: Callable that says where their head is in the world
var under := false                     # speech goes below the feet of who says it: where there is more to see above them
var low := Callable()                  # where that is, for somebody who sits in a truck. INF: right under who says it
var hints: Array = []                  # keys of what could be pressed now, as "key  what it does"
var hint_after := 0.0                  # seconds of standing still before they show
var still := 0.0
var hint_at := Callable()              # over whose head, or none for the lower edge
var shown := 0.0
var water := -1.0                      # below 0 it is not counted yet
var water_now := 100.0
var jolt := 0.0
var fight = null                       # scuffle.gd while it runs
var asked := 0.0
var pour = null                        # a bucket under the tap: fill, line, cup, at
var mark := Vector2.INF                # what is being looked at on the table
var pops: Array[Dictionary] = []
var veil := 1.0
var veil_to := 1.0
var veil_time := 0.8
var title := -1.0                      # seconds since the name of the game came up
var name_of: Texture2D
var pad := false                       # a rest
var pad_index := 0
const PAD := ["fight.go_on", "open.skip", "open.leave"]


func over(p: Vector3) -> Vector2:
	return place.at_pixel(p) * K


## Somebody says something and waits until it has been read. With seconds it goes by itself and nobody has to stop for it.
func say(who: String, key: String, mood := 0, seconds := 0.0) -> void:
	line = {"who": who, "key": key, "mood": mood, "t": 0.0, "auto": seconds}
	typed = 0.0
	await read


func press(what: String) -> bool:
	if pad:
		match what:
			"up", "down":
				pad_index = posmod(pad_index + (1 if what == "down" else -1), PAD.size())
			"ok", "use":
				pad = false
				picked.emit(PAD[pad_index])
			"back":
				pad = false
		return true
	if not line.is_empty() and line.auto <= 0.0 and what in ["ok", "use"]:
		if typed < tr(line.key).length():
			typed = 999.0
		else:
			_done()
		return true
	return false


func _done() -> void:
	line = {}
	read.emit()


func hint(keys: Array, after := 1.2, at := Callable()) -> void:
	hints = keys
	hint_after = after
	hint_at = at
	still = 0.0


func pop(at: Vector3, text: String, color := CREAM) -> void:
	pops.append({"at": at, "text": text, "color": color, "t": 0.0})


func tick(dt: float) -> void:
	clock += dt
	veil = move_toward(veil, veil_to, dt / veil_time)
	if not line.is_empty():
		line.t += dt
		typed += dt * SPEED
		if line.auto > 0.0 and typed > tr(line.key).length() + line.auto * SPEED:
			_done()
	still += dt
	shown = move_toward(shown, 1.0 if not hints.is_empty() and still > hint_after and line.is_empty() else 0.0, dt / 0.18)
	jolt = maxf(0.0, jolt - dt * 3.0)
	water_now = lerpf(water_now, maxf(water, 0.0), 1.0 - exp(-dt * 5.0)) if water >= 0.0 else 100.0
	asked = asked + dt if fight and fight.asking else 0.0
	for p in pops.duplicate():
		p.t += dt
		if p.t > 1.0:
			pops.erase(p)
	if title >= 0.0:
		title += dt
	queue_redraw()


func _draw() -> void:
	wipe()
	on()
	if fight:
		_scuffle()
	if water >= 0.0:
		_water()
	if pour:
		_pour()
	if mark.is_finite():
		on(mark)
		lamp(Vector2(-6, -8.0 + roundf(sin(clock * 4.0) * 2.0)), .5)
	if shown > 0.0:
		_hints()
	for p in pops:
		_pop(p)
	if veil > 0.0:
		on()
		draw_rect(Rect2(-2, -2, WIDE + 4, HIGH + 4), Color(0.02, 0.018, 0.035, veil))
	if title >= 0.0:
		_title()
	if not line.is_empty():
		_line()
	if pad:
		_pad()
	draw_set_transform(Vector2.ZERO)


func _line() -> void:
	var text := tr(line.key)
	var face: String = FACES.get(line.who, "")
	if face.contains("%"):
		face = face % line.mood
	if not ResourceLoader.exists("res://assets/ui/kit/%s.png" % face):
		face = ""
	var left_edge := 62.0 if face != "" else 14.0
	var run := fit(text, LONGEST, 120.0)
	var said := lines(text, run)
	overflow = overflow or said.get_line_count() > 3
	var size_now := Vector2(maxf(ceilf(said.get_size().x), 104.0) + left_edge + 12.0, maxf(56.0, LINE * said.get_line_count() + 16.0))
	var head := Vector2(640, 780)
	if where.has(line.who):
		head = over(where[line.who].call())
	var spot := grid(Vector2(clampf(head.x - size_now.x * P * .36, 24.0, 1256.0 - size_now.x * P), clampf(head.y - (size_now.y + 13.0) * P, 40.0, 690.0 - size_now.y * P)))
	var deep: Vector3 = low.call() if low.is_valid() else Vector3.INF
	if not line.has("low"):                # once it is there it stays there
		line.low = where.has(line.who) and (under or (deep.is_finite() and deep.z - where[line.who].call().z > 2.4))      # driving away from us: the way ahead lies above
	if line.low:                                # the plate with the name keeps to the left, the tail to the right of it
		var feet := over(deep if deep.is_finite() else where[line.who].call() - Vector3(0, 2.35, 0))
		spot = grid(Vector2(clampf(head.x - size_now.x * P * .70, 24.0, 1256.0 - size_now.x * P), clampf(feet.y + 19.0 * P, 40.0, 700.0 - size_now.y * P)))
	var a := out(line.t / .14)
	var tone := Color(1, 1, 1, a)
	on(spot + Vector2(0, (1.0 - a) * 12.0))
	box("slip", Vector2.ZERO, size_now, tone)
	if where.has(line.who):
		var tail := Vector2(roundf(clampf((head.x - origin.x) / P, 24.0, size_now.x - 24.0)) - 6.0, size_now.y - 2.0)
		if line.low:
			draw_texture_rect(pic("slip_tail"), Rect2(tail.x, -7.0, 13.0, -9.0), false, tone)      # a negative height turns it over
		else:
			piece("slip_tail", tail, tone)
	if face != "":
		piece(face, Vector2(4, floorf((size_now.y - 48.0) / 2.0)), tone)
	plate(tr("open.name." + line.who), Vector2(left_edge - 6.0, -13), tone)
	flow(text, Vector2(left_edge, floorf((size_now.y - LINE * said.get_line_count()) / 2.0) + 3.0), run, Color(INK, a), 3, int(typed))
	if line.auto <= 0.0 and typed >= text.length():
		lamp(Vector2(size_now.x - 14.0, size_now.y - 13.0 + roundf(sin(clock * 3.2))), .3)


## A key on a dark plate, near whom it is for.
func _hints() -> void:
	var a := out(shown)
	var tone := Color(1, 1, 1, a)
	var across := 0.0
	for h: String in hints:
		across += chip_length(tr(h)) + 14.0
	var at := Vector2(640.0 - across * P / 2.0, 640.0)
	if hint_at.is_valid():
		var p: Vector2 = over(hint_at.call())
		at = Vector2(clampf(p.x - across * P / 2.0, 16.0, 1264.0 - across * P), clampf(p.y - 26.0 * P, 60.0, 660.0))
	on(at + Vector2(0, (1.0 - a) * 10.0))
	box("name", Vector2.ZERO, Vector2(across, 24), tone)
	var x := 7.0
	for h: String in hints:
		x += chip(tr(h), Vector2(x, 3), CREAM, false, a) + 14.0


## The tank, seen from the side, with what is still in it.
func _water() -> void:
	var a := 1.0
	on(Vector2(1280.0 - 158.0 * P + roundf(sin(clock * 60.0) * jolt * 3.0) * P, 14.0 * P))
	box("name", Vector2.ZERO, Vector2(146, 26), Color(1, 1, 1, a))
	write(tr("open.water"), Vector2(8, 7), CREAM)
	var x := 36.0
	var full := 80.0
	draw_rect(Rect2(x - 2, 6, full + 4, 14), Color("241a22"))
	draw_rect(Rect2(x - 1, 7, full + 2, 12), Color("8d8898"))
	draw_rect(Rect2(x, 8, full, 10), Color("1a2230"))
	var long := roundf(full * clampf(water_now / 100.0, 0.0, 1.0))
	draw_rect(Rect2(x, 8, long, 10), Color("3f7f9c"))
	draw_rect(Rect2(x, 8, long, 2), Color("a8e0ea"))
	for i in 4:
		draw_rect(Rect2(x + full * (i + 1) / 5.0, 7, 1, 12), Color("5a5464"))
	write(str(ceili(water_now)), Vector2(x + full + 6.0, 7), EMBER if jolt > 0.0 else CREAM)


## ---- the first fight

func _scuffle() -> void:
	var up: float = out(minf(1.0, fight.age / 0.3)) * fight.there
	if up <= 0.0:
		return
	var tone := Color(1, 1, 1, up)
	# What it means to do, and how well it still holds the lamp
	var over_it := over(fight.sign_at())
	var plan: Array = fight.plan()
	if not plan.is_empty() and fight.signs > 0.0:
		var a: float = out(fight.signs) * up
		var says := tr(plan[0])
		var harm := "" if plan[1] == 0 else str(plan[1])
		var across := ceilf(length(says)) + 14.0 + (ceilf(length(harm)) + 8.0 if harm != "" else 0.0)
		on(over_it + Vector2(-across * P / 2.0, -40.0 * P + (1.0 - a) * 8.0))
		box("slip", Vector2.ZERO, Vector2(across, 22), Color(1, 1, 1, a))
		piece("slip_tail", Vector2(floorf(across / 2.0) - 6.0, 20), Color(1, 1, 1, a))
		write(says, Vector2(7, 5), Color(INK, a))
		if harm != "":
			write(harm, Vector2(across - 7.0 - ceilf(length(harm)), 5), Color(RED if plan[1] >= 10 else FADED, a))
	on(over_it + Vector2(-19.0 * P, -10.0 * P))
	for i in 3:
		var on_it: bool = i < fight.grip
		draw_rect(Rect2(i * 13, 0, 11, 6), Color(NIGHT, up))
		draw_rect(Rect2(i * 13 + 1, 1, 9, 4), Color(Color("e7a14a") if on_it else Color("4a4048"), up))
		if on_it:
			draw_rect(Rect2(i * 13 + 1, 1, 9, 1), Color(Color("ffe0a0"), up))
	# Cal: his face and what he can still take
	on(Vector2(24.0, 720.0 - 70.0 * P + (1.0 - up) * 60.0))
	box("slip", Vector2.ZERO, Vector2(150, 56), tone)
	piece("face_cal_%d" % (2 if fight.life < 16 else 0), Vector2(4, 4), tone)
	write(tr("open.name.cal"), Vector2(60, 8), Color(INK, up))
	draw_rect(Rect2(60, 28, 80, 8), Color(NIGHT, up))
	draw_rect(Rect2(61, 29, roundf(78.0 * fight.life / float(fight.LIFE)), 6), Color(Color("c2583a") if fight.life < 16 else Color("8fa85e"), up))
	write("%d / %d" % [fight.life, fight.LIFE], Vector2(60, 38), Color(FADED, up))
	# His orders
	var rows: Array = fight.rows()
	var a := out(minf(1.0, asked / 0.16)) if fight.asking else 0.0
	if a <= 0.0:
		return
	var tall := 26.0
	on(Vector2(1280.0 - 202.0 * P, 720.0 - (rows.size() * tall + 34.0) * P + (1.0 - a) * 14.0))
	for i in rows.size():
		var mine: bool = i == fight.index
		var y := i * tall
		box("ask_lit" if mine else "name", Vector2(0 if mine else 6, y), Vector2(190 if mine else 184, 22), Color(1, 1, 1, a))
		write(tr("open.do." + rows[i]), Vector2(12, y + 5), Color(CREAM, a))
		var good: String = tr(fight.good_for(rows[i]))
		write(good, Vector2(182.0 - ceilf(length(good)), y + 5), Color(BRASS if mine else SPENT, a))
		if mine:
			lamp(Vector2(-14, y + 4), .22, a)
	var x := 6.0
	for k in ["open.key.choose", "open.key.do"]:
		x += chip(tr(k), Vector2(x, rows.size() * tall + 4.0), CREAM, true, a) + 12.0


func _pop(p: Dictionary) -> void:
	if p.t < 0.0:
		return
	var a := clampf((1.0 - p.t) * 4.0, 0.0, 1.0)
	on(over(p.at) + Vector2(0, -34.0 * out(p.t / 0.35)))
	draw_set_transform(origin, 0.0, Vector2(P, P) * 2.0)
	outlined(p.text, Vector2(-floorf(length(p.text) / 2.0), -6), p.color, a)
	draw_set_transform(origin, 0.0, Vector2(P, P))


## The name of the game, laid in stone like the sea wall. There is a light on in it.
func _title() -> void:
	var a := clampf((title - 0.5) / 1.4, 0.0, 1.0)
	if not name_of:                        # kept, or it is gone again before it gets drawn
		name_of = load("res://opening/art/logo_%s.png" % ("zh_CN" if TranslationServer.get_locale().begins_with("zh") else "en"))
	var size_now := name_of.get_size()
	var tall := size_now.y > 100.0         # the light in the name hangs over the lamp in the gap, as far as there is room
	var x: float = place.over_lamp() + size_now.x - (66.0 if tall else 28.5) * 2.0
	on(grid(Vector2(minf(x, 1384.0 - size_now.x), 14.0 if tall else 92.0) * K))
	draw_texture_rect(name_of, Rect2(Vector2(-roundf(size_now.x / 2.0), 0), size_now), false, Color(1, 1, 1, a * a))


## What is being filled, cut open, and the chalk line where it is enough.
func _pour() -> void:
	var cup: bool = pour.cup
	var wide := 18.0 if cup else 30.0
	var tall := 17.0 if cup else 27.0
	on(grid(over(pour.at) + Vector2(-(wide / 2.0) * P, 32.0)))
	box("slip", Vector2(-7, -11), Vector2(wide + 22.0, tall + 18.0), Color(0.76, 0.70, 0.76))      # paper by lamplight
	var full := tall * clampf(float(pour.fill), 0.0, 1.0)
	for y in int(tall):                    # tin, cut open: rim, wall, what is in it
		var side := roundf(lerpf(0.0, 2.0 if cup else 4.0, y / tall))
		var w := wide - side * 2.0
		draw_rect(Rect2(side - 1, y, w + 2, 1), INK)
		draw_rect(Rect2(side, y, 3, 1), Color("d3d8de") if y % 13 != 9 else Color("8d97a3"))
		draw_rect(Rect2(side + w - 3, y, 3, 1), Color("8d97a3") if y % 13 != 9 else Color("667080"))
		var under := y - (tall - full)
		var c := Color("2b2230")
		if under >= 0.0:
			c = Color("bfeaf0") if under < 2.0 else Color("5fb0c8") if under < 5.0 else Color("3f86a4") if under < 16.0 else Color("326c8c")
		draw_rect(Rect2(side + 3, y, w - 6, 1), c)
		if under >= 6.0 and int(y) % 7 == 3:       # it moves while it is filled
			draw_rect(Rect2(side + 7 + posmod(int(clock * 9.0) + y * 5, maxi(int(w) - 15, 1)), y, 3, 1), Color("5fb0c8"))
	draw_rect(Rect2(3, tall, wide - 6, 1) if not cup else Rect2(1, tall, wide - 2, 1), INK)
	draw_rect(Rect2(-2, -2, wide + 4, 3), INK)
	draw_rect(Rect2(-1, -1, wide + 2, 1), Color("e8ecef"))
	if cup:
		draw_rect(Rect2(wide, 4, 4, 1), INK)
		draw_rect(Rect2(wide + 3, 5, 1, 6), INK)
		draw_rect(Rect2(wide - 1, 11, 4, 1), INK)
	else:                                  # the bail, folded down behind the rim
		for x in int(wide) + 1:
			var up := roundf(6.0 * sqrt(maxf(0.0, 1.0 - pow(x / wide * 2.0 - 1.0, 2.0))))
			draw_rect(Rect2(x, -2.0 - up, 1, 2), Color("667080"))
	if pour.was > 0.0:                     # last time's line, half rubbed out
		var old := roundf(tall * (1.0 - float(pour.was)))
		for i in int((wide - 8.0) / 4.0):
			if i % 3 != 1:
				draw_rect(Rect2(5 + i * 4, old + (i % 2), 3, 1), Color(CREAM, 0.42))
	var at := roundf(tall * (1.0 - float(pour.line)))
	for i in int((wide - 6.0) / 3.0):       # chalk, drawn by hand
		draw_rect(Rect2(3 + i * 3, at + (1 if i % 5 == 2 else 0), 3, 2), Color("fffbe8"))
	for i in 4:                            # and a finger pointing at it
		draw_rect(Rect2(wide + 5 + i, at + 1 - i, 1, 1 + i * 2), RED if pour.fill > pour.line + 0.10 else INK)


func _pad() -> void:
	on()
	draw_rect(Rect2(0, 0, WIDE, HIGH), Color(0.02, 0.018, 0.035, 0.55))
	var across := 200.0
	var tall := PAD.size() * 26.0 + 40.0
	on(Vector2((WIDE - across) / 2.0, (HIGH - tall) / 2.0) * P)
	box("pad", Vector2.ZERO, Vector2(across, tall))
	for i in PAD.size():
		var y := 24.0 + i * 26.0
		if i == pad_index:
			box("ask_lit", Vector2(16, y - 5), Vector2(across - 32.0, 22))
		write(tr(PAD[i]), Vector2(28, y), CREAM if i == pad_index else INK)
