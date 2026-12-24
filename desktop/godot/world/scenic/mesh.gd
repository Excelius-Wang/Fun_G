extends RefCounted
## Builds one batch of small solid pieces. Every face knows its own size in metres,
## so the shader can put a lit edge, a worn corner or a rivet on the right pixel.
enum { CLAY, STONE, BRICK, WOOD, PAINT, STEEL, CORR, CLOTH, RUBBER, PLASTER, PANE, GLOW, SALT, MESHWIRE, BRONZE, SHELL }

var pos := PackedVector3Array()
var nrm := PackedVector3Array()
var col := PackedColorArray()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var tag := PackedFloat32Array()
var idx := PackedInt32Array()
var at := Transform3D.IDENTITY
var rng := RandomNumberGenerator.new()
var flex := Callable()   # what the wind may move: takes a point, gives HUNG, ROOTED or LINE plus metres (under 1)
var _stack: Array[Transform3D] = []
const HUNG := 1.0
const ROOTED := 2.0
const LINE := 3.0


func _init(seed_value := 7) -> void:
	rng.seed = seed_value


func push(t: Transform3D) -> void:
	_stack.append(at)
	at = at * t


func pop() -> void:
	at = _stack.pop_back()


static func turn(yaw := 0.0, pitch := 0.0, roll := 0.0) -> Basis:
	return Basis.from_euler(Vector3(pitch, yaw, roll))


func r(a: float, b: float) -> float:
	return rng.randf_range(a, b)


func pick(list: Array):
	return list[rng.randi() % list.size()]


func vert(p: Vector3, n: Vector3, c: Color, q: Vector2, size: Vector2, m: int, wear: float, s: float) -> void:
	pos.append(at * p)
	nrm.append((at.basis * n).normalized())
	col.append(c)
	uv.append(q)
	uv2.append(size)
	tag.append_array([float(m), s, wear, float(flex.call(p)) if flex.is_valid() else 0.0])


## a → b runs along U, a → d runs up V.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint, m: int, wear := 0.4, s := -1.0) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-12:
		n = (c - a).cross(d - a)
	n = n.normalized()
	var size := Vector2((b - a).length(), (d - a).length())
	var i := pos.size()
	var tone := Color(tint)
	if s < 0.0:
		s = rng.randf() * 64.0
	vert(a, n, tone, Vector2(0, 0), size, m, wear, s)
	vert(b, n, tone, Vector2(size.x, 0), size, m, wear, s)
	vert(c, n, tone, size, size, m, wear, s)
	vert(d, n, tone, Vector2(0, size.y), size, m, wear, s)
	idx.append_array(PackedInt32Array([i, i + 2, i + 1, i, i + 3, i + 2]))


func box(o: Vector3, size: Vector3, tint, m: int, wear := 0.4, rot := Basis.IDENTITY, s := -1.0) -> void:
	var x := rot.x * size.x * 0.5
	var y := rot.y * size.y * 0.5
	var z := rot.z * size.z * 0.5
	if s < 0.0:
		s = rng.randf() * 64.0
	quad(o - x - y + z, o + x - y + z, o + x + y + z, o - x + y + z, tint, m, wear, s)
	quad(o - x + y + z, o + x + y + z, o + x + y - z, o - x + y - z, tint, m, wear, s + 1.0)
	quad(o + x - y + z, o + x - y - z, o + x + y - z, o + x + y + z, tint, m, wear, s + 2.0)
	quad(o - x - y - z, o - x - y + z, o - x + y + z, o - x + y - z, tint, m, wear, s + 3.0)
	quad(o + x - y - z, o - x - y - z, o - x + y - z, o + x + y - z, tint, m, wear, s + 4.0)
	quad(o - x - y - z, o + x - y - z, o + x - y + z, o - x - y + z, tint, m, wear, s + 5.0)


