extends "res://interface/signs.gd"
## Everything written over a fight. What each crab means to do hangs over it, who acts when stands along the top, the orders in
## the lower right corner next to the car, and an order shows what it will do before it is given. An attack is chosen first and
## then laid on somebody. Each is asked when their turn comes, or, if the player prefers that, both before a turn begins.
## Places are counted in the 704 by 396 of signs.gd.
const Rules := preload("rules.gd")
const ROWS := Rules.ACTS               # two weapons, each on a plate of its own, and three small plates in one line
const LOADS_OF := ["plain", "pierce"]  # what the cannon can be loaded with, from left to right
const LOADS := {"big": "door", "small_0": "lid", "small_1": "ring", "small_2": "plank"}
const EDGE := 12                       # nothing comes nearer to the edge of the screen
const ASK := Vector2(502, 304)         # the plates with the orders, upper left corner
const WIDTH := 190                     # and how wide they are
const BAR := Vector2(188, 26)          # the car's slip, left of the face
const CUT_FOR := 0.46                  # seconds a face is up before a big shot
const EMBER := Color("ff9060")
const GREEN := Color("bfe0a0")
const ASH := Color("a39aa2")
const SPENT := Color("c2b8bf")          # what will not come any more
const LATER := Color("e6b394")          # what comes next turn
const DIM := Color(.50, .46, .52)
signal read                            # a line has been read to its end
signal ready_to_go                     # everybody who was asked has an order
signal clicked(what: String)           # turn, stamp or dead, for the ear
signal picked(row: String)             # from the pad: go on, again or leave
signal switched(together: bool)        # the player wants to be asked the other way
static var together := false            # both give their orders before a turn begins. yard.gd keeps it with the settings

var field
var rules: Rules
# What the reader has been told so far. show.gd lets it follow the picture.
var car := Rules.CAR
var shells := Rules.LOADED.duplicate()
var patches := Rules.PATCHES
var lives := {}
var jolt := 0.0                        # the car's slip shakes when the car is hit
var gained := 0.0
# Orders
var wanted: Array = []                 # who gives an order this time, in the order they act
var asking := ""                       # "mina", "cal", or nobody
var index := 0
var aiming := false                    # the weapon is chosen, now on whom
var load := "plain"                    # what the cannon would fire
var target := ""
var aims := {}                         # whom each weapon was laid on last
var last := {}                         # what each of them did the last time
var orders := {}
var base: Rules                        # the fight as it will be when the one who is asked gets to act
var early := {}                        # blows that fall before that, by crab
var early_gain := 0
var told := {}                         # what the order in hand would do: hits and next blows by crab, everybody's life, the car afterwards
var asked := 0.0                       # seconds since the question was put
var mark := 0.0                        # how clearly the ground shows where a weapon reaches
var up := 0.0                          # 0 the slips are below the edge, 1 they are there
# While it is acted out
var actor := ""
var row: Array = []                    # who acts when, as [who, turn], the one who is on first
var places := {}                       # where each of them stands along the top by now
var cover: Array = []                  # who keeps the shutters to. Until they act again
var signs := 0.0                       # how clearly the crabs' plans are there. They wait until no figure hangs over a crab
var cut := {}                          # a face and a shout across the sky
var pops: Array[Dictionary] = []       # figures that jump out of whoever is hit
# Words, and the pad for a rest and for the end
var line := {}
var typed := 0.0
var pad_kind := ""                     # "rest", "won" or "lost"
var pad_t := 0.0
var pad_index := 0
var began := false                      # the first of them is about to act
var veil := 1.0                        # 1 all dark
var veil_to := 0.0


func begin(over, now: Rules) -> void:
	field = over
	rules = now
	for f in rules.foes:
		lives[f.id] = f.life


## ---- called by show.gd

## Somebody's eyes and one short shout. Kept for the great moves; a cannon is an everyday weapon and does without.
func cut_in(who: String, key: String) -> void:
	cut = {"who": who, "key": key, "t": 0.0}


func acts(who: String) -> void:
	actor = who
	cover.erase(who)
	while row.size() > 1 and row[0][0] != who:
		row.pop_front()


## Two figures over the same thing stand side by side, or -10 and -10 would read as -110.
func pop(at: Vector3, harm: int, kind := "", rise := 0.0, wait := 0.0) -> void:
	pops = pops.filter(func(p: Dictionary) -> bool: return p.kind != "word" or field.over(p.at).distance_to(field.over(at)) > 200.0)   # a blow has more to say
	var near := pops.filter(func(p: Dictionary) -> bool: return p.kind != "word" and field.over(p.at).distance_to(field.over(at)) < 90.0)
	var taken := near.map(func(p: Dictionary) -> int: return p.place)
	var left: bool = not near.is_empty() and field.over(near[0].at).x > field.over(at).x + 4.0      # odd places are to the right, even ones to the left
	var free_ones := ([0, 2, 1, 4, 3, 6, 5] if left else [0, 1, 2, 3, 4, 5, 6]).filter(func(n: int) -> bool: return not n in taken)
	var place: int = 0 if free_ones.is_empty() else free_ones[0]
	pops.append({"at": at, "harm": harm, "kind": kind, "t": -wait, "key": "", "place": place, "rise": rise})


