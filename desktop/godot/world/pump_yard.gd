extends RefCounted
## Paint each ruin upright in a small work area. The foundation line is
## fixed. A different number of courses disappear under water at each tide.
const Ink = preload("res://art/ink.gd")
const W := 112
const BASE := 126
const X := 29
const INK := Color("38394c")
const SHADE := Color("52536a")
const STEEL := Color("5a6975")
const PLASTER := Color("96817c")
const RUST := Color("ab624e")
const SUN := Color("f8b077")
const LIME := Color("f8d598")
var rng := RandomNumberGenerator.new()


func stamp(land, water, site: Array, flood: bool):
	var x: int = site[0]
	var foot: int = site[1]
	var w: int = site[2]
	var h: int = site[3]
	var slope: float = site[4]
	var kind: int = site[5]
	rng.seed = x
	var p := Ink.new(W, BASE + 1)
	var roof := BASE - h
	var face := roundi(w * .72)
	_facade(p, w, face, roof, kind)
	_crown(p, w, face, roof, kind)
	var submerged := mini(21, roundi(h * .27)) if flood else 2
	var line := foot - submerged
	if not flood:
		# Ground the exposed loading doors. Rust fans out towards the
		# former shoreline. Pipes and windows above the mark stay put.
		for i in 7:
			var size := w + roundi(.47 * h) - i * 3
			var dx := x - w / 2 - 3 + i * 4
			land.rect(dx, line - 1 + i, size, 1, Color("ae7868").lerp(Color("dcaa84"), i * .145))
			water.rect(dx, line - 1 + i, size, 1, Color.TRANSPARENT)
		for i in 7:
			var edge := x - w / 2 + rng.randi_range(-9, w + 14)
			land.rect(
				edge, line + rng.randi_range(0, 3), rng.randi_range(3, 13), 1, Color("e9c193")
			)
	var origin := x - X - w / 2
	var wet_tint := Color("638991")
	var fog := clampf((200. - foot) * .008, .16, .5)
	for v in range(maxi(0, roof - 36), BASE - submerged):
		var offset := roundi((BASE - v) * slope)
		var y := foot - BASE + v
		var row := line - y
		var ry := line + floori(row * .60)
		var jitter := roundi(sin(.86 * ry) * 1.4 + sin(ry * 1.74))
		for u in W:
			var c: Color = p.image.get_pixel(u, v)
			if c.a < .5:
				continue
			var px := origin + offset + u
			# Low mist catches the light around the broken footing.
			c = c.lerp(Color("edb398"), fog).lerp(
				Color("dfbf9e"), .21 * (1. - smoothstep(0., 19., float(row)))
			)
			land.image.set_pixel(px, y, c)
			water.image.set_pixel(px, y, Color.TRANSPARENT)
			if row > 53 or not flood:
				continue
			var base: Color = water.image.get_pixel(px + jitter, ry)
			if base.a < .5:
				continue
			var shade := c.lerp(wet_tint, .24).lerp(base, .19 + row * .012)
			water.image.set_pixel(px + jitter, ry, shade)
	# Broken contact line, never a continuous outline all the way around.
	for j in 9:
		var a := rng.randi_range(x - w / 2 - 5, x + w / 2 + 2)
		var y := line + rng.randi_range(0, 3)
		if flood and water.image.get_pixel(a, y).a > .5:
			water.rect(a, y, rng.randi_range(2, 9), 1, LIME if j % 3 else STEEL)
		elif not flood:
			land.rect(a, y, rng.randi_range(3, 12), 1, PLASTER if j % 3 else LIME)


