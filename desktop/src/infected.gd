extends CharacterBody3D
const Form=preload("res://src/foundry.gd")
# Local neutral positions for a 19-joint, +Z facing biped. Hands include fingers.
const NAMES=["Pelvis","Lumbar","Thorax","Neck","Skull","Clavicle.L","Humerus.L","Forearm.L","Hand.L","Clavicle.R","Humerus.R","Forearm.R","Hand.R","Thigh.L","Shin.L","Foot.L","Thigh.R","Shin.R","Foot.R"]
const PARENTS=[-1,0,1,2,3,2,5,6,7,2,9,10,11,0,13,14,0,16,17]
const POS=[
	Vector3(0,.944,0),Vector3(0,1.08,0),Vector3(0,1.285,0),Vector3(0,1.542,0),Vector3(0,1.629,.032),
	Vector3(.066,1.47,0),Vector3(.229,1.461,0),Vector3(.247,1.148,0),Vector3(.253,.865,.015),
	Vector3(-.066,1.47,0),Vector3(-.229,1.461,0),Vector3(-.247,1.148,0),Vector3(-.253,.865,.015),
	Vector3(.105,.935,0),Vector3(.115,.518,0),Vector3(.12,.10,0),
	Vector3(-.105,.935,0),Vector3(-.115,.518,0),Vector3(-.12,.10,0)]
const FLESH=["d9b4a1","ba9b85","b09e7c","a99b85","9f816a","968973","c3b4a4","a99f75"]
const UPPER=["71483d","59473d","756a5b","5d5c3a","75332c","3a4948","79a49c","484034"]
const LOWER=["303c4e","483e33","534a3a","41463f","302f36","282d35","527270","343331"]
const STAGE=[.21,.93,.91,.76,.41,.58,.67,1.]
const VOICE=[.99,.91,.86,.73,1.18,.92,1.06,.78]
static var coats=[]
static var models=[]
static var faces=[]
static var mid_mesh:Mesh
var mid_detail=false
var profile_shape=[]
var footing:MeshInstance3D
const HEAD=preload("res://pbr/LeePerrySmith.glb")
static var binding:Skin
static var shader:ShaderMaterial
static func prepare():
	if models.size():return
	binding=Skin.new()
	for i in NAMES.size():binding.add_bind(i,Transform3D(Basis.IDENTITY,-POS[i]))
	preload("res://src/performance.gd").load_bank()
	var walker=preload("res://models/Walker.glb").instantiate()
	var skinned=walker.find_children("*","MeshInstance3D",true,false)[0]
	for i in NAMES.size():assert(skinned.skin.get_bind_name(i)==NAMES[i])
	var mid=preload("res://models/WalkerMid.glb").instantiate()
	var skin_mid=mid.find_children("*","MeshInstance3D",true,false)[0]
	for i in NAMES.size():assert(skin_mid.skin.get_bind_name(i)==NAMES[i])
	mid_mesh=skin_mid.mesh
	mid.free()
	for k in 8:
		models.append(skinned.mesh)
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://fx/walker.gdshader")
		mat.set_shader_parameter("portrait",preload("res://pbr/walker_face.webp"))
		mat.set_shader_parameter("clothes",preload("res://pbr/walker_clothes.webp"))
		mat.set_shader_parameter("cloth_n",preload("res://pbr/cloth_nor_gl.jpg"))
		mat.set_shader_parameter("cloth_p",preload("res://pbr/cloth_arm.jpg"))
		mat.set_shader_parameter("relief",preload("res://pbr/Infinite-Level_02_Tangent_SmoothUV.jpg"))
		mat.set_shader_parameter("profile",float(k))
		mat.set_shader_parameter("jacket",Color(["948981","694946","77736c","484c4a","b4a694","76685c","69716a","605d4c"][k]))
		coats.append(mat)
		faces.append(mat)
	walker.free()
