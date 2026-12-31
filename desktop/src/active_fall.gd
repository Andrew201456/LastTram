extends RefCounted
# Secondary unscaled rig. Native physics is evaluated once per physics tick.
# Sample back to the skinned rig before render interpolation, keeping the
# animation root authoritative for non-lethal impacts.
const Bounds=preload("res://src/regions.gd")
const Old=preload("res://src/fall.gd")
var driver=Skeleton3D.new()
var simulator=PhysicalBoneSimulator3D.new()
var links=[]
var point=[]
var sleeping=false
var start=0
var timer=0.
var sound=false
var selected=-1
var previous=[]
var fallback
var paused=false
var velocities=[]
func setup(z):
	driver.name="Kinetics"
	z.add_child(driver)
	driver.modifier_callback_mode_process=Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_PHYSICS
	for i in 19:
		driver.add_bone(z.NAMES[i])
		if i:driver.set_bone_parent(i,z.PARENTS[i])
		driver.set_bone_rest(i,z.bones.get_bone_rest(i))
	driver.reset_bone_poses()
	driver.add_child(simulator)
	for i in 19:
		var b=PhysicalBone3D.new()
		b.name="Body"+str(i)
		b.collision_layer=0
		b.collision_mask=1
		b.mass=Old.MASS[i]
		b.friction=.86
		b.linear_damp=.53
		b.angular_damp=3.5
		simulator.add_child(b)
		b.bone_name=z.NAMES[i]
		b.body_offset=Transform3D(Basis.IDENTITY,Bounds.axis(z,i)*.5)
		b.add_child(Bounds.volume(z,i,true))
		if i:
			b.joint_type=PhysicalBone3D.JOINT_TYPE_CONE
			b.set("joint_constraints/swing_span",24. if i<5 else (70. if i in [6,10,13,16] else 43.))
			b.set("joint_constraints/twist_span",19. if i<5 else 35.)
		links.append(b)
		point.append(Vector3.ZERO)
	simulator.physical_bones_stop_simulation()
	driver.process_mode=Node.PROCESS_MODE_DISABLED
func prime(z):
	driver.process_mode=Node.PROCESS_MODE_INHERIT
	if simulator.is_simulating_physics():simulator.physical_bones_stop_simulation()
	for i in 19:driver.set_bone_pose(i,z.bones.get_bone_pose(i))
	driver.force_update_all_bone_transforms()
	for i in 19:
		var b=links[i]
		b.global_transform=driver.global_transform*driver.get_bone_global_pose(i)*b.body_offset
		b.linear_velocity=Vector3.ZERO
		b.angular_velocity=Vector3.ZERO
	timer=0.
	start=Engine.get_physics_frames()
func impulse(z,dead):
	prime(z)
	selected=z.hit_joint
	var hit=links[selected]
	var dir=z.vector if z.vector.length_squared()>.001 else -z.global_basis.z
	if dead:
		previous.clear()
		for i in 19:previous.append(z.bones.get_bone_pose(i))
		simulator.physical_bones_start_simulation()
		for i in 19:
			var b=links[i]
			var twist=[.26,.43,.65,.16][z.death_style]*z.dying_side
			var lift=[.12,.33,-.18,.54][z.death_style]
			b.linear_velocity=z.velocity*.47+dir*(.47+smoothstep(.72,1.66,z.POS[i].y)*1.12)*z.damage_power+z.global_basis.x*twist+Vector3.UP*lift
	else:
		simulator.physical_bones_start_simulation([StringName(z.NAMES[selected])])
	var edge=(z.hit_position-hit.global_position).limit_length(.109)
	hit.apply_impulse(dir*z.damage_power*clampf(hit.mass*2.88,2.1,14.)*(1.39 if dead else 1.),edge)
	hit.angular_velocity+=hit.global_basis.x*(4. if dead else 6.)*signf(dir.dot(z.global_basis.z))
func partial(z,dt):
	if selected<0:return
	timer+=dt
	if timer>=.285:
		simulator.physical_bones_stop_simulation()
		driver.process_mode=Node.PROCESS_MODE_DISABLED
		selected=-1
		return
	var f=smoothstep(.0,.046,timer)*(1.-smoothstep(.091,.285,timer))
	for i in 19:
		var b=links[i]
		if !b.is_simulating_physics():
			driver.set_bone_pose(i,z.bones.get_bone_pose(i))
			continue
		var pivot=driver.global_basis if i==0 else links[z.PARENTS[i]].global_basis
		var q=(pivot.inverse()*b.global_basis).orthonormalized().get_rotation_quaternion()
		var base=z.bones.get_bone_pose_rotation(i)
		var arc=base.angle_to(q)
		var limit=.59 if i==selected else .21
		z.bones.set_bone_pose_rotation(i,base.slerp(q,f*.86*minf(1.,limit/maxf(.001,arc))))
func step(dt,z):
	if sleeping:return
	timer+=dt
	# Offline fast-forward may tick many times with no physics world steps.
	if timer>.06 and start==Engine.get_physics_frames() and !fallback:
		simulator.physical_bones_stop_simulation()
		fallback=Old.new()
		fallback.setup(z,z.vector,selected)
	if fallback:
		fallback.step(dt,z)
		point=fallback.point
		sleeping=fallback.sleeping
		return
	var poses=[]
	var inv=z.bones.global_transform.affine_inverse()
	var f=smoothstep(.0,.085,timer)
	for i in 19:
		var b=links[i]
		var world=b.global_transform*b.body_offset.affine_inverse()
		point[i]=world.origin
		var pose=inv*world
		pose.basis=pose.basis.orthonormalized()
		poses.append(pose)
		if i:
			pose=poses[z.PARENTS[i]].affine_inverse()*pose
			pose.origin=z.bones.get_bone_rest(i).origin
		z.bones.set_bone_pose(i,previous[i].interpolate_with(pose,f))
	if point[2].y<.32 and !sound:
		sound=true
		z.game.noise("crumple",point[2],-5,randf_range(.8,1.12))
	if timer>3.1:
		sleeping=true
		simulator.physical_bones_stop_simulation()
		driver.process_mode=Node.PROCESS_MODE_DISABLED
func retire():
	if sleeping:return
	sleeping=true
	simulator.physical_bones_stop_simulation()
	driver.process_mode=Node.PROCESS_MODE_DISABLED
func recycle():
	driver.process_mode=Node.PROCESS_MODE_DISABLED
	simulator.physical_bones_stop_simulation()
	sleeping=false
	selected=-1
	timer=0.
	sound=false
	paused=false
	velocities.clear()
	fallback=null
	previous.clear()
func pause(on,z):
	if sleeping or paused==on or !is_instance_valid(driver):return
	paused=on
	if on:
		velocities.clear()
		for b in links:velocities.append([b.global_transform,b.linear_velocity,b.angular_velocity])
		simulator.physical_bones_stop_simulation()
	elif selected>=0:
		var stamp=timer
		prime(z)
		timer=stamp
		if z.hp<=0:simulator.physical_bones_start_simulation()
		else:simulator.physical_bones_start_simulation([StringName(z.NAMES[selected])])
		for i in 19:
			links[i].global_transform=velocities[i][0]
			links[i].linear_velocity=velocities[i][1]
			links[i].angular_velocity=velocities[i][2]
