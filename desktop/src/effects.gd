extends Node3D
var fans=[]
var gore=1
var jets=preload("res://src/plumes.gd").new()
var trails=[]
var corpses=[]
var variant=0
func trail(a,b,life):
	var span=a.distance_to(b)
	if span<1.6:return
	var ray
	for candidate in trails:
		if !candidate[0].visible:
			ray=candidate
			break
	if !ray:
		if trails.size()>=10:return
		var m=MeshInstance3D.new()
		m.mesh=BoxMesh.new()
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color=Color(4.,2.1,.74,.5)
		m.material_override=mat
		add_child(m)
		ray=[m,life,life]
		trails.append(ray)
	ray[1]=life
	ray[2]=life
	ray[0].visible=true
	ray[0].mesh.size=Vector3(.006,.006,minf(4.,span*.55))
	ray[0].global_position=a.lerp(b,.55)
	ray[0].look_at(b,Vector3.UP if absf(a.direction_to(b).y)<.99 else Vector3.RIGHT)
func register(z):
	var limit=[3,5,7,9,10,4][z.game.files.opts.Graphics]
	corpses=corpses.filter(func(x):return is_instance_valid(x) and !x.corpse.sleeping)
	while corpses.size()>=limit:
		var old=corpses.pop_front()
		old.corpse.retire()
		old.death=maxf(old.death,9.1)
	corpses.append(z)
	variant=(variant+randi_range(1,3))%4
	return variant
var marks=[]
var puffs=[]
var burst=OmniLight3D.new()
var timer=0.
func _ready():
	burst.light_color=Color("ff9937")
	burst.omni_range=16.
	burst.light_volumetric_fog_energy=1.36
	burst.visible=false
	add_child(burst)
var free_marks=[]
var free_puffs=[]
var free_fans=[]
var free_chips=[]
var streak_pool=[]
var sparks_live=[]
func sparks(p,n):
	stain(p,n,false,.107)
	for i in 8:
		if streak_pool.is_empty():break
		var m=streak_pool.pop_back()
		var v=(n+Vector3(randf_range(-.94,.94),randf_range(-.31,1.2),randf_range(-.92,.92)))*randf_range(1.8,4.3)
		m.position=p+n*.035
		m.visible=true
		m.scale=Vector3.ONE
		sparks_live.append([m,randf_range(.12,.29),v])
func prepare():
	var fleck=BoxMesh.new()
	fleck.size=Vector3(.007,.007,.078)
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color(4.4,1.75,.34)
	fleck.material=mat
	for i in 32:
		var m=MeshInstance3D.new()
		m.mesh=fleck
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		release(m,streak_pool)
	for i in 80:free_marks.append(make_mark())
	for i in 39:free_puffs.append(make_puff())
	for i in 10:
		var jet=preload("res://src/splatter.gd").new()
		add_child(jet)
		jet.prepare()
		release(jet,free_fans)
	for i in 44:make_chip(i)
	for kind in ["dust","mist","spray","breath"]:
		jets.pool[kind]=[]
		for i in (2 if kind=="breath" else 7):
			jets.pool[kind].append(jets.make(self,kind))
	for i in 9:make_smoke()
func preview(at):
	var p=at+Vector3.FORWARD*.8
	for kind in ["dust","mist","spray","breath"]:jets.emit(self,kind,p,Vector3.UP)
	cloud(p,.3,.2,Vector3.ZERO,false,false)
	stain(p,Vector3.BACK,false,.1)
	smoke_trail(p,Vector3.FORWARD)
	trail(p,at+Vector3.FORWARD*3.,.05)
func release(node,list):
	node.visible=false
	list.append(node)
func make_mark():
	var mark=MeshInstance3D.new()
	mark.mesh=PlaneMesh.new()
	mark.material_override=ShaderMaterial.new()
	mark.material_override.shader=preload("res://fx/impact.gdshader")
	mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.visible=false
	add_child(mark)
	return mark
func make_puff():
	var m=MeshInstance3D.new()
	m.mesh=QuadMesh.new()
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.material_override=ShaderMaterial.new()
	m.material_override.shader=preload("res://fx/burst.gdshader")
	m.visible=false
	add_child(m)
	return m
