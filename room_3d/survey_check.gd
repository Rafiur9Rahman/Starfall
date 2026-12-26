extends Node
## Independent gate and reachability test. Connectivity without the gate
## is insufficient. Both chimes must be reachable with it closed.
const Map := preload("res://room_3d/deep_survey.gd")
const ROLLS := 256
const ATLAS_SEED := 7143
const SECTION := 4096
const MODULUS := 2147483647
var errors := 0

func check(works:bool,title:String) -> void:
	if not works:
		print("FAIL ",title)
		errors += 1
	else:
		print("PASS ",title)

func _walk(m:Map,open:bool) -> Dictionary:
	var todo := [Vector2i(Map.ENTRY/Map.TILE)]
	var done := {}
	while todo:
		var p:Vector2i = todo.pop_back()
		if done.has(p) or not m.cells.has(p):
			continue
		done[p] = true
		for dx in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var edge:Vector2i = p+dx
			# Block only the actual portcullis, so a side bypass is a test failure.
			if not open and dx.y!=0 and maxi(edge.y,p.y)*Map.TILE==int(Map.DOOR_Z) and p.x>=Map.HUB.position.x and p.x<Map.HUB.end.x:
				continue
			todo.append(edge)
	return done

func _map_ok(m:Map) -> bool:
	var area := _walk(m,false)
	var left := Vector2i((m.bells[0]/Map.TILE).floor())
	var right := Vector2i((m.bells[1]/Map.TILE).floor())
	if not area.has(left) or not area.has(right) or area.has(Vector2i(Map.ALTAR/Map.TILE)):
		return false
	if _walk(m,true).size()!=m.cells.size():
		return false
	for where in [Map.DOWN,Map.HOIST,Map.CACHE,Map.HOME]:
		if not m.passable(where):
			return false
	for i in Map.FOES:
		if m.zone(m.nests[i])!=i or not m.passable(m.nests[i]):
			return false
	for i in 4:
		var landing := Map.spawn(m.key,i)
		if Map.at(landing)!=m.key or not m.passable(m.from_here(landing)) or m.zone(m.from_here(landing))!=Map.NONE:
			return false
	var length := 0
	for wall in m.walls():
		length += int(wall[2])
	for cell:Vector2i in m.cells:
		for delta in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			if not m.cells.has(cell+delta):
				length -= Map.TILE
	return length==0

func _ready() -> void:
	if "--atlas" in OS.get_cmdline_user_args():
		await _entire_region()
		return
	var signature := 0
	var ids := {}
	var smallest := 9999
	var largest := 0
	var both := [0,0]
	var drops := [0,0,0]
	var total := 0
	var first := Map.new(1,0)
	check(first.decor==2019637318 and first.reward=="glowcap" and first.nests[0]==Vector2(-18,0) and first.nests[1]==Vector2(26,14),"edition one seed keeps its geometry and loot")
	for world in range(1,ROLLS+1):
		for site in Map.COUNT:
			var level:int = posmod(world*79,Map.MAX_DEPTH)+1 if world>2 else [1,Map.MAX_DEPTH][world-1]
			var code := Map.id(site,level)
			var seed_no := (world*3793)%MODULUS
			var m := Map.new(seed_no,code)
			var copy := Map.new(seed_no,code)
			if not _map_ok(m) or m.cells!=copy.cells or m.nests!=copy.nests or m.reward!=copy.reward or m.decor!=copy.decor:
				check(false,"map at world %d, site %d level %d"%[seed_no,site,level])
				break
			var layout := hash([m.rooms,m.bells,m.links])
			ids[layout] = true
			signature = (signature*257+layout+m.decor)%MODULUS
			smallest = mini(m.cells.size(),smallest)
			largest = maxi(m.cells.size(),largest)
			both[m.hint_seal(0)] += 1
			drops[Map.FINDS.find(m.reward)] += 1
			total += 1
	print("Survey sweep ",ROLLS," seeds, ",total," floors, ",ids.size()," distinct. Tiles ",smallest," to ",largest,". First turns ",both,". Finds ",drops,". Signature ",signature)
	check(total==ROLLS*Map.COUNT and errors==0,"repeatable, both seals before gate and all paths reversible")
	check(ids.size()>total*.90 and mini(both[0],both[1])>total*.35 and drops.min()>total*.20,"route and treasure variety")
	for site in Map.COUNT:
		check(Map.Sites.zone(Map.world(Map.id(site,1),Map.ENTRY))==Map.Sites.NONE,"separate from surface "+Map.TITLES[site])
		var gate := Map.mouth(site)
		check(Map.Sites.zone(Vector3(gate.x,0,gate.y))==site and not Map.Sites.RANGE[site].has_point(gate),"safe entrance "+Map.TITLES[site])
	var intact := true
	for code in Map.MAX_ROOMS:
		intact = intact and Map.at(Map.spawn(code,3))==code and Map.id(code%Map.COUNT,Map.depth(code))==code
		for i in Map.FOES:
			var enemy := Map.foe(code,i)
			intact = intact and Map.is_foe(enemy) and Map.arena(enemy)==code and Map.index(enemy)==i and not Map.Sites.wild(enemy)
	check(intact,"all addresses and hostile IDs round trip")
	print("SURVEY failures: ",errors)
	get_tree().quit(int(errors>0))

# Optional broad check. The default suite samples many different worlds.
# This pass walks every address of a single world without keeping old rooms.
func _entire_region() -> void:
	var count := 0
	var signature := 0
	for code in Map.MAX_ROOMS:
		var m := Map.new(ATLAS_SEED,code)
		if not _map_ok(m):
			check(false,"unreachable gate or station at address "+str(code))
			break
		for i in Map.GUARD:
			var approach := m.bells[i]+Vector2.RIGHT*(1.95 if i==0 else -1.95)
			if m.zone(approach)!=i or not m.passable(approach):
				check(false,"unreachable pull for bell %d at %d"%[i,code])
				break
		if m.level>1 and not m.passable(Map.BACK_LIFT):
			check(false,"no return lift at "+str(code))
			break
		signature = (signature*257+hash([m.rooms,m.bells,m.links])+m.decor)%MODULUS
		count += 1
		if count%SECTION==0:
			print("SURVEY ",count," / ",Map.MAX_ROOMS,"   signature ",signature)
			await get_tree().process_frame
	check(count==Map.MAX_ROOMS,"every address in seed "+str(ATLAS_SEED)+" is navigable")
	print("SURVEY failures: ",errors)
	get_tree().quit(int(errors>0))
