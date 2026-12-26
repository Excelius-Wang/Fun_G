extends SceneTree
## Stills of the Stranded Tug by itself: under the moon with clean air, and by lamplight from its side.  -- --out=DIR
const Flat = preload("res://opening/flat.gd")


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.split("=")[1]
	DirAccess.make_dir_recursive_absolute(out)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(1280, 720)
	var w = Flat.new()
	root.add_child(w)
	w.build()
	w.moon = 1.0
	w.late = 1.0
	w.thick = 0.04
	w.lantern_on = false
	var tug: Vector2 = w.Ground.TUG
	for s: Array in [["left", 4.5], ["right", 13.8]]:
		for i in 3:
			w.moon = 1.0
			w.thick = 0.04
			w.tick(1.0 / 30.0)
			w.follow(tug + Vector2(s[1], -4.6), 0.0)
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("%s.png" % s[0]))
	quit()