func word(at: Vector3, key: String) -> void:
	pops.append({"at": at, "harm": 0, "kind": "word", "t": 0.0, "key": key, "place": 0, "rise": 0.0})


func hurt(id: String, left: int) -> void:
	lives[id] = left


func car_now(left: int) -> void:
	if left < car:
		jolt = 1.0
	elif left > car:
		gained = 1.0
	car = left


func spend_shell(kind: String) -> void:
	shells[kind] -= 1


func spend_patch() -> void:
	patches -= 1


## Somebody in the car says something. Goes on when it has been read.
func say(who: String, key: String, mood := 0) -> void:
	line = {"who": who, "key": key, "mood": mood, "t": 0.0}
	typed = 0.0
	await read
	line = {}


## ---- orders

## Puts the question to one of them, or to both, one after the other. Goes on when all of them have their orders.
func ask(whom: Array) -> void:
	pops = pops.filter(func(p: Dictionary) -> bool: return p.kind != "word")   # they would hang over what comes next
	wanted = whom
	orders = {}
	actor = ""
	cover = _still(rules)
	if _turn_to(whom[0]):
		await ready_to_go
	asking = ""
	last.merge(orders, true)


## Asked beforehand, one has to know how things stand when their turn comes, so the fight is played on to there.
## False if it is over by then.
func _turn_to(who: String) -> bool:
	asked = 0.0
	aiming = false
	base = rules.copy()
	early = {}
	early_gain = 0
	while base.over().is_empty() and base.line[0] != who:
		for e: Dictionary in base.step(orders.get(base.line[0], {})):
			early_gain += int(e.get("gain", 0))
			if e.has("harm"):
				early[e.who] = e.harm
	if not base.over().is_empty():
		return false
	asking = who
	index = maxi(0, ROWS[who].find(last.get(who, {}).get("act", "shell")))
	while not bar(ROWS[who][index]).is_empty():     # somebody can always guard
		index = (index + 1) % ROWS[who].size()
	foresee()
	return true


## Whose guard is still good for something: a foe strikes before they act again.
func _still(from: Rules) -> Array:
	return from.cover.filter(func(id: String) -> bool:
		var n: int = from.line.find(id)
		return n < 0 or from.line.slice(0, n).any(func(who: String) -> bool: return not who in ["mina", "cal"]))


## While somebody is asked it counts how things stand when their turn comes.
func covered() -> bool:
	return not (cover if asking == "" else _still(base)).is_empty()


func bar(what: String) -> String:
	return base.bar(what)


func act() -> String:
	return "" if asking == "" else ROWS[asking][index]


## The order in hand as rules.gd wants it.
func order() -> Dictionary:
	var o := {"act": act()}
	if act() in Rules.WEAPONS:
		o.at = target
	if act() == "shell":
		o.load = load
	return o


## Works out the order in hand on a copy of the fight, so the reader sees exactly what will happen: to the car until the next
## of them is asked, and what each crab does with its next turn, as things stand.
func foresee() -> void:
	if base.shells[load] <= 0 and base.rounds() > 0:
		load = LOADS_OF.filter(func(l: String) -> bool: return base.shells[l] > 0)[0]
	if not aiming:
		_lay()
	told = {"hits": {}, "left": {}, "blows": early.duplicate(), "car": -1, "gain": 0}
	for h: Dictionary in (base.foresee(order()) if bar(act()).is_empty() else []):
		told.hits[h.at] = h
	var ahead: Rules = base.copy()
	for e: Dictionary in ahead.step(order()):
		told.gain += int(e.get("gain", 0))
	for f in ahead.foes:
		told.left[f.id] = f.life
	while true:
		var ended := not ahead.over().is_empty()
		if told.car < 0 and (ended or (ahead.turn > base.turn if wanted.size() > 1 else ROWS.has(ahead.line[0]))):
			told.car = ahead.car
		if ended or ahead.line[0] == asking:
			break
		for e: Dictionary in ahead.step():
			if e.has("harm") and not told.blows.has(e.who):
				told.blows[e.who] = e.harm


## Lays the weapon on whom it was laid on last, or else on somebody it can do something to, the big one first.
func _lay() -> void:
	var all := targets()
	all.reverse()
	all.sort_custom(func(a: String, b: String) -> bool: return a == aims.get(act(), "") or a == "big" and b != aims.get(act(), ""))
	for id: String in all:
		target = id
		if base.foresee(order()).any(func(h: Dictionary) -> bool: return h.harm > 0):
			return


## Whom the weapon in hand can be laid on, from left to right as they stand.
func targets() -> Array:
	var all := base.targets(act())
	all.sort_custom(func(a: String, b: String) -> bool: return field.SPOTS[a].x < field.SPOTS[b].x)
	return all


