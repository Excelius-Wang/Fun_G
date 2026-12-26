extends RefCounted
## Part 1, on the sea wall, and the name of the game after part 7. The first thing taught is walking, the second is talking,
## and Nora says in passing what the whole opening is about: look back at my lamp.
var o                                  # opening.gd


func _init(opening) -> void:
	o = opening


func wall() -> void:
	var w = o.place
	var c = w.cal
	var from: Vector2 = w.plan.spot
	o.sim.person = from
	c.facing = 1
	w.nora.play("look_lamp")                # one hand at her brow, the lamp in the other
	o.words.where = {"cal": o._head, "nora": o._over(w.nora), "toby": o._over(w.toby)}
	o.words.under = true                    # the ship and the dust are above them
	# The dust comes nearer all the time, and a little faster when he does
	o.tide = func(dt: float) -> void:
		w.front = move_toward(w.front, w_goal, dt * w_pace)
		if w.birds and w.front > 5.2:          # with the dust that close no bird sits down again
			w.birds.startle(Vector3(0, 1, -2.6), 40.0)
	w_goal = -2.5                           # it is at -12.8 to begin with, and there is nothing of it to be missed on the way
	w_pace = 0.85
	_goes_first(w)
	o.mode = "walk"
	o.words.hint(["open.hint.walk"], 1.4, o._feet)
	await o.until(func() -> bool: return o.sim.person.distance_to(from) > 1.2)
	o.words.hint([])
	await o.until(func() -> bool: return o.sim.person.x > -3.4)
	o.call_out("toby", "dry", 0, 1.8)
	w.toby.play("dry")
	w_goal = 0.5
	w_pace = 1.1
	await o.until(func() -> bool: return o.sim.person.x > 0.6)
	# She hangs it up as he comes: that is what she does every time somebody is late
	w.nora.play("hang")
	o.hear("chain", -12.0, Vector2(7.0, -2.0))
	await o.rest(w.nora.long("hook"))
	w.nora.push(w.hung, 0.9)
	o.hear("loose", -14.0, Vector2(7.0, -2.0))
	o.along(1.1, func(u: float) -> void: w.burning = o.soft(u))
	o.words.hint(["open.hint.talk"], 0.5, o._over(w.nora))
	o.pressed = ""
	while true:
		await o.beat
		var near: bool = o.sim.person.x > 4.3
		o.words.still = maxf(o.words.still, 0.6) if near else 0.0
		if near and o.pressed == "use":
			break
		o.pressed = ""
	o.words.hint([])
	o.sim.stop_on_foot()
	c.facing = 1
	w_goal = 2.6
	if o.sim.person.x > w.NORA.x - 0.4:     # she looks to the left when she talks to him
		await o.walk_to(Vector2(5.55, -0.85))
	await o.until(func() -> bool: return w.nora.now != "hang", 0.5)
	w.nora.play("talk")
	await o.say("nora", "watch", 1)
	await o.say("cal", "for_him")
	w.nora.play("worry")
	await o.say("nora", "late")
	# Two horns mean they are here. The second one breaks off. Everybody stops
	w_goal = 5.0
	w_pace = 0.7
	o._horn(-20.0, true)
	if w.birds:
		w.birds.startle(Vector3(0, 1, -2.6), 40.0)
	w.dog.play("prick", false)              # the dog has heard it first
	await o.rest(0.15)
	w.nora.play("watch")
	w.toby.play("start")
	_look_out(w)
	await o.rest(0.25)
	c.pose_dir = 3
	await o.rest(1.5)
	await o.say("cal", "two")
	w.nora.play("gasp")
	await o.say("nora", "arrived")
	o.hear("gust", -6.0, Vector2(4.0, -6.0))
	w_goal = 7.0
	w_pace = 1.3
	_go_home(w)
	await o.rest(1.5)
	w.nora.play("send")
	o.along(0.45, func(u: float) -> void:
		if u >= 1.0 and w.toby.now == "out":
			w.toby.play("turn"))
	await o.say("nora", "go_in")
	w.toby.play("back" if w.toby.now == "out" else "raise")
	await o.say("toby", "and_water")
	_home(w)
	c.pose_dir = 1
	c.facing = 1
	w.nora.play("pick")                     # the small one, from beside her feet
	await o.say("cal", "i_go")
	await o.until(func() -> bool: return w.nora.now == "hold", 0.7)
	w.plan.blocks.pop_back()
	w.nora.play("give")
	await o.walk_to(Vector2(5.55, -1.40))
	c.pose_dir = 1                          # he turns to her for it
	c.facing = 1
	await o.say("nora", "take", 1)
	o.along(0.14, func(u: float) -> void: w.nora.passing = u)
	w.nora.play("let_go")
	o.hear("click", -14.0, o.sim.person)
	o.along(0.6, func(u: float) -> void: w.lantern = o.soft(u))
	await o.rest(0.5)
	o.mode = "walk"
	o.words.hint(["open.hint.down"], 2.0, func() -> Vector3: return Vector3(5.9, 0.9, -2.6))
	await o.until(func() -> bool: return o.sim.person.y < -3.4)
	o.words.hint([])
	w_goal = 9.0
	w_pace = 1.6
	await o.until(func() -> bool: return o.sim.person.y < -5.4)
	o.mode = ""
	o.along(1.7, func(u: float) -> void: w.over = lerpf(-9.0, 14.0, u))
	o.hear("gust", -2.0, Vector2(4.0, -4.0))
	await o.rest(1.0)
	await o.veil(1.0, 0.7)
	o.tide = Callable()


