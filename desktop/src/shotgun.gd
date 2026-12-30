extends Node3D
# Shotgun animated, dreamyX, CC BY 4.0. All parts stay in their GLB hierarchy.
const Library=preload("res://src/production.gd")
const SEGMENTS={
	"Fire":[0,12], "Pump":[12,34], "Reach":[34,47],
	"Insert":[47,74], "Return":[74,88], "Rack":[88,128],
	"Idle":[128,159], "Inspect":[159,180]
}
const CYCLE=.87
const EJECT=CYCLE*20./34.
const CLOSE=CYCLE*29./34.
const MUZZLE=Vector3(0,8.66,82.58)
const PORT=Vector3(-2.2,8.5,16.9)
const REST=Vector3(0,11.,6.)
const REACH=.34
const INSERT=.63
const SEATED=INSERT*11./27.
const RETURN=.29
const RACK=.85
var asset:Node3D
var player:AnimationPlayer
var source:Animation
var base:MeshInstance3D
var shell:MeshInstance3D
var pump:MeshInstance3D
var skeleton:Skeleton3D
var active=""
var phase=0.
var travel=0.
var left_contact:Vector3
var right_contact:Vector3
var port_at_pump:Transform3D
var neutral:Transform3D
var prev_action=""
var blend_from=Transform3D.IDENTITY
var blend_left=0.
var shown=Transform3D.IDENTITY
var pickup_offset=Vector3.ZERO
var shell_rest:Vector3

func mount():
	asset=Library.instance("shotgun_animated")
	add_child(asset)
	player=asset.find_children("*","AnimationPlayer",true,false)[0]
	skeleton=asset.find_children("*","Skeleton3D",true,false)[0]
	base=asset.find_child("Object_11",true,false)
	shell=asset.find_child("Object_20",true,false)
	shell_rest=shell.position
	pump=asset.find_child("Object_23",true,false)
	var facing=Basis(Vector3.UP,PI).scaled(Vector3.ONE*.01)
	asset.transform=Transform3D(facing,-(facing*REST))
	source=player.get_animation("allanims")
	var clips=AnimationLibrary.new()
	for label in SEGMENTS:
		var interval=SEGMENTS[label]
		clips.add_animation(label,slice_clip(interval[0]/30.,interval[1]/30.))
	player.add_animation_library("Shotgun",clips)
	clip("Pump",8./22.)
	port_at_pump=body_pose()
	reset()
	neutral=body_pose()
	left_contact=pump.to_local(skeleton.to_global(skeleton.get_bone_global_pose(4).origin))
	right_contact=base.to_local(skeleton.to_global(skeleton.get_bone_global_pose(28).origin))

func slice_clip(start,finish):
	# Preserve interior keys, interpolation modes, paths and transitions.
	var copy=source.duplicate(true)
	copy.loop_mode=Animation.LOOP_NONE
	copy.length=finish-start
	for track in source.get_track_count():
		for k in range(copy.track_get_key_count(track)-1,-1,-1):
			copy.track_remove_key(track,k)
		for edge in [start,finish]:
			var value
			match source.track_get_type(track):
				Animation.TYPE_POSITION_3D:value=source.position_track_interpolate(track,edge)
				Animation.TYPE_ROTATION_3D:value=source.rotation_track_interpolate(track,edge)
				Animation.TYPE_SCALE_3D:value=source.scale_track_interpolate(track,edge)
				_:assert(false,"Unknown shotgun channel")
			copy.track_insert_key(track,edge-start,value)
		for k in source.track_get_key_count(track):
			var t=source.track_get_key_time(track,k)
			if t>start+.000001 and t<finish-.000001:
				copy.track_insert_key(track,t-start,source.track_get_key_value(track,k),source.track_get_key_transition(track,k))
	return copy

func clip(label,fraction):
	if pickup_offset!=Vector3.ZERO:
		skeleton.set_bone_pose_position(2,skeleton.get_bone_pose_position(2)-pickup_offset)
		pickup_offset=Vector3.ZERO
		shell.position=shell_rest
	if active!=label:
		active=label
		player.play("Shotgun/"+label,0.)
	phase=clampf(fraction,0.,1.)
	player.seek(player.current_animation_length*phase,true)
	# Suppress the authored one-frame relocation from tube to offscreen hand.
	shell.visible=label=="Insert" and phase>=1./27. and phase<12./27.

func reset():
	prev_action=""
	blend_left=0.
	travel=0.
	transform=Transform3D.IDENTITY
	clip("Idle",0.)
	shown=body_pose()

func body_pose():
	return get_parent().global_transform.affine_inverse()*base.global_transform
func point(p):
	return get_parent().to_local(base.to_global(p))
func begin_reload():
	travel=0.

func reload_pose(elapsed,count,empty):
	if elapsed<REACH:
		clip("Reach",elapsed/REACH)
		return
	var t=elapsed-REACH
	if t<count*INSERT:
		clip("Insert",fposmod(t,INSERT)/INSERT)
		return
	t-=count*INSERT
	if t<RETURN or !empty:
		clip("Return",t/RETURN)
	else:
		var rack=clampf((t-RETURN)/RACK,0.,1.)
		clip("Rack",rack)
		var arc=smoothstep(0.,.29,rack)*(1.-smoothstep(.46,.93,rack))
		var current=body_pose()
		transform=current.interpolate_with(neutral,.66*arc)*current.affine_inverse()
		position+=Vector3(.008,.04,-.045)*arc