## A key as one of up, down, left, right, ok, back, same or a number. True if it meant something.
func press(what: String) -> bool:
	if pad_kind != "":
		return _press_pad(what)
	if not line.is_empty():
		if what == "ok":
			if typed < tr(line.key).length():
				typed = 999.0
			else:
				read.emit()
		return what == "ok"
	if asking == "":
		return false
	if what == "ok" and up < 1.0:      # still on its way in: that key was meant for what went before
		return true
	if aiming:
		match what:
			"left", "right":
				var all := targets()
				target = all[posmod(all.find(target) + (1 if what == "right" else -1), all.size())]
				clicked.emit("turn")
				foresee()
			"ok":
				_give(order())
			"back":
				aiming = false
			_:
				return false
		return true
	var plates: int = ROWS[asking].size() - 2          # the small ones, all in the last line
	match what:
		"up", "down":
			var row := posmod(mini(index, 2) + (1 if what == "down" else -1), 3)
			index = row
			clicked.emit("turn")
			foresee()
		"left", "right":
			var by := 1 if what == "right" else -1
			if index >= 2:
				index = 2 + posmod(index - 2 + by, plates)
			elif act() == "shell" and LOADS_OF.all(func(l: String) -> bool: return base.shells[l] > 0):
				load = LOADS_OF[posmod(LOADS_OF.find(load) + by, LOADS_OF.size())]
			else:
				return false
			clicked.emit("turn")
			foresee()
		"1", "2", "3", "4", "5":
			index = int(what) - 1
			clicked.emit("turn")
			foresee()
		"same":
			return _same()
		"back":
			var before := wanted.find(asking) - 1
			if before < 0:
				return false
			orders.erase(wanted[before])
			_turn_to(wanted[before])
		"ok":
			if not bar(act()).is_empty():
				asked = 0.13            # the plate gives a start, nothing more
				clicked.emit("dead")
			elif targets().size() > 1:
				aiming = true
				clicked.emit("turn")
			else:
				_give(order())
		_:
			return false
	return true


func _give(o: Dictionary) -> void:
	clicked.emit("stamp")
	aiming = false
	if o.has("at"):
		aims[o.act] = o.at
	orders[asking] = o
	var next := wanted.find(asking) + 1
	if next == wanted.size() or not _turn_to(wanted[next]):
		ready_to_go.emit()


## Whoever is asked does what they did last time. Stops at the first who cannot, or whose target is gone.
func _same() -> bool:
	if not last.has(asking):
		return false
	for who: String in wanted.slice(wanted.find(asking)):
		var o: Dictionary = last.get(who, {})
		if asking != who or o.is_empty() or not base.bar(o.act, o.get("load", "")).is_empty():
			break
		if o.has("at"):
			var there := base.targets(o.act).filter(func(id: String) -> bool: return id == o.at or o.act == "burst" and base.foe(id).rank == base.foe(o.at).rank)
			if there.is_empty():
				break
			o = o.duplicate()
			o.at = there[0]
		_give(o)
	return true


func open_pad(kind: String) -> void:
	pad_kind = kind
	pad_t = 0.0
	pad_index = 0


func pad_rows() -> Array:
	return ["fight.go_on", "fight.mode", "fight.again", "fight.leave"] if pad_kind == "rest" else ["fight.again", "fight.mode", "fight.leave"]


func _press_pad(what: String) -> bool:
	var rows := pad_rows()
	if rows[pad_index] == "fight.mode" and what in ["ok", "left", "right"]:
		together = not together
		switched.emit(together)
		clicked.emit("turn")
		return true
	match what:
		"up", "down":
			pad_index = posmod(pad_index + (1 if what == "down" else -1), rows.size())
			clicked.emit("turn")
		"back":
			if pad_kind != "rest":
				return false
			_close("fight.go_on")
		"ok":
			_close(rows[pad_index])
		_:
			return false
	return true


func _close(row: String) -> void:
	pad_kind = ""
	clicked.emit("stamp")
	picked.emit(row)


## ---- the clock

func tick(dt: float) -> void:
	clock += dt
	asked += dt
	pad_t += dt
	veil = move_toward(veil, veil_to, dt / .45)
	up = move_toward(up, 1.0 if asking != "" and pad_kind == "" else 0.0, dt / .12)
	var clear := pops.all(func(p: Dictionary) -> bool: return p.kind in ["word", "ours", "gain"])
	signs = move_toward(signs, 1.0 if clear and up > 0.0 else 0.0, dt / .12)
	_line_up(dt)
	jolt = move_toward(jolt, 0.0, dt / .35)
	_mark(dt)
	gained = move_toward(gained, 0.0, dt / .6)
	if not cut.is_empty():
		cut.t += dt
		if cut.t > CUT_FOR:
			cut = {}
	if not line.is_empty():
		line.t += dt
		typed += dt * (38.0 if TranslationServer.get_locale().begins_with("zh") else 70.0)
	for p in pops.duplicate():
		p.t += dt
		if p.t > (1.1 if p.kind == "word" else 0.85):
			pops.erase(p)
	queue_redraw()


## ---- drawing

func _draw() -> void:
	if field == null:
		return
	wipe()
	if asking != "":
		_intents()
	if not cut.is_empty():
		_cut()
	_figures()
	if line.is_empty() and began:
		_strip()
		_bar()
	if up > 0.0 and asking != "":
		_orders()
	_keys()
	if not line.is_empty():
		_line()
	if pad_kind != "":
		_pad()
	if veil > 0.0:
		on()
		draw_rect(Rect2(0, 0, WIDE, HIGH), Color(.05, .035, .09, veil))
	draw_set_transform(Vector2.ZERO)


## One may already choose while a crab still runs back to its place.
func at_home(id: String) -> bool:
	var c: Vector3 = field.crabs[id].position
	return Vector2(c.x, c.z).distance_to(field.SPOTS[id]) < 0.9


