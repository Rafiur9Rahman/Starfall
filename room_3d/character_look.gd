extends RefCounted
## Only plain names and catalogue indices are saved or sent to another player.
## Keep these orders stable. Append new options or migrate the profile version.
const LEGACY_GAME := "user://starfall_market.json"
const FILE := "user://starfall_character.cfg"
const VERSION := 1
const MAX_NAME := 16
const PRESETS := ["Wayfarer","Tidekeeper","Ember","Briar","Skylark","Nightfall"]
const OUTFITS := ["Trail tunic","Sailor jacket","Smith’s apron","Petal cape","Long coat","Star mantle","Hoodie","Plate armour"]
const HAIR := ["Tousled","High puff","Goggles & curls","Twin braids","Side sweep","Starlit hood","Bob","Close crop"]
const SKIN_NAMES := ["Porcelain","Peach","Apricot","Golden","Honey","Bronze","Umber","Ebony"]
const SKIN := [Color("ffdfca"),Color("ffbf97"),Color("f1aa79"),Color("e89953"),
	Color("cf834b"),Color("b46746"),Color("814535"),Color("56332e")]
const HAIR_NAMES := ["Chestnut","Midnight","Espresso","Copper","Silver","Blond","Rose","Auburn","Plum","Ocean"]
const HAIR_COLOURS := [Color("82412a"),Color("281d35"),Color("42252c"),Color("cc542c"),
	Color("d3cbec"),Color("f4bd62"),Color("ee8ba6"),Color("9d3836"),Color("714281"),Color("236678")]
const DYE_NAMES := ["Forest","Lagoon","Rust","Berry","Sapphire","Twilight","Honey","Steel","Charcoal","Pearl"]
const DYES := [
	{cloth=Color("397554"),shoulder=Color("60a067"),mantle=Color("255947"),
		lining=Color("163e37"),scarf=Color("f19836"),silk=Color("ffd275")},
	{cloth=Color("117a76"),shoulder=Color("3eaaa2"),mantle=Color("156057"),
		lining=Color("093f47"),scarf=Color("49b893"),silk=Color("87e4b7")},
	{cloth=Color("b54228"),shoulder=Color("e26839"),mantle=Color("843125"),
		lining=Color("481d28"),scarf=Color("e4954e"),silk=Color("ffdb98")},
	{cloth=Color("a32b57"),shoulder=Color("cd5370"),mantle=Color("81264e"),
		lining=Color("4a193b"),scarf=Color("ea7469"),silk=Color("ffa887")},
	{cloth=Color("2d62b5"),shoulder=Color("508eda"),mantle=Color("21458a"),
		lining=Color("142956"),scarf=Color("56bbd9"),silk=Color("97e4f6")},
	{cloth=Color("39338c"),shoulder=Color("6055b8"),mantle=Color("632b80"),
		lining=Color("39144f"),scarf=Color("aa398e"),silk=Color("c65799")},
	{cloth=Color("e29a34"),shoulder=Color("ffbe59"),mantle=Color("ab5f2c"),
		lining=Color("602f29"),scarf=Color("8f3747"),silk=Color("ef8475")},
	{cloth=Color("798ea8"),shoulder=Color("a8c8d8"),mantle=Color("3c5671"),
		lining=Color("192c4b"),scarf=Color("3a97ac"),silk=Color("97e4f6")},
	{cloth=Color("363345"),shoulder=Color("615d78"),mantle=Color("241f31"),
		lining=Color("191524"),scarf=Color("9a3156"),silk=Color("f47682")},
	{cloth=Color("f1e6c9"),shoulder=Color("fff6e5"),mantle=Color("c3a689"),
		lining=Color("786185"),scarf=Color("637bb0"),silk=Color("a2cde8")},
]
const HOOD := 5
const NIGHTFALL := 5
const PRESET_SKIN := [3,6,4,1,4,3]
const PRESET_HAIR := [0,1,2,3,4,1]
const SLOT_DYES := [5,1,3,4]
const OPTIONS := {"skin":SKIN_NAMES,"hair":HAIR,"hair_colour":HAIR_NAMES,"outfit":OUTFITS,"dye":DYE_NAMES}
const FIELDS := ["name","preset","skin","hair","hair_colour","outfit","dye"]
# Accept letters across writing systems. Party tags must contain a letter or
# number and can't contain newlines, text direction overrides or markup.
static var _name_pattern := RegEx.create_from_string(r"\A(?=.*[\p{L}\p{N}])[\p{L}\p{N}\p{M} '-]+\z")

static func preset(index: int) -> Dictionary:
	return {"name":PRESETS[index],"preset":index,"skin":PRESET_SKIN[index],"hair":index,
			"hair_colour":PRESET_HAIR[index],"outfit":index,"dye":index}

static func fallback(slot: int) -> Dictionary:
	var look := preset(NIGHTFALL)
	look.dye = SLOT_DYES[slot]
	return look

static func valid_name(value: String) -> bool:
	if value.is_empty() or value.length() > MAX_NAME or value.strip_edges() != value:
		return false
	return _name_pattern.search(value) != null

static func valid(candidate: Variant) -> bool:
	if not candidate is Dictionary or candidate.size() != FIELDS.size() or not candidate.has_all(FIELDS):
		return false
	if not candidate.name is String or not valid_name(candidate.name):
		return false
	if not candidate.preset is int or candidate.preset < 0 or candidate.preset >= PRESETS.size():
		return false
	for key in OPTIONS:
		if not candidate[key] is int or candidate[key] < 0 or candidate[key] >= OPTIONS[key].size():
			return false
	return true

# JSON does not preserve integer tags. Accept exact, finite catalogue IDs only.
static func from_checkpoint(value: Variant) -> Dictionary:
	if not value is Dictionary:
		return {}
	var copy: Dictionary = value.duplicate()
	for key in FIELDS:
		if key != "name" and copy.get(key) is float:
			var n: float = copy[key]
			if not is_finite(n) or n != floor(n) or n < 0 or n > (PRESETS.size() if key == "preset" else OPTIONS[key].size())-1:
				return {}
			copy[key] = int(n)
	return copy if valid(copy) else {}

static func save(look: Dictionary) -> Error:
	if not valid(look):
		return ERR_INVALID_DATA
	var config := ConfigFile.new()
	# Retain the pre-slot look before editing the title character. Slot 1
	# has no embedded appearance until it is first played and saved.
	var original := look
	if FileAccess.file_exists(LEGACY_GAME) or FileAccess.file_exists(LEGACY_GAME+".bak") or FileAccess.file_exists(LEGACY_GAME+".tmp"):
		original = legacy_player()
	config.set_value("character","original",original)
	config.set_value("character","version",VERSION)
	config.set_value("character","look",look)
	var result := config.save(FILE+".tmp")
	if result != OK:
		return result
	# Swap only a complete file into place. Nothing here opens the story save.
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(FILE+".tmp"),ProjectSettings.globalize_path(FILE))

static func legacy_player() -> Dictionary:
	var config := ConfigFile.new()
	if FileAccess.file_exists(FILE) and config.load(FILE)==OK and config.get_value("character","version",0)==VERSION:
		var original = config.get_value("character","original",config.get_value("character","look",{}))
		if valid(original):
			return original
	return fallback(0)

static func load_player() -> Dictionary:
	var config := ConfigFile.new()
	if FileAccess.file_exists(FILE) and config.load(FILE) == OK and config.get_value("character","version",0) == VERSION:
		var look = config.get_value("character","look",{})
		if valid(look):
			return look
	return fallback(0)