var upper=preload("res://src/upper.gd").new()
var regions=preload("res://src/regions.gd").new()
var physics
var injured=-1
var quirk=0.
var hitstop=0.
var recoil_push=Vector3.ZERO
var hit_position=Vector3.ZERO
var capture=preload("res://src/performance.gd").new()
var expression
var mouth
var jaw=0.
var voice=.0
var hit_joint=2
var vector=Vector3.ZERO
var corpse
var wounds=[]
var serial_kind=0
var impact_timer=.0
var head_model
var irises
var armour
var equipment
var breathing=0.
var injury=0.
var pitch_profile=1.
func animate_face(dt):
	var dead=clampf(death*2.7,.0,1.)
	voice=maxf(.0,voice-dt)
	var blink=pow(maxf(.0,cos(clock*1.67+float(serial))),122.)
	var tension=clampf(stagger*4.+swing+voice*.45,.0,1.)
	var speaking=clampf(voice*2.,0.,1.)
	var gap=(.135+.075*sin(clock*3.1)+speaking*(.39+.22*sin(clock*15.3))+.43*swing+stagger)*(.88+.21*STAGE[serial_kind])
	jaw=lerpf(jaw,lerpf(clampf(gap,.0,1.),.14,dead),minf(1.,dt*16.))
	expression.set_shader_parameter("dead",dead)
	expression.set_shader_parameter("jaw",jaw)
	expression.set_shader_parameter("blink",lerpf(blink,.81,dead))
	body.set_blend_shape_value(0,clampf(jaw,0.,1.))
func call_out(n,volume,rate):
	voice=.9
	for i in 5:
		var id="voice"+str((n+i)%5)
		if game.positional.any(func(a):return a.playing and a.stream==game.sfx[id]):continue
		game.noise(id,position+Vector3.UP*1.53,volume,rate*pitch_profile,self)
		return
	voice=.0
var bones=Skeleton3D.new()
var body=MeshInstance3D.new()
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
var prev_jaw=0.
var next_jaw=0.
var prev_gear:Transform3D
var next_gear:Transform3D
func reset_motion():
	rig_rest=bones.transform
	prev_jaw=jaw
	next_jaw=jaw
	prev_root=global_transform
	next_root=prev_root
	prev_pose.resize(bones.get_bone_count())
	next_pose.resize(prev_pose.size())
	for i in next_pose.size():
		next_pose[i]=bones.get_bone_pose(i)
		prev_pose[i]=next_pose[i]
	if equipment:
		prev_gear=equipment.transform
		next_gear=prev_gear
	on_screen_pose=false
func physics_pose():
	if !on_screen_pose:return
	bones.transform=rig_rest
	body.set_blend_shape_value(0,next_jaw)
	for i in next_pose.size():bones.set_bone_pose(i,next_pose[i])
	if equipment:equipment.transform=next_gear
	on_screen_pose=false
func snapshot_pose():
	prev_jaw=next_jaw
	next_jaw=jaw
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
	if equipment:
		prev_gear=next_gear
		next_gear=equipment.transform
