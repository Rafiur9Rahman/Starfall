extends Control
## The prophecy builder: pick a shape, fill the permitted component slots, watch
## the reading update, seal it. Takes over the office context area.

signal finished

const CLIENT_ART := {&"mara_venn": "res://art/ui/portraits/mara.png"}
const GAUGE_HEIGHT := 4
const GAUGE_LABEL_SIZE := 14
const STAR_RADIUS := 10.0
const STAR_INSET := 0.28
const STAR_POINTS := 4
const BRASS := Color("d8ab6b")

var _client_id: StringName
var _draft: ProphecyInstance

func setup(client_id: StringName) -> void:
	_client_id = client_id
	var cd := ContentDB.client(client_id)
	var portrait_path: String = CLIENT_ART.get(client_id, "")
	if not portrait_path.is_empty() and ResourceLoader.exists(portrait_path):
		%ClientArt.texture = load(portrait_path)
		%ClientArt.show()
		%Portrait.hide()
	else:
		%Portrait.set_person(cd.display_name)
	%Ornament.draw.connect(_draw_ornament)
	%Ornament.resized.connect(%Ornament.queue_redraw)
	%ClientName.text = cd.display_name
	%ClientRequest.text = "“%s”" % cd.public_request

	%TemplateOption.clear()
	var templates := ProphecyBuilder.templates_for(client_id)
	for i in templates.size():
		var t := ContentDB.template(templates[i])
		%TemplateOption.add_item(t.display, i)
		%TemplateOption.set_item_metadata(i, templates[i])
	%TemplateOption.item_selected.connect(func(idx: int) -> void:
		_select_template(%TemplateOption.get_item_metadata(idx)))
	%SealButton.pressed.connect(_on_seal)
	%CancelButton.pressed.connect(func() -> void: finished.emit())

	_select_template(templates[0])

func _select_template(template_id: StringName) -> void:
	_draft = ProphecyBuilder.new_draft(template_id, _client_id, GameState.campaign.week)
	_build_row(%DeadlineRow, &"deadline", false)
	_build_row(%ConditionRow, &"condition", true)
	_build_row(%SymbolRow, &"symbol", true)
	_build_row(%ConfidenceRow, &"confidence", false)
	_refresh()

func _build_row(row: HFlowContainer, slot: StringName, allow_none: bool) -> void:
	for child in row.get_children():
		child.queue_free()
	var ids := ProphecyBuilder.permitted(_draft.template_id, slot)
	if row.get_child_count() == 0 and ids.is_empty() and not allow_none:
		var na := Label.new()
		na.text = "(none available)"
		row.add_child(na)
		return
	if allow_none:
		_add_choice(row, "— none —", &"", slot)
	for id in ids:
		_add_choice(row, _display_for(slot, id), id, slot)

func _add_choice(row: HFlowContainer, text: String, value: StringName, slot: StringName) -> void:
	var b := Button.new()
	b.toggle_mode = true
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	var prop: String = ProphecyBuilder.SLOT_PROP[slot]
	b.button_pressed = (_draft.get(prop) == value)
	b.pressed.connect(func() -> void:
		_draft.set(prop, value)
		for sibling in row.get_children():
			if sibling is Button:
				sibling.button_pressed = (sibling == b)
		_refresh())
	row.add_child(b)

func _display_for(slot: StringName, id: StringName) -> String:
	match slot:
		&"deadline": return ContentDB.deadline(id).display
		&"condition": return ContentDB.condition(id).display
		&"symbol": return ContentDB.symbol(id).display
		&"confidence": return ContentDB.confidence(id).display.capitalize()
	return String(id)

func _refresh() -> void:
	%Sentence.text = ProphecyBuilder.compose_sentence(_draft)
	for child in %Reading.get_children():
		child.queue_free()
	for r in ProphecyBuilder.reading(_draft, GameState.campaign.world_view()):
		_add_gauge(r["name"], r["value01"], r["band"])
	var errs := ProphecyBuilder.validate(_draft)
	%Errors.text = "\n".join(errs)
	%Errors.visible = not errs.is_empty()
	%SealButton.disabled = not errs.is_empty()

func _on_seal() -> void:
	if ProphecyBuilder.seal(GameState.campaign, _draft):
		finished.emit()

## Put the value above the gauge so long fee estimates can wrap at large UI
## scales. The company page keeps its existing full-width, single-line meter.
func _add_gauge(title: String, value: float, band: String) -> void:
	var group := VBoxContainer.new()
	group.size_flags_vertical = Control.SIZE_EXPAND_FILL
	group.alignment = BoxContainer.ALIGNMENT_CENTER
	%Reading.add_child(group)
	# Flow whole labels onto their own line before a narrow column splits
	# the coin range in the middle of its numbers.
	var labels := HFlowContainer.new()
	group.add_child(labels)
	var caption := Label.new()
	caption.text = title
	caption.add_theme_font_size_override("font_size", GAUGE_LABEL_SIZE)
	labels.add_child(caption)
	var rating := Label.new()
	rating.text = band
	rating.theme_type_variation = &"ReadingCaption"
	rating.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rating.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	labels.add_child(rating)
	var gauge := ProgressBar.new()
	gauge.show_percentage = false
	gauge.custom_minimum_size.y = GAUGE_HEIGHT
	gauge.max_value = 1.0
	gauge.step = 0.0
	gauge.value = value
	group.add_child(gauge)

func _draw_ornament() -> void:
	var rule := %Ornament as Control
	var center := (rule.size * 0.5).round()
	var star := PackedVector2Array()
	for i in STAR_POINTS * 2:
		var radius := STAR_RADIUS if i % 2 == 0 else STAR_RADIUS * STAR_INSET
		star.append(center + Vector2.UP.rotated(i * PI / STAR_POINTS) * radius)
	rule.draw_colored_polygon(star, BRASS)
	for direction: Vector2 in [Vector2.LEFT, Vector2.RIGHT]:
		var dot := center + direction * STAR_RADIUS * 1.6
		rule.draw_circle(dot, STAR_RADIUS * 0.16, BRASS)
		rule.draw_line(center + direction * STAR_RADIUS * 2.2,
			center + direction * rule.size.x * 0.42, Color(BRASS, 0.55))