func beam(a: Vector3, b: Vector3, w: float, h: float, tint, m: int, wear := 0.4) -> void:
	var d := b - a
	var up := Vector3.RIGHT if absf(d.normalized().y) > 0.96 else Vector3.UP
	box((a + b) * 0.5, Vector3(w, h, d.length()), tint, m, wear, Basis.looking_at(d, up))


## Turned part. Points are (radius, height) from bottom to top along rot.y.
func lathe(o: Vector3, points: Array, tint, m: int, wear := 0.4, rot := Basis.IDENTITY, n := 16, tints: Array = []) -> void:
	var s := rng.randf() * 64.0
	for k in points.size() - 1:
		var p: Vector2 = points[k]
		var q: Vector2 = points[k + 1]
		var slope := Vector2(q.y - p.y, p.x - q.x)
		if slope.length_squared() < 1e-12:
			continue
		slope = slope.normalized()
		var tone := Color(tints[k] if k < tints.size() else tint)
		var rad := maxf(p.x, q.x)
		var size := Vector2(TAU * rad, (q - p).length())
		for j in n:
			var i := pos.size()
			for e in [[j, 0], [j + 1, 0], [j + 1, 1], [j, 1]]:
				var a := TAU * float(e[0]) / n
				var c := Vector3(sin(a), 0, cos(a))
				var v: Vector2 = q if e[1] else p
				vert(o + rot * (c * v.x + Vector3.UP * v.y), rot * (c * slope.x + Vector3.UP * slope.y),
					tone, Vector2(size.x * float(e[0]) / n, size.y * float(e[1])), size, m, wear, s + k)
			idx.append_array(PackedInt32Array([i, i + 2, i + 1, i, i + 3, i + 2]))


func rod(a: Vector3, b: Vector3, rad: float, tint, m: int, wear := 0.4, n := 8) -> void:
	var d := b - a
	var y := d.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var len := d.length()
	lathe(a, [Vector2(0, 0), Vector2(rad, 0), Vector2(rad, len), Vector2(0, len)], tint, m, wear, Basis(x, y, x.cross(y)), n)


func cable(a: Vector3, b: Vector3, sag: float, w: float, tint, n := 14, m := RUBBER, give := 0.0) -> PackedVector3Array:
	var out := PackedVector3Array([a])
	var was := flex
	if give > 0.0:
		flex = func(p: Vector3) -> float:
			var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
			return LINE + give * 4.0 * t * (1.0 - t)
	for i in range(1, n + 1):
		var t := float(i) / n
		out.append(a.lerp(b, t) - Vector3(0, 4.0 * sag * t * (1.0 - t), 0))
		beam(out[i - 1], out[i], w, w, tint, m, 0.0)
	flex = was
	return out


func hose(points: Array, w: float, tint, m := RUBBER) -> void:
	for i in points.size() - 1:
		rod(points[i], points[i + 1], w, tint, m, 0.1, 6)


## Fluted iron. V runs up the slope. lift curls the lower edge, bend twists one corner.
func fluted(o: Vector3, u: Vector3, v: Vector3, tint, wear := 0.4, lift := 0.0, bend := 0.0, pitch := 0.19, m := CORR) -> void:
	var w := u.length()
	var l := v.length()
	var up := u.cross(v).normalized()
	var s := rng.randf() * 64.0
	var flutes := maxi(1, roundi(w / pitch))
	var seg := flutes * 4
	var rows: Array = [0.0, 0.12, 0.3, 1.0] if lift != 0.0 or bend != 0.0 else [0.0, 1.0]
	var point := func(i: int, t: float) -> Vector3:
		var f := float(i) / seg
		var wave := cos(TAU * float(i) / 4.0)
		var h := 0.021 * wave
		h += lift * pow(1.0 - t, 6.0) + bend * pow(1.0 - t, 5.0) * f * f
		return o + u * f + v * t + up * h
	for k in rows.size() - 1:
		for i in seg:
			var a: Vector3 = point.call(i, rows[k])
			var b: Vector3 = point.call(i + 1, rows[k])
			var c: Vector3 = point.call(i + 1, rows[k + 1])
			var d: Vector3 = point.call(i, rows[k + 1])
			var n := (b - a).cross(d - a).normalized()
			var base := pos.size()
			var u0 := w * float(i) / seg
			var u1 := w * float(i + 1) / seg
			for e in [[a, u0, rows[k]], [b, u1, rows[k]], [c, u1, rows[k + 1]], [d, u0, rows[k + 1]]]:
				vert(e[0], n, Color(tint), Vector2(e[1], float(e[2]) * l), Vector2(w, l), m, wear, s)
			idx.append_array(PackedInt32Array([base, base + 2, base + 1, base, base + 3, base + 2]))


