extends CanvasLayer
## Local 3D HUD. Currency, journal and conversation all read the same story.
const Story := preload("res://room_3d/market_story.gd")
const Minimap := preload("res://room_3d/minimap.gd")
const RoadGuide := preload("res://room_3d/road_guide.gd")
const DANGER := Color("ffb483")
const SERIF := preload("res://data/theme/shop_serif.tres")
const PAPER := Color("fff1cf")
const GOLD := Color("ffcf78")
const MINT := Color("90e4d0")
const INK := Color("19132af5")
const BORDER := Color("ad7448")
const EDGE := 20
const FieldPanels := preload("res://room_3d/field_panels.gd")
const Hints := preload("res://room_3d/hints.gd")
const TEXT_SIZE := 17
const NOTICE_TIME := 3.4
const DESK_HEIGHT := 720. # Fixed map and board canvases leave a small safe strip at the foot.
const SAVE_LAYER := 10 # Just above the map and payment sheets.
const SUNRISE_HOUR := 6.0
const SUNSET_HOUR := 18.0
const MINUTES_PER_HOUR := 60
const MINUTE_ROUNDOFF := 1e-9
signal chosen(action: String)
signal shop_requested
var corners := FieldPanels.new()
# The historical field name remains in use by the camera and test drivers.
var location := Label.new()
var top := PanelContainer.new()
var goal := Label.new()
var _guide := RoadGuide.new()
var balance := Label.new()
var compass := Control.new()
var minimap := Minimap.new()
var floorplan := preload("res://room_3d/deep_chart.gd").new()
var distance := Label.new()
var panel := PanelContainer.new()
var cloth := preload("res://room_3d/apron_view.gd").new()
var sky_dial := preload("res://room_3d/star_wheel.gd").new()
var papers := preload("res://room_3d/notice_board.gd").new()
var replies := VBoxContainer.new()
var hearth := preload("res://room_3d/hearthside.gd").new()
var nameplate := Label.new()
var role := Label.new()
var speech := preload("res://room_3d/dialogue_words.gd").new()
var answers := preload("res://room_3d/reply_list.gd").new()
var options := VBoxContainer.new()
var wallet := PanelContainer.new()
var coin_rule := ColorRect.new()
var _pad := false
var _cancel_label := ""
var save_warning := Label.new()
var notices := CenterContainer.new()
var toast := Label.new()
var _pending_toast := false
var toast_time := 0.0
var direction := 0.0
var guiding := false
var choices: Array[Button] = []
var cancel := Button.new()
var shop := Button.new()
var coin_icon := Control.new()
var food := preload("res://room_3d/food_meter.gd").new()
var day_label := Label.new()
var clock_label := Label.new()
var weather_label := Label.new()
var weather_icon := Control.new()
var _night := false
var fade := ColorRect.new()
var reveal_tween:Tween

func _frame(bg: Color, border: Color, margin: int, height: int, radius := 10) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_corner_radius_all(radius)
	box.set_border_width_all(1)
	box.content_margin_left = margin
	box.content_margin_right = margin
	box.content_margin_top = height
	box.content_margin_bottom = height
	box.shadow_color = Color("0c061943")
	box.shadow_size = 5
	box.shadow_offset = Vector2(0,3)
	return box

func _label(parent: Node, node: Label, size: int, tint: Color, serif := false) -> void:
	parent.add_child(node)
	node.add_theme_color_override("font_color",tint)
	node.add_theme_font_size_override("font_size",size)
	if serif:
		node.add_theme_font_override("font",SERIF)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE

func build() -> void:
	layer = 4
	add_child(minimap)
	minimap.build(EDGE)
	add_child(floorplan)
	floorplan.build(get_parent())
	corners.build(self)
	Settings.high_contrast_changed.connect(_contrast)
	_contrast(Settings.high_contrast)
	add_child(notices)
	notices.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	notices.offset_top = EDGE
	notices.offset_bottom = EDGE
	notices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label(notices,toast,TEXT_SIZE,PAPER)
	toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.add_theme_stylebox_override("normal",_frame(INK,BORDER,20,9))
	toast.hide()
	_save_strip()
	_dialogue()
	var hints: Hints = get_parent().hints
	hints.device_changed.connect(_device)
	_device(hints.using_pad)
	# Special pages share the input gate but own their entire canvas.
	replies.visibility_changed.connect(_coverage)
	get_viewport().size_changed.connect(_resize)
	_resize()
	fade.color = Color("130d22")
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.hide()

