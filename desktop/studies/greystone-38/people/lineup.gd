extends SceneTree
## Export the same textures the walkers use; keep their feet on the same baseline.
const Walker = preload("res://actors/traveller.gd")
const Local = preload("res://actors/neighbour.gd")


func _initialize():
	call_deferred("review")


func review():
	var dest := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dest)
	var cast := []
	for id in ["", "garage", "stall", "station"]:
		var who := Walker.new()
		if id != "":
			who.views = 3
			who.painter = Local.new(id)
		else:
			who.can_run = true
		root.add_child(who)
		cast.append(who)
	var per_direction := Walker.STEPS * 2
	var sheet := Image.create(64 * 5, 82 * 3, false, Image.FORMAT_RGBA8)
	var batch := Image.create(64 * 4, 81 * 2, false, Image.FORMAT_RGBA8)
	for panel in [sheet, batch]:
		panel.fill(Color("333341"))
	for i in 3:
		sheet.fill_rect(Rect2i(0, i * 82 + 69, 320, 13), Color("433c44"))
	for i in 2:
		batch.fill_rect(Rect2i(0, i * 81 + 69, 256, 12), Color("433c44"))
	var examined := 0
	for who in cast:
		for tex in who.frames + who.run_frames:
			var bounds: Rect2i = tex.get_image().get_used_rect()
			if (
				bounds.size.x < 5
				or bounds.size.y < 20
				or bounds.position.x <= 0
				or bounds.position.y <= 0
				or bounds.end.x >= 64
				or bounds.end.y >= 84
			):
				print("bounds failed ", examined, " ", bounds)
				quit(2)
				return
			examined += 1
	for i in 5:
		var hero = cast[0]
		var frames := [
			hero.frames[i * per_direction],
			hero.frames[i * per_direction + Walker.STEPS],
			hero.run_frames[i * Walker.STEPS + 4]
		]
		for j in 3:
			sheet.blend_rect(frames[j].get_image(), Rect2i(0, 0, 64, 82), Vector2i(i * 64, j * 82))
	for i in 4:
		for j in 2:
			var im = cast[i].frames[per_direction * j].get_image()
			batch.blend_rect(im, Rect2i(0, 0, 64, 81), Vector2i(i * 64, j * 81))
	sheet.resize(1280, 984, Image.INTERPOLATE_NEAREST)
	batch.resize(1024, 648, Image.INTERPOLATE_NEAREST)
	if batch.save_png(dest + "/locals.png") != OK or sheet.save_png(dest + "/hero.png") != OK:
		quit(1)
		return
	if ResourceLoader.exists("res://art/greystone.png") and contact_sheet(dest, cast) != OK:
		quit(1)
		return
	print("verified ", examined, " frames")
	quit()


func contact_sheet(dest: String, cast: Array):
	# Contact print for review. Each panel pairs the live sprite with the
	# two atlas cells selected by the fieldbook, in exactly the same order.
	var book = load("res://interface/fieldbook.gd")
	var panels := Image.create(1232, 588, false, Image.FORMAT_RGBA8)
	panels.fill(Color("14161f"))
	var ids := ["player", "garage", "stall", "station"]
	for j in 4:
		var corner := Vector2i(16 + (j % 2) * 606, 16 + (j / 2) * 282)
		panels.fill_rect(Rect2i(corner, Vector2i(594, 274)), Color("303342"))
		var accent := Color(["d9553a", "e6af5a", "df8664", "80b9b4"][j])
		panels.fill_rect(Rect2i(corner + Vector2i(0, 0), Vector2i(4, 274)), accent)
		panels.fill_rect(Rect2i(corner + Vector2i(5, 255), Vector2i(130, 2)), Color("584752"))
		var sprite: Image = cast[j].frames[0].get_image()
		sprite.resize(256, 336, Image.INTERPOLATE_NEAREST)
		panels.blend_rect(
			sprite, Rect2i(0, 0, 256, 336), corner + Vector2i(-40 if j == 0 else -57, -16)
		)
		for k in 2:
			var atlas: Texture2D = book.FACES if k == 0 else book.REACTIONS
			var dims := Vector2i(atlas.get_size() * .5)
			var frame := Rect2i(Vector2i(book.FACES_BY_ROLE[ids[j]]) * dims, dims)
			var portrait := atlas.get_image().get_region(frame.grow(-3))
			portrait.convert(Image.FORMAT_RGBA8)
			portrait.resize(214, 214, Image.INTERPOLATE_LANCZOS)
			var left := corner + Vector2i(144 + 222 * k, 30)
			panels.fill_rect(Rect2i(left - Vector2i.ONE, Vector2i(216, 216)), Color("ac8157"))
			panels.blit_rect(portrait, Rect2i(0, 0, 214, 214), left)
	return panels.save_png(dest + "/portraits.png")
