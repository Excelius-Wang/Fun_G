extends RefCounted
## Loose salt shovelled together by the diggers, waiting to be carried in through the gap: a mound with a blunt top that has slid here and there, lumps at its foot.
## Nothing else out here says so plainly what the white ground is.
const Kit = preload("res://world/scenic/mesh.gd")
const RINGS := 11
const AROUND := 26


static func build(k: Kit, o: Vector3, wide: float, high: float) -> void:
	var waves: Array[Vector3] = []              # every side has come down in its own way: how often round, from where, how much
	for i in 4:
		waves.append(Vector3(1 + i, k.r(0, TAU), k.r(0.02, 0.05) / (1.0 + i * 0.5)))
	var lean := Vector2(k.r(-0.16, 0.16), k.r(-0.06, 0.06)) * wide
	var at := func(ring: float, a: float) -> Vector3:
		var u := clampf(ring / RINGS, 0.0, 1.0)   # 0 at the foot, 1 at the top
		var part := 1.0 - u
		var tall := (1.018 - sqrt(part * part + 0.036)) / 0.828      # loose salt lies as steep as it can all the way up, and is blunt only at the top
		for w in waves:
			part *= 1.0 + w.z * (1.0 - u) * sin(w.x * a + w.y)
		var lump := (1.0 - u) * (0.050 * sin(a * 5.0 + u * 13.0 + waves[0].y) * sin(u * 17.0 + a * 2.0 + waves[1].y) + 0.030 * sin(a * 11.0 + waves[2].y) * sin(u * 29.0 - a * 3.0))
		return o + Vector3(cos(a) * wide * part + lean.x * tall, high * tall * (1.0 + lump) - 0.03, sin(a) * wide * 0.92 * part + lean.y * tall)
	var first: int = k.pos.size()
	var its := k.r(0, 60)
	for ring in RINGS + 1:
		for i in AROUND + 1:
			var a := TAU * i / AROUND
			var p: Vector3 = at.call(ring, a)
			var n: Vector3 = ((at.call(ring, a - 0.12) as Vector3) - (at.call(ring, a + 0.12) as Vector3)).cross((at.call(minf(ring + 0.5, RINGS - 0.05), a) as Vector3) - (at.call(ring - 0.5, a) as Vector3))
			n = Vector3.UP if ring == RINGS or n.length() < 1e-6 else n.normalized()
			if n.y < 0.0:
				n = -n
			k.vert(p, n, Color("f5eee4").darkened(0.10 * pow(1.0 - float(ring) / RINGS, 3.0)), Vector2(p.x + 9.0, p.z + 9.0), Vector2(18, 18), Kit.SALT, -1.0, its)      # as one piece, or the shader would draw a frame round every quad
	for ring in RINGS:
		for i in AROUND:
			var a := first + ring * (AROUND + 1) + i
			var b := a + AROUND + 1
			k.idx.append_array(PackedInt32Array([a, a + 1, b, a + 1, b + 1, b]))
	for i in 14:                                # what rolled down
		var a := k.r(0, TAU)
		var far := wide * k.r(0.86, 1.40)
		var size := k.r(0.04, 0.14)
		k.box(o + Vector3(cos(a) * far, size * 0.35, sin(a) * far * 0.9), Vector3(size * 1.5, size, size * 1.2), Color("efe6da").darkened(k.r(0.0, 0.12)), Kit.SALT, -1.0, Kit.turn(k.r(-3, 3), k.r(-0.5, 0.5), k.r(-0.5, 0.5)))
