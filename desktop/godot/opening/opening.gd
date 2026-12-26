extends Node
## The opening of the game, from the sea wall at dusk to the pickup the next morning. docs/design/opening.md says why it goes as it goes.
## The story is one coroutine that waits for beat(), so a film and a check go through the same steps as a player.
## Teaching happens on the way: a key shows only over somebody who stands still and does not go on, and every lesson comes back harder.
const Flat = preload("flat.gd")
const Shore = preload("shore.gd")
const Ashore = preload("ashore.gd")
const Ground = preload("ground.gd")
const Words = preload("words.gd")
const Scuffle = preload("scuffle.gd")
const Truck = preload("truck.gd")
const Figure = preload("figure.gd")
const Travel = preload("res://actors/travel.gd")
const WorldMap = preload("res://world/world_map.gd")
const KEYS := {KEY_W: "up", KEY_UP: "up", KEY_S: "down", KEY_DOWN: "down", KEY_SPACE: "ok", KEY_ENTER: "ok", KEY_KP_ENTER: "ok", KEY_E: "use", KEY_F: "lamp", KEY_ESCAPE: "back",
	KEY_A: "left", KEY_LEFT: "left", KEY_D: "right", KEY_RIGHT: "right"}
const HOOK := ["ready", "jab", "guard", "pull", "hurt", "found"]
const CREW := ["nurse", "shout", "plug", "eat", "stand", "point", "sit", "slurp"]
const PARTS := ["wall", "walk", "truck", "drive", "crab", "home", "night", "morning"]
const PLACES := {"flat": "flat.gd", "wall": "wall.gd", "title": "title.gd", "night": "night.gd"}
const WHERE := {"wall": "wall", "night": "night", "morning": "night"}      # the others are out on the flat
const SLOW := 0.52                     # how the heavy truck takes the time of Travel, in thick dust
const FAST := 0.80                     # and when everything depends on it
# For trying out: water that is lost, out of 100
const IN_POOL := 6.0
const BUMP := 10.0
const LEAK := 1.1                      # a second, with a hat in the hole
signal beat(dt: float)
signal left(how: String)

var flat: Flat
var place                              # what is on the screen
var places := {}
var trips := {}                         # and how things move in each of them
var words := Words.new()
var sim: Travel
var table                              # the picture of the table while it is up
var tide := Callable()                 # what goes on by itself in this part
var asides: Array[Dictionary] = []     # short things that run beside the story
var led := Vector2.INF                 # where the story walks him to
var live := true                       # false when a tool drives it
var heard := true
var shown := true                      # false when only the story is checked and nothing is drawn
var from := "wall"
var axis := Vector2.ZERO
var slow_walk := false
var brake := false
var mode := ""                         # who listens to the player: "walk", "drive", or nobody
var part := ""
var pressed := ""                      # the last key that nobody else wanted
var still := 0.0
var engine := 0.0                      # 0 off, 1 running
var in_pool := -1
var wedged := 0.0                      # how long he has pushed against a ridge
var been := {}                         # holes that have had their share of the water
var water := 100.0
var man: Figure                        # Cal with his boat hook
var driver: Figure
var mate: Figure
var hands := false                     # the emergency lamp is in Cal's hands


func _ready() -> void:
	add_child(words)
	words.picked.connect(_picked)
	var first: String = WHERE.get(from, "flat")
	go_to(first)
	if first == "wall":
		_place("flat")                 # now, while the picture is still black
	_run()


## Makes a place when it is first needed.
func _place(id: String):
	if places.has(id):
		return places[id]
	var p = load("res://opening/" + PLACES[id]).new()
	add_child(p)
	move_child(p, 0)
	p.build()
	p.show_on(false)
	places[id] = p
	var t := _travel(id, p.plan)
	trips[id] = t
	if id == "flat":
		flat = p
		t.car = Ground.TRUCK
		t.angle = Ground.HEADING
		_people_out_there()
	elif id == "night":
		t.car = p.car_at
		t.angle = p.car_angle
	return p


func go_to(id: String) -> void:
	var p = _place(id)
	for other in places.values():
		if other != p:
			other.show_on(false)
	place = p
	sim = trips[id]
	words.place = p
	p.show_on(true)
	if not heard:
		p.sound.stop()
	if not shown:
		for v: SubViewport in [p.buffer] + p.chain.values():
			v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	p.follow(me(), 0.0)


func _people_out_there() -> void:
	man = flat.figure("hook.png", Vector2(144, 180), 160.0, HOOK, Vector2.ZERO)
	man.hide()
	driver = flat.figure("drivers.png", Vector2(108, 180), 160.0, CREW, Vector2(-62.6, -5.8))
	mate = flat.figure("drivers.png", Vector2(108, 180), 160.0, CREW, Vector2(-64.6, -5.2))
	driver.bob = 0.45
	mate.bob = 0.55
	mate.pose("sit", true)
	driver.pose("nurse", false)
	flat.sound.loop("idle", -6.0, func() -> float: return engine * (0.65 if absf(sim.speed) < 0.5 else 0.25), Vector3.ZERO)
	flat.sound.loop("engine", -7.0, func() -> float: return engine * clampf(absf(sim.speed) / 6.0, 0.0, 1.0), Vector3.ZERO)


