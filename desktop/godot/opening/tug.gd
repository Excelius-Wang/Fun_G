extends Node3D
## The Stranded Tug, the same ship one sees from the sea wall: bow to the right and up, stern sunk in the salt, one door missing.
## Its wheelhouse is gone. It has sat on the roof of the repair shop for years. Measures follow tug() in studies/opening/art/paint_shore.py, five times as large.
## Along X from the stern (0) to the bow (LONG), Y up from the keel, before it is laid on the ground.
const Kit = preload("res://world/scenic/mesh.gd")
const T = preload("res://world/scenic/tones.gd")
const Shade = preload("res://shaders/hd2d_contact_shadow.gdshader")
const LONG := 18.1
const LEAN := 0.120
const HEEL := 0.06                     # towards us
const RED := "7c3d33"                  # below the old waterline
const SIDE := "4d4c5c"
const HOUSE := "bfa58c"
const TEAL := "577a7a"

var _curve := {
	"deck": [[0, 3.1], [0.6, 3.0], [4.0, 2.5], [12.0, 2.6], [16.0, 3.6], [18.1, 4.9]],
	"keel": [[0, 1.1], [1.0, 0.0], [15.2, 0.15], [16.9, 1.6], [18.1, 4.0]],
	"beam": [[0, 1.25], [0.5, 1.75], [2.0, 2.25], [9.0, 2.35], [13.0, 2.05], [15.6, 1.30], [17.2, 0.55], [18.1, 0.06]],
}


func _of(what: String, x: float) -> float:
	var c: Array = _curve[what]
	for i in range(1, c.size()):
		if x <= c[i][0]:
			return lerpf(c[i - 1][1], c[i][1], smoothstep(0.0, 1.0, (x - c[i - 1][0]) / (c[i][0] - c[i - 1][0])) * 0.5 + 0.5 * (x - c[i - 1][0]) / (c[i][0] - c[i - 1][0]))
	return c[-1][1]


## A point of the shell. v runs from the keel (0) to the rail (1), s is the side.
func _shell(x: float, v: float, s: float) -> Vector3:
	var low := _of("keel", x)
	var wide := _of("beam", x) * lerpf(pow(sin(clampf(v * 1.9, 0.0, 1.0) * PI / 2), 0.7), 1.0, smoothstep(0.4, 1.0, v))
	wide *= lerpf(1.0, 0.45 + 0.55 * v, smoothstep(12.0, 17.0, x))       # the bow flares out over whoever stands below it
	return Vector3(x, lerpf(low, _of("deck", x), v), s * wide)


func _init(mat: Material) -> void:
	var k := Kit.new(61)
	k.push(Transform3D(Basis(Vector3.BACK, LEAN) * Basis(Vector3.RIGHT, HEEL), Vector3(0, -1.0, 0)))
	_hull(k)
	_deck(k)
	_house(k)
	_rig(k)
	k.pop()
	k.bake(self, "Tug", mat)
	# Pitch dark right under her, or she would hang above the salt
	var dark := ShaderMaterial.new()
	dark.shader = Shade
	dark.set_shader_parameter("outer", Vector3(0.105, 0.060, 0.062))
	dark.set_shader_parameter("inner", Vector3(0.040, 0.024, 0.030))
	dark.render_priority = 2
	for q: Array in [[7.4, 19.0, 6.4], [6.4, 15.5, 5.0], [13.6, 7.5, 3.6]]:
		var m := MeshInstance3D.new()
		var p := PlaneMesh.new()
		p.size = Vector2(q[1], q[2])
		m.mesh = p
		m.material_override = dark
		m.position = Vector3(q[0], 0.025, 0.25)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)


