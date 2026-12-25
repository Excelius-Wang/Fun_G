extends RefCounted
## Acts out what rules.gd says happened. Every step waits on beat(), so a film and a test see the same thing as a player.
## It is kept short: only the blow itself is waited for. Walking home, falling over and running away go on behind the next act,
## and the next question. An act waits only for those it needs: whoever acts, and whom it is laid on.
signal beat(dt: float)
const Beast = preload("beast.gd")
const Dust = preload("fx.gd")
const Car = preload("res://actors/pickup/car.gd")
const BITES := {"small_0": Vector2(-3.35, 0.35), "small_1": Vector2(-3.2, 1.35), "small_2": Vector2(-1.5, 2.35)}   # where they reach the car, from its middle

var field
var board
var fx: Dust
var away := {}                        # by crab, or "car": how many things it still has to see through before it can act again
var busy: int:
	get:
		return away.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
var latest := {}                      # by thing that glides: the number of its newest glide


func _init(place, over) -> void:
	field = place
	board = over
	fx = place.fx


func rest(seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		left -= await beat


## Calls f with 0 to 1 every frame for so many seconds.
func glide(seconds: float, f: Callable) -> void:
	var gone := 0.0
	while gone < seconds:
		gone += await beat
		f.call(minf(gone / seconds, 1.0))


## The same for a thing that something else may take over: the newest glide has it.
func steer(thing: String, seconds: float, f: Callable) -> void:
	var mine: int = latest.get(thing, 0) + 1
	latest[thing] = mine
	await glide(seconds, func(u: float) -> void:
		if latest[thing] == mine:
			f.call(u))


## Goes on by itself, and whoever it is about is not free until it is done.
func behind(who: String, f: Callable) -> void:
	away[who] = away.get(who, 0) + 1
	await f.call()
	away[who] -= 1


func settled(all: Array) -> void:
	while all.any(func(id: String) -> bool: return away.get(id, 0) > 0):
		await beat


func together(jobs: Array) -> void:
	var left := [jobs.size()]
	for j: Callable in jobs:
		_job(j, left)
	while left[0] > 0:
		await beat


func _job(j: Callable, left: Array) -> void:
	await j.call()
	left[0] -= 1


static func soft(u: float) -> float:
	return u * u * (3.0 - 2.0 * u)


static func out(u: float) -> float:
	return 1.0 - pow(1.0 - u, 3.0)


func hear(title: String, db: float, at: Vector3, kinds := 1) -> void:
	field.sound.once(title, db, at, kinds)


## ---- one act after another

func play(tale: Array) -> void:
	var i := 0
	while i < tale.size():
		var e: Dictionary = tale[i]
		if e.act == "bite":            # as many as follow each other, one close behind the other
			var pack: Array = []
			while i < tale.size() and tale[i].act == "bite":
				pack.append(tale[i])
				i += 1
			await together(pack.map(func(b: Dictionary) -> Callable: return _bite.bind(b, pack.find(b) * 0.16)))
			continue
		i += 1
		if e.who != "":
			# The gun catches a crab on its way home, if that is the end of it. Everybody else has to be back in place
			var held_up: Array = e.get("hits", []).filter(func(h: Dictionary) -> bool: return h.left > 0 or e.act != "burst").map(func(h: Dictionary) -> String: return h.at)
			await settled(["car" if e.who in ["mina", "cal"] else e.who] + held_up + ([e.at] if e.has("at") else []))
			board.acts(e.who)
		match e.act:
			"ring":
				await _ring()
			"mend":
				await _mend(e)
			"shell":
				await _shell(e)
			"burst":
				await _burst(e)
			"swerve":
				await _rev()
			"guard":
				await _guard(e.who)
			"rear":
				behind("big", _rear)
				await rest(0.24)
			"ram":
				await settled(["car"])
				await _ram(e)
			"won":
				await rest(0.55)
			"lost":
				await _broken()


## ---- before it starts

## The car drives up to what looks like scrap, unless one has seen it before.
func intro(lines: Callable, brief := false) -> void:
	var pick = field.car
	for c: Beast in field.crabs.values():
		c.set_stance("flat")
		c.bury(true)
	if brief:
		await rest(0.35)
		await _wake()
		return
	var from := Vector2(16.5, 0.2)
	field.calm = field.LOOK + Vector2(1.2, 0.0)
	field.rolling = 1.0
	var last := [from]
	hear("sand", -14.0, Vector3(6, 0, 1))
	await glide(1.25, func(u: float) -> void:
		var e := 1.0 - pow(1.0 - u, 2.2)
		var at := from.lerp(field.CAR, e)
		var step: float = at.distance_to(last[0])
		last[0] = at
		pick.stand(at, field.HEADING - 0.22 * (1.0 - e))
		pick.roll(step, field.age, step * 40.0)
		field.rolling = clampf(step * 14.0, 0.0, 1.0)
		if step > 0.03 and fx.rng.randf() < 0.75:
			_track_dust(0.7 + step * 3.0))
	field.kick(-0.07, 0.0)
	field.rolling = 0.0
	fx.cloud(pick.position + Vector3(1.6, 0.1, 0.8), 6, 1.0, Vector3(1.4, 0.3, 0.8), 0.5, 1.1)
	field.calm = field.LOOK
	await rest(0.25)
	await lines.call(0)
	await _wake()
	await lines.call(1)


## What looked like things thrown away gets up on its legs.
func _wake() -> void:
	var ids := ["big", "small_0", "small_2", "small_1"]
	var big: Beast = field.crabs.big
	hear("creak", -8.0, big.position, 2)
	await glide(0.40, func(u: float) -> void: big.shiver = 0.012 + 0.03 * u)
	big.shiver = 0.0
	for id: String in ids:
		var c: Beast = field.crabs[id]
		c.bury(false)
		c.set_stance("flat")
		c.pose("carry", 0.42 if id == "big" else 0.28, "back")
		fx.cloud(c.position + Vector3(0, 0.1, 0.3), 9 if id == "big" else 4, 1.2 if id == "big" else 0.6, Vector3(1.6, 0.5, 0.9) * c.scale.x, 1.4)
		if id == "big":
			fx.star(c.position, 7.0, 0.30, Dust.SALT, 0.36)
			fx.bits(c.position, 12, 6.0, 0.24, ["f0ece2", "dfe2e8"], Dust.Kit.SALT)
			field.shake = 0.65
			hear("crust", -3.0, c.position, 2)
			await rest(0.32)
		else:
			hear("crust", -12.0, c.position, 2)
			await rest(0.09)
	await rest(0.15)
	await _shut()


## ---- the two in the car

func _aim(at: Vector3, seconds: float, small := false) -> void:
	var node: Node3D = field.car.car.small if small else field.car.car.turret
	var p: Vector3 = field.car.body.global_transform.affine_inverse() * at
	var from := node.rotation.y
	var to := atan2(p.x - node.position.x, p.z - node.position.z)
	if absf(angle_difference(from, to)) < 0.02:
		to = from
	elif not small:
		hear("turret", -10.0, field.car.position + Vector3(0, 1.5, 0))
	await steer("small" if small else "turret", seconds if to != from else 0.0, func(u: float) -> void: node.rotation.y = lerp_angle(from, to, soft(u)))


func _muzzle(small := false) -> Vector3:
	if small:
		return field.car.car.small.global_transform * Vector3(0, 0.23, 1.22)
	return field.car.car.barrel.global_transform * Vector3(0, 0.08, 2.52)


func _shell(e: Dictionary) -> void:
	var h: Dictionary = e.hits[0]
	var c: Beast = field.crabs[h.at]
	var at := _heart(h.at)
	_hush(field.car.position + Vector3(-1.0, 1.2, 0), 0.8, 0.16)
	_press(0.30, 1.13, Vector2(0.86, 0.62))
	_ready_clack()
	await _aim(at, 0.30)
	await rest(0.06)
	# The shot
	var m := _muzzle()
	var way := (at - m).normalized()
	board.spend_shell(e.load)
	hear("cannon", -0.5, m)
	field.flash = 0.35
	_spot(m)
	field.hush = 0.75
	field.shine_at(m, 1.0, 0.55)
	fx.tongue(m + way * 0.1, way, 4.6)
	fx.light(m + way, 9.0, 15.0, 0.18)
	fx.star(Vector3(m.x, 0.0, m.z), 7.5, 0.24, Dust.SALT, 0.36)
	for i in 12:   # the smoke that stays where the fire was
		var u := i / 11.0
		fx.puff(m + way * lerpf(0.2, 2.6, u) + fx.any(0.14), fx.r(0.9, 1.4) * (1.25 - 0.55 * u), way * fx.r(1.0, 5.0) * (0.3 + u) + fx.any(0.7) + Vector3(0, 0.55, 0), fx.r(0.5, 1.1), Dust.POWDER)
	fx.cloud(Vector3(m.x, 0.15, m.z), 6, 0.8, Vector3(2.2, 0.2, 1.0), 0.6, 0.8)
	fx.bits(field.car.car.turret.global_transform * Vector3(0.3, 0.5, -0.9), 1, 5.0, 0.30, ["d99a45"], Dust.Kit.BRONZE, Vector3(0.5, 1.4, 0.8))   # the empty case
	_recoil()
	field.kick(0.17, 0.03)
	field.shake = 1.0
	_press(0.10, 1.0, field.focus)
	field.calm = field.LOOK + Vector2(-0.8, 0.0)
	if e.load == "pierce":      # thin and fast, and it does not stop at whom it hits
		fx.streak(m + way * 2.0, at + way * 7.0, 0.22, 0.13)
	else:
		fx.streak(m + way * 2.0, at, 0.30, 0.09)
	await rest(0.065)
	# The blow
	_blink(c, 0.10, 1.0 if h.part == "door" and e.load == "plain" else -1.0)      # whoever is hit inside stands dark before the light
	_spot(at)
	var side := way * Vector3(1, 0, 1)
	if e.load == "pierce":
		_through(at, way, h.at == "big")
		var clear := Vector3(-2.2, 0, 0) if h.at == "big" and h.part == "door" else Vector3.ZERO      # over the empty shell, off the little eye above the door
		board.pop(at + clear, h.harm, "pierced" if h.part == "door" else "heavy", 2.6 if h.at == "big" else 1.9, 0.09)
		if h.left > 0:
			c.pose("hurt", 0.06, "snap")
			behind(h.at, _shove.bind(c, side * 0.55, 0.12))
			behind(h.at, _back_to.bind(c, "shut" if h.part == "door" else "rear", 0.40))
	elif h.part == "door":
		_glance(at + Vector3(0.3, 0.1, 0.3), way)
		hear("door", 1.0, at, 2)
		field.freeze = 0.06
		field.shake = 0.9
		board.pop(at, h.harm, "blunt", 1.9)
		c.shiver = 0.06
		c.pose("hurt", 0.06, "snap")
		behind(h.at, _shove.bind(c, side * 0.45, 0.16))
		behind(h.at, _still.bind(c, 0.30))
		behind(h.at, _back_to.bind(c, "shut", 0.40))
	else:
		var size := 6.0 if h.at == "big" else 4.2
		field.shine_at(at, 1.7, 0.60)
		field.stark = true
		fx.light(at + Vector3(0, 1.0, 1.0), 10.0, 14.0, 0.45)
		fx.blast(at + Vector3(0.1, 0, 0.3), size)
		fx.sparks(at, 22, 12.0)
		fx.bits(at, 10, 9.0, 0.20, ["b3452f", "7a2f33", "e8c3a4"], Dust.Kit.SHELL)
		field.pit(Vector3(at.x, 0, at.z), 1.25)
		fx.bits(Vector3(at.x, 0.1, at.z), 16, 9.0, 0.34, ["f0ece2", "dfe2e8"], Dust.Kit.SALT)
		hear("blast", 1.0, at)
		field.freeze = 0.05
		field.shake = 1.3
		board.pop(at, h.harm, "strong" if h.at == "big" else "heavy", size * 1.16 - at.y, 0.07)   # rides up on the fire, once the blow itself has been seen
	if h.left <= 0:
		behind(h.at, _beaten.bind(h.at, side, 1.0 if e.load == "plain" else 0.7))
	board.hurt(h.at, h.left)
	_clear(0.10, 0.40)
	await rest(0.36)
	field.calm = field.LOOK
	_aim(field.car.body.global_transform * Vector3(0, 1.8, 9.0), 0.5)


## The shade around a blow lifts again.
func _clear(after: float, seconds: float) -> void:
	await rest(after)
	var from: float = field.hush
	await steer("hush", seconds, func(u: float) -> void: field.hush = from * (1.0 - soft(u)))


func _ready_clack() -> void:
	await rest(0.16)
	hear("breech", -7.0, field.car.position + Vector3(0, 1.6, 0))


## In at the front as a small bright hole, out at the back as a spray of fire that lies along the shot.
func _through(at: Vector3, way: Vector3, large: bool) -> void:
	var out_at := at + way * (2.3 if large else 1.1)
	field.shine_at(at, 0.9, 0.42, Color(1.0, 0.80, 0.50))
	field.stark = true
	fx.light(out_at + Vector3(0, 0.4, 0.6), 9.0, 12.0, 0.24)
	fx.star(at, 3.4, 0.14, Dust.ARC)
	fx.tongue(out_at, way, 5.2 if large else 3.6, 0.20, false)
	fx.sparks(at, 10, 6.0, -way + Vector3(0, 0.7, 0.3))
	fx.sparks(out_at, 26, 13.0, way + Vector3(0, 0.25, 0.1))
	fx.bits(out_at, 7, 8.0, 0.16, ["e9d6aa", "b4492d", "7a2f33"], Dust.Kit.PAINT, way + Vector3(0, 0.6, 0.2))
	for i in 7:      # what the shot drags along behind it
		fx.puff(out_at + way * i * 0.55 + fx.any(0.12), fx.r(0.55, 0.85) * (1.0 - 0.08 * i), way * fx.r(2.0, 5.0) + Vector3(0, 0.5, 0), fx.r(0.35, 0.65), Dust.POWDER)
	hear("door" if large else "bang", -1.0, at, 2)
	hear("ping", -4.0, out_at, 3)
	field.freeze = 0.06
	field.shake = 1.0
	var far := Vector3(out_at.x - 5.5, 0.0, out_at.z + way.z * 5.5)
	await rest(0.10)
	fx.star(far, 2.6, 0.18, Dust.SALT, 0.36)      # and goes into the pan a long way behind
	fx.cloud(far, 4, 0.7, Vector3(0.9, 0.3, 0.4), 1.7, 0.8)


## Everybody down and the steel shutters to.
func _guard(who: String) -> void:
	board.cover.append(who)
	var at: Vector3 = field.car.transform * Vector3(0.6, 1.2, 0.2)
	hear("breech", -6.0, at)
	field.kick(0.02, 0.0)
	await rest(0.10)
	hear("slam", -9.0, at)
	field.kick(-0.03, 0.02)
	field.shine_at(at, 0.35, 0.22, Color(0.80, 0.95, 1.0))
	fx.star(at + Vector3(-0.8, 0.1, 0.5), 2.6, 0.12, Dust.ARC)
	fx.cloud(field.car.position + Vector3(0, 0.1, 0.9), 5, 0.6, Vector3(1.8, 0.1, 0.5), 0.4, 0.6)
	board.word(field.car.position + Vector3(-0.4, 2.9, 0), "fight.guarding")
	await rest(0.20)


## Iron on iron at a slant. The shell goes off into the sky and bursts a long way out on the lake.
func _glance(at: Vector3, way: Vector3) -> void:
	field.shine_at(at, 1.2, 0.34, Color(1.0, 0.84, 0.56))
	fx.light(at, 7.0, 10.0, 0.2)
	fx.star(at, 5.2, 0.20)
	fx.sparks(at, 26, 9.0, Vector3(-0.2, 1.0, 0.4))
	fx.bits(at, 8, 6.5, 0.16, ["e9d6aa", "b4492d", "3d8784"], Dust.Kit.PAINT, Vector3(0.5, 1.0, 0.4))
	fx.cloud(Vector3(at.x, 0.1, at.z), 6, 0.9, Vector3(1.6, 0.3, 0.8), 0.9, 0.8)
	var off := (Vector3(way.x, 0, way.z).normalized() * 0.8 + Vector3(0, 1.0, 0)).normalized()
	await rest(0.02)
	for i in 3:
		fx.streak(at + off * i * 3.0, at + off * (i * 3.0 + 3.4), 0.22 - 0.05 * i, 0.07)
		await rest(0.03)
	await rest(0.35)
	var far := Vector3(at.x - 5.0, 0.0, -9.0)
	fx.star(far + Vector3(0, 0.9, 0), 1.5, 0.12)
	fx.cloud(far, 6, 0.8, Vector3(0.5, 0.2, 0.2), 1.9, 1.3)


## Everything but one spot falls back into the shade, or comes out of it again.
func _hush(at: Vector3, how: float, seconds: float) -> void:
	var from: float = field.hush
	_spot(at)
	await steer("hush", seconds, func(u: float) -> void: field.hush = lerpf(from, how, soft(u)))


func _spot(at: Vector3) -> void:
	field.post.set_shader_parameter("spot", field.at_pixel(at) / Vector2(field.W, field.H))


## Where a blow lands.
func _heart(id: String) -> Vector3:
	return field.crabs[id].heart()


func _recoil() -> void:
	var b: Node3D = field.car.car.barrel
	var home := Vector3(0, 0.33, 0.74)
	steer("barrel", 0.55, func(u: float) -> void: b.position = home - Vector3(0, 0, 0.62 * (1.0 - soft(clampf((u - 0.12) / 0.88, 0.0, 1.0)))))


## Holds the camera on a point of the window while it comes nearer or goes back.
func _press(seconds: float, to: float, where: Vector2) -> void:
	var from: float = field.zoom
	field.focus = where
	await steer("zoom", seconds, func(u: float) -> void: field.zoom = lerpf(from, to, soft(u)))


## Lights up at once and stays so while everything stands still on the blow.
func _blink(c: Beast, seconds: float, how := 1.0) -> void:
	var lit := func(u: float) -> void:
		for m: ShaderMaterial in c.materials():
			m.set_shader_parameter("hit", how * (1.0 - u))
	lit.call(0.0)
	await glide(seconds, lit)


func _still(c: Beast, seconds: float) -> void:
	var from := c.shiver
	await glide(seconds, func(u: float) -> void: c.shiver = from * (1.0 - u))


func _shove(c: Beast, by: Vector3, seconds: float) -> void:
	var from := c.position
	await glide(seconds, func(u: float) -> void:
		if c.held:      # beaten in the meantime, it goes its own way
			c.position = from + by * out(u))
	await rest(0.1)
	await glide(0.35, func(u: float) -> void:
		if c.held:
			c.position = (from + by).lerp(from, soft(u)))


## One long sweep from the nearest to the farthest, and the salt spouts all along it.
func _burst(e: Dictionary) -> void:
	var hits: Array = e.hits.duplicate()
	hits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return field.crabs[a.at].position.x > field.crabs[b.at].position.x)
	_hush(_heart(hits[0].at), 0.5, 0.10)
	await _aim(_heart(hits[0].at), 0.10, true)
	var node: Node3D = field.car.car.small
	var before := _heart(hits[0].at)
	for n in hits.size():
		var h: Dictionary = hits[n]
		var c: Beast = field.crabs[h.at]
		var at := _heart(h.at)
		var some := 4 if h.at == "big" or n == 0 else 3
		for i in some:
			at = _heart(h.at)      # it may be on its way home
			var to := before.lerp(at, minf(1.0, (i + 1.0) / 2.0)) + fx.any(0.30 if h.at == "big" else 0.16)
			var here: Vector3 = field.car.body.global_transform.affine_inverse() * to
			node.rotation.y = atan2(here.x - node.position.x, here.z - node.position.z)
			var m := _muzzle(true)
			var way := (to - m).normalized()
			fx.tongue(m, way, fx.r(1.9, 2.9), 0.06, false)
			fx.light(m, 4.0, 7.0, 0.06)
			fx.streak(m.lerp(to, fx.r(0.10, 0.45)), to, 0.26, 0.05)
			field.shine_at(m, 0.55, 0.20)
			_spot(to)
			fx.bits(m + Vector3(0.1, 0.05, 0.2), 1, 3.0, 0.06, ["d99a45"], Dust.Kit.BRONZE, Vector3(0.5, 1.0, 0.6))
			hear("shot", -5.0, m, 3)
			field.kick(0.009, 0.004)
			field.shake = maxf(field.shake, 0.32)
			if h.part == "door" and i > 0:
				fx.star(to, 2.2, 0.10)
				fx.sparks(to, 4, 6.0, Vector3(0.9, 0.9, 0.3))
				hear("ping", -9.0, to, 3)
				c.shiver = 0.03
			elif i > 0:
				fx.star(to, fx.r(1.6, 2.3), 0.09)
				if i % 2:
					_blink(c, 0.05, 0.6)
			_spout(Vector3(to.x + fx.r(-0.5, 0.5), 0.05, to.z + fx.r(0.1, 0.7)))
			await rest(0.044)
		before = at
		c.shiver = 0.0
		board.pop(at, h.harm, "blunt" if h.harm == 0 else "")
		board.hurt(h.at, h.left)
		if h.left <= 0:
			behind(h.at, _beaten.bind(h.at, Vector3(-1, 0, -0.1), 0.6))
		elif h.part == "belly":
			c.pose("hurt", 0.10, "snap")
			behind(h.at, _shove.bind(c, Vector3(-0.35, 0, 0), 0.14))
			behind(h.at, _back_to.bind(c, "rear", 0.30))
	_clear(0.0, 0.25)
	await rest(0.26)
	_aim(field.car.body.global_transform * Vector3(-0.6, 1.4, 9.0), 0.4, true)