func _travel(id: String, plan) -> Travel:
	var m := WorldMap.new()
	m.id = "opening_" + id
	m.plan = plan
	m.yard = plan.yard
	var t := Travel.new()
	t.person_map = m.id
	t.car_map = m.id
	t._bind_active_map(m)
	t.person = plan.spot
	t.car = Vector2(900, 900)
	return t


func _over(f: Figure) -> Callable:
	return func() -> Vector3: return f.position + Vector3(0, 1.9 if f.now in ["sit", "eat", "slurp"] else 2.35, 0) if f.visible else flat.truck.at(Vector3(0, 2.4, 0.5))


## The lowest corner of the truck in the picture, for whoever speaks out of it.
func _tail() -> Vector3:
	var deep := Vector3.INF
	if sim.aboard:
		for x: float in [-1.0, 1.0]:
			for z: float in [-2.9, 2.9]:
				var p := flat.truck.at(Vector3(x, 0, z))
				if not deep.is_finite() or p.z > deep.z:
					deep = p
	return deep


func _head() -> Vector3:
	if sim.aboard:
		return flat.truck.at(Vector3(0.2, 2.35, 0.5))
	return (man.position if place == flat and man.visible else place.cal.position) + Vector3(0, 2.4, 0)


## ---- what a coroutine waits for

