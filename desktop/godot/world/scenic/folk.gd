extends Node3D
## A townsperson with something to do. Pictures and frames come from folk/, made by desktop/studies/scene-kit/folk/cut_folk.py.
## routine: ["do", anim, seconds] or ["walk", x, z], over and over. Say "left" or "right" as a last word to turn.
const FOLDER := "res://world/scenic/folk"
const DENSITY := 57.0
const PITCH := deg_to_rad(38.0)
const FPS := {"stand": 1.6, "walk": 8.0, "rake": 6.0, "tap": 5.0, "jump": 9.0, "wag": 10.0, "beg": 7.0}
const PACE := 1.15                   # metres a second, carrying something

signal frame(what: String, i: int)   # a new picture is up, for sounds that go with it

var shown := -1
var routine: Array = []
var ground := Callable()             # height of the ground at a point
var busy := Callable()               # is somebody or something standing at a point
var way := 1                         # -1 while going back through the routine
var waited := 0.0
var skin := ShaderMaterial.new()
var book: Dictionary
var turn_step := 0
var left := 0.0
var beat := 0.0
var anim := ""
var flip := false


func _init(id: String, look: Shader, shade: Shader) -> void:
	book = (load(FOLDER.path_join("folk.json")) as JSON).data[id]
	skin.shader = look
	skin.set_shader_parameter("atlas_tex", load(FOLDER.path_join(id + ".png")))
	var w := float(book.w) / DENSITY
	var foot := float(book.foot) / DENSITY / cos(PITCH)
	var under := (float(book.h) - float(book.foot)) / DENSITY / cos(PITCH)
	var body := _card(Vector2(w, foot + under), (foot - under) * 0.5)
	body.position.z = 0.04
	# A flat picture is edge-on to a low sun, so a second one turned to the light throws the shadow
	var c := _card(Vector2(w, foot * cos(PITCH) * 1.15), foot * cos(PITCH) * 0.575)
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	c.rotation.y = PI * 0.5 + 0.16
	c.position += Vector3(0.36, 0, 0.05)
	var s := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(minf(w * 0.72, 1.0), 0.62)
	s.mesh = p
	s.position = Vector3(0, 0.03, 0.02)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = shade
	m.render_priority = 2
	s.material_override = m
	add_child(s)


func _card(size: Vector2, y: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	m.mesh = q
	m.material_override = skin
	m.position.y = y
	add_child(m)
	return m


func tick(dt: float) -> void:
	while dt > 0.0:
		_go(minf(dt, 0.05))
		dt -= 0.05


func _go(dt: float) -> void:
	beat += dt
	if routine.is_empty():
		_show("stand")
		return
	var now: Array = routine[posmod(turn_step, routine.size())]
	if now[0] == "walk":
		var to := Vector2(now[1], now[2])
		var here := Vector2(position.x, position.z)
		var next := here.move_toward(to, PACE * dt)
		if busy.is_valid() and busy.call(here, next):
			_show("stand")
			waited += dt
			if waited > 1.5:   # it is not going to move, so back the other way
				waited = 0.0
				way = -way
				turn_step += way
			return
		waited = 0.0
		if absf(to.x - here.x) > 0.05:
			flip = to.x < here.x
		position = Vector3(next.x, ground.call(next) if ground.is_valid() else position.y, next.y)
		_show("walk")
		if next.is_equal_approx(to):
			turn_step += way
	else:
		if left <= 0.0:
			left = now[2]
			beat = 0.0
			if now.size() > 3:
				flip = now[3] == "left"
		_show(now[1])
		left -= dt
		if left <= 0.0:
			turn_step += way


func _show(name: String) -> void:
	if name != anim:
		anim = name
		beat = 0.0
	var row: Array = book.anims[name]
	var i := int(beat * FPS[name]) % row.size()
	if i != shown:
		shown = i
		frame.emit(name, i)
	if name == "jump":   # off the ground for the middle four frames
		get_child(0).position.y = _rest_y() + maxf(0.0, sin((fmod(beat * FPS[name], row.size()) - 1.5) / 4.5 * PI)) * 0.55 * float(i > 1 and i < 6)
	elif get_child(0).position.y != _rest_y():
		get_child(0).position.y = _rest_y()
	skin.set_shader_parameter("uv_rect", Vector4(float(row[i]) / book.n, 0.0, 1.0 / book.n, 1.0))
	skin.set_shader_parameter("flip", flip)


func _rest_y() -> float:
	return (float(book.foot) - float(book.h) * 0.5) / DENSITY / cos(PITCH)
