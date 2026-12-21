extends Control
## Local guidance floats above the outdoor HUD. It never takes GUI focus.
const Field := preload("res://room_3d/combat_field.gd")
const Fighter := Field.Fighter
const Score := Field.Score
const Mode := Field.Mode
const PAPER := Color("fff1cf")
const GOLD := Color("ffcf78")
const MINT := Color("90e4d0")
const ROSE := Color("ff968c")
const INK := Color("19132af1")
const CARD := Vector2(750,84)
const CONTACT_TIME := .82
const LOCK_MIN := 23.
const LOCK_MAX := 56.
const LOCK_MARGIN := 5.
const BRACKET := Vector2(8.,10.)
var host
var pad := false
var f:Fighter
var panel := StyleBoxFlat.new()
var note := ""
var tint := GOLD
var point := Vector3.ZERO
var remaining := 0.

func build(game) -> void:
	host = game
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.bg_color = INK
	panel.set_corner_radius_all(15)
	panel.border_color = Color("b98856")
	panel.set_border_width_all(1)
	hide()

func inventory_line() -> String:
	var loaner := "Free yard loaners" if not f or f.gear<0 else _gear(f)
	return loaner+"   ·   On loan at North Bridge. No space or coins needed."

func _gear(who:Fighter) -> String:
	match who.gear:
		Fighter.SWORD: return "Cinderbell"+(" + shield" if who.shield else " sword")
		Fighter.BOW: return "Willowbank   ·   "+("Item Box" if who.item_box else "Back sling")
		Fighter.STAFF: return "Nightfall staff"
		_: return "Choose a free loaner"

func contact(block:bool,amount:int,where:Vector3,incoming:bool) -> void:
	note = ("Guarded" if incoming else "Blocked") if block else ("−%d poise"%amount if incoming else "−%d"%amount)
	tint = MINT if block else (ROSE if incoming else GOLD)
	point = where
	remaining = CONTACT_TIME

func opponent(field:Field) -> void:
	var tag := field.yard.nameplate
	var line := "Tidekeeper   ·   Spar"
	var colour := PAPER
	if field.rival.poise<Field.TIDE_HP:
		line = "Tidekeeper   ·   %d" % field.rival.poise
	match field.mode:
		Mode.GUARD:
			line = "Guard   ·   %d" % field.rival.poise
			colour = MINT
		Mode.WARN,Mode.CUT:
			line = ["One cut","Two cuts","Three cuts"][field.cycle-1]
			if field.rival.frame>87. and field.cycle==3:
				line = "Overhead"
			line += "  !"
			colour = ROSE
		Mode.OPEN:
			line = "Open   ·   %d" % field.rival.poise
			colour = GOLD
		Mode.DOWN:
			line = "Rest   ·   %d" % ceili(field.timer)
			colour = MINT
	if tag.text!=line:
		tag.text = line
	tag.modulate = colour

func show_action(who:Fighter,controller:bool,delta:float) -> void:
	f = who
	pad = controller
	remaining = maxf(0.,remaining-delta)
	queue_redraw()

func _instructions() -> String:
	var reset := "X" if pad else "F"
	var stow := "L3" if pad else "C"
	var actor = host.room
	if actor.ride.index>=0 and actor.ride.nearby(actor)==actor.ride.index:
		reset = "Recall first, then "+reset
	var rt := "RT" if pad else "LMB"
	var lt := "LT" if pad else "RMB"
	if not f or f.gear<0:
		return "Try the targets or step into the ring on the left.   "+reset+"   Reset"
	if f.gear==Fighter.SWORD:
		var guard := lt+"  Hold guard" if f.shield else ("Up" if pad else "1")+"  Add shield"
		return "%s  Tap up to 3 times     %s     %s  Stow     %s  Reset" % [rt,guard,stow,reset]
	var verb := "Cast" if f.gear==Fighter.STAFF else "Shoot"
	if f.state==Fighter.State.STORED:
		return rt+"  Draw bow     "+stow+"  Return loaner     "+reset+"  Reset"
	return "%s  Aim     Hold %s, release to %s     %s  Cancel / stow     %s  Reset" % [lt,rt,verb.to_lower(),stow,reset]

func _target_label() -> String:
	match f.subject:
		Field.TIDE: return "Tidekeeper"
		Field.POST: return "Red target"
		Fighter.FREE_AIM: return ""
	return "Blue target"

