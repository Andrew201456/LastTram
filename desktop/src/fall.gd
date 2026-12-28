extends RefCounted
# Position-based articulated fall in world space. Parent links are rigid.
# Additional distances preserve torso volume and limit deep flexion.
const RAD=[.135,.139,.158,.085,.115,.115,.079,.065,.044,.115,.079,.065,.044,.093,.076,.064,.093,.076,.064,.111,.044,.044,.042,.042]
const MASS=[7.,6.,11.,2.,4.,2.,2.8,1.8,.7,2.,2.8,1.8,.7,6.,3.7,1.,6.,3.7,1.,1.,.4,.4,.4,.4]
const PARENT=[-1,0,1,2,3,2,5,6,7,2,9,10,11,0,13,14,0,16,17,4,8,12,15,18]
const CHILD=[1,2,3,4,19,6,7,8,20,10,11,12,21,14,15,22,17,18,23]
var point=[]
var last=[]
var rest=[]
var bounds=[]
var links=[]
var sleeping=false
var settled=0.
var sounded=false
var start=[]
var time=0.
func joint(a,b,strength=1.,minimum=1.,maximum=1.):
	var span=rest[a].distance_to(rest[b])
	links.append([a,b,span*minimum,span*maximum,strength,MASS[b]/(MASS[a]+MASS[b])])
func setup(actor,direction,region):
	var sk=actor.bones
	sk.force_update_all_bone_transforms()
	for i in 19:
		var pose=sk.get_bone_global_pose(i)
		start.append(pose)
		point.append(sk.to_global(pose.origin))
		rest.append(actor.POS[i])
	for tail in [Vector3(0,.098,.044),Vector3(0,-.116,0),Vector3(0,-.116,0),Vector3(0,-.046,.164),Vector3(0,-.046,.164)]:
		var i=PARENT[point.size()]
		rest.append(rest[i]+tail)
		point.append(sk.to_global(start[i]*tail))
	for i in point.size():
		if i:joint(i,PARENT[i])
		var impulse=direction*(.22+smoothstep(.76,1.7,rest[i].y)*1.31)
		if i==region:impulse+=direction*1.83
		impulse+=actor.velocity*.43+Vector3(actor.dying_side*.31,0.,0.)*rest[i].y
		last.append(point[i]-impulse/60.)
	for pair in [[0,2],[5,9],[6,10],[13,16],[1,13],[1,16],[2,4],[1,6],[1,10],[3,6],[3,10],[0,3],[2,19]]:
		joint(pair[0],pair[1],.86,.89,1.035)
	for pair in [[6,8],[10,12],[13,15],[16,18],[7,20],[11,21],[14,22],[17,23],[6,13],[10,16],[8,12],[14,17],[15,18]]:
		joint(pair[0],pair[1],.67,.43 if pair[0]<13 else .61,1.64)
	for b in actor.game.street.blocks.get_children():
		if b is CollisionShape3D and !b.disabled and b.shape is BoxShape3D:
			var box=AABB(b.global_position-b.shape.size*.5,b.shape.size)
			if box.end.y>.015 and box.grow(2.8).has_point(actor.position):bounds.append(box)
func integrate(dt,actor):
	time+=dt
	var work=0.
	for i in point.size():
		var v=(point[i]-last[i])*.99
		last[i]=point[i]
		point[i]+=v.limit_length(.153)+Vector3.DOWN*dt*dt*10.1
	for it in 5:
		for link in links:
			var i=link[0]
			var j=link[1]
			var delta=point[j]-point[i]
			var d=delta.length()
			var target=clampf(d,link[2],link[3])
			if d<.00001 or target==d:continue
			delta*=link[4]*(1.-target/d)
			point[i]+=delta*link[5]
			point[j]-=delta*(1.-link[5])
		for i in point.size():
			var r=RAD[i]
			var p=point[i]
			for b in bounds:
				var off=p-p.clamp(b.position,b.end)
				if off.length_squared()<r*r and !off.is_zero_approx():p+=off.normalized()*(r-off.length())
			if p.y<r:
				if !sounded and i<5:
					sounded=true
					actor.game.noise("crumple",p,-5,randf_range(.8,1.12))
				p.y=r
				last[i]=last[i].lerp(p,.31)
			point[i]=p
	for i in point.size():work+=point[i].distance_squared_to(last[i])
	settled=settled+dt if work<.000076 else 0.
	if settled>.24 or time>2.65:sleeping=true
var remainder=0.
func step(dt,actor):
	if sleeping:return
	remainder+=minf(dt,.068)
	while remainder>=1./60.:
		integrate(1./60.,actor)
		remainder-=1./60.
	var blend=smoothstep(.0,.137,time)
	var sk=actor.bones
	var inverse=sk.global_transform.affine_inverse()
	var poses=[]
	for i in 19:
		var c=CHILD[i]
		var dir=(inverse.basis*(point[c]-point[i])).normalized()
		var from=start[i].basis*(rest[c]-rest[i]).normalized()
		var rot=Basis(Quaternion(from.normalized(),dir))*start[i].basis
		if i==0 or i==2:
			var across=(inverse.basis*(point[13 if !i else 6]-point[16 if !i else 10])).normalized()
			if absf(across.dot(dir))<.96:
				var back=across.cross(dir).normalized()
				rot=Basis(dir.cross(back),dir,back)
		var pose=start[i].interpolate_with(Transform3D(rot,inverse*point[i]),blend)
		poses.append(pose)
		sk.set_bone_pose(i,pose if !i else poses[PARENT[i]].affine_inverse()*pose)
