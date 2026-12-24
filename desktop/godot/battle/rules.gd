extends RefCounted
## The first ordinary fight in numbers: who does what to whom and in which order. Knows nothing of pictures or words.
## Every figure is a trial assumption, see studies/first-fight. Nothing is random.
## Each of the two in the car acts once a turn. Both may use the car's weapons, but a weapon serves only one of them a turn.
const CAR := 320                     # what the plating takes
const ROOM := 8                      # rounds the cannon has room for, whatever they are
const LOADED := {"plain": 5, "pierce": 3}
const PATCHES := 2
const MEND := 80
const SMALL := 40                    # life
const BIG := 120
const DOOR := 80                     # taken off every single round that comes against the shut door
const POWER := {"plain": 120, "pierce": 80, "burst": 40}   # a piercing round does not mind the door
const BITE := 40
const RAM := 120
const GRAZE := 40                    # what is left of a ram when Cal swerves
const WEAPONS := ["shell", "burst"]
const ACTS := {"mina": ["shell", "burst", "ring", "mend", "guard"], "cal": ["shell", "burst", "swerve", "mend", "guard"]}

var car := CAR
var shells := LOADED.duplicate()
var patches := PATCHES
var turn := 1
var open := false                    # the big one has thrown its door up and means to run
var foes: Array[Dictionary] = []     # id, life and rank, the big one last. A fan sweeps one rank
# Only until the end of the turn
var used := {}                       # weapon: who has it
var rung := false                    # Mina has shaken the door open
var dodge := false
var braced := false                  # somebody guards the car: every blow does half


func _init(small := 3) -> void:
	for i in small:
		foes.append({"id": "small_%d" % i, "life": SMALL, "most": SMALL, "rank": 0})
	foes.append({"id": "big", "life": BIG, "most": BIG, "rank": 1})


func foe(id: String) -> Dictionary:
	for f in foes:
		if f.id == id:
			return f
	return {}


func alive() -> Array:
	return foes.filter(func(f: Dictionary) -> bool: return f.life > 0).map(func(f: Dictionary) -> String: return f.id)


## The same fight once more, to try an order on.
func copy():
	var n = get_script().new()
	for k in ["car", "patches", "turn", "open", "rung", "dodge", "braced"]:
		n.set(k, get(k))
	n.shells = shells.duplicate()
	n.used = used.duplicate()
	n.foes.assign(foes.duplicate(true))
	return n


func over() -> String:
	return "lost" if car <= 0 else "won" if alive().is_empty() else ""


func rounds() -> int:
	return shells.values().reduce(func(a: int, b: int) -> int: return a + b, 0)


## What a foe is about to do this turn, shown before anybody gives an order.
func plan(id: String) -> Dictionary:
	if id != "big":
		return {"act": "bite", "harm": BITE}
	return {"act": "ram", "harm": RAM} if open else {"act": "brace", "harm": 0, "next": RAM}


## What such a blow does to the car as things stand now.
func takes(act: String, harm: int) -> int:
	if act == "ram" and dodge:
		harm = GRAZE
	return harm / 2 if braced else harm


## Why an order cannot be given, or nothing. load asks for one kind of round.
func bar(act: String, load := "") -> String:
	if used.has(act):
		return "used"
	match act:
		"shell":
			return "empty" if rounds() <= 0 else "none" if load != "" and shells[load] <= 0 else ""
		"mend":
			return "spent" if patches <= 0 else "whole" if car >= CAR else ""
		"ring":
			return "gone" if foe("big").life <= 0 else "already" if open or rung else ""
	return ""


## Whom a weapon can be laid on: the cannon on anybody, the machine gun on one of the ranks.
func targets(act: String) -> Array:
	var all := alive()
	if act == "shell":
		return all
	if act != "burst":
		return []
	var ranks := {}
	for id: String in all:
		if not ranks.has(foe(id).rank):
			ranks[foe(id).rank] = id
	return ranks.values()


## What an order would do to the foes if it were given now.
func foresee(order: Dictionary) -> Array:
	var hits := []
	var act: String = order.get("act", "")
	if not act in WEAPONS or foe(order.at).is_empty():
		return hits
	var load: String = order.load if act == "shell" else "burst"
	for id: String in alive():
		if id != order.at and (act == "shell" or foe(id).rank != foe(order.at).rank):
			continue
		var part := "" if id != "big" else "belly" if open or rung else "door"
		var harm: int = maxi(0, POWER[load] - (DOOR if part == "door" and load != "pierce" else 0))
		hits.append({"at": id, "harm": harm, "part": part, "left": maxi(0, foe(id).life - harm)})
	return hits


## One of the two does something. Returns what happened, or nothing if it could not be done.
func act(who: String, order: Dictionary) -> Dictionary:
	var what: String = order.get("act", "")
	if not what in ACTS[who] or not bar(what, order.get("load", "")).is_empty():
		return {}
	var tale := {"who": who, "act": what}
	match what:
		"shell", "burst":
			tale.hits = foresee(order)
			if tale.hits.is_empty():
				return {}
			used[what] = who
			if what == "shell":
				tale.load = order.load
				shells[order.load] -= 1
			for h: Dictionary in tale.hits:
				foe(h.at).life = h.left
		"ring":
			rung = true
			tale.at = "big"
		"mend":
			tale.gain = mini(MEND, CAR - car)
			car += tale.gain
			patches -= 1
			tale.car = car
		"swerve":
			dodge = true
		"guard":
			braced = true
	return tale


## The foes' half of the turn, and how it ends.
func answer() -> Array[Dictionary]:
	var tale: Array[Dictionary] = []
	for id: String in alive():
		var next := plan(id)
		var harm := takes(next.act, next.harm)
		car = maxi(0, car - harm)
		tale.append({"who": id, "act": next.act, "harm": harm, "dodged": dodge and next.act == "ram", "car": car})
		if car <= 0:
			break
	used = {}
	rung = false
	dodge = false
	braced = false
	if over().is_empty():
		turn += 1
		if foe("big").life > 0:
			open = not open
			tale.append({"who": "big", "act": "rear" if open else "shut"})
	else:
		tale.append({"who": "", "act": over()})
	return tale


## Plays one turn. orders is {"mina": {"act", "at", "load"}, "cal": the same}. Returns what happened, in order.
func play(orders: Dictionary) -> Array[Dictionary]:
	var tale: Array[Dictionary] = []
	for who in ["mina", "cal"]:
		var did := act(who, orders.get(who, {}))
		if not did.is_empty():
			tale.append(did)
	tale.append_array(answer())
	return tale
