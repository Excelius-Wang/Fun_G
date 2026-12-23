extends RefCounted
## Walls, windows and fences any building can use.
const Kit = preload("mesh.gd")
const T = preload("tones.gd")


## Rectangles left over once the openings are taken out of a wall.
static func around(x0: float, x1: float, y0: float, y1: float, holes: Array) -> Array:
	var cuts := [x0, x1]
	for h: Rect2 in holes:
		cuts.append_array([h.position.x, h.end.x])
	cuts.sort()
	var out := []
	for i in cuts.size() - 1:
		if cuts[i + 1] - cuts[i] < 0.01:
			continue
		var mid: float = (cuts[i] + cuts[i + 1]) * 0.5
		var spans := [[y0, y1]]
		for h: Rect2 in holes:
			if mid > h.position.x and mid < h.end.x:
				var next := []
				for s in spans:
					if h.position.y > s[0]:
						next.append([s[0], minf(s[1], h.position.y)])
					if h.end.y < s[1]:
						next.append([maxf(s[0], h.end.y), s[1]])
				spans = next
		for s in spans:
			out.append(Rect2(cuts[i], s[0], cuts[i + 1] - cuts[i], s[1] - s[0]))
	return out


static func masonry(k: Kit, w: float, h: float, holes: Array, stone_to: float, coat: float, top := Callable()) -> void:
	## Local wall: x along the wall, z = 0 is the outer face. Stone below, brick above, old limewash over both.
	for rect: Rect2 in around(0, w, 0, h, holes):
		var c := rect.get_center()
		k.box(Vector3(c.x, c.y, -0.18), Vector3(rect.size.x, rect.size.y, 0.30), "8d7566", Kit.STONE, 0.2)
	var hit := func(x: float, y: float) -> bool:
		for r: Rect2 in holes:
			if r.grow(0.02).has_point(Vector2(x, y)):
				return true
		return false
	var y := 0.0
	while y < stone_to - 0.1:
		var ch := 0.36
		var x := -k.r(0.0, 0.4)
		while x < w:
			var l := k.r(0.5, 0.95)
			var x0 := maxf(x, 0.0)
			var x1 := minf(x + l, w)
			x += l
			for r: Rect2 in holes:
				if y + 0.18 > r.position.y and y + 0.18 < r.end.y:
					if x0 > r.position.x - 0.01 and x0 < r.end.x:
						x0 = r.end.x
					elif x1 > r.position.x and x0 < r.position.x:
						x1 = r.position.x
			if x1 - x0 > 0.08 and not hit.call((x0 + x1) * 0.5, y + 0.18):
				k.box(Vector3((x0 + x1) * 0.5, y + 0.18, -0.12 + k.r(-0.01, 0.02)), Vector3(x1 - x0 - 0.02, ch - 0.02, 0.30), k.pick(T.STONE), Kit.STONE, 0.5)
		y += ch
	k.push(Transform3D(Basis.IDENTITY, Vector3(0, stone_to, -0.15)))
	k.brickwork(w, top if top.is_valid() else func(_x: float) -> float: return h - stone_to, 0.30, T.BRICK,
		func(x: float, by: float) -> bool: return hit.call(x, by + stone_to))
	k.pop()
	if coat > 0.0:
		for rect: Rect2 in around(0, w, stone_to - 0.25, h, holes):
			var a := rect.position
			var b := rect.end
			k.quad(Vector3(a.x, a.y, 0.035), Vector3(b.x, a.y, 0.035), Vector3(b.x, b.y, 0.035), Vector3(a.x, b.y, 0.035), T.LIME, Kit.PLASTER, coat, 21.0)


static func window(k: Kit, x: float, y: float, w: float, h: float, cols: int, rows: int, frame: String, deep := 0.22) -> void:
	k.quad(Vector3(x, y, -deep), Vector3(x + w, y, -deep), Vector3(x + w, y + h, -deep), Vector3(x, y + h, -deep), "ffc46a", Kit.PANE)
	for i in cols + 1:
		k.box(Vector3(x + w * i / cols, y + h * 0.5, -deep + 0.05), Vector3(0.075 if i in [0, cols] else 0.05, h, 0.08), frame, Kit.PAINT, 0.4)
	for j in rows + 1:
		k.box(Vector3(x + w * 0.5, y + h * j / rows, -deep + 0.06), Vector3(w + 0.05, 0.075 if j in [0, rows] else 0.05, 0.08), frame, Kit.PAINT, 0.4)
	k.box(Vector3(x + w * 0.5, y - 0.07, 0.03), Vector3(w + 0.34, 0.13, 0.42), T.STONE[3], Kit.STONE, 0.4)
	k.box(Vector3(x + w * 0.5, y + h + 0.12, 0.0), Vector3(w + 0.40, 0.24, 0.24), T.STONE[1], Kit.STONE, 0.4)


static func mesh_panel(k: Kit, a: Vector3, b: Vector3, h: float) -> void:
	k.rod(a, a + Vector3(0, h, 0), 0.05, "7e6a62", Kit.STEEL, 0.8, 7)
	k.quad(a + Vector3(0, 0.08, 0), b + Vector3(0, 0.08, 0), b + Vector3(0, h - 0.15, 0), a + Vector3(0, h - 0.15, 0), "a59a94", Kit.MESHWIRE)
	k.rod(a + Vector3(0, h - 0.13, 0), b + Vector3(0, h - 0.15, 0), 0.03, "7e6a62", Kit.STEEL, 0.8, 6)
