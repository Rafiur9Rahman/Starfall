extends SceneTree
## Use the installed engine's component and license tables for this release.
func _initialize() -> void:
	var path := OS.get_cmdline_user_args()[0]
	var out := FileAccess.open(path,FileAccess.WRITE)
	if not out:
		quit(1)
		return
	out.store_line("Starfall   /   Third-party notices")
	out.store_line("Godot Engine "+Engine.get_version_info().string)
	out.store_line("https://godotengine.org/license/")
	out.store_line(Engine.get_license_text())
	for component in Engine.get_copyright_info():
		out.store_line("\n"+component.name)
		for part in component.parts:
			out.store_line("  "+part.license)
			for owner in part.copyright:
				out.store_line("  "+owner)
	var licenses := Engine.get_license_info()
	for title in licenses:
		out.store_line("\n"+title+"\n"+licenses[title])
	out.flush()
	var result := out.get_error()
	out.close()
	quit(result)