## A bullet in the crust throws up a thin jet of salt.
func _spout(at: Vector3) -> void:
	for n in 3:
		fx.puff(at + Vector3(0, 0.15 * n, 0), 0.62 - 0.12 * n, Vector3(fx.r(-0.3, 0.3), 2.6 + 3.2 * n, 0), fx.r(0.30, 0.46), Dust.WAKE)


func _back_to(c: Beast, stance: String, after: float) -> void:
	await rest(after)
	if c.held:
		c.pose(stance, 0.3)


## Cal has put it in reverse and waits for the right moment.
func _rev() -> void:
	hear("rev", -4.0, field.car.position)
	field.kick(-0.05, 0.0)
	field.rolling = 1.0
	await glide(0.26, func(_u: float) -> void:
		field.car.roll(-0.16, field.age, 6.0)
		if fx.rng.randf() < 0.6:
			_track_dust(1.0))
	field.rolling = 0.0


func _track_dust(size: float) -> void:
	for s: float in [-1.0, 1.0]:
		var p: Vector3 = field.car.transform * Vector3(s * Car.TRACK.x, 0.15, Car.TRACK.z - 0.6)
		fx.puff(p + fx.any(0.2), size * fx.r(0.6, 1.1), Vector3(fx.r(0.6, 2.4), fx.r(0.4, 1.4), fx.r(-0.4, 0.8)), fx.r(0.5, 1.0))