func _contrast(enabled:bool) -> void:
	for frame:PanelContainer in [top,wallet]:
		var style := frame.get_theme_stylebox("panel") as StyleBoxFlat
		style.bg_color = Color(INK,1.) if enabled else INK
		style.border_color = GOLD if enabled else BORDER
		style.set_border_width_all(2 if enabled else 1)
	coin_rule.color = GOLD if enabled else Color(BORDER,.8)

# A sale or lease can finish in memory while the disk write fails.
# Keep this visible across new receipts, menus and subsequent toasts.
func _save_strip() -> void:
	var alerts := CanvasLayer.new()
	alerts.layer = SAVE_LAYER
	# Its own layer remains visible when maps, ledgers or inventory
	# replace the entire field HUD.
	get_parent().add_child(alerts)
	_label(alerts,save_warning,TEXT_SIZE,PAPER)
	save_warning.add_theme_stylebox_override("normal",_frame(Color("721e35"),DANGER,14,3))
	save_warning.hide()

func _place_alert() -> void:
	var view := get_viewport().get_visible_rect().size
	save_warning.reset_size()
	# Full-page controls occupy the centre up to y=683 on the atlas.
	# Reserve the same edge independently of the text scale in the field.
	save_warning.scale = Vector2.ONE*minf(view.y/DESK_HEIGHT,1.)
	var span := save_warning.size*save_warning.scale
	save_warning.position = Vector2((view.x-span.x)*.5,view.y-span.y).floor()

func alert_height() -> float:
	return ceilf(save_warning.size.y*save_warning.scale.y) if save_warning.visible else 0.

func save_status(failed: bool, guest := false) -> void:
	save_warning.text = "Host couldn’t save   ·   Progress in memory only" if guest else "Save failed   ·   Progress in memory only"
	if failed:
		_place_alert()
	if save_warning.visible!=failed:
		save_warning.visible = failed
		corners.layout()

func _resize() -> void:
	if save_warning.visible:
		_place_alert()
	if cloth.visible:
		cloth.resize_to_fit()
	if sky_dial.visible:
		sky_dial.resize_to_fit()
	if papers.visible:
		papers.resize_to_fit()
	corners.layout()
	if toast.visible:
		Hints.fit_line(toast,42)

func set_wallet(copper: int) -> void:
	balance.text = Story.Money.wallet(copper)
	balance.tooltip_text = Story.Money.amount(copper)+"\n"+Story.Money.RULE
	balance.accessibility_name = Story.Money.amount(copper)
	corners.layout(false)

func _coverage() -> void:
	var free := not panel.visible or replies.visible and not (papers.visible or sky_dial.visible or cloth.visible)
	top.visible = free
	wallet.visible = free

func set_world_time(day: int, hour: float, weather: String) -> void:
	day_label.text = "Day %d"%day
	# Exact minutes can land just below the tick when converted to fractional hours.
	var minutes := (hour-floorf(hour))*MINUTES_PER_HOUR
	var minute := mini(floori(minutes+MINUTE_ROUNDOFF),MINUTES_PER_HOUR-1)
	clock_label.text = "%02d:%02d"%[floori(hour),minute]
	var at_night := hour < SUNRISE_HOUR or hour >= SUNSET_HOUR
	if weather_label.text != weather or _night != at_night:
		weather_label.text = weather
		weather_icon.accessibility_name = weather
		_night = at_night
		weather_icon.queue_redraw()
	corners.layout(false)

func _weather_symbol() -> void:
	var icon := weather_icon
	var c := icon.size*.5
	var rain := weather_label.text == "Rain"
	if rain or weather_label.text == "Cloudy":
		var base := c+Vector2(0,-2 if rain else 2)
		icon.draw_rect(Rect2(base+Vector2(-7,0),Vector2(14,5)),PAPER)
		icon.draw_circle(base+Vector2(-7,0),5,PAPER,true,-1,true)
		icon.draw_circle(base+Vector2(0,-3),7,PAPER,true,-1,true)
		icon.draw_circle(base+Vector2(7,0),5,PAPER,true,-1,true)
		if rain:
			for x in [-6,0,6]:
				icon.draw_line(base+Vector2(x+1,7),base+Vector2(x-1,11),MINT,2,true)
	elif _night:
		icon.draw_circle(c,10,PAPER,true,-1,true)
		icon.draw_circle(c+Vector2(4,-4),9,INK,true,-1,true)
		_spark(icon,c+Vector2(7,-6),4,GOLD)
	else:
		icon.draw_circle(c,6,GOLD,true,-1,true)
		for i in 8:
			var ray := Vector2.UP.rotated(i*TAU/8.)
			icon.draw_line(c+ray*8,c+ray*12,GOLD,2,true)

