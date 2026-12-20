extends Node3D
const Score:=preload("res://score.gd")
const Puppet:=preload("res://performer.gd")
const Kit:=preload("res://room_3d/kit.gd")
const Court:=preload("res://court.gd")
@onready var score:Score=$Technique
var kit:=Kit.new()
var actors:Array[Puppet]=[]
var stage:Court
const Sparring:=preload("res://sparring.gd")
var duel:Sparring
const Flourish:=preload("res://flourish.gd")
var fx:Flourish
var args:=OS.get_cmdline_user_args()
var directory:=OS.get_environment("STARFALL_REVIEW")
const Overlay:=preload("res://overlay.gd")
const SCREEN:=Vector2(1600.,900.)
const RATES:=[1.,.5,.25]
const REST:=[17.,0.,14.]
const FREEZE:=[-1.,144.,59.]
const FINISH:=[164.,206.,139.]
const STOWED:=0.
const IN_HAND:=52.
const SONG_LENGTH:=612
const SONG_STEP:=[0,180,450]
const RATE:=48000
const BUS:="Review"
const THRESHOLD:=.44
const DEAD_ZONE:=.18
const AUDIO_DRAIN_MSEC:=160
var drain_started:=-1
const CARRY_PREF:="user://bow_carry.cfg"
var left_held:=false
var guard_pressed:=false
var shield_tracks:Array[AudioStreamWAV]=[]
var item_track:AudioStreamWAV
var loop_steps:=3
var cut_tracks:Array[AudioStreamWAV]=[]
var pair_mode:=false
var overlay:Overlay
var player:AudioStreamPlayer
var sustain:AudioStreamPlayer
var sustain_volume:=0.
var bow_side:=false
var tracks:Array[AudioStreamWAV]=[]
var bus_index:=-1
var clip:=0
var frame:=0.
var angle:=0
var speed_slot:=0
var reel:=true
var stopped:=false
var using_pad:=false
var practice:=false
var holding:=false
var firing:=false
var frozen:=false
var unclip:=0
var editing:=false
var drag:=false
var scrub:=false
var muted:=false
var active:=true
var device:=0
var trigger:=false
var movie:=false
var movie_mode:=0
var tick:=0
var demo_speed:=1.
var testing:=false
var cues:=[]
var busy:=false
var observed:=0
var playing_frames:=0
var drill_frames:=0
var idle_clock:=0.
var ease_idle:=0.

func _ready() -> void:
	get_window().title="Starfall    /    Attack studio 3    /    Cinderbell"
	for k in 3:
		actors.append(Puppet.new(kit,self,score,k))
	var use_box:bool="--box" in args
	if args.is_empty() or args[0] in ["--shield","--sword","--bow","--staff","--practice"]:
		use_box=_preference()
	actors[Score.BOW].item_box=use_box
	if "--audit-angle" in args:
		_angles()
		return
	if "--audit" in args:
		for a in actors:
			for steps in ([3,2,1] if a.kind==0 else [3]):
				a.strikes=steps
				preload("res://sweep.gd").new().inspect(a)
		get_tree().quit()
		return
	if "--probe" in args:
		probe()
		get_tree().quit()
		return
	stage=Court.new()
	add_child(stage)
	fx=Flourish.new()
	add_child(fx)
	fx.setup(stage,actors)
	duel=Sparring.new(actors[0],kit,self,score,stage)
	if "--check-guard" in args:
		duel.probe()
		get_tree().quit()
		return
	var layer:=CanvasLayer.new()
	add_child(layer)
	overlay=Overlay.new()
	layer.add_child(overlay)
	if "--stills" in args or "--storyboard" in args:
		overlay.film=true
		overlay.visible="--storyboard" in args
		set_process(false)
		set_process_input(false)
		stills()
		return
	if "--film" in args:
		set_process_input(false)
		movie=true
		movie_mode=int(args[args.find("--film")+1])
		pair_mode=movie_mode==4 or movie_mode==5
		actors[1].item_box=movie_mode==5 if pair_mode else "--back" not in args
		overlay.film=true
		demo_speed=.5 if movie_mode==1 else 1.
		overlay.visible=movie_mode<2 or pair_mode or movie_mode in [7,8]
		_redraw()
		return
	testing="--verify" in args
	_sound()
	if "--ui-check" in args:
		_live_test()
		return
	_redraw()
	if testing:
		set_process(false)
		call_deferred("_verify")
		return
	if "--shield" in args:
		duel.mode=Sparring.ATTACK
		reel=false
		clip=Score.SWORD
		_redraw()
	if "--sword" in args:
		reel=false
		clip=Score.SWORD
		_redraw()
	if "--bow" in args:
		reel=false
		clip=Score.BOW
		_redraw()
	if "--staff" in args:
		reel=false
		clip=Score.STAFF
		_redraw()
	if "--practice" in args:
		_try()
	if "--smoke" in args:
		busy=true
		print("STUDIO start  ",DisplayServer.get_name())
	else:
		get_tree().auto_accept_quit=false
		get_window().close_requested.connect(_finish)
		get_window().focus_exited.connect(_focus.bind(false))
		get_window().focus_entered.connect(_focus.bind(true))
	if is_processing():_sync()

