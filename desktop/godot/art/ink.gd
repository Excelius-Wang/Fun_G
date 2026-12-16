extends RefCounted
## Integer pixel primitives used by the panorama and the articulated sprite.
var image: Image


func _init(width: int, height: int):
	image = Image.create(width, height, false, Image.FORMAT_RGBA8)


func rect(x: float, y: float, w: float, h: float, color: Color):
	var box := Rect2i(roundi(x), roundi(y), roundi(w), roundi(h)).intersection(
		Rect2i(Vector2i.ZERO, image.get_size())
	)
	if box.has_area():
		image.fill_rect(box, color)


func line(a: Vector2, b: Vector2, color: Color, size := 1):
	var spans := maxi(1, ceili(maxf(absf(b.x - a.x), absf(b.y - a.y))))
	for n in spans + 1:
		var p := a.lerp(b, float(n) / spans)
		rect(p.x - floorf(size * .5), p.y - floorf(size * .5), size, size, color)


func poly(points: PackedVector2Array, color: Color):
	var box := Rect2(points[0], Vector2.ZERO)
	for point in points:
		box = box.expand(point)
	for y in range(floori(box.position.y), ceili(box.end.y)):
		var hits: PackedFloat32Array
		var a := points[-1]
		for b in points:
			if (a.y <= y + .5) != (b.y <= y + .5):
				hits.append(a.x + (b.x - a.x) * (y + .5 - a.y) / (b.y - a.y))
			a = b
		hits.sort()
		for j in range(0, hits.size() - 1, 2):
			var left := roundi(hits[j])
			rect(left, y, roundi(hits[j + 1]) - left, 1, color)


func oval(p: Vector2, rx: float, ry: float, color: Color):
	for y in range(-floori(ry), floori(ry) + 1):
		var hw := roundi(rx * sqrt(maxf(0., 1. - y * y / (ry * ry))))
		rect(p.x - hw, p.y + y, 2 * hw + 1, 1, color)


func texture() -> ImageTexture:
	return ImageTexture.create_from_image(image)