## Free surface from a function of (0..1, 0..1). Smooth normals.
func skin(f: Callable, nu: int, nv: int, size: Vector2, tint, m: int, wear := 0.3, colour := Callable()) -> void:
	var s := rng.randf() * 64.0
	var base := pos.size()
	var e := 0.004
	for j in nv + 1:
		for i in nu + 1:
			var p := Vector2(float(i) / nu, float(j) / nv)
			var o: Vector3 = f.call(p.x, p.y)
			var du: Vector3 = f.call(p.x + e, p.y) - f.call(p.x - e, p.y)
			var dv: Vector3 = f.call(p.x, p.y + e) - f.call(p.x, p.y - e)
			var n := du.cross(dv)
			n = n.normalized() if n.length_squared() > 1e-14 else Vector3.UP
			var tone: Color = Color(tint) if not colour.is_valid() else colour.call(p.x, p.y)
			vert(o, n, tone, p * size, size, m, wear, s)
	for j in nv:
		for i in nu:
			var a := base + j * (nu + 1) + i
			idx.append_array(PackedInt32Array([a, a + nu + 2, a + 1, a, a + nu + 1, a + nu + 2]))


## A tyre lying in the plane of rot.x and rot.z.
func tyre(o: Vector3, rad: float, w: float, rot := Basis.IDENTITY, tint := "2b2833", rim := "") -> void:
	var h := w * 0.5
	lathe(o, [Vector2(rad * 0.52, -h * 0.72), Vector2(rad * 0.62, -h), Vector2(rad * 0.90, -h), Vector2(rad, -h * 0.55),
		Vector2(rad, h * 0.55), Vector2(rad * 0.90, h), Vector2(rad * 0.62, h), Vector2(rad * 0.52, h * 0.72), Vector2(rad * 0.52, -h * 0.72)],
		tint, RUBBER, 0.3, rot, 20)
	for i in 20:
		var a := TAU * i / 20.0
		var c := Vector3(sin(a), 0, cos(a))
		var b := rot * Basis(Vector3.UP, a)
		box(o + rot * (c * rad * 0.985 + Vector3.UP * (h * 0.42 if i % 2 else -h * 0.42)), Vector3(rad * 0.17, h * 0.92, rad * 0.09), Color(tint).lightened(0.05), RUBBER, 0.2, b)
	if rim != "":
		lathe(o, [Vector2(0, -h * 0.3), Vector2(rad * 0.54, -h * 0.3), Vector2(rad * 0.54, h * 0.62), Vector2(rad * 0.44, h * 0.62), Vector2(rad * 0.36, h * 0.2), Vector2(rad * 0.16, h * 0.3), Vector2(rad * 0.13, h * 0.66), Vector2(0, h * 0.66)],
			rim, PAINT, 0.6, rot, 18)
		for i in 6:
			var a := TAU * i / 6.0
			lathe(o + rot * Vector3(sin(a) * rad * 0.27, h * 0.24, cos(a) * rad * 0.27), [Vector2(rad * 0.05, 0), Vector2(rad * 0.05, 0.03), Vector2(0, 0.03)], "3a3440", STEEL, 0.2, rot, 6)


