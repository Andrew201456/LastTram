extends RefCounted
# Optional hazard, separate from the wave roster and its win condition.
const SITE=Vector3(.16,.0,8.75)
enum { DORMANT, HOLD, HUNT, SPENT }
var z
var phase=SPENT
var remaining=0.
var age=0.
var limb=10
var ankle=Vector3.ZERO
func clear(g):
	if z:g.park(z)
	z=null
	phase=SPENT
	remaining=0.
	age=0.
func start(g,saved):
	clear(g)
	if saved.is_empty() or int(saved[0])==SPENT:return
	phase=int(saved[0])
	z=g.borrow(Vector3(saved[1],0.,saved[2]),87,false)
	z.hp=saved[3]
	z.injured=14
	z.crawl=1.
	z.rotation=Vector3.ZERO
	z.collision_layer=0
	z.collision_mask=1
	if phase==HUNT:wake()
	else:
		z.footing.visible=false
		pose(0.)
		z.actor.sync()
		z.reset_motion()
		enabled(g)
func enabled(g):
	if !z or phase!=DORMANT:return
	z.visible=g.files.opts.Intensity>0
	for a in z.regions.areas:a.collision_layer=8 if z.visible else 0
func save():
	if !z or z.hp<=0:return [SPENT,0.,0.,0.]
	return [DORMANT if phase==DORMANT else HUNT,z.position.x,z.position.z,z.hp]
func holding():
	return phase==HOLD and z!=null and z.hp>0
func wake():
	phase=HUNT
	remaining=0.
	z.stagger=.29
	z.alerted=true
	z.status="Hunt"
	z.cooldown=1.05
	z.goal=z.game.hero.position
	z.sample=0.
	z.pace=1.6
func after_hit():
	if z.hp<=0:
		phase=SPENT
		remaining=0.
	elif phase==DORMANT:wake()
func kick(g):
	if !holding():return
	g.play("boot",-5,1.08)
	wake()
	z.cooldown=1.8
	z.recoil_push=g.hero.position.direction_to(z.position).slide(Vector3.UP)*4.
func tick(g,dt):
	if !z:return
	if phase==SPENT or phase==HUNT:
		z.tick(dt)
		if z.death>10.:clear(g)
		return
	if phase==DORMANT:
		if !z.visible or g.hero.position.y>.38 or g.dive>0.:return
		var point=g.hero.position+Vector3.UP*.135
		var delta=point-z.position
		if delta.length_squared()>1.45:return
		limb=6 if delta.x>0 else 10
		ankle=point+g.hero.basis.x*(.10 if delta.x<0 else -.10)
		var shoulder=z.bones.to_global(z.bones.get_bone_global_pose(limb).origin)
		var span=z.POS[limb].distance_to(z.POS[limb+1])+z.POS[limb+1].distance_to(z.POS[limb+2])+.055
		if shoulder.distance_to(ankle)>span or g.line(shoulder,ankle,1):return
		phase=HOLD
		age=0.
		remaining=.95+g.files.opts.Intensity*.016
		g.perf.event("ankle")
		g.hero.velocity=Vector3.ZERO
		g.slide=0.
		g.dive=0.
		g.noise("cloth",shoulder,-4.,.78)
		z.call_out(1,-6.,.84)
		g.message("Ankle caught    /    "+g.display.key_name("Strike")+"  Kick free")
	var old=age
	age+=dt
	remaining-=dt
	pose(smoothstep(.0,.145,age))
	z.snapshot_pose()
	if old<.15 and age>=.15:g.damage(3+roundi(g.files.opts.Intensity*.09),z)
	if remaining<=0. or g.files.opts.Intensity==0:wake()
func pose(k):
	# The original 19-joint driver is prone with both shoulders against the road.
	var rig=z.bones
	rig.reset_bone_poses()
	rig.set_bone_pose_position(0,Vector3(0,.19+.04*k,.128))
	z.turn(0,1.572,.0,.028)
	z.turn(1,-.027*k)
	z.turn(2,-.18*k)
	z.turn(3,-.56*k,.31*(1.-k))
	z.turn(4,-.14-.68*k,.75*(1.-k))
	z.turn(13,-.04,.0,.22)
	z.turn(16,.023,.04,-.11)
	z.turn(14,.18)
	z.turn(17,.06)
	for j in [6,10]:
		var sign_x=1. if j==6 else -1.
		var a=rig.get_bone_global_pose(j).origin
		var target=Vector3(.47*sign_x,.09,.19 if j==6 else .91)
		if k>0. and j==limb:target=target.lerp(rig.to_local(ankle),k)
		var l1=z.POS[j].distance_to(z.POS[j+1])
		var l2=z.POS[j+1].distance_to(z.POS[j+2])
		var axis=a.direction_to(target)
		var d=clampf(a.distance_to(target)-.057,.095,l1+l2-.001)
		var along=(d*d+l1*l1-l2*l2)/(2.*d)
		var pole=Vector3(sign_x,.20,.02).slide(axis).normalized()
		var elbow=a+axis*along+pole*sqrt(maxf(.0,l1*l1-along*along))
		var wrist=a+axis*d
		aim(j,elbow-a)
		aim(j+1,wrist-elbow)
		aim(j+2,axis)
func aim(j,dir):
	var rig=z.bones
	var xf=rig.get_bone_global_pose(j)
	var base=z.POS[j+1]-z.POS[j] if j!=8 and j!=12 else Vector3.DOWN
	var from=(xf.basis*base).normalized()
	xf.basis=Basis(Quaternion(from,dir.normalized()))*xf.basis
	rig.set_bone_global_pose(j,xf)
