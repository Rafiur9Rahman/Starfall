extends "res://room_3d/branch_check.gd"
const Rank := G.Standing
const Dossier := preload("res://room_3d/guild_history.gd")
const B := G.Butcher
const DOWN := JOY_BUTTON_DPAD_DOWN

func _ready() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	room.save_path = temp_path
	add_child(room)
	await frames(FOCUS_TICKS)
	room._travel(true,false)
	_old()
	_promotions()
	await _play_record()
	await finish_audio_check()
	print("STANDING failures: ",errors)
	get_tree().quit(int(errors>0))

func _old() -> void:
	var s := Story.new()
	var o = s.order
	o.member = true
	o.signed_sheet = o.PAID
	o.sheet += 1
	o.contracts.receipts["lamp"] = true
	var tin:Tin = o.tin
	tin.post(1)
	tin.sign_up(true,"April")
	tin.collect()
	tin.deliver(8*Tin.HOUR)
	verify(Rank.total(o)==3 and Rank.seals(o)==8,"completed work predates the receipt book")
	tin.pay(s)
	verify(Rank.seals(o)==8 and Rank.title(o)=="Rank E","payment status never grants a second seal")
	var old:Dictionary = s.snapshot()
	old.guild.erase("book")
	old.version = 26
	var data:Dictionary = JSON.parse_string(JSON.stringify(old))
	Story.upgrade(data)
	verify(s._valid(data),"legacy file with real jobs still valid")
	var guest := Market.new()
	guest.apply_personal(data)
	verify(guest.order.member and Rank.seals(guest.order)==8 and guest.order.book.admitted==0,"recognise historical work without inventing a join date")
	var late := Market.new()
	late.copy_town(guest)
	verify(not Rank.total(late.order) and Rank.title(late.order)=="Visitor","a late joiner cannot borrow a friend’s rank")
	for patch in [{admitted=-1},{admitted=1.5},{totals={"trade":1}},{serial=-3},{totals={"walk":8}},
			{totals={"walk":1},recent=[[1,"graft",R.SUN,40]]},{totals={"orders":1},recent=[[1,"graft",R.SUN,-40]]},{recent=[[1,"abc","Starfall",4]]}]:
		var invalid := data.duplicate(true)
		invalid.guild.book.merge(patch,true)
		verify(not s._valid(invalid),"reject broken service history")

func _promotions() -> void:
	var s := Story.new()
	var o = s.order
	o.member = true
	s.bag[B.WHOLE] = 1
	for i in Rank.RANKS.size():
		var count:int = Rank.SEALS[i]
		if count>0:
			# Even and odd scores from jobs worth two and three seals.
			o.book.totals = {"orders":floori(float(count-3*(count%2))/2)}
			if count%2:
				o.book.totals.search = 1
		verify(Rank.seals(o)==count and Rank.title(o)=="Rank "+Rank.RANKS[i],"threshold for "+Rank.RANKS[i])
		var q:Dictionary = o.book.counter.quote(s,"cut_7",1)
		verify(q.fee==B.FEE-i*Rank.REBATE and q.net==-q.fee,"correct service rate")
	o.book.totals.clear()
	for i in 15:
		o.book.record(i+1,"sell_horn",R.CAPITAL,B.price("horn"))
	verify(o.book.recent.size()==G.HISTORY and o.book.recent.front()[0]==15 and o.book.totals.sales==15,"recent list bounded without losing totals")
	verify(not Rank.seals(o),"no promotion by market spam")
	var b:G = o.book
	b.record(1,"peel",R.SUN,R.reward("peel"))
	b.record(2,"tess",R.SUN,R.reward("tess"))
	b.record(3,"guard_paz",R.SUN,G.Escort.PAY.paz)
	b.record(4,"guard_rue",R.SUN,G.Escort.PAY.rue)
	b.record(5,"straps","Tideglass",R.reward("straps"))
	b.record(6,"cut_7","Mossbell",-B.FEE)
	b.record(7,"collect","Driftlight",0)
	verify(G.valid(b.snapshot(),true),"the last eight receipts agree with the service totals")
	verify(Rank.total(o)==5 and Rank.seals(o)==17,"five categories of work carry personal merit")
	for i in b.recent.size():
		var receipt := Dossier._receipt(b.recent[i],i)
		verify(receipt.action=="" and receipt.title!="","history is read-only")