func rest(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		t += await beat


func until(so: Callable, longest := INF) -> void:
	var t := 0.0
	while not so.call() and t < longest:
		t += await beat


## f gets 0 to 1 over the time.
func glide(seconds: float, f: Callable) -> void:
	var t := 0.0
	while t < seconds:
		t += await beat
		f.call(minf(1.0, t / seconds))


## The same, but the story does not wait for it.
func along(seconds: float, f: Callable) -> void:
	asides.append({"t": 0.0, "long": seconds, "do": f})


## Cal goes there by himself.
func walk_to(to: Vector2) -> void:
	led = to
	mode = "led"
	await until(func() -> bool: return sim.person.distance_to(to) < 0.15, 6.0)
	mode = ""
	led = Vector2.INF


static func soft(u: float) -> float:
	return u * u * (3.0 - 2.0 * u)


func say(who: String, key: String, mood := 0) -> void:
	var was := mode
	mode = ""
	await words.say(who, "open.say." + key, mood)
	mode = was


## Said in passing, while the player goes on.
func call_out(who: String, key: String, mood := 0, stays := 1.3) -> void:
	words.say(who, "open.say." + key, mood, stays)


## What makes which noise: file, and how many of it there are.
const NOISES := {"clang": ["plate", 1], "loose": ["lid", 2], "click": ["turn", 2], "thud": ["stamp", 1], "shut": ["door", 2], "ram": ["slam", 1], "chassis": ["rattle", 1],
	"splash": ["splash", 2], "coin": ["coin", 3], "cough": ["cough", 2], "ricochet": ["ping", 3], "skitter": ["skitter", 2], "snap": ["snap", 2], "chain": ["chain", 3], "creak": ["creak", 2], "crust": ["crust", 2], "tool": ["tool", 4]}


func hear(title: String, db: float, at: Vector2) -> void:
	var n: Array = NOISES.get(title, [title, 1])
	place.sound.once(n[0], db, Vector3(at.x, 1.0, at.y), n[1])


## White for a moment, like in a fight.
func _blink(c, seconds := 0.07) -> void:
	c._tell("hit", 1.0)
	await rest(seconds)
	c._tell("hit", 0.0)


func veil(to: float, seconds: float) -> void:
	words.veil_to = to
	words.veil_time = seconds
	await until(func() -> bool: return is_equal_approx(words.veil, to))


func me() -> Vector2:
	return sim.car if sim.aboard else sim.person


## ---- the story

func _run() -> void:
	var begin := maxi(0, PARTS.find(from))
	_set_up(PARTS[begin])
	words.veil = 1.0
	words.veil_to = 1.0 if PARTS[begin] in ["night", "morning"] else 0.0
	words.veil_time = 1.6
	for i in range(begin, PARTS.size()):
		part = PARTS[i]
		match part:
			"wall":
				await Shore.new(self).wall()
				_set_up("walk")
			"night":
				await Ashore.new(self).water()
				await Ashore.new(self).bed()
			"morning":
				_set_up("morning")
				await Ashore.new(self).morning()
			"walk":
				words.veil_to = 0.0
				words.veil_time = 1.4
				await _walk()
				await _scuffle()
				await _look()
			"truck":
				await _crew()
			"drive":
				await _drive()
			"crab":
				await _dark()
				await _guns()
			"home":
				await _race()
				go_to("title")
				await Shore.new(self).title()
				go_to("night")
	left.emit("done")


## Puts everything where it is when a later part begins, for tools and for the rough version.
func _set_up(what: String) -> void:
	go_to(WHERE.get(what, "flat"))
	if WHERE.has(what):
		return
	words.where = {"cal": _head, "driver": _over(driver), "mate": _over(mate)}
	words.under = false
	words.low = _tail
	flat.look = Vector2(sim.person.x, 0)
	flat.late = 0.0 if what == "walk" else 1.0 if what != "truck" else 0.80
	if what == "walk":
		flat.follow(sim.person, 0.0)
		return
	hands = what == "truck"
	sim.person = Vector2(-52.0, -7.6)
	if what != "truck":
		_aboard()
		flat.truck.lamp_part.show()
		words.water = water
	if what in ["crab", "home"]:
		sim.car = Vector2(-4.0, -30.0)
		sim.angle = -0.35
		flat.heads_on = false
	if what == "truck":
		_one_lamp()
	flat.follow(me(), 0.0)


## 2. The lamp that walks. The lantern shows him the ground and hides everything else.
func _walk() -> void:
	mode = "walk"
	words.hint(["open.hint.walk"], 1.4, _feet)
	await until(func() -> bool: return sim.person.x < 44.0)
	words.hint([])
	await until(func() -> bool: return sim.person.x < 34.0)
	_horn(-24.0)
	await rest(1.4)
	words.under = true                     # over his head stands the tug
	call_out("cal", "heard")
	await until(func() -> bool: return sim.person.x < 9.0)
	_horn(-19.0)
	flat.lure_at = Vector2(-34.0, -7.0)
	flat.lure = 1.0
	# A gust nearly blows the lantern out. For half a breath there is something out there, and then only one's own light again
	await until(func() -> bool: return sim.person.x < 5.0)
	words.under = false
	hear("gust", -5.0, sim.person)
	flat.gust = 1.0
	await rest(0.95)
	flat.gust = 0.0
	await until(func() -> bool: return sim.person.x < 1.5)
	call_out("cal", "nothing", 2)
	# Off with the lantern. If he goes on without that, the stakes have ended and there is nothing to be seen
	words.hint(["open.hint.douse"], 2.4, _feet)
	var t := 0.0
	while flat.lantern_on:
		t += await beat
		if sim.person.x < -13.0 and words.line.is_empty() and t > 7.0:
			t = 0.0
			call_out("cal", "feet", 2)
			words.hint(["open.hint.douse"], 0.2, _feet)
	words.hint([])
	await rest(1.1)
	call_out("cal", "there")
	var c := flat.small
	c.show()
	c.go(Vector2(-34.0, -7.0))
	flat.cloak = 1.0
	# It comes nearer when he does, and never straight
	var side := 0.0
	while true:
		var dt: float = await beat
		side += dt
		var here := Vector2(c.position.x, c.position.z)
		var gap := here.distance_to(sim.person)
		flat.lure = clampf((gap - 9.0) / 3.0, 0.0, 1.0)
		flat.crab_light = 1.0 - flat.lure * 0.6
		flat.lure_at = here
		flat.legs = 2.0                        # as a man has
		if gap < 5.6:
			break
		var want := sim.person + Vector2(-5.0, -1.2)
		c.go(here.move_toward(want, dt * (2.3 if gap > 12.0 else 1.2)) + Vector2(0.5 * sin(side * 1.7), 0.85 * cos(side * 1.1)) * dt * 1.5)
	flat.lure = 0.0
	flat.crab_light = 1.0
	mode = ""
	sim.stop_on_foot()
	flat.cal.facing = -1
	words.under = true                     # what he is talking to is above him
	await say("cal", "hello")
	hear("skitter", -14.0, Vector2(c.position.x, c.position.z))
	await glide(0.9, func(u: float) -> void: flat.legs = 2.0 + 4.0 * u)      # and then there are more of them
	await rest(0.45)
	var to := Vector2(c.position.x, c.position.z)
	hear("skitter", -10.0, to)
	await glide(0.8, func(u: float) -> void:              # sideways, as nobody walks, and out of the dust
		flat.cloak = 1.0 - soft(minf(1.0, u * 1.3))
		c.go(to + Vector2(-1.6, 0.9) * soft(u)))
	flat.cloak = 0.0
	await rest(0.35)
	await say("cal", "not_you", 2)
	words.under = false


func _horn(db: float, broken := false) -> void:
	place.sound.once("honk", db, place.sound.ears.position + Vector3(-4, 0, 0))
	await rest(0.55)
	place.sound.once("honk_cut" if broken else "honk", db - 1.0, place.sound.ears.position + Vector3(-4, 0, 0))
	if broken:
		await rest(0.42)
		place.sound.once("slam", db + 1.0, place.sound.ears.position + Vector3(-4, 0, 0))


func _feet() -> Vector3:
	return _head() + Vector3(0, 0.1, 0)


## The first fight, on the spot where they meet.
func _scuffle() -> void:
	var s := Scuffle.new()
	var c := flat.small
	s.crab = c
	flat.lantern_on = true
	var stand := sim.person
	var post := Vector2(stand.x - 3.3, stand.y + 0.15)
	man.position = Vector3(stand.x, 0, stand.y)
	man.pose("ready", true)
	man.show()
	flat.cal.hide()
	flat.held = Vector2(stand.x - 1.6, stand.y - 0.4)
	flat.set_down = stand + Vector2(0.95, 0.55)
	var a := Vector2(c.position.x, c.position.z)
	hear("skitter", -8.0, a)
	await glide(0.35, func(u: float) -> void: c.go(a.lerp(post, soft(u))))
	c.set_stance("carry")
	words.fight = s
	while true:
		await glide(0.25, func(u: float) -> void: s.signs = u)
		if s.turn == 1:
			c.pose("rear", 0.0)
		s.asking = true
		words.hint(["open.hint.guard"] if s.turn == 1 else [], 3.0)
		var what: String = await s.chosen
		words.hint([])
		var e := s.act(what)
		await _round(s, e, stand, post)
		if e.over:
			break
	s.signs = 0.0
	await glide(0.3, func(u: float) -> void: s.there = 1.0 - u)
	words.fight = null


func _round(s: Scuffle, e: Dictionary, stand: Vector2, post: Vector2) -> void:
	var c := flat.small
	var chest := Vector3(stand.x - 0.3, 1.1, stand.y + 0.3)
	s.signs = 0.0
	match String(e.what):
		"jab":
			man.pose("ready")
			await rest(0.10)
			man.pose("jab")
			man.position.x = stand.x - 0.75
			await rest(0.05)
			hear("clang", -5.0, post)
			_blink(c)
			flat.fx.star(c.heart() + Vector3(0.5, 0.3, 0.3), 0.9, 0.12)
			flat.fx.sparks(c.heart() + Vector3(0.5, 0.4, 0.3), 6, 3.0, Vector3(-0.5, 1, 0))
			flat.shake = 0.35
			words.pop(c.sign_at(), tr("open.pop.loose"), Words.GREEN)
			if e.over:
				await rest(0.14)
				await _won(c, stand)
				return
			await rest(0.32)
			man.pose("ready")
			man.position.x = stand.x
		"hook":
			man.pose("jab")
			man.position.x = stand.x - 1.0
			await rest(0.22)
			hear("chain", -6.0, post)
			man.pose("pull")
			man.position.x = stand.x - 0.8
			for i in 3:      # it pulls, he pulls
				var d: float = [0.22, -0.14, 0.30][i]
				c.go(post + Vector2(d, 0))
				man.position.x = stand.x - 0.8 + d
				flat.fx.cloud(Vector3(stand.x - 0.6, 0.1, stand.y + 0.2), 2, 0.5, Vector3(0.4, 0.1, 0.1), 0.4, 0.5)
				hear("creak", -9.0, post)
				await rest(0.26)
			await _won(c, stand)
			return
		"guard":
			man.pose("guard")
			await rest(0.16)
	if e.idle:
		c.pose("carry", 0.0)
		await rest(0.35)
		man.pose("ready")
		return
	# Now the crab
	if e.pounce:
		c.pose("rear", 0.0)
		await rest(0.30)
		c.pose("strike", 0.0)
		hear("skitter", -5.0, post)
		var end := stand + Vector2(-1.35, 0.1)
		await glide(0.20, func(u: float) -> void:
			c.go(post.lerp(end, u))
			c.position.y = sin(u * PI) * 0.9)
		c.position.y = 0.0
	else:
		c.pose("strike", 0.0)
		await glide(0.12, func(u: float) -> void: c.go(post.lerp(stand + Vector2(-1.7, 0.1), u)))
	hear("snap", -4.0, stand)
	if e.harm > 0:
		man.pose("hurt")
		words.pop(man.position + Vector3(0, 2.3, 0), "-%d" % e.harm, Words.EMBER)
		flat.fx.star(chest, 0.8 if not e.pounce else 1.3, 0.12)
		flat.shake = 0.45 if e.pounce else 0.25
		await glide(0.22, func(u: float) -> void: man.position.x = stand.x + (0.7 if e.pounce else 0.3) * sin(u * PI * 0.5))
	else:
		flat.fx.star(chest + Vector3(-0.4, 0, 0), 1.1, 0.12)
		flat.fx.sparks(chest + Vector3(-0.4, 0, 0), 8, 4.0, Vector3(-1, 1, 0))
		hear("clang", -4.0, stand)
		flat.shake = 0.5 if e.pounce else 0.2
		words.pop(man.position + Vector3(0, 2.4, 0), tr("open.pop.held"), Words.GREEN)
		man.position.x = stand.x + 0.18
	var hit_at := Vector2(c.position.x, c.position.z)
	if e.bounced:
		c.pose("hurt", 0.0)
		await glide(0.34, func(u: float) -> void:
			c.go(hit_at.lerp(post + Vector2(-0.5, 0.2), u))
			c.position.y = sin(u * PI) * 0.7)
		c.position.y = 0.0
		c.shiver = 0.012
		flat.fx.cloud(Vector3(c.position.x, 0.1, c.position.z), 5, 0.8, Vector3(0.8, 0.2, 0.2))
		hear("thud", -6.0, post)
		await glide(0.3, func(u: float) -> void: c.go((post + Vector2(-0.5, 0.2)).lerp(post, soft(u))))
	else:
		c.pose("carry", 0.0)
		await glide(0.30, func(u: float) -> void: c.go(hit_at.lerp(post, soft(u))))
	c.pose("carry", 0.0)
	if not e.bounced:
		c.shiver = 0.0
	man.pose("ready")
	man.position.x = stand.x


## The lamp comes off, the crab looks at its bare back and runs.
func _won(c, stand: Vector2) -> void:
	c.shiver = 0.0
	c.held = false
	c.pose("bare", 0.0)
	flat.crab_light = 0.0
	hands = true
	hear("loose", -4.0, stand)
	flat.shake = 0.3
	man.pose("hurt")
	c.plate.hide()
	var from_at := Vector2(c.position.x, c.position.z)
	await rest(0.5)
	hear("skitter", -4.0, from_at)
	flat.fx.cloud(Vector3(from_at.x, 0.1, from_at.y), 4, 0.7, Vector3(0.6, 0.2, 0.2))
	man.pose("ready")
	await glide(0.9, func(u: float) -> void:
		c.go(from_at + Vector2(-9.0, -3.5) * u)
		c.plate.hide())
	c.hide()


## What he has caught.
func _look() -> void:
	man.pose("found", true)
	await rest(0.5)
	await say("cal", "lamp")
	man.hide()
	flat.cal.show()
	flat.cal.facing = -1
	flat.held = Vector2.INF
	flat.set_down = Vector2.INF
	_one_lamp()
	_horn(-13.0)
	await rest(0.8)
	call_out("cal", "near")
	mode = "walk"
	flat.home = 1.0


## 3. The water truck and the two who came with it.
func _crew() -> void:
	mode = "walk"
	await until(func() -> bool: return sim.person.distance_to(Vector2(driver.position.x, driver.position.z)) < 8.0)
	driver.pose("shout", false)
	call_out("driver", "who", 0, 0.9)
	await until(func() -> bool: return sim.person.distance_to(Vector2(driver.position.x, driver.position.z)) < 3.4)
	mode = ""
	sim.stop_on_foot()
	flat.cal.facing = -1
	flat.held = Vector2(-61.5, -7.0)
	words.under = true                     # over their heads stands the truck
	along(0.8, func(u: float) -> void: flat.about = 2.6 * u)
	driver.pose("nurse", false)
	mate.pose("stand", false)
	await say("cal", "yours")
	await say("driver", "darker")
	await say("driver", "hand")
	await say("mate", "horn")
	await say("cal", "i_drive")
	await say("driver", "mend")
	words.under = false
	along(0.8, func(u: float) -> void: flat.about = 2.6 * (1.0 - u))
	flat.held = Vector2.INF
	mode = "walk"
	words.hint(["open.hint.board"], 0.0, func() -> Vector3: return flat.truck.at(Vector3(0, 2.7, 1.2)))
	pressed = ""
	while true:
		await beat
		var near := sim.near()
		words.still = 9.0 if near else 0.0
		if near and pressed == "use":
			break
		pressed = ""
	words.hint([])
	await veil(1.0, 0.3)
	_aboard()
	flat.truck.lamp_part.show()
	hear("shut", -8.0, sim.car)
	await rest(0.5)
	hear("rev", -8.0, sim.car)
	engine = 1.0
	await veil(0.0, 0.5)
	flat.truck.kick(0.05, 0.0)
	hear("chassis", -6.0, sim.car)
	await rest(0.3)
	await say("driver", "clutch")


## The truck has one lamp left, and its cab light is on: something to walk up to.
func _one_lamp() -> void:
	flat.lamps = 1
	flat.heads_on = true
	flat.cabin = 1.0


func _aboard() -> void:
	sim.aboard = true
	flat.rides = true
	flat.lamps = 2
	flat.cabin = 1.0
	driver.hide()
	mate.hide()
	flat.cal.hide()
	hands = false
	flat.lantern_on = false
	flat.heads_on = true
	engine = 1.0


## 4. Lamps on, one sees the next stake and the holes. Lamps off, one sees where home is.
func _drive() -> void:
	mode = "drive"
	words.water = water
	words.hint(["open.hint.walk"], 1.6)
	await until(func() -> bool: return sim.car.distance_to(Ground.TRUCK) > 2.0)
	words.hint([])
	call_out("driver", "stakes", 0, 1.8)
	await until(func() -> bool: return sim.car.distance_to(Ground.TRUCK) > 8.0)
	await until(func() -> bool: return sim.car.y < -30.0 or sim.car.x > -36.0)
	# The truck jolts, both lamps go out for a blink, and there is something
	_jolt()
	flat.heads_on = false
	flat.glare = 0.0
	await rest(0.75)
	flat.heads_on = true
	await rest(0.5)
	call_out("mate", "blink", 0, 1.0)
	var t := 0.0
	var told := 0
	while sim.car.distance_to(Ground.HOME) > 72.0:
		t += await beat
		if flat.heads_on and words.line.is_empty():
			if told == 0 and (sim.car.y < -44.0 or sim.car.x > -36.0) and t > 4.0:
				told = 1
				t = 0.0
				call_out("driver", "white")
			elif told == 1 and t > 9.0:
				told = 2
				words.hint(["open.hint.lights"], 0.0)
		elif not flat.heads_on:
			words.hint([])
			if told < 3 and flat.glare < 0.1:
				told = 3
				await words.say("mate", "open.say.home", 0, 0.8)
				call_out("cal", "nora", 1, 1.0)
	words.hint([])


func _jolt() -> void:
	flat.truck.kick(0.05, 0.02)
	flat.shake = 0.4
	hear("chassis", -6.0, sim.car)


## 5. The warm light goes out, and then it is a small round one that moves sideways.
func _dark() -> void:
	mode = "drive"
	var c := flat.big
	await glide(0.5, func(u: float) -> void: flat.home = 1.0 - u)
	await rest(0.7)
	call_out("mate", "gone", 0, 0.7)
	var way := (Ground.HOME - sim.car).normalized()
	var at := sim.car + way * 11.5 + Vector2(3.5, -2.6)
	c.show()
	c.go(at)
	c.set_stance("carry")
	await glide(0.6, func(u: float) -> void: flat.pane = u)
	hear("crust", -4.0, at)
	call_out("driver", "stop", 0, 0.9)
	words.hint(["open.hint.engine"], 0.6)
	pressed = ""
	var t := 0.0
	var step := 0.0
	var bumped := false
	# It walks across in front of them whatever they do. Lamps and engine draw it nearer
	while t < 9.0:
		var dt: float = await beat
		t += dt
		step += dt
		var here := Vector2(c.position.x, c.position.z)
		var goal := sim.car + Vector2(2.2, -3.0)
		if step > (0.95 if engine > 0.0 else 0.62):
			step = 0.0
			hear("thud", -7.0, here)
			flat.shake = 0.22
			flat.truck.kick(0.012, 0.006)
		c.go(here.move_toward(goal, dt * (1.7 if engine > 0.0 else 3.0)))
		flat.cabin = engine
		if absf(sim.speed) < 0.5:
			flat.held = sim.car + Vector2(0.4, -2.9)
		flat.hush = minf(0.8, flat.hush + dt * 0.4)
		if pressed == "use" and engine > 0.0 and absf(sim.speed) < 0.6:
			engine = 0.0
			mode = ""
			flat.heads_on = false
			hear("chassis", -12.0, sim.car)
			words.hint([])
		if pressed == "use":
			pressed = ""
		if flat.heads_on and t > 2.0 and words.line.is_empty() and engine > 0.0:
			call_out("driver", "lights", 0, 0.7)
		var close := here.distance_to(goal) < 0.4
		if engine > 0.0 and not bumped and (close or t > 6.0 or here.distance_to(sim.car) < 4.2):
			bumped = true
			sim.halt()
			mode = ""
			c.pose("strike", 0.0)
			await rest(0.22)
			hear("ram", -3.0, sim.car)
			flat.shake = 1.0
			flat.truck.kick(-0.10, 0.09)
			flat.fx.sparks(flat.truck.at(Vector3(-0.8, 1.6, 0.8)), 10, 5.0)
			_lose(BUMP)
			engine = 0.0
			flat.heads_on = false
			words.hint([])
			await rest(0.5)
			c.pose("carry", 0.0)
		if engine <= 0.0 and close:
			break
	mode = ""
	engine = 0.0
	flat.cabin = 0.0
	flat.heads_on = false
	sim.halt()
	await rest(0.8)
	c._play([[0.0, "reach", 0.0, 0.0]])      # it feels for the roof
	hear("creak", -8.0, sim.car)
	flat.truck.kick(0.02, 0.03)
	await rest(2.1)


## 6. A gun, and for a moment one sees everything.
func _guns() -> void:
	mode = ""
	var c := flat.big
	if from == "crab" and not c.visible:
		c.show()
	var row := sim.car.y - 9.0
	flat.held = sim.car + Vector2(0.4, -2.9)
	flat.flash_from = Vector2(sim.car.x + 17.0, row)
	flat.flash_far = 15.0
	flat.hush = 0.0
	flat.flash = 1.45
	flat.pane = 0.0
	flat.shake = 0.8
	hear("cannon", 2.0, sim.car + Vector2(8, -4))
	flat.truck.kick(0.03, -0.05)
	await rest(0.55)
	var hit := Vector3(c.position.x + 1.6, 3.4, c.position.z + 0.6)
	flat.fx.streak(Vector3(sim.car.x + 15.0, 2.2, row), hit, 0.12, 0.08)
	flat.flash = 1.2
	flat.flash_from = Vector2(hit.x, hit.z)
	flat.flash_far = 7.0
	flat.fx.blast(hit, 2.4)
	hear("blast", 0.0, sim.car)
	flat.shake = 1.4
	c.pose("hurt", 0.0)
	flat.truck.kick(0.08, 0.10)
	await rest(0.10)
	# A splinter through the tank
	flat.fx.sparks(flat.truck.at(Truck.HOLE), 12, 5.0, Vector3(0, 1, 1))
	hear("ricochet", -4.0, sim.car)
	flat.leak = 1.0
	flat.truck.holed = true
	_lose(4.0)
	await rest(0.35)
	c.pose("run", 0.0)
	var a := Vector2(c.position.x, c.position.z)
	hear("skitter", 0.0, a)
	# They come out of the dust behind the truck, which is only a dark shape before all that light. Nobody stops.
	# The last one turns its gun and its lamp, has a good look, and drives on
	var lane := sim.car.y - 6.9             # where they go by the truck: down from the right, so that one sees their faces
	flat.column(4, Vector2(sim.car.x + 27.0, lane - 27.0 * tan(flat.SLANT)))
	var last := flat.white[3]
	var t := 0.0
	var said := 0
	var looks := 0.0
	while last.position.x > sim.car.x - 21.0:
		var dt: float = await beat
		t += dt
		if t < 2.0:
			c.go(a + Vector2(-19.0, -8.0) * soft(t / 2.0) * 1.2)
		else:
			c.hide()
		var off := last.position.x - sim.car.x
		var on_us := off < 8.5 and off > -4.5
		looks = move_toward(looks, 1.0 if on_us else 0.0, dt * 3.0)
		if on_us and last.now != "us":
			last.pose("us")
			hear("turret", -4.0, Vector2(last.position.x, lane))
		elif not on_us and looks <= 0.4 and last.now == "us":
			last.pose("ahead")
			hear("turret", -7.0, Vector2(last.position.x, lane))
		flat.seek = clampf(looks * 1.6 - 0.6, 0.0, 1.0)
		flat.seek_from = last.eye()
		flat.wake = Vector4(flat.white[0].position.x - 1.5, last.position.x + 3.0, lane, 1.0)
		for w in flat.white:
			var gone := (lerpf(11.5, 5.2, looks) if w == last else 11.5) * dt
			w.position.x -= gone * cos(flat.SLANT)
			w.position.z = lane - (w.position.x - sim.car.x) * tan(flat.SLANT)
			w.roll(gone)
			w.hop = 0.018 if sin(t * 23.0 + w.position.x) > 0.55 else 0.0
			if absf(w.position.x - sim.car.x) < 4.0:
				flat.shake = maxf(flat.shake, 0.16)
		flat.held = flat.held.lerp(sim.car + Vector2(-0.2, -3.0), 1.0 - exp(-dt * 1.6))
		if said == 0 and t > 1.7:
			said = 1
			words.under = true                 # above the truck they go by
			call_out("mate", "seen", 0, 0.8)
	flat.seek = 0.0
	words.under = false
	for w in flat.white:
		w.hide()
	var tail := flat.wake
	along(1.6, func(u: float) -> void: flat.wake = Vector4(tail.x, tail.y, tail.z, 1.0 - u))
	await rest(1.1)
	await say("mate", "saw_us")
	await say("driver", "seen_us")
	await rest(1.0)
	await say("mate", "water")
	driver.position = Vector3(0, 0, 0)
	await say("driver", "hat")


## 7. Home, as fast as it goes.
func _race() -> void:
	flat.big.hide()
	flat.pane = 0.0
	flat.leak = 0.45
	words.hint(["open.hint.start"], 0.0)
	pressed = ""
	await until(func() -> bool: return pressed == "use")
	words.hint([])
	hear("rev", -6.0, sim.car)
	engine = 1.0
	flat.held = Vector2.INF
	flat.cabin = 1.0
	flat.heads_on = true
	await glide(0.6, func(u: float) -> void: flat.home = u)
	mode = "drive"
	var start := sim.car.distance_to(Ground.HOME)
	var drop := 0.0
	while sim.car.distance_to(Ground.HOME) > 11.0:
		var dt: float = await beat
		_lose(LEAK * dt, false)
		var u := clampf(1.0 - (sim.car.distance_to(Ground.HOME) - 11.0) / maxf(start - 11.0, 1.0), 0.0, 1.0)
		flat.thick = lerpf(1.0, 0.10, soft(clampf(u * 1.25, 0.0, 1.0)))
		flat.moon = soft(clampf(u * 1.4 - 0.25, 0.0, 1.0))
		drop += absf(sim.speed) * dt
		if drop > 0.55:
			drop = 0.0
			var p := flat.truck.at(Truck.HOLE + Vector3(0.7, 0, 0))
			flat.wet.append(Vector4(p.x + randf_range(-0.12, 0.12), p.z + randf_range(-0.12, 0.12), randf_range(0.17, 0.40), 0.05))
			if flat.wet.size() > 40:
				flat.wet.pop_front()
	mode = ""
	await veil(1.0, 0.7)
	engine = 0.0
	words.water = -1.0


func _lose(how_much: float, loud := true) -> void:
	water = maxf(0.0, water - how_much)
	words.water = water
	if loud:
		words.jolt = 1.0


## ---- what the player does

func press(what: String) -> void:
	if words.press(what) or words.pad:
		return
	if what == "back":
		words.pad = true
		words.pad_index = 0
		return
	if words.fight and words.fight.press(what):
		return
	if what == "lamp" and place == flat:
		if mode == "drive" or mode == "" and sim.aboard and engine > 0.0:
			flat.heads_on = not flat.heads_on
			hear("click", -10.0, sim.car)
		elif mode == "walk" and not sim.aboard:
			flat.lantern_on = not flat.lantern_on
			hear("click", -14.0, sim.person)
		return
	pressed = what


func _picked(row: String) -> void:
	match row:
		"open.skip":
			left.emit("skip")
		"open.leave":
			left.emit("leave")


func _unhandled_key_input(e: InputEvent) -> void:
	if not live or not e.pressed or e.echo:
		return
	var key: Key = e.physical_keycode if e.physical_keycode != KEY_NONE else e.keycode
	if KEYS.has(key):
		press(KEYS[key])


static func _held(a: Key, b: Key) -> float:
	return float(Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b))


