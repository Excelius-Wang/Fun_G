extends SceneTree
## Stills of one place of the opening in a given state, for building its look. No story runs.
##   godot ... --script look.gd -- --out=DIR [--only=a,b]
const Flat = preload("res://opening/flat.gd")
const Ground = preload("res://opening/ground.gd")
var out := ""
var only: PackedStringArray = []


func option(key: String, fallback := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + key + "="):
			return a.split("=", true, 1)[1]
	return fallback


func _initialize() -> void:
	_run()


func shoot(place, title: String, steps := 6) -> void:
	if not only.is_empty() and not title in only:
		return
	for i in steps:
		place.tick(1.0 / 30.0)
	place.follow(place.focus_at, 0.0)
	place.tick(0.0)
	for i in 3:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(title + ".png"))
	print("shot ", title)


func _run() -> void:
	await process_frame
	seed(3)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	out = option("out")
	only = option("only").split(",", false)
	DirAccess.make_dir_recursive_absolute(out)
	var f := Flat.new()
	root.add_child(f)
	f.build()
	for i in 60:
		f.tick(1.0 / 30.0)
	var put := func(p: Vector2) -> void:
		f.cal.position = Vector3(p.x, 0, p.y)
		f.focus_at = p
	put.call(Vector2(-13.0, -0.4))
	await shoot(f, "walk")
	f.lantern_on = false
	f.small.show(); f.small.go(Vector2(-22.0, -1.8)); f.crab_light = 1.0
	put.call(Vector2(-17.5, -0.6))
	await shoot(f, "dark", 60)
	f.lantern_on = true
	f.small.hide(); f.crab_light = 0.0
	put.call(Vector2(-61.0, -6.8))
	f.heads_on = true
	await shoot(f, "truck", 30)
	f.cal.hide()
	f.second = true
	f.truck.stand(Vector2(-30.0, -19.0), 0.25)
	f.focus_at = Vector2(-28.0, -18.5)
	await shoot(f, "beams", 30)
	f.heads_on = false
	await shoot(f, "lightsoff", 60)
	f.home = 0.0; f.big.show(); f.big.go(Vector2(-23.0, -20.0)); f.pane = 1.0
	await shoot(f, "pane", 10)
	f.column(4, Vector2(-34.0, -27.5), 0.0)
	f.flash_from = Vector2(-44.0, -30.0)
	f.flash = 1.35
	await shoot(f, "flash", 1)
	f.flash = 0.0; f.big.hide(); f.pane = 0.0; f.thick = 0.12; f.moon = 1.0; f.home = 1.0
	for c in f.white: c.hide()
	f.focus_at = Vector2(24.0, -4.0); f.truck.stand(Vector2(22.0, -4.0), 0.0)
	await shoot(f, "clear", 60)
	quit()