## Mina leans on the horn and finds the note that the door shakes to. The loose salt finds it first.
func _ring() -> void:
	var c: Beast = field.crabs.big
	var a: Vector3 = field.car.transform * Vector3(0, 1.0, 2.6)
	var b := _heart("big")
	hear("horn", -7.0, a)
	field.kick(-0.02, 0.0)
	for n in 8:
		fx.wave(a, b, 1.7 + n * 0.12, 0.34)
		field.hum = Vector4(c.position.x, c.position.z, minf(1.0, n * 0.22), 3.4 + n * 0.55)
		c.shiver = 0.010 + 0.011 * n
		if n > 1:
			fx.puff(c.transform * Vector3(fx.r(-0.9, 0.9), 0.1, 1.2), fx.r(0.3, 0.5), Vector3(0, 1.3, 0.3), 0.4)
		if n == 3:
			hear("rattle", -3.0, b)
		for id: String in ["small_0", "small_1", "small_2"]:
			var s: Beast = field.crabs[id]
			if s.visible and not s.air:
				s.shiver = 0.02
		await rest(0.062)
	field.hum = Vector4.ZERO
	hear("door", -4.0, b, 2)
	field.shine_at(b, 0.7, 0.26, Color(0.80, 0.95, 1.0))
	fx.star(b + Vector3(0.4, 0.3, 0.2), 4.2, 0.18)
	fx.star(Vector3(c.position.x, 0, c.position.z + 0.6), 6.5, 0.28, Dust.SALT, 0.36)
	fx.sparks(b, 12, 6.0)
	fx.cloud(c.position + Vector3(0.6, 0.1, 0.6), 6, 0.9, Vector3(1.2, 0.4, 0.8), 1.2)
	field.shake = 0.7
	field.freeze = 0.04
	c.shiver = 0.0
	for id: String in ["small_0", "small_1", "small_2"]:
		field.crabs[id].shiver = 0.0
	c.pose("rear", 0.18, "back")
	board.word(c.position + Vector3(5.4, 4.4, 0), "fight.loose")      # beside the claw, its face stays free
	await rest(0.34)


