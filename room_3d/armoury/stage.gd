extends Node3D
## Visuals and feedback are shared. Combat adapters supply valid targets, space,
## safe movement and host-owned damage for their own game.
const Arts := preload("res://room_3d/armoury/arts.gd")
const Book := Arts.Book
const Effects := preload("res://room_3d/armoury/vfx/techniques.gd")
const M := Book.Move
const PITCH := [.93,.78,1.13,1.07,1.18,1.27,1.0,1.2,.88]
var fx:Effects

func setup_fx() -> void:
	fx = Effects.new()
	add_child(fx)
	fx.set_reduced(Settings.reduced_motion)
	var lens := get_viewport().get_camera_3d()
	if lens:
		fx.warm_up(lens.global_position-lens.global_basis.z*2.)

func bind(f) -> void:
	if not f.arts:
		f.arts = Arts.new(f,self)

func visible_here(_f) -> bool:
	return true

func cast_fx(f,id:int,start:Vector3,end:Vector3,dir:Vector3,elapsed:=0.) -> void:
	if not fx or not visible_here(f):
		return
	fx.play(id,start,end,dir,elapsed)
	if f.sound and f.variant>0:
		f.sound.technique(f,id,PITCH[f.arts.weapon])

func draw_mark(f,id:int,left:Vector3,right:Vector3,seconds:float) -> void:
	if fx:
		fx.mark(f.slot,id,left,right,seconds if seconds>0. and visible_here(f) else 0.)

func render(dt:float) -> void:
	fx.set_reduced(Settings.reduced_motion)
	fx.update(dt)
