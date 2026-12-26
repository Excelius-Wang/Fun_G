extends SceneTree
## The water truck and the white car by daylight, large, from both sides. -- --out=DIR
const Scene = preload("res://world/scenic/scene.gd")
const Truck = preload("res://opening/truck.gd")
const Column = preload("res://opening/column.gd")


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var out := OS.get_cmdline_user_args()[0].split("=")[1]
	DirAccess.make_dir_recursive_absolute(out)
	var s := Scene.new()
	s.raw = true
	root.add_child(s)
	s.light()
	s.set_root.get_child(0).environment.background_color = Color("c9b8a8")
	s.ground(1, Vector3.ZERO, Vector2(60, 40), 99.0)
	for i in 3:
		var t := Truck.new(s.pixel)
		s.set_root.add_child(t)
		t.lamp_part.visible = i == 1
		t.stand(Vector2(-7.4 + i * 7.4, -3.6), [0.35, -1.1, PI - 0.5][i])
		var c := Column.new(s.pixel, i != 1)
		s.set_root.add_child(c)
		c.stand(Vector2(-7.4 + i * 7.6, 4.6), [0.3, -1.1, PI - 0.4][i])
	s.views = [["front", 0.0, 0.4]]
	s.finish()
	for i in 4:
		s.tick(0.03)
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("props.png"))
	quit()