func _mend(e: Dictionary) -> void:
	board.spend_patch()
	var at: Vector3 = field.car.transform * Vector3(1.05, 0.95, 0.55)
	hear("wrench", -6.0, at)
	for i in 5:
		var spot := at + Vector3((i - 2) * 0.16, 0.05 * (i % 2), 0)
		fx.light(spot + Vector3(0, 0.2, 0.6), fx.r(3.0, 6.0), 6.0, 0.07, Color(0.62, 0.84, 1.0))
		fx.star(spot, fx.r(1.3, 2.1), 0.08, Dust.ARC)
		fx.sparks(spot, 7, 4.2, Vector3(-0.2, 0.8, 0.8))
		if i % 2 == 0:
			hear("weld", -12.0, spot, 2)
		await rest(0.06)
	board.pop(field.car.position + Vector3(-0.4, 1.9, 0), e.gain, "gain")
	board.car_now(e.car)
	field.kick(0.03, 0.0)
	await rest(0.26)


## ---- the crabs

func _bite(e: Dictionary, wait: float) -> void:
	await rest(wait)
	await settled([e.who, "car"])
	board.acts(e.who)
	var c: Beast = field.crabs[e.who]
	var home := Vector2(c.position.x, c.position.z)
	var turn := c.rotation.y
	var to: Vector2 = field.CAR + BITES[e.who]
	var look := atan2(field.CAR.x - to.x, field.CAR.y - to.y)
	hear("skitter", -8.0, c.position, 2)
	var far := home.distance_to(to)
	c.pose("rear", 0.10)
	await glide(0.10 + far * 0.026, func(u: float) -> void:
		c.go(home.lerp(to, u * u * (2.0 - u)), lerp_angle(turn, look, soft(u)))
		fx.puff(c.position + Vector3(-0.2, 0.05, 0.1), 0.38, Vector3(-0.8, 0.6, 0), 0.35))
	# A hop, and the claws shut on the bumper
	c.pose("run", 0.07, "snap")
	await glide(0.09, func(u: float) -> void: c.position.y = sin(u * PI * 0.5) * 0.55)
	var at := c.transform * Vector3(0, 0.9, 1.6)
	c.pose("strike", 0.04, "snap")
	fx.snip(at + Vector3(0.1, 0.1, 0), 3.0, Vector3(1, 0, 0))
	_strike(at, e, 0.35)
	behind(e.who, _go_home.bind(c, home, turn, 0.20 + far * 0.04))
	await rest(0.10)