func _finish() -> void:
	if drain_started>=0:return
	drain_started=Time.get_ticks_msec()
	active=false
	set_process_input(false)
	player.stop()
	sustain.stop()
	player.stream=null
	sustain.stream=null

func _exit_tree() -> void:
	if player!=null and is_instance_valid(player):
		player.stop()
		player.stream=null
	if is_instance_valid(sustain):
		sustain.stop()
		sustain.stream=null

func _focus(value:bool) -> void:
	if drain_started>=0:return
	active=value
	if not active:
		holding=false
		trigger=false
		left_held=false
		guard_pressed=false
		sustain_volume=0.
		if sustain:sustain.stop()
		drag=false
		scrub=false
	_sync()

func _sound() -> void:
	bus_index=AudioServer.get_bus_index(BUS)
	if bus_index<0:
		AudioServer.add_bus()
		bus_index=AudioServer.bus_count-1
		AudioServer.set_bus_name(bus_index,BUS)
		AudioServer.set_bus_send(bus_index,&"Master")
	player=AudioStreamPlayer.new()
	player.bus=BUS
	add_child(player)
	for k in 3:
		var sound:=AudioStreamWAV.new()
		sound.format=AudioStreamWAV.FORMAT_16_BITS
		sound.stereo=true
		sound.mix_rate=RATE
		sound.data=FileAccess.get_file_as_bytes("res://sound/"+Score.NAMES[k]+".pcm")
		tracks.append(sound)
	for path in [Score.CUT_NAMES[0],Score.CUT_NAMES[1]]:
		var sound:=AudioStreamWAV.new()
		sound.format=AudioStreamWAV.FORMAT_16_BITS
		sound.stereo=true
		sound.mix_rate=RATE
		sound.data=FileAccess.get_file_as_bytes("res://sound/"+path+".pcm")
		cut_tracks.append(sound)
	cut_tracks.append(tracks[0])
	for i in 3:
		var sound:=AudioStreamWAV.new()
		sound.format=AudioStreamWAV.FORMAT_16_BITS
		sound.stereo=true
		sound.mix_rate=RATE
		sound.data=FileAccess.get_file_as_bytes("res://sound/parry_"+str(i+1)+".pcm")
		shield_tracks.append(sound)
	item_track=AudioStreamWAV.new()
	item_track.format=AudioStreamWAV.FORMAT_16_BITS
	item_track.stereo=true
	item_track.mix_rate=RATE
	item_track.data=FileAccess.get_file_as_bytes("res://sound/willow_call.pcm")
	var drone:=AudioStreamWAV.new()
	drone.format=AudioStreamWAV.FORMAT_16_BITS
	drone.stereo=true
	drone.mix_rate=RATE
	drone.data=FileAccess.get_file_as_bytes("res://sound/hold.pcm")
	drone.loop_mode=AudioStreamWAV.LOOP_FORWARD
	drone.loop_end=drone.data.size()>>2
	sustain=AudioStreamPlayer.new()
	sustain.stream=drone
	sustain.bus=BUS
	sustain.volume_db=-80.
	add_child(sustain)

func _hum(dt:float) -> void:
	var on:=active and frozen and practice and clip==Score.STAFF
	sustain_volume=move_toward(sustain_volume,1. if on else 0.,(8. if on else 6.)*dt)
	if sustain_volume>0.:
		sustain.volume_db=linear_to_db(sustain_volume)
		if not sustain.playing:sustain.play()
	elif sustain.playing:
		sustain.stop()

func _silent() -> bool:
	return stopped or frozen or scrub or not active or (practice and not firing and unclip==0)

func _length() -> float:
	return Score.duration(clip,actors[0].strikes)

