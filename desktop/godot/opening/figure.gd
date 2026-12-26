extends Node3D
## Somebody drawn for the opening. Either one picture for each thing he does (pose), or a book of moves (play), made by studies/opening/art/move_people.py.
## One pixel of the drawing is one pixel of the scene.
const DENSITY := 57.0
const PITCH := deg_to_rad(38.0)

var names: Array
var skin := ShaderMaterial.new()
var card := MeshInstance3D.new()
var shadow := MeshInstance3D.new()
var buried := false
var flip := false
var now := ""
var hop := 0.0                         # metres off the ground
var bob := 0.0:                        # breathes at this many a second, 0 for not at all. Only where there is one picture for each thing
	set(v):
		bob = v
		if v > 0.0 and _sunk == null:      # made now and not at the first breath, reading a sheet back can hold up a picture
			_sunk = _breathed_out()
var clock := 0.0
var book := {}                         # his moves, see moves.json: which pictures, how long each, what comes after
var soles := []                        # and where he touches the ground in each picture: middle, width, how far above it
var sole: MeshInstance3D               # the dark right under them. It goes where the foot is that carries him, or he would seem to float
var also := Callable()                 # what has to happen whenever he moves on: his dog, the lamp in her hand
var grip := Vector3.ZERO               # where she last had something in her hand
var passing := 1.0                     # how far that has got to the one who takes it
var _rest := 0.0
var _grid := Vector2.ONE
var _cell := Vector2.ONE
var _foot := 0.0
var _i := 0                            # which picture of the move
var _left := 0.0                       # how long it still stays
var _turn := 0                         # which of the little things comes next
var _way := 0.0                        # pixels covered since the first step
var _was := Vector2.INF
var _swing := {}                       # of everything that hangs: how far, how fast
var _hand := Vector3.INF
var _sheet: Texture2D
var _sunk: Texture2D                   # the same pictures breathed out


## pictures: a name for each, or his page of moves.json.
func _init(sheet: Texture2D, cell: Vector2, foot: float, pictures, look: Shader, shade: Shader) -> void:
	_sheet = sheet
	_cell = cell
	_foot = foot
	_grid = (sheet.get_size() / cell).round()
	skin.shader = look
	skin.set_shader_parameter("atlas_tex", sheet)
	var q := QuadMesh.new()
	q.size = Vector2(cell.x, cell.y / cos(PITCH)) / DENSITY
	card.mesh = q
	card.material_override = skin
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rest = (foot - cell.y * 0.5) / DENSITY / cos(PITCH)
	card.position = Vector3(0, _rest, 0.04)
	add_child(card)
	var c := MeshInstance3D.new()          # turned to a low light, it throws the shadow
	c.mesh = q
	c.material_override = skin
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	c.position = Vector3(0, _rest * 0.9, 0.0)
	c.rotation.y = 0.6
	add_child(c)
	var p := PlaneMesh.new()
	p.size = Vector2(1.18, 0.72)
	shadow.mesh = p
	shadow.position = Vector3(0, 0.03, 0.03)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = shade
	m.render_priority = 2
	shadow.material_override = m
	add_child(shadow)
	if pictures is Dictionary:
		book = pictures.moves
		soles = pictures.soles
		sole = shadow.duplicate()
		sole.mesh = PlaneMesh.new()
		sole.mesh.size = Vector2(2.6, 0.42)    # the shadow is dark only in its middle
		sole.position = Vector3(0, 0.032, 0.06)
		add_child(sole)
		play(book.keys()[0])
	else:
		names = pictures
		pose(names[0])


## Out of the book: res://opening/art/moves.json and the sheet of the same name.
static func moving(who: String, look: Shader, shade: Shader) -> Node3D:
	var b: Dictionary = (load("res://opening/art/moves.json") as JSON).data[who]
	return new(load("res://opening/art/%s_moves.png" % who), Vector2(b.cell[0], b.cell[1]), b.foot, b, look, shade)


func pose(what: String, turned = null) -> void:
	if book.has(what):
		play(what, turned)
		return
	if turned != null:
		flip = turned
	now = what
	_show(maxi(0, names.find(what)))


## Begins a move and says how long it takes. What is done once falls back by itself into what he does all the time.
func play(what: String, turned = null) -> float:
	if turned != null:
		flip = turned
	now = what
	_i = 0
	_left = book[what].times[0]
	_way = 0.0
	_was = Vector2.INF
	_show(int(book[what].cells[0]))
	return long()


## How long the move takes, up to a picture it has a name for.
func long(mark := "") -> float:
	var m: Dictionary = book[now]
	var t := 0.0
	for i in (m.times.size() if mark.is_empty() else int(m.marks[mark])):
		t += float(m.times[i])
	return t