## Back to where it stood, while the others go on. If it is beaten on the way it never gets there.
func _go_home(c: Beast, home: Vector2, turn: float, seconds: float, stance := "carry") -> void:
	await rest(0.05)
	if not c.held:
		return
	var high := c.position.y
	c.pose(stance, 0.18)
	await glide(0.10, func(u: float) -> void:
		if c.held:
			c.position.y = high * (1.0 - u))
	if not c.held:
		return
	c.position.y = 0.0
	var from := Vector2(c.position.x, c.position.z)
	var look := c.rotation.y
	hear("skitter", -12.0, c.position, 2)
	await glide(seconds, func(u: float) -> void:
		var v := soft(u)
		if c.held:
			c.go(from.lerp(home, v), lerp_angle(look, turn, clampf(v * 1.4 - 0.4, 0.0, 1.0))))


func _strike(at: Vector3, e: Dictionary, force: float) -> void:
	if force > 0.5:
		fx.star(at, 7.0, 0.20)
	field.shine_at(at, 0.45 + 0.9 * force, 0.18 + 0.25 * force)
	fx.sparks(at, roundi(6 + force * 16), 4.0 + force * 5.0, Vector3(-0.5, 0.8, 0.5))
	fx.light(at, 2.0 + force * 4.0, 5.0, 0.10)
	hear("bang", -8.0 + force * 8.0, at, 3)
	field.kick(-0.05 * force, 0.10 * force)
	field.shake = maxf(field.shake, 0.35 + force * 0.8)
	board.pop(field.car.position + Vector3(-0.8, 2.1, 0), e.harm, "ours")
	board.car_now(e.car)