func _process(dt: float) -> void:
	if live:
		axis = Vector2(_held(KEY_D, KEY_RIGHT) - _held(KEY_A, KEY_LEFT), _held(KEY_S, KEY_DOWN) - _held(KEY_W, KEY_UP))
		slow_walk = Input.is_physical_key_pressed(KEY_SHIFT)
		brake = Input.is_physical_key_pressed(KEY_SPACE)
		if words.pour:
			brake = brake or Input.is_physical_key_pressed(KEY_E)
		advance(minf(dt, 0.05))


func advance(dt: float) -> void:
	words.tick(dt)
	if words.pad:
		return
	if words.fight:
		words.fight.age += dt
	if tide.is_valid():
		tide.call(dt)
	for a in asides.duplicate():
		a.t += dt
		a.do.call(minf(1.0, a.t / a.long))
		if a.t >= a.long:
			asides.erase(a)
	beat.emit(dt)
	if table:
		table.tick(dt)
	var spot := me()
	match mode:
		"led":
			sim.advance(led - sim.person if led.distance_to(sim.person) > 0.1 else Vector2.ZERO, false, dt, true)
		"walk":
			sim.advance(axis, false, dt, slow_walk)
		"drive":
			var heavy := lerpf(FAST, SLOW, flat.thick)
			sim.advance(axis if engine > 0.0 else Vector2.ZERO, brake, dt * heavy * (0.45 if flat.plan.grinding > 0.0 else 1.0))
			_grind(spot, dt)
			_wheels(dt)
		_:
			if sim.aboard:
				sim.halt()
			else:
				sim.stop_on_foot()
	var moved := (me() - spot) / maxf(dt, 0.0001)
	if moved.length() > 0.2:
		words.still = 0.0 if words.hint_after > 0.0 else words.still
	if place.cal and not sim.aboard:
		place.step(place.cal, sim.person, moved, dt, sim.running)
	place._age_dust(dt)
	if place == flat:
		_out_there(moved, dt)
	place.follow(me(), dt)
	place.tick(dt)


