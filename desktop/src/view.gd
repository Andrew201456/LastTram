extends Node3D
# AKM / BURNER. All authoring times are samples of the original Scene at 60 Hz.
const Library=preload("res://src/production.gd")
const MUZZLE=Vector3(0,0,.494)
const PORT=Vector3(-.023,.014,.025)
const EVENTS=[455.,490.,568.,674.]
const LH=37
const RH=15
var rifle:Node3D
var hands:Skeleton3D
var gun:Skeleton3D
var anim:AnimationPlayer
var receiver:BoneAttachment3D
var palm:BoneAttachment3D
var socket:Marker3D
var grip:Marker3D
var belt:Marker3D
var left:Marker3D
var right:Marker3D
var lt:Marker3D
var rt:Marker3D
var brass:MeshInstance3D
var mag:MeshInstance3D
var spare:MeshInstance3D
var grasp=[]
var poses={}
var last=-1.
var event_count=0
var max_transfer_error=0.
var max_transfer_angle=0.
var reference=[]
var local_rest=[]
var gloves
func marker(host,label):
	var n=Marker3D.new()
	n.name=label
	host.add_child(n)
	return n
func attachment(sk,i,label):
	var n=BoneAttachment3D.new()
	n.name=label
	sk.add_child(n)
	n.bone_idx=i
	n.transform=sk.get_bone_global_pose(i)
	return n
func wrist(id):
	return socket.global_transform.affine_inverse()*hands.global_transform*hands.get_bone_global_pose(id)
func seek(frame):
	# The GLB omits static position/scale tracks. Reset constrained local
	# channels so an IK correction cannot feed back into the next sample.
	for i in [3,4,7,8,14,15,36,37]:
		hands.set_bone_pose(i,local_rest[i])
	for i in range(16,58):
		if i!=36 and i!=37:hands.set_bone_pose_rotation(i,local_rest[i].basis.get_rotation_quaternion())
	anim.seek(frame/60.,true)
	# BoneAttachment normally synchronises at end of frame. We also evaluate
	# between frames, at exact contact events, before reparenting.
	receiver.transform=gun.get_bone_global_pose(1)
func mount():
	rifle=Library.instance("akm_fps_animation")
	add_child(rifle)
	var rigs=rifle.find_children("*","Skeleton3D",true,false)
	hands=rigs[0]
	gun=rigs[1]
	anim=rifle.find_children("*","AnimationPlayer",true,false)[0]
	anim.play("Scene")
	for i in 58:local_rest.append(hands.get_bone_pose(i))
	var parts=gun.find_children("*","MeshInstance3D",true,false)
	mag=parts[2]
	receiver=attachment(gun,1,"Receiver")
	palm=attachment(hands,LH,"SupportPalm")
	socket=marker(receiver,"MagazineSocket")
	socket.transform=mag.skin.get_bind_pose(1)
	grip=marker(palm,"MagazineGrip")
	left=marker(socket,"LeftHandGrip")
	right=marker(socket,"RightHandGrip")
	lt=marker(self,"LeftHandIKTarget")
	rt=marker(self,"RightHandIKTarget")
	belt=marker(self,"SparePouch")
	# Pocket stays below the camera, independent of receiver tilt.
	belt.transform=Transform3D(Basis(Vector3.UP,PI)*Basis(Vector3.RIGHT,.16),Vector3(-.115,-.44,-.114))
	for f in [360,423,454,481,616,670,705]:
		seek(f)
		if f==360:
			for i in 58:reference.append(Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)*wrist(i))
		var joints=[]
		for j in 58:joints.append(hands.get_bone_pose_rotation(j))
		poses[f]=[wrist(LH),wrist(RH),joints]
	left.transform=poses[360][0]
	right.transform=poses[360][1]
	grasp=[poses[454][0],poses[670][0]]
	# One rigid joint per mesh, 100% weight on every vertex. Bind these
	# instances to actual scene nodes instead of applying skin motion twice.
	# Keep both the original mesh buffers and Skin resources intact.
	mag.reparent(socket,true)
	mag.skeleton=NodePath("")
	mag.transform=Transform3D.IDENTITY
	var round_mesh=parts[1]
	round_mesh.reparent(mag,true)
	round_mesh.skeleton=NodePath("")
	round_mesh.transform=Transform3D.IDENTITY
	# The game spawns a physical casing, so suppress the baked ejection.
	brass=parts[0]
	brass.visible=false
	sample("Shoot",0.)
func point(p):
	return get_parent().to_local(socket.to_global(p))