func _hull(k: Kit) -> void:
	var rows := [0.0, 0.16, 0.30, 0.42, 0.455, 0.60, 0.76, 0.90, 1.0]
	for s: float in [1.0, -1.0]:
		for j in rows.size() - 1:
			for i in 24:                                                      # every row on the same marks, or gaps would open where the bow curves
				var a := LONG * i / 24.0
				var b := LONG * (i + 1) / 24.0
				var tint := Color(RED) if j < 3 else Color("c3ac94") if j == 3 else Color(SIDE) if j < 7 else Color("63566a")
				tint = tint.lightened(k.r(0.0, 0.07)) if k.r(0, 1) > 0.5 else tint.darkened(k.r(0.0, 0.10))
				if j < 2:                                                     # the brine has dried on it, thickest at the stern, which lies deepest
					tint = tint.lerp(Color("cdbfae"), clampf(0.75 - a * 0.045 - j * 0.30, 0.0, 0.7))
				var p := _shell(a, rows[j], s)
				var q := _shell(b, rows[j], s)
				var r := _shell(b, rows[j + 1], s)
				var t := _shell(a, rows[j + 1], s)
				k.plate(p, q, r, t, Vector3(0, 0.0, s), tint, Kit.PAINT, k.r(0.45, 0.85))
		# rubbing strake and rail
		var steps := 26
		for i in steps:
			var a := LONG * i / steps
			var b := LONG * (i + 1) / steps
			k.beam(_shell(a, 0.76, s) + Vector3(0, 0, s * 0.07), _shell(b, 0.76, s) + Vector3(0, 0, s * 0.07), 0.16, 0.20, "3c3540", Kit.WOOD, 0.6)
			k.beam(_shell(a, 1.0, s), _shell(b, 1.0, s), 0.20, 0.10, "a5715a", Kit.PAINT, 0.7)
	# stern
	for j in rows.size() - 1:
		k.plate(_shell(0, rows[j], 1), _shell(0, rows[j], -1), _shell(0, rows[j + 1], -1), _shell(0, rows[j + 1], 1), Vector3.LEFT, RED if j < 3 else SIDE, Kit.PAINT, 0.7)
	# eight round windows, blind with salt
	for i in 8:
		var at := _shell(3.1 + i * 1.35, 0.68, 1)
		k.lathe(at + Vector3(0, 0, -0.03), [Vector2(0.23, 0), Vector2(0.23, 0.10), Vector2(0.16, 0.10)], "8a6a45", Kit.BRONZE, 0.5, Kit.turn(0, PI / 2), 12)
		k.lathe(at + Vector3(0, 0, 0.01), [Vector2(0.16, 0.0), Vector2(0, 0.01)], "221d2a", Kit.PAINT, 0.0, Kit.turn(0, PI / 2), 12)
	# and at the stem a thick pad of rope
	for i in 7:
		var x := 17.2 + 0.13 * i
		var p := _shell(minf(x, LONG), 0.90 - 0.0 * i, 1)
		k.rod(Vector3(p.x, p.y - 0.52, p.z + 0.05), Vector3(p.x + 0.10, p.y + 0.12, p.z + 0.05), 0.11, "8a745a", Kit.CLOTH, 0.3, 7)


func _deck(k: Kit) -> void:
	var x := 0.3
	while x < 17.0:
		var b := minf(x + 0.9, 17.2)
		var y := _of("deck", x) - 0.62
		var y1 := _of("deck", b) - 0.62
		k.plate(Vector3(x, y, _of("beam", x) - 0.1), Vector3(b, y1, _of("beam", b) - 0.1), Vector3(b, y1, -_of("beam", b) + 0.1), Vector3(x, y, -_of("beam", x) + 0.1), Vector3.UP, Color("80695a").lightened(k.r(0, 0.08)), Kit.WOOD, 0.8)
		x = b
	for s: float in [1.0, -1.0]:           # the inside of the bulwark, towards us only the far one is seen
		for i in 9:
			var a := 0.4 + i * 1.9
			var b := minf(a + 1.9, 17.4)
			k.plate(Vector3(a, _of("deck", a) - 0.62, s * (_of("beam", a) - 0.08)), Vector3(b, _of("deck", b) - 0.62, s * (_of("beam", b) - 0.08)), Vector3(b, _of("deck", b), s * (_of("beam", b) - 0.08)), Vector3(a, _of("deck", a), s * (_of("beam", a) - 0.08)), Vector3(0, 0, -s), "6b5560", Kit.PAINT, 0.8)
	# the towing post, winch and a hatch forward
	for s: float in [0.45, -0.45]:
		k.lathe(Vector3(2.0, 1.95, s), [Vector2(0.20, 0), Vector2(0.17, 0.9), Vector2(0.26, 0.92), Vector2(0.26, 1.05), Vector2(0, 1.08)], "4a4048", Kit.STEEL, 0.6, Basis.IDENTITY, 10)
	k.rod(Vector3(2.0, 2.55, -0.9), Vector3(2.0, 2.55, 0.9), 0.12, "4a4048", Kit.STEEL, 0.6)
	k.box(Vector3(14.3, 2.95, 0), Vector3(1.7, 0.75, 1.5), "76596a", Kit.PAINT, 0.7)
	k.box(Vector3(14.3, 3.36, 0), Vector3(1.85, 0.10, 1.65), "7d6353", Kit.WOOD, 0.8)


