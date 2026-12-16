extends SceneTree
func _init():
	var root_dir=OS.get_cmdline_user_args()[0]
	var pair=Image.create(960,1088,false,Image.FORMAT_RGBA8)
	pair.fill(Color("20292e"))
	for i in 2:
		var shot=Image.load_from_file(root_dir.path_join(["a/street.png","b/street.png"][i]))
		shot.convert(pair.get_format())
		pair.blit_rect(shot,Rect2i(0,0,960,540),Vector2i(0,i*548))
	print("saved pair ",pair.save_png(root_dir.path_join("compare.png")))
	quit()
