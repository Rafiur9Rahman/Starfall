extends Control
## Dock the action on the left, clear of the entrance and sign in the centre.

var _prompt := ""

func _ready() -> void:
	%Key.text = OS.get_keycode_string(Settings.key_for(&"interact"))
	_refresh()
	EventBus.interaction_prompt_changed.connect(_set_prompt)
	EventBus.movement_lock_changed.connect(func(_locked: bool) -> void: _refresh())

func _set_prompt(text: String) -> void:
	_prompt = text
	_refresh()

func _refresh() -> void:
	# Menus hide the hint without discarding it. Closing a reading at the same
	# object must restore its action even when the player hasn't moved.
	var shown := not ExplorationSystem.is_locked() and not _prompt.is_empty()
	%Ribbon.visible = shown
	%Label.visible = shown
	%Label.text = _prompt if shown else ""
