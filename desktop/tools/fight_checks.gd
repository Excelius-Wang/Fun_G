extends SceneTree
## The first fight without a window: the figures against the paper trial, every way of playing it,
## and the whole thing as it is shown, by the keys, in both languages, asked one by one and both beforehand.
const Rules = preload("res://battle/rules.gd")
const Fight = preload("res://battle/fight.gd")
const DT := 1.0 / 30.0
var checks := 0
var ahead := -1                    # what the board said the car would come to
var failures := 0


func expect(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", what)


## Plays to the end. how takes the rules and who is next and gives the order as "act", or "plain" and "pierce" for the cannon,
## laid on the big one if there is a choice, or with a - behind it on a small one. Returns turns, rounds, harm and blows taken.
func run(how: Callable) -> Array:
	var r := Rules.new()
	var harm := 0
	var blows := 0
	while r.over().is_empty() and r.turn < 13:
		var order := {}
		if Rules.ACTS.has(r.line[0]):
			var said: String = how.call(r, r.line[0])
			var word := said.trim_suffix("-")
			var small := r.alive().filter(func(id: String) -> bool: return id != "big")
			var at: String = "big" if (r.foe("big").life > 0 and not said.ends_with("-")) or small.is_empty() else small[0]
			order = {"act": "shell" if word in ["plain", "pierce"] else word, "load": word if word in ["plain", "pierce"] else "", "at": at}
		for e: Dictionary in r.step(order):
			harm += e.get("harm", 0)
			blows += int(e.has("harm"))
	return [r.turn, Rules.ROOM - r.rounds(), harm, blows]


func _initialize() -> void:
	# -- --only=rules | each | both | game does a part, so that they can run side by side
	var only := ""
	for a in OS.get_cmdline_user_args():
		only = a.trim_prefix("--only=")
	if only in ["", "rules"]:
		_figures()
		_every_way()
	await process_frame
	expect(not Fight.Board.together, "each should be asked in turn unless the player wants it otherwise")
	root.content_scale_size = Vector2i(1280, 720)
	for together in [false, true]:
		Fight.Board.together = together
		if only in ["", "both" if together else "each"]:
			for locale in ["zh_CN", "en"]:
				TranslationServer.set_locale(locale)
				for how in ["won", "lost"]:
					await _whole(how)
			await _again()
	Fight.Board.together = false
	if only in ["", "game"]:
		await _switch()
		await _kept()
		await _in_game()
	print("Fight checks: ", checks, " failures: ", failures)
	quit(1 if failures else 0)


func _figures() -> void:
	var crowd := func(r: Rules) -> bool: return r.alive().any(func(i: String) -> bool: return i != "big")
	var big := func(r: Rules) -> bool: return r.foe("big").life > 0
	var bare := func(r: Rules) -> bool: return r.open or r.rung
	# The table in studies/first-fight/README.md, worked out beforehand by speed.py: turns, rounds, harm, blows taken
	var ways := {
		"Mina pierces, Cal sweeps": [func(r: Rules, who: String) -> String: return ("burst-" if crowd.call(r) else "burst") if who == "cal" else "guard" if not big.call(r) else "plain" if bare.call(r) else "pierce", [2, 2, 80, 2]],
		"Mina sweeps, Cal pierces": [func(r: Rules, who: String) -> String: return ("burst-" if crowd.call(r) else "burst") if who == "mina" else "guard" if not big.call(r) else "plain" if bare.call(r) else "pierce", [2, 1, 40, 1]],
		"plain at the door, Cal sweeps": [func(r: Rules, who: String) -> String: return ("burst-" if crowd.call(r) else "burst") if who == "cal" else "plain" if big.call(r) else "guard", [2, 2, 80, 2]],
		"horn, plain at once, sweep later": [func(r: Rules, who: String) -> String: return ("ring" if r.turn == 1 else "burst-") if who == "mina" else "plain" if r.turn == 1 else "guard", [2, 1, 160, 4]],
		"Mina sweeps, wait for the hatch": [func(r: Rules, who: String) -> String: return "guard" if who == "cal" else "burst-" if crowd.call(r) else "plain" if r.open else "guard", [2, 1, 40, 1]],
		"no shell, horn": [func(r: Rules, who: String) -> String: return ("burst-" if crowd.call(r) else "burst" if r.open else "ring") if who == "mina" else "burst" if bare.call(r) and not r.used.has("burst") and not crowd.call(r) else "swerve" if r.open else "guard", [4, 0, 80, 2]],
		"only guarding": [func(_r: Rules, who: String) -> String: return "guard" if who == "mina" else "swerve", [5, 0, 320, 15]],
	}
	for name: String in ways:
		var got := run(ways[name][0])
		print("  %-38s turns %d  rounds %d  harm %d" % [name, got[0], got[1], got[2]])
		expect(got == ways[name][1], "%s gives %s, the table says %s" % [name, got, ways[name][1]])
	# Who acts when
	var r := Rules.new()
	expect(r.line == ["small_0", "mina", "small_1", "cal", "small_2", "big"] and r.queue().size() == 12, "they do not act by speed")
	expect(r.foes_first().size() == 1 and r.line[0] == "mina" and r.car == 280, "the quickest crab does not go first")
	r.step({"act": "burst", "at": "small_0"})
	expect(r.line == ["cal", "big"], "beaten ones still wait for their turn")
	# What the two may and may not do with the same things in one turn
	r = Rules.new()
	expect(r.act("mina", {"act": "shell", "load": "plain", "at": "big"}).hits[0].harm == 40 and r.bar("shell") == "used", "a weapon serves two in one turn")
	expect(r.act("cal", {"act": "shell", "load": "pierce", "at": "big"}).is_empty() and r.shells == {"plain": 4, "pierce": 3}, "the second shot was fired after all")
	expect(r.act("cal", {"act": "burst", "at": "big"}).hits == [{"at": "big", "harm": 0, "part": "door", "left": 80}], "bullets go through the door")
	while r.turn == 1:
		r.step()
	expect(r.bar("shell") == "" and r.used.is_empty(), "the weapon is not free again next turn")
	expect(r.act("mina", {"act": "swerve"}).is_empty() and r.act("cal", {"act": "ring"}).is_empty(), "somebody does what only the other can")
	expect(r.act("cal", {"act": "burst", "at": "small_1"}).hits.size() == 3, "the fan does not take in a whole rank")
	r = Rules.new()
	r.open = true
	expect([r.takes("ram", 120), r.takes("bite", 40)] == [120, 40], "blows do not do what they say")
	r.act("cal", {"act": "swerve"})
	r.act("mina", {"act": "guard"})
	expect([r.takes("ram", 120), r.takes("bite", 40)] == [20, 20], "swerving and guarding do not go together")
	r.act("cal", {"act": "guard"})
	expect(r.takes("ram", 120) == 60 and r.cover == ["mina", "cal"], "two who guard take off more than one, or he still swerves")
	r.act("mina", {})
	expect(r.takes("bite", 40) == 20, "Cal's guard ends with Mina's turn")
	r.act("cal", {})
	expect(r.takes("bite", 40) == 40, "a guard outlasts whoever keeps it")
	r = Rules.new()      # shaken open, it stays so for Cal and until it has run
	r.foes_first()
	r.step({"act": "ring"})
	r.foes_first()
	expect(r.foresee({"act": "shell", "load": "plain", "at": "big"})[0].part == "belly", "the horn does not open the door for Cal")
	r.step({"act": "burst", "at": "small_0"})
	var ran := 0
	while r.turn < 3 and r.over().is_empty():
		for e: Dictionary in r.step():
			ran += int(e.act == "ram")
			expect(e.act != "ram" or r.turn == 3 and not e.dodged and not r.open, "it does not run at the end of the second turn and hide again")
	expect(ran == 1, "it ran %d times in two turns" % ran)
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
	var start := Rules.new()
	start.foes_first()
	var todo: Array[Rules] = [start]
	var ends := {"won": 0, "lost": 0}
	var soonest := 99
	while not todo.is_empty():
		var r: Rules = todo.pop_back()
		for o: Dictionary in _orders(r, r.line[0]):
			var n: Rules = r.copy()
			var told := n.foresee(o)
			var tale := n.step(o)
			expect((tale[0].get("hits", []) if not tale.is_empty() else []) == told, "the forecast and the blow differ")
			tale += n.foes_first()
			if n.car < 0 or n.car > Rules.CAR or n.shells.values().min() < 0 or n.patches < 0 or n.foes.any(func(f: Dictionary) -> bool: return f.life < 0):
				expect(false, "figures out of bounds")
			if not n.over().is_empty():
				ends[n.over()] += 1
				if n.over() == "won":
					soonest = mini(soonest, n.turn)
				expect(tale[-1].act == n.over(), "the end is not told")
				continue
			var key := [n.turn, n.line[0], n.car, n.shells, n.patches, n.open, n.rung, n.dodge, n.cover, n.used.keys(), n.foes.map(func(f: Dictionary) -> int: return f.life)]
			if n.turn <= 3 and not seen.has(key):
				seen[key] = true
				todo.append(n)
	expect(ends.won > 0 and ends.lost > 0, "it can be neither won nor lost")
	expect(soonest == 2, "the shortest fight takes %d turns, not 2" % soonest)
	print("  states ", seen.size(), "  ends ", ends, "  soonest ", soonest)


func _until_asked(fight: Fight) -> void:
	for i in 900:
		if fight.board.asking != "" and fight.board.up >= 1.0 or fight.board.pad_kind != "":
			break
		fight.advance(DT)


func _begin() -> Fight:
	var fight := Fight.new()
	fight.live = false
	fight.heard = false
	fight.brief = true
	root.add_child(fight)
	return fight


## R does what was done last time, stops where that cannot be, and nobody is asked once all of them are beaten.
func _again() -> void:
	for way in [["guard", "swerve"], ["shell", "burst"], ["ring", "guard"]]:
		var fight := _begin()
		var b = fight.board
		for i in 2:
			_until_asked(fight)
			expect(b.asking == ["mina", "cal"][i] and fight.rules.turn == 1, "the wrong one is asked first")
			expect(not b.press("same"), "there is something to repeat before anything was done")
			fight.press(str(b.ROWS[b.asking].find(way[i]) + 1))
			fight.press("ok")
			if b.aiming:
				for n in 4:
					if b.target != ["big", "small_0"][i]:
						fight.press("right")
				fight.press("ok")
		_until_asked(fight)
		expect(b.asking == "mina" and fight.rules.turn == 2, "nobody is asked in turn 2")
		var before: int = fight.rules.shells.plain
		fight.press("same")
		if way[0] == "ring":      # the door is up by now
			expect(b.asking == "mina" and b.orders.is_empty(), "R gave an order that cannot be given")
		elif way[0] == "shell":
			expect(fight.rules.over() == "won" and fight.rules.shells.plain == before - 1 and b.asking == "", "R did not fire again")
		else:
			if not b.together:
				expect(b.asking == "" and fight.rules.cover == ["mina"], "R did %s" % b.last)
				_until_asked(fight)
				expect(b.asking == "cal", "Cal did not get to say what he does")
				fight.press("same")
			expect(b.asking == "" and b.last.mina.act == "guard" and b.last.cal.act == "swerve", "R did %s" % b.last)
		fight.queue_free()
		await process_frame


## The pad changes when one is asked, from the next turn on, and the next fight keeps to it.
func _switch() -> void:
	var fight := _begin()
	var b = fight.board
	_until_asked(fight)
	expect(b.wanted == ["mina"], "both are asked though nobody wanted that")
	fight.press("back")
	fight.press("down")
	expect(b.pad_rows()[b.pad_index] == "fight.mode", "the switch is not on the second line")
	fight.press("ok")
	expect(b.together and b.pad_kind == "rest", "the switch does not switch")
	await _drawn(b, "the pad with the switch")
	fight.press("back")
	for who in ["mina", "cal", "mina", "cal"]:
		_until_asked(fight)
		expect(b.asking == who and b.wanted.size() == (1 if fight.rules.turn == 1 else 2), "turn %d asks %s for %s" % [fight.rules.turn, b.wanted, who])
		if who == "cal" and fight.rules.turn == 2:      # one can still go back
			fight.press("back")
			expect(b.asking == "mina" and b.orders.is_empty(), "Esc does not go back to Mina")
			fight.press("5")
			fight.press("ok")
		fight.press("5")
		fight.press("ok")
	fight.queue_free()
	await process_frame
	fight = _begin()
	expect(fight.board.together, "the next fight has forgotten the switch")
	fight.board.together = false
	fight.queue_free()
	await process_frame


## The game writes the switch down with the language, neither wipes out the other, and it is there again next time.
func _kept() -> void:
	var folder := DirAccess.create_temp("oldshore-fight")
	for time in 3:
		var yard: Node = load("res://yard.tscn").instantiate()
		yard.save_folder = folder.get_current_dir()
		Fight.Board.together = time != 2      # the settings have to put it right
		root.add_child(yard)
		await process_frame
		expect(Fight.Board.together == (time == 2), "time %d: the game starts with the wrong way of asking" % time)
		if time == 1:
			yard.start_fight(true)
			yard.fight.live = false
			yard.fight.press("back")
			yard.fight.press("down")
			yard.fight.press("ok")
			yard.language()
			var kept := ConfigFile.new()
			kept.load(yard.save_folder.path_join("settings.cfg"))
			expect(kept.get_value("fight", "together", false) == true and kept.get_value("interface", "language", "") == "en", "the settings lost something: " + kept.encode_to_text())
		elif time == 2:
			expect(TranslationServer.get_locale() == "en", "the language is forgotten")
		yard.queue_free()
		await process_frame
	Fight.Board.together = false
	auto_accept_quit = true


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
	ahead = -1
	var said := []
	fight.left.connect(func(result: String) -> void: said.append(result))
	var b = fight.board
	var where := "%s %s%s" % [TranslationServer.get_locale(), how, " together" if b.together else ""]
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
				if b.wanted.size() == 1:
					expect(ahead < 0 or fight.rules.car == ahead, "%s: the car came out at %d, the board said %d" % [where, fight.rules.car, ahead])
				var then = b.base.copy()      # is the next blow after this order a halved one, if this one does not guard?
				while then.line[0] in ["mina", "cal"]:
					then.step({})
				expect(b.covered() == not then.cover.is_empty(), "%s: the board shows a guard: %s, by then it is %s" % [where, b.covered(), then.cover])
				expect(b.row == fight.rules.queue(), where + ": the order along the top is wrong")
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
	fight.press("up")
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
	if b.wanted.size() > 1 and b.asking == "":      # all of it has been worked out by now
		expect(fight.rules.car == b.told.car, "the car came out at %d, the board said %d" % [fight.rules.car, b.told.car])
	ahead = b.told.car
