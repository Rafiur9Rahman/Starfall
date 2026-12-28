extends Node
## Real-time mixer check. Use a temporary APPDATA and --max-fps 60.
const SCENE := preload("res://room_3d/room.tscn")
const MODEL := preload("res://room_3d/oracle_model.gd")
const INN := preload("res://room_3d/lodge_set.gd")
const SOUND := preload("res://room_3d/town_audio.gd")
const WOOD := Vector3(4,0,2)
const RUG := Vector3(0,0,4.45)
const MARKET := Vector3(7,0,0)
const PAVING := Vector3(5,0,0)
const GRASS := Vector3(-104,0,1)
const BRIDGE := Vector3(22.5,0,31)
const Road := SOUND.Road
const SAMPLE_SECONDS := 2.0
var room
var mix: SOUND
var failures := 0
var contacts := 0
var record := AudioEffectRecord.new()
var master := AudioServer.get_bus_index(&"Master")

func _check(ok: bool, label: String) -> void:
	if ok:
		print("PASS ",label)
	else:
		failures += 1
		push_error(label)

func _ready() -> void:
	room = SCENE.instantiate()
	add_child(room)
	room.save_path = ""
	room.set_physics_process(false)
	room.orbit.set_process(false)
	mix = room.town.sound
	mix.enabled = true
	room.town.wildlife.birds.enabled = true
	mix.music.enabled = "--music" in OS.get_cmdline_user_args()
	if mix.music.enabled:
		await _music_route()
		get_tree().quit(int(failures>0))
		return
	if "--branches" in OS.get_cmdline_user_args():
		await _branches()
		get_tree().quit(int(failures>0))
		return
	if "--town-life" in OS.get_cmdline_user_args():
		await _town_life()
		get_tree().quit(int(failures>0))
		return
	if "--interactions" in OS.get_cmdline_user_args():
		await _interactions()
		get_tree().quit(int(failures>0))
		return
	room.model.landed.connect(func(_boot,_speed): contacts+=1)
	_check(mix.surface(room.guild.ORIGIN+room.guild.ENTRY,false)=="rug","guild runner")
	_check(mix.surface(room.guild.ORIGIN+Vector3(-3,0,2),false)=="wood","guild planks")
	for bedroom in room.lodge.house.rooms:
		var center: Vector3 = bedroom.to_global(Vector3(-1.76,0,-.14))
		_check(mix.surface(center,false)=="rug","rotated bedroom rug")
	_check(mix.surface(Vector3(INN.STAIR_X,INN.RISE*.5,0),false)=="wood","wooden stairs")
	_check(mix.surface(Vector3(58,0,90),true)=="wood","tea terrace")
	_check(mix.surface(Vector3(36,0,-66),true)=="stone","Northern Road")
	_check(mix.surface(BRIDGE,true)=="stone" and mix._water(Vector2(BRIDGE.x,BRIDGE.z))==1.0,"stone bridge over river")
	var span := Road.MOUTH.lerp(Road.LANDING,.5)
	_check(mix.surface(Road.ground(span),true)=="stone" and mix._water(span)==1.,"new span above water")
	_check(mix.surface(Road.ground(Road.GATE),true)=="stone" and mix.surface(Road.ground(Road.BANK),true)=="stone"
			and mix.surface(Road.ground(Road.COURT),true)=="stone" and mix.surface(Road.ground(Road.GATE+Vector2.LEFT*9),true)=="grass",
			"paved through Sheep Gate and Quiet Bank, grass beyond the shoulder")
	_check(mix.music._area(Road.BANK,true)=="wild" and mix.music._area(Road.COURT,true)=="town","pasture and village music zones")
	const Coast := SOUND.Layout.Region
	const FIRST_TREE := Vector2(48,-113)
	var shore := Road.POOL+Vector2.RIGHT*(Road.POOL_SIZE.x*.5+1.)
	var bench:Vector2 = room.town.valley.REST
	_check(mix._water(shore)==1. and mix._water(Road.BANK)>mix._water(bench) and mix._water(bench)>.2
			and mix._water(Road.CART)==0.,"bank between pond and bench, cart beyond earshot")
	_check(mix._canopy(FIRST_TREE+Vector2.LEFT*2.)>.99,"trees on the north shore")
	_check(mix._water(Coast.HIGHWAYS[Coast.SEA_START][3])>.0 and mix._water(Coast.HIGHWAYS[Coast.SEA_START+1][2])>.0
			and mix._water(Coast.DRIFT)==0. and mix._water(Coast.CAIRN)==0.,"sea on the two lamp roads, quiet squares inland")
	_check(mix._water(Vector2(MARKET.x,MARKET.z))<.05 and mix._water(Vector2(0,21))>.95,"river follows bank")
	_check(mix._canopy(Vector2(GRASS.x,GRASS.z))>.8,"trees audible in orchard")
	for layer in mix.beds.values():
		_check(layer.bus==&"Ambience" and layer.stream.loop_end>0 and layer.stream.stereo,
				"stereo loop "+layer.name)
	for material in SOUND.STEPS:
		var steps: AudioStreamRandomizer = SOUND.STEPS[material]
		_check(steps.streams_count==6 and steps.playback_mode==AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS,
				"six contacts without repeats on "+material)
		for index in steps.streams_count:
			var step: AudioStreamWAV = steps.get_stream(index)
			if not step or step.stereo or step.get_length()<=0 or step.loop_mode!=AudioStreamWAV.LOOP_DISABLED:
				_check(false,"bad footstep "+material+" "+str(index))
	await _guest_steps()
	var slot := AudioServer.get_bus_effect_count(master)
	record.format = AudioStreamWAV.FORMAT_16_BITS
	AudioServer.add_bus_effect(master,record)
	await get_tree().create_timer(.15).timeout
	record.set_recording_active(true)
	var walk := await _walk(WOOD,"wood",MODEL.WALK)
	await _walk(RUG,"rug",MODEL.WALK)
	room._travel(true,false)
	room.town.apply_weather(16,.16,0)
	var run := await _walk(PAVING,"stone",MODEL.RUN)
	_check(run>walk,"running lands more frequently")
	await _walk(GRASS,"grass",MODEL.WALK)
	var before := contacts
	room.model.pose(1.0,0,0)
	room.model.pose(1.0,MODEL.WALK,1)
	_check(before==contacts,"standing and sitting stay silent")
	await get_tree().create_timer(.38).timeout
	_save("boots")
	record.set_recording_active(true)
	room.actor.position = MARKET
	room.town.apply_weather(15,.2,0)
	await get_tree().create_timer(3.0).timeout
	_check(mix.beds.wind.playing and not mix.beds.rain.playing,"fair wind")
	room.actor.position = GRASS
	await get_tree().create_timer(4.0).timeout
	_check(mix.beds.leaves.playing and mix.targets.leaves>0,"orchard rustle")
	room.actor.position = BRIDGE
	await get_tree().create_timer(4.0).timeout
	_check(mix.beds.river.playing and mix.targets.river==1.0,"running water")
	room._solo_running = true
	room.actor.position = Road.ground(bench)
	await _pause(2.)
	_check(mix.beds.river.playing and is_equal_approx(mix.targets.river,mix._water(bench)),"pond within earshot of the bench")
	room.actor.position = Road.ground(Road.COURT)
	await _pause(3.)
	_check(mix.beds.hearth.playing and mix.targets.hearth>.5 and not mix.beds.river.playing,"village fire replaces the stream")
	room.town.apply_weather(16,1,.85)
	await get_tree().create_timer(4.0).timeout
	var open_rain: float = mix.beds.rain.volume_linear
	_check(open_rain>0 and not room.town.wildlife.birds.voice.playing,"shower replaces birds")
	room._travel(false,false)
	room.actor.position = INN.BEDROOM
	await get_tree().create_timer(3.0).timeout
	_check(mix.beds.rain.volume_linear<open_rain*.3 and mix.beds.rain.playing and
			not mix.beds.river.playing and not mix.beds.wind.playing and not mix.beds.leaves.playing and not mix.beds.hearth.playing,
			"only sheltered rain indoors")
	room.town.apply_weather(16,.16,0)
	await get_tree().create_timer(2.5).timeout
	_check(not mix.beds.rain.playing,"rain fades to silence")
	_save("weather")
	AudioServer.remove_bus_effect(master,slot)
	print("SOUND failures: ",failures)
	get_tree().quit(int(failures>0))

