extends Control
## Local guidance floats above the outdoor HUD. It never takes GUI focus.
const Field := preload("res://room_3d/combat_field.gd")
const Fighter := Field.Fighter
const Sites := Field.Sites
const Goods := Field.Wildlife.Goods
const Score := Field.Score
const Mode := Field.Mode
const PAPER := Color("fff1cf")
const GOLD := Color("ffcf78")
const MINT := Color("90e4d0")
const ROSE := Color("ff968c")
const INK := Color("19132af1")
const CARD := Vector2(750,84)
const INSET := 14.
const CONTACT_TIME := .82
const LOCK_MIN := 23.
const LOCK_MAX := 56.
const LOCK_MARGIN := 5.
const POISE_BAR := Vector2(80,6)
const POISE_INSET := 183.
const LOW_POISE := .34
const BRACKET := Vector2(8.,10.)
const Legend := preload("res://room_3d/armoury/legend.gd")
const Book := Legend.Book
var legend := Legend.new()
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
	add_child(legend)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.bg_color = INK
	panel.set_corner_radius_all(15)
	panel.border_color = Color("b98856")
	panel.set_border_width_all(1)
	hide()
	visibility_changed.connect(_notice_area)

func _notice_area() -> void:
	host.room.hud.reserve_notice(CARD.y+INSET*2. if is_visible_in_tree() else 0.)

func inventory_line() -> String:
	if host.has_starter() and (not f or f.gear in [Fighter.NONE,Fighter.SWORD]):
		return "Cinderbell is yours   ·   Bow, staff and shield on loan"
	if host.room.depths.local()>=0:
		return "Field kit   ·   Yours to use until you leave the trails."
	var site := Sites.zone(host.room.actor.position)
	if site!=Sites.NONE:
		var equipment := _gear(f) if f and f.gear>=0 else "Free field kit"
		return equipment+"   ·   Return it automatically when you leave "+Sites.TITLES[site]+"."
	var loaner := "Free yard loaners" if not f or f.gear<0 else _gear(f)
	return loaner+"   ·   On loan at North Bridge. No space or coins needed."

func _gear(who:Fighter) -> String:
	if who.variant>0:
		return Book.title(who.gear,who.variant)+(" + shield" if who.gear==Fighter.SWORD and who.shield else "")
	match who.gear:
		Fighter.SWORD: return "Cinderbell"+(" + shield" if who.shield else " sword")
		Fighter.BOW: return "Willowbank   ·   "+("Item Box" if who.item_box else "Back sling")
		Fighter.STAFF: return "Nightfall staff"
		_: return "Draw Cinderbell or borrow a kit" if host.has_starter() else "Choose a free loaner"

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
	legend.display(f,pad,host.chord.expanded,delta,118.)
	remaining = maxf(0.,remaining-delta)
	queue_redraw()

func _field_tip(site:int,inside:bool) -> String:
	var wildlife:Field.Wildlife = host.field.wildlife
	var group := wildlife.groups[site]
	if wildlife.nearest_haul(site,host.room.actor.position):
		return ("X" if pad else "F")+"   Pack whole Bellhorn   ·   Sell or butcher at the Guild"
	if wildlife.find_drop(site,host.room.actor.position):
		var item:String = Goods.ITEMS[Sites.MATERIAL[Sites.KIND[site]]].name
		return ("X" if pad else "F")+"   Pick up "+item+"   ·   Stores in your Item Box"
	if group.living()==0:
		return "This clearing is quiet. Leave for a few hours to let the group return."
	if not inside:
		return "Watch from here. The herd guards the ring of gold flowers." if Sites.KIND[site]==Sites.GLADE else "Goblins defend the camp beyond the orange stones. Follow the dirt path back to the stone road."
	if not f or f.gear<0:
		if Sites.KIND[site]==Sites.GLADE and not group.disturbed(wildlife.now):
			return "Watch for Moonbells after grazing. Give the golden nest space and leave the herd unharmed."
		return "Step out of the red arc before a strike. Leave the marked ground to get clear."
	return _instructions(false)

func _instructions(yard:=true) -> String:
	var reset := "X" if pad else "F"
	var stow := "L3" if pad else "C"
	var actor = host.room
	if actor.ride.index>=0 and actor.ride.nearby(actor)==actor.ride.index:
		reset = "Recall first, then "+reset
	var tail := "     "+reset+"  Reset" if yard else ""
	var rt := "RT" if pad else "LMB"
	var lt := "LT" if pad else "RMB"
	if not f or f.gear<0:
		return "Try the targets or step into the ring on the left.   "+reset+"   Reset"
	if f.gear==Fighter.SWORD:
		var guard := lt+"  Hold guard" if f.shield else ("Up" if pad else "1")+"  Add shield"
		return "%s  Tap up to 3 times     %s     %s  Stow" % [rt,guard,stow]+tail
	var verb := "Cast" if f.gear==Fighter.STAFF else "Shoot"
	if f.state==Fighter.State.STORED:
		return rt+"  Draw bow     "+stow+"  Return bow"+tail
	return "%s  Aim     Hold %s, release to %s     %s  Cancel / stow" % [lt,rt,verb.to_lower(),stow]+tail