func _spark(icon: Control, centre: Vector2, radius: float, shade: Color) -> void:
	var points := PackedVector2Array()
	for i in 8:
		points.append(centre+Vector2.UP.rotated(i*TAU/8.)*radius*(.36 if i%2 else 1.0))
	icon.draw_colored_polygon(points,shade)

func _coin() -> void:
	var c := coin_icon.size*.5
	coin_icon.draw_circle(c+Vector2.DOWN,7.,Color("a34f27"),true,-1,true)
	coin_icon.draw_circle(c,7.,Color("ffe792"),true,-1,true)
	coin_icon.draw_circle(c,5.5,Color("cc741f"),true,-1,true)
	_spark(coin_icon,c,5.,Color("fff4b7"))

func _compass() -> void:
	var c := compass.size*.5
	compass.draw_circle(c,18,Color("31264d"))
	compass.draw_arc(c,18,0,TAU,48,GOLD,1.3,true)
	for i in 8:
		var spoke := Vector2.UP.rotated(i*TAU/8.)
		compass.draw_line(c+spoke*16,c+spoke*(21 if i%2==0 else 18),GOLD,1.5,true)
	if not guiding:
		_spark(compass,c,12,GOLD)
		return
	var tip := Vector2.UP.rotated(direction)
	var wing := tip.orthogonal()
	compass.draw_colored_polygon(PackedVector2Array([c+tip*14,c-tip*9-wing*7,c-tip*5,c-tip*9+wing*7]),MINT)

func _dialogue() -> void:
	hearth.build(self)
	add_child(panel)
	panel.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	answers.build(self)
	papers.build(self)
	sky_dial.build(self)
	cloth.build(self)
	panel.hide()
	panel.visibility_changed.connect(_dialogue_visibility)

func _dialogue_visibility() -> void:
	if not panel.visible:
		papers.put_away()
		sky_dial.put_away()
		cloth.put_away()
		replies.show()
		if _pending_toast:
			toast.show()
			_pending_toast = false
	_coverage()
	hearth.hide()
	_resize()
	if panel.visible:
		toast.hide()
		minimap.hide()
		floorplan.hide()

# Button contents and focus stay in place when the input device changes.
func _device(gamepad: bool) -> void:
	_pad = gamepad
	papers.device(_pad)
	sky_dial.device(_pad)
	cloth.device(_pad)
	shop.text = "Y   Shop" if _pad else "I   Shop"
	cancel.text = ("B" if _pad else "Esc")+"   "+(_cancel_label if _cancel_label else "Leave" if options.visible else "Close")
	hearth.bubble.device(_pad)
	hearth.invalidate()
	for i in choices.size():
		answers.badge(choices[i],i)

func show_board(guild: bool, suncrest:=false) -> void:
	choices.clear()
	replies.hide()
	papers.pin_up(guild,suncrest)

func show_page(who: String, page: Dictionary) -> void:
	nameplate.text = Story.NAMES[who]
	role.text = Story.ROLES[who]
	shop.visible = who in [Story.MARA,Story.TOMA]
	_cancel_label = page.get("cancel","")
	speech.text = page.line
	answers.set_options(page.options)
	_device(_pad)

func key(event: InputEvent) -> void:
	if cloth.visible:
		cloth.handle(event)
		return
	if sky_dial.visible:
		sky_dial.handle(event)
		return
	if papers.visible:
		papers.handle(event)
		return
	if speech.pages>1 and event.is_pressed() and not event.is_echo():
		if event is InputEventKey and event.keycode in [KEY_PAGEUP,KEY_PAGEDOWN]:
			hearth.bubble.turn(-1 if event.keycode==KEY_PAGEUP else 1)
			return
		if event is InputEventJoypadButton and event.button_index in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
			hearth.bubble.turn(-1 if event.button_index==JOY_BUTTON_LEFT_SHOULDER else 1)
			return
	if event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_B):
		chosen.emit("")
	elif event is InputEventKey and event.pressed and event.keycode >= KEY_1 and event.keycode <= KEY_9:
		var i: int = event.keycode-KEY_1
		if i<choices.size() and not choices[i].disabled:
			chosen.emit(choices[i].get_meta("action"))
	elif event.is_action_pressed("interact"):
		var current := get_viewport().gui_get_focus_owner()
		if current in choices:
			chosen.emit(current.get_meta("action"))
		elif current==shop and shop.visible:
			shop_requested.emit()
		else:
			chosen.emit("")

