extends SceneTree
## Stills of the sea wall with the dust in set places.  -- --out=DIR [--fronts=-9,0,8] [--over=-99] [--lamp=1]
##   --run=12 --step=0.0667 --pace=0.35   and from there so many pictures on, to see how it moves
##   --told                               people stand where the story (shore.gd) has them by then
const Wall = preload("res://opening/wall.gd")


func option(key: String, fallback := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a == "--" + key:
			return "yes"
		if a.begins_with("--" + key + "="):
			return a.split("=", true, 1)[1]
	return fallback


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(1280, 720)
	var w = Wall.new()
	root.add_child(w)
	w.build()
	w.cal.pose_dir = 3
	DirAccess.make_dir_recursive_absolute(option("out"))
	var n := 0
	for f in option("fronts", "-9,0,8").split(","):
		w.front = float(f)
		w.over = float(option("over", "-99"))
		w.burning = float(option("lamp", "1")) if float(f) > -4.0 else 0.0
		if w.burning > 0.0:                # it hangs by then, her hands are empty
			w.nora.pose("look", false)
		if option("told") != "":
			_told(w, float(f))
		for i in 40:
			w.tick(1.0 / 30.0)
			w.follow(w.plan.spot, 1.0 / 30.0)
		for i in 3:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(option("out").path_join("%d.png" % n))
		n += 1
		for i in int(option("run", "0")):
			var step := float(option("step", "0.0667"))
			w.front += step * float(option("pace", "0.35"))
			w.tick(step)
			w.follow(w.plan.spot, step)
			for j in 2:
				await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(option("out").path_join("%d.png" % n))
			n += 1
	quit()


## The one with the basket goes home first. With the second horn all look out, then they run, and at last Toby and his dog.
func _told(w, front: float) -> void:
	var stands := func(x: float, z: float) -> Vector3: return Vector3(x, w.plan.floor_at(Vector2(x, z)), z)
	var c = w.cal
	var b = w.diggers.basket
	b.visible = front < -2.0
	b.position = stands.call(7.2, 2.2)
	if front > -2.0:
		c.position = stands.call(5.55, -0.85)
		w.plan.spot = Vector2(5.55, -0.85)
		w.nora.play("talk")
	if front > 4.0:
		w.nora.play("watch")
		c.facing = 1
		c.pose_dir = 3
		for d: String in ["boot", "cloth", "last"]:
			w.diggers[d].play(d + "_look")
	if front > 7.5:
		for who: Node3D in w.diggers.values() + [w.toby, w.dog]:
			who.hide()
		c.position = stands.call(6.3, -2.6)
