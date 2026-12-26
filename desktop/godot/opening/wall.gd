extends "res://world/scenic/scene.gd"
## The top of the sea wall at dusk. Beyond it lies the dry lake, and a wall of salt dust that comes nearer all the time.
## opening.gd says how near it is; the light, the wind and what can still be seen follow from that.
const Lamp = preload("lamp.gd")
const Carry = preload("carry.gd")
const Figure = preload("figure.gd")
const T = preload("res://world/scenic/tones.gd")
const LOOK := Vector2(0.0, 4.95)
const HOR := 4.95
const BACK := -2.6                     # where the parapet stands
const GAP := Vector2(4.7, 7.3)
const PAN := -1.7
const HOOK := Vector3(7.02, 2.30, -1.95)
const NORA := Vector2(6.60, -1.55)       # from here she reaches the hook, see HOOK in studies/opening/art/move_nora.py
const TOBY := Vector2(1.9, -1.30)
const SITS := Vector2(-7.02, -1.32)      # the digger with the salt in the boot
## The way the salt diggers have tried, marked with bare posts from the gap past the tug and on: place in the picture, how far below the horizon, lean, height.
## Beyond them only what the map puts there; it is painted by studies/opening/art/paint_shore.py
const STAKES := [[5.23, 2.293, 0.04, 1.28], [3.15, 1.440, -0.03, 1.16], [1.83, 0.996, 0.07, 1.34], [1.32, 0.752, 0.00, 1.22], [0.83, 0.583, -0.06, 0.86], [0.46, 0.463, 0.03, 1.30], [0.32, 0.371, -0.02, 1.18], [0.14, 0.296, 0.05, 1.26], [0.15, 0.228, 0.00, 1.10], [0.21, 0.165, -0.04, 1.30], [0.30, 0.107, 0.03, 1.20]]

class Ground extends "res://world/scenic/plan.gd":
	func _init() -> void:
		spot = Vector2(-8.3, -0.85)
		yard = Rect2(-14, -8, 28, 12)
		blocks = [[SITS.x - 0.15, SITS.y - 0.18, 0.42, 0.28, 0.0], [-5.6, -1.75, 0.62, 0.42, 0.0], [-4.1, -1.7, 0.55, 0.40, 0.0], [NORA.x, NORA.y, 0.20, 0.14, 0.0], [8.15, -1.95, 0.30, 0.25, 0.0], [9.6, -1.6, 1.05, 0.60, 0.0], [10.9, -1.65, 0.45, 0.50, 0.0], [1.2, -2.0, 0.85, 0.28, 0.0], [3.57, -1.64, 1.02, 0.26, 0.14], [-1.68, 1.38, 3.25, 0.20, 0.50], [TOBY.x, TOBY.y, 0.22, 0.14, 0.0]]     # the last two but one are the vessels: from the steps to the lane, and from there down

	func floor_at(p: Vector2) -> float:
		return 0.0 if p.y > BACK - 0.2 else maxf(PAN, (p.y - BACK + 0.2) * 0.62)

	func inside(p: Vector2) -> bool:
		if p.y < BACK + 0.45:
			return p.x > GAP.x + 0.35 and p.x < GAP.y - 0.3 and p.y > -6.2
		return p.x > -10.6 and p.x < 10.8 and p.y < 1.5


var front := -12.8                     # toe of the dust. At first one sees everything there is out there, then it goes, one thing after another
var over := -99.0                      # and of what comes over the wall in the end
var gloom := 0.0                       # how dark the dust has made the sky
var _sunk := 0.0
var day := 1.0                         # the sun itself. It shines in low from the left until the dust has swallowed it, and then it is gone at once
var burning := 0.0                     # Nora's lamp
var lantern := 0.0                     # the one Cal carries
var nora: Figure
var toby: Figure                       # waits with a tin cup for the water, his dog beside him
var dog
var diggers := {}                      # four with salt in their clothes: boot, cloth, basket, last. See studies/opening/art/move_diggers.py for what each of them does
var hung: Lamp
var carried: Lamp
var _carry := Carry.new()
var _hung_light: OmniLight3D
var _on_her: OmniLight3D               # the same flame, for Nora alone
var _light: OmniLight3D
var _stakes: Array[Node3D] = []
var _gone := {}                        # those the dust has taken
var _reached := -99.0
var fleet := PackedVector4Array()      # birds far out, on the run
var stones: ShaderMaterial             # what we walk on
var posts: ShaderMaterial              # out on the flat there is more light from the sky than behind the wall


func _init() -> void:
	plan = Ground.new()
	uneven = 0.0
	to_sun = Vector3(-0.80, 0.46, -0.34)
	views = [["front", LOOK.x, LOOK.y]]
	fleet.resize(11)


func build() -> void:
	light()
	dress()
	_backdrop()
	_grade()
	people()
	_hear()
	finish()
	final.set_shader_parameter("shallow", 0.0)      # everything out here is worth looking at


