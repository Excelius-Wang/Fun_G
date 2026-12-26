extends "beast.gd"
## The young crabs, one body for all of them. Only what they carry differs.
## How the pictures are made: desktop/studies/first-fight/crab-concept/small/README.md
const THINGS := {"lid": preload("res://battle/art/small_crab_lid.png"), "ring": preload("res://battle/art/small_crab_ring.png"), "plank": preload("res://battle/art/small_crab_plank.png"),
	"lamp": preload("res://battle/art/small_crab_lamp.png")}
const HELD := ["stand", "blink", "ready", "bite"]      # one row of the sheet for each thing
const BARE := ["hit", "flee_1", "flee_2"]              # the last row, the same for all

var next_blink := 2.0


func _init(carries: String, seed_value: int, view: float) -> void:
	var names := []
	for thing: String in THINGS:
		names += HELD if thing == carries else ["", "", "", ""]
	super(preload("res://battle/art/small_crab.png"), Vector2(4, THINGS.size() + 1), Vector2(240, 200), 180.0, names + BARE, THINGS[carries], view)
	_lump(Vector3(0.80, 0.26, 0.42), Vector3(-0.05, 0.42, 0.05))
	_tell("shins", Vector2(0.80, 0.88))
	deep = 100.0
	rng.seed = seed_value
	clock = seed_value * 1.7
	next_blink = rng.randf_range(1.0, 4.0)


func pose(title: String, _seconds: float, _kind := "out") -> void:
	stance = title
	match title:
		"flat", "carry":
			_play([[0.0, "stand", 0.0, 0.0]])
		"rear", "run":
			_play([[0.0, "ready", -0.6, 0.0]])
		"strike":
			_play([[0.0, "bite", 0.0, 60.0]])
		"hurt":
			_play([[0.0, "ready" if held else "hit", -0.8 if held else 0.0, -80.0]])
		"down":
			_play([[0.0, "flee_2", -1.6, 0.0]])
		"bare":
			_play([[0.0, "flee_1", 0.0, 0.0]])


func _step(odd: int, moving: bool) -> void:
	if not held:
		if moving:
			show_picture("flee_2" if odd else "flee_1")
	elif stance != "strike":
		if moving:
			show_picture("ready" if odd else "stand")
		elif stance == "carry" and picture == "ready":
			show_picture("stand")


func _idle(dt: float) -> void:
	next_blink -= dt
	if next_blink < 0.0 and stance == "carry" and picture == "stand" and row.is_empty():
		next_blink = rng.randf_range(1.6, 4.5)
		_play([[0.0, "blink", 0.0, 0.0], [0.10, "stand", 0.0, 0.0]])


func stride() -> float:
	return 0.55


func breath() -> float:
	return 1.0 if picture in ["stand", "blink"] else 0.0


## Thrown, it goes over backwards by quarter turns, so that every pixel stays a pixel.
func _place() -> void:
	super()
	_tell("quarter", float(clampi(int(ran / 0.105) - 1, -1, 2)) if air and picture == "hit" else 0.0)


func lies() -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(-PI / 2 + 0.05, 0.5 * sin(float(rng.seed % 7)), 0.0)), Vector3(0.0, 0.08, 0.1))


func carried_at() -> Vector3:
	return Vector3(-0.35, 1.25, 0.5)


func heart() -> Vector3:
	return position + Vector3(0.1, 0.55, 0.3)


func sign_at() -> Vector3:
	return position + Vector3(-0.35, 2.5, 0)
