extends Node3D
## What a scene sounds like. One listener stands by Cal, so walking towards a thing makes it louder.
## Things that go on are loops with a strength of 0 to 1 that is asked for every frame; things that happen are once().
## Files come from sounds/, made by desktop/studies/scene-kit/sound/make.py. A place may bring its own tune.
const REACH := 5.0                   # metres at which a sound is at its full level

const FOLDER := "res://world/scenic/sounds"
var ears := AudioListener3D.new()
var loops: Array[Dictionary] = []
var shelf := {}
var tune: AudioStreamPlayer
var on := false                      # silent while a still or a film is only being drawn
var _rng := RandomNumberGenerator.new()
var _last := {}


func _init() -> void:
	_rng.seed = 7


func _ready() -> void:
	for bus in ["Music", "World"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			if bus == "World":   # one small echo off the same walls, so all of it happens in one place
				var echo := AudioEffectReverb.new()
				echo.room_size = 0.42
				echo.damping = 0.75
				echo.wet = 0.10
				echo.hipass = 0.15
				AudioServer.add_bus_effect(AudioServer.bus_count - 1, echo)
	add_child(ears)
	ears.make_current()


func sound(title: String, around := false) -> AudioStream:
	var key := title + ("*" if around else "")
	if not shelf.has(key):
		var s: AudioStreamOggVorbis = AudioStreamOggVorbis.load_from_file(title) if title.is_absolute_path() else load(FOLDER.path_join(title + ".ogg")).duplicate()
		s.loop = around
		shelf[key] = s
	return shelf[key]


## strength is called every frame and gives 0 to 1. Without a place the sound is all round.
func loop(title: String, db: float, strength: Callable, at := Vector3.INF) -> Node:
	var p: Node = AudioStreamPlayer.new() if at == Vector3.INF else _here(at)
	p.stream = sound(title, true)
	p.bus = "World"
	p.volume_db = -80.0
	add_child(p)
	loops.append({"node": p, "db": db, "strength": strength, "now": 0.0})
	return p


## Happens now, at a place. Give kinds > 1 to pick one of name_1, name_2 and so on, never the same twice running.
func once(title: String, db: float, at: Vector3, kinds := 1, spread := 0.06) -> void:
	if not on:
		return
	var i := 1
	if kinds > 1:
		i = _rng.randi_range(1, kinds)
		if i == _last.get(title, 0):
			i = i % kinds + 1
		_last[title] = i
	var p := _here(at)
	p.stream = sound(title + "_%d" % i if kinds > 1 else title)
	p.bus = "World"
	p.volume_db = db + _rng.randf_range(-1.5, 1.0)
	p.pitch_scale = _rng.randf_range(1.0 - spread, 1.0 + spread)
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()


func play(path: String, db: float) -> void:
	tune = AudioStreamPlayer.new()
	tune.stream = sound(path, true)
	tune.bus = "Music"
	tune.volume_db = db
	add_child(tune)


## Starts everything. from is how far the scene's clock has already run, so the engine beats with its smoke.
func start(from: float) -> void:
	on = true
	for l in loops:
		l.node.play(fmod(from, l.node.stream.get_length()))
	if tune and tune.stream:
		tune.play()


func stop() -> void:
	on = false
	for l in loops:
		l.node.stop()
	if tune:
		tune.stop()


func tick(where: Vector3, dt: float) -> void:
	ears.position = where + Vector3(0, 1.6, 3.0)
	for l in loops:
		var to: float = clampf(l.strength.call(), 0.0, 1.0)
		l.now = move_toward(l.now, to, dt * (1.1 if to > l.now else 0.6))   # air does not start or stop at once
		l.node.volume_db = l.db + linear_to_db(maxf(l.now, 0.0001))


func _here(at: Vector3) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.position = at
	p.unit_size = REACH
	p.max_db = 0.0
	p.panning_strength = 0.8
	p.attenuation_filter_cutoff_hz = 4200.0   # far things are dull as well as quiet
	return p