func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

# Hold long enough for the border guard and the entire fade. Capture
# a few seconds of each arrangement at full level before moving on.
const MUSIC_STAY := 12.0
const MUSIC_OVERLAP := 2.7
const MUSIC_ROAD := Vector3(36,0,-68)
const MUSIC_DOOR := Vector3(6.5,0,6.4)

func _music_stop(point: Vector3, hour: float, rain: float, cue: String, first := false) -> void:
	room.actor.position = point
	room.orbit._frame(1.0)
	room.town.apply_weather(hour,1.0 if rain>0 else .16,rain)
	var score := mix.music
	await _pause(MUSIC_OVERLAP)
	if not first:
		_check(score._decks.all(func(p): return p.playing and p.volume_linear>0),
				"crossfade into "+cue)
	await _pause(MUSIC_STAY-MUSIC_OVERLAP)
	var active := score._decks[score._front]
	_check(score.current==cue and active.playing and active.bus==&"Music" and active.volume_linear>0,
			"playing "+cue+" in "+score.area)
	_check(score._decks[1-score._front].stream==null,"released previous track")

func _music_route() -> void:
	var score := mix.music
	var bus := AudioServer.get_bus_index(&"Music")
	var slot := AudioServer.get_bus_effect_count(master)
	record.format = AudioStreamWAV.FORMAT_16_BITS
	AudioServer.add_bus_effect(master,record)
	room._solo_running = false
	await _pause(.3)
	_check(score.current.is_empty(),"no music on title screen")
	room._solo_running = true
	room._travel(true,false)
	record.set_recording_active(true)
	await _music_stop(MARKET,10,0,"market",true)
	room.actor.position = MUSIC_DOOR
	await _pause(.55)
	_check(score.area=="tavern" and score.current=="market","passing the inn keeps the town music")
	await _music_stop(MARKET,18.5,0,"harvest")
	await _music_stop(MUSIC_DOOR,19,0,"dance")
	room._travel(false,false)
	await _music_stop(INN.DINING,20.7,.85,"inn")
	var normal := score._gain
	room.lodge.show_page("desk")
	await _pause(.7)
	_check(score._gain<normal*.55,"conversation lowers music")
	room._respond("")
	room.actor.position = INN.BEDROOM
	await _pause(.7)
	_check(score._gain<normal*.3,"music quiet upstairs")
	room._travel(true,false)
	await _music_stop(MUSIC_ROAD,11,0,"exploration")
	await _music_stop(Road.ground(Road.COURT),11,0,"market")
	await _music_stop(Road.ground(Road.BANK),19,0,"bard")
	await _music_stop(MUSIC_ROAD,20.7,.85,"moon")
	await _music_stop(MARKET,21,.85,"lament")
	_save("music")
	AudioServer.remove_bus_effect(master,slot)
	room.town.apply_weather(21,1,.15)
	await _pause(1.6)
	_check(score.current=="lament","lightening showers keep their theme")
	var player := score._decks[score._front]
	if player.stream:
		player.seek(player.stream.get_length()-.55)
		await _pause(2.0)
		_check(score.current=="moon","a second piece follows the first")
	room.set_music(0,false)
	await _pause(.45)
	_check(AudioServer.is_bus_mute(bus) and score.current.is_empty() and
			score.bed_gain("rain")==1.0 and mix.beds.rain.playing and not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Ambience")),
			"music off leaves weather audible")
	room._travel(false,false)
	room.actor.position = INN.BEDROOM
	room.town.apply_weather(23,.16,0)
	await _pause(2.5)
	print("MUSIC failures: ",failures)

