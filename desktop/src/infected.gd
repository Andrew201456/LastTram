extends CharacterBody3D
const Form=preload("res://src/foundry.gd")
# Local neutral positions for a 19-joint, +Z facing biped. Hands include fingers.
const NAMES=["Pelvis","Lumbar","Thorax","Neck","Skull","Clavicle.L","Humerus.L","Forearm.L","Hand.L","Clavicle.R","Humerus.R","Forearm.R","Hand.R","Thigh.L","Shin.L","Foot.L","Thigh.R","Shin.R","Foot.R"]
const PARENTS=[-1,0,1,2,3,2,5,6,7,2,9,10,11,0,13,14,0,16,17]
var POS=[
	Vector3(0,.944,0),Vector3(0,1.08,0),Vector3(0,1.285,0),Vector3(0,1.542,0),Vector3(0,1.629,.032),
	Vector3(.066,1.47,0),Vector3(.229,1.461,0),Vector3(.247,1.148,0),Vector3(.253,.865,.015),
	Vector3(-.066,1.47,0),Vector3(-.229,1.461,0),Vector3(-.247,1.148,0),Vector3(-.253,.865,.015),
	Vector3(.105,.935,0),Vector3(.115,.518,0),Vector3(.12,.10,0),
	Vector3(-.105,.935,0),Vector3(-.115,.518,0),Vector3(-.12,.10,0)]
const VOICE=[.99,.91,.86,.73,1.18,.92,1.06,.78]
var footing:MeshInstance3D
var actor=preload("res://src/puppet.gd").new()
const Cast=preload("res://src/cast.gd")
var model_id=-1
static func prepare(host):
	Cast.prepare(host)
	preload("res://src/performance.gd").load_bank()
var upper=preload("res://src/upper.gd").new()
var regions=preload("res://src/regions.gd").new()
var physics
var injured=-1
var sections=preload("res://src/sections.gd").new()
var crawl=0.
var damage_power=1.
var death_style=0
func crawl_pose(dt):
	crawl=move_toward(crawl,1.,dt*1.65)
	var k=smoothstep(0.,1.,crawl)
	var t=clock*4.55
	var root=bones.get_bone_pose_position(0)
	bones.set_bone_pose_position(0,root.lerp(Vector3(.048*sin(t),.192+.023*absf(sin(t)),0.),k))
	for i in [0,1,2,3,4,6,7,10,11,13,14,16,17]:
		var aim=Vector3.ZERO
		var cycle=sin(t+(PI if i in [10,11,16,17] else 0.))
		match i:
			0:aim=Vector3(1.38,.075*sin(t),.06*cos(t))
			1:aim.x=-.06
			2:aim=Vector3(-.21,.17*sin(t),.045)
			3:aim.x=-.58
			4:aim.x=-.49
			6,10:aim=Vector3(-2.01-.44*cycle-.37*sin(PI*swing/.81),.0,.34 if i==6 else -.34)
			7,11:aim.x=-.72+.44*cycle
			13,16:aim=Vector3(.09,.0,(.185+.08*cycle)*(1. if i==13 else -1.))
			14,17:aim.x=.11+.06*cycle
		bones.set_bone_pose_rotation(i,bones.get_bone_pose_rotation(i).slerp(Quaternion.from_euler(aim),k))

var quirk=0.
var hitstop=0.
var recoil_push=Vector3.ZERO
var hit_position=Vector3.ZERO
var capture=preload("res://src/performance.gd").new()
var voice=.0
var hit_joint=2
var vector=Vector3.ZERO
var corpse
var wounds=[]
var serial_kind=0
var impact_timer=.0
var breathing=0.
var pitch_profile=1.
func call_out(n,volume,rate):
	voice=.9
	for i in 5:
		var id="voice"+str((n+i)%5)
		if game.positional.any(func(a):return a.playing and a.stream==game.sfx[id]):continue
		game.noise(id,position+Vector3.UP*1.53,volume,rate*pitch_profile,self)
		return
	voice=.0