## Over a crab's back, wherever it is by now.
func top(id: String) -> Vector2:
	return field.over(field.crabs[id].sign_at())


## The same letters at two or three times the size, with an edge that holds against the bright ground.
func loud(text: String, at: Vector2, color: Color, a := 1.0, times := 2.0) -> void:
	var from := origin + at * P
	draw_set_transform(from, 0., Vector2(P, P) * times)
	for by in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		write(text, by, Color(NIGHT, a))
	write(text, Vector2.ZERO, Color(color, a))
	draw_set_transform(origin, 0., Vector2(P, P))


## What each of them is about to do, how much it can take, and what the order in hand does about it.
func _intents() -> void:
	var a := minf(up, signs)
	if a <= 0.0:
		return
	var all := rules.alive()
	all.sort_custom(func(x: String, y: String) -> bool: return field.crabs[x].position.z < field.crabs[y].position.z)
	for id: String in all:
		if not at_home(id):
			continue
		var plan := rules.plan(id)
		var hit: Dictionary = told.hits.get(id, {})
		var left: int = told.left[id]
		var falls := left <= 0 and not early.has(id)      # beaten, but only after it has had its turn
		var says := tr("fight.plan." + plan.act)
		var harm := "-" + str(told.blows.get(id, plan.harm) if plan.harm > 0 else plan.next)
		var across := ceilf(length(says) + 5.0 + length(harm)) + 13.0
		var tone := Color(1, 1, 1, a) if not falls else Color(.80, .76, .82, a)
		on(top(id) + Vector2(-across / 2.0 * P, -20.0 * P))
		box("name", Vector2.ZERO, Vector2(across, 18), tone)
		var x := write(says, Vector2(6, 3), Color(CREAM if not falls else SPENT, a))
		write(harm, Vector2(11 + x, 3), Color(SPENT if falls else EMBER if plan.harm > 0 else LATER, a))
		if falls:       # it will not come to that
			draw_rect(Rect2(3, 9, across - 6, 1), Color(SPENT, a))
		# What it can still take. The part that goes blinks
		var most: int = rules.foe(id).most
		var now: int = rules.foe(id).life
		var long := 14.0 + most / 4.0
		var from := floorf((across - long) / 2.0)
		draw_rect(Rect2(from, 17, long, 6), Color(NIGHT, a))
		draw_rect(Rect2(from + 1, 18, long - 2, 4), Color("43303c", a))
		if fmod(clock, .5) < .28:
			draw_rect(Rect2(from + 1, 18, roundf((long - 2) * now / most), 4), Color("f4d9a0", a))
		draw_rect(Rect2(from + 1, 18, roundf((long - 2) * left / most), 4), Color("d8553a", a))
		draw_rect(Rect2(from + 1, 18, roundf((long - 2) * left / most), 1), Color("f08a5c", a))
		if not hit.is_empty():
			var text := "-" + str(hit.harm) if hit.harm > 0 else tr("fight.blocked")
			var size_now := 2.0 if hit.harm > 0 else 1.0
			# Right on the one it is about: a figure floating free could belong to any of them
			var spot := Vector2(across / 2.0, 34.0)
			if id == "big":      # its sign hangs beside it, the figure stays on it
				spot = ((field.over(field.crabs.big.heart()) - origin) / P).round() + Vector2(0, 4)
			loud(text, spot + Vector2(-floorf(length(text) * size_now / 2.0), roundf(sin(clock * 4.0))), BRASS if hit.harm > 0 else CREAM, a, size_now)
		if aiming and id == target:
			_aim(across, a)


## Which one the weapon is laid on, and the keys that change it.
func _aim(across: float, a: float) -> void:
	lamp(Vector2(-16, 1 + roundf(sin(clock * 3.2))), .4, a)
	chip("A  ", Vector2(-36, 0), CREAM, false, a)
	chip("D  ", Vector2(across + 4, 0), CREAM, false, a)


## Shows on the ground where the weapon in hand reaches: a slice of the pan, or a ring around one of them.
func _mark(dt: float) -> void:
	var on_now: bool = asking != "" and pad_kind == "" and not told.hits.is_empty()
	mark = move_toward(mark, 1.0 if on_now else 0.0, dt / .12)
	field.crust.set_shader_parameter("mark", mark * (1.0 if aiming else .62))
	if not on_now:
		return
	var hit: Array = told.hits.keys().map(func(id: String) -> Vector3: return Vector3(field.SPOTS[id].x, 0, field.SPOTS[id].y))
	if act() == "shell":
		field.crust.set_shader_parameter("ring", Vector3(hit[0].x, hit[0].z, 2.3 if target == "big" else 1.35))
		field.crust.set_shader_parameter("fan", Vector4.ZERO)
		return
	var from: Vector2 = field.CAR + Vector2(-3.0, 0.4)
	var low := 9.0
	var high := -9.0
	var far := 0.0
	for p: Vector3 in hit:      # from the first to the last of them, and a little over
		var way := Vector2(p.x, p.z) - from
		var half := atan(1.5 / way.length())
		var turn := atan2(way.y, -way.x)
		low = minf(low, turn - half)
		high = maxf(high, turn + half)
		far = maxf(far, way.length() + 1.4)
	field.crust.set_shader_parameter("ring", Vector3.ZERO)
	field.crust.set_shader_parameter("fan", Vector4(from.x, from.y, (low + high) / 2.0, maxf((high - low) / 2.0, .14)))
	field.crust.set_shader_parameter("fan_far", far)


