extends "beast.gd"
## The big crab with the ship's door.
## How the pictures are made: desktop/studies/first-fight/crab-concept/drawn/README.md
const PICTURES := ["carry", "reach", "pull", "over", "swing", "hide", "lid", "wink", "aside", "peek", "alone", "land",
	"flinch", "jolt", "torn", "bare", "flee_1", "flee_2", "run_1", "run_2", "strike"]
const BEHIND := ["hide", "lid", "wink", "aside", "peek", "alone"]      # crouched behind the door
const STILL := ["swing", "land", "torn", "run_1", "run_2", "flee_1", "flee_2", "strike"]      # no time to breathe
const LANDS := 0.69                   # from its back to the ground, when it still carries the door
const FIST_AT := Vector3(4.4, 1.6, 1.0)      # where its claw meets what it runs into

var under_claw: MeshInstance3D
var door := "back"                    # where it has the door: on its back, in front, or up over its head
var up := 0.0                         # how far it stands up with the door over its head, for the signs above it
var idle := 0.0


func _init(view: float) -> void:
	super(preload("res://battle/art/big_crab.png"), Vector2(5, 5), Vector2(640, 540), 502.0, PICTURES, preload("res://battle/art/big_crab_door.png"), view)
	_lump(Vector3(2.2, 0.42, 1.05), Vector3(-0.25, 0.60, 0.08))
	under_claw = _lump(Vector3(1.15, 0.42, 0.50), Vector3.ZERO)
	_tell("shins", Vector2(0.80, 0.885))


func pose(title: String, _seconds: float, _kind := "out") -> void:
	var was := stance
	stance = title
	idle = 0.0
	match title:
		"flat":
			door = "back"
			_play([[0.0, "carry", 0.0, 0.0]])
		"carry":
			door = "back"
			_play([[0.0, "carry", 0.0, 0.0]])
		"shut":
			match door:
				"up":
					_play([[0.0, "swing", 0.0, 120.0]] + _down(0.05))
				"back":
					_play([[0.0, "carry", -0.9, 0.0], [0.08, "reach", 0.0, -40.0], [0.22, "pull", 0.9, -80.0], [0.32, "over", 0.7, -60.0], [0.64, "swing", 0.0, 120.0]] + _down(LANDS))
				_:
					_play([[0.0, "alone", 0.0, 0.0], [0.30, "peek", 0.0, 0.0], [0.35, "hide", 0.0, 0.0]] if was == "hurt" else [[0.0, "hide", 0.0, 0.0]])
			door = "front"
		"rear":
			if door == "front":
				_play([[0.0, "swing", 0.6, -90.0], [0.06, "over", 0.9, -60.0]])
				door = "up"
			else:
				_play([[0.0, "over" if door == "up" else "carry", 0.0, 0.0]])
		"run":
			var from_up := door == "up"
			door = "back"
			_play([[0.0, "reach", -0.6, 0.0], [0.07, "run_1", -0.6, -60.0]] if from_up else [[0.0, "run_1", -0.6, -60.0]])
		"strike":
			_play([[0.0, "strike", 0.0, 140.0]])
		"hurt":
			_play([[0.0, {"front": "flinch", "up": "jolt", "back": "carry"}[door] if held else "torn", (-0.9 if door != "back" else -1.8) if held else 0.0, -110.0]])
		"down":
			_play([[0.0, "bare", -1.6, -60.0]])
		"bare":
			_play([[0.0, "bare", 0.0, 0.0]])


## The door comes down, the claw goes up again, and one eye after the other looks out.
func _down(at: float) -> Array:
	return [[at, "land", 0.0, 0.0], [at + 0.19, "alone", 0.0, 0.0], [at + 0.41, "peek", 0.0, 0.0], [at + 0.46, "hide", 0.0, 0.0]]


## How long it takes until the door stands on the ground.
func landing() -> float:
	for r in row:
		if r[1] == "land":
			return r[0]
	return 0.0


func show_picture(title: String) -> void:
	super(title)
	_tell("planted", Vector4(277, 326, 419, 540) if title in BEHIND else Vector4.ZERO)
	under_claw.visible = title in BEHIND or title in ["carry", "land", "strike"]
	under_claw.position = Vector3(3.9, 2.75, 0.25) if title in BEHIND else Vector3(3.3, 1.35, 0.25)


func _step(odd: int, moving: bool) -> void:
	if moving:
		if not held:
			show_picture("flee_2" if odd else "flee_1")
		elif stance == "run" or stance == "rear" and door == "back":
			show_picture("run_2" if odd else "run_1")
	elif picture in ["flee_1", "flee_2"]:
		show_picture("bare")
	elif stance == "rear" and picture in ["run_1", "run_2"]:
		show_picture("carry")


## Left alone behind its door it looks aside now and then, and blinks.
func _idle(dt: float) -> void:
	up = move_toward(up, 1.0 if door == "up" else 0.0, dt / 0.16)
	if stance == "shut" and row.is_empty():
		idle += dt
		if idle > 2.6:
			idle = 0.0
			_play([[0.0, "aside", 0.0, 0.0], [0.40, "hide", 0.0, 0.0], [1.30, "lid", 0.0, 0.0], [1.34, "wink", 0.0, 0.0], [1.42, "lid", 0.0, 0.0], [1.46, "hide", 0.0, 0.0]])


func breath() -> float:
	return 0.0 if picture in STILL else 1.0 if picture in BEHIND else 2.0


func _place() -> void:
	super()
	if picture == "over" and sin(clock * 90.0) > 0.0:      # the door is heavy
		_tell("lean", sway.x + 1.0)


func carried_at() -> Vector3:
	return Vector3({"back": -1.3, "front": 0.55, "up": -0.6}[door], {"back": 4.2, "front": 1.55, "up": 5.4}[door], 1.6)


func heart() -> Vector3:
	return position + Vector3({"back": 0.2, "front": 0.6, "up": -0.1}[door], {"back": 1.7, "front": 1.5, "up": 2.0}[door], 0.9)


## Over its back, or beside the door it holds up.
func sign_at() -> Vector3:
	return position + Vector3(-1.3, 4.4, 0).lerp(Vector3(-4.6, 4.9, 0), up)


## The middle of the round window in the door it carries, in pixels of the drawing from its feet: to the right and up.
func window() -> Vector2:
	return {"run_1": Vector2(-31, 241), "run_2": Vector2(-32, 247)}.get(picture, Vector2(-110, 261))


## The foot of the door when it stands on the ground.
func sill_at() -> Vector3:
	return position + Vector3(0.75, 0.1, 0.5)