func _shut() -> void:
	var c: Beast = field.crabs.big
	c.pose("shut", 0.0)
	var wait: float = c.landing()
	if wait > 0.3:      # it has to take the door off its back first
		hear("creak", -8.0, c.position, 2)
		await rest(0.24)
		hear("snap", -7.0, c.position, 2)
		wait -= 0.24
	await rest(wait)
	var at: Vector3 = c.sill_at()
	hear("slam", -2.0, at)
	field.shake = maxf(field.shake, 0.55)
	fx.star(at, 4.6, 0.24, Dust.SALT, 0.36)
	_salt(at)
	await rest(0.12)


## A door hits the flat: salt rolls away along the ground to both sides, and thin jets of it leap up beside the door.
func _salt(at: Vector3) -> void:
	var foot := at + Vector3(0, sin(field.tilt), cos(field.tilt)) * 1.7      # before the door, not behind it
	for half: float in [-1.0, 1.0]:
		for i in 5:
			var u := i / 4.0
			fx.puff(foot + Vector3(half * (0.55 + 0.35 * u), 0.10, 0.15 * u), 0.95 - 0.40 * u, Vector3(half * (1.6 + 3.4 * u), 0.55 - 0.25 * u, 0.25), 0.50 + fx.r(0.0, 0.18), Dust.WAKE)
		for i in 4:
			var v := Vector3(half * (0.9 + 0.8 * i), 5.2 - 0.9 * i, 0.0) * fx.r(0.85, 1.1)
			for n in 3:
				fx.puff(foot + Vector3(half * 0.75, 0.1, 0), 0.30 - 0.07 * n, v * (1.0 - 0.22 * n), fx.r(0.34, 0.50), Dust.WAKE)
	for i in 5:
		fx.puff(foot + Vector3(fx.r(-0.7, 0.7), 0.05, 0.1), 0.42, Vector3(fx.r(-0.9, 0.9), 0.35, 0.3), 0.42, Dust.WAKE, 0.04)