func _branches() -> void:
	# Use real mixer time and the existing Ambience bus. Only the
	# listener's room and time of day should influence these channels.
	const Sites := preload("res://room_3d/branch_sites.gd")
	const SETTLE := .78
	const WET := .83
	const WINDOW_CUES := ["river","wind","leaves","wind","wind","market","river"]
	var slot := AudioServer.get_bus_effect_count(master)
	record.format = AudioStreamWAV.FORMAT_16_BITS
	AudioServer.add_bus_effect(master,record)
	room._travel(true,false)
	room._solo_running = true
	await _pause(SETTLE)
	record.set_recording_active(true)
	for i in Sites.KITCHENS.size():
		var food:String = Sites.KITCHENS[i]
		var office:String = Sites.HALLS[i]
		var channel:String = WINDOW_CUES[i]
		room.actor.position = SOUND.Layout.base(Sites.step(food))
		room.town.apply_weather(12.,.18,0.)
		await _pause(SETTLE)
		_check(mix.targets.tavern>0. and mix.beds.tavern.playing,"lunch audible from the mat · "+food)
		if food=="shift_kitchen":
			_check(mix.life.hammer.volume_linear>0.,"forge by the door")
		for id:String in [food,office]:
			room.guild.place(room,room.story,true,Vector3.INF,false,id)
			room.actor.position = Sites.origin(id)+Sites.fire(id)+Vector3.BACK*1.46
			room.town.apply_weather(12.,.18,0.)
			await _pause(SETTLE)
			_check(mix.targets[channel]>0. and mix.beds[channel].playing,"window · "+id+" · "+channel)
			_check(mix.beds.hearth.playing and mix.targets.hearth>.91,"near the fire · "+id)
			_check((mix.targets.tavern>0.)==(id==food) and not mix.life.hammer.playing,"table service in the kitchen only · "+id)
			room.actor.position = Sites.origin(id)+Vector3.BACK*4.
			room.town.apply_weather(22.,1.,WET)
			await _pause(SETTLE)
			_check(mix.targets.market==0. and mix.targets.tavern==0. and mix.targets.hearth<.2
					and mix.beds.rain.playing and mix.targets.rain<=mix.ROOF_GAIN,"sheltered and quiet after hours · "+id)
			_check(mix.surface(room.actor.position,false)=="rug","real runner under the boots · "+id)
			if id in ["shift_kitchen","copper_guild"]:
				_check(mix.surface(Sites.origin(id),false)=="stone","exposed quarry tile · "+id)
			elif id=="mill_bakery":
				_check(mix.surface(Sites.origin(id)+Vector3.BACK*2.,false)=="wood","wood between the bakery mats")
			room.guild.place(room,room.story,false,Vector3.INF,false,id)
	_save("branches")
	AudioServer.remove_bus_effect(master,slot)
	print("REGIONAL AUDIO failures: ",failures)