func _out_there(moved: Vector2, dt: float) -> void:
	flat.late = move_toward(flat.late, _hour(), dt * 0.12)
	flat.truck.stand(sim.car, sim.angle)
	flat.truck.roll(moved.length() * dt * signf(sim.speed + 0.001) if sim.aboard else 0.0, flat.age, sim.speed)
	if sim.aboard:
		flat.cal.position = flat.truck.position
	flat.rolling = clampf(moved.length() / 7.0, 0.0, 1.0) if sim.aboard else 0.0
	var ahead: Vector2 = moved * (0.42 if sim.aboard else 0.30)
	if sim.aboard:                         # and towards the lamp that shows the way
		ahead += sim.car.direction_to(Ground.HOME) * 3.4 * flat.eyes
	flat.lead = flat.lead.lerp(ahead, 1.0 - exp(-dt * 2.0))


## How far the evening has gone: 0 when he climbs down from the wall, 1 by the time the truck is on its way.
func _hour() -> float:
	return 0.72 * sqrt(clampf((49.0 - sim.person.x) / 76.0, 0.0, 1.0)) if part == "walk" else {"wall": 0.0, "truck": 0.80}.get(part, 1.0)


## A ridge holds the truck up. Whoever keeps pushing breaks his way over it, slowly: nobody should have to back out of loose salt.
func _grind(before: Vector2, dt: float) -> void:
	var g: Ground = flat.plan
	var pushing := axis != Vector2.ZERO and engine > 0.0 and not brake
	if g.grinding > 0.0:
		g.grinding -= dt
		if g.grinding <= 0.0:
			g.grinding = 0.0
			if not sim.fits(sim.car, sim.angle):
				g.grinding = 0.15              # still on top of it
		return
	wedged = wedged + dt if pushing and sim.car.distance_to(before) < 0.2 * dt else minf(wedged, 0.0) + dt * float(wedged < 0.0)
	if wedged > 0.6:
		wedged = -2.0                      # and not again at once: at the end of the world nothing gives way
		g.grinding = 0.5
		_jolt()
		hear("crust", -4.0, sim.car)


## A wheel through the thin crust: the nose drops, it is slow to come out of the mud, and water slops out of the tank.
func _wheels(dt: float) -> void:
	var now := -1
	for s: float in [Travel.AXLE, 0.0, -Travel.AXLE]:
		now = maxi(now, Ground.pool(sim.car + sim.forward() * s))
	if now >= 0 and not been.has(now):
		been[now] = true
		_lose(IN_POOL)
		_jolt()
		sim.speed *= 0.3
		hear("splash", -3.0, sim.car)
		var p := flat.truck.at(Vector3(0, 0.1, 1.6))
		flat.fx.cloud(p, 7, 0.9, Vector3(1.2, 0.8, 0.6), 1.6, 0.7, [Color(0.75, 0.86, 0.95), Color(0.30, 0.38, 0.50)])
	in_pool = now
	flat.truck.sink = move_toward(flat.truck.sink, 1.0 if now >= 0 else 0.0, dt * 3.0)
	if now >= 0:
		sim.speed = minf(sim.speed, 2.2)