func _show(cell: int) -> void:
	skin.set_shader_parameter("uv_rect", Vector4(float(cell % int(_grid.x)) / _grid.x, floorf(cell / _grid.x) / _grid.y, 1.0 / _grid.x, 1.0 / _grid.y))
	skin.set_shader_parameter("flip", flip)
	if sole:
		var s: Array = soles[cell]
		sole.visible = s[2] < 2 and not buried
		sole.position.x = (-s[0] if flip else s[0]) / DENSITY
		sole.scale.x = s[1] / DENSITY
		shadow.material_override.set_shader_parameter("lift", s[2] * 0.12)


## The dust has come over the ground he stands on: then there is no shade on it either.
func bury(yes: bool) -> void:
	if yes != buried:
		buried = yes
		shadow.visible = not yes
		if sole:
			sole.visible = not yes


func tick(dt: float) -> void:
	clock += dt
	if book:
		_go_on(dt)
	elif _sunk:
		skin.set_shader_parameter("atlas_tex", _sunk if fmod(clock * bob, 1.0) > 0.55 else _sheet)
	var px := 1.0 / DENSITY / cos(PITCH)
	card.position.y = _rest + roundf(hop / px) * px
	if also.is_valid():
		also.call(dt)


func _go_on(dt: float) -> void:
	var m: Dictionary = book[now]
	if m.has("stride"):                    # his feet go by the ground he covers, so they never slide
		var here := Vector2(position.x, position.z)
		_way += here.distance_to(_was) * DENSITY if _was.is_finite() else 0.0
		_was = here
		_i = int(_way / (float(m.stride) / m.cells.size())) % m.cells.size()
		_show(int(m.cells[_i]))
		return
	_left -= dt
	while _left <= 0.0:
		_i += 1
		if _i >= m.cells.size():
			var over := _left
			if not m.get("loop", false):
				if m.then is Array:            # the next one the other way round
					play(m.then[0], m.then[1])
				else:
					play(m.then)
			elif m.has("asides"):          # now and then he does something else
				play(m.asides[_turn % m.asides.size()])
				_turn += 1
			else:
				_i = 0
				_left = m.times[0]
			_left += over
			m = book[now]
			if m.has("stride"):
				return
			continue
		_left += float(m.times[_i])
	_show(int(m.cells[_i]))


## Is it in her hand in this picture? Then it is put there and swings a little. wire: from there down to its middle.
func holds(what: String, thing: Node3D, wire: float, dt: float) -> bool:
	var m: Dictionary = book[now]
	if m.get("prop", "") != what or m.grip[_i] == null:
		return false
	var g: Array = m.grip[_i]
	var z := 0.10 if g[2] else -0.10
	grip = position + Vector3((-g[0] if flip else g[0]) / DENSITY, g[1] / DENSITY / cos(PITCH) + (z - 0.04) * tan(PITCH), z)
	if _hand.is_finite():
		push(thing, clampf((_hand.x - grip.x) * 2.2, -0.5, 0.5))
	_hand = grip
	hang_at(thing, grip, wire, sway(thing, wire, 5.0, dt))
	return true


func push(thing: Node3D, how: float) -> void:
	_swing[thing] = _swing.get(thing, Vector2.ZERO) + Vector2(0, how)


## How far it has swung out. The longer the wire, the slower it goes.
func sway(thing: Node3D, wire: float, drag: float, dt: float) -> float:
	var s: Vector2 = _swing.get(thing, Vector2.ZERO)
	s.y -= (s.x * 9.8 / wire + s.y * drag) * dt
	s.x = clampf(s.x + s.y * dt, -0.5, 0.5)
	_swing[thing] = s
	return s.x


## By its wire on a point.
static func hang_at(thing: Node3D, at: Vector3, wire: float, turned: float) -> void:
	thing.rotation.z = turned
	thing.position = at - Vector3(-sin(turned), cos(turned), 0) * wire


## The same pictures with the chest a pixel lower and the feet where they were. The row that goes is the one at his belt.
func _breathed_out() -> Texture2D:
	var a := _sheet.get_image()
	if a.is_compressed():
		a.decompress()
	var b := a.duplicate() as Image
	var w := int(_cell.x)
	var h := int(_cell.y)
	for y in int(_grid.y):
		for x in int(_grid.x):
			var one := a.get_region(Rect2i(x * w, y * h, w, h))
			var full := one.get_used_rect()
			var belt := int(lerpf(full.position.y, _foot, 0.56))
			b.fill_rect(Rect2i(x * w, y * h + full.position.y, w, 1), Color(0, 0, 0, 0))
			b.blit_rect(one, Rect2i(0, full.position.y, w, belt - full.position.y), Vector2i(x * w, y * h + full.position.y + 1))
	return ImageTexture.create_from_image(b)