func _has_next() -> bool:
	var steps:=actors[0].strikes
	return clip==0 and practice and firing and steps<3 and frame<=Score.JOIN[steps-1]

func _select_chain(count:int) -> void:
	if clip!=0 or practice:return
	reel=false
	loop_steps=clampi(count,1,3)
	_reset()
	_redraw()

func _change_kit(next:int) -> void:
	if clip!=Score.SWORD or (practice and firing):return
	duel.mode=posmod(next,Sparring.BUTTONS.size())
	reel=false
	_default_camera()
	_reset()
	_redraw()

func _guard(down:bool) -> void:
	if not down:
		guard_pressed=false
		return
	if not practice or clip!=Score.SWORD or duel.mode==0 or firing:return
	if duel.mode==Sparring.DEFEND:
		# A single guard input requests a choreographed return drill.
		actors[0].strikes=3
		firing=true
		_sync()
	else:
		guard_pressed=true

func _alternate() -> void:
	if clip==0:_select_chain(1+loop_steps%3)
	elif clip==1:_carry(not actors[1].item_box)

func _sync() -> void:
	if tracks.is_empty():return
	player.stop()
	player.stream=item_track if clip==Score.BOW and actors[Score.BOW].item_box else tracks[clip]
	if clip==0:
		# Play the shared take through each input window. A shorter version
		# needs a different tail only once the last link is closed.
		var steps:=actors[0].strikes
		var bank:=shield_tracks if duel.mode>=Sparring.ATTACK else cut_tracks
		player.stream=bank[2] if _has_next() else bank[steps-1]
	player.pitch_scale=RATES[speed_slot]
	if not _silent() and is_processing() and DisplayServer.get_name()!="headless":
		player.play(frame/Score.FPS)

func _film_frame() -> void:
	if movie_mode==7:
		# Drive practice with the same press and release events as a player.
		# The main reel is a precise take. This one shows the branches.
		var t:=tick
		var total:=1
		while total<3 and t>=Score.CUT_LENGTH[total-1]:
			t-=int(Score.CUT_LENGTH[total-1])
			total+=1
		if t==0:
			clip=0
			practice=true
			reel=false
			_reset()
		if t>int(REST[0]):_advance(1.)
		for i in total:
			if t==[17,44,80][i]:
				_fire(true)
				_fire(false)
		overlay.demo_steps=total
		overlay.demo_frame=t
		angle=0
		_redraw()
		tick+=1
		return
	if pair_mode:
		clip=Score.BOW
		demo_speed=1. if tick<270 else .5
		frame=tick if tick<270 else (tick-270)*.5
		angle=5
		_redraw()
		tick+=1
		return
	if movie_mode==8:
		var take:=mini(tick/180,3)
		clip=Score.SWORD
		duel.mode=[1,2,3,3][take]
		demo_speed=.5 if take==3 else 1.
		angle=[1,0,0,1][take]
		frame=(tick-180*take)*demo_speed
		_redraw()
		tick+=1
		return
	if movie_mode==6:
		clip=Score.SWORD
		var n:=int(Score.LENGTH[0])
		frame=tick if tick<n else ((tick-n) if tick<2*n else (tick-2*n)*.5)
		angle=0 if tick<n else (3 if tick<2*n else 5)
		_redraw()
		tick+=1
		return
	if movie_mode==3:
		# Dedicated cast reel. Stage, over-shoulder and a close half-time replay.
		clip=Score.STAFF
		if tick<162:
			frame=tick
			angle=0
		elif tick<324:
			frame=tick-162
			angle=2
		else:
			frame=(tick-324)*.5
			angle=3 if frame<74. else 0
		_redraw()
		tick+=1
		return
	var n:float=fposmod(tick*demo_speed,SONG_LENGTH)
	clip=2 if n>=SONG_STEP[2] else (1 if n>=SONG_STEP[1] else 0)
	frame=n-SONG_STEP[clip]
	angle=1 if movie_mode==1 else (2 if movie_mode==2 else 0)
	_redraw()
	tick+=1