func _target_label() -> String:
	if Field.Map.is_foe(f.subject):
		return host.room.depths.name_of(f.subject)
	if Sites.wild(f.subject):
		return Sites.SPECIES[Sites.KIND[Sites.home(f.subject)]]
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
	# Only present at a training yard, in a habitat or underground.
	# The lower edge belongs to directions, needs and interactions.
	var left := Vector2((size.x-width)*.5,INSET)
	draw_style_box(panel,Rect2(left,Vector2(width,CARD.y)))
	var first := _gear(f) if f else "Choose a free loaner"
	var keys := "Up  Sword / Shield      Right  Bow / Carry      Down  Staff" if pad else "1  Sword / Shield      2  Bow / Carry      3  Staff"
	var site := Sites.zone(host.room.actor.position)
	var phase := _phase()
	var tone := MINT
	var caption := ""
	var poise := "Poise  %d" % f.poise if f and f.gear>=0 else "Free practice"
	var key:int = host.room.depths.local()
	var action:String = host.room.depths.prompt(host.room,host.room.story)
	if key>=0:
		var stage = host.room.depths.active.get(key)
		first = _gear(f) if f and f.gear>=0 else "Choose a field kit"
		poise = "Poise  %d"%f.poise if f else "Poise"
		caption = _instructions(false) if f and f.gear>=0 else "Choose a weapon before entering either side gallery."
		phase = "Safe landing"
		if stage:
			var local:Vector2 = Field.Map.feet(host.room.actor.position)-stage.map.centre
			var i:int = stage.map.zone(local)
			var count:int = host.room.depths.book.lit(key)
			phase = "Bells   %d / 2"%(int(count & 1)+int((count>>1)&1)) if count!=Field.Map.SEALS else "Gate open"
			if not host.room.depths.book.at_front(key):
				phase = "Vault clear"
				caption = "Up arrows return to daylight. Down arrows lead deeper."
			elif i>=0 and stage.enemies[i].hp:
				phase = stage.name_of(i)+"   ·   %d HP"%stage.enemies[i].hp
				tone = ROSE
				if not f or f.gear<0:
					caption = "Choose a weapon or step back into the passage."
				# Only the lesser sentries coach new arrivals. The vault keeper
				# signals a strike through its stance, sound and the stone itself.
				if i!=Field.Map.GUARD and stage.enemies[i].mode==Field.Wildlife.Roamer.Mode.WINDUP:
					keys = "Sidestep or face the strike with your shield"
				elif f and (f.guarded() or f.state!=Fighter.State.REST):
					keys = _phase()
			elif f and f.poise<=0.:
				phase = "Catch your breath"
				tone = ROSE
	elif site!=Sites.NONE:
		var wildlife:Field.Wildlife = host.field.wildlife
		var group := wildlife.groups[site]
		var inside := Sites.within(site,host.room.actor.position)
		var activity := "Safe verge"
		if inside:
			if not group.living():
				activity = "Quiet"
			elif group.disturbed(wildlife.now):
				activity = "On alert"
				tone = ROSE
			elif Sites.KIND[site]==Sites.CAMP:
				activity = "Guarded"
				tone = ROSE
			elif (Sites.HEART+Sites.OFFSET[site]).distance_to(Vector2(host.room.actor.position.x,host.room.actor.position.z))<=Sites.NEST:
				activity = "Leave the nest"
				tone = ROSE
			else:
				activity = "Grazing ground"
		first = _gear(f) if f and f.gear>=0 else "Choose a free field kit"
		phase = activity
		if f:
			poise = "Poise  %d" % f.poise
			if f.poise<=0. or f.guarded() or (f.gear>=0 and f.state!=Fighter.State.REST):
				phase = _phase() if f.gear>=0 else "Rest by the trail"
				if f.guarded():
					tone = MINT
		caption = _field_tip(site,inside)
		var toll:int = host.room.depths.counts[site]
		if not inside and toll>0 and not action:
			caption = Field.Map.TITLES[site]+" is open. Look for the crystal arch." if toll>=Field.Map.TOLL else "A chime below   ·   %d / %d fallen here"%[toll,Field.Map.TOLL]
	else:
		caption = _instructions()
	if action:
		keys = ("A" if pad else "E")+"     "+action
		caption = "Use the lift on foot. Your horse will wait in its whistle." if key<0 else "View   Floor plan" if pad else "M   Floor plan"
	if f and f.gear>=0 and not action:
		if f.arts and f.arts.busy:
			phase = Book.TITLES[f.arts.action]
		if f.variant<=0:
			keys += "      LB + Right  Designs" if pad else "      [   ]  Designs"
	_text(first,left+Vector2(18,23),width*.34,GOLD,18,HORIZONTAL_ALIGNMENT_LEFT)
	_text(phase,left+Vector2(width*.35,23),width*.37,tone,17)
	var energy := PAPER
	if f and (site!=Sites.NONE or key>=0):
		var ratio := clampf(f.poise/Fighter.STAMINA,0.,1.)
		energy = ROSE if ratio<=LOW_POISE else MINT
		var bar := Rect2(left+Vector2(width-POISE_INSET,14),POISE_BAR)
		draw_rect(bar,Color("59455f"))
		bar.size.x *= ratio
		draw_rect(bar,energy)
	_text(poise,left+Vector2(width*.74-18,23),width*.26,energy,16,HORIZONTAL_ALIGNMENT_RIGHT)
	_text(keys,left+Vector2(12,49),width-24,GOLD if action else PAPER,19 if action else 17)
	_text(caption,left+Vector2(12,72),width-24,MINT,16)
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