func present(arms,offset,dt):
	transform=Transform3D.IDENTITY
	var action="idle"
	var age=maxf(0.,arms.shot_age-offset)
	if arms.timer>0.:
		action="reload"
		reload_pose(maxf(0.,arms.total_reload-arms.timer-offset)/arms.feed_scale,arms.feed_count,arms.empty)
	elif arms.switch_pending>=0 or arms.exchange>0. or (arms.first>0. and age>.45):
		action="draw"
		clip("Idle",0.)
		var down=clampf((arms.first+offset)/.67,0.,1.)
		if arms.switch_pending>=0:down=1.-clampf((arms.switch_time+offset)/.128,0.,1.)
		elif arms.exchange>0.:down=clampf((arms.exchange+offset)/.192,0.,1.)
		down=smoothstep(0.,1.,down)
		position=Vector3(.028,-.47,.07)*down
		rotation=Vector3(-.84,.17,-.27)*down
	elif age<CYCLE:
		action="cycle"
		var f=age*34./CYCLE
		if f<12.:clip("Fire",f/12.)
		else:clip("Pump",(f-12.)/22.)
		position.z-=arms.weight*.046*(1.-smoothstep(.03,.27,age))*smoothstep(0.,.026,age)
	elif arms.inspect>0.:
		action="inspect"
		var k=smoothstep(0.,1.,clampf(1.-(arms.inspect+offset)/2.5,0.,1.))
		clip("Inspect",k)
		var arc=sin(PI*k)
		var current=body_pose()
		transform=current.interpolate_with(neutral,.22*arc)*current.affine_inverse()
		position+=Vector3(.067,-.023,-.15)*arc
	else:
		travel=fposmod(travel+dt*.34,1.)
		clip("Idle",travel)
		var correction=neutral*body_pose().affine_inverse()
		transform=Transform3D.IDENTITY.interpolate_with(correction,arms.weight)
	# Smooth interruption of breathing or inspection as one assembly.
	if prev_action!=action:
		blend_left=0.
		if (prev_action in ["inspect","idle"] and action!="draw") or (prev_action=="draw" and action=="cycle"):
			blend_from=shown*body_pose().affine_inverse()
			blend_left=.095
		prev_action=action
	if blend_left>0.:
		blend_left=maxf(0.,blend_left-dt)
		transform=Transform3D.IDENTITY.interpolate_with(blend_from,smoothstep(0.,.095,blend_left))*transform
	stabilise()
	shown=body_pose()

func stabilise():
	# Carry the receiving hand and shell together below the camera at pickup.
	# Restore the local offsets before the next seek, even on a repeated frame.
	var dip=0.
	if active=="Reach":dip=smoothstep(.56,1.,phase)
	if active=="Insert":
		dip=1.-smoothstep(.043,.235,phase)+smoothstep(.74,1.,phase)
	if active=="Return":dip=1.-smoothstep(0.,.46,phase)
	if dip>0.:
		var offset=get_parent().get_parent().global_basis*Vector3.DOWN*.205*dip
		var parent=skeleton.get_bone_global_pose(skeleton.get_bone_parent(2))
		pickup_offset=(skeleton.global_basis*parent.basis).inverse()*offset
		skeleton.set_bone_pose_position(2,skeleton.get_bone_pose_position(2)+pickup_offset)
		shell.global_position+=offset
	# Sparse rotation tracks can pull the wrist off its contact between keys.
	# Translate the entire articulated chain by the residual in skeleton space.
	contact_offset(26,28,base.to_global(right_contact))
	if active not in ["Reach","Insert","Return"]:
		contact_offset(2,4,pump.to_global(left_contact))

func contact_offset(arm,wrist,target):
	var delta=skeleton.to_local(target)-skeleton.get_bone_global_pose(wrist).origin
	if delta.length_squared()<.000001 or delta.length_squared()>1.44:return
	var pose=skeleton.get_bone_global_pose(arm)
	pose.origin+=delta
	skeleton.set_bone_global_pose(arm,pose)

func eject(game):
	var carrier=Node3D.new()
	game.add_child(carrier)
	var mesh=MeshInstance3D.new()
	mesh.mesh=shell.mesh
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	carrier.add_child(mesh)
	mesh.scale=Vector3.ONE*.01
	mesh.position=-mesh.mesh.get_aabb().get_center()*.01
	var anchor=get_parent().global_transform*port_at_pump
	carrier.global_transform=Transform3D(anchor.basis.orthonormalized(),anchor*PORT)
	var velocity=game.eye.global_basis*Vector3(randf_range(1.7,2.4),randf_range(1.2,1.65),.37)
	game.effects.discard(game,carrier,Vector3.ZERO,mesh.mesh.get_aabb().size*.01,velocity+game.hero.velocity*.45,Vector3(17.,-11.,26.),.013,4.,"shell")
