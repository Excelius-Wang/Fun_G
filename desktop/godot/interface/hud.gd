extends "signs.gd"
## What one sees while walking and driving. The name of a place drops in on its chains and goes again,
## the task hangs as a tag in the corner, and the keys stay away until one stands still.
const REST := 5.0                  # seconds of standing still before the reminders come back
const STAY := 3.6
var place := ""
var latin := ""
var place_t := 99.0
var task := ""
var aside := ""
var arrow := Vector2.ZERO          # towards the goal, ZERO when it is right here
var tag_t := 0.0
var tuck := 0.0                    # 0 the tag hangs out in full, 1 only its end shows
var goal := Vector2.INF            # over the head of whoever or whatever comes next
var prompts: Array[String] = []
var prompt_at := Vector2.ZERO
var keys: Array[String] = []
var keys_t := 0.0
var keys_shown := 0.0
var note := ""
var note_t := 0.0
var still := 0.0


func arrive(title: String, second: String):
	place = title
	latin = second
	place_t = 0.0
	tag_t = 0.0
	keys_t = 7.0


func tick(dt: float, moving: bool, now: Dictionary):
	clock += dt
	place_t += dt
	still = 0.0 if moving else still + dt
	if now.task != task or now.aside != aside:
		tag_t = 0.0
	if now.keys != keys:
		keys_t = maxf(keys_t, 4.0)
	if now.note != note:
		note_t = 0.0
	for k in now:
		set(k, now[k])
	tag_t += dt
	keys_t -= dt
	note_t += dt
	tuck = move_toward(tuck, 1.0 if tag_t > 7.0 and still < REST else 0.0, dt / .35)
	keys_shown = move_toward(keys_shown, 1.0 if (keys_t > 0 or still > REST) and note.is_empty() else 0.0, dt / .3)
	queue_redraw()


func _draw():
	wipe()
	if keys_shown > 0:
		_keys()
	_goal()
	if not note.is_empty():
		_note()
	elif not prompts.is_empty():
		_prompts()
	if not task.is_empty() or not aside.is_empty():
		_tags()
	if place_t < STAY + .4:
		_place()


func _place():
	var second := latin.to_upper()
	var long := length(place) * 2. - 2.
	var across := maxf(long, length(second)) + 48.
	var board := Vector2(ceilf(across), 40. if second.is_empty() else 56.)
	var down := out_back(place_t / .55) if place_t < STAY else 1. - out((place_t - STAY) / .35)
	var swing := sin(clock * 2.1) * exp(-place_t * 1.1) * 3.0
	on(Vector2(34. + swing, 40. - (1. - down) * 170.))
	for x in [18., board.x - 23.]:
		for i in 14:
			piece("chain", Vector2(x, -9. - i * 10.))
	box("sign", Vector2.ZERO, board)
	big(place, Vector2(floorf((board.x - long) / 2.), 9), CREAM)
	if not second.is_empty():
		write(second, Vector2(floorf((board.x - length(second)) / 2.), 37), BRASS)


## Twice the size, for the name of a place only.
func big(text: String, at: Vector2, color: Color):
	for shade in [[Vector2(2, 2), NIGHT], [Vector2.ZERO, color]]:
		draw_set_transform(origin + (at + shade[0]) * P, 0., Vector2(P, P) * 2.)
		write(text, Vector2.ZERO, shade[1])
	draw_set_transform(origin, 0., Vector2(P, P))


func _tags():
	on(Vector2(0, sin(clock * 1.3) * 1.2))
	var main := task if not task.is_empty() else aside
	var across := ceilf(length(main)) + 45.
	var x := roundf(WIDE - 12. - across + out(tuck) * (across - 15.))
	var hook := x + across - 9.
	if not task.is_empty() and not aside.is_empty():
		var second := ceilf(length(aside)) + 28.
		var x2 := roundf(hook - 3. - second + 9. + out(tuck) * second)
		box("tag_aside", Vector2(x2, 42), Vector2(second, 21))
		write(aside, Vector2(x2 + 7, 46), Color("4a3228"), 330.)
		_cord(Vector2(x2 + second - 9., 34), 53)
	box("tag", Vector2(x, 12), Vector2(across, 26))
	_cord(Vector2(hook, -4), 25)
	if arrow == Vector2.ZERO:
		lamp(Vector2(x + 6, 17), .25)
	else:
		piece("arrow_%d" % posmod(roundi(arrow.angle() / (PI / 4.)), 8), Vector2(x + 7, 19))
	write(main, Vector2(x + 23, 18), INK, 340.)


func _cord(from: Vector2, to: float):
	draw_rect(Rect2(from.x - 1, from.y, 3, to - from.y), Color("3c2a24"))
	draw_rect(Rect2(from.x, from.y, 1, to - from.y), Color("c4a070"))


func _goal():
	if goal.is_finite() and Rect2(20, 90, 1240, 560).has_point(goal) and not (not prompts.is_empty() and absf(goal.x - prompt_at.x) < 60. and absf(goal.y - prompt_at.y) < 140.):
		on(goal + Vector2(-6. * P, sin(clock * 2.4) * 3.0 - 8. - 7. * P))
		lamp(Vector2.ZERO, .7)


func _prompts():
	var y := clampf(prompt_at.y, 130. + 40. * prompts.size(), 600.) - 24. * P
	for i in range(prompts.size() - 1, -1, -1):
		var across := chip_length(prompts[i]) + 14.
		on(Vector2(clampf(prompt_at.x - across * P / 2, 12., 1268. - across * P), y))
		box("name", Vector2.ZERO, Vector2(across, 24))
		chip(prompts[i], Vector2(6, 3))
		y -= 27. * P


func _keys():
	var a := out(keys_shown)
	on(Vector2(0, (1. - a) * 34.))
	var x := 16.
	for k in keys:
		x += chip(k, Vector2(x, HIGH - 27), CREAM, true, a) + 12.
	overflow = overflow or x > WIDE


func _note():
	var text := tr(note)
	var across := fit(text, 340.)
	var said := lines(text, across)
	var paper := Vector2(maxf(ceilf(said.get_size().x), 150.) + 32., LINE * said.get_line_count() + 24.)
	on(Vector2((WIDE - paper.x) / 2. * P, (HIGH - 18. - paper.y) * P + (1. - out(note_t / .25)) * 130.))
	box("slip", Vector2.ZERO, paper)
	flow(text, Vector2(16, 11), across, INK, 4)
	var close := chip_length(tr("hud.note")) + 14.
	box("name", Vector2(paper.x - close - 10., paper.y - 11.), Vector2(close, 24))
	chip(tr("hud.note"), Vector2(paper.x - close - 4., paper.y - 8.))