func _town_life() -> void:
	var cues: Array[String] = []
	room.fx.played.connect(func(cue): cues.append(cue))
	var slot := AudioServer.get_bus_effect_count(master)
	record.format = AudioStreamWAV.FORMAT_16_BITS
	AudioServer.add_bus_effect(master,record)
	# Start at rehearsal, not in the middle of the trip back from her
	# morning shelter. Settle before leaving the inn, just as on a load.
	room.town.apply_weather(16,.16,0)
	room.town.homes.settle()
	room._travel(true,false)
	var drummer = room.town.locals.zella
	room.actor.position = drummer.npc.position+Vector3.BACK*3
	room.orbit._frame(1.0)
	await _pause(.3)
	record.set_recording_active(true)
	# A short sample can end between strikes. Listen through a bar and
	# check the actual spatial player as well as the performance.
	var heard := false
	var elapsed := 0.
	while elapsed<drummer.actor.BAR_SECONDS+.5:
		await get_tree().process_frame
		elapsed += get_process_delta_time()
		heard = heard or (mix.life.drum.playing and mix.life.drum.volume_linear>0.)
	_check(heard and drummer.actor.performing and not mix.beds.market.playing,"local Festival Green mallet hits")
	room.town.apply_weather(11.99,.16,0)
	room.actor.position = MARKET
	room.orbit._frame(1.0)
	await _pause(.4)
	_check(mix.targets.market>.95 and not mix.life.bell.playing,"busy market, no chime on load")
	await _pause(2.2)
	room.actor.position = room.Town.MARA+Vector3.BACK
	room.interact()
	await _pause(.84)
	room._respond("")
	room.fx.greet("mara")
	_check(cues==["alto"],"Mara greets once even on quick reopen")
	room.town.apply_weather(12,.16,0)
	await _pause(.38)
	_check(mix.life.bell.playing and mix.life._remaining==2,"first noon strike")
	room.town.apply_weather(11.999,.16,0)
	await _pause(.2)
	room.town.apply_weather(12,.16,0)
	await _pause(3.3)
	_check(mix.life._remaining==0,"clock correction does not repeat noon")
	room.actor.position = Vector3(90,0,-6)
	await _pause(.5)
	_check(mix.targets.market==0 and mix.life.hammer.playing,"hammer in Artisan Row")
	await _pause(2.0)
	room.actor.position = room.town.marker("toma")+Vector3.BACK
	room.interact()
	await _pause(.88)
	room._respond("")
	_check(cues.has("tenor"),"Toma greeting")
	room.actor.position = Vector3(6.5,0,6.5)
	room.town.apply_weather(20,.38,0)
	await _pause(2.1)
	_check(mix.targets.market==0 and mix.targets.tavern>.5,"evening outside The Starling")
	room.town.apply_weather(21,1,.85)
	await _pause(1.0)
	room.model.pose(.1,MODEL.WALK,0)
	_check(room.model.umbrella.open and room.model.umbrella.shade.visible and
			room.town.walkers[0].model.umbrella.open and room.town.speakers.mara.umbrella.open,
			"rain gear on the street")
	room.sitting = true
	await _pause(.1)
	_check(not room.model.umbrella.open,"free hands while sitting")
	room.sitting = false
	await _pause(.2)
	_check(room.model.umbrella.open,"rain gear returns")
	room._travel(false,false)
	room.actor.position = INN.DINING
	await _pause(.7)
	_check(mix.targets.tavern>.98 and not room.model.umbrella.open,"downstairs shelter")
	room.lodge.show_page("desk")
	await _pause(.78)
	room._respond("")
	_check(cues.has("bass"),"innkeeper greeting")
	await _pause(3.5)
	room.town.apply_weather(2,.16,0)
	await _pause(.4)
	_check(mix.targets.tavern==0 and not room.town.walkers[0].model.umbrella.open,
			"last call and clear skies")
	room.town.apply_weather(19,.16,0)
	room.actor.position = INN.BEDROOM
	await _pause(2.4)
	_check(not mix.beds.tavern.playing and not mix.beds.market.playing,"quiet upstairs")
	room._travel(true,false)
	room.guild.place(room,room.story,true)
	room.guild.show_page(room.Story.Order.DESK)
	await _pause(1.25)
	room._respond("")
	_check(cues.has("bright") and not mix.beds.tavern.playing,"guild greeting without lodge guests")
	room.guild.place(room,room.story,false)
	room.guild.place(room,room.story,true,Vector3.INF,false,"tea")
	room.actor.position = room.Shops.ORIGINS.tea+room.Shops.POINTS.tea.service+Vector3.BACK*1.48
	await _pause(.6)
	room.interact()
	room._respond("lemon")
	await _pause(1.4)
	_check(cues.has("pour") and mix.targets.river>0 and mix.targets.tavern>0,"harbour water, tables and pouring")
	room.guild.place(room,room.story,false,Vector3.INF,false,"tea")
	room.guild.place(room,room.story,true,Vector3.INF,false,"quill")
	await _pause(.6)
	_check(mix.targets.river==0 and mix.targets.tavern==0,"reading room stays quiet")
	_save("life")
	AudioServer.remove_bus_effect(master,slot)
	print("TOWN LIFE failures: ",failures)