func own(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://opening/" + path)
	surfaces.append(m)
	return m


func own_copy(m: ShaderMaterial) -> ShaderMaterial:
	var c: ShaderMaterial = m.duplicate()
	surfaces.append(c)
	return c


func _backdrop() -> void:
	sky = own("shore.gdshader")
	for f in [["sky_tex", "sky_dusk"], ["cloud_tex", "cloud_dusk"], ["shore_tex", "far_shore"], ["salt_tex", "salt_dusk"], ["dust_far", "dust"], ["strokes", "strokes"]]:
		sky.set_shader_parameter(f[0], load("res://opening/art/%s.png" % f[1]))
	sky.set_shader_parameter("home", LOOK)
	sky.set_shader_parameter("hor", HOR)
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(W / DENSITY * 1.02, H / DENSITY * 1.02)
	m.mesh = q
	m.material_override = sky
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(0, 0, -100)
	cam.add_child(m)


func _grade() -> void:
	post = own("dusk.gdshader")
	post.set_shader_parameter("wall_z", BACK - 0.5)
	for f in [["dust_far", "dust"], ["dust_mid", "bank"], ["dust_low", "roller"], ["strokes", "strokes"]]:
		post.set_shader_parameter(f[0], load("res://opening/art/%s.png" % f[1]))
	post.set_shader_parameter("mirrored", true)
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	m.mesh = q
	m.extra_cull_margin = 1000.0
	m.material_override = post
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(0, 0, -2.0)
	cam.add_child(m)


func dress() -> void:
	for part in ["paving", "parapet", "steps", "mooring", "staff", "gallows", "load", "queue", "left", "weeds", "near"]:
		var k := Kit.new(hash(part) % 9973)
		call("_" + part, k)
		k.bake(set_root, part, pixel)
	posts = own_copy(pixel)
	for i in STAKES.size():
		var one: Array = STAKES[i]
		var far: float = (one[1] + 0.16) / 2.35
		var k := Kit.new(700 + i)
		_stake(k, one[2], one[3], maxf(0.052, 1.0 / DENSITY / far))
		var n := Node3D.new()
		k.bake(n, "Stake", posts)
		n.scale = Vector3.ONE * far
		n.set_meta("x", one[0])
		n.set_meta("slide", clampf(0.05 + 0.62 * float(one[1]) / 4.0, 0.0, 1.0))
		var back := 10.2 - float(one[1])       # dusk.gdshader tells by this what the dust has reached
		n.position = Vector3(one[0], (HOR - float(one[1]) - back * sin(tilt)) / cos(tilt), -back)
		set_root.add_child(n)
		_stakes.append(n)


## A post that says: up to here it holds. Salt has climbed it. thick: never less than two pixels across, however far off
func _stake(k: Kit, lean: float, high: float, thick: float) -> void:
	k.push(Transform3D(Kit.turn(0.0, 0.0, lean), Vector3.ZERO))
	var top := high / cos(tilt)
	k.rod(Vector3(0, -0.1, 0), Vector3(0, top, 0), thick, "7d6558", Kit.WOOD, 0.7, 7)
	k.rod(Vector3(0, top, 0), Vector3(0.004, top + 0.03, 0), thick * 0.72, "b39a86", Kit.WOOD, 0.3, 7)
	k.lathe(Vector3(0, -0.06, 0), [Vector2(thick * 2.7, 0), Vector2(thick * 1.7, 0.05), Vector2(thick * 1.12, 0.13), Vector2(thick, 0.26)], "dcb48e", Kit.SALT, 0.0, Basis.IDENTITY, 9)
	k.pop()


func _paving(k: Kit) -> void:
	k.box(Vector3(0, -0.36, 1.6), Vector3(30, 0.42, 9.0), "554a58", Kit.STONE, 0.1)
	stones = own("quay.gdshader")
	for f in [["skin", "quay"], ["face", "quay_face"]]:
		stones.set_shader_parameter(f[0], load("res://opening/art/%s.png" % f[1]))
	var m := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(28, 7)
	m.mesh = q
	m.material_override = stones
	m.position = Vector3(0, 0, 1.05)
	set_root.add_child(m)


## Waist high, worn by generations of elbows. Every few metres a pillar, where the lines were made fast.
func _parapet(k: Kit) -> void:
	for side in [[-15.0, GAP.x], [GAP.y, 15.0]]:
		k.box(Vector3((side[0] + side[1]) * 0.5, 0.33, BACK), Vector3(side[1] - side[0] - 0.02, 0.66, 0.40), "4a4152", Kit.STONE, 0.3)      # rubble and mortar inside, or the lake would shine through the joints
		k.push(Transform3D(Basis.IDENTITY, Vector3(side[0], -0.02, BACK)))
		var chipped := k.r(0, 9)
		k.ashlar(side[1] - side[0], func(x: float) -> float: return 0.56 - 0.12 * step_at(vary(x * 0.7 + chipped)), 0.50, T.STONE, 0.29, 0.5, 1.0)
		k.pop()
		var x: float = side[0]
		while x < side[1] - 0.05:
			var w := minf(k.r(0.9, 1.5), side[1] - x)
			if w > 0.3:
				k.box(Vector3(x + w * 0.5, 0.62, BACK), Vector3(w - 0.03, 0.13, 0.62), k.pick(T.STONE), Kit.STONE, 0.7, Kit.turn(k.r(-0.01, 0.01), 0, k.r(-0.008, 0.008)))
			x += w
	for x: float in [-10.6, -7.1, -3.0, 0.0, 3.05, GAP.x - 0.22, GAP.y + 0.22, 11.0]:
		k.box(Vector3(x, 0.42, BACK), Vector3(0.62, 0.92, 0.70), k.pick(T.STONE), Kit.STONE, 0.7)
		k.box(Vector3(x, 0.93, BACK), Vector3(0.74, 0.14, 0.82), "a9a2a6", Kit.STONE, 0.6)
	for x: float in [-8.8, -1.5, 9.2]:     # rings, and the rope marks under them
		k.lathe(Vector3(x, 0.34, BACK + 0.28), [Vector2(0.13, -0.02), Vector2(0.17, 0.0), Vector2(0.13, 0.02), Vector2(0.10, 0.0), Vector2(0.13, -0.02)], "7a4a3c", Kit.STEEL, 0.8, Kit.turn(0, PI / 2 - 0.3), 14)
		k.box(Vector3(x, 0.50, BACK + 0.26), Vector3(0.10, 0.10, 0.10), "5d4a48", Kit.STEEL, 0.8)


static func vary(x: float) -> float:
	return sin(x) * 0.5 + sin(x * 2.7) * 0.5


static func step_at(x: float) -> float:
	return 1.0 if x > 0.72 else 0.0


## Down to where boats lay once. The last steps are newer than the first: the water never needed them.
func _steps(k: Kit) -> void:
	var mid := (GAP.x + GAP.y) * 0.5
	for i in 8:
		k.box(Vector3(mid, -0.10 - i * 0.215, BACK - 0.42 - i * 0.36), Vector3(GAP.y - GAP.x + 0.1, 0.24, 0.42), k.pick(T.STONE) if i < 5 else "9a7658", Kit.STONE if i < 5 else Kit.WOOD, 0.6, Kit.turn(0, k.r(-0.01, 0.01), k.r(-0.01, 0.01)))
	k.box(Vector3(mid, -0.10, -2.86), Vector3(GAP.y - GAP.x + 0.2, 0.2, 0.84), T.STONE[1], Kit.STONE, 0.7)
	for x: float in [GAP.x - 0.20, GAP.y + 0.20]:
		for i in 2:
			k.box(Vector3(x, 0.10 - i * 0.43, BACK - 0.65 - i * 0.72), Vector3(0.40, 0.62, 0.78), k.pick(T.STONE), Kit.STONE, 0.7)


## Iron bollards that nothing has been tied to for longer than anybody remembers. One is a good seat.
func _mooring(k: Kit) -> void:
	for x: float in [-5.6, 12.6]:
		var o := Vector3(x, 0, -1.75)
		k.box(o + Vector3(0, 0.07, 0), Vector3(1.05, 0.15, 0.80), "6b4a48", Kit.STEEL, 0.9)
		k.lathe(o + Vector3(0, 0.14, 0), [Vector2(0.30, 0), Vector2(0.24, 0.10), Vector2(0.22, 0.50), Vector2(0.36, 0.60), Vector2(0.38, 0.70), Vector2(0.28, 0.80), Vector2(0, 0.83)], "7d4a40", Kit.STEEL, 0.9, Basis.IDENTITY, 18)
		for c in [[-0.42, -0.28], [0.42, -0.28], [-0.42, 0.28], [0.42, 0.28]]:
			k.lathe(o + Vector3(c[0], 0.14, c[1]), [Vector2(0.06, 0), Vector2(0.06, 0.05), Vector2(0, 0.06)], "4b3a40", Kit.STEEL, 0.4, Basis.IDENTITY, 6)
	for i in 4:                            # a coil of rope that has gone stiff
		var r := 0.46 - i * 0.045
		k.lathe(Vector3(-4.1 + i * 0.012, 0.06 + i * 0.075, -1.7), [Vector2(r - 0.05, 0), Vector2(r, 0.045), Vector2(r + 0.05, 0), Vector2(r, -0.045), Vector2(r - 0.05, 0)], ["e8c896", "c29a68"][i % 2], Kit.CLOTH, 0.3, Basis.IDENTITY, 20)
	var end := []                          # its end lies in a bend on the stones and goes once round the bollard
	for i in 9:
		var s := i / 8.0
		end.append(Vector3(lerpf(-4.42, -5.28, s), 0.05 + 0.05 * s * s, -1.40 + 0.20 * sin(s * 5.2) * (1.0 - s) - 0.10 * s))
	for i in 7:
		var a := PI * 0.42 - i / 6.0 * PI * 0.95
		end.append(Vector3(-5.6 + 0.29 * sin(a + 0.35), 0.24 + 0.015 * i, -1.75 + 0.29 * cos(a + 0.35)))
	k.hose(end, 0.042, "dcb98a", Kit.CLOTH)
	# Somebody's bench: a rudder blade on two stones
	k.box(Vector3(0.62, 0.17, -2.0), Vector3(0.34, 0.36, 0.40), T.STONE[3], Kit.STONE, 0.7)
	k.box(Vector3(1.85, 0.17, -2.0), Vector3(0.34, 0.36, 0.40), T.STONE[0], Kit.STONE, 0.7)
	k.box(Vector3(1.22, 0.40, -2.0), Vector3(1.75, 0.09, 0.46), "4f7f7c", Kit.WOOD, 0.8, Kit.turn(0.02, 0, 0.01))


## The staff that told the harbour how deep it was. It still says where the water stood.
func _staff(k: Kit) -> void:
	var o := Vector3(3.62, 0.0, BACK - 0.44)
	k.box(o + Vector3(0, 0.10, 0), Vector3(0.24, 3.6, 0.10), "e8dcc2", Kit.PAINT, 0.7)
	for i in 9:
		k.box(o + Vector3(-0.05 if i % 2 else 0.05, -1.5 + i * 0.40, 0.052), Vector3(0.14, 0.19, 0.012), "b4492d", Kit.PAINT, 0.5)
	k.box(o + Vector3(0, 1.93, 0), Vector3(0.34, 0.08, 0.18), "5d4a48", Kit.STEEL, 0.6)


## The old boat davit in the gap. A lamp hangs from it whenever somebody is still out.
func _gallows(k: Kit) -> void:
	Lamp.davit(k, Vector3(8.15, 0, -1.95), HOOK)


## Salt as it comes off the shovel: round, slid to one side, and with a bite out of it where somebody has taken some already.
func _heap(k: Kit, at: Vector3, half: Vector2, high: float, seed_: float) -> void:
	const RINGS := 10
	const PARTS := 32
	var lean := Vector2(sin(seed_ * 5.0), cos(seed_ * 5.0)) * 0.16
	var bite := Vector2(cos(seed_ * 3.0), 0.75) * 0.52
	var up := func(q: Vector2) -> float:
		var d := minf(1.0, (q - lean * (1.0 - q.length())).length())
		var v := 1.0 - pow(d, 1.5)
		v += v * 0.11 * (sin(q.x * 6.0 + seed_) + sin(q.y * 7.0 - seed_ * 2.0) + 0.6 * sin((q.x + q.y) * 13.0 + seed_))
		return maxf(0.0, v - 0.34 * exp(-(q - bite).length_squared() / 0.075)) * high
	var spot := func(i: int, j: int) -> Vector2:
		return Vector2.from_angle(TAU * j / PARTS) * (float(i) / RINGS)
	for i in RINGS:
		for j in PARTS:
			var first := k.pos.size()
			for c: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				var q: Vector2 = spot.call(c.x, c.y)
				var e := 0.04
				var n := Vector3((up.call(q - Vector2(e, 0)) - up.call(q + Vector2(e, 0))) / (2.0 * e * half.x), 1.0, (up.call(q - Vector2(0, e)) - up.call(q + Vector2(0, e))) / (2.0 * e * half.y))
				k.vert(at + Vector3(q.x * half.x, up.call(q), q.y * half.y), n.normalized(), Color("f1e8dc"), q * half, half, Kit.SALT, 0.1, seed_)
			k.idx.append_array(PackedInt32Array([first, first + 1, first + 2, first, first + 2, first + 3]))


## What the salt diggers have carried up today, and their tools against the wall.
func _load(k: Kit) -> void:
	for b in [[8.98, -1.38, 0.44], [10.98, -1.98, 0.37], [10.78, -1.42, 0.30]]:
		for i in 5:
			k.lathe(Vector3(b[0], i * 0.12, b[1]), [Vector2(b[2] * 0.8 + i * 0.02, 0), Vector2(b[2] * 0.87 + i * 0.02, 0.05), Vector2(b[2] * 0.82 + i * 0.02, 0.11)], ["a8703e", "8f5c34"][i % 2], Kit.WOOD, 0.4, Basis.IDENTITY, 14)
		_heap(k, Vector3(b[0], 0.50, b[1]), Vector2(b[2], b[2]) * 0.94, 0.30, b[0])
	k.flex = func(q: Vector3) -> float: return Kit.ROOTED + clampf((0.56 - q.y) * 1.3, 0.0, 0.35) if q.y < 0.56 else 0.0      # only what hangs below the cord goes with the wind
	k.skin(func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var hang := maxf(0.0, (v - 0.62) / 0.38)
		var r := 0.475 * sin(minf(v / 0.62, 1.0) * PI * 0.5) + hang * (0.05 + 0.035 * sin(a * 9.0) + 0.03 * sin(a * 4.0 + 1.0))
		var y := 0.55 + 0.20 * pow(maxf(0.0, cos(minf(v / 0.62, 1.0) * PI * 0.5)), 0.7) * (1.0 + 0.10 * sin(a * 3.0)) - hang * (0.13 + 0.05 * sin(a * 5.0 + 2.0))
		return Vector3(8.98 + r * cos(a), y, -1.38 + r * sin(a))
	, 54, 14, Vector2(2.9, 0.8), Color("cdbf9f"), Kit.CLOTH, 0.25)
	k.flex = Callable()
	k.lathe(Vector3(8.98, 0.55, -1.38), [Vector2(0.475, -0.022), Vector2(0.505, 0.0), Vector2(0.475, 0.022), Vector2(0.45, 0.0), Vector2(0.475, -0.022)], "6b4a30", Kit.CLOTH, 0.0, Basis.IDENTITY, 24)
	for t in [[-4.72, 0.13]]:              # one is enough: two side by side look like one with two handles
		var up := Vector3(t[0] + t[1], 1.34, BACK + 0.34)      # a salt rake, its head up, or one would only see a stick
		k.rod(Vector3(t[0], 0.03, BACK + 0.62), up, 0.034, "a06c46", Kit.WOOD, 0.4, 6)
		k.box(up, Vector3(0.46, 0.085, 0.07), "8a7a80", Kit.STEEL, 0.6, Kit.turn(0, 0, -t[1]))
		for i in 6:
			k.box(up + Vector3(-0.20 + i * 0.08, 0.10 + t[1] * (0.20 - i * 0.08), 0.02), Vector3(0.028, 0.15, 0.04), "8a7a80", Kit.STEEL, 0.6, Kit.turn(0, 0, -t[1]))
	k.box(Vector3(-9.6, 0.26, -1.9), Vector3(0.9, 0.52, 0.62), "9a6a44", Kit.WOOD, 0.8, Kit.turn(0.1))
	k.box(Vector3(-9.6, 0.55, -1.9), Vector3(0.96, 0.07, 0.68), "b07c50", Kit.WOOD, 0.8, Kit.turn(0.1))


## What the harbour left behind, and what people have hung on it since.
func _left(k: Kit) -> void:
	# An anchor against the wall, taller than Toby
	k.push(Transform3D(Kit.turn(0.12, -0.30, 0.10), Vector3(-11.35, 0.02, -1.62)))
	k.beam(Vector3(0, 0.10, 0), Vector3(0, 1.50, 0), 0.11, 0.09, "7d4a40", Kit.STEEL, 0.9)
	k.rod(Vector3(-0.52, 1.30, 0.02), Vector3(0.52, 1.36, 0.02), 0.045, "6b4a48", Kit.STEEL, 0.9, 8)
	for s: float in [-1.0, 1.0]:
		k.lathe(Vector3(s * 0.52, 1.33 + s * 0.03, 0.02), [Vector2(0, -0.07), Vector2(0.07, -0.03), Vector2(0.07, 0.03), Vector2(0, 0.07)], "6b4a48", Kit.STEEL, 0.8, Basis.IDENTITY, 8)
		var was := Vector3(0, 0.12, 0)
		for i in range(1, 7):
			var a := i / 6.0 * 1.15
			var p := Vector3(s * sin(a) * 0.62, 0.12 + (1.0 - cos(a)) * 0.62, 0)
			k.beam(was, p, 0.10, 0.12 - i * 0.008, "7d4a40", Kit.STEEL, 0.9)
			was = p
		k.quad(was + Vector3(-s * 0.16, -0.10, 0.06), was + Vector3(s * 0.05, 0.16, 0.06), was + Vector3(s * 0.02, 0.18, 0.05), was + Vector3(-s * 0.20, 0.02, 0.06), "8a5446", Kit.STEEL, 0.9)
		k.box(was + Vector3(-s * 0.04, 0.03, 0.05), Vector3(0.20, 0.24, 0.05), "8a5446", Kit.STEEL, 0.9, Kit.turn(0, 0, -s * 0.7))
	k.lathe(Vector3(0, 1.60, 0), [Vector2(0.10, -0.02), Vector2(0.125, 0.0), Vector2(0.10, 0.02), Vector2(0.08, 0.0), Vector2(0.10, -0.02)], "6b4a48", Kit.STEEL, 0.7, Kit.turn(0, PI / 2), 14)
	k.pop()
	# A lifebuoy, long past floating
	for i in 16:
		var a := TAU * i / 16.0
		var b := TAU * (i + 1) / 16.0
		k.rod(Vector3(0.0 + 0.275 * sin(a), 0.40 + 0.275 * cos(a), BACK + 0.42), Vector3(0.0 + 0.275 * sin(b), 0.40 + 0.275 * cos(b), BACK + 0.42), 0.085, "e9dcc4" if i % 4 == 0 else "cf6a40", Kit.CLOTH, 0.4, 7)
	k.cable(Vector3(-0.29, 0.56, BACK + 0.46), Vector3(0.29, 0.56, BACK + 0.46), 0.13, 0.024, "b89a72", 6, Kit.CLOTH)
	# Rope thrown over the wall and never taken in
	for i in 5:
		var loop := []
		for j in 13:
			var a := PI * j / 12.0
			loop.append(Vector3(-6.18 + (0.15 + 0.012 * i) * cos(a) + 0.018 * i, 0.68 - (0.42 + 0.028 * i) * pow(sin(a), 0.7), BACK + 0.34 + 0.014 * i))
		k.hose(loop, 0.024, ["b89a72", "a5855e", "c7ab80", "b08f68", "9a7b56"][i], Kit.CLOTH)
	k.hose([Vector3(-6.34, 0.66, BACK + 0.36), Vector3(-6.12, 0.60, BACK + 0.42), Vector3(-5.98, 0.68, BACK + 0.36)], 0.032, "c7ab80", Kit.CLOTH)
	k.box(Vector3(-6.16, 0.70, BACK + 0.30), Vector3(0.05, 0.05, 0.16), "5d4a48", Kit.STEEL, 0.6)
	k.crate(Vector3(SITS.x - 0.24, 0, SITS.y - 0.27), Vector3(0.62, 0.42, 0.46), "9a6a44", 0.0)
	# Cal's things on the crate he sits on: a rolled blanket and a mug
	k.rod(Vector3(-9.88, 0.68, -1.98), Vector3(-9.46, 0.68, -1.94), 0.095, "5d7f86", Kit.CLOTH, 0.3, 10)
	for x: float in [-9.78, -9.58]:
		k.lathe(Vector3(x, 0.68, -1.96), [Vector2(0.10, -0.012), Vector2(0.106, 0.0), Vector2(0.10, 0.012)], "8f6243", Kit.CLOTH, 0.2, Kit.turn(0, 0, PI / 2), 10)
	k.lathe(Vector3(-9.27, 0.585, -1.78), [Vector2(0.045, 0), Vector2(0.050, 0.085), Vector2(0.055, 0.09), Vector2(0.042, 0.085), Vector2(0.04, 0.03), Vector2(0, 0.03)], "e6dcc8", Kit.PAINT, 0.4, Basis.IDENTITY, 9)
	# Sacks, sewn shut, waiting for the morning
	for s in [[11.35, 0.0, -1.70, 0.1], [11.98, 0.0, -1.62, -0.2], [12.55, 0.0, -1.72, 0.3], [11.66, 0.27, -1.72, -0.1], [12.28, 0.27, -1.66, 0.15], [11.95, 0.53, -1.72, 0.05]]:
		k.push(Transform3D(Kit.turn(s[3]), Vector3(s[0], s[1], s[2])))
		var sag := k.r(0, 9)
		k.skin(func(u: float, v: float) -> Vector3:
			var a := TAU * u
			var y := v * 2.0 - 1.0
			var r := pow(maxf(1.0 - pow(absf(y), 3.0), 0.0), 0.5)
			return Vector3(y * 0.34, 0.145 + 0.145 * sin(a) * r * (1.0 + 0.10 * sin(y * 6.0 + sag)), 0.22 * cos(a) * r)
		, 16, 12, Vector2(0.9, 0.7), Color("bd9d74").lerp(Color("d3b88f"), k.r(0, 1)), Kit.CLOTH, 0.4)
		k.box(Vector3(0.345, 0.15, 0), Vector3(0.05, 0.06, 0.26), "a5855e", Kit.CLOTH, 0.2)
		k.pop()


## What grows on salt: a few dry stalks, and the red kind that likes it.
func _weeds(k: Kit) -> void:
	for p in [[-8.05, -2.12, 0.62, 1], [-7.75, -2.16, 0.42, 0], [-4.55, -2.14, 0.46, 1], [-1.95, -2.15, 0.40, 0], [2.55, -2.14, 0.50, 1], [2.32, -2.12, 0.34, 0], [7.95, -2.10, 0.44, 1], [10.62, -2.14, 0.52, 0], [-10.3, -2.14, 0.50, 0], [-6.35, 1.42, 0.36, 1], [5.42, 0.30, 0.34, 0], [0.42, 3.10, 0.48, 1], [-7.70, 2.06, 0.30, 0], [8.30, 2.28, 0.40, 1]]:
		var at := Vector3(p[0], 0.0, p[1])
		k.flex = func(q: Vector3) -> float: return Kit.ROOTED + clampf(q.y * 0.75, 0.0, 0.5)
		var tones: Array = [["c8a660", "e0c07a", "a98850"], ["9a4f55", "b8685c", "7c4452"]][p[3]]
		for i in 9 + int(p[2] * 16.0):
			var a := k.r(0, TAU)
			var out := Vector3(sin(a), 0, cos(a) * 0.7) * k.r(0.04, 0.32) * float(p[2])
			var b := at + out * 0.3
			var tip := b + out + Vector3(0, float(p[2]) * k.r(0.28, 0.74), 0)
			var side := Vector3(0.017, 0, 0)
			k.quad(b - side, b + side, tip + side * 0.6, tip - side * 0.6, tones[k.rng.randi() % 3], Kit.CLOTH, 0.0)
	k.flex = Callable()


## Nobody waits here in person. Everybody has put something down to keep the place, always behind the last one: from the steps, where the water
## will come up, across the paving and down to us. Where one walks they have left a gap. And one boot.
func _queue(k: Kit) -> void:
	_pail(k, Vector3(4.40, 0, -1.76), 0.25, 0.42, "8f9aa6", Kit.STEEL)
	# A milk can
	var o := Vector3(3.90, 0, -1.66)
	k.lathe(o, [Vector2(0.15, 0), Vector2(0.165, 0.03), Vector2(0.165, 0.34), Vector2(0.10, 0.45), Vector2(0.10, 0.52), Vector2(0.135, 0.53), Vector2(0.135, 0.57), Vector2(0.05, 0.60), Vector2(0.035, 0.63), Vector2(0, 0.64)], "b9c4b4", Kit.PAINT, 0.35, Basis.IDENTITY, 16)
	for s: float in [-1.0, 1.0]:
		k.rod(o + Vector3(s * 0.155, 0.30, 0.0), o + Vector3(s * 0.12, 0.44, 0.0), 0.018, "6b5a5e", Kit.STEEL, 0.4, 5)
	_canister(k, Vector3(3.40, 0, -1.58), 0.3, ["a83f32", "8d342c", "7d2f2a"])
	# An enamel basin with a blue rim. It waits for the water like the rest
	o = Vector3(2.80, 0, -1.55)
	k.lathe(o, [Vector2(0.20, 0), Vector2(0.24, 0.04), Vector2(0.38, 0.21), Vector2(0.42, 0.22), Vector2(0.40, 0.25), Vector2(0.35, 0.22), Vector2(0.20, 0.06), Vector2(0, 0.06)], "ece6d8", Kit.PAINT, 0.12, Basis.IDENTITY, 24)
	k.lathe(o + Vector3(0, 0.225, 0), [Vector2(0.375, -0.016), Vector2(0.44, -0.004), Vector2(0.44, 0.022), Vector2(0.375, 0.040)], "3f6fa0", Kit.PAINT, 0.0, Basis.IDENTITY, 24)
	# --- here one walks ---
	_pail(k, Vector3(1.00, 0, 0.02), 0.30, 0.36, "a8703e", Kit.WOOD)
	k.push(Transform3D(Kit.turn(-0.5), Vector3(0.46, 0, 0.32)))      # the boot
	k.rod(Vector3(-0.06, 0.10, 0), Vector3(-0.09, 0.46, 0), 0.10, "3f5a4a", Kit.RUBBER, 0.5, 10)
	k.lathe(Vector3(-0.09, 0.46, 0), [Vector2(0.105, -0.03), Vector2(0.125, 0.0), Vector2(0.10, 0.025), Vector2(0.075, -0.02)], "56735d", Kit.RUBBER, 0.4, Basis.IDENTITY, 10)
	k.box(Vector3(0.05, 0.08, 0), Vector3(0.32, 0.13, 0.17), "3f5a4a", Kit.RUBBER, 0.5)
	k.box(Vector3(0.03, 0.02, 0), Vector3(0.38, 0.04, 0.19), "c9b48c", Kit.RUBBER, 0.4)
	k.pop()
	# A kettle
	o = Vector3(-0.04, 0, 0.54)
	k.lathe(o, [Vector2(0.17, 0), Vector2(0.20, 0.03), Vector2(0.21, 0.12), Vector2(0.16, 0.24), Vector2(0.09, 0.28), Vector2(0.085, 0.30), Vector2(0.03, 0.32), Vector2(0.03, 0.35), Vector2(0, 0.36)], "4d7f8c", Kit.PAINT, 0.25, Basis.IDENTITY, 16)
	k.hose([o + Vector3(0.17, 0.10, 0.04), o + Vector3(0.26, 0.15, 0.06), o + Vector3(0.31, 0.27, 0.07)], 0.032, "4d7f8c", Kit.PAINT)
	k.hose([o + Vector3(-0.15, 0.24, 0), o + Vector3(-0.12, 0.40, 0), o + Vector3(0.0, 0.46, 0), o + Vector3(0.12, 0.40, 0), o + Vector3(0.15, 0.24, 0)], 0.016, "3a3034", Kit.STEEL)
	# The biggest pot of the noodle stall, its lid leaning on it
	o = Vector3(-0.72, 0, 0.86)
	k.lathe(o, [Vector2(0.30, 0), Vector2(0.38, 0.06), Vector2(0.40, 0.42), Vector2(0.45, 0.45), Vector2(0.43, 0.48), Vector2(0.37, 0.45), Vector2(0.36, 0.10), Vector2(0, 0.08)], "5b525e", Kit.STEEL, 0.5, Basis.IDENTITY, 18)
	for s: float in [-1.0, 1.0]:
		k.rod(o + Vector3(s * 0.42, 0.33, -0.10), o + Vector3(s * 0.42, 0.33, 0.10), 0.035, "7b6a6e", Kit.STEEL, 0.4, 6)
	k.lathe(o + Vector3(-0.10, 0.34, 0.47), [Vector2(0.38, -0.02), Vector2(0.36, 0.02), Vector2(0.10, 0.07), Vector2(0.05, 0.12), Vector2(0, 0.13)], "8a7a80", Kit.STEEL, 0.6, Kit.turn(0, 1.12, 0), 16)
	# A demijohn, sewn into wicker
	o = Vector3(-1.48, 0, 1.22)
	for i in 4:
		k.lathe(o + Vector3(0, i * 0.075, 0), [Vector2([0.18, 0.225, 0.24, 0.225][i], 0), Vector2([0.21, 0.24, 0.245, 0.21][i], 0.038), Vector2([0.215, 0.235, 0.235, 0.19][i], 0.073)], ["b5824a", "9c6c3c"][i % 2], Kit.WOOD, 0.4, Basis.IDENTITY, 14)
	k.lathe(o + Vector3(0, 0.29, 0), [Vector2(0.19, 0), Vector2(0.13, 0.10), Vector2(0.055, 0.15), Vector2(0.05, 0.24), Vector2(0.065, 0.25), Vector2(0.06, 0.28), Vector2(0, 0.28)], "5f9a80", Kit.PAINT, 0.0, Basis.IDENTITY, 14)
	k.rod(o + Vector3(0, 0.56, 0), o + Vector3(0, 0.62, 0), 0.035, "c98d54", Kit.WOOD, 0.3, 7)
	_pail(k, Vector3(-2.02, 0, 1.52), 0.21, 0.35, "3f6fa0", Kit.PAINT)
	_canister(k, Vector3(-2.54, 0, 1.80), -0.95, ["8a8a5e", "74744e", "5f5f42"])
	# A wash tub, the last but one
	o = Vector3(-3.20, 0, 2.14)
	k.lathe(o, [Vector2(0.36, 0), Vector2(0.38, 0.03), Vector2(0.45, 0.26), Vector2(0.48, 0.27), Vector2(0.46, 0.30), Vector2(0.42, 0.26), Vector2(0.35, 0.05), Vector2(0, 0.04)], "a3adb2", Kit.STEEL, 0.45, Basis.IDENTITY, 24)
	for s: float in [-1.0, 1.0]:
		k.hose([o + Vector3(s * 0.45, 0.22, -0.09), o + Vector3(s * 0.52, 0.17, 0.0), o + Vector3(s * 0.45, 0.22, 0.09)], 0.018, "6b6a72", Kit.STEEL)
	_pail(k, Vector3(-3.86, 0, 2.42), 0.15, 0.24, "c9a25e", Kit.STEEL)
	k.push(Transform3D(Kit.turn(-0.95), Vector3(-4.40, 0, 2.70)))      # and an oil tin with a wire for a handle, that is all he has
	k.box(Vector3(0, 0.16, 0), Vector3(0.24, 0.32, 0.24), "b98f4e", Kit.PAINT, 0.6)
	k.box(Vector3(0, 0.17, 0.122), Vector3(0.16, 0.16, 0.01), "4d7f8c", Kit.PAINT, 0.5)
	k.box(Vector3(0, 0.322, 0), Vector3(0.19, 0.01, 0.19), "2f2630", Kit.PAINT, 0.0)
	k.hose([Vector3(-0.11, 0.31, 0), Vector3(-0.07, 0.42, 0), Vector3(0.07, 0.42, 0), Vector3(0.11, 0.31, 0)], 0.012, "3a3034", Kit.STEEL)
	k.pop()


## Made for petrol once, and tall as a shin. hexes: sides, the pressed field, handle.
func _canister(k: Kit, at: Vector3, yaw: float, hexes: Array) -> void:
	k.push(Transform3D(Kit.turn(yaw), at))
	k.box(Vector3(0, 0.27, 0), Vector3(0.42, 0.50, 0.22), hexes[0], Kit.PAINT, 0.7)
	k.box(Vector3(0, 0.27, 0.115), Vector3(0.26, 0.28, 0.02), hexes[1], Kit.PAINT, 0.6)
	k.box(Vector3(-0.02, 0.58, 0), Vector3(0.24, 0.05, 0.06), hexes[2], Kit.PAINT, 0.5)
	for x: float in [-0.13, 0.09]:
		k.box(Vector3(x, 0.545, 0), Vector3(0.04, 0.07, 0.06), hexes[2], Kit.PAINT, 0.5)
	k.rod(Vector3(0.15, 0.50, 0), Vector3(0.25, 0.62, 0), 0.05, "4b4351", Kit.STEEL, 0.4, 7)
	k.pop()


func _pail(k: Kit, o: Vector3, r: float, h: float, col: String, stuff: int) -> void:
	k.lathe(o, [Vector2(r * 0.74, 0), Vector2(r * 0.78, 0.02), Vector2(r, h), Vector2(r * 1.06, h + 0.01), Vector2(r * 1.02, h + 0.035), Vector2(r * 0.92, h), Vector2(r * 0.72, 0.06), Vector2(0, 0.05)], col, stuff, 0.7, Basis.IDENTITY, 16)
	for y: float in [0.28, 0.72]:
		k.lathe(o + Vector3(0, h * y, 0), [Vector2(r * lerpf(0.78, 1.0, y), -0.02), Vector2(r * lerpf(0.78, 1.0, y) + 0.018, 0.0), Vector2(r * lerpf(0.78, 1.0, y), 0.02)], "5d4a48", Kit.STEEL, 0.6, Basis.IDENTITY, 16)
	for i in 6:                            # the handle has fallen to one side
		var a := PI * i / 6.0
		var b := PI * (i + 1) / 6.0
		k.rod(o + Vector3(cos(a) * r, h - sin(a) * 0.10, sin(a) * r * 1.02), o + Vector3(cos(b) * r, h - sin(b) * 0.10, sin(b) * r * 1.02), 0.013, "3a3034", Kit.STEEL, 0.4, 5)


## Close to us, half in the dark: a barrow, crates, a net on its poles. They frame the picture.
func _near(k: Kit) -> void:
	k.push(Transform3D(Kit.turn(-0.20), Vector3(-9.0, 0, 3.0)))      # its near side is in the shade all evening. Turned any further the low sun would just brush it, and that comes out as a grid of dots
	k.box(Vector3(0, 0.62, 0), Vector3(1.9, 0.10, 1.0), "8f6243", Kit.WOOD, 0.7)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0, 0.84, s * 0.50), Vector3(1.9, 0.36, 0.07), "a5714a", Kit.WOOD, 0.7)
		k.beam(Vector3(0.7, 0.66, s * 0.36), Vector3(2.3, 0.86, s * 0.36), 0.08, 0.09, "8f6243", Kit.WOOD, 0.6)
		k.beam(Vector3(0.62, 0.0, s * 0.38), Vector3(0.62, 0.6, s * 0.38), 0.08, 0.08, "7a5a4a", Kit.WOOD, 0.6)
	k.box(Vector3(-0.95, 0.84, 0), Vector3(0.07, 0.36, 1.0), "a5714a", Kit.WOOD, 0.7)
	k.tyre(Vector3(-0.55, 0.36, 0.62), 0.36, 0.12, Kit.turn(0, 0, 0), "2b2833", "7d4a40")
	_heap(k, Vector3(-0.1, 0.68, 0), Vector2(0.86, 0.45), 0.47, 4.0)
	k.pop()
	# A boat turned over, where it has lain since there was nothing left to row on. Planked, each plank over the edge of the next
	k.push(Transform3D(Kit.turn(0.10), Vector3(-12.15, 0, 3.15)))
	k.skin(func(u: float, v: float) -> Vector3:
		var a := PI * (1.03 - u * 1.06)
		var y := v * 2.0 - 1.0
		var full := pow(maxf(1.0 - pow(absf(y + 0.12) / 1.12, 2.6), 0.0), 0.62) if y > -0.12 else 1.0 - 0.10 * pow((y + 0.12) / 0.88, 2.0)
		var lap := 1.0 + 0.055 * fposmod(u * 9.0, 1.0)
		return Vector3(y * 2.25, 0.74 * sin(a) * lap * (0.55 + 0.45 * full), 0.80 * cos(a) * lap * full)
	, 72, 26, Vector2(2.6, 4.5), Color("4d6a6c"), Kit.WOOD, 0.8)
	k.beam(Vector3(-2.25, 0.76, 0), Vector3(1.7, 0.78, 0), 0.07, 0.10, "7a5a4a", Kit.WOOD, 0.7)
	k.beam(Vector3(1.66, 0.78, 0), Vector3(2.32, 0.10, 0), 0.08, 0.10, "7a5a4a", Kit.WOOD, 0.7)
	k.pop()
	# The net nobody has taken down, mended for the look of it. Corks along the top, two floats of green glass
	for x: float in [8.75, 12.9]:
		k.rod(Vector3(x, 0, 2.75), Vector3(x + 0.04, 1.95, 2.62), 0.055, "7a5a4a", Kit.WOOD, 0.6, 8)
		k.rod(Vector3(x, 0.02, 3.35), Vector3(x + 0.03, 1.30, 2.70), 0.035, "7a5a4a", Kit.WOOD, 0.6, 7)
	var a := Vector3(8.77, 1.86, 2.64)
	var b := Vector3(12.92, 1.86, 2.64)
	k.cable(a, b, 0.20, 0.035, "b89a72", 18, Kit.CLOTH)
	var line := func(t: float) -> Vector3: return a.lerp(b, t) - Vector3(0, 4.0 * 0.20 * t * (1.0 - t), 0)
	for i in 13:
		var p: Vector3 = line.call((i + 0.6) / 13.4)
		k.lathe(p, [Vector2(0, -0.065), Vector2(0.050, -0.045), Vector2(0.056, 0.0), Vector2(0.050, 0.045), Vector2(0, 0.065)], ["c98d54", "b5703e", "d8a468"][i % 3], Kit.WOOD, 0.5, Kit.turn(0, 0, PI / 2 + 0.1 * sin(i * 2.0)), 9)
	var hang := func(t: float, v: float) -> Vector3: return (line.call(t) as Vector3) + Vector3(0.05 * sin(v * 5.0 + t * 9.0), -v * (1.05 + 0.30 * sin(t * 7.0 + 1.0)), 0.10 * v + 0.05 * sin(t * 21.0) * v)
	for i in 38:                           # knotted both ways
		for j in 9:
			var t := i / 38.0
			var v := j / 9.0
			for d: float in [-1.0, 1.0]:
				var u := t + d / 76.0
				if u >= 0.0 and u <= 1.0:
					k.beam(hang.call(t if j % 2 == 0 else u, v), hang.call(u if j % 2 == 0 else t, v + 1.0 / 9.0), 0.017, 0.017, "8f7a68", Kit.CLOTH, 0.0)
	for g in [[0.22, 0.17], [0.55, 0.14]]:
		var p: Vector3 = (hang.call(g[0], 0.92) as Vector3) + Vector3(0, -0.02, 0.10)
		k.lathe(p, [Vector2(0, -g[1]), Vector2(g[1] * 0.6, -g[1] * 0.8), Vector2(g[1], 0), Vector2(g[1] * 0.8, g[1] * 0.6), Vector2(g[1] * 0.3, g[1] * 0.95), Vector2(0, g[1])], "4f9a86", Kit.PAINT, 0.0, Basis.IDENTITY, 14)
		k.lathe(p, [Vector2(g[1] * 1.0, -0.012), Vector2(g[1] * 1.05, 0.0), Vector2(g[1] * 1.0, 0.012)], "b89a72", Kit.CLOTH, 0.0, Basis.IDENTITY, 14)
		k.box(p + Vector3(-g[1] * 0.42, g[1] * 0.50, g[1] * 0.72), Vector3(0.05, 0.045, 0.02), "e9fff2", Kit.PAINT, 0.0)
	k.crate(Vector3(7.75, 0, 3.05), Vector3(0.72, 0.42, 0.56), "9a6a44", 0.25)