## Everybody who has yet to act in this turn and the next moves up along the top as those before them are done.
func _line_up(dt: float) -> void:
	var x := 0.0
	var turn := 0
	var here := {}
	for e: Array in row:
		if lives.get(e[0], 1) <= 0:
			continue
		if e[1] != turn:
			turn = e[1]
			x += 5.0 if x > 0.0 else 0.0
			here["%d" % turn] = x
			x += ceilf(length(tr("fight.turn").format({"n": turn}))) + 12.0 + 6.0
		here["%s %d" % e] = x
		x += 29.0
	for key: String in here:
		var to: float = here[key]
		var from: float = places.get(key, to + 24.0 if not places.is_empty() else to)
		here[key] = to if absf(to - from) < .5 else lerpf(from, to, 1.0 - exp(-dt * 20.0))
	places = here


## Who acts when, along the top: the one who is on in a bright frame, then this turn, then the next one a little darker.
## Whoever will not get to it is struck out.
func _strip() -> void:
	on(Vector2(12, 9) * P)
	var on_now := actor if asking == "" else asking
	for key: String in places:
		var x := roundf(places[key])
		var who := key.get_slice(" ", 0)
		var turn := key.get_slice(" ", 1).to_int()
		if not " " in key:
			plate(tr("fight.turn").format({"n": key}), Vector2(x, 5), Color.WHITE if key.to_int() == row[0][1] else Color(.80, .77, .84))
			continue
		var now: bool = who == on_now and turn == row[0][1]
		var y := -2.0 if now else 0.0
		var gone: bool = asking != "" and told.left.get(who, 1) <= 0 and not (early.has(who) and turn == row[0][1])
		piece("mini_" + ("crab_" + LOADS[who] if LOADS.has(who) else who), Vector2(x, y), DIM if gone else Color.WHITE if turn == row[0][1] else Color(.74, .70, .77))
		if now:
			for edge in [Rect2(x, y, 26, 1), Rect2(x, y + 25, 26, 1), Rect2(x, y, 1, 26), Rect2(x + 25, y, 1, 26)]:
				draw_rect(edge, BRASS)
			shine(Vector2(x + 13, y + 13), 62.0, .22)
		if gone:
			for i in 14:
				draw_rect(Rect2(x + 6 + i, y + 6 + i, 2, 1), EMBER)
				draw_rect(Rect2(x + 19 - i, y + 6 + i, 2, 1), EMBER)


## The car in one line: what its plating can still take, and what will be left of it.
func _bar() -> void:
	var shake := Vector2(roundf(sin(clock * 90.0) * 3.0 * jolt), roundf(cos(clock * 77.0) * 2.0 * jolt))
	on((Vector2(ASK.x - 62.0 - BAR.x, HIGH - 10.0 - BAR.y) + shake) * P)
	box("slip", Vector2.ZERO, BAR)
	write(tr("fight.car"), Vector2(9, 6), INK)
	var after: int = clampi(told.car, 0, Rules.CAR) if asking != "" else car
	var mended: int = told.gain + early_gain if asking != "" else 0
	if covered():
		plate(tr("fight.covered"), Vector2(BAR.x - 12.0 - ceilf(length(tr("fight.covered"))), -21), Color.WHITE, GREEN)
	var blink := fmod(clock, .7) < .42
	var wide := func(n: int) -> float: return roundf(62.0 * n / Rules.CAR)
	draw_rect(Rect2(50, 9, 64, 8), NIGHT)
	draw_rect(Rect2(51, 10, 62, 6), Color("43303c"))
	if car + mended > after and blink:       # goes when they strike
		draw_rect(Rect2(51, 10, wide.call(car + mended), 6), Color("e2703a"))
	if after > car or gained > 0.0:
		draw_rect(Rect2(51, 10, wide.call(maxi(after, car)), 6), GREEN if blink or gained > 0.0 else Color("5fa79f"))
	var sure := mini(after, car) if gained <= 0.0 else car - Rules.MEND
	draw_rect(Rect2(51, 10, wide.call(sure), 6), Color("5fa79f"))
	draw_rect(Rect2(51, 10, wide.call(sure), 1), Color("93cfc3"))
	var x := 120.0 + write(str(car), Vector2(120, 6), INK if jolt <= 0.0 else RED)
	if after != car:
		write("→" + str(after), Vector2(x + 1, 6), RED if after < car else Color("4c7a3c"))
	else:
		write(" / " + str(Rules.CAR), Vector2(x, 6), INK)


