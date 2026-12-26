extends RefCounted
## Parts 8 and 9, in town: sharing out what is left of the water, the table by the bunk, and Mack in the morning.
const Table = preload("table.gd")
const TAP := Vector2(-0.08, 6.35)       # where one stands with a bucket under the tap
## Who comes, what they bring, how long the tap runs until it is full, and what they do afterwards
const SHARES := [["clara", "wait", 2.1, "go"], ["burt", "stand", 2.9, "stand"], ["toby", "ask", 0.75, "carry"]]
var o                                  # opening.gd
var n                                  # night.gd
var stream := 0.0


func _init(opening) -> void:
	o = opening


func _people() -> void:
	o.words.where = {"cal": o._head, "finn": func() -> Vector3: return n.finn.position + Vector3(0, 2.35, 0), "nora": o._over(n.nora), "driver": o._over(n.older), "mate": o._over(n.younger), "mack": o._over(n.mack_man)}
	for i in 3:
		o.words.where[SHARES[i][0]] = o._over(n.folks[i])


func water() -> void:
	n = o.place
	_people()
	o.sim.person = Vector2(0.72, 5.72)     # beside the tap, with a hand on it
	n.cal.facing = -1
	n.finn.facing = -1
	var tank: float = o.water
	await o.veil(0.0, 1.2)
	await o.rest(0.5)
	await o.say("finn", "bang")
	await o.say("finn", "line")
	for i in 3:
		await _share(i, lerpf(0.42, 0.80, clampf(tank / 100.0, 0.0, 1.0)), tank)
	await o.rest(0.3)
	await _bowls()
	await o.veil(1.0, 0.9)


func _stroll(f, to: Vector2, seconds: float) -> void:
	var a := Vector2(f.position.x, f.position.z)
	await o.glide(seconds, func(u: float) -> void:
		var p := a.lerp(to, u)
		f.position = Vector3(p.x, n.ground_at(p), p.y)
		f.hop = absf(sin(u * seconds * 7.0)) * 0.05)
	f.hop = 0.0


func _step_aside(f, to: Vector2, seconds: float, then: String) -> void:
	await _stroll(f, to, seconds)
	f.pose(then, false)


## Hold to pour, let go at the chalk line. Two buckets are filled one after the other, a tin cup is full before one has thought of it.
func _share(i: int, line: float, tank: float) -> void:
	var who: String = SHARES[i][0]
	var f = n.folks[i]
	await _stroll(f, TAP, 0.9)
	if who == "toby":
		await o.say("toby", "cup")
	var p := {"fill": 0.0, "line": line if who != "toby" else 0.80, "was": 0.86 if who != "toby" else -1.0, "cup": who == "toby", "at": f.position}
	o.words.pour = p
	o.words.hint(["open.hint.pour"], 0.4 if i == 0 else 3.0, func() -> Vector3: return Vector3(-0.6, n.ROAD + 3.0, TAP.y))
	n.pour_to = Vector3(TAP.x - 0.30, n.ROAD + (0.62 if who != "toby" else 1.25), TAP.y + 0.05)
	var quiet := 0.0
	var nagged := false
	var spilt := 0.0
	while true:
		var dt: float = await o.beat
		var open: bool = o.brake
		stream = move_toward(stream, 1.0 if open else 0.0, dt * 9.0)
		n.pouring = stream
		quiet = 0.0 if open else quiet + dt
		if open:
			o.words.still = 0.0
			p.fill += dt / float(SHARES[i][2])
		if p.fill > 1.0:
			p.fill = 1.0
			spilt += dt
			if randf() < dt * 20.0:
				n.fx_drop(Vector3(TAP.x - 0.3, n.ROAD + 0.1, TAP.y + 0.1))
		if p.fill >= p.line - 0.07 and quiet > 0.40:
			break
		if p.fill > 0.02 and quiet > 1.8 and not nagged:
			nagged = true
			o.call_out(who if who != "toby" else "finn", "more", 0, 0.8)
	stream = 0.0
	n.pouring = 0.0
	o.words.hint([])
	o.hear("click", -10.0, TAP)
	await o.rest(0.25)
	var over: bool = p.fill > p.line + 0.10
	o.words.pour = null
	match who:
		"clara":
			await o.say("clara", "over" if over else "plenty" if tank >= 80.0 else "less")
		"burt":
			f.pose("thank", false)
			await o.say("burt", "neighbour")
		"toby":
			await o.say("toby", "spilt" if spilt > 0.0 or over else "thanks")
			await o.rest(1.6)      # so much for one cup
	f.pose(SHARES[i][3], who == "clara")
	_step_aside(f, [Vector2(8.6, 6.3), Vector2(3.55, 7.75), Vector2(5.35, 7.15)][i], 2.4 if i == 0 else 1.7, SHARES[i][1] if i == 0 else SHARES[i][3])
	await o.rest(0.35)


## Two bowls with a blue rim, as every time the water comes.
func _bowls() -> void:
	var nora = n.nora
	nora.show()
	nora.pose("bowls", false)
	nora.position = Vector3(8.6, n.ground_at(Vector2(8.6, 4.7)), 4.7)
	await _stroll(nora, Vector2(5.45, 5.05), 1.9)
	await o.say("nora", "bowls", 1)
	n.bowls.show()
	nora.pose("look", false)
	await o.rest(0.2)
	n.older.pose("eat", false)
	n.younger.pose("slurp", true)
	n.bowls.hide()
	await o.say("mate", "no_onion")
	await o.say("driver", "remembers")
	await o.say("finn", "who_shot")
	await o.say("cal", "white_cars")
	await o.rest(0.5)
	await o.say("nora", "in_pot", 1)
	await o.rest(1.3)