func drum(o: Vector3, tint: String, band := "", rot := Basis.IDENTITY, rad := 0.36, h := 1.06) -> void:
	var pts := [Vector2(rad, 0), Vector2(rad + 0.02, 0.03), Vector2(rad, 0.06)]
	var tones := [tint, tint, tint]
	for k in 3:
		var y := h * (0.31 + 0.31 * k) if k < 2 else h - 0.06
		pts.append_array([Vector2(rad, y - 0.03), Vector2(rad + 0.025, y), Vector2(rad, y + 0.03)])
		tones.append_array([band if band != "" and k == 1 else tint, tint, tint])
	pts.append_array([Vector2(rad - 0.03, h), Vector2(rad - 0.05, h - 0.03), Vector2(0, h - 0.03)])
	lathe(o, pts, tint, PAINT, 0.7, rot, 18, tones)
	lathe(o + rot * Vector3(rad * 0.45, h - 0.03, rad * 0.2), [Vector2(0.06, 0), Vector2(0.06, 0.03), Vector2(0, 0.03)], "4a4048", STEEL, 0.2, rot, 8)


func crate(o: Vector3, size: Vector3, tint: String, yaw := 0.0) -> void:
	push(Transform3D(turn(yaw), o))
	box(Vector3(0, size.y * 0.5, 0), size * Vector3(0.94, 0.96, 0.94), Color(tint).darkened(0.38), WOOD, 0.4)
	var n := maxi(2, roundi(size.y / 0.21))
	for i in n:
		var y := size.y * (i + 0.5) / n
		var h := size.y / n - 0.018
		box(Vector3(0, y, size.z * 0.5), Vector3(size.x, h, 0.05), Color(tint).lerp(Color("e0a868"), r(0, 0.25)), WOOD, 0.4)
		box(Vector3(size.x * 0.5, y, 0), Vector3(0.05, h, size.z), Color(tint).darkened(r(0.05, 0.2)), WOOD, 0.4)
	for sx: float in [-1.0, 1.0]:
		box(Vector3(sx * (size.x * 0.5 - 0.06), size.y * 0.5, size.z * 0.5 + 0.03), Vector3(0.12, size.y, 0.05), Color(tint).lightened(0.12), WOOD, 0.3)
	var k := maxi(2, roundi(size.z / 0.2))
	for i in k:
		box(Vector3(0, size.y, size.z * ((i + 0.5) / k - 0.5)), Vector3(size.x + 0.03, 0.05, size.z / k - 0.016), Color(tint).lightened(r(0.02, 0.2)), WOOD, 0.4)
	pop()


## Loose brickwork laid course by course. top(x) gives the surviving height.
func brickwork(w: float, top: Callable, depth: float, tones: Array, skip := Callable(), course := 0.135, length := 0.31) -> void:
	var rows := 0
	while rows * course < 12.0:
		var y := rows * course
		var any := false
		var x := -length * (0.5 if rows % 2 else 0.0)
		while x < w:
			var x0 := maxf(x, 0.0)
			var x1 := minf(x + length, w)
			x += length
			if x1 - x0 < 0.05:
				continue
			var mid := (x0 + x1) * 0.5
			if y + course * 0.6 > float(top.call(mid)):
				continue
			any = true
			if skip.is_valid() and skip.call(mid, y + course * 0.5):
				continue
			var tone: Color = Color(pick(tones))
			tone = tone.lerp(Color("5b4558"), r(0.0, 0.16))
			box(Vector3(mid, y + course * 0.5, r(-0.012, 0.014)), Vector3(x1 - x0 - 0.018, course - 0.02, depth), tone, BRICK, 0.4)
		if not any and y > 0.5:
			break
		rows += 1


## Dressed grey stone in uneven courses, V up from y = 0, U along +x.
func ashlar(w: float, top: Callable, depth: float, tones: Array, course := 0.46, low := 0.55, high := 1.15) -> void:
	var y := 0.0
	while true:
		var h := course * r(0.9, 1.12)
		var x := -r(0.0, 0.6)
		var any := false
		while x < w:
			var l := r(low, high)
			var x0 := maxf(x, 0.0)
			var x1 := minf(x + l, w)
			x += l
			if x1 - x0 < 0.12:
				continue
			if y + h * 0.55 > float(top.call((x0 + x1) * 0.5)):
				continue
			any = true
			box(Vector3((x0 + x1) * 0.5, y + h * 0.5, r(-0.02, 0.02)), Vector3(x1 - x0 - 0.022, h - 0.024, depth), pick(tones), STONE, 0.45, turn(0, 0, r(-0.004, 0.004)))
		y += h
		if not any or y > 9.0:
			break


