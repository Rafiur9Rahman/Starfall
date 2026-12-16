extends MarginContainer
## Leave the middle of the view open for the shop windows and the Oracle.
## During conversations the portrait and dialogue take over the screen.

func _ready() -> void:
	EventBus.phase_advanced.connect(func(_w: int, _p: int) -> void: _refresh())
	EventBus.week_advanced.connect(func(_w: int) -> void: _refresh())
	EventBus.resources_changed.connect(func(_s: Dictionary) -> void: _refresh())
	EventBus.scenario_ended.connect(func(_id: StringName) -> void: _refresh())
	EventBus.dialogue_requested.connect(func(_lines: PackedStringArray, _speaker: String) -> void: hide())
	EventBus.dialogue_dismissed.connect(show)
	_refresh()

func _refresh() -> void:
	var c := GameState.campaign
	if c == null:
		return
	%WeekValue.text = "Week %d of %d" % [c.week, c.total_weeks]
	%PhaseValue.text = TimeSystem.phase_name(c.phase)
	var co := c.company
	%CoinValue.text = str(co.coin)
	%InsightValue.text = str(co.insight)
	%ActionValue.text = str(co.action_points)
	%CredibilityValue.text = str(co.credibility)
	%SuspicionValue.text = str(co.suspicion)
