extends RefCounted
# Converted CMU takes. A frame stores pelvis displacement and 19 parent-local rotations.
static var clips=[]
static func load_bank():
	if !clips.is_empty():return
	var f=FileAccess.open("res://models/performances.bin",FileAccess.READ)
	for c in 7:
		var clip=[]
		for row in f.get_32():
			var a=f.get_buffer(316).to_float32_array()
			var frame=[Vector3(a[0],a[1],a[2])]
			for j in range(3,79,4):frame.append(Quaternion(a[j],a[j+1],a[j+2],a[j+3]).normalized())
			clip.append(frame)
		clips.append(clip)
var mixed=[]
var planted=false
var locks=[null,null]
var run=0.
func layer(id,t,w):
	if w<=.00001:return
	var clip=clips[id]
	var at=clampf(t,0.,1.)*(clip.size()-1)
	var i=int(at)
	var a=clip[i]
	var b=clip[mini(i+1,clip.size()-1)]
	var f=at-i
	var center=a[0].lerp(b[0],f)
	if mixed.is_empty():mixed=a.duplicate()
	mixed[0]=center if w==1. else mixed[0].lerp(center,w)
	for j in range(1,20):
		var q=a[j].slerp(b[j],f)
		mixed[j]=q if w==1. else mixed[j].slerp(q,w)
func apply(e,dt,speed):
	planted=false
	var limping=e.injured>=13 or e.serial_kind in [1,2,7]
	run=lerpf(run,smoothstep(1.25,2.52,speed),1.-exp(-dt*9.))
	var stride=lerpf(.88 if limping else .78,2.69,run)
	e.phase=fposmod(e.phase+TAU*speed*dt/stride,TAU)
	e.gait=lerpf(e.gait,smoothstep(.04,.77,speed),1.-exp(-dt*14.))
	var t=e.phase/TAU
	layer(0,fposmod(.21*e.clock+.17*e.serial,1.),1.)
	layer(6 if limping else 1,t,e.gait)
	layer(2,fposmod(t+.638,1.),run*e.gait)
	if e.swing>0.:
		var u=1.-e.swing/.81
		layer(3,u,smoothstep(.0,.24,u)*(1.-smoothstep(.72,1.,u)))
	if e.stagger>0.:
		var u=1.-e.stagger/.29
		layer(4,u,sin(PI*u)*(.29 if e.hit_joint<5 else .074))
	var sk=e.bones
	sk.set_bone_pose_position(0,mixed[0])
	for j in 19:sk.set_bone_pose_rotation(j,mixed[j+1])
	# Stance constraints run in world space. Keep the captured knee pole,
	# release on toe-off, turns that exceed reach, attacks and teleportation.
	for side in 2:
		var j=13+side*3
		var foot=sk.get_bone_global_pose(j+2)
		var pt=foot.origin
		var low=minf((foot*Vector3(0,-.096,.18)).y,(foot*Vector3(0,-.096,-.045)).y)
		var here=sk.to_global(pt)
		if low>.043 or e.swing>0. or e.stagger>0. or speed<.055:
			locks[side]=null
			continue
		if locks[side]==null:
			if low>.013:continue
			locks[side]=here
			planted=true
		if locks[side].distance_to(here)>.185:
			locks[side]=null
			continue
		var to=sk.to_local(locks[side])
		to.y=pt.y-clampf(low,-.05,.023)
		to=pt.lerp(to,1.-smoothstep(.014,.043,low))
		var hip=sk.get_bone_global_pose(j)
		var knee=sk.get_bone_global_pose(j+1)
		var q=to-hip.origin
		var d=clampf(q.length(),.27,.832)
		var a=knee.origin.distance_to(hip.origin)
		var b=knee.origin.distance_to(pt)
		var along=(a*a-b*b+d*d)/(2.*d)
		var axis=q.normalized()
		var pole=(knee.origin-hip.origin).slide(axis)
		if pole.length_squared()<.00002:pole=Vector3.BACK.slide(axis)
		var bend=axis*along+pole.normalized()*sqrt(maxf(.0,a*a-along*along))
		var upper=Basis(Quaternion((knee.origin-hip.origin).normalized(),bend.normalized()))*hip.basis
		var lower=Basis(Quaternion((pt-knee.origin).normalized(),(axis*d-bend).normalized()))*knee.basis
		sk.set_bone_pose_rotation(j,(sk.get_bone_global_pose(0).basis.inverse()*upper).get_rotation_quaternion())
		sk.set_bone_pose_rotation(j+1,(upper.inverse()*lower).get_rotation_quaternion())
		sk.set_bone_pose_rotation(j+2,(lower.inverse()*foot.basis).get_rotation_quaternion())
func fall(sk,t):
	if t>=.36:return
	var u=t/.36
	var w=smoothstep(.0,.3,u)*(1.-smoothstep(.42,1.,u))*.52
	layer(5,u,1.)
	for j in 19:
		sk.set_bone_pose_rotation(j,sk.get_bone_pose_rotation(j).slerp(mixed[j+1],w))
