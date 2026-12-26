extends RefCounted
## The first fight: Cal on foot with a boat hook against one young Tinback crab that will not let go of a lamp.
## Three rounds teach what the whole game asks: hit when it is safe, read the sign and guard, then use the opening that gives.
## Nobody can lose it. Guarding at the right time ends it a round sooner and costs nothing. The numbers are for trying out.
const LIFE := 30
const PINCH := 4
const POUNCE := 12

var life := LIFE
var grip := 3                          # how well it still holds the lamp
var turn := 0
var stunned := false                   # it has bounced off and lies open
var asking := false
var index := 0
var age := 0.0
var there := 1.0                       # how clearly the plates are up
var signs := 0.0
var crab                               # where its sign hangs
signal chosen(what: String)


func rows() -> Array:
	return ["hook", "jab", "guard"] if stunned else ["jab", "guard"]


## What it will do next, as [key, harm]. Every second turn it crouches and jumps.
func plan() -> Array:
	if stunned:
		return ["open.crab.dizzy", 0]
	return ["open.crab.pounce", POUNCE] if turn % 2 == 1 else ["open.crab.pinch", PINCH]


func good_for(row: String) -> String:
	match row:
		"hook":
			return "open.good.hook"
		"jab":
			return "open.good.jab"
	return "open.good.guard"


func sign_at() -> Vector3:
	return crab.sign_at()


func press(what: String) -> bool:
	if not asking:
		return false
	match what:
		"up", "down":
			index = posmod(index + (1 if what == "down" else -1), rows().size())
		"ok", "use":
			asking = false
			chosen.emit(rows()[index])
		_:
			return false
	return true


## What comes of an order: the harm done to Cal, how much it lets go, and whether it is over.
func act(what: String) -> Dictionary:
	var now := plan()
	var out := {"what": what, "harm": 0, "grip": 0, "bounced": false, "over": false, "pounce": not stunned and turn % 2 == 1, "idle": stunned}
	match what:
		"hook":
			out.grip = grip
		"jab":
			out.grip = 1
	grip -= out.grip
	out.over = grip <= 0
	if not out.over and not out.idle:
		if what == "guard":
			out.bounced = out.pounce
		else:
			out.harm = now[1]
	life = maxi(1, life - int(out.harm))
	stunned = out.bounced
	turn += 1
	index = 0
	return out