func _process(delta:float) -> void:
	if movie:
		_film_frame()
		return
	if drain_started>=0:
		# The audio driver runs in real time even during fixed-FPS review tests.
		if Time.get_ticks_msec()-drain_started<AUDIO_DRAIN_MSEC:return
		var expected:=1 if "--shield" in args else 7
		var ok:=not busy or (observed==expected and playing_frames>420)
		if busy and "--shield" in args:
			ok=ok and drill_frames==620
			print("Frames with both partners and shield track   ",drill_frames)
		if busy:print("PASS live playback" if ok else "FAIL live playback","   weapons=",observed,"   frames with audio=",playing_frames)
		get_tree().quit(0 if ok else 9)
		return
	if not active or testing or tracks.is_empty():return
	var dt:=minf(delta,.08)
	if using_pad:
		var stick:=Vector2(Input.get_joy_axis(device,JOY_AXIS_RIGHT_X),Input.get_joy_axis(device,JOY_AXIS_RIGHT_Y))
		if stick.length()>DEAD_ZONE:
			_orbit(stick.x*dt*2.7,stick.y*dt*1.45)
	_advance(dt*Score.FPS*RATES[speed_slot])
	_update_guard(dt)
	var settled:=practice and (frozen or (not firing and unclip==0))
	ease_idle=move_toward(ease_idle,1. if settled else 0.,dt*(3.5 if settled else 14.))
	if settled:idle_clock+=dt
	_hum(dt)
	if frozen and clip==Score.STAFF:fx.charge_time+=dt
	if not firing:fx.charge_time=0.
	_redraw()
	if busy:
		observed|=1<<clip
		if player.playing:playing_frames+=1
		if duel.paired and duel.mode==Sparring.ATTACK and player.stream==shield_tracks[2]:drill_frames+=1
		tick+=1
		if tick==620:_finish()

func _update_guard(dt:float) -> void:
	duel.held=move_toward(duel.held,1. if guard_pressed else 0.,dt*(5.8 if guard_pressed else 8.5))

func _advance(frames:float) -> void:
	if stopped or scrub:return
	if practice:
		if unclip!=0:
			frame+=frames
			if (unclip<0 and frame>=260.) or (unclip>0 and frame>=IN_HAND):
				frame=STOWED if unclip<0 else IN_HAND
				unclip=0
				_sync()
			return
		if not firing:return
		if frozen:
			if holding:return
			frozen=false
			_sync()
		var freeze:float=FREEZE[clip]
		if holding and frame<=freeze and frame+frames>=freeze:
			frame=freeze
			frozen=true
			_sync()
			return
		if clip==Score.SWORD:
			var steps:=actors[0].strikes
			var joining:=_has_next()
			frame+=frames
			if frame>=Score.READY[steps-1]:
				frame=REST[0]
				firing=false
				actors[0].strikes=1
				_sync()
			elif joining and not _has_next():
				_sync()
			return
		frame+=frames
		if frame>=FINISH[clip]:
			frame=IN_HAND if clip==1 else REST[clip]
			firing=false
			_sync()
		return
	frame+=frames
	if frame>=_length():
		frame-=_length()
		if reel:
			clip=(clip+1)%3
			_default_camera()
		_sync()

func _redraw() -> void:
	show_pose(clip,frame,angle)

func _info(k:int,f:float) -> String:
	if k==0 and duel.mode==Sparring.DEFEND:
		if practice and not firing:return "Call for a block drill"
		if f<33.:return "Raise shield"
		for i in actors[0].strikes:
			var age:float=f-Score.CONTACTS[0][i]
			if age>=0. and age<15.:return ["Block from the left","Block from the right","Block overhead"][i]
		return "Lower guard" if f>Score.CONTACTS[0][actors[0].strikes-1]+15 else "Brace"
	if practice and not firing and unclip==0:
		if k==0 and guard_pressed:return "Guard up"
		if k==1:
			var stored:="Item Box    /    Stored" if actors[1].item_box else "B5    /    Slung"
			return (stored if f<10. else "B1b    /    Low carry")+"     ·     Hold to aim"
		return "Tap to start" if k==0 else "Hold to charge"
	if frozen:
		return "Release to shoot" if k==1 else "Release to cast"
	return Score.phase(k,f,actors[1].item_box,actors[0].strikes)

func _default_camera() -> void:
	stage.locked=false
	stage.turn=0.
	stage.tilt=0.
	stage.zoom_factor=1.
	drag=false
	editing=false

func _reset() -> void:
	guard_pressed=false
	duel.held=0.
	actors[0].strikes=1 if practice else (3 if reel else loop_steps)
	ease_idle=0.
	idle_clock=0.
	fx.charge_time=0.
	firing=false
	unclip=0
	frozen=false
	holding=false
	scrub=false
	stopped=false
	frame=REST[clip] if practice else 0.
	_sync()

