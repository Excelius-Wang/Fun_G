extends SceneTree
## The first fight without a window: the figures against the paper trial, every way of playing it,
## and the whole thing as it is shown, by the keys, in both languages.
const Rules = preload("res://battle/rules.gd")
const Fight = preload("res://battle/fight.gd")
const DT := 1.0 / 30.0
var checks := 0
var failures := 0


func expect(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", what)


## Plays to the end. how takes the rules and gives [Mina's order, Cal's order] as "act", or "plain" and "pierce" for the cannon,
## each laid on the big one if there is a choice, or with a - behind it on a small one. Returns turns, rounds and harm.
func run(how: Callable) -> Array:
	var r := Rules.new()
	var harm := 0
	while r.over().is_empty() and r.turn < 13:
		var o: Array = how.call(r)
		var orders := {}
		for i in 2:
			var word: String = o[i].trim_suffix("-")
			var small := r.alive().filter(func(id: String) -> bool: return id != "big")
			var at: String = "big" if (r.foe("big").life > 0 and not o[i].ends_with("-")) or small.is_empty() else small[-1 if i else 0]
			orders[["mina", "cal"][i]] = {"act": "shell" if word in ["plain", "pierce"] else word, "load": word if word in ["plain", "pierce"] else "", "at": at}
		for e: Dictionary in r.play(orders):
			harm += e.get("harm", 0)
	return [r.turn, Rules.ROOM - r.rounds(), harm]


func _initialize() -> void:
	_figures()
	_every_way()
	await process_frame
	root.content_scale_size = Vector2i(1280, 720)
	for locale in ["zh_CN", "en"]:
		TranslationServer.set_locale(locale)
		for how in ["won", "lost"]:
			await _whole(how)
	await _again()
	await _in_game()
	print("Fight checks: ", checks, " failures: ", failures)
	quit(1 if failures else 0)


func _figures() -> void:
	var crowd := func(r: Rules) -> bool: return r.alive().any(func(i: String) -> bool: return i != "big")
	# The table in studies/first-fight/README.md
	var ways := {
		"plain at once, gun for the small": [func(r: Rules) -> Array: return ["plain" if r.foe("big").life > 0 else "", "burst-"], [2, 2, 0]],
		"piercing at once, gun for the small": [func(r: Rules) -> Array: return ["pierce" if not r.open else "", "burst-" if crowd.call(r) else "burst"], [2, 1, 0]],
		"horn and plain at once": [func(r: Rules) -> Array: return ["ring" if r.turn == 1 else "", "plain" if r.turn == 1 else "burst-"], [2, 1, 120]],
		"small ones first, then wait": [func(r: Rules) -> Array: return ["guard", "burst-" if crowd.call(r) else "plain" if r.open else "guard"], [2, 1, 0]],
		"no shell, horn": [func(r: Rules) -> Array: return ["guard" if r.open or crowd.call(r) else "ring", "burst-" if crowd.call(r) else "burst"], [4, 0, 60]],
		"no shell, no horn": [func(r: Rules) -> Array: return ["guard", "burst-" if crowd.call(r) else "burst"], [6, 0, 120]],
		"only guarding": [func(r: Rules) -> Array: return ["guard", "swerve"], [5, 0, 320]],
	}
	for name: String in ways:
		var got := run(ways[name][0])
		print("  %-38s turns %d  rounds %d  harm %d" % [name, got[0], got[1], got[2]])
		expect(got == ways[name][1], "%s gives %s, the table says %s" % [name, got, ways[name][1]])
	# What the two may and may not do with the same things in one turn
	var r := Rules.new()
	expect(r.act("mina", {"act": "shell", "load": "plain", "at": "big"}).hits[0].harm == 40 and r.bar("shell") == "used", "a weapon serves two in one turn")
	expect(r.act("cal", {"act": "shell", "load": "pierce", "at": "big"}).is_empty() and r.shells == {"plain": 4, "pierce": 3}, "the second shot was fired after all")
	expect(r.act("cal", {"act": "burst", "at": "big"}).hits == [{"at": "big", "harm": 0, "part": "door", "left": 80}], "bullets go through the door")
	r.answer()
	expect(r.bar("shell") == "" and r.used.is_empty(), "the weapon is not free again next turn")
	expect(r.act("mina", {"act": "swerve"}).is_empty() and r.act("cal", {"act": "ring"}).is_empty(), "somebody does what only the other can")
	expect(r.act("cal", {"act": "burst", "at": "small_1"}).hits.size() == 3, "the fan does not take in a whole rank")
	r = Rules.new()
	r.open = true
	expect([r.takes("ram", 120), r.takes("bite", 40)] == [120, 40], "blows do not do what they say")
	r.act("cal", {"act": "swerve"})
	r.act("mina", {"act": "guard"})
	expect([r.takes("ram", 120), r.takes("bite", 40)] == [20, 20], "swerving and guarding do not go together")
	r.shells = {"plain": 0, "pierce": 1}
	expect(r.bar("shell") == "" and r.bar("shell", "plain") == "none", "the cannon does not know what it has")


## Everything that can be ordered now.
func _orders(r: Rules, who: String) -> Array:
	var out := [{"act": ""}]
	for a: String in Rules.ACTS[who]:
		if not r.bar(a).is_empty():
			continue
		if not a in Rules.WEAPONS:
			out.append({"act": a})
		for at: String in r.targets(a):
			for l: String in (["plain", "pierce"] if a == "shell" else [""]):
				if a != "shell" or r.bar(a, l).is_empty():
					out.append({"act": a, "at": at, "load": l})
	return out


## Every order that can be given, four turns deep. States met twice are looked at once.
func _every_way() -> void:
	var seen := {}
	var todo: Array[Rules] = [Rules.new()]
	var ends := {"won": 0, "lost": 0}
	var soonest := 99
	while not todo.is_empty():
		var r: Rules = todo.pop_back()
		for m: Dictionary in _orders(r, "mina"):
			var half: Rules = r.copy()
			half.act("mina", m)
			for c: Dictionary in _orders(half, "cal"):
				var n: Rules = half.copy()
				var told := n.foresee(c)
				var did := n.act("cal", c)
				expect(did.get("hits", []) == told, "the forecast and the blow differ")
				var tale := n.answer()
				if n.car < 0 or n.car > Rules.CAR or n.shells.values().min() < 0 or n.patches < 0 or n.foes.any(func(f: Dictionary) -> bool: return f.life < 0):
					expect(false, "figures out of bounds")
				if not n.over().is_empty():
					ends[n.over()] += 1
					if n.over() == "won":
						soonest = mini(soonest, n.turn)
					expect(tale[-1].act == n.over(), "the end is not told")
					continue
				var key := [n.turn, n.car, n.shells, n.patches, n.open, n.foes.map(func(f: Dictionary) -> int: return f.life)]
				if n.turn <= 3 and not seen.has(key):
					seen[key] = true
					todo.append(n)
	expect(ends.won > 0 and ends.lost > 0, "it can be neither won nor lost")
	expect(soonest == 2, "the shortest fight takes %d turns, not 2" % soonest)
	print("  states ", seen.size(), "  ends ", ends, "  soonest ", soonest)


## R gives the orders of the turn before, stops where one cannot be given, and nobody is asked once all of them are beaten.
func _again() -> void:
	for way in [["guard", "swerve"], ["shell", "burst"], ["ring", "guard"]]:
		var fight := Fight.new()
		fight.live = false
		fight.heard = false
		fight.brief = true
		root.add_child(fight)
		var b = fight.board
		for turn in 2:
			for i in 900:
				if b.asking != "" and b.up >= 1.0:
					break
				fight.advance(DT)
			expect(b.asking == "mina" and fight.rules.turn == turn + 1, "nobody is asked in turn %d" % (turn + 1))
			if turn == 0:
				expect(not b.press("same"), "there is something to repeat before anything was done")
				for i in 2:
					fight.press(str(b.ROWS[b.asking].find(way[i]) + 1))
					fight.press("ok")
					if b.aiming:
						for n in 4:
							if b.target != ["big", "small_0"][i]:
								fight.press("right")
						fight.press("ok")
			else:
				fight.press("same")
		if way[0] == "ring":      # the door is up by now
			expect(b.asking == "mina" and b.orders.is_empty(), "R gave an order that cannot be given")
		else:
			expect(b.asking == "" and b.orders.mina.act == way[0] and b.orders.cal.act == ("" if way[0] == "shell" else way[1]), "R did %s" % b.orders)
			expect(fight.rules.over() == ("won" if way[0] == "shell" else ""), "R did not come out as it should")
		fight.queue_free()
		await process_frame


## From the menu of the game and back: again gives a new fight, leaving puts the town where it was.
func _in_game() -> void:
	TranslationServer.set_locale("zh_CN")
	var yard: Node = load("res://yard.tscn").instantiate()
	root.add_child(yard)
	await process_frame
	var before := [yard.sim.person, yard.sim.car, yard.sim.person_map, yard.order.snapshot()]
	yard.action("menu.fight")
	await process_frame
	var first = yard.fight
	expect(first != null and not yard.hud.visible and not yard.book.visible and not yard.place.screen.visible, "the fight does not have the screen to itself")
	first.live = false
	for go in ["fight.again", "fight.leave"]:
		var now = yard.fight
		now.live = false
		now.press("back")
		expect(now.resting and now.board.pad_kind == "rest", "Esc does not rest")
		now.board._close(go)
		for i in 40:
			if yard.fight == now:
				now.advance(DT)
				await process_frame
		if go == "fight.again":
			expect(yard.fight != null and yard.fight != first and yard.fight.brief, "again does not start a new one")
	expect(yard.fight == null and yard.hud.visible and yard.book.visible and yard.place.screen.visible, "the town is not back")
	expect(before == [yard.sim.person, yard.sim.car, yard.sim.person_map, yard.order.snapshot()], "the fight changed something in town")
	yard.queue_free()
	await process_frame


## Plays the shown fight to the end by its keys. On the way every order is looked at, whether it is given or not.
func _whole(how: String) -> void:
	var fight := Fight.new()
	fight.live = false
	fight.heard = false
	fight.brief = how == "lost"
	root.add_child(fight)
	var said := []
	fight.left.connect(func(result: String) -> void: said.append(result))
	var b = fight.board
	var where := "%s %s" % [TranslationServer.get_locale(), how]
	var steps := 0
	var looked := ""
	while b.pad_kind == "" and steps < 6000:
		steps += 1
		fight.advance(DT)
		if not b.line.is_empty():
			expect(tr(b.line.key) != b.line.key, "%s: no words for %s" % [where, b.line.key])
			if b.line.t < DT * 1.5:
				await _drawn(b, "%s: %s" % [where, b.line.key])
			fight.press("ok")
		elif b.asking != "":
			var now := "%s %d" % [b.asking, fight.rules.turn]
			if now != looked and b.up >= 1.0:
				looked = now
				await _look(b, "%s turn %d" % [where, fight.rules.turn])
				_order(fight, how)
	expect(b.pad_kind == how and fight.rules.over() == how, "%s: ended as '%s' after %d steps" % [where, b.pad_kind, steps])
	expect(b.car == fight.rules.car and b.shells == fight.rules.shells and b.patches == fight.rules.patches, where + ": the board and the figures differ at the end")
	expect(b.lives.keys().all(func(id: String) -> bool: return b.lives[id] == fight.rules.foe(id).life), where + ": the board has other lives than the figures")
	fight.advance(DT)
	await _drawn(b, where + ": the pad")
	for i in 300:      # what still runs away may take its time
		if fight.show.busy == 0:
			break
		fight.advance(DT)
	expect(fight.show.busy == 0, where + ": somebody never gets home")
	expect(fight.field.crabs.values().all(func(c) -> bool: return c.visible == (fight.rules.foe(fight.field.crabs.find_key(c)).life > 0)), where + ": a beaten crab is still there, or the other way round")
	expect(fight.field.car.position.is_equal_approx(Vector3(fight.field.CAR.x, 0, fight.field.CAR.y)) and is_zero_approx(fight.field.hush) and is_equal_approx(fight.field.zoom, 1.0), where + ": the car or the picture is not back where it was")
	fight.press("down")
	fight.press("ok")
	for i in 40:
		fight.advance(DT)
		await process_frame
	expect(said == [how], "%s: leaving said %s" % [where, said])
	fight.queue_free()
	await process_frame


func _drawn(b, what: String) -> void:
	b.queue_redraw()
	await process_frame
	await process_frame
	expect(not b.overflow, what + " does not fit")


## Goes through all rows, loads and targets of a question.
func _look(b, what: String) -> void:
	for i in b.ROWS[b.asking].size():
		b.press(str(i + 1))
		expect(b.index == i, what + ": a number does not choose its plate")
		for n in (2 if b.act() == "shell" else 1):
			if n:
				b.press("right")
			await _drawn(b, "%s %s %s" % [what, b.act(), b.load])
			if not b.bar(b.act()).is_empty():
				var before: String = b.asking
				b.press("ok")
				expect(b.asking == before and not b.aiming and not b.orders.has(before), what + ": gave an order that cannot be given")
			elif b.targets().size() > 1:
				b.press("ok")
				expect(b.aiming, what + ": does not ask on whom")
				for t in b.targets().size():
					b.press("right")
					expect(not b.told.hits.is_empty(), what + ": no forecast")
					await _drawn(b, "%s %s on %s" % [what, b.act(), b.target])
				b.press("back")
				expect(not b.aiming and b.asking != "", what + ": Esc does not go back to the plates")
	var seen := []       # down through all of them by the arrows
	b.press("1")
	for i in 3:
		seen.append(b.index)
		b.press("down")
	expect(seen == [0, 1, 2] and b.index == 0, what + ": the plates are not walked through in order")


func _order(fight: Fight, how: String) -> void:
	var b = fight.board
	var turn: int = fight.rules.turn
	var act: String = "guard" if b.asking == "mina" and turn % 2 == 0 else "mend"
	if how == "won":
		act = "shell" if b.asking == "mina" else "burst"
	elif b.asking == "cal":
		act = "swerve"
	if not b.bar(act).is_empty():
		act = "guard" if how == "won" else "swerve" if b.asking == "cal" else "guard" if turn < 4 else "ring" if b.bar("ring").is_empty() else "guard"
	fight.press(str(b.ROWS[b.asking].find(act) + 1))
	expect(b.act() == act, "could not choose " + act)
	if act == "shell":
		b.press("left" if b.load == "pierce" else "")
	fight.press("ok")
	if b.aiming:
		for i in 4:
			if b.target != ("big" if act == "shell" else "small_0"):
				b.press("right")
		fight.press("ok")
	var ahead: int = b.told.car
	if b.asking == "":
		expect(fight.rules.car == ahead, "the car came out at %d, the board said %d" % [fight.rules.car, ahead])