var bones=Skeleton3D.new()
var body
var game
var serial=0
var hp=85
var pace=1.6
var clock=0.
var phase=0.
var gait=0.
var status="Roam"
var home=Vector3.ZERO
var goal=Vector3.ZERO
var memory=0.
var sample=0.
var trail=[]
var death=0.
var cooldown=.44
var swing=0.
var landed=false
var stagger=0.
var visible_now=false
# Only the presentation rig moves between ticks. Gameplay uses the fixed-step
# character transform. Restore the authoritative joint state before a hit or fall.
var prev_pose:Array[Transform3D]=[]
var next_pose:Array[Transform3D]=[]
var prev_root:Transform3D
var next_root:Transform3D
var rig_rest:Transform3D
var on_screen_pose=false
var settled_pose=false
func reset_motion():
	rig_rest=bones.transform
	prev_root=global_transform
	next_root=prev_root
	prev_pose.resize(bones.get_bone_count())
	next_pose.resize(prev_pose.size())
	for i in next_pose.size():
		next_pose[i]=bones.get_bone_pose(i)
		prev_pose[i]=next_pose[i]
	on_screen_pose=false
func physics_pose():
	if !on_screen_pose:return
	bones.transform=rig_rest
	for i in next_pose.size():bones.set_bone_pose(i,next_pose[i])
	on_screen_pose=false
func snapshot_pose():
	var hold=prev_pose
	prev_pose=next_pose
	next_pose=hold
	prev_root=next_root
	next_root=global_transform
	var jump=prev_root.origin.distance_squared_to(next_root.origin)>1.
	if jump:prev_root=next_root
	for i in next_pose.size():
		next_pose[i]=bones.get_bone_pose(i)
		if jump:prev_pose[i]=next_pose[i]
# Only skip the duplicate render pass, never the physics or hitbox pose.
func in_view(camera:Transform3D,half_width:float):
	if corpse or wounds or injured>=13:return true
	var v=camera*(global_position+Vector3.UP)
	return v.z<2.1 and absf(v.x)<maxf(-v.z,.0)*half_width+2.1*(1.+half_width)
func present(alpha:float):
	if next_pose.is_empty() or settled_pose:return
	if corpse and corpse.sleeping:
		physics_pose()
		actor.sync()
		settled_pose=true
		return
	var f=clampf(alpha,0.,1.)
	bones.global_transform=prev_root.interpolate_with(next_root,f)*rig_rest
	for i in next_pose.size():
		bones.set_bone_pose(i,prev_pose[i].interpolate_with(next_pose[i],f))
	actor.sync()
	ground_contact()
	if wounds:update_wounds()
	on_screen_pose=true
var alerted=false
var reach=1.66
var strength=12
var step_offset=0.
var voice_time=1.
var stuck=0.
var checkpoint=Vector3.ZERO
var dying_side=1.
var count_hit=0
var standby
var intact
var initial_cast
func park():
	physics_pose()
	if physics:
		physics.recycle()
		physics=null
	corpse=null
	visible=false
	collision_mask=0
	collision_layer=0
	regions.disable()
	upper.graph.active=false
	if sections.detached:
		body.mesh=intact
		for item in sections.panels:
			if item!=body and model_id!=1:item.queue_free()
		for item in sections.caps:item.queue_free()
		sections=preload("res://src/sections.gd").new()
	for mesh in actor.skeleton.find_children("*","MeshInstance3D",true,false):
		if mesh.is_queued_for_deletion():continue
		mesh.transparency=0.
		mesh.visible=true
	body.cast_shadow=initial_cast
	for i in wounds.size():
		for mesh in (actor.meshes if model_id else [body]):mesh.set_instance_shader_parameter("trauma"+str(i),Vector4.ZERO)
	wounds.clear()