func _phase() -> String:
	if not f or f.gear<0:
		return "Two targets   ·   One ring"
	if f.poise<=0.:
		return "Catch your breath"
	if f.guarded():
		return "Guard up"
	if f.state==Fighter.State.REST and f.gear==Fighter.SWORD:
		if f.subject==Fighter.FREE_AIM:
			return "Point forward"
		var feet := f.target-Vector3.UP*Fighter.FOCUS_HEIGHT
		if f.actor.global_position.distance_to(feet)>Field.SWING_REACH:
			return "Step closer"
		return _target_label()
	if f.state==Fighter.State.HELD:
		if f.subject!=Fighter.FREE_AIM:
			return _target_label()+"   ·   Ready"
		return "Free aim   ·   Ready" if pad else "Ready"
	if f.state==Fighter.State.CANCEL:
		return "Lowering"
	if f.shot:
		return "In flight"
	if f.state==Fighter.State.RELEASE and f.frame>=Score.CONTACTS[f.gear][0]:
		return "Recover"
	if f.state==Fighter.State.STRIKE:
		return "Cut × %d   ·   "%f.steps+Score.phase(f.gear,f.frame,false,f.steps)
	return Score.phase(f.gear,f.frame,f.item_box,f.steps)

func _text(words:String,at:Vector2,width:float,colour:Color,pt:=17,align:=HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var font := get_theme_default_font()
	while pt>12 and font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>width:
		pt -= 1
	draw_string(font,at,words,align,width,pt,colour)

func _draw() -> void:
	var width := minf(CARD.x,size.x-40.)
	var left := Vector2((size.x-width)*.5,size.y-CARD.y-14.)
	draw_style_box(panel,Rect2(left,Vector2(width,CARD.y)))
	var first := _gear(f) if f else "Choose a free loaner"
	var keys := "Up  Sword / Shield      Right  Bow / Carry      Down  Staff" if pad else "1  Sword / Shield      2  Bow / Carry      3  Staff"
	_text(first,left+Vector2(18,23),width*.34,GOLD,18,HORIZONTAL_ALIGNMENT_LEFT)
	_text(_phase(),left+Vector2(width*.35,23),width*.37,MINT,17)
	var poise := "Poise  %d" % f.poise if f and f.gear>=0 else "Free practice"
	_text(poise,left+Vector2(width*.74-18,23),width*.26,PAPER,16,HORIZONTAL_ALIGNMENT_RIGHT)
	_text(keys,left+Vector2(12,49),width-24,PAPER,17)
	_text(_instructions(),left+Vector2(12,72),width-24,MINT,16)
	var lens:Camera3D = host.room.orbit.lens
	# Keep the brackets outside the straw rings and the sparring partner.
	# Their separation follows the projected target, independent of zoom.
	if f and f.subject!=Fighter.FREE_AIM and lens.is_position_in_frustum(f.target):
		var lock := lens.unproject_position(f.target)
		var edge := lens.unproject_position(f.target+lens.global_basis.x*Field.Yard.POST_RADIUS)
		var radius := clampf(edge.distance_to(lock)+LOCK_MARGIN,LOCK_MIN,LOCK_MAX)
		var guard:bool = f.subject==Field.TIDE and host.field.rival.guarded()
		for side:float in [-1.,1.]:
			var tip := lock+Vector2.RIGHT*radius*side
			var end := tip+Vector2.RIGHT*BRACKET.x*side
			var line := PackedVector2Array([end+Vector2.UP*BRACKET.y,tip,end+Vector2.DOWN*BRACKET.y])
			draw_polyline(line,INK,6.,true)
			draw_polyline(line,MINT if guard else GOLD,3.,true)
	if f and f.gear in [Fighter.BOW,Fighter.STAFF] and f.focused() and not lens.is_position_behind(f.target):
		var centre := lens.unproject_position(f.target)
		var charged := f.state==Fighter.State.HELD
		var hue := MINT if charged else PAPER
		var radius := 9. if charged else 12.
		draw_arc(centre,radius,0.,TAU,32,INK,4.,true)
		draw_arc(centre,radius,0.,TAU,32,hue,2.,true)
		draw_circle(centre,2.35,hue)
		for i in 4:
			var dir := Vector2.from_angle(i*PI*.5)
			draw_line(centre+dir*(radius-2.),centre+dir*(radius+5.),hue,2.,true)
	if remaining>0. and not lens.is_position_behind(point):
		var rise := 0. if Settings.reduced_motion else 30.*remaining/CONTACT_TIME
		var centre := lens.unproject_position(point)+Vector2(-70,rise-57.)
		var fade := smoothstep(0.,.22,remaining)
		draw_string_outline(get_theme_default_font(),centre,note,HORIZONTAL_ALIGNMENT_CENTER,140,23,7,Color(INK,fade))
		_text(note,centre,140,Color(tint,fade),23)
