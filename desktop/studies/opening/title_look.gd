extends SceneTree
## Stills of the title, without the name.  -- --out=DIR [--at=0.5,6]
const Title = preload("res://opening/title.gd")


func option(key: String, fallback := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + key + "="):
			return a.split("=", true, 1)[1]
	return fallback


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(1280, 720)
	var w = Title.new()
	root.add_child(w)
	w.build()
	DirAccess.make_dir_recursive_absolute(option("out"))
	for f in option("at", "0.5,6").split(","):
		while w.t < float(f):
			w.tick(1.0 / 30.0)
		w.follow(Vector2.ZERO, 0.0)
		for i in 3:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(option("out").path_join("%s.png" % f))
	quit()
