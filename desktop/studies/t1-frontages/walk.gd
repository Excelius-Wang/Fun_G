extends SceneTree
## Input and state fallback for hosts with no rendering device. This cannot
## validate glyph layout or lighting. Metal runs use the stock town_walk.gd.

class Walk extends "res://check/town_walk.gd":
	func capture(filename: String):
		await wait_frames(4)
		var stage = yard.stage
		check(stage.cam.projection == Camera3D.PROJECTION_ORTHOGONAL, "projection")
		check(is_equal_approx(stage.cam.rotation.x, deg_to_rad(-38.0)), "pitch")
		check(yard.buffer.size == Vector2i(2560, 1440), "buffer")
		if filename == "start":
			check(is_equal_approx(stage.cam.size, 24.8), "size")
			for key in ["GarageOfficeLight", "GarageBayLight", "NoodleStallLight", "WaterStationLight"]:
				check(stage.get_node_or_null(key) is OmniLight3D, key)
		var seen := 0
		for child in stage.get_node("Reoccupied blocks").get_children():
			if child is Label3D and child.key in ["place.tea", "place.garage", "place.water", "sign.harbor"]:
				check(child.text == tr(child.key) and child.text != child.key, "translation " + child.key)
				seen += 1
		check(seen == 4, "north signs")
		print("State only ", filename, " ", yard.sim.person, " ", TranslationServer.get_locale())


func _init():
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[1] not in ["check", "reload"]:
		quit(2)
		return
	var yard := preload("res://yard.tscn").instantiate()
	var walk := Walk.new()
	walk.output = args[0]
	yard.save_folder = walk.output.path_join("review-slots")
	yard.add_child(walk)
	root.add_child.call_deferred(yard)
	walk.start.call_deferred(args[1] == "reload")