## What the one whose turn it is can do: a plate for each weapon with whom it reaches and what is left to fire, under the cannon
## what it can be loaded with, and the rest in one line. Over them, in one sentence, what the order in hand is good for.
func _orders() -> void:
	on((ASK + Vector2(roundf((1.0 - out(up)) * 36.0), 0)) * P)
	var a := up
	var who := asking
	var worried: bool = car * 3 <= Rules.CAR or told.car * 4 <= Rules.CAR
	piece("face_%s_%d" % [who, 2 if worried else 0], Vector2(-54, 34), Color(1, 1, 1, a))
	for edge in [Rect2(-54, 34, 48, 1), Rect2(-54, 81, 48, 1), Rect2(-54, 34, 1, 48), Rect2(-7, 34, 1, 48)]:
		draw_rect(edge, Color(BRASS, a))
	if orders.has("mina"):      # asked beforehand: what she is going to do before him
		piece("mini_mina", Vector2(-54, 5), Color(1, 1, 1, a))
		var hers := tr("fight.load." + orders.mina.load if orders.mina.act == "shell" else "fight." + orders.mina.act)
		plate(hers, Vector2(-70.0 - ceilf(length(hers)), 9), Color(1, 1, 1, a), SPENT)
	_weapon(0, 0.0, "one", str(base.rounds()), a)
	for i in LOADS_OF.size():
		var kind: String = LOADS_OF[i]
		var some: int = base.shells[kind]
		var free := bar("shell") == ""
		var lit: bool = kind == load and some > 0 and free
		var at := Vector2(10 + i * 91, 19)
		box("ask_lit" if lit and index == 0 else "name", at, Vector2(89, 18), Color(1, 1, 1, a) if lit or index == 0 else Color(.80, .78, .84, a))
		piece("shell" if some > 0 and free else "shell_out", at + Vector2(4, 1), Color(1, 1, 1, a))
		write(tr("fight.load." + kind), at + Vector2(17, 3), Color(CREAM if lit else SPENT if some > 0 and free else Color("7d7079"), a), 56.0)
		var many := str(some)
		write(many, at + Vector2(83 - ceilf(length(many)), 3), Color(CREAM if lit else SPENT if some > 0 and free else Color("7d7079"), a))
	_weapon(1, 38.0, "fan", tr("fight.endless"), a)
	for i in ROWS[who].size() - 2:
		var what: String = ROWS[who][i + 2]
		var lit: bool = i + 2 == index
		var shut: bool = bar(what) != ""
		var says := tr("fight." + what) + (" %d" % base.patches if what == "mend" else "")
		var at := Vector2(i * 64 + _start(lit and shut), 57)
		box("ask_lit" if lit else "name", at, Vector2(62, 18), Color(1, 1, 1, a) if not (lit and shut) else Color(.72, .66, .68, a))
		overflow = overflow or length(says) > 58.0
		write(says, at + Vector2(floorf((63.0 - length(says)) / 2.0), 3), Color(Color("7d7079") if shut else CREAM if lit else SPENT, a))
		if lit and not shut:
			shine(at + Vector2(31, 9), 70.0, .16 * a)
	var words := _good_for()
	var long := ceilf(length(words)) + 16.0
	overflow = overflow or long > WIDTH + 54.0
	box("slip", Vector2(WIDTH - long, -27), Vector2(long, 20), Color(1, 1, 1, a))
	write(words, Vector2(WIDTH - long + 8.0, -23), Color(INK if bar(act()) == "" else RED, a))


func _start(yes: bool) -> float:
	return roundf(sin(asked * 60.0) * 2.0) if yes and asked > .13 and asked < .35 else 0.0


func _weapon(i: int, y: float, reach: String, left: String, a: float) -> void:
	var what: String = ROWS[asking][i]
	var shut: String = bar(what)
	var lit: bool = i == index
	var at := Vector2((-4.0 if lit else 0.0) + _start(lit and shut != ""), y)
	box("ask_lit" if lit else "name", at, Vector2(WIDTH + (4 if lit else 0), 18), Color(1, 1, 1, a) if shut == "" or not lit else Color(.72, .66, .68, a))
	if lit and shut == "":
		lamp(at + Vector2(4, 2), .22, a)
	elif lit:
		piece("lamp_small", at + Vector2(4, 2), Color(.42, .38, .42, a))
	var tone := Color(Color("7d7079") if shut != "" else CREAM if lit else SPENT, a)
	overflow = overflow or length(tr("fight." + what)) > 65.0
	write(tr("fight." + what), Vector2(18, y + 3), tone)
	for n in 9:      # the nine places before the car, the car to the right of them
		var there: bool = n in ([4] if reach == "one" else [0, 3, 6, 4])
		draw_rect(Rect2(Vector2(86, y + 3) + Vector2(n % 3, n / 3) * 4.0, Vector2(3, 3)), Color((BRASS if lit and shut == "" else Color("cdb48a")) if there else Color(1, 1, 1, .13), a if there else .13 * a))
	write(tr("fight.reach." + reach), Vector2(102, y + 3), tone)
	if shut == "used":      # the other one has it this turn
		left = tr("fight.name." + base.used[what])
	write(left, Vector2(WIDTH - 8 - ceilf(length(left)), y + 3), Color(BRASS, a) if shut == "used" else tone)


func _good_for() -> String:
	var doing := act()
	if bar(doing) != "":
		return tr("fight.bar." + bar(doing))
	if doing in Rules.WEAPONS:
		var part: String = told.hits[target].part
		return tr("fight.tell.%s.%s" % [load if doing == "shell" else doing, part if part != "" else "small"])
	if doing == "swerve" and not (base.alive().has("big") and base.open):
		return tr("fight.tell.swerve.idle")
	return tr("fight.tell." + doing).format({"n": told.gain, "who": tr("fight.name." + asking)})