func reset():
	if is_instance_valid(spare):spare.free()
	spare=null
	if mag.get_parent()!=socket:mag.reparent(socket,true)
	mag.transform=Transform3D.IDENTITY
	last=-1.
func begin_reload():
	reset()
	event_count=0
	max_transfer_error=0.
	max_transfer_angle=0.
	spare=mag.duplicate()
	belt.add_child(spare)
	spare.transform=Transform3D.IDENTITY
	last=395.
func transfer(item,host):
	var before=item.global_transform
	max_transfer_error=maxf(max_transfer_error,before.origin.distance_to(host.global_position))
	max_transfer_angle=maxf(max_transfer_angle,before.basis.orthonormalized().get_rotation_quaternion().angle_to(host.global_basis.orthonormalized().get_rotation_quaternion()))
	item.reparent(host,true)
	# Rounding in the float world transform can otherwise accumulate over reloads.
	if item.position.length()<.0001 and item.basis.get_rotation_quaternion().angle_to(Quaternion.IDENTITY)<.002:
		item.transform=Transform3D.IDENTITY
func contact(f):
	event_count+=1
	if f==455.:
		transfer(mag,grip)
	elif f==490.:
		var game=get_parent().game
		var old=mag
		mag=spare
		spare=null
		old.layers=1
		old.get_child(0).visible=false
		var v=game.hero.velocity*.49+game.eye.global_basis*Vector3(-.47,-1.15,-.66)
		var box=old.mesh.get_aabb()
		game.effects.discard(game,old,box.get_center(),box.size,v,Vector3(3.2,1.3,-4.1),.29,6.,"magfloor")
	elif f==568.:
		transfer(mag,grip)
	elif f==674.:
		transfer(mag,socket)
func reload_at(t):
	var f=lerpf(395.,720.,clampf(t,0.,1.))
	if last<0.:begin_reload()
	if f<last:return
	# Dispatch crossings, including every event missed on a slow frame.
	for tick in EVENTS:
		if last<tick and tick<=f:
			pose(tick,true)
			contact(tick)
	pose(f,true)
	last=f
func sample(clip,t):
	var f=360.
	if clip=="Take":f=60.*clampf(t/.625,0.,1.)
	elif clip=="Hide":f=1240.+60.*clampf(t/.625,0.,1.)
	elif t>0. and t<.24:f=768.+t*175.
	pose(f,false)
func pose(f,reloading):
	seek(f)
	# Remove exported camera movement from the weapon only. ADS, bob,
	# inertia and kick are applied once to the complete constrained rig.
	var raw=global_transform.affine_inverse()*socket.global_transform
	var desired=Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)
	if f<60. or f>=1240.:
		var k=smoothstep(0.,60.,60.-f if f<60. else f-1240.)
		desired=Transform3D(Basis.from_euler(Vector3(-.56,.36,.19)*k),Vector3(-.08,-.28,.08)*k)*desired
	rifle.transform=desired*raw.affine_inverse()*rifle.transform
	rt.global_transform=right.global_transform
	lt.global_transform=left.global_transform
	var hand_guard=1.
	var old_hold=0.
	var new_hold=0.
	var reach=0.
	if reloading:
		var proposed=wrist(LH)
		belt.global_transform=get_parent().get_parent().global_transform*Transform3D(Basis(Vector3.UP,PI)*Basis(Vector3.RIGHT,.16),Vector3(-.115,-.44,-.114))
		var pocket=socket.global_transform.affine_inverse()*belt.global_transform*grasp[1]
		hand_guard=1.-smoothstep(396.,414.,f)+smoothstep(706.,720.,f)
		old_hold=smoothstep(431.,451.,f)*(1.-smoothstep(483.,497.,f))
		new_hold=smoothstep(550.,566.,f)*(1.-smoothstep(681.,700.,f))
		reach=smoothstep(482.,492.,f)*(1.-smoothstep(550.,565.,f))
		if f<464.:
			proposed=proposed.interpolate_with(grasp[0],smoothstep(420.,440.,f))
		elif f>=481. and f<616.:
			# Hand-authored wrist waypoints: clear the magwell, release,
			# retract with open fingers, reach the pouch, then lift.
			var out_pose=poses[481][0]
			var low=out_pose.translated(Vector3(.043,-.055,0.))
			var clear=pocket.translated(Vector3(.104,-.041,.025))
			var rise=poses[616][0].translated(Vector3(.049,-.143,-.035))
			if f<490.:proposed=out_pose.interpolate_with(low,smoothstep(481.,490.,f))
			elif f<533.:proposed=low.interpolate_with(clear,smoothstep(490.,533.,f))
			elif f<550.:proposed=clear.interpolate_with(pocket,smoothstep(533.,550.,f))
			elif f<570.:proposed=pocket
			elif f<601.:proposed=pocket.interpolate_with(rise,smoothstep(570.,601.,f))
			else:proposed=rise.interpolate_with(poses[616][0],smoothstep(601.,616.,f))
		elif f>=660.:
			proposed=proposed.interpolate_with(grasp[1],smoothstep(660.,669.,f)*(1.-smoothstep(683.,698.,f)))
		lt.global_transform=socket.global_transform*proposed.interpolate_with(left.transform,hand_guard)
	grip.transform=grasp[1 if reloading and f>500. else 0].affine_inverse()
	# Use a single chest pose in camera space. The source camera rolls
	# during the exchange, which would otherwise rotate the sleeve into view.
	var frame=hands.global_transform.affine_inverse()*get_parent().get_parent().global_transform
	for i in [1,2,6]:
		hands.set_bone_global_pose(i,frame*reference[i].translated(Vector3(0,-.17,-.265)))
	solve(7,8,14,RH,rt,frame)
	solve(3,4,36,LH,lt,frame)
	# Independent local constraints on each MCP, PIP and DIP. Keep the
	# authored trigger finger free on shots and indexed during reload.
	for digit in 5:
		for joint in 3:
			var r=16+4*digit+joint
			var l=38+4*digit+joint
			if digit!=1 or (!reloading and f==360.):
				hands.set_bone_pose_rotation(r,poses[360][2][r])
			var q=hands.get_bone_pose_rotation(l)
			q=q.slerp(poses[360][2][l],hand_guard)
			q=q.slerp(poses[454][2][l],old_hold)
			q=q.slerp(poses[670][2][l],new_hold)
			q=q.slerp(poses[423][2][l],reach)
			hands.set_bone_pose_rotation(l,q)
	palm.transform=hands.get_bone_global_pose(LH)
	if gloves:gloves.sync()