## Throws its door up, to run with its next turn. If Mina has shaken it open before, it only digs in.
func _rear() -> void:
	var c: Beast = field.crabs.big
	hear("rattle", -6.0, c.position)
	if c.door == "up":
		c.shiver = 0.03
		_still(c, 0.24)
	c.pose("rear", 0.24, "back")
	fx.cloud(c.transform * Vector3(0, 0.1, 1.2), 5, 0.7, Vector3(1.2, 0.3, 0.7), 1.2)
	await rest(0.20)
	hear("snap", -4.0, c.transform * Vector3(0.9, 2.0, 0.8), 2)
	field.shake = maxf(field.shake, 0.25)


func _ram(e: Dictionary) -> void:
	var c: Beast = field.crabs.big
	var pick = field.car
	var home := Vector2(c.position.x, c.position.z)
	var turn := c.rotation.y
	var to: Vector2 = field.CAR + Vector2(-7.0, -0.6)      # its claw reaches far ahead of it
	var look := atan2(field.CAR.x - to.x, field.CAR.y - to.y)
	c.pose("run", 0.14, "in")
	hear("skitter", -2.0, c.position, 2)
	await glide(0.20, func(u: float) -> void: c.go(home + Vector2(-0.7, 0) * soft(u)))
	fx.star(c.position + Vector3(-0.8, 0, 0.3), 5.5, 0.26, Dust.SALT, 0.36)   # it kicks off
	var dash := func(u: float) -> void:
		var v := u * u * (1.6 - 0.6 * u)
		c.go((home + Vector2(-0.7, 0)).lerp(to, v), lerp_angle(turn, look, soft(u)))
		c.position.y = absf(sin(u * PI * 3.0)) * 0.12
		field.shake = maxf(field.shake, 0.25 + 0.2 * u)
		for n in 2:
			fx.puff(c.position + Vector3(fx.r(-1.6, -0.4), 0.1, fx.r(-0.8, 0.8)), fx.r(0.6, 1.1), Vector3(-2.4, 1.2, 0), 0.5)
	field.calm = field.LOOK + Vector2(0.9, 0.0)
	await glide(0.30, dash)
	var at: Vector3 = c.position + c.FIST_AT
	if e.dodged:
		# The car slides out from under it and only the flank is scraped
		hear("slide", -2.0, pick.position)
		field.rolling = 1.0
		var slide := func(u: float) -> void:
			var v := out(u)
			pick.stand(field.CAR + Vector2(2.1, 1.7) * v, field.HEADING + 0.55 * v)
			pick.roll(-0.10 * (1.0 - u), field.age, 5.0)
			_track_dust(1.0)
		var past := func(u: float) -> void:
			c.go(to + Vector2(2.6, -0.9) * soft(u))
		_strike(at + Vector3(0.6, 0, 0.6), e, 0.35)
		c.pose("strike", 0.0)      # the claw snaps shut on nothing
		fx.snip(at + Vector3(0.7, 0.1, 0), 3.0, Vector3(1, 0, 0))
		await together([glide.bind(0.28, slide), glide.bind(0.30, past)])
		field.rolling = 0.0
		c.pose("hurt", 0.12)   # it has run into nothing
		hear("slam", -10.0, c.position)
		await rest(0.22)
		behind("big", _hide.bind(c, home, turn))
		behind("car", _drive_back)
	else:
		c.pose("strike", 0.06, "snap")
		_strike(at, e, 1.0)
		field.stark = true
		_spot(at)
		field.hush = 0.8
		_clear(0.06, 0.30)
		field.freeze = 0.05
		field.shake = 1.2
		fx.star(Vector3(at.x, 0, at.z), 9.0, 0.30, Dust.SALT, 0.36)
		fx.cloud(Vector3(at.x, 0.2, at.z), 8, 1.1, Vector3(1.4, 0.5, 1.0), 1.4)
		fx.bits(at, 9, 7.0, 0.17, ["4a9a94", "e9d6aa", "4b4351"], Dust.Kit.PAINT, Vector3(-0.3, 1.0, 0.5))
		var thrown := func(u: float) -> void:
			var v := sin(minf(1.0, u * 1.6) * PI * 0.5) * (1.0 - soft(clampf((u - 0.45) / 0.55, 0.0, 1.0)))
			pick.stand(field.CAR + Vector2(1.25, 0.12) * v, field.HEADING - 0.08 * v)
			if u < 0.35:
				_track_dust(0.9)
		behind("car", glide.bind(0.75, thrown))
		await rest(0.34)
		behind("big", _hide.bind(c, home, turn))
	field.calm = field.LOOK