func make_chip(i):
	var r=RandomNumberGenerator.new()
	r.seed=840+i
	var ivory=i%4!=3
	var chip=MeshInstance3D.new()
	var s=r.randf_range(.012,.036)
	if ivory:
		var points=PackedVector3Array([Vector3(-.6,.0,.42)*s,Vector3(.34,-.16,.5)*s,Vector3(.62,.0,-.38)*s,Vector3(-.52,.17,-.28)*s,Vector3(-.12,-.28,-.23)*s,Vector3(-.21,.17,.09)*s])
		chip.mesh=shard(points)
	else:
		var lump=SphereMesh.new()
		lump.radius=s*.71
		lump.height=s*1.12
		lump.radial_segments=9
		lump.rings=5
		chip.mesh=lump
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://fx/fragment.gdshader")
	mat.set_shader_parameter("bone",ivory)
	chip.material_override=mat
	chip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var item=RigidBody3D.new()
	item.name="Chip"
	item.set_meta("fragment",true)
	item.collision_layer=0
	item.collision_mask=0
	item.freeze=true
	item.mass=.023
	item.angular_damp=.8
	var hull=CollisionShape3D.new()
	hull.shape=BoxShape3D.new()
	hull.shape.size=Vector3.ONE*s
	item.add_child(hull)
	item.add_child(chip)
	add_child(item)
	release(item,free_chips)
func release_item(item):
	if !item.has_meta("fragment"):
		item.queue_free()
		return
	item.freeze=true
	item.collision_mask=0
	item.get_child(1).scale=Vector3.ONE
	release(item,free_chips)
func reset():
	jets.reset()
	for item in sparks_live:release(item[0],streak_pool)
	sparks_live.clear()
	corpses.clear()
	for ray in trails:ray[0].visible=false
	for fan in fans:release(fan,free_fans)
	fans.clear()
	for item in loose:release_item(item[0])
	loose.clear()
	for e in smoke:e.emitting=false
	timer=0.
	burst.visible=false
	for m in marks:release(m,free_marks)
	for puff in puffs:release(puff[0],free_puffs)
	marks.clear()
	puffs.clear()
func cloud(p,span,life,velocity,hot,blood):
	if free_puffs.is_empty():return
	var m=free_puffs.pop_back()
	m.visible=true
	m.mesh.size=Vector2.ONE*span
	var mat=m.material_override
	mat.set_shader_parameter("age",0.)
	mat.set_shader_parameter("phase",randf_range(0.,25.))
	mat.set_shader_parameter("flash",hot)
	mat.set_shader_parameter("blood",blood)
	m.extra_cull_margin=span
	m.position=p
	puffs.append([m,life,life,velocity])
func hit(p,n,flesh):
	if !flesh:jets.emit(self,"dust",p+n*.025,n)
	cloud(p+n*.06,.64 if flesh else .47,.44,n*.51+Vector3.UP*.43,false,flesh)
	stain(p,n,flesh,randf_range(.27,.58) if flesh else .147)
func stain(p,n,flesh,width,pool=false):
	if flesh and gore==0:return
	if flesh and n.y>.93:
		p=Vector3(p.x,.022+randf_range(.001,.004),p.z)
		n=Vector3.UP
	var mark=free_marks.pop_back() if free_marks else marks.pop_front()
	mark.visible=true
	mark.mesh.size=Vector2.ONE*width
	var mat=mark.material_override
	mat.set_shader_parameter("opacity",1.)
	mat.set_shader_parameter("organic",flesh)
	mat.set_shader_parameter("offset",randf_range(.01,99.))
	mark.position=p+n*.003
	mark.basis=Basis(Quaternion(Vector3.UP,n.normalized()))
	marks.append(mark)
	mark.set_meta("remaining",24. if flesh else 35.)
	mark.set_meta("pool",pool)
	if pool:mark.scale=Vector3.ONE*.15
	if marks.size()>62:
		var old=marks[marks.size()-63]
		old.set_meta("remaining",minf(.52,old.get_meta("remaining")))
	