func spawn(world,p,n,rush):
	visible=false
	if body:
		footing.visible=true
		upper.graph.active=true
		upper.blend=0.
		for a in regions.areas:a.collision_layer=8
		velocity=Vector3.ZERO
		hp=85
		strength=12
		stuck=0.
		swing=0.
		recoil_push=Vector3.ZERO
		status="Roam"
		alerted=false
		visible_now=false
		cooldown=.44
		hitstop=0.
		landed=false
		death=0.
		death_style=0
		wounds.clear()
		gait=0.
		stagger=0.
		injured=-1
		crawl=0.
		hit_joint=2
		vector=Vector3.ZERO
		hit_position=Vector3.ZERO
		damage_power=1.
		impact_timer=0.
		memory=0.
		breathing=0.
		step_offset=0.
		count_hit=0
		voice=0.
		trail.clear()
		settled_pose=false
		on_screen_pose=false
		bones.transform=rig_rest
		bones.reset_bone_poses()
		capture.locks=[null,null]
		capture.run=0.
	sample=(n%6)*.014
	game=world
	serial=n
	serial_kind=n%8
	pitch_profile=VOICE[serial_kind]
	home=p
	goal=p+Vector3(0,0,2.)
	position=p
	clock=n*.719
	voice_time=randf_range(.5,3.8)
	checkpoint=p
	phase=clock
	pace=1.11+.22*(n%5)
	if serial_kind==4:pace=3.41
	if serial_kind in [1,2]:pace*=.81
	if serial_kind in [3,5]:
		hp=137
		strength=19
		pace=1.34
	if rush:
		status="Hunt"
		goal=game.hero.position
		memory=8.
		alerted=true
	collision_layer=2
	collision_mask=7
	if !body:
		model_id=n%3
		if model_id:
			POS=Cast.rigs[model_id][1]
			actor=Cast.new()
			actor.kind=model_id
			actor.details=capture
		var hitbox=CollisionShape3D.new()
		hitbox.shape=CapsuleShape3D.new()
		hitbox.shape.height=1.846
		hitbox.shape.radius=.327
		hitbox.position.y=.927
		add_child(hitbox)
		add_child(bones)
		for i in NAMES.size():
			bones.add_bone(NAMES[i])
			var offset=POS[i]
			if i>0:
				bones.set_bone_parent(i,PARENTS[i])
				offset-=POS[PARENTS[i]]
			bones.set_bone_rest(i,Transform3D(Basis.IDENTITY,offset))
		bones.reset_bone_poses()
		body=actor.attach(bones)
		if model_id==0:
			# The original skin has a shorter spine than the nominal capsules.
			# Calibrate the driver to its bind lengths before attaching hitboxes.
			for i in actor.MAP:
				if i==3:continue
				POS[actor.MAP[i]]=actor.poses[i].origin*actor.UNIT
			for i in range(1,19):
				bones.set_bone_rest(i,Transform3D(Basis.IDENTITY,POS[i]-POS[PARENTS[i]]))
			bones.reset_bone_poses()
		sections.prepare(body,model_id)
		footing=MeshInstance3D.new()
		footing.mesh=PlaneMesh.new()
		footing.mesh.size=Vector2(2.,2.)
		footing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		footing.position.y=.034
		footing.material_override=ShaderMaterial.new()
		footing.material_override.shader=preload("res://fx/grounding.gdshader")
		add_child(footing)
		intact=body.mesh
		initial_cast=body.cast_shadow
		actor.skeleton.show_rest_only=false
		for mixer in actor.skin_root.find_children("*","AnimationPlayer",true,false):
			mixer.active=false
		upper.setup(self)
		regions.setup(self)
		standby=preload("res://src/active_fall.gd").new()
		standby.setup(self)
	rotation.y=atan2(game.hero.position.x-p.x,game.hero.position.z-p.z)
	dying_side=1. if n%2 else -1.
	quirk=fposmod(n*.61803399+.16,1.)
	pose(.0,0.)
	actor.sync()
	actor.skeleton.force_update_all_bone_transforms()
	ground_contact()
	reset_motion()
	visible=true
func ground_contact():
	if !footing.visible:return
	# Interpolated ankle poses, including the offset of the visual driver.
	var sole=[.096,.086,.108][model_id]
	var sidewalk=absf(position.x)>8.88 and (position.z<-18. or position.z>=-6.)
	footing.position.y=.09 if sidewalk else .034
	for side in 2:
		var foot=bones.transform*bones.get_bone_global_pose(15+side*3)
		var heel=foot*Vector3(0.,-sole,-.045)
		var toe=foot*Vector3(0.,-sole,.16)
		var center=foot*Vector3(0.,-sole,0.)
		var h=maxf(0.,minf(heel.y,toe.y))
		var yaw=atan2(foot.basis.z.x,foot.basis.z.z)
		var data=Vector4(center.x,center.z,yaw,h)
		if sections.detached & (1<<(4+side)):data=Vector4(4.,4.,0.,1.)
		footing.material_override.set_shader_parameter("left_sole" if side==0 else "right_sole",data)
func turn(index,x,y=0.,z=0.):
	bones.set_bone_pose_rotation(index,Quaternion.from_euler(Vector3(x,y,z)))
func pose(dt,speed):
	var d2=position.distance_squared_to(game.hero.position)
	capture.apply(self,dt,speed)
	upper.update(self,dt,sqrt(d2))
	if injured>=13:crawl_pose(dt)
	if physics:physics.partial(self,dt)
