extends SceneTree
## Regenerate in the project root with Godot --headless --script
## res://room_3d/armoury/models/recipes/bake_models.gd. The mounted workshop
## draws in only the lower length of each staff to clear the saddle.
const PATH := "res://room_3d/armoury/models/"
const FORGE := preload("res://room_3d/armoury/models/recipes/forge.gd")
const TYPES := [preload("res://room_3d/armoury/models/recipes/swords.gd"),
	preload("res://room_3d/armoury/models/recipes/bows.gd"),
	preload("res://room_3d/armoury/models/recipes/staves.gd")]

func _claim(node:Node,root:Node) -> void:
	for child in node.get_children():
		child.owner=root
		_claim(child,root)

# Charge lights are modelled on each weapon rather than hovering over
# the player. Bows carry them on the working limb, including at full draw.
func _lights(model:Node3D, family:int) -> void:
	var parent:=model.get_node("Upper") if family==1 else model
	for i in 3:
		var g:=FORGE.new()
		g.layer=g.LUMEN
		for s:float in g.BOTH:
			match model.name:
				&"Sawtide":
					var root:Vector2 = TYPES[0].TOOTH_ROOTS[i]
					var x := root.x
					var y := root.y
					g.wire([[x-56.,y+67.],[x-93.,y+129.],[x-111.,y+194.]],s*16.,8.,Color("78ffed"))
					g.glint(Vector3(x-105.,y+171.,s*23.),25.,41.,g.WHITE,-.12)
				&"Forgefall":
					var y:=484.+i*62.
					for side in g.BOTH:
						g.lathe(Vector3(66*side,y,s*37.),Vector3(92*side,y+25,s*28.),11.,10.,Color("ffe265"),6)
						g.glint(Vector3(85*side,y+19,s*38.),11.,19.,g.WHITE,.4*side)
				&"Daybreak":
					var p:=Vector3(0,400.+i*77.,s*35.)
					g.jewel(p,Vector3(16,32,10),Color("ffa2c5"),4)
					g.glint(p+g.Z*11.*s,21.,31.,g.IVORY)
				&"Rosebriar":
					var p:Vector3=[Vector3(-22,186,87*s),Vector3(-48,412,51*s),Vector3(-36,471,65*s)][i]
					g.jewel(p,Vector3(25,28,12),Color("ffb75c"))
					g.glint(p+g.Z*14.*s,27.,32.,g.WHITE)
				&"Windkite":
					var p:=Vector3(-45.-i*24,185.+i*41,55*s)
					g.glint(p,23.,31.,g.IVORY,.51)
				&"Forklight":
					var p:Vector3=[Vector3(-121,279,8*s),Vector3(-202,350,8*s),Vector3(-168,468,8*s)][i]
					g.glint(p,28.,49.,Color("a3fbff"),.25)
				&"Pearlsong":
					var a:=PI*(i-1.)/4.5
					var p:=Vector3(128*sin(a),814-128*cos(a),110*s)
					g.bead(p,Vector3.ONE*22.,Color("68fff8"))
					g.glint(p+g.Z*23.*s,29.,36.,g.WHITE)
				&"Apiary":
					# The three initially empty honey cells fill one at a time.
					var p:Vector3=[Vector3(-147,817,0),Vector3(147,817,0),Vector3(74,943,0)][i]
					if s>0:g.jewel(p,Vector3(68,68,60),Color("ffb321"),6)
					g.glint(p+Vector3(-16,19,61*s),17.,27.,g.IVORY)
				&"Northstar":
					var a:=PI*(i-1.)/4.
					var p:=Vector3(233*sin(a),817+233*cos(a),54*s)
					g.glint(p,32.,54.,Color("b6ffff"),-a)
		var inlay:=g.finish("Charge%d"%(i+1))
		inlay.hide()
		parent.add_child(inlay)

func _initialize():
	var saddle:=FileAccess.file_exists("res://mounts/staff_seat.gd") or "--mounted" in OS.get_cmdline_user_args()
	for family in 3:
		for index in 3:
			var recipe= TYPES[family].new()
			var root_node:Node3D=recipe.make(index,saddle) if family==2 else recipe.make(index)
			_lights(root_node,family)
			var scene:=PackedScene.new()
			_claim(root_node,root_node)
			var path:=PATH+root_node.name.to_lower()+".scn"
			var error:=scene.pack(root_node)
			if error==OK:error=ResourceSaver.save(scene,path,ResourceSaver.FLAG_COMPRESS)
			root_node.free()
			if error!=OK:
				push_error("Baking %s failed. %s" % [path,error_string(error)])
				quit(1)
				return
			print("Baked ",path)
	quit()