func _facade(p, w: int, face: int, roof: int, kind: int):
	# Sunward side lit by the westering sun. Keep the silhouette open
	# on the floors where only the columns and stair core survived.
	var side := w - face
	var wall: Color = [STEEL, SHADE, Color("87606a")][kind]
	p.rect(X, roof, side, BASE - roof, Color("bf805f"))
	p.rect(X, roof, 2, BASE - roof, SUN)
	p.rect(X + side, roof, face, BASE - roof, wall)
	var n := maxi(3, face / 6)
	for y in range(roof, BASE - 2, 11):
		p.rect(X + side, y, face, 2, PLASTER)
		p.rect(X + side, y + 2, face, 1, INK)
		p.rect(X - 1, y, side + 1, 1, SUN)
		var gone := y < roof + 23 and kind == 1
		for j in n:
			var u := X + side + 1 + floori(float(j) * face / n)
			var width := floori(float(face) / n) - 2
			if kind == 0 and y < roof + 15 and j >= n - 2:
				p.rect(u, y - 1, width + 3, 12, Color.TRANSPARENT)
				p.line(Vector2(u - 2, y + 9), Vector2(u + width, y + 4), SHADE, 1)
				continue
			if gone and j > 0:
				p.rect(u, y + 3, width + 1, 8, Color.TRANSPARENT)
				continue
			var lit := j == 1 and y == roof + 22 and kind == 0
			p.rect(u, y + 4, width, 5, SUN if lit else INK)
			if rng.randf() < .47:
				p.rect(u, y + 7, width, 2, Color("79838a"))
			if j % 3 == 0:
				p.rect(u, y + 8, 1, 6, Color("6c464e"))
		p.rect(X + 2, y + 3, side - 4, 5, Color("875356"))
		if y + 10 < BASE and rng.randf() < .36:
			p.rect(X + side - 1, y + 10, face + 3, 2, INK)
			p.rect(X + side - 1, y + 6, face + 3, 1, INK)
			for j in range(0, face + 2, 4):
				p.rect(X + side + j, y + 6, 1, 5, INK)
	# Flaked paint and two distinct historic high-water marks.
	for j in w:
		var y := BASE - 18 + roundi(1.3 * sin(j * .24)) + rng.randi_range(-1, 1)
		p.rect(X + j, y, 1, BASE - y, Color("75545a") if j >= side else RUST)
		p.rect(X + j, y, 1, rng.randi_range(1, 2), Color("cfab89"))
		p.rect(X + j, BASE - 6 - rng.randi_range(0, 1), 1, 2, Color("ac8b78"))
	for j in range(0, w, 5):
		p.rect(X + j, BASE - 12, 3, 9, INK)
	if kind == 2:
		# The processing hall once had a sawtooth roof and three intake pipes.
		for j in 3:
			var u := X + j * w / 3
			p.poly([Vector2(u, roof), Vector2(u + 1, roof - 7), Vector2(u + w / 3, roof)], SHADE)
			p.rect(u + 1, roof - 6, 2, 6, SUN)
			p.rect(u + 2, BASE - 20, 3, 19, INK)
			p.rect(u + 2, BASE - 20, 1, 16, SUN)


func _crown(p, w: int, face: int, roof: int, kind: int):
	p.rect(X - 2, roof, w + 4, 2, SHADE)
	p.rect(X - 2, roof - 1, w + 3, 1, SUN)
	if kind == 0:
		# Crumbled lift core, rusted header tank and a snapped aerial.
		p.rect(X + 3, roof - 12, 11, 12, STEEL)
		p.rect(X + 3, roof - 12, 4, 12, SUN)
		p.rect(X + 13, roof - 6, 5, 6, PLASTER)
		p.rect(X + 8, roof - 9, 4, 6, INK)
		p.line(Vector2(X + 7, roof - 12), Vector2(X + 4, roof - 23), SHADE)
		p.rect(X + 1, roof - 20, 7, 1, SHADE)
		var cx := X + w - 10
		p.rect(cx - 5, roof - 9, 1, 9, INK)
		p.rect(cx + 5, roof - 9, 1, 9, INK)
		p.rect(cx - 6, roof - 16, 13, 11, RUST)
		p.rect(cx - 6, roof - 16, 3, 10, SUN)
		p.rect(cx - 7, roof - 13, 15, 2, PLASTER)
		p.rect(cx - 7, roof - 16, 15, 2, INK)
	elif kind == 1:
		p.rect(X + 2, roof - 6, face * .56, 6, SHADE)
		for j in 6:
			var u := X + 3 + j * 3
			p.line(Vector2(u, roof - 3), Vector2(u - 2, roof - rng.randi_range(6, 14)), INK)
		p.line(Vector2(X + w - 2, roof + 2), Vector2(X + w + 9, roof + 20), INK, 2)
		p.line(Vector2(X + w - 8, roof + 4), Vector2(X + w + 8, roof + 18), RUST, 2)
	else:
		p.rect(X + w - 9, roof - 17, 5, 17, SHADE)
		p.rect(X + w - 9, roof - 17, 2, 17, SUN)
		p.rect(X + w - 10, roof - 17, 7, 3, RUST)
	p.rect(X + w - 3, roof + 2, 2, BASE - roof - 4, INK)
	for j in range(roof + 1, BASE - 20, 7):
		p.rect(X + w - 4, j, 4, 1, PLASTER)