func present(alpha:float):
	if next_pose.is_empty() or settled_pose:return
	if corpse and corpse.sleeping:
		physics_pose()
		settled_pose=true
		return
	var f=clampf(alpha,0.,1.)
	bones.global_transform=prev_root.interpolate_with(next_root,f)*rig_rest
	for i in next_pose.size():
		bones.set_bone_pose(i,prev_pose[i].interpolate_with(next_pose[i],f))
	if equipment:equipment.transform=prev_gear.interpolate_with(next_gear,f)
	body.set_blend_shape_value(0,lerpf(prev_jaw,next_jaw,f))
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
func spawn(world,p,n,rush):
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
	bones.scale=Vector3([1.,.92,1.04,1.09,1.,.95,.96,1.1][n%8],[1.,.966,1.02,1.014,.96,1.013,.987,1.028][n%8],1.)
	bones.add_child(body)
	body.layers=5
	body.mesh=models[n%8]
	body.skeleton=NodePath("..")
	body.skin=binding
	body.material_override=coats[n%8].duplicate()
	head_model=body
	expression=body.material_override
	profile_shape=[[0.,0.,.05],[.92,0.,.84],[.58,0.,.46],[0.,.93,.19],[.77,0.,.08],[0.,.67,.88],[.17,.18,.52],[.56,0.,.97]][serial_kind]
	for i in 3:body.set_blend_shape_value(1+i,profile_shape[i])
	footing=MeshInstance3D.new()
	footing.mesh=PlaneMesh.new()
	footing.mesh.size=Vector2(1.05,.87)
	footing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	footing.position.y=.033
	footing.material_override=ShaderMaterial.new()
	footing.material_override.shader=preload("res://fx/grounding.gdshader")
	add_child(footing)
	if serial_kind in [3,7]:armour=preload("res://src/armour.gd").fit(bones,binding)
	if serial_kind in [4,5,6]:
		var socket=BoneAttachment3D.new()
		bones.add_child(socket)
		socket.bone_name="Thorax"
		socket.bone_idx=2
		equipment=preload("res://models/Kit.glb").instantiate()
		socket.add_child(equipment)
		for child in equipment.get_children():
			if child is MeshInstance3D:
				child.visible=serial_kind==5 if child.name=="Webbing" else serial_kind!=5
				child.material_override=preload("res://src/finish.gd").coating(true)
				child.visibility_range_end=17.
		if serial_kind==6:equipment.scale=Vector3(.88,.81,.82)
	body.lod_bias=1.25
	body.custom_aabb=AABB(Vector3(-1,-.28,-1),Vector3(2,2.7,2.4))
	rotation.y=atan2(game.hero.position.x-p.x,game.hero.position.z-p.z)
	dying_side=1. if n%2 else -1.
	quirk=fposmod(n*.61803399+.16,1.)
	upper.setup(self)
	regions.setup(self)
	pose(.0,0.)
	reset_motion()
func turn(index,x,y=0.,z=0.):
	bones.set_bone_pose_rotation(index,Quaternion.from_euler(Vector3(x,y,z)))
func pose(dt,speed):
	var d2=position.distance_squared_to(game.hero.position)
	if (mid_detail and d2<25.) or (!mid_detail and d2>43.):
		mid_detail=!mid_detail
		body.mesh=mid_mesh if mid_detail else models[serial_kind]
		for i in 3:body.set_blend_shape_value(1+i,profile_shape[i])
		body.set_blend_shape_value(0,jaw)
	if position.distance_squared_to(game.hero.position)<100.:animate_face(dt)
	capture.apply(self,dt,speed)
	upper.update(self,dt,sqrt(d2))
	if equipment:
		equipment.rotation.z=.025*sin(phase)*gait
		equipment.position.y=.003*sin(2.*phase)*gait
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
	if hit_joint==4:
		expression.set_shader_parameter("injury",Vector2(pt.x,pt.y-1.63))
		return
	
	var point=pt
	if region<0:point.z=clampf(point.z,-.113,.113)
	wounds.append([hit_joint,bones.get_bone_global_pose(hit_joint).affine_inverse()*bones.to_local(to_global(point))])
	if wounds.size()>4:wounds.pop_front()
	update_wounds()
func update_wounds():
	for i in wounds.size():
		var w=wounds[i]
		var pos=bones.get_bone_global_pose(w[0])*w[1]
		body.material_override.set_shader_parameter("trauma"+str(i),Vector4(pos.x,pos.y,pos.z,.111))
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
		physics=preload("res://src/active_fall.gd").new()
		physics.setup(self)
	physics.impulse(self,hp<=0)
	hitstop=.053 if head else .036
	if hit_joint>=13:injured=hit_joint
	recoil_push=vector.slide(Vector3.UP)*(1.85 if head else (1.31 if hit_joint<5 else .91))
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
			capture.fall(bones,death)
			if death<2.8:
				animate_face(dt)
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
	if sample<=0:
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
		if swing<.37 and !landed:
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
	if injured>=13:speed*=.47+.112*sin(phase)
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