func _practice_view() -> void:
	if bow_side:
		angle=0
		bow_side=false
	if clip==Score.BOW and angle==0 and practice:
		angle=4
		bow_side=true

func _choose(k:int) -> void:
	clip=posmod(k,3)
	_practice_view()
	reel=false
	_default_camera()
	_reset()

func _try() -> void:
	practice=not practice
	_practice_view()
	reel=false
	_default_camera()
	_reset()

func _fire(down:bool) -> void:
	if clip==Score.SWORD and down and (holding or guard_pressed):return
	holding=down
	if down and _has_next():
		# One link per press. Extra taps cannot extend the final swing
		# or revive a recovery that has already started.
		actors[0].strikes+=1
		return
	if practice and holding and not firing and unclip==0:
		firing=true
		frozen=false
		_sync()

func _sling() -> void:
	if not practice or clip!=1 or firing or unclip!=0:return
	unclip=1 if frame==STOWED else -1
	frame=10. if unclip>0 else 220.
	_sync()

func _seek(to:float) -> void:
	if practice:return
	stopped=true
	frame=clampf(to,0.,_length()-.001)
	_sync()

func _orbit(dx:float,dy:float) -> void:
	if not editing:
		if angle==0 and clip==1:
			# Preserve the current camera when the user takes over the orbit.
			stage.locked=true
			stage.lock_frame=frame
		editing=true
	stage.turn=wrapf(stage.turn+dx,-PI,PI)
	stage.tilt=clampf(stage.tilt+dy,-.39,.93)

func _preference_path() -> String:
	return "user://qa_bow_pref.cfg" if "--ui-check" in args else CARRY_PREF

func _preference() -> bool:
	var config:=ConfigFile.new()
	if FileAccess.file_exists(_preference_path()) and config.load(_preference_path())==OK:
		return config.get_value("bow","carry","box")!="back"
	return true

func _carry(box:bool) -> void:
	if clip!=Score.BOW or actors[1].item_box==box:return
	if practice and (unclip!=0 or firing or holding):return
	actors[1].item_box=box
	if not testing and (args.is_empty() or args[0] in ["--shield","--sword","--bow","--staff","--practice","--ui-check"]):
		var config:=ConfigFile.new()
		config.set_value("bow","carry","box" if box else "back")
		if config.save(_preference_path())!=OK:push_warning("Could not remember this studio preference.")
	# In practice, keep a drawn bow in hand. In watch mode, replay the
	# selected choice from storage to show the whole transition.
	if not practice:
		reel=false
		_reset()
	_sync()
	_redraw()

func _key(key:int,down:bool) -> void:
	if key==KEY_SHIFT:
		_guard(down)
		return
	if key==KEY_SPACE:
		if practice:
			_fire(down)
		elif down:
			stopped=not stopped
			_sync()
		return
	if not down:return
	match key:
		KEY_1,KEY_2,KEY_3:_choose(key-KEY_1)
		KEY_0:
			practice=false
			duel.mode=0
			loop_steps=3
			_choose(0)
			reel=true
		KEY_TAB:_try()
		KEY_E:_sling()
		KEY_Q:_alternate()
		KEY_G:_change_kit(duel.mode+1)
		KEY_R:_reset()
		KEY_F:
			bow_side=false
			angle=(angle+1)%Overlay.VIEWS.size()
			_default_camera()
		KEY_S:
			speed_slot=(speed_slot+1)%RATES.size()
			_sync()
		KEY_V:fx.enabled=not fx.enabled
		KEY_M:
			muted=not muted
			AudioServer.set_bus_mute(bus_index,muted)
		KEY_H:overlay.visible=not overlay.visible
		KEY_LEFT,KEY_RIGHT:
			_seek(roundf(frame)+(1. if key==KEY_RIGHT else -1.))
		KEY_HOME:
			_default_camera()
			angle=0
			bow_side=false
		KEY_ESCAPE:
			if practice:_try()
			elif not overlay.visible:overlay.visible=true
			else:_finish()
		KEY_UP,KEY_DOWN:
			_zoom(-1 if key==KEY_UP else 1)
		_:return

func _zoom(dir:int) -> void:
	stage.zoom_factor=clampf(stage.zoom_factor+dir*.075,.66,1.39)

