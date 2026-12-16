extends SceneTree


# Keep the engine and bundled dependency notices with the local archive.
func _init():
	var dest := OS.get_cmdline_user_args()[0]
	var f := FileAccess.open(dest, FileAccess.WRITE)
	if f == null:
		quit(1)
		return
	f.store_line(Engine.get_license_text())
	for item in Engine.get_copyright_info():
		f.store_line("\n" + item.name)
		for part in item.parts:
			f.store_line("  " + str(part.license))
			for credit in part.copyright:
				f.store_line("  " + credit)
	var terms := Engine.get_license_info()
	for title in terms:
		f.store_line("\n" + title + "\n" + terms[title])
	f.close()
	quit()