func _underground(room,key:int) -> void:
	const Survey := preload("res://room_3d/deep_survey.gd")
	var cave = room.depths
	var stage = cave.active.get(key)
	minimap.hide()
	floorplan.visible = stage!=null and not panel.visible
	if not stage:
		return
	floorplan.queue_redraw()
	var m:Survey = stage.map
	var p := m.from_here(room.actor.position)
	var lamps:int = cave.book.lit(key)
	var foes:Array = cave.book.health(key)
	var section := m.zone(p)
	var place := "%s   ·   F%d"%[Survey.TITLES[m.site],m.level]
	var objective := m.next_goal(p,foes,lamps)
	var tone := MINT
	var text := "Find the side galleries"
	if not cave.book.at_front(key):
		text = "Vault cleared   ·   Take the lift" if m.level==Survey.MAX_DEPTH else "Descend or take the lift"
		if cave.challenge(key)>=0 and p.distance_to(Survey.ALTAR)<=Survey.REACH:
			text = "Optional   ·   "+cave.Keepers.NAMES[cave.challenge(key)]
			objective = Survey.ALTAR
		elif room.story.finds.held:
			text = "Collect your share at the chest"
			objective = Survey.CACHE
		elif m.level==Survey.MAX_DEPTH:
			objective = Survey.HOIST
	elif lamps==Survey.SEALS:
		text = "Vault open   ·   Head north"
		if section==Survey.GUARD:
			text = "Defeat the guardian"
			tone = DANGER
			objective = stage.enemies[section].point
	elif section>=0 and section<Survey.GUARD and not lamps & (1<<section):
		text = ("Guarded" if foes[section] else "Ring the bell")+"   ·   "+Survey.WINGS[section]+" gallery"
		if foes[section]:
			tone = DANGER
			objective = stage.enemies[section].point
	elif lamps:
		text = ("West" if lamps==2 else "East")+" bell remaining"
	if location.text!=place or goal.text!=text:
		location.text = place
		goal.text = text
	if location.get_theme_color("font_color")!=tone:
		location.add_theme_color_override("font_color",tone)
	var toward := (objective-p).rotated(room.orbit.yaw)
	guiding = toward.length()>Survey.REACH
	distance.visible = guiding
	distance.text = "%d m"%ceili(toward.length())
	direction = atan2(toward.x,-toward.y)
	compass.queue_redraw()
	corners.layout(false)