func people() -> void:
	cal = person("cal", plan.spot)
	var thrown: Node3D = cal.get_child(cal.get_child_count() - 1)
	thrown.position = Vector3(0, -0.05, 0.02)     # as with the others (figure.gd): the long shadow starts at his boots
	thrown.rotation.y = 0.6
	nora = Figure.moving("nora", PersonLook, Shade)
	nora.position = Vector3(NORA.x, 0, NORA.y)
	toby = Figure.moving("toby", PersonLook, Shade)
	toby.position = Vector3(TOBY.x, 0, TOBY.y)
	dog = Figure.moving("rusty", PersonLook, Shade)
	dog.position = Vector3(TOBY.x - 0.95, 0, TOBY.y + 0.25)
	dog.flip = true
	toby.also = func(dt: float) -> void:
		dog.skin.set_shader_parameter("edge", 0.55 * day)
		dog.tick(dt)
		for d: Figure in diggers.values():
			if d.visible:
				d.skin.set_shader_parameter("edge", 0.55 * day)
				d.skin.set_shader_parameter("air", air_at(d.position))
				d.bury(over > 0.9 - d.position.x)
				d.tick(dt)
	for d in [["boot", "shake", SITS], ["cloth", "tie", Vector2(9.98, -1.10)], ["last", "stand", Vector2(-5.22, 2.66)], ["basket", "walk", Vector2(9.0, -0.55)]]:
		var f := Figure.moving("diggers", PersonLook, Shade)
		f.play("%s_%s" % [d[0], d[1]], false)
		f.position = Vector3(d[2].x, plan.floor_at(d[2]), d[2].y)
		diggers[d[0]] = f
		set_root.add_child(f)
	var glass := own_copy(pixel)           # each lamp has a flame of its own, and it burns from when somebody lights it
	var small := own_copy(pixel)
	hung = Lamp.new(glass)
	hung.scale = Vector3.ONE * 1.6         # a harbour lamp, larger than the one he carries
	carried = Lamp.new(small)
	for n: Node3D in [nora, toby, dog, hung, carried]:
		set_root.add_child(n)
	# Either lamp is in one place at a time: in her hand in the pictures that have it there, otherwise on the hook, at her feet or with Cal
	var by_her := Vector3(NORA.x - 0.60, 0.17, NORA.y + 0.13)
	plan.blocks.append([by_her.x, by_her.z, 0.10, 0.08, 0.0])
	nora.also = func(dt: float) -> void:
		glass.set_shader_parameter("mains", burning)
		small.set_shader_parameter("mains", lantern)
		hung.show()
		if not nora.holds("lamp", hung, 0.27 * 1.6, dt):
			Figure.hang_at(hung, HOOK + Vector3(0, 0.24, 0), 0.27 * 1.6, hung.rotation.z + nora.sway(hung, 0.27 * 1.6, 1.1, dt))
		if lantern > 0.0:
			carried.position = (nora.grip - Vector3(0, 0.27, 0)).lerp(carried.position, nora.passing)
		else:
			carried.show()
			if not nora.holds("lantern", carried, 0.27, dt):
				carried.transform = Transform3D(Basis.IDENTITY, by_her)
	_hung_light = _omni(8.5)
	_hung_light.light_cull_mask &= ~4      # on her it would be too much, she stands right under it
	_on_her = _omni(3.0)
	_on_her.light_cull_mask = 4
	_on_her.light_color = Color("ff9c5a")
	_on_her.shadow_enabled = false
	nora.card.layers = 4
	_light = _omni(5.0)
	birds = Birds.new([Vector3(7.55, 2.74, -1.95), Vector3(3.62, 1.98, BACK - 0.44), Vector3(-3.0, 0.96, BACK - 0.50), Vector3(-1.45, 0.68, BACK - 0.30), Vector3(-5.1, 0.68, BACK - 0.30), Vector3(-7.05, 0.96, BACK - 0.50), Vector3(1.9, 0.68, BACK - 0.30), Vector3(11.0, 0.96, BACK - 0.50)], 4, PersonLook)      # where one sees them against the salt
	set_root.add_child(birds)
	wind.bang.connect(func(where: Vector3) -> void: birds.startle(where, 4.0))