func explode(p,game):
	burst.position=p
	timer=.57
	burst.visible=bool(game.files.opts.Lightning)
	for j in 9:
		var theta=TAU*j/9.
		var v=Vector3(sin(theta),randf_range(.37,2.4),cos(theta))
		cloud(p+v*.45,randf_range(2.6,4.2),randf_range(.94,2.46),v*1.53,true,false)
	for i in 23:
		var chip=MeshInstance3D.new()
		chip.mesh=BoxMesh.new()
		chip.mesh.size=Vector3(.034,.091,.041)
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color("4a3124")
		mat.emission_enabled=true
		mat.emission=Color(2.5,.4,.03)
		chip.material_override=mat
		chip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(chip)
		chip.position=p
		var v=Vector3(randf_range(-4.,4.),randf_range(3.,10.),randf_range(-4.,4.))
		game.particles.append([chip,randf_range(.43,1.43),v])
func tick(dt):
	for i in range(sparks_live.size()-1,-1,-1):
		var s=sparks_live[i]
		s[1]-=dt
		s[2].y-=dt*12.
		s[0].position+=s[2]*dt
		if s[1]<=0. or s[0].position.y<.01:
			release(s[0],streak_pool)
			sparks_live.remove_at(i)
		else:
			if absf(s[2].normalized().y)<.999:s[0].look_at(s[0].position+s[2])
			s[0].scale.z=clampf(s[1]*s[2].length(),.09,1.54)
	for ray in trails:
		if !ray[0].visible:continue
		ray[1]-=dt
		ray[0].visible=ray[1]>0.
		ray[0].material_override.albedo_color.a=.58*maxf(0.,ray[1]/ray[2])
	for i in range(marks.size()-1,-1,-1):
		var m=marks[i]
		var left=m.get_meta("remaining")-dt
		m.set_meta("remaining",left)
		if m.get_meta("pool"):m.scale=Vector3.ONE*lerpf(.15,1.,smoothstep(.0,3.7,24.-left))
		if left<1.:m.material_override.set_shader_parameter("opacity",maxf(0.,left))
		if left<=0:
			release(m,free_marks)
			marks.remove_at(i)
	for i in range(fans.size()-1,-1,-1):
		var fan=fans[i]
		fan.tick(dt)
		if fan.elapsed>.91:
			release(fan,free_fans)
			fans.remove_at(i)
	for i in range(loose.size()-1,-1,-1):
		loose[i][1]-=dt
		if loose[i][1]<.53:
			for m in loose[i][0].get_children():
				if m is Node3D and !(m is CollisionShape3D):m.scale=Vector3.ONE*maxf(.001,loose[i][1]/.53)
		if loose[i][1]<=0.:
			release_item(loose[i][0])
			loose.remove_at(i)
	if timer>0:
		timer=maxf(0.,timer-dt)
		burst.light_energy=56.*pow(timer/.57,2.)
		if timer==0.:burst.visible=false
	for i in range(puffs.size()-1,-1,-1):
		var a=puffs[i]
		a[1]-=dt
		if a[1]<=0.:
			release(a[0],free_puffs)
			puffs.remove_at(i)
		else:
			a[0].position+=a[3]*dt
			a[0].material_override.set_shader_parameter("age",1.-a[1]/a[2])

# Cases, empty magazines and debris only interact with level geometry.
var loose=[]
var smoke=[]
func discard(game,visual,center,size,velocity,spin,mass,life,cue):
	while loose.size()>=54:release_item(loose.pop_front()[0])
	var item=RigidBody3D.new()
	item.name="Ejected"
	item.collision_layer=0
	item.collision_mask=1
	item.continuous_cd=true
	item.mass=mass
	item.physics_material_override=PhysicsMaterial.new()
	item.physics_material_override.bounce=.32 if mass<.02 else .14
	item.physics_material_override.friction=.72
	item.angular_damp=.8
	var hull=CollisionShape3D.new()
	hull.shape=BoxShape3D.new()
	hull.shape.size=size
	hull.shape.margin=.001
	item.add_child(hull)
	var start=visual.global_transform
	visual.reparent(item,false)
	visual.position=-center
	visual.basis=Basis.IDENTITY
	add_child(item)
	item.global_transform=Transform3D(start.basis.orthonormalized(),start*center)
	item.linear_velocity=velocity
	item.angular_velocity=spin
	if cue!="":
		item.contact_monitor=true
		item.max_contacts_reported=1
		item.body_entered.connect(func(_body):game.noise(cue,item.global_position,-15 if mass<.02 else -7,randf_range(.91,1.08)),CONNECT_ONE_SHOT)
	loose.append([item,life])
	return item