## Back to its place, and the door to.
func _hide(c: Beast, home: Vector2, turn: float) -> void:
	await _go_home(c, home, turn, 0.62, "rear")
	if c.held:
		await _shut()


## Cal rolls back into line behind the crab's back.
func _drive_back() -> void:
	await glide(0.66, func(u: float) -> void:
		field.car.stand(field.CAR + Vector2(2.1, 1.7) * (1.0 - soft(u)), field.HEADING + 0.55 * (1.0 - soft(u)))
		field.car.roll(0.03, field.age, 2.0))


## Loses what it carried, and with it all its courage.
func _beaten(id: String, way: Vector3, force: float) -> void:
	var c: Beast = field.crabs[id]
	var size := c.scale.x
	c.held = false
	c.shiver = 0.0
	var flat := Basis.from_euler(Vector3(-PI / 2 + fx.r(-0.10, 0.10), fx.r(-0.5, 0.5), 0.0))
	var up := (4.2 if id == "big" else 5.2) * (0.8 + 0.3 * force)
	var aside := fx.r(0.3, 1.0) if id == "big" else way.x * 1.2 + fx.r(-0.6, 1.4)      # the door stays behind, clear of the one that runs
	fx.throw(c.plate, Vector3(aside, up, fx.r(0.6, 1.8)), Vector3(fx.r(7, 11), fx.r(-3, 3), fx.r(-4, 4)), flat, func(where: Vector3, knock: int, lies: bool) -> void:
		hear("door" if id == "big" else "lid", -4.0 if lies and id == "big" else -5.0 - knock * 4.0, where, 2)
		var down := Vector3(where.x, 0.05, where.z)
		fx.cloud(down, 6 if lies and id == "big" else 3, 0.7 * size + 0.2, Vector3(1.5, 0.2, 0.8) if lies else Vector3(0.9, 0.2, 0.6), 0.7)
		if id == "big" and (lies or knock == 1):
			field.shake = maxf(field.shake, 0.5 if lies else 0.25))
	var from := c.position
	var turn := c.rotation
	c.pose("hurt", 0.08, "snap")
	c.air = true
	var high := 0.0 if id == "big" else 1.5 * force + 0.6      # the big one is drawn with its legs in the air already
	var over := TAU if id != "big" else 0.0
	await glide(0.46 if id == "big" else 0.42, func(u: float) -> void:
		c.position = from + way * (2.0 if id == "big" else 1.7) * out(u) + Vector3(0, sin(u * PI) * high, 0)
		c.rotation.x = turn.x - over * u + (0.5 * sin(u * PI) if id == "big" else 0.0))
	c.rotation = turn
	c.position.y = 0.0
	c.air = false
	hear("crust", -6.0, c.position, 2)
	fx.cloud(c.position, 6 if id == "big" else 3, 0.8 * size + 0.2, Vector3(1.4, 0.2, 0.9) * size, 0.8)
	c.pose("down", 0.10, "snap")
	await rest(0.12)
	await _flee(c, id)


func _flee(c: Beast, id: String) -> void:
	c.pose("bare", 0.35, "back")
	c.mood = 2.4
	await rest(0.36 if id == "big" else 0.16)
	var from := Vector2(c.position.x, c.position.z)
	var to := Vector2(-18.0 if id == "big" else -15.5, from.y - 1.2 + fx.r(-1.0, 1.0))
	var turn := c.rotation.y
	hear("skitter", -5.0 if id == "big" else -10.0, c.position, 2)
	var far := from.distance_to(to)
	await glide(far / (11.5 if id == "big" else 13.0), func(u: float) -> void:
		c.go(from.lerp(to, u * (0.35 + 0.65 * u)), lerp_angle(turn, -PI / 2, minf(1.0, u * 4.0)))
		c.position.y = absf(sin(u * far * 1.6)) * 0.07
		if fx.rng.randf() < 0.45:
			fx.puff(c.position + Vector3(0.5, 0.05, 0), fx.r(0.4, 0.7), Vector3(1.0, 0.7, 0), 0.6))
	c.hide()


## Nothing left to drive with.
func _broken() -> void:
	field.kick(0.10, 0.12)
	fx.cloud(field.car.transform * Vector3(0, 1.5, 1.7), 8, 0.9, Vector3(0.6, 0.6, 0.6), 1.6, 1.4, Dust.SOOT)
	field.smoking = true
	hear("bang", 0.0, field.car.position, 3)
	for id: String in field.crabs:
		var c: Beast = field.crabs[id]
		if c.visible and c.held:
			c.pose("rear", 0.3, "back")
			c.mood = 3.0
	await rest(0.8)