func contact(p,travel,region=-1):
	physics_pose()
	vector=travel.normalized()
	hit_position=p
	var pt=to_local(p)
	var left=pt.x>0
	if region>=0:hit_joint=region
	elif pt.y>1.515:hit_joint=4
	elif pt.y>1.454 and absf(pt.x)<.13:hit_joint=3
	elif pt.y>.85 and absf(pt.x)>.182:hit_joint=(6 if left else 10)+int(pt.y<1.17)
	elif pt.y>1.19:hit_joint=2
	elif pt.y>.907:hit_joint=1
	else:hit_joint=(13 if left else 16)+int(pt.y<.53)
	
	var point=pt
	if region<0:point.z=clampf(point.z,-.113,.113)
	if game.effects.gore==0:return
	wounds.append([hit_joint,bones.get_bone_global_pose(hit_joint).affine_inverse()*bones.to_local(to_global(point))])
	if wounds.size()>4:wounds.pop_front()
	update_wounds()
func update_wounds():
	for i in wounds.size():
		var w=wounds[i]
		var pos=bones.get_bone_global_pose(w[0])*w[1]
		for mesh in (actor.meshes if model_id else [body]):
			mesh.set_instance_shader_parameter("trauma"+str(i),Vector4(pos.x,pos.y,pos.z,.093))
func investigate(p):
	if hp<=0 or status=="Hunt":return
	status="Listen"
	goal=p
	sample=0.
	memory=5.
func struck(harm,head):
	physics_pose()
	if hp<=0:return
	var factor=2.45 if head else (1.22 if hit_joint==3 else (.74 if hit_joint>=13 else (.79 if hit_joint>=5 else 1.)))
	hp-=harm*factor
	if !physics:
		physics=standby
	damage_power=clampf(harm/35.,.64,1.35)*(1.32 if game.arms.slot==2 else 1.)
	if hp<=0:
		corpse=physics
		game.perf.event("death")
		death_style=game.effects.register(self)
		dying_side=1. if death_style in [0,2] else -1.
	physics.impulse(self,hp<=0)
	hitstop=.056 if head else (.042 if hit_joint<5 else (.035 if hit_joint>=13 else .024))
	if hit_joint>=13:injured=hit_joint
	if game.effects.gore==2:
		var close=game.arms.slot==2 and game.eye.global_position.distance_squared_to(hit_position)<42.25
		var id=1 if hp<=0 and head else 0
		if close and !head:
			if hit_joint in [6,7,8]:id=2
			elif hit_joint in [10,11,12]:id=3
			elif hit_joint>=13:id=4 if hit_joint<16 else 5
		if id:
			sections.cut(self,id)
			game.noise("fracture",hit_position,-8.,randf_range(.8,1.15))
	recoil_push=vector.slide(Vector3.UP)*(2.15 if head else (1.5 if hit_joint<5 else (1.06 if hit_joint>=13 else .75)))
	count_hit+=1
	stagger=.29
	swing=0.
	landed=true
	status="Hunt"
	goal=game.hero.position
	memory=7.
	if hp<=0:
		status="Dead"
		footing.visible=false
		collision_layer=0
		game.kills+=1
		upper.graph.active=false
		regions.disable()
		corpse=physics
		call_out(serial%3,-12,.72)
	elif count_hit%2:call_out(2,-13,1.17)
func tick(dt):
	physics_pose()
	if hp<=0 and death>9.15:
		var alpha=smoothstep(9.15,10.,death)
		for mesh in actor.skeleton.find_children("*","MeshInstance3D",true,false):mesh.transparency=alpha
		for cap in sections.caps:cap.scale=Vector3.ONE*maxf(.001,1.-alpha)
	if settled_pose:
		death+=dt
		return
	step_game(dt)
	snapshot_pose()