## The keys in the lower left corner, only those that do something now, in as many lines as they need.
func _keys() -> void:
	if pad_kind != "" or not line.is_empty() or veil > .5:
		return
	on()
	var all: Array = []
	if aiming:
		all = ["fight.key.aim" if act() == "shell" else "fight.key.sweep", "fight.key.give", "fight.key.return"]
	elif asking != "":
		all.append("fight.key.choose")
		if act() == "shell":
			all.append("fight.key.load")
		elif index >= 2:
			all.append("fight.key.side")
		all.append("fight.key.next" if targets().size() > 1 else "fight.key.give")
		if last.has(asking):
			all.append("fight.key.same" if wanted.size() > 1 else "fight.key.same.one")
		all.append("fight.key.back" if wanted.find(asking) > 0 else "fight.key.rest")
	elif actor != "" and rules.turn <= 3:      # by then one knows
		all.append("fight.key.hurry")
	var rows: Array = [[]]
	var x := float(EDGE)
	var room := ASK.x - 62.0 - BAR.x - 8.0
	for k: String in all:
		var long := chip_length(tr(k)) + 10.0
		if x + long > room and not rows[-1].is_empty():
			rows.append([])
			x = EDGE
		rows[-1].append([k, x])
		x += long
		overflow = overflow or x > room + 10.0
	for i in rows.size():
		for k: Array in rows[i]:
			chip(tr(k[0]), Vector2(k[1], HIGH - 21 - (rows.size() - 1 - i) * 21), CREAM, true)


## A band across the sky in the line of the barrel: the eyes on the right, the shout before them.
func _cut() -> void:
	on()
	var t: float = cut.t
	var open := out(t / .07) * (1.0 - clampf((t - CUT_FOR + .09) / .09, 0.0, 1.0))
	var half := roundf(35.0 * open)
	if half < 1.0:
		return
	var face := pic("cut_" + cut.who)
	var from := 470.0 + roundf((1.0 - out(t / .12)) * 90.0 - t * 26.0)
	for i in WIDE / 16:
		var x := i * 16
		var mid := 104.0 - i
		draw_rect(Rect2(x, mid - half - 2, 16, half * 2 + 4), NIGHT)
		draw_rect(Rect2(x, mid - half, 16, half * 2), Color("2c1a34").lerp(Color("6a2c38"), clampf(floorf((i - 14) / 5.0) / 4.0, 0.0, 1.0)))
		for n in 7:       # what flies past
			var h := fposmod(sin(n * 41.7 + 3.0) * 917.3, 1.0)
			var lane := roundf((h * 2.0 - 1.0) * 33.0)
			var run := fposmod(x / 704.0 + t * (2.2 + 2.0 * h) + h * 3.0, 1.0)
			if run < .16 + .22 * h and absf(lane) < half - 1.0:
				draw_rect(Rect2(x, mid + lane, 16, 1 + n % 2), [Color("8c3b3a"), Color("e2703a"), BRASS][n % 3])
		draw_rect(Rect2(x, mid - half, 16, 1), BRASS)
		draw_rect(Rect2(x, mid + half - 1, 16, 1), BRASS)
	for i in WIDE / 16:   # the face over it, cut off along the band
		var x := i * 16.0
		var mid := 104.0 - i
		var part := Rect2(x - from, 47.0 - half, 16.0, half * 2.0 - 2.0)
		var seen := part.intersection(Rect2(Vector2.ZERO, face.get_size()))
		if seen.has_area():
			draw_texture_rect_region(face, Rect2(Vector2(from + seen.position.x, mid - half + 1.0 + seen.position.y - part.position.y), seen.size), seen)
	if half > 20.0:
		var text := tr(cut.key)
		loud(text, Vector2(floorf(440.0 - length(text) * 3.0 - 16.0 + (1.0 - out(t / .10)) * 60.0), 66.0), CREAM, 1.0, 4.0 if t < .05 else 3.0)


## Figures jump out of whoever was hit, hang for a moment and shrink away, always in whole pixels.
func _figures() -> void:
	for p in pops:
		var t: float = p.t
		if t < 0.0:
			continue
		var at: Vector2 = field.over(p.at + Vector3(0, p.rise * out((t + .10) / .42), 0))
		var left := (1.1 if p.kind == "word" else 0.85) - t
		var hop := out_back(t / .22) * (26.0 if p.kind != "word" else 6.0) + t * 7.0
		var place := at + Vector2(ceilf(p.place / 2.0) * (44.0 if p.place % 2 else -44.0), -roundf(hop)) * P
		on(Vector2(place.x, maxf(place.y, 58.0 * P)))      # never over those who come next
		if p.kind == "word":
			var says := tr(p.key)
			plate(says, Vector2(-floorf(length(says) / 2.0) - 6.0, 0), Color(1, 1, 1, minf(1.0, left / .12)), BRASS)
			continue
		if p.kind == "blunt" and p.harm == 0:
			var none := tr("fight.blocked")
			loud(none, Vector2(-length(none), -8) if left > .06 else Vector2(-length(none) / 2.0, -4), ASH.lightened(.35), 1.0, 2.0 if left > .06 else 1.0)
			continue
		var text := ("+" if p.kind == "gain" else "-") + str(p.harm)
		var color: Color = {"strong": Color("ffd75e"), "heavy": Color("ffd75e"), "pierced": Color("ffd75e"), "ours": EMBER, "gain": GREEN, "blunt": Color("d9d3dc")}.get(p.kind, CREAM)
		var times := 3.0 if p.kind in ["strong", "heavy", "pierced"] else 2.0
		if t < .07:
			times += 1.0
			color = Color.WHITE
		elif left < .10:
			times = maxf(1.0, times - (2.0 if left < .05 else 1.0))
		loud(text, Vector2(-floorf(length(text) * times / 2.0), -6.0 * times), color, 1.0, times)
		if left > .10 and p.kind in ["strong", "pierced", "blunt"]:
			var says := tr({"strong": "fight.through", "pierced": "fight.pierced", "blunt": "fight.on_door"}[p.kind])
			outlined(says, Vector2(-floorf(length(says) / 2.0), 14.0 if p.kind == "blunt" else 20.0), CREAM)


