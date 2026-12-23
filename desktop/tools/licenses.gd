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
	# The interface fonts travel with the game under their own terms
	for part in ["pixel"]:
		var terms_of_font := FileAccess.get_file_as_string("res://assets/ui/fonts/OFL-%s.txt" % part)
		if terms_of_font.is_empty():
			push_error("Font licence missing: " + part)
			quit(1)
			return
		f.store_line("\nInterface font: " + part + "\n" + terms_of_font)
	f.close()
	quit()
