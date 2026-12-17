extends SceneTree
## Windows icon directory followed by PNG frames rendered from the game icon.
const SIZES := [16, 24, 32, 48, 64, 128, 256]
const HEADER_BYTES := 6
const ENTRY_BYTES := 16

func _initialize() -> void:
	var svg := FileAccess.get_file_as_string("res://room_3d/starfall.svg")
	var path := OS.get_cmdline_user_args()[0]
	var out := FileAccess.open(path, FileAccess.WRITE)
	if not out:
		quit(1)
		return
	out.store_16(0)
	out.store_16(1)
	out.store_16(SIZES.size())
	var frames: Array[PackedByteArray] = []
	var offset := HEADER_BYTES + ENTRY_BYTES * SIZES.size()
	for size in SIZES:
		var icon := Image.new()
		if icon.load_svg_from_string(svg) != OK:
			quit(1)
			return
		icon.resize(size,size,Image.INTERPOLATE_LANCZOS)
		var frame := icon.save_png_to_buffer()
		frames.append(frame)
		# ICO uses zero for a dimension of 256 pixels.
		out.store_8(size % 256)
		out.store_8(size % 256)
		out.store_16(0)
		out.store_16(1)
		out.store_16(32)
		out.store_32(frame.size())
		out.store_32(offset)
		offset += frame.size()
	for frame in frames:
		out.store_buffer(frame)
	out.close()
	quit()