func step_game(dt):
	if hp>0 and hitstop>0.:
		hitstop=maxf(.0,hitstop-dt)
		dt*=.14
	clock+=dt
	if hp<=0:
		death+=dt
		if corpse:
			corpse.step(dt,self)
			capture.fall(self,death)
			if death<2.8:
				update_wounds()
			if corpse.sleeping:body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	var diff=game.hero.position-position
	diff.y=0.
	var dist=diff.length()
	if dist>43 and !alerted:
		pose(dt,0.)
		return
	breathing-=dt
	if breathing<=0. and dist<6.:
		breathing=randf_range(2.2,4.7)
		game.noise("breath",position+Vector3.UP*1.49,-15.,.66*pitch_profile,self)
	voice_time-=dt
	if voice_time<=0 and dist<22. and status=="Hunt":
		voice_time=randf_range(4.5,8.5)-2.*game.siege.pressure
		call_out(serial+int(clock*.67),-10.-minf(6.,game.siege.alive*.36),randf_range(.93,1.07))
	if alerted and dist>2.65:
		stuck+=dt
		if checkpoint.distance_to(position)>1.2:
			stuck=0.
			checkpoint=position
		if stuck>6. and !visible_now:
			var spot=game.siege.location()
			if spot!=null and (game.eye.global_basis.z.dot(game.hero.position.direction_to(spot))>0. or game.line(spot+Vector3.UP*1.5,game.eye.global_position,1)):
				position=spot
				checkpoint=spot
				stuck=0.
				trail.clear()
				sample=0.
			else:stuck=5.
	else:stuck=0.
	sample-=dt
	memory-=dt
	cooldown-=dt
	stagger=maxf(0.,stagger-dt)
	if sample<=0 and game.can_plan():
		sample=.16+.03*(serial%5)
		var view=(dist<4.2 or alerted or status=="Hunt" or global_basis.z.dot(diff.normalized())>-.15)
		var sight=23. if game.beam.visible or alerted else (8. if game.low else 15.)
		visible_now=view and dist<sight and !game.line(position+Vector3.UP*1.53,game.eye.global_position,1)
		if visible_now or alerted:
			if status!="Hunt" and dist<16:game.noise("voice"+str(serial%3),position+Vector3.UP,-6,1.)
			status="Hunt"
			goal=game.hero.position
			memory=5.2
		elif memory<=0:
			match status:
				"Hunt","Listen":
					status="Search"
					memory=2.3
				"Search":
					status="Roam"
					goal=home
				"Roam":
					goal=home+Vector3(1.8*sin(clock),0,1.93*cos(clock))
					memory=3.5
		if !visible_now or dist>5:trail=game.street.path(position,goal)
	var direction=Vector3.ZERO
	if swing>0:
		swing-=dt
		if swing<.302 and !landed:
			landed=true
			if dist<reach+.17 and !game.line(position+Vector3.UP*1.27,game.eye.global_position,1):
				game.damage(strength,self)
				game.arms.shove=.52
				game.play("cloth",-9)
	elif visible_now and dist<reach-.25 and cooldown<=0 and stagger<=0:
		swing=.81
		landed=false
		cooldown=1.52
		call_out(2+serial%2,-8,randf_range(.9,1.11))
	elif status=="Search":rotation.y+=dt*1.8
	elif dist>1. or !visible_now:
		if visible_now and dist<5.:
			direction=diff.normalized()
		else:
			while trail.size()>0:
				var waypoint=Vector3(trail[0].x,0,trail[0].y)
				if waypoint.distance_to(position)>.6:
					direction=position.direction_to(waypoint)
					break
				trail.pop_front()
	var look=diff if visible_now else direction
	if look.length()>.02:rotation.y=lerp_angle(rotation.y,atan2(look.x,look.z),minf(1.,dt*6.6))
	var speed=pace*(1.+.119*sin(clock*3.1+serial)+.095*cos(phase)) if status=="Hunt" else (1.29 if status=="Listen" else .62)
	if injured>=13:speed*=lerpf(.47,.22+.052*sin(clock*4.55),crawl)
	var traction=direction*speed*(.43 if stagger>0 and hit_joint<5 else 1.)
	velocity=velocity.move_toward(traction,dt*(16. if direction.is_zero_approx() else 9.2))
	velocity.y=-1.
	velocity+=recoil_push
	move_and_slide()
	velocity-=recoil_push
	recoil_push*=exp(-dt*12.7)
	velocity.y=0.
	position.y=.0
	var displacement=get_position_delta()
	var actual=Vector2(displacement.x,displacement.z).length()/maxf(dt,.001)
	# Pose every simulation step, even when the mesh uses a distant LOD.
	pose(dt,actual)
	if wounds:update_wounds()
	step_offset=maxf(0.,step_offset-dt)
	if step_offset<=0. and actual>.28 and capture.planted:
		step_offset=.19
		if dist<11:
			game.noise("step"+str(randi()%6),position,-14,randf_range(.65,1.04)*pitch_profile)
			if serial_kind in [1,2,5,7]:game.noise("cloth",position+Vector3.UP*.47,-18,.72*pitch_profile,self)