## One flat piece facing the given way, whichever way round its corners were listed.
func plate(a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, tint, m := PAINT, wear := 0.35) -> void:
	if (b - a).cross(c - a).dot(out) >= 0.0:
		quad(a, b, c, d, tint, m, wear)
	else:
		quad(b, a, d, c, tint, m, wear)


## Six-sided box that tapers upward. Points run round the outline.
func tapered(low: Array, high: Array, y0: float, y1: float, tint, wear: float) -> void:
	var n := low.size()
	for i in n:
		var a: Vector2 = low[i]
		var b: Vector2 = low[(i + 1) % n]
		var c: Vector2 = high[(i + 1) % n]
		var d: Vector2 = high[i]
		var mid := (a + b) * 0.5
		plate(Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(c.x, y1, c.y), Vector3(d.x, y1, d.y), Vector3(mid.x, 0.1, mid.y), tint, PAINT, wear)
	var h := high
	plate(Vector3(h[0].x, y1, h[0].y), Vector3(h[1].x, y1, h[1].y), Vector3(h[2].x, y1, h[2].y), Vector3(h[5].x, y1, h[5].y), Vector3.UP, tint, PAINT, wear)
	plate(Vector3(h[5].x, y1, h[5].y), Vector3(h[2].x, y1, h[2].y), Vector3(h[3].x, y1, h[3].y), Vector3(h[4].x, y1, h[4].y), Vector3.UP, tint, PAINT, wear)


## A flat shape standing upright, corners anticlockwise as seen from +Z, between two depths.
static func cutout(k, shape: Array, o: Vector3, z0: float, z1: float, tint, wear := 0.4) -> void:
	var n := shape.size()
	var at := func(i: int, z: float) -> Vector3: return o + Vector3(shape[i % n].x, shape[i % n].y, z)
	for i in n:
		k.quad(at.call(i, z0), at.call(i + 1, z0), at.call(i + 1, z1), at.call(i, z1), tint, PAINT, wear)
	for i in range(1, n - 1, 2):
		k.quad(at.call(0, z1), at.call(i, z1), at.call(i + 1, z1), at.call(mini(i + 2, n), z1), tint, PAINT, wear)


func bake(parent: Node3D, title: String, surface: Material) -> MeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_NORMAL] = nrm
	arrays[Mesh.ARRAY_COLOR] = col
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_CUSTOM0] = tag
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = mesh
	node.material_override = surface
	parent.add_child(node)
	return node


## Where the batch ends now, for cut().
func mark() -> Vector2i:
	return Vector2i(pos.size(), idx.size())


## Takes what was drawn since a mark out into a batch of its own with the pivot as its origin, for something that turns.
## The dice have already been rolled, so all the rest looks the same as if it had stayed.
func cut(from: Vector2i, pivot: Vector3) -> RefCounted:
	var k: RefCounted = (get_script() as Script).new()
	k.pos = Transform3D(Basis.IDENTITY, -pivot) * pos.slice(from.x)
	k.nrm = nrm.slice(from.x)
	k.col = col.slice(from.x)
	k.uv = uv.slice(from.x)
	k.uv2 = uv2.slice(from.x)
	k.tag = tag.slice(from.x * 4)
	for i in idx.slice(from.y):
		k.idx.append(i - from.x)
	pos.resize(from.x)
	nrm.resize(from.x)
	col.resize(from.x)
	uv.resize(from.x)
	uv2.resize(from.x)
	tag.resize(from.x * 4)
	idx.resize(from.y)
	return k
