extends SceneTree
## Wrap the CC0 MP3 files in native Godot resources. Original encoded audio
## is preserved so the command launcher needs neither network nor import.
const OUT := "res://room_3d/audio/music/"
# cue, downloaded file (named by its source page), SHA-256
const SOURCE := [
	["lament","fantasy-lament-for-a-warriors-soul.mp3","a754242196b16c9fc21f9c2d108d7022b56867e5503fe1c99cf85cc752d4176e"],
	["moon","fantasy-rising-moon.mp3","0e56e864d19ea50cf78851baa2edbeab319fc75527140c7be7ade6ecb4c8f4d2"],
	["exploration","medieval-exploration.mp3","7e412350d4f4a777981285ca36b1c1a30feb7e5e255d7774ce61480e99daa8d9"],
	["harvest","medieval-harvest-season.mp3","f9fc3eab787aa70b035f48a07ec3d3bb2f5733f1d6096c6f2bba62abb6b84718"],
	["market","medieval-market-day.mp3","df4cc102d29d1167dc1f341f7e909b46b5a791edfc543ddc6b832c9c08347ff5"],
	["dance","medieval-minstrel-dance.mp3","b01ff311b30a6cba5c12220d2171d903c73ba463e2ba45400223175ea00b8296"],
	["bard","medieval-the-bards-tale.mp3","6e93e8e8215bea17a209c321c182111058e024c53e3ad775ce1481ca1d1fcfc2"],
	["inn","medieval-the-old-tower-inn.mp3","3fe4070015b880b591c79a7fca31156a0083a8768d88a39da39ab6c54f2f014d"]
]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=1:
		push_error("Pass -- <MP3 folder> as described in room_3d/audio/SOURCES.md")
		quit(1)
		return
	var folder := args[0]
	for entry in SOURCE:
		if FileAccess.get_sha256(folder.path_join(entry[1]))!=entry[2]:
			push_error("Missing or changed recording. Review source and licence for "+entry[1])
			quit(1)
			return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for entry in SOURCE:
		var stream := AudioStreamMP3.load_from_file(folder.path_join(entry[1]))
		if not stream or stream.get_length()<=0:
			push_error("Unable to load "+entry[1])
			quit(1)
			return
		stream.loop = false
		var result := ResourceSaver.save(stream,OUT+entry[0]+".res")
		print(entry[0]," ",stream.get_length()," s ",error_string(result))
		if result!=OK:
			quit(1)
			return
	quit()