## The bunk. The box, the picture of a sea, and the lamp to put out. Then one hears it.
func bed() -> void:
	var t := Table.new()
	o.add_child(t)
	o.move_child(t, o.words.get_index())
	o.table = t
	o.words.where = {}
	await o.veil(0.0, 1.0)
	var seen := {}
	o.words.hint(["open.hint.other", "open.hint.see"], 0.6)
	while true:
		o.words.mark = t.mark()
		o.pressed = ""
		await o.beat
		if o.pressed in ["left", "right"]:
			t.at = posmod(t.at + (1 if o.pressed == "right" else -1), t.THINGS.size())
			o.hear("click", -20.0, Vector2.ZERO)
		elif o.pressed in ["use", "ok"]:
			var what: String = t.thing()
			if what == "lamp":
				if seen.size() < 2 and not seen.has("lamp"):
					seen["lamp"] = true
					o.words.mark = Vector2.INF
					await o.say("cal", "lamp_yet")
					continue
				break
			seen[what] = true
			o.words.mark = Vector2.INF
			if what == "box":
				for i in 3:
					o.hear("coin", -9.0, Vector2.ZERO)
					await o.rest(0.22)
			await o.say("cal", what)
	o.words.hint([])
	o.words.mark = Vector2.INF
	o.hear("click", -10.0, Vector2.ZERO)
	await o.glide(0.35, func(u: float) -> void: t.lit = 1.0 - u)
	await o.rest(1.6)
	# Something runs under the ground
	await o.glide(1.6, func(u: float) -> void:
		t.hum = u
		o.place.rumble = u)
	await o.rest(0.9)
	# It is the same beat: whenever it swells down there, the pump by the wall chokes
	for i in 2:
		await o.glide(0.7, func(u: float) -> void:
			t.hum = 1.0 - 0.75 * u
			o.place.rumble = t.hum)
		await o.glide(0.35, func(u: float) -> void:
			t.hum = 0.25 + 0.75 * u
			o.place.rumble = t.hum)
		o.hear("cough", -5.0, Vector2.ZERO)
		await o.rest(0.55)
	await o.rest(0.5)
	await o.say("cal", "below")
	await o.rest(1.0)
	o.along(1.4, func(u: float) -> void: o.place.rumble = 1.0 - u)
	await o.veil(1.0, 1.2)
	o.table = null
	t.queue_free()


## Mack under the truck. He knows more than he says.
func morning() -> void:
	n = o.place
	n.morning()
	_people()
	o.sim.person = Vector2(4.6, 7.1)
	n.cal.facing = -1
	var mack = n.mack_man
	await o.veil(0.0, 1.0)
	o.mode = "walk"
	o.along(20.0, func(u: float) -> void:
		if mack.now == "under" and fmod(u * 20.0, 2.6) < 0.05:
			o.hear("tool", -12.0, Vector2(-0.1, 7.3)))
	o.words.hint(["open.hint.talk"], 0.6, func() -> Vector3: return mack.position + Vector3(0.3, 1.2, 0))
	o.pressed = ""
	while true:
		await o.beat
		var near: bool = o.sim.person.distance_to(Vector2(mack.position.x, mack.position.z)) < 2.1
		o.words.still = maxf(o.words.still, 0.7) if near else 0.0
		if near and o.pressed == "use":
			break
		o.pressed = ""
	o.words.hint([])
	o.mode = ""
	o.sim.stop_on_foot()
	n.cal.facing = -1
	mack.pose("ground", true)
	await o.say("mack", "clutch_gone")
	await o.say("cal", "me")
	await o.say("mack", "came_back", 1)
	mack.pose("rag", true)
	await o.say("mack", "motor")
	await o.say("cal", "white_too")
	mack.pose("still", false)             # looks towards the gap in the wall. Nothing moves
	n.hush = 1.0
	await o.rest(1.7)
	await o.say("mack", "never_mind")
	await o.say("cal", "know_them")
	await o.rest(1.3)                     # no answer is one too
	await o.say("cal", "i_will")
	await o.rest(0.5)
	n.hush = 0.0
	mack.pose("rag", true)
	await o.say("mack", "go_round")
	mack.pose("throw", true)
	var a: Vector3 = mack.position + Vector3(0.75, 1.75, 0.1)
	var b: Vector3 = n.cal.position + Vector3(-0.25, 1.35, 0.1)
	await o.glide(0.55, func(u: float) -> void: n.keys = a.lerp(b, u) + Vector3(0, sin(u * PI) * 1.1, 0))
	n.keys = Vector3.INF
	o.hear("chain", -10.0, o.sim.person)
	await o.say("mack", "keys")
	mack.pose("rag", true)
	o.mode = "walk"
	o.words.hint(["open.hint.board"], 0.0, func() -> Vector3: return Vector3(-0.2, 3.9, -0.2))
	o.pressed = ""
	while true:
		await o.beat
		var near: bool = o.sim.near()
		o.words.still = 9.0 if near else 0.0
		if near and o.pressed == "use":
			break
		o.pressed = ""
	o.words.hint([])
	o.mode = ""
	o.hear("shut", -8.0, o.sim.person)
	n.cal.hide()
	await o.rest(0.4)
	o.hear("rev", -8.0, o.sim.person)
	await o.rest(0.6)
	await o.veil(1.0, 0.8)