func _house(k: Kit) -> void:
	var a := 3.1
	var b := 9.9
	var y := 1.95
	var top := 4.30
	var z := 1.45
	for s: float in [1.0, -1.0]:
		var x := a
		while x < b - 0.05:
			var q := minf(x + 0.85, b)
			var door := s > 0.0 and x > 6.2 and x < 6.9
			if not door:
				k.plate(Vector3(x, y, s * z), Vector3(q, y, s * z), Vector3(q, y + 0.55, s * z), Vector3(x, y + 0.55, s * z), Vector3(0, 0, s), "8b4540", Kit.PAINT, 0.8)
				k.plate(Vector3(x, y + 0.55, s * z), Vector3(q, y + 0.55, s * z), Vector3(q, top - 0.55, s * z), Vector3(x, top - 0.55, s * z), Vector3(0, 0, s), Color(HOUSE).darkened(k.r(0, 0.10)), Kit.PAINT, k.r(0.6, 0.95))
			else:                                                             # nobody has seen that door since
				k.plate(Vector3(x, y, s * (z - 0.5)), Vector3(q, y, s * (z - 0.5)), Vector3(q, top - 0.55, s * (z - 0.5)), Vector3(x, top - 0.55, s * (z - 0.5)), Vector3(0, 0, s), "17131c", Kit.PAINT, 0.0)
				for e: float in [x, q]:
					k.box(Vector3(e, (y + top - 0.55) / 2, s * z), Vector3(0.10, top - 0.55 - y, 0.14), TEAL, Kit.PAINT, 0.7)
			k.plate(Vector3(x, top - 0.55, s * z), Vector3(q, top - 0.55, s * z), Vector3(q, top - 0.35, s * z), Vector3(x, top - 0.35, s * z), Vector3(0, 0, s), TEAL, Kit.PAINT, 0.7)
			k.plate(Vector3(x, top - 0.35, s * z), Vector3(q, top - 0.35, s * z), Vector3(q, top, s * z), Vector3(x, top, s * z), Vector3(0, 0, s), HOUSE, Kit.PAINT, 0.8)
			x = q
		for wx: float in [4.0, 5.25, 8.7]:
			k.box(Vector3(wx, 3.30, s * z), Vector3(0.74, 0.66, 0.10), "8d7058", Kit.WOOD, 0.7)
			k.box(Vector3(wx, 3.30, s * (z + 0.02)), Vector3(0.58, 0.50, 0.10), "1f1b26", Kit.PAINT, 0.0)
			k.beam(Vector3(wx - 0.27, 3.06, s * (z + 0.08)), Vector3(wx + 0.25, 3.52, s * (z + 0.08)), 0.03, 0.03, "8d7058", Kit.WOOD, 0.4)
	for e: float in [a, b]:
		k.plate(Vector3(e, y, z), Vector3(e, y, -z), Vector3(e, top, -z), Vector3(e, top, z), Vector3(-1 if e == a else 1, 0, 0), HOUSE, Kit.PAINT, 0.85)
	k.box(Vector3((a + b) / 2 + 0.2, top + 0.02, 0), Vector3(b - a + 0.9, 0.06, 3.3), "6a5a50", Kit.PAINT, 0.3)      # what the sheets lie on, or light would come up between them
	var x := a - 0.25
	while x < b + 0.2:                         # roof, sheet by sheet, and one of them has been lifted by the wind
		k.box(Vector3(x + 0.6, top + 0.05 + (0.10 if x > 8.0 and x < 9.0 else 0.0), 0), Vector3(1.18, 0.09, 3.4), Color("ab9179").darkened(k.r(0, 0.12)), Kit.PAINT, 0.8, Kit.turn(0, 0, 0.10 if x > 8.0 and x < 9.0 else 0.0))
		x += 1.2
	# funnel
	k.lathe(Vector3(5.1, top, 0), [Vector2(0.86, 0), Vector2(0.80, 1.75), Vector2(0.83, 1.75), Vector2(0.82, 2.10), Vector2(0.79, 2.10), Vector2(0.78, 2.60), Vector2(0.88, 2.60), Vector2(0.88, 2.78), Vector2(0.66, 2.78), Vector2(0.62, 2.10), Vector2(0.0, 2.05)], "8f433c", Kit.PAINT, 0.75, Basis.IDENTITY, 18, ["8f433c", "e3bd94", "e3bd94", "e3bd94", "8f433c", "3d3044", "3d3044", "3d3044", "1c1822", "120f16"])
	# where the wheelhouse was cut off: what is left of its walls, torn, and the bolts it stood on
	k.box(Vector3(8.1, top + 0.13, 0), Vector3(2.6, 0.03, 2.0), "5a5a58", Kit.PAINT, 0.5)      # its floor kept its paint for longer than the roof round it
	var cutoff := [1.95, 1.75, 1.30, 1.05, 0.62, 0.40]
	for i in cutoff.size():
		var p := 6.75 + i * 0.44
		var next: float = cutoff[i + 1] if i + 1 < cutoff.size() else 0.2
		k.plate(Vector3(p, top, -1.05), Vector3(p + 0.44, top, -1.05), Vector3(p + 0.44, top + next + 0.12, -1.05), Vector3(p, top + cutoff[i], -1.05), Vector3(0, 0, 1), "7f9490", Kit.PAINT, 0.55)
		k.plate(Vector3(p, top, -1.10), Vector3(p + 0.44, top, -1.10), Vector3(p + 0.44, top + next + 0.12, -1.10), Vector3(p, top + cutoff[i], -1.10), Vector3(0, 0, -1), HOUSE, Kit.PAINT, 0.8)
	for i in 4:
		k.plate(Vector3(6.75, top, -1.05 + i * 0.5), Vector3(6.75, top, -0.55 + i * 0.5), Vector3(6.75, top + 1.55 - i * 0.42, -0.55 + i * 0.5), Vector3(6.75, top + 1.95 - i * 0.42, -1.05 + i * 0.5), Vector3(1, 0, 0), "6d827f", Kit.PAINT, 0.55)
	k.box(Vector3(6.72, top + 1.0, -1.05), Vector3(0.10, 2.05, 0.10), "e0c8a4", Kit.STEEL, 0.6)
	k.box(Vector3(9.4, top + 0.75, 1.05), Vector3(0.09, 1.5, 0.09), "8f433c", Kit.STEEL, 0.8)
	k.box(Vector3(8.1, top + 0.08, 1.05), Vector3(2.7, 0.12, 0.12), "6a4a48", Kit.STEEL, 0.8)
	k.box(Vector3(8.1, top + 0.08, -1.05), Vector3(2.7, 0.12, 0.12), "6a4a48", Kit.STEEL, 0.8)


func _rig(k: Kit) -> void:
	var foot := Vector3(12.3, 2.0, 0)
	var head := Vector3(12.3, 9.1, 0)
	k.rod(foot, head, 0.13, "6b5148", Kit.WOOD, 0.6, 9)
	k.rod(head - Vector3(1.4, 1.95, 0), head + Vector3(1.4, -1.95, 0), 0.06, "4a3b40", Kit.WOOD, 0.5)
	k.cable(head - Vector3(0, 0.1, 0), Vector3(17.8, 4.9, 0), 0.25, 0.035, "4a3b40")
	k.cable(head - Vector3(0, 0.1, 0), Vector3(0.8, 3.1, 0), 0.5, 0.035, "4a3b40")
	for s: float in [1.0, -1.0]:
		k.cable(head - Vector3(0, 0.5, 0), Vector3(11.4, 2.6, s * 2.2), 0.05, 0.03, "4a3b40", 8)


func stand(at: Vector2, yaw: float) -> void:
	position = Vector3(at.x, 0, at.y)
	rotation.y = yaw
