extends RefCounted
## The first ordinary fight in numbers: who does what to whom and in which order. Knows nothing of pictures or words.
## Every figure is a trial assumption, see studies/first-fight. Nothing is random.
## Everybody acts once a turn, the fastest first. When the player is asked is not decided here: fight.gd either asks each
## of the two as their turn comes or both before the turn begins, and the same orders come to the same end.
## Both may use the car's weapons, but a weapon serves only one of them a turn.
const SPEED := {"small_0": 60, "mina": 50, "small_1": 40, "cal": 30, "small_2": 20, "big": 10}   # the lighter its load, the quicker a crab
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
var line: Array = []                 # who has yet to act this turn, the next one first
var open := false                    # the big one has thrown its door up and runs when its turn comes
var foes: Array[Dictionary] = []     # id, life and rank, the big one last. A fan sweeps one rank
var used := {}                       # weapon: who has it, until the turn is over
var rung := false                    # Mina has shaken the door open, until the big one moves
var dodge := false                   # Cal is ready to swerve, until he acts again
var cover: Array = []                # who guards the car, each until they act again. Every blow does half


func _init(small := 3) -> void:
	for i in small:
		foes.append({"id": "small_%d" % i, "life": SMALL, "most": SMALL, "rank": 0})
	foes.append({"id": "big", "life": BIG, "most": BIG, "rank": 1})
	line = everybody()


func foe(id: String) -> Dictionary:
	for f in foes:
		if f.id == id:
			return f
	return {}


func alive() -> Array:
	return foes.filter(func(f: Dictionary) -> bool: return f.life > 0).map(func(f: Dictionary) -> String: return f.id)


## Everybody who can act in a turn, the fastest first.
func everybody() -> Array:
	var all: Array = ACTS.keys() + alive()
	all.sort_custom(func(a: String, b: String) -> bool: return SPEED[a] > SPEED[b])
	return all


## Who acts when from now to the end of the next turn, as [who, turn].
func queue() -> Array:
	return line.map(func(id: String) -> Array: return [id, turn]) + everybody().map(func(id: String) -> Array: return [id, turn + 1])


## The same fight once more, to try an order on.
func copy():
	var n = get_script().new()
	for k in ["car", "patches", "turn", "open", "rung", "dodge"]:
		n.set(k, get(k))
	n.shells = shells.duplicate()
	n.used = used.duplicate()
	n.line = line.duplicate()
	n.cover = cover.duplicate()
	n.foes.assign(foes.duplicate(true))
	return n


func over() -> String:
	return "lost" if car <= 0 else "won" if alive().is_empty() else ""


func rounds() -> int:
	return shells.values().reduce(func(a: int, b: int) -> int: return a + b, 0)


## What a foe does when its turn comes, shown before anybody gives an order.
func plan(id: String) -> Dictionary:
	if id != "big":
		return {"act": "bite", "harm": BITE}
	return {"act": "ram", "harm": RAM} if open else {"act": "rear", "harm": 0, "next": RAM}


## What such a blow does to the car as things stand now.
func takes(act: String, harm: int) -> int:
	if act == "ram" and dodge:
		harm = GRAZE
	return harm if cover.is_empty() else harm / 2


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


## One of the two does something. What they did to keep the car safe the last time ends with it. Returns what happened, or nothing if it could not be done.
func act(who: String, order: Dictionary) -> Dictionary:
	cover.erase(who)
	if who == "cal":
		dodge = false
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
			cover.append(who)
	return tale


## A foe does what it said it would.
func _foe(id: String) -> Array[Dictionary]:
	var next := plan(id)
	if next.act == "rear":
		open = true
		rung = false
		return [{"who": id, "act": "rear"}]
	var harm := takes(next.act, next.harm)
	car = maxi(0, car - harm)
	if next.act == "ram":      # and hides behind its door again
		open = false
	return [{"who": id, "act": next.act, "harm": harm, "dodged": dodge and next.act == "ram", "car": car}]


## Whoever is next acts: one of the two by the order {"act", "at", "load"}, a foe by itself. Returns what happened, in order.
func step(order := {}) -> Array[Dictionary]:
	var tale: Array[Dictionary] = []
	var who: String = line.pop_front()
	if ACTS.has(who):
		var did := act(who, order)
		if not did.is_empty():
			tale.append(did)
	else:
		tale = _foe(who)
	if not over().is_empty():
		tale.append({"who": "", "act": over()})
		return tale
	line = line.filter(func(id: String) -> bool: return ACTS.has(id) or foe(id).life > 0)
	if line.is_empty():
		turn += 1
		used = {}
		line = everybody()
	return tale


## The foes act until one of the two is next, or it is over, or if one wants, only to the end of the turn.
func foes_first(this_turn := false) -> Array[Dictionary]:
	var tale: Array[Dictionary] = []
	var began := turn
	while over().is_empty() and not ACTS.has(line[0]) and not (this_turn and turn > began):
		tale.append_array(step())
	return tale