func make_smoke():
	var fog=GPUParticles3D.new()
	fog.emitting=false
	fog.one_shot=true
	fog.amount=9
	fog.lifetime=.56
	fog.explosiveness=.74
	fog.local_coords=false
	fog.fixed_fps=0
	fog.visibility_aabb=AABB(Vector3(-2,-2,-2),Vector3(4,4,4))
	fog.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m=ParticleProcessMaterial.new()
	m.gravity=Vector3(.32,1.3,0)
	m.spread=25.
	m.initial_velocity_min=.19
	m.initial_velocity_max=.84
	m.scale_min=.51
	m.scale_max=1.18
	var fade=GradientTexture1D.new()
	fade.gradient=Gradient.new()
	fade.gradient.colors=PackedColorArray([Color(1,1,1,.28),Color(1,1,1,0)])
	m.color_ramp=fade
	fog.process_material=m
	var q=QuadMesh.new()
	q.size=Vector2.ONE*.22
	q.material=ShaderMaterial.new()
	q.material.shader=preload("res://fx/propellant.gdshader")
	fog.draw_pass_1=q
	add_child(fog)
	smoke.append(fog)
func smoke_trail(origin,forward):
	var fog:GPUParticles3D
	for emitter in smoke:
		if !emitter.emitting:
			fog=emitter
			break
	if !fog:return
	fog.global_position=origin
	fog.process_material.direction=forward
	fog.restart()
	fog.emitting=true
func freeze_items(on):
	jets.pause(on)
	for item in loose:item[0].freeze=on
	for emitter in smoke:emitter.speed_scale=0. if on else 1.

func wound(game,p,dir,head,lethal,victim):
	if gore==0:return
	jets.emit(self,"spray",p,dir)
	if gore==2 or head or lethal:jets.emit(self,"mist",p,dir)
	if lethal or head:cloud(p-dir*.04,.26,.14,-dir*.62+Vector3.UP*.19,false,true)
	var jet=free_fans.pop_back() if free_fans else fans.pop_front()
	jet.visible=true
	jet.launch(p,dir,head)
	fans.append(jet)
	cloud(p+dir*.09,.5 if head else .28,.235,dir*.87+Vector3.UP*.21,false,true)
	var wall=game.line(p,p+dir*3.1,1)
	if wall and wall.normal.y<.92:stain(wall.position,wall.normal,true,.66 if head else .34)
	if lethal:stain(victim.global_position+dir*.38,Vector3.UP,true,1.34 if head else 1.05,true)
	if !head:return
	for i in (11 if lethal else 3):
		if free_chips.is_empty():break
		while loose.size()>=54:release_item(loose.pop_front()[0])
		var item=free_chips.pop_back()
		item.global_transform=Transform3D(Basis.IDENTITY,p+dir*.09)
		item.visible=true
		item.collision_mask=1
		item.freeze=false
		var tumble=Vector3(randf_range(-24.,24.),randf_range(-17.,17.),randf_range(-18.,18.))
		item.linear_velocity=dir*randf_range(.49,3.8)+tumble*.122+Vector3.UP*2.
		item.angular_velocity=tumble
		item.sleeping=false
		loose.append([item,4.2])

static func shard(p):
	var mesh=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in [0,1,5,1,2,5,2,3,5,3,0,5,0,4,1,1,4,2,2,4,3,3,4,0]:mesh.add_vertex(p[k])
	mesh.generate_normals()
	return mesh.commit()