func _omni(reach: float) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.light_color = Color("ffb25a")
	o.omni_range = reach
	o.light_energy = 0.0
	o.omni_attenuation = 1.3
	o.shadow_enabled = true
	o.shadow_bias = 0.06
	set_root.add_child(o)
	return o


func underfoot(_p: Vector2) -> String:
	return "stone"


func noises() -> void:
	sound.loop("sand", -12.0, func() -> float: return smoothstep(-6.0, 10.0, front))
	sound.loop("gust", -10.0, func() -> float: return smoothstep(-2.0, 10.0, front))
	rattle("creak", -14.0, Vector3(7.4, 2.6, -1.9), 2, Vector2(1.8, 4.0), 0.4)


## Colour of the light a person stands in.
func air_at(p: Vector3) -> Vector3:
	var a := Vector3(0.86, 0.68, 0.74).lerp(Vector3(0.78, 0.56, 0.60), gloom).lerp(Vector3(0.235, 0.235, 0.43), 1.0 - day)      # as blue and as dark as the stones he stands on
	for l in [[HOOK, burning], [carried.position, lantern]]:
		var d: float = Vector2(l[0].x - p.x, l[0].z - p.z).length()
		a += Vector3(1.0, 0.62, 0.30) * float(l[1]) * exp(-d * d * 0.12) * lerpf(0.30, 0.75, gloom)
	return a