func guide(room) -> void:
	var outside: bool = room.outside
	if outside and room.depths.room:
		var key:int = room.depths.local()
		if key>=0:
			_underground(room,key)
			return
	if floorplan.visible:
		floorplan.forget()
	var town = room.town
	var indoor: Array = []
	if room.shop_id:
		indoor = room.shops.guide(room)
	elif room.in_tavern:
		indoor = room.tavern.guide(room.story)
	elif room.in_guild:
		indoor = room.guild.guide(room.story)
	elif not outside:
		indoor = room.lodge.guide(room.story,room.actor.position)
	var place: String = town.district() if outside else indoor[0]
	var mission: String = room.story.objective() if outside else indoor[1]
	if not outside and room.dining.seat(room):
		var meal: int = room.dining.code(room.occupied)
		mission = "Enjoy your meal" if meal>0 else ("Order on its way" if meal<0 else "Table service")
	if outside and town.target=="toma" and town.schedule.indoors:
		mission = "Toma is inside The Starling"
	if outside and town.target=="mara" and town.bakery.inside:
		mission = "Find Mara inside Honey Loaf"
	var waypoint := Vector2.INF
	if outside and town.north.route:
		waypoint = town.north.waypoint(room.actor.position)
		if waypoint.is_finite():
			mission = town.north.mission()
	elif outside and room.story.evening.pinned and not room.story.flour.carrying():
		waypoint = town.north.evening_turn(room.actor.position,town.target)
	var route = room.atlas.routes
	var pinned := false
	if outside and route.goal.is_finite():
		var next: Vector2 = route.follow(Vector2(room.actor.position.x,room.actor.position.z))
		if next.is_finite():
			waypoint = next
			if route.label!="Sleeping Stag" or not room.story.flour.carrying():
				mission = route.label
			pinned = true
		var arrival: String = route.take_arrival()
		if arrival:
			notify("Arrived at "+arrival if arrival!="My waypoint" else "Waypoint reached")
	var by_door: bool = room.passage.opening and room.passage.in_reach(room)
	if by_door:
		mission = "Walk through to the lodge" if outside else "Walk through to Lantern Market"
	const Sites := preload("res://room_3d/wild_sites.gd")
	var site := Sites.zone(room.actor.position) if outside else Sites.NONE
	var field_guide:bool = outside and site==Sites.NONE and room.training.eligible(room)
	var here := Vector2(room.actor.position.x,room.actor.position.z)
	var touring := outside and not RoadGuide.Region.CAPITAL.has_point(here) and not field_guide
	var exploring:bool = touring and not waypoint.is_finite() and not room.story.flour.carrying() and not room.story.order.active()
	var caution := false
	if touring:
		_guide.locate(here,place)
		place = _guide.title
		caution = _guide.danger
		if exploring:
			mission = _guide.caption
		elif caution:
			place = "Danger   ·   "+place
	if site!=Sites.NONE:
		place = Sites.TITLES[site]
		caution = true
		if not pinned:
			var count:int = room.training.field.wildlife.groups[site].living()
			var kind:String = Sites.SPECIES[Sites.KIND[site]]
			mission = "%d %s%s   ·   Danger"%[count,kind,"" if count==1 else "s"]
			if room.depths.book.shafts[site].floor>0 and (not count or not Sites.within(site,room.actor.position)):
				mission = room.Cavern.TITLES[site]+"   ·   F%d"%room.depths.book.shafts[site].floor
				caution = false
			elif not count:
				mission = "The clearing is quiet"
				caution = false
			if room.ride.mounted:
				mission = "Dismount to explore"
	elif field_guide:
		place = "North Bridge"
		mission = "Training yard   ·   Free loaners"
	var watch = room.story.order.book.escort
	var following := false
	if outside and watch.who and not watch.ready and not caution and not by_door and room.living.actors.has(watch.who):
		var traveller:Vector3 = room.living.actors[watch.who].npc.position
		if traveller.distance_to(room.actor.position)<Story.Order.Records.Escort.GUIDE_RADIUS:
			mission = watch.guide(room,traveller)
			following = true
			waypoint = Vector2(traveller.x,traveller.z)
	var ink := DANGER if caution else GOLD
	if location.get_theme_color("font_color")!=ink:
		location.add_theme_color_override("font_color",ink)
	if location.text != place or goal.text != mission:
		location.text = place
		goal.text = mission
	var destination: String = town.target if outside else "door"
	if following:
		destination = "escort"
	elif exploring or (site!=Sites.NONE and not pinned):
		destination = ""
	elif outside and by_door:
		destination = "door"
		waypoint = Vector2.INF
	elif pinned:
		destination = "pin"
	elif waypoint.is_finite() and town.north.route:
		destination = town.north.route
	minimap.visible = outside and not panel.visible
	if minimap.visible:
		minimap.trail(route,pinned)
		minimap.follow(town,room.actor,room.orbit.yaw,destination,route.goal if destination=="pin" else waypoint)
	# A seated visitor or a sleeping guest has already arrived. The
	# navigation target here belongs to the next walk, not to the meal.
	guiding = not field_guide and not destination.is_empty() and not room.occupied and room.rest_left<=0
	distance.visible = guiding
	if guiding:
		var point: Vector3
		if waypoint.is_finite():
			point = Vector3(waypoint.x,0,waypoint.y)
		else:
			point = town.marker(destination) if outside else indoor[2]
		var delta: Vector3 = (point-room.actor.position).rotated(Vector3.UP,-room.orbit.yaw)
		var remaining := delta.length()
		if destination=="pin":
			remaining = route.meters
		elif waypoint.is_finite() and not following:
			remaining = town.north.meters
		distance.text = "%d m"%ceili(remaining)
		direction = atan2(delta.x,-delta.z)
	compass.queue_redraw()
	corners.layout(false)

func notify(message: String) -> void:
	toast.text = message
	Hints.fit_line(toast,42)
	toast.reset_size()
	# Co-op updates may arrive halfway through a reply. Show the latest
	# one as soon as the player closes the page, away from the speaker.
	_pending_toast = panel.visible
	toast.visible = not _pending_toast
	toast_time = NOTICE_TIME

func reserve_notice(y:float) -> void:
	notices.offset_top = maxf(EDGE,y)
	notices.offset_bottom = notices.offset_top

func _process(delta: float) -> void:
	if toast.visible:
		toast_time -= delta
		if toast_time <= 0:
			toast.hide()

func cover() -> void:
	if reveal_tween and reveal_tween.is_valid():
		reveal_tween.kill()
	fade.show()
	fade.modulate.a = 1

func reveal(duration:=.3) -> void:
	cover()
	if Settings.reduced_motion:
		fade.hide()
		return
	reveal_tween = create_tween()
	reveal_tween.tween_property(fade,"modulate:a",0.,duration)
	reveal_tween.tween_callback(fade.hide)
