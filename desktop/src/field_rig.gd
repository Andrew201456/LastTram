extends Node3D
# Keep the author's arm rig, weapon and animation player intact.
const Library=preload("res://src/production.gd")
var asset:Node3D
var player:AnimationPlayer
var skeleton:Skeleton3D
var gun:Node3D
var grip:int
var rest:Transform3D
var carbine=false
var MUZZLE:Vector3
var PORT:Vector3
var brass
var active=""
var time=0.
var lens:MeshInstance3D
var anchor:Vector3
func mount(is_carbine,case_mesh):
	carbine=is_carbine
	brass=case_mesh
	asset=Library.instance("fps_animated_carbine" if carbine else "mark_23__animated_free")
	add_child(asset)
	player=asset.find_children("*","AnimationPlayer",true,false)[0]
	skeleton=asset.find_children("*","Skeleton3D",true,false)[0]
	gun=asset.find_child("carbine",true,false) if carbine else null
	grip=-1 if carbine else skeleton.find_bone("main_j_050")
	var scale_unit=.415 if carbine else .01
	var face=Basis(Vector3.UP,PI).scaled(Vector3.ONE*scale_unit)
	anchor=Vector3(0,.3184,.14) if carbine else Vector3(-11.135,151.8,.0)
	asset.transform=Transform3D(face,-(face*anchor))
	if carbine:
		lens=asset.find_child("lens_lens_0",true,false)
		# Each lens has its own reticle texture authored into the GLB.
		var glass=lens.get_active_material(0).duplicate()
		glass.cull_mode=BaseMaterial3D.CULL_DISABLED
		lens.material_override=glass
	reset()
	rest=frame()
	MUZZLE=face*((Vector3(0,.3184,1.386) if carbine else Vector3(-11.135,151.95,20.32))-anchor)
	PORT=face*((Vector3(-.06,.31,.234) if carbine else Vector3(-12.9,151.85,4.8))-anchor)
func frame():
	if carbine:return global_transform.affine_inverse()*gun.global_transform
	return global_transform.affine_inverse()*skeleton.global_transform*skeleton.get_bone_global_pose(grip)
func point(p):
	return transform*(frame()*rest.affine_inverse()*p)
func seek(clip,t):
	if active!=clip:
		player.play(clip)
		active=clip
	time=t
	player.seek(t,true)
func reset():
	transform=Transform3D.IDENTITY
	seek("allanims" if carbine else "Shoot",0. if carbine else 113./30.)
func begin_reload():pass
func reload_at(t):
	if carbine:
		# Tactical and empty reloads occupy adjacent sections of allanims.
		seek("allanims",lerpf(2.3,4.466667,t) if get_parent().empty else lerpf(.30,2.0,t))
	else:seek("Reload",lerpf(1./30.,113./30.,t))
func present(a,offset):
	transform=Transform3D.IDENTITY
	var age=maxf(.0,a.shot_age-offset)
	if a.timer>0.:
		reload_at(clampf(a.clock_reload-offset/a.total_reload,0.,1.))
	elif a.switch_pending>=0 or a.exchange>0.:
		var holster=a.switch_pending>=0
		var stage=clampf(1.-(a.switch_time+offset)/.128,0.,1.) if holster else clampf(1.-(a.exchange+offset)/.192,0.,1.)
		if carbine:
			seek("allanims",0.)
			var lower=smoothstep(.0,1.,stage if holster else 1.-stage)
			position.y=-lower*.43
			rotation.x=-lower*.48
		else:
			if holster:seek("Hide",lerpf(4.1,134./30.,stage))
			else:seek("Draw",lerpf(4.5,160./30.,stage))
	elif carbine:
		seek("allanims",minf(.20,age*1.65) if age<.121 else 0.)
	else:seek("Shoot",113./30.+minf(age*1.37,10./30.))
