extends Control
## Bottom-of-screen parchment dialogue. Holds a &"dialogue" movement lock while
## open. Advances / closes on the interact key. Uses _input so it consumes the
## key before the player controller sees it.

const MARA_PORTRAIT := "res://art/ui/portraits/mara.png"
## A head-and-shoulders crop from the first front-facing 32px frame.
const FACE_RECT := Rect2(7, 4, 18, 18)
const CLIENT_FACES := {
	"Mara Venn": &"mara_venn",
	"Investigator Elian Rook": &"elian_rook",
	"Sister Calyx": &"sister_calyx",
}

var _pages: PackedStringArray = []
var _page := 0

func _ready() -> void:
	hide()
	EventBus.dialogue_requested.connect(_open)

func _open(lines: PackedStringArray, speaker: String) -> void:
	_pages = lines if lines.size() > 0 else PackedStringArray([""])
	_page = 0
	%Speaker.text = speaker
	%NameTab.visible = not speaker.is_empty()
	%Portrait.texture = _portrait_for(speaker)
	%PortraitFrame.visible = %Portrait.texture != null
	_render()
	show()
	ExplorationSystem.push_lock(&"dialogue")

func _portrait_for(speaker: String) -> Texture2D:
	if speaker == "Mara Venn" and ResourceLoader.exists(MARA_PORTRAIT):
		return load(MARA_PORTRAIT) as Texture2D
	if not CLIENT_FACES.has(speaker):
		return null
	var face := AtlasTexture.new()
	face.atlas = load(ClientActor.SHEETS[CLIENT_FACES[speaker]]) as Texture2D
	face.region = FACE_RECT
	return face

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"interact") or event.is_action_pressed(&"pause_menu"):
		_advance()
		get_viewport().set_input_as_handled()

func _render() -> void:
	%Text.text = _pages[_page]
	var key := OS.get_keycode_string(Settings.key_for(&"interact"))
	%Hint.text = "%s   %s  ▸" % [key, "Next" if _page < _pages.size() - 1 else "Continue"]

func _advance() -> void:
	_page += 1
	if _page >= _pages.size():
		hide()
		ExplorationSystem.pop_lock(&"dialogue")
		EventBus.dialogue_dismissed.emit()
	else:
		_render()