func _input(event:InputEvent) -> void:
	if movie or testing or tracks.is_empty():return
	if event is InputEventKey and not event.echo:
		using_pad=false
		_key(event.keycode,event.pressed)
	elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
		_pad(event)
	elif event is InputEventMouseButton:
		using_pad=false
		if event.button_index==MOUSE_BUTTON_WHEEL_UP and event.pressed:_zoom(-1)
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN and event.pressed:_zoom(1)
		if event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed and clip==0 and overlay.visible:
				for idx in Sparring.BUTTONS.size():
					if Overlay.loadout(idx).has_point(event.position):
						_change_kit(idx)
						return
			if event.pressed and clip==0 and overlay.visible and not practice:
				for idx in 3:
					if Overlay.combo_option(idx).has_point(event.position):
						_select_chain(idx+1)
						return
			if event.pressed and clip==1 and overlay.visible:
				for idx in 2:
					if Overlay.option(idx).has_point(event.position):
						_carry(idx==1)
						return
			if event.pressed and not practice and overlay.visible and absf(event.position.y-Overlay.SEEK_Y)<30:
				scrub=true
				_seek((event.position.x-Overlay.MARGIN)/Overlay.WIDTH*_length())
			elif practice:
				_fire(event.pressed)
			else:drag=event.pressed
			if not event.pressed:scrub=false
		if event.button_index==MOUSE_BUTTON_RIGHT:drag=event.pressed
	elif event is InputEventMouseMotion:
		if scrub:
			_seek((event.position.x-Overlay.MARGIN)/Overlay.WIDTH*_length())
		elif drag:
			_orbit(event.relative.x*.006,event.relative.y*.0047)

func _pad(event:InputEvent) -> void:
	if event is InputEventJoypadMotion:
		if event.axis==JOY_AXIS_TRIGGER_LEFT:
			if not left_held and event.axis_value>THRESHOLD:
				left_held=true
				if practice and clip==0:_guard(true)
				else:_alternate()
			elif event.axis_value<.25:
				left_held=false
				_guard(false)
		if event.axis==JOY_AXIS_TRIGGER_RIGHT:
			var down:bool=event.axis_value>(.24 if trigger and clip==0 else THRESHOLD)
			if down!=trigger:
				trigger=down
				if practice:_fire(down)
		if absf(event.axis_value)>.23:
			using_pad=true
			device=event.device
		return
	device=event.device
	using_pad=true
	var controls:Dictionary={JOY_BUTTON_A:KEY_SPACE,JOY_BUTTON_B:KEY_ESCAPE,JOY_BUTTON_X:KEY_F,JOY_BUTTON_Y:KEY_S,JOY_BUTTON_START:KEY_TAB,JOY_BUTTON_RIGHT_STICK:KEY_HOME,JOY_BUTTON_LEFT_STICK:KEY_M,JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT,JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN,JOY_BUTTON_BACK:KEY_G if clip==0 else (KEY_E if practice and clip==1 else KEY_V)}
	if event.pressed and event.button_index in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
		_choose(clip+(1 if event.button_index==JOY_BUTTON_RIGHT_SHOULDER else -1))
	elif controls.has(event.button_index):
		_key(controls[event.button_index],event.pressed)

func show_pose(k:int,f:float,v:int) -> void:
	for i in 3:
		actors[i].m.visible=k==i
	actors[k].idle_clock=idle_clock
	actors[k].resting=ease_idle
	duel.prepare(k,f)
	if k!=Score.SWORD:actors[k].pose(f)
	stage.bow_ready=k==1 and practice and bow_side
	stage.update(actors[k],f,v)
	duel.frame_view(v)
	fx.duel=duel
	fx.update(actors[k],f)
	if not overlay.visible:return
	overlay.k=k
	overlay.steps=actors[0].strikes
	overlay.equipment=duel.mode if k==0 else 0
	overlay.guarding=guard_pressed
	overlay.running=practice and firing
	overlay.can_link=_has_next()
	overlay.box=actors[1].item_box
	overlay.locked=practice and (unclip!=0 or firing or holding)
	overlay.comparison=pair_mode or (v==5 and k==Score.BOW)
	overlay.t=f
	overlay.info=_info(k,f)
	overlay.still=stopped
	overlay.pad=using_pad
	overlay.effects=fx.enabled
	overlay.menu=practice
	overlay.muted=muted
	overlay.sequence=reel
	overlay.rate=demo_speed if movie else RATES[speed_slot]
	overlay.view=v
	overlay.queue_redraw()