func stir(dt: float) -> void:
	gloom = smoothstep(-1.0, 8.5, front)
	day = 1.0 - smoothstep(7.2, 9.0, front)
	# It goes down while they talk: the light only brushes the ground and the shadows get long. In small steps, or their edges would crawl
	var sunk := floorf(smoothstep(-3.0, 7.0, front) * 40.0) / 40.0
	if sunk != _sunk:
		_sunk = sunk
		sun.basis = Basis.looking_at(-to_sun.normalized().lerp(Vector3(-0.93, 0.24, -0.27), sunk).normalized())
	var near := smoothstep(-8.0, 6.0, front)
	for m in surfaces:
		m.set_shader_parameter("gloom", gloom)
		m.set_shader_parameter("sun_col", Color(1.0, 0.875, 0.68).lerp(Color(1.0, 0.76, 0.54), gloom).lerp(Color(0.62, 0.50, 0.50), 1.0 - day))
		m.set_shader_parameter("sky_col", Color(0.59, 0.57, 0.67).lerp(Color(0.42, 0.41, 0.52), gloom))
		m.set_shader_parameter("side_col", Color(0.59, 0.53, 0.59).lerp(Color(0.37, 0.35, 0.45), gloom))
		m.set_shader_parameter("bounce_col", Color(0.76, 0.58, 0.46).lerp(Color(0.38, 0.33, 0.36), gloom))
		m.set_shader_parameter("sun_gain", lerpf(2.10, 2.30, gloom) * day + 0.10)
		m.set_shader_parameter("fill_gain", lerpf(0.94, 3.30, gloom))      # the sky still finds the ropes and tubs in the shade, or they would run together
		m.set_shader_parameter("day", day)
		m.set_shader_parameter("over", over)
	posts.set_shader_parameter("fill_gain", lerpf(1.5, 2.6, gloom))
	var walls := _walls()
	sky.set_shader_parameter("first", walls[0])
	post.set_shader_parameter("first", walls[0])
	post.set_shader_parameter("second", walls[1])
	post.set_shader_parameter("third", walls[2])
	post.set_shader_parameter("grains", near * 1.6)
	burning = clampf(burning, 0.0, 1.0)
	hung.visible = burning > 0.0
	hung.rotation.z = sin(age * 2.3) * 0.10 * near + 0.10 * near
	_hung_light.position = HOOK + Vector3(0, -0.15, 0.55)
	_hung_light.light_energy = burning * (2.6 + 1.6 * gloom) * (1.0 + 0.05 * sin(age * 8.7))
	_on_her.position = _hung_light.position + Vector3(0, 0.05, 0.25)
	_on_her.light_energy = _hung_light.light_energy * 0.24
	carried.visible = lantern > 0.0
	if lantern > 0.0:
		_light.position = _carry.hang(carried, cal, dt) + Vector3(0, 0.25, 0.35)
	_light.light_energy = lantern * (1.2 + 1.8 * gloom)
	post.set_shader_parameter("lamp", Vector4(HOOK.x, HOOK.y * cos(tilt) - HOOK.z * sin(tilt), 1.0, burning * lerpf(0.95, 1.5, gloom)))
	cal.actor_mat.set_shader_parameter("air", air_at(cal.position))
	cal.actor_mat.set_shader_parameter("edge", 0.55 * day)
	cal.actor_mat.set_shader_parameter("bright", lerpf(1.3, 0.80, 1.0 - day))      # his scarf is white: without the sun it would shine by itself
	nora.skin.set_shader_parameter("air", air_at(nora.position) * lerpf(1.0, 0.54, burning))
	nora.skin.set_shader_parameter("edge", 0.55 * day)
	nora.tick(dt)
	toby.skin.set_shader_parameter("air", air_at(toby.position))
	toby.skin.set_shader_parameter("edge", 0.55 * day)
	toby.tick(dt)
	dog.skin.set_shader_parameter("air", air_at(dog.position))
	for who in [nora, toby, dog]:
		who.bury(over > 0.9 - who.position.x)      # so far has it come over the stones, see dusk.gdshader
	for b in birds.birds:
		b.skin.set_shader_parameter("air", air_at(b.node.position))
	for i in 11:                           # they come first, then the dust
		var t := (front + 8.6) * 2.9 + age * 0.55 - fmod(i * 0.618, 1.0) * 5.0
		fleet[i] = Vector4(15.0 - t, HOR + 2.1 + 1.5 * fmod(i * 0.381, 1.0) + 0.25 * sin(age * 0.9 + i) + 0.03 * t, sin(age * (7.0 + i % 3) + i * 1.9), 4.0 + i % 3 if front > -8.8 else 0.0)
	sky.set_shader_parameter("birds", fleet)
	for n in _stakes:
		n.position.x = float(n.get_meta("x")) + look.x * (1.0 - float(n.get_meta("slide")))
	if front < _reached:                   # a still that looks at an earlier moment
		_gone.clear()
	_reached = front
	for i in STAKES.size():                # what stands behind the foot of a bank is gone once the bank has come so far, see shore.gdshader and dusk.gdshader
		for k in 3:                        # the first is reckoned from the middle of the picture, the others from the middle of the wall
			var past: float = _stakes[i].position.x - (look.x if k == 0 else 0.0) - walls[k].x
			if past > 0.0 and walls[k].y + walls[k].z * past > float(STAKES[i][1]) + 0.04:
				_gone[i] = true
		_stakes[i].visible = not _gone.has(i)


## The three walls of dust: where the tip is, how far under the horizon it stands there, how much lower with every metre behind the tip, how bright.
## Each comes a little faster than the one behind it, and the last goes down until the top of the sea wall hides its foot.
func _walls() -> Array[Vector4]:
	return [Vector4(-front - 1.7 * smoothstep(5.0, 9.0, front), 0.30, 0.05 + 0.10 * smoothstep(-9.0, 4.0, front), 1.0),
		Vector4(6.0 - front * 1.45, 1.15 + 0.5 * smoothstep(0.0, 8.0, front), 0.07 + 0.05 * smoothstep(0.0, 6.0, front), 0.86),
		Vector4(8.2 - front * 1.25, 1.7 + 1.6 * smoothstep(-1.0, 4.5, front), 0.05, 0.74)]


func follow(spot: Vector2, dt: float, _below := 1.6) -> void:
	var goal := Vector2(clampf(spot.x * 0.16, -1.5, 1.5), LOOK.y)
	look = look.lerp(goal, 1.0 - exp(-dt * 1.6)) if dt > 0.0 else goal
	place_camera()