func _interactions() -> void:
	var cues: Array[String] = []
	room.fx.played.connect(func(cue): cues.append(cue))
	var slot := AudioServer.get_bus_effect_count(master)
	record.format = AudioStreamWAV.FORMAT_16_BITS
	AudioServer.add_bus_effect(master,record)
	room.set_physics_process(true)
	await _pause(.3)
	_check(cues.is_empty() and not mix.beds.hearth.playing,"quiet initial load upstairs")
	record.set_recording_active(true)
	var bedroom: Node3D = room.lodge.house.rooms[0]
	room.lodge.place(room,room.story,INN.BAGGAGE_STAND)
	room.interact()
	await _pause(.78)
	var opened: bool = room.bag.is_open() and room.bag.storage!=null
	_check(opened,"reception luggage opens the storage panel")
	if opened:
		room.bag.storage.switch_side(room.bag)
		await _pause(.26)
		room.bag.close()
	await _pause(.62)
	_check(cues==["lid","shut"],"chest opens and closes once while browsing")
	room.lodge.place(room,room.story,bedroom.to_global(Vector3(1,0,.45)))
	room.interact()
	await _pause(1.24)
	room.interact()
	await _pause(1.0)
	_check(cues.count("seat")==2 and not room.occupied,"chair creaks on sitting and rising")
	room.actor.position = INN.ENTRY+Vector3(-.40,0,-1.1)
	room.interact()
	await _pause(.6)
	room.actor.position = INN.ENTRY+Vector3(.72,0,-1.1)
	room.interact()
	await _pause(.72)
	room.interact()
	await _pause(.59)
	room._respond("candle")
	await _pause(.59)
	_check(cues.has("locked") and cues.has("keys") and cues.has("paper") and cues.has("strike"),
			"locked door, key, book and candle")
	room.actor.position = INN.ENTRY+Vector3.FORWARD*.89
	room.interact()
	await _pause(.78)
	room.actor.position = Vector3(INN.FIRST_X+3,INN.RISE,INN.HALL_Z)
	await _pause(.91)
	_check(cues.count("hinge")==1 and cues.count("shut")==2,"bedroom hinge and latch")
	room.actor.position = room.lodge.ferns[0].global_position+Vector3.RIGHT
	room.interact()
	await _pause(.89)
	_check(cues.count("pour")==1,"water the fern")
	room.actor.position = INN.HEARTH+Vector3.BACK*1.24
	await _pause(4.1)
	_check(mix.beds.hearth.playing and mix.targets.hearth>.9,"hearth near the fire")
	room.actor.position = room.Lodging.BELL+Vector3.BACK*1.32
	room.interact()
	await _pause(1.66)
	_check(cues.count("bell")==1 and mix.targets.hearth<.5,"reception bell and quieter fire")
	room.actor.position = room.Passage.INSIDE+Vector3.FORWARD*1.4
	room.interact()
	await _pause(.81)
	room.interact()
	await _pause(1.03)
	_check(cues.count("hinge")==2 and cues.count("shut")==3,"street door swing and latch")
	room._travel(true,false)
	room.actor.position = room.Town.MARA+Vector3.BACK
	room.story.coins = room.story.Goods.ITEMS.pin.buy
	room.inventory_action("buy","pin","mara")
	await _pause(.85)
	room.inventory_action("buy","pin","mara")
	await _pause(.25)
	_check(cues.count("coins")==1 and room.story.coins==0,"only the successful purchase jingles")
	room.inventory_action("sell","pin","mara")
	await _pause(1.12)
	_check(cues.count("coins")==2 and room.story.coins==room.story.Goods.ITEMS.pin.sell,"sale jingles once")
	_check(not mix.beds.hearth.playing,"hearth fades out on the street")
	_save("interactions")
	AudioServer.remove_bus_effect(master,slot)
	await _cross_guild(room.town.entries.outside.guild)
	_check(room.in_guild and not room.outside,"walk through the guild entrance")
	_check(cues.count("hinge")==3 and not mix.beds.hearth.playing,"guild door and no lodge fire")
	await _cross_guild(room.town.entries.inside.guild)
	_check(not room.in_guild and room.outside,"walk back to the square")
	_check(cues.count("hinge")==4,"guild exit")
	room._travel(false,false)
	room.actor.position = INN.BEDROOM
	await _pause(2.4)
	print("INTERACTIONS ",cues," failures: ",failures)