func stills() -> void:
	for key in args[args.find("--stills" if "--stills" in args else "--storyboard")+1].split(","):
		var s:=key.split("-")
		var v:=int(s[2]) if s.size()>2 else 0
		duel.mode=int(s[3]) if s.size()>3 else 0
		if s.size()>4:duel.held=float(s[4])
		show_pose(int(s[0]),float(s[1]),v)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var file:=directory.path_join(key+".png")
		var check:=get_viewport().get_texture().get_image().save_png(file)
		if check!=OK:
			get_tree().quit(13)
			return
		print("SAVED ",key)
	get_tree().quit()

func probe() -> void:
	for k in 3:
		var a:=actors[k]
		var maximum:=[0.,0.,0.,0.]
		var where:=[0,0,0,0]
		var last:=Vector3.ZERO
		for i in int(Score.LENGTH[k])+1:
			a.pose(i)
			var readings:=[a.reach_error,a.draw_error,a.step_error,a.tip.distance_to(last) if i>0 else 0.]
			for j in 4:
				if readings[j]>maximum[j]:
					maximum[j]=readings[j]
					where[j]=i
			last=a.tip
			if (k==0 and i in [0,36,40,45,51,57,63,67,72,75,76,81,87,97,104,108,110,111,112,113,114,115,116,117,118,119,121,124,130,140]) or (k==1 and i in [0,24,29,35,47,80,88,95,102,119,130,150,153]) or (k==2 and i in [0,34,49,74,80,90,130]):
				print(k," ",i,"   ",a.anchor.snapped(Vector3.ONE*.001),"   ",a.tip.snapped(Vector3.ONE*.001),"   ",a.nock_at.snapped(Vector3.ONE*.001),"  ",snappedf(a.reach_error,.001)," ",snappedf(a.draw_error,.001))
		print("MAX   ",maximum,"  AT ",where)
		if k==1:
			print("arrow initial ",a.arrow_tip," direction ",a.arrow_dir)

func _angles() -> void:
	for k in 3:
		var a:=actors[k]
		var m:=a.m
		var bones: Array[Node3D]=[m._arms[0],m._arms[1],m._elbows[0],m._elbows[1],a.weapon,m._boots[0],m._boots[1],m._thighs[0],m._thighs[1]]
		var prev: Array[Basis]=[]
		var peak:={}
		var max_dir:={}
		var frame_of:={}
		for i in bones.size():
			prev.append(Basis.IDENTITY)
			peak[i]=0.
			max_dir[i]=0.
			frame_of[i]=0.
		for j in int(Score.LENGTH[k])*4+1:
			a.pose(.25*j)
			for i in bones.size():
				var b:=bones[i].global_basis.orthonormalized()
				var angle:=rad_to_deg(b.get_rotation_quaternion().angle_to(prev[i].get_rotation_quaternion()))
				var dir:=rad_to_deg(b.y.angle_to(prev[i].y))
				if j>0:
					if angle>peak[i]:
						peak[i]=angle
						frame_of[i]=.25*j
					max_dir[i]=maxf(max_dir[i],dir)
					if angle>20.:
						print("FAST ",k," ",.25*j,"  ",i,"  ",snappedf(angle,.1),"   dir ",snappedf(dir,.1),"   ",b.y.snapped(Vector3.ONE*.01))
				prev[i]=b
		for i in bones.size():
			print(k,"  ",i,"  ",bones[i].name," ",snappedf(peak[i],.1), "  @ ", frame_of[i],"   axis delta ",snappedf(max_dir[i],.1))
	get_tree().quit()

func _shot_png(slug:String) -> void:
	_redraw()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img:=get_viewport().get_texture().get_image()
	if img.save_png(directory.path_join(slug+".png"))!=OK:
		printerr("Could not capture "+slug)
		get_tree().quit(1)