func _play_record() -> void:
	var s = room.story
	var o = s.order
	var b:G = o.book
	var d = room.hud.papers.desk
	await _walk_to_branch("Mossbell")
	await _pad(JOY_BUTTON_LEFT_SHOULDER)
	verify(d.tab==4 and d.TABS[d.tab]=="Underways","visitor sees survey from the wrap")
	await _pad(JOY_BUTTON_LEFT_SHOULDER)
	verify(d.tab==3 and d.offer().price=="Visitor","browse before joining")
	await _pad(SHOULDER)
	await _pad(SHOULDER)
	await _pad(PAD_A)
	await _pad(PAD_A)
	verify(o.member and b.admitted==room.world_time.day and Rank.grade(o)==0,"dated card at starting rank")
	var before:int = s.coins
	for id in ["graft","forge"]:
		var job:Dictionary = R.NOTES[id]
		s.bag[job.item] = job.qty
		await _walk_to_branch(job.city)
		if not await _pick(id):
			return
		await _pad(PAD_A)
		await _pad(PAD_A)
		verify(d.offer().key==id,"active first in the list")
		await _pad(PAD_A)
		await _pad(PAD_A)
		before += job.pay
		verify(s.coins==before,"fee unaffected by grade")
	verify(Rank.grade(o)==1 and room.hud.toast.text.contains("Rank E"),"personal promotion at another desk")
	s.bag[B.WHOLE] = 1
	await _walk_to_branch("Driftlight")
	await _pad(JOY_BUTTON_LEFT_SHOULDER)
	await _pad(JOY_BUTTON_LEFT_SHOULDER)
	await _picture("rank")
	verify(d.offer().seal==1 and d.rows.size()==4,"rank and two receipts travelled with you")
	await _pad(PAD_A)
	verify(d.offer().key=="history","read a lifetime total without closing the desk")
	await _pad(PAD_A)
	verify(d.offer().key=="rank","return to the card")
	await _pad(DOWN)
	await _pad(DOWN)
	await _picture("signed_receipt")
	verify(d.offer().body.contains("Una") and d.offer().price==B.Money.change(R.NOTES.forge.pay),"read original receipt")
	await _pad(JOY_BUTTON_LEFT_SHOULDER)
	await _pad(DOWN)
	await _pad(JOY_BUTTON_DPAD_LEFT)
	await _picture("reduced_fee")
	await _pad(PAD_A)
	await _pad(PAD_A)
	verify(s.coins==before-B.FEE+Rank.REBATE and s.bag.get("horn")==1,"another town honours the rate")
	var disk := Story.new()
	disk.restore(temp_path)
	verify(not disk.recovered and disk.order.book.snapshot()==b.snapshot() and Rank.grade(disk.order)==1,"promotion and desk debit on disk")
	verify("Rank E" in o.page(s,o.DESK).line,"Nell recognises rank")
	var saved := FileAccess.get_file_as_bytes(temp_path)
	var original:Dictionary = b.totals
	b.totals = {"coach":1}
	verify(s.save(temp_path)==ERR_INVALID_DATA and FileAccess.get_file_as_bytes(temp_path)==saved,"a broken ledger cannot overwrite a good checkpoint")
	b.totals = original
	await _pad(DIRECTORY)
	await _pad(JOY_BUTTON_LEFT_SHOULDER)
	await _pad(JOY_BUTTON_LEFT_SHOULDER)
	await _picture("rank_card")
	await _pad(PAD_B)
