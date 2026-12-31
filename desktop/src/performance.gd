extends RefCounted
# The legacy hit reaction is still needed. All other actions use the supplied GLBs.
const Cast=preload("res://src/cast.gd")
var accents=[]
var kind=0
var walk_name=""
var run_name="Run_InPlace"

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
	var clip=clips[id] if id is int else Cast.takes[id]
	var at=clampf(t,0.,1.)*(clip.size()-1)
	var i=int(at)
	var a=clip[i]
	var b=clip[mini(i+1,clip.size()-1)]
	var f=at-i
	var center=a[0].lerp(b[0],f)
	if kind and id is String and Cast.extra.has(id):
		var extra=Cast.extra[id]
		var first=extra[i]
		var second=extra[mini(i+1,extra.size()-1)]
		if first.size()==Cast.ACCESSORY[kind].size():
			if accents.is_empty():accents=first.duplicate()
			for j in first.size():accents[j]=accents[j].slerp(first[j].slerp(second[j],f),w)
		elif kind==2:
			# The Mixamo rig only has native toe detail in its own walk.
			accents=[Cast.rigs[2][3][59].basis.get_rotation_quaternion(),Cast.rigs[2][3][64].basis.get_rotation_quaternion()] if w==1. else accents
	if mixed.is_empty():mixed=a.duplicate()
	mixed[0]=center if w==1. else mixed[0].lerp(center,w)
	for j in range(1,20):
		var q=a[j].slerp(b[j],f)
		mixed[j]=q if w==1. else mixed[j].slerp(q,w)
func apply(e,dt,speed):
	kind=e.model_id
	planted=false
	# One complete walk per cycle. Run_InPlace contains two complete cycles.
	walk_name=["Walk_InPlace","Walk1_InPlace","ANIMATION ZOMBIE"][(e.serial+int(e.serial/3))%3]
	var long_step=walk_name=="ANIMATION ZOMBIE"
	run=lerpf(run,smoothstep(.86 if !long_step else 1.36,2.4,speed),1.-exp(-dt*10.))
	var stride=lerpf(1.38 if long_step else .61,2.97,run)
	e.phase=fposmod(e.phase+TAU*speed*dt/stride,TAU)
	e.gait=lerpf(e.gait,smoothstep(.035,.48,speed),1.-exp(-dt*14.))
	var t=e.phase/TAU
	# Drop fully covered layers only. PXL finger tracks need a base
	# under the Oscar clip, which only carries toe detail.
	var walk_weight=1. if e.gait>.9999 else e.gait
	var sprint=1. if run*walk_weight>.9999 else run*walk_weight
	if sprint<1.:
		if walk_weight<1. or (kind==1 and long_step):
			layer("Idle",fposmod(e.clock/2.666667+.17*e.serial,1.),1.)
		layer(walk_name,fposmod(t+(.10 if long_step else 0.),1.),walk_weight)
	if sprint>0.:layer(run_name,t*.5,sprint)
	if e.swing>0.:
		var u=1.-e.swing/.81
		layer("Attack",u,smoothstep(.0,.13,u)*(1.-smoothstep(.85,1.,u)))
	mixed[0]+=e.POS[0]
	if e.stagger>0.:
		var u=1.-e.stagger/.29
		layer(4,u,sin(PI*u)*(.29 if e.hit_joint<5 else .074))
	var sk=e.bones
	sk.set_bone_pose_position(0,mixed[0])
	for j in 19:sk.set_bone_pose_rotation(j,mixed[j+1])
	# Constrain the lower sole, leaving airborne running frames intact.
	var sole=.096 if e.model_id==0 else (.086 if e.model_id==1 else .108)
	var floor_y=INF
	for tip in [15,18]:
		var xf=sk.get_bone_global_pose(tip)
		floor_y=minf(floor_y,minf((xf*Vector3(0,-sole,.16)).y,(xf*Vector3(0,-sole,-.045)).y))
	var lift=clampf(-floor_y,-.13,.14)
	if floor_y>0.:lift*=1.-run*smoothstep(.015,.09,floor_y)
	sk.set_bone_pose_position(0,mixed[0]+Vector3.UP*lift)
	# Stance constraints run in world space. Keep the captured knee pole,
	# release on toe-off, turns that exceed reach, attacks and teleportation.
	for side in 2:
		var j=13+side*3
		var foot=sk.get_bone_global_pose(j+2)
		var pt=foot.origin
		var low=minf((foot*Vector3(0,-sole,.16)).y,(foot*Vector3(0,-sole,-.045)).y)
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
		var a=knee.origin.distance_to(hip.origin)
		var b=knee.origin.distance_to(pt)
		var d=clampf(q.length(),.27,a+b-.0001)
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
func fall(e,t):
	# A brief directional authored fall blends out over the live physical pose.
	# Keep the ragdoll root, attachment points, and final impulse authoritative.
	if t>=.57 or e.crawl>.4:return
	var sk=e.bones
	var front=e.global_basis.z.dot(e.vector)>0.
	var u=t/(1.166667 if front else 1.4)
	var w=smoothstep(.0,.09,t)*(1.-smoothstep(.19,.57,t))*.59
	layer("FallingForward" if front else "FallingBack",u,1.)
	for j in 19:
		sk.set_bone_pose_rotation(j,sk.get_bone_pose_rotation(j).slerp(mixed[j+1],w))