func solve(upper,fore,helper,wrist_id,target,frame):
	var side=-1. if wrist_id==LH else 1.
	var a=frame*reference[upper]
	var b=frame*reference[fore]
	var c=frame*reference[wrist_id]
	var fore_src=hands.get_bone_global_pose(fore)
	var hand_src=hands.get_bone_global_pose(wrist_id)
	var goal=hands.global_transform.affine_inverse()*target.global_transform
	var u=b.origin-a.origin
	var v=c.origin-b.origin
	# Choose an elbow pole behind the wrist in camera space. This keeps
	# the forearm behind the grip even with a short stock or a wide FOV.
	var away=Vector3(-.46,-.57,.69) if side<0. else Vector3(.66,-.28,.72)
	var arm_axis=frame.basis*away.normalized()
	if side<0.:
		var natural=-goal.basis.y.normalized()
		arm_axis=arm_axis.lerp(natural,.47).normalized()
	var preferred=goal.origin+arm_axis*v.length()
	var shoulder=frame*Vector3(.19*side,-.182,.035)
	a.origin=preferred+preferred.direction_to(shoulder)*u.length()
	var direction=a.origin.direction_to(goal.origin)
	var pole=(preferred-a.origin).slide(direction).normalized()
	var d=clampf(a.origin.distance_to(goal.origin),absf(u.length()-v.length())+.0001,u.length()+v.length()-.0001)
	# Shoulder protraction at full extension. Never stretch a forearm.
	a.origin=goal.origin-direction*d
	var x=(d*d+u.length_squared()-v.length_squared())/(2.*d)
	var elbow=a.origin+direction*x+pole*sqrt(maxf(0.,u.length_squared()-x*x))
	a.basis=Basis(Quaternion(u.normalized(),a.origin.direction_to(elbow)))*a.basis
	# Keep authored wrist twist as the support hand turns over.
	var twist=goal.basis*hand_src.basis.inverse()
	var axis=twist*fore_src.basis.y.normalized()
	b.basis=Basis(Quaternion(axis.normalized(),elbow.direction_to(goal.origin)))*twist*fore_src.basis
	b.origin=elbow
	hands.set_bone_global_pose(upper,a)
	hands.set_bone_global_pose(fore,b)
	hands.set_bone_global_pose(helper,goal*hands.get_bone_pose(wrist_id).affine_inverse())
	hands.set_bone_global_pose(wrist_id,goal)