func _cross_guild(mat: Dictionary) -> void:
	room.actor.position = mat.at+mat.normal*1.65
	room.actor.velocity = Vector3.ZERO
	room.actor.reset_physics_interpolation()
	await _pause(.14)
	room.interact()
	await _pause(.72)
	_check(room.portal.opening and room.portal.swing>=1.0,"guild door swings open")
	room.actor.position = mat.at
	await _pause(.56)

func _guest_steps() -> void:
	var guest := preload("res://room_3d/traveller.gd").new()
	room.add_child(guest)
	guest.town = room.town
	guest._player(1)
	room.actor.position = WOOD
	guest.actor.position = WOOD+Vector3.RIGHT
	guest.in_guild = true
	guest.model.pose(.31,MODEL.WALK,0.0)
	_check(not guest.actor.has_node("Boots"),"no steps from another building")
	guest.in_guild = false
	guest.actor.position = WOOD+Vector3.RIGHT*(SOUND.GUEST_RANGE+1)
	guest.model.pose(.31,MODEL.WALK,0.0)
	_check(not guest.actor.has_node("Boots"),"distant guest stays silent")
	guest.actor.position = WOOD+Vector3.RIGHT
	guest.model.pose(.31,MODEL.WALK,0.0)
	var sound = guest.actor.get_node_or_null("Boots")
	_check(sound is AudioStreamPlayer3D and sound.bus==&"SFX" and sound.playing,
			"nearby guest has a spatial boot sound")
	await get_tree().create_timer(.4).timeout
	guest.queue_free()

