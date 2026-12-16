extends SceneTree
## Inspect the real player textures without the camera and town occluders.
const Walker = preload("res://actors/traveller.gd")


func _initialize():
	call_deferred("show_poses")


func show_poses():
	var dest := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dest)
	var actor := Walker.new()
	actor.can_run = true
	root.add_child(actor)
	var frames: Array = actor.frames
	var count := Walker.STEPS
	if frames.size() != 10 * count or actor.run_frames.size() != 5 * count:
		quit(1)
		return
	var paper := Image.create(320, 252, false, Image.FORMAT_RGBA8)
	paper.fill(Color("dcb47e"))
	for i in 5:
		var poses := [0, count, count + int(count / 2)]
		for row in 3:
			var img: Image = frames[i * 2 * count + poses[row]].get_image()
			paper.blend_rect(img, Rect2i(0, 0, 64, 84), Vector2i(i * 64, row * 84))
	paper.resize(960, 756, Image.INTERPOLATE_NEAREST)
	if paper.save_png(dest + "/poses.png") != OK:
		quit(2)
		return
	for n in count:
		var strip := Image.create(320, 176, false, Image.FORMAT_RGBA8)
		strip.fill(Color("dfba87"))
		strip.fill_rect(Rect2i(0, 74, 320, 14), Color("c59461"))
		strip.fill_rect(Rect2i(0, 162, 320, 14), Color("c59461"))
		for dir in 5:
			var img: Image = frames[(dir * 2 + 1) * count + n].get_image()
			strip.blend_rect(img, Rect2i(0, 0, 64, 84), Vector2i(dir * 64, 4))
			var run := actor.run_frames[dir * count + n].get_image()
			strip.blend_rect(run, Rect2i(0, 0, 64, 84), Vector2i(dir * 64, 92))
		strip.resize(960, 528, Image.INTERPOLATE_NEAREST)
		if strip.save_png(dest + "/walk%02d.png" % n) != OK:
			quit(2)
			return
	print("Verified ", frames.size() + actor.run_frames.size(), " sprite frames")
	quit()
