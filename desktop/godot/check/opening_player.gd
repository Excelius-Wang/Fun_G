extends RefCounted
## Plays the opening like somebody at the keyboard would, at a player's pace. The good one sees the hints and the holes,
## the bad one overlooks everything: it must get to the end as well. For tools/opening_checks.gd and for films.
const Opening = preload("res://opening/opening.gd")
const Ground = preload("res://opening/ground.gd")
var good := true
var wait := 0.0
var last_way := Vector2.ZERO
var n_seen := 0
var past := false                      # beyond the last stake: from there straight for the lamp


## One step. Call it before every advance().
func hand(story: Opening, dt: float) -> void:
	wait -= dt
	story.axis = Vector2.ZERO
	var w = story.words
	if not w.line.is_empty() and w.line.auto <= 0.0:
		if w.typed >= tr(w.line.key).length() + 24 and wait <= 0.0:
			story.press("ok")
			wait = 0.25
		return
	if w.fight and w.fight.asking:
		if w.asked > (0.9 if good else 0.4):
			var rows: Array = w.fight.rows()
			var want := "jab"
			if good:
				want = "hook" if "hook" in rows else "guard" if w.fight.turn % 2 == 1 else "jab"
			if rows[w.fight.index] == want:
				story.press("ok")
			else:
				story.press("down")
		return
	var hint: Array = w.hints
	story.brake = false
	if w.pour:
		story.brake = w.pour.fill < w.pour.line if good else w.pour.fill < 1.0
		return
	if story.table:
		if "open.hint.see" in hint and wait <= 0.0:
			story.press("use" if n_seen < 3 else "ok") if n_seen % 2 == 0 else story.press("right")
			n_seen += 1
			wait = 0.7
		return
	if story.part in ["wall", "morning"]:
		var goal := story.sim.person
		if story.part == "wall":
			goal = Vector2(5.55, -0.85) if story.sim.person.x < 5.4 and story.place.lantern <= 0.0 else (Vector2(5.8, -6.0) if story.sim.person.x > 5.5 else Vector2(5.8, -0.9)) if story.place.lantern > 0.0 else goal
		elif story.place.mack_man.now == "under":
			goal = Vector2(1.4, 7.4)
		else:
			goal = Vector2(0.4, 5.0) if story.sim.person.y > 5.2 else Vector2(0.2, 1.6)
		if "open.hint.talk" in hint and w.still > w.hint_after and wait <= 0.0 or "open.hint.board" in hint and story.sim.near():
			story.press("use")
			wait = 0.5
		var way := goal - story.sim.person
		story.axis = way.normalized() if way.length() > 0.15 else Vector2.ZERO
		return
	if story.mode == "walk":
		if "open.hint.douse" in hint and w.still > w.hint_after + 1.0 and story.flat.lantern_on:
			story.press("lamp")
		if "open.hint.board" in hint and story.sim.near() and wait <= 0.0:
			story.press("use")
			wait = 1.0
		var goal := story.sim.person + Vector2(-4, 0)
		if story.part == "truck":
			goal = Vector2(story.driver.position.x + 2.2, story.driver.position.z + 0.5) if hint.is_empty() else story.sim.car + Vector2(1.1, 1.75)
		elif story.sim.person.x < 1.0 and story.flat.lantern_on and good:
			goal = story.sim.person
		var to := goal - story.sim.person
		story.axis = to.normalized() if to.length() > 0.15 else Vector2.ZERO
	elif story.mode == "drive":
		if "open.hint.engine" in hint:
			if absf(story.sim.speed) < 0.5 and w.line.is_empty() and good:
				story.press("use")
			return
		var goal := Ground.HOME
		past = past or story.sim.car.y < -43.5 or story.sim.car.x > -40.0
		if story.part == "drive" and not past:
			for s: Array in Ground.STAKES:
				if s[0] < -38.0 and s[1] < story.sim.car.y - 3.0 and s[1] < -12.0:
					goal = Vector2(s[0], s[1]) + Vector2(2.2, 0.0)
					break
		if story.part == "drive" and story.flat.heads_on and good and w.line.is_empty() and (story.sim.car.y < -44.0 or story.sim.car.x > -40.0):
			story.press("lamp")
		var to := goal - story.sim.car
		var best := -INF
		for i in 8:      # eight ways, as on a keyboard, and round the holes one can see
			var way := Vector2.RIGHT.rotated(i * PI / 4.0)
			var worth := way.dot(to.normalized()) + (0.15 if way.dot(last_way) > 0.99 else 0.0)
			if way.dot(last_way) < -0.1:      # nobody turns round for a puddle: without this it could go to and fro for ever
				worth -= 0.6
			if good:
				for step: float in [2.0, 4.0, 6.0, 8.0]:
					for q: Array in Ground.POOLS:
						if ((story.sim.car + way * step - Vector2(q[0], q[1])) / Vector2(q[2] + 1.6, q[3] + 1.6)).length() < 1.0:
							worth -= 0.5
			if worth > best:
				best = worth
				last_way = way
				story.axis = Vector2(roundf(way.x * 1.4), roundf(way.y * 1.4)).clampf(-1, 1)
	elif "open.hint.start" in hint and wait <= 0.0:
		story.press("use")
		wait = 1.0
