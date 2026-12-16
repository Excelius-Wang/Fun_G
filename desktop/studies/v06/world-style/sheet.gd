extends SceneTree
func _init():
	var path=OS.get_cmdline_user_args()[0]
	sheet(path,["grey","forest","frost","flats"],2,"world")
	sheet(path,["flats-road","flats-aligned"],1,"roads")
	sheet(path,["forest-front","forest","forest-iso","forest-high"],2,"angles")
	quit()
func sheet(path,names,cols,label):
	var img=Image.create(960*cols,540*int(names.size()/cols),false,Image.FORMAT_RGBA8)
	for i in names.size():
		var im=Image.load_from_file(path.path_join(names[i]+".png"))
		print(names[i]," ",im.get_size())
		im.convert(img.get_format())
		img.blit_rect(im,Rect2i(0,0,960,540),Vector2i(i%cols*960,int(i/cols)*540))
	img.save_png(path.path_join(label+".png"))
