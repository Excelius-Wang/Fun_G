extends Node
## One fight from the first dust to the last word. Everybody acts by speed. Whoever of the two is next is asked what to do and does
## it at once, or, with board.together, both are asked before the turn begins and then it is all acted out. The game adds it over the town and takes it away again when it says left.
## It runs on advance(), so a film and a check go through the same steps as a player.
const Rules = preload("rules.gd")
const Field = preload("field.gd")
const Board = preload("board.gd")
const Show = preload("show.gd")
const HURRY := 2.4                     # how much faster it goes while the key is held
const LINES := {
	"before": [["mina", "fight.line.door", 2], ["cal", "fight.line.quiet", 2]],
	"awake": [["cal", "fight.line.tinback", 0], ["mina", "fight.line.horn", 0]],
	"won": [["mina", "fight.line.run", 1], ["cal", "fight.line.another", 1]],
	"lost": [["cal", "fight.line.dead", 2], ["mina", "fight.line.walk", 2]],
}
const KEYS := {KEY_W: "up", KEY_UP: "up", KEY_S: "down", KEY_DOWN: "down", KEY_A: "left", KEY_LEFT: "left", KEY_D: "right", KEY_RIGHT: "right",
	KEY_SPACE: "ok", KEY_ENTER: "ok", KEY_KP_ENTER: "ok", KEY_ESCAPE: "back", KEY_1: "1", KEY_2: "2", KEY_3: "3", KEY_4: "4", KEY_5: "5", KEY_R: "same"}
signal left(result: String)            # "won", "lost", or "" if it was broken off
signal again

var rules := Rules.new()
var field := Field.new()
var board := Board.new()
var show: Show
var brief := false                     # a second try goes straight to the crabs
var live := true                       # false when a tool drives it
var heard := true                      # false while only pictures are taken
var acting := false
var resting := false


func _ready() -> void:
	add_child(field)
	field.build()
	add_child(board)
	board.begin(field, rules)
	board.picked.connect(_picked)
	board.clicked.connect(func(what: String) -> void: field.sound.once(what, -12.0, field.sound.ears.position, 2 if what == "turn" else 1))
	show = Show.new(field, board)
	if heard:
		field.show_on(true)
	_run()


func _run() -> void:
	await show.intro(func(n: int) -> void: await _talk("before" if n == 0 else "awake"), brief)
	board.began = true
	while rules.over().is_empty():
		board.row = rules.queue()
		var whom := rules.line.filter(func(id: String) -> bool: return Rules.ACTS.has(id))
		if board.together and rules.line == rules.everybody():
			await board.ask(whom)
			var tale: Array[Dictionary] = []
			var turn := rules.turn
			while rules.over().is_empty() and rules.turn == turn:
				tale.append_array(rules.step(board.orders.get(rules.line[0], {})))
			await _act(tale)
		elif Rules.ACTS.has(rules.line[0]):
			await board.ask([whom[0]])
			await _act(rules.step(board.orders[whom[0]]))
		else:
			await _act(rules.foes_first(board.together))
	board.actor = ""
	await _talk(rules.over())
	board.open_pad(rules.over())


func _act(tale: Array[Dictionary]) -> void:
	acting = true
	await show.play(tale)
	acting = false


func _talk(when: String) -> void:
	for l: Array in LINES[when]:
		await board.say(l[0], l[1], l[2])


func _picked(row: String) -> void:
	resting = false
	if row == "fight.go_on":
		return
	board.veil_to = 1.0
	while board.veil < 1.0:
		await get_tree().process_frame
	if row == "fight.again":
		again.emit()
	else:
		left.emit(rules.over())


func press(what: String) -> void:
	if board.veil_to > 0.0:
		return
	if not board.press(what) and what == "back" and board.pad_kind == "":
		resting = true
		board.open_pad("rest")


func _unhandled_key_input(e: InputEvent) -> void:
	if not live or not e.pressed or e.echo:
		return
	var key: Key = e.physical_keycode if e.physical_keycode != KEY_NONE else e.keycode
	if KEYS.has(key):
		press(KEYS[key])


func _process(dt: float) -> void:
	if live:
		advance(minf(dt, 0.05) * (HURRY if acting and not resting and Input.is_physical_key_pressed(KEY_SPACE) else 1.0))


## Moves everything on. On a heavy blow the picture stands still for a moment while the figures go on.
func advance(dt: float) -> void:
	board.tick(dt)
	if resting:
		return
	if field.freeze > 0.0:
		field.freeze -= dt
		return
	show.beat.emit(dt)
	field.tick(dt)