## Somebody in the car speaks. The same slip as in town.
func _line() -> void:
	var text := tr(line.key)
	var run := fit(text, 306.0, 120.0)
	var said := lines(text, run)
	overflow = overflow or said.get_line_count() > 3
	var size_now := Vector2(maxf(ceilf(said.get_size().x), 110.0) + 74.0, maxf(56.0, LINE * said.get_line_count() + 16.0))
	# Under the car, where the flat is empty. Over it the slip would hide the big crab's claw
	var head: Vector2 = field.over(field.car.position)
	var place := grid(Vector2(clampf(head.x - size_now.x * P * .62, 24.0, 1256.0 - size_now.x * P), head.y + 34.0 * P))
	var a := out(line.t / .14)
	var tone := Color(1, 1, 1, a)
	on(place + Vector2(0, (1.0 - a) * 12.0))
	box("slip", Vector2.ZERO, size_now, tone)
	draw_set_transform(origin + Vector2(roundf(clampf((head.x - origin.x) / P, 24.0, size_now.x - 24.0)) - 6.0, 2.0) * P, 0.0, Vector2(P, -P))      # its tail points up at them
	piece("slip_tail", Vector2.ZERO, tone)
	draw_set_transform(origin, 0.0, Vector2(P, P))
	piece("face_%s_%d" % [line.who, line.mood], Vector2(4, floorf((size_now.y - 48.0) / 2.0)), tone)
	plate(tr("fight.name." + line.who), Vector2(56, -13), tone)
	flow(text, Vector2(62, floorf((size_now.y - LINE * said.get_line_count()) / 2.0) + 3.0), run, Color(INK, a), 3, int(typed))
	if typed >= text.length():
		lamp(Vector2(size_now.x - 14.0, size_now.y - 13.0 + roundf(sin(clock * 3.2))), .3)


## A rest in between, and how it came out.
func _pad() -> void:
	on()
	draw_rect(Rect2(0, 0, WIDE, HIGH), Color(.05, .035, .09, .5 * minf(1.0, pad_t / .2)))
	var ended := pad_kind != "rest"
	var rows := pad_rows()
	var facts: Array = []
	if ended:
		facts = [["fight.took", str(rules.turn)], ["fight.fired", str(Rules.ROOM - rules.rounds())], ["fight.car_left", "%d/%d" % [car, Rules.CAR]]]
	var top_y := 26.0 + facts.size() * 19.0 + (8.0 if ended else 0.0)
	var paper := Vector2(214, top_y + rows.size() * 21.0 + 16.0)
	on(Vector2((WIDE - paper.x) / 2.0, floorf((HIGH - paper.y) / 2.0) - 14.0) * P - Vector2(0, (1.0 - out_back(pad_t / .28)) * 220.0))
	box("pad", Vector2.ZERO, paper)
	var name := tr("fight.pad." + pad_kind)
	plate(name, Vector2(floorf((paper.x - length(name) - 12.0) / 2.0), -9))
	for i in facts.size():
		var y := 24.0 + i * 19.0
		write(tr(facts[i][0]), Vector2(26, y), FADED, 110.0)
		write(facts[i][1], Vector2(paper.x - 28.0 - ceilf(length(facts[i][1])), y), INK)
		for n in range(26, int(paper.x) - 27, 4):
			draw_rect(Rect2(n, y + 15, 2, 1), PAPER_LINE)
	for i in rows.size():
		var y := top_y + i * 21.0
		if i == pad_index:
			lamp(Vector2(20, y + 1), .16)
			box("ask_lit", Vector2(36, y), Vector2(paper.x - 56.0, 18))
		write(tr(rows[i]) + (tr("fight.mode.all" if together else "fight.mode.each") if rows[i] == "fight.mode" else ""), Vector2(44, y + 3), CREAM if i == pad_index else INK, 136.0)
	if pad_kind == "rest" and together != (wanted.size() > 1):      # the turn that has begun is finished as it began
		outlined(tr("fight.mode.from"), Vector2(floorf((paper.x - length(tr("fight.mode.from"))) / 2.0), paper.y + 6.0))


const PAPER_LINE := Color("c9ab7c")
