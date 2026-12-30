extends CanvasLayer
## A private trial occupies the screen without replacing or saving the adventure.
## It owns its 3D world, camera and input bindings until the visitor goes back.
signal finished(message: String)
const Prefs := preload("res://room_3d/expeditions/trial_preferences.gd")
const TARGETS := ["res://room_3d/expeditions/keep/arena.tscn", "res://room_3d/expeditions/bay/arena.tscn"]
const LABELS := ["Keeper Arena","Whistle Pier"]
const LAYER := 96
var arena
var _host:Node
var _original_mode:ProcessMode
var _screen:Viewport
var _original_3d:bool
var _effects_muted:bool
var _sheet := ColorRect.new()
var _stage := SubViewport.new()
var _closed := false
var _player:Dictionary
var _resource:String
var _vault:Dictionary

func visit(host:Node, which:int, look:Dictionary, vault:Dictionary = {}) -> void:
	_host = host
	_screen = host.get_viewport()
	_player = look.duplicate(true)
	_vault = vault.duplicate()
	_resource = TARGETS[which]
	_original_mode = host.process_mode
	_original_3d = _screen.disable_3d
	_effects_muted = AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX"))
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = LAYER
	host.add_child(self)
	_host.process_mode = Node.PROCESS_MODE_DISABLED
	_screen.disable_3d = true
	var window := SubViewportContainer.new()
	add_child(window)
	window.stretch = true
	window.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.own_world_3d = true
	_stage.msaa_3d = _screen.msaa_3d
	_stage.screen_space_aa = _screen.screen_space_aa
	_stage.use_debanding = _screen.use_debanding
	window.add_child(_stage)
	add_child(_sheet)
	_sheet.color = Color("18132a")
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var title := Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.text = "Entering " + LABELS[which] + "…"
	title.add_theme_font_size_override("font_size",30)
	title.add_theme_font_override("font",preload("res://data/theme/shop_serif.tres"))
	title.add_theme_color_override("font_color",Color("ffcf78"))
	_sheet.add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Prefs.begin()
	_begin.call_deferred()

func _begin() -> void:
	# Present the transition before preparing large procedural models.
	await get_tree().process_frame
	var packed := load(_resource) as PackedScene
	if not packed:
		_leave("Trial data unavailable. Please check the game files.")
		return
	arena = packed.instantiate()
	arena.traveller = _player
	arena.return_requested.connect(_leave.call_deferred,CONNECT_ONE_SHOT)
	arena.display_requested.connect(Settings.toggle_fullscreen)
	_stage.add_child(arena)
	if not _vault.is_empty():
		arena.enter_vault(_vault)
	await get_tree().process_frame
	_sheet.hide()

func _release() -> void:
	if _closed:
		return
	_closed = true
	if is_instance_valid(arena):
		arena.pad.stop_vibration()
		arena.pad.uninstall()
	AudioServer.set_bus_mute(AudioServer.get_bus_index("SFX"),_effects_muted)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(_screen):
		_screen.disable_3d = _original_3d
	if is_instance_valid(_host) and _host.is_inside_tree():
		_host.process_mode = _original_mode

func _leave(message := "") -> void:
	if _closed:
		return
	_release()
	hide()
	finished.emit(message)
	queue_free()

func _exit_tree() -> void:
	_release()