# Hold the actor over a known swatch while exercising the real boot animation.
func _walk(point: Vector3, material: String, speed: float) -> int:
	room.actor.position = point
	await get_tree().physics_frame
	_check(mix.surface(point,room.outside)==material and room._free(point),"walkable "+material+" test patch")
	room.actor.rotation.y = 0
	var before := contacts
	var correct := true
	for i in roundi(SAMPLE_SECONDS*Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		var prior := contacts
		room.model.pose(1.0/Engine.physics_ticks_per_second,speed,0)
		if prior!=contacts:
			var boots = room.actor.get_node_or_null("Boots")
			if not boots or boots.bus!=&"SFX" or boots.stream!=SOUND.STEPS[material]:
				correct = false
	_check(contacts>before and correct,
			material+" boot contacts "+str(contacts-before))
	return contacts-before

func _save(label: String) -> void:
	record.set_recording_active(false)
	var clip := record.get_recording()
	if not clip:
		_check(false,"empty "+label)
		return
	var pcm := clip.data
	var peak := 0
	for i in range(0,pcm.size(),2):
		peak = maxi(peak,absi(pcm.decode_s16(i)))
	_check(peak>0 and peak<32767,label+" peak "+str(peak))
	_check(clip.save_to_wav("user://"+label+".wav")==OK,"wrote "+label)
