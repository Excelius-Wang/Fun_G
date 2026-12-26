extends SceneTree
## Stills of the street at night and in the morning, without anybody speaking.  -- --out=DIR
const Night = preload("res://opening/night.gd")


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(1280, 720)
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	var w = Night.new()
	root.add_child(w)
	w.build()
	for name in ["night", "morning"]:
		if name == "morning":
			w.morning()
		for i in 20:
			w.tick(1.0 / 30.0)
			w.follow(Vector2.ZERO, 1.0)
		for i in 3:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	quit()