func _live_test() -> void:
	set_process(false)
	_key(KEY_0,true)
	await _shot_png("watch")
	_key(KEY_1,true)
	var button:=InputEventMouseButton.new()
	button.button_index=MOUSE_BUTTON_LEFT
	for idx in [0,1,2]:
		button.position=Overlay.combo_option(idx).get_center()
		button.pressed=true
		_input(button)
		button.pressed=false
		_input(button)
		if actors[0].strikes!=idx+1 or _length()!=Score.CUT_LENGTH[idx]:
			printerr("FAIL selecting a sword sequence")
			get_tree().quit(5)
			return
		_advance([40.,67.,117.][idx])
		await _shot_png("chain"+str(idx+1))
		# Drag halfway through the selected cut, including the shorter watch loops.
		button.position=Vector2(Overlay.MARGIN+5.,Overlay.SEEK_Y)
		button.pressed=true
		_input(button)
		var slide:=InputEventMouseMotion.new()
		slide.position=Vector2(Overlay.MARGIN+Overlay.WIDTH*.5,Overlay.SEEK_Y)
		_input(slide)
		button.position=slide.position
		button.pressed=false
		_input(button)
		if scrub or not stopped or not is_equal_approx(frame,_length()*.5):
			printerr("FAIL sword timeline follows selected sequence")
			get_tree().quit(5)
			return
	_key(KEY_TAB,true)
	_key(KEY_SPACE,true)
	_key(KEY_SPACE,false)
	_advance(22.)
	await _shot_png("practice-first")
	button.position=Vector2(900,500)
	button.pressed=true
	_input(button)
	button.pressed=false
	_input(button)
	_advance(28.)
	await _shot_png("practice-second")
	var tap:=InputEventJoypadMotion.new()
	tap.axis=JOY_AXIS_TRIGGER_RIGHT
	tap.axis_value=.85
	_input(tap)
	tap.axis_value=.33
	_input(tap)
	tap.axis_value=.7
	_input(tap)
	tap.axis_value=0.
	_input(tap)
	_advance(50.)
	await _shot_png("practice-final")
	if actors[0].strikes!=3 or fx.impact_position!=fx.blade_hits[2]:
		printerr("FAIL keyboard, click and RT chain")
		get_tree().quit(5)
		return
	_advance(60.)
	await _shot_png("practice-reset")
	_key(KEY_TAB,true)
	for idx in [1,2,3]:
		button.position=Overlay.loadout(idx).get_center()
		button.pressed=true
		_input(button)
		button.pressed=false
		_input(button)
		_advance(108. if idx==1 else 117.)
		await _shot_png("guard-setup"+str(idx))
		if duel.mode!=idx or actors[0].guard.root.visible!=true or duel.partner.m.visible!=(idx>=2):
			printerr("FAIL shield setup button")
			get_tree().quit(6)
			return
	_key(KEY_TAB,true)
	tap.axis=JOY_AXIS_TRIGGER_LEFT
	tap.axis_value=.91
	_input(tap)
	_advance(100.)
	await _shot_png("parry-drill")
	if not firing or duel.blocker!=actors[0] or fx.impact_position.distance_to(duel.contact(2))>.001:
		printerr("FAIL block drill")
		get_tree().quit(7)
		return
	tap.axis_value=0.
	_input(tap)
	_advance(55.)
	_key(KEY_TAB,true)
	_key(KEY_2,true)
	var click:=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	for option_idx in [1,0,1]:
		click.position=Overlay.option(option_idx).get_center()
		click.pressed=true
		_input(click)
		click.pressed=false
		_input(click)
		if _preference()!=bool(option_idx) or actors[1].item_box!=bool(option_idx):
			printerr("FAIL saved UI carry")
			get_tree().quit(4)
			return
	_seek(31.)
	await _shot_png("box-watch")
	_key(KEY_TAB,true)
	_key(KEY_SPACE,true)
	_advance(31.)
	await _shot_png("call-in")
	_advance(115.)
	await _shot_png("hands")
	_key(KEY_SPACE,false)
	_advance(14.)
	await _shot_png("hands2")
	_key(KEY_3,true)
	var pressed:=InputEventJoypadMotion.new()
	pressed.axis=JOY_AXIS_TRIGGER_RIGHT
	pressed.axis_value=.8
	_input(pressed)
	_advance(59.)
	_hum(.2)
	if not frozen or not sustain.playing:
		printerr("FAIL held charge sound")
		get_tree().quit(4)
		return
	await _shot_png("caster")
	pressed.axis_value=.0
	_input(pressed)
	_advance(21.)
	_hum(.2)
	if frozen or sustain.playing:
		printerr("FAIL held charge release")
		get_tree().quit(4)
		return
	await _shot_png("caster2")
	_key(KEY_TAB,true)
	_key(KEY_0,true)
	_key(KEY_S,true)
	_key(KEY_F,true)
	_seek(53.)
	await _shot_png("wait")
	print("PASS grip and input captures")
	get_tree().quit()

func _verify() -> void:
	var code:int=preload("res://qa.gd").new().test(self)
	get_tree().quit(code)
