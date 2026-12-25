extends Node3D
## A living creature drawn by hand, standing in the built scene. A stance is a row of pictures, each held for its time.
## One pixel of the drawing is one pixel of the scene, and whatever it does moves by whole pixels.
## big_crab.gd and small_crab.gd say which pictures there are and what is shown when.
const LOOK := preload("drawn.gdshader")
const SLAB := preload("drawn_slab.gdshader")
const PX := 57.0                      # pixels to a metre

var pictures: Array                   # their names, in the order of the sheet
var deep := 230.0                     # how many pixels it lies in the salt before it gets up
var plate := Node3D.new()             # what it carries, once that flies or lies about by itself
var sheet_mat := ShaderMaterial.new()
var shade_mat := ShaderMaterial.new()
var upright := Node3D.new()           # stays turned to the viewer however the creature is turned
var card := MeshInstance3D.new()
var stance := "carry"
var picture := ""
var row: Array = []                   # what comes next: when, picture, push down (below 0) or up, push sideways
var ran := 0.0                        # seconds since the row began
var went := 0.0                       # metres walked
var here := Vector3.ZERO
var give := Vector2.ZERO              # how far it is pressed down, and how fast that changes
var sway := Vector2.ZERO
var out_of := 1.0                     # 0 still in the salt, 1 out of it
var clock := 0.0
var mood := 1.0                       # how lively it is while standing
var shiver := 0.0                     # metres it trembles
var buried := false                   # only what it carries shows, lying on the salt like something thrown away
var air := false                      # thrown
var held := true                      # false when it has lost what it carried
var rng := RandomNumberGenerator.new()


## sheet: the picture with all of them, cells to a row and rows. cell: size of one. ground: the row the feet stand on.
func _init(sheet: Texture2D, grid: Vector2, cell: Vector2, ground: float, names: Array, thing: Texture2D, view: float) -> void:
	pictures = names
	add_child(upright)
	for m: ShaderMaterial in [sheet_mat, shade_mat]:
		m.shader = LOOK
		for v in [["sheet", sheet], ["grid", grid], ["foot", ground / cell.y], ["size", cell]]:
			m.set_shader_parameter(v[0], v[1])
	var q := QuadMesh.new()
	q.size = cell / PX
	q.center_offset = Vector3(0, (ground - cell.y * 0.5) / PX, 0)
	card.mesh = q
	card.material_override = sheet_mat
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	card.rotation.x = -view
	card.position = Vector3(0, sin(view), cos(view)) * 1.4      # a step to the viewer, so that the ground does not cut its feet
	upright.add_child(card)
	_shade(q, shade_mat).rotation.y = 0.55
	add_child(plate)
	# Thick enough to be a thing: the picture outside, dark iron behind it
	for i in 6:
		var m := MeshInstance3D.new()
		var leaf := QuadMesh.new()
		leaf.size = thing.get_size() / PX
		m.mesh = leaf
		m.position.z = (0.10 - 0.04 * i) * minf(1.0, leaf.size.x / 2.0)
		m.material_override = ShaderMaterial.new()
		m.material_override.shader = SLAB
		m.material_override.set_shader_parameter("sheet", thing)
		m.material_override.set_shader_parameter("edge", [0.0, 1.0, 1.0, 1.0, 1.0, 0.70][i])      # the side one never sees is the same, plainer and darker
		plate.add_child(m)


## Something that only casts a shadow.
func _shade(mesh: Mesh, look: Material = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = look
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	upright.add_child(m)
	return m


## A lump for the shadow of a belly or a claw, which a flat drawing does not have.
func _lump(size: Vector3, at: Vector3) -> MeshInstance3D:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	var m := _shade(ball)
	m.scale = size
	m.position = at
	return m


func materials() -> Array:
	return [sheet_mat]


## ---- what it shows

func set_stance(title: String) -> void:
	pose(title, 0.0)
	give = Vector2.ZERO
	sway = Vector2.ZERO
	out_of = 0.0 if title == "flat" else 1.0
	_place()


## The pictures bring their own times, so the seconds asked for do not matter.
func pose(_title: String, _seconds: float, _kind := "out") -> void:
	pass


func _play(what: Array) -> void:
	row = what
	ran = 0.0
	_turn_over()


func _turn_over() -> void:
	while not row.is_empty() and ran >= row[0][0] - 0.0001:
		var r: Array = row.pop_front()
		show_picture(r[1])
		give.y += r[2]
		sway.y += r[3]


func show_picture(title: String) -> void:
	if title == picture:
		return
	picture = title
	_tell("index", float(pictures.find(title)))


func _tell(key: String, value: Variant) -> void:
	for m: ShaderMaterial in [sheet_mat, shade_mat]:
		m.set_shader_parameter(key, value)


## Which picture goes with a step, 0 or 1. moving is false once it stands.
func _step(_odd: int, _moving: bool) -> void:
	pass


## What it does while nothing happens.
func _idle(_dt: float) -> void:
	pass


func stride() -> float:
	return 0.85


func tick(dt: float) -> void:
	clock += dt
	ran += dt
	_turn_over()
	var step := position - here
	here = position
	step.y = 0.0
	if row.is_empty():
		var moving := step.length() > 0.012 and step.length() < 2.0 and not air
		if moving:
			went += step.length()
		_step(int(went / stride()) % 2, moving)
	_idle(dt)
	if stance != "flat" and out_of < 1.0:
		out_of = minf(1.0, out_of + dt / 0.22)
		if out_of >= 1.0:
			give.y += 1.4
	var left := dt
	while left > 0.0:      # stiff springs want small steps
		var h := minf(left, 1.0 / 240.0)
		give.y += (-900.0 * give.x - 26.0 * give.y) * h
		give.x += give.y * h
		sway.y += (-700.0 * sway.x - 22.0 * sway.y) * h
		sway.x += sway.y * h
		left -= h
	_place()


## How many pixels it rises with each breath.
func breath() -> float:
	return 1.0


func _place() -> void:
	upright.basis = basis.inverse() if absf(basis.determinant()) > 0.0001 else Basis.IDENTITY
	_tell("lift", roundf((0.5 + 0.5 * sin(clock * 2.6 * maxf(1.0, mood))) * breath()) + clampf(roundf(give.x * 300.0), -8.0, 8.0))
	_tell("lean", sway.x)
	_tell("shift", roundf(rng.randf_range(-1.0, 1.0) * shiver * PX))
	_tell("sunk", roundf((1.0 - out_of) * deep))
	plate.visible = buried or not held
	if held:
		var at := lies() if buried else Transform3D(Basis.IDENTITY, carried_at())
		plate.transform = Transform3D(basis.inverse() * at.basis, basis.inverse() * at.origin)


## ---- where things are

## What it carries, while the creature still hides beneath it. From its feet, as the world is turned.
func lies() -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(-PI / 2 + 0.06, 0.35, 0.0)), Vector3(0.2, 0.12, 0.3))


## From where the thing it carries flies off. From its feet, as the world is turned.
func carried_at() -> Vector3:
	return Vector3(0, 1, 0)


func bury(on: bool) -> void:
	buried = on
	upright.visible = not on
	_place()


## To a place on the ground.
func go(at: Vector2, heading := NAN) -> void:
	position = Vector3(at.x, position.y, at.y)
	if not is_nan(heading):
		rotation.y = heading


## Where a blow lands, in the world.
func heart() -> Vector3:
	return position + Vector3(0, 0.5, 0)


## Where its sign hangs, in the world.
func sign_at() -> Vector3:
	return position + Vector3(0, 1.6, 0)