const DOWN := Vector2(-0.55, 0.835)        # towards us and to the left, as WAY in studies/opening/art/move_diggers.py: into the town


## One has put his basket on his back again and goes home, down past Nora: to the right of Cal, and in front of nobody who speaks.
func _goes_first(w) -> void:
	_heard = false
	var b = w.diggers.basket
	while b.visible:
		var dt: float = await o.beat
		var pace := 1.25 if b.now == "basket_walk" else 2.3 if b.now == "basket_hurry" else 0.0
		if pace == 0.0:
			if b.now == "basket_look" and not _heard and _free(b):
				b.play("basket_walk")
			continue
		if not _free(b):                       # nobody walks through anybody
			b.play("basket_halt")
			continue
		var at := Vector2(b.position.x, b.position.z) + DOWN * pace * dt
		b.position = Vector3(at.x, w.plan.floor_at(at), at.y)
		b.visible = at.y < 6.9


## Is there room for his next step?
func _free(who) -> bool:
	var to: Vector2 = o.sim.person - Vector2(who.position.x, who.position.z)
	return to.length() > 0.85 or to.dot(DOWN) < 0.0


## The second horn has broken off. Whatever they were doing, they look out, the nearest first.
func _look_out(w) -> void:
	_heard = true
	for s in [["cloth", "stop", 0.0], ["basket", "halt", 0.08], ["last", "start", 0.06], ["boot", "stop", 0.16]]:
		await o.rest(s[2])
		if w.diggers[s[0]].position.z < 4.6:            # who is as good as out of the picture goes on
			w.diggers[s[0]].play("%s_%s" % [s[0], s[1]])


## Then they make for home before it is here: two down into the town, one along the wall, and the baskets get their last knot.
func _go_home(w) -> void:
	await o.rest(0.2)
	w.diggers.last.play("last_turn")
	_off(w.diggers.last, "last_hurry", DOWN, 2.3, 4.9)
	await o.rest(0.25)
	w.diggers.basket.play("basket_hurry")
	w.diggers.boot.play("boot_on")
	_off(w.diggers.boot, "boot_run", Vector2(-1, 0), 3.0, 7.0, -0.62)
	await o.rest(0.3)
	w.diggers.cloth.play("cloth_knot")
	_off(w.diggers.cloth, "cloth_run", Vector2(1, 0), 3.0, 4.6, -0.75)


## Once he has begun to run: away with him, until he is out of the picture. lane: how far from the wall.
func _off(who, move: String, way: Vector2, pace: float, far: float, lane := INF) -> void:
	var from: Vector3 = who.position
	var gone := 0.0
	while gone < far:
		var dt: float = await o.beat
		if who.now == move:
			gone += pace * dt
			var at := Vector2(from.x, from.z) + way * gone
			if is_finite(lane):
				at.y = lerpf(from.z, lane, clampf(gone / 1.3, 0.0, 1.0))
			who.position = Vector3(at.x, 0, at.y)
	who.hide()


var _heard := false


## Toby goes home along the wall, his dog before him. Once he stops and looks back, and the dog waits for him.
func _home(w) -> void:
	var t = w.toby
	var d = w.dog
	var from: Vector3 = t.position
	var his: Vector3 = d.position
	var looked := false
	var waited := false
	d.play("run", true)
	t.play("go")
	while t.position.x > from.x - 14.5:
		var dt: float = await o.beat
		if t.now == "run":
			t.position.x -= 3.2 * dt        # round the pots and tubs, not through them
			t.position.z = lerpf(from.z, -0.66, clampf((from.x - t.position.x) / 1.3, 0.0, 1.0))
			if not looked and t.position.x < -3.2:
				looked = true
				t.play("halt")
		var ahead: float = t.position.x - d.position.x
		if d.now == "run":
			d.position.x -= 3.9 * dt
			d.position.z = lerpf(his.z, -0.50, clampf((his.x - d.position.x) / 1.1, 0.0, 1.0))
			if ahead > 2.7 and not waited:
				waited = true
				d.play("wait", false)
		elif looked and t.now == "run" and ahead < 1.9:
			d.play("run", true)
	t.hide()
	d.hide()


var w_goal := 0.0
var w_pace := 0.0


## Nobody says anything. The truck goes home and the name comes up over the roofs.
func title() -> void:
	var w = o.place
	o.words.where = {}
	o.words.under = false
	w.t = 0.0
	await o.veil(0.0, 1.4)
	o.words.title = 0.0
	o.pressed = ""
	var t := 0.0
	while t < 8.0 and not (t > 2.6 and o.pressed in ["ok", "use"]):
		if t < 2.6:
			o.pressed = ""
		t += await o.beat
	await o.veil(1.0, 1.0)
	o.words.title = -1.0
