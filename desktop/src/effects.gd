extends Node3D
var fans=[]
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
func reset():
	for fan in fans:fan.queue_free()
	fans.clear()
	for item in loose:item[0].queue_free()
	loose.clear()
	for e in smoke:e.emitting=false
	timer=0.
	burst.visible=false
	for m in marks:m.queue_free()
	for cloud in puffs:cloud[0].queue_free()
	marks.clear()
	puffs.clear()
func cloud(p,span,life,velocity,hot,blood):
	if puffs.size()>38:return
	var m=MeshInstance3D.new()
	m.mesh=QuadMesh.new()
	m.mesh.size=Vector2.ONE*span
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://fx/burst.gdshader")
	mat.set_shader_parameter("phase",randf_range(0.,25.))
	mat.set_shader_parameter("flash",hot)
	mat.set_shader_parameter("blood",blood)
	m.material_override=mat
	m.extra_cull_margin=span
	add_child(m)
	m.position=p
	puffs.append([m,life,life,velocity])
func hit(p,n,flesh):
	cloud(p+n*.06,.64 if flesh else .47,.44,n*.51+Vector3.UP*.43,false,flesh)
	stain(p,n,flesh,randf_range(.27,.58) if flesh else .147)
func stain(p,n,flesh,width):
	if flesh and n.y>.93:
		p=Vector3(p.x,.022+randf_range(.001,.004),p.z)
		n=Vector3.UP
	var mark=MeshInstance3D.new()
	var shape=PlaneMesh.new()
	shape.size=Vector2.ONE*width
	mark.mesh=shape
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://fx/impact.gdshader")
	mat.set_shader_parameter("organic",flesh)
	mat.set_shader_parameter("offset",randf_range(.01,99.))
	mark.material_override=mat
	mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mark)
	mark.position=p+n*.003
	mark.basis=Basis(Quaternion(Vector3.UP,n.normalized()))
	marks.append(mark)
	if marks.size()>80:marks.pop_front().queue_free()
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
	for i in range(fans.size()-1,-1,-1):
		var fan=fans[i]
		fan.tick(dt)
		if fan.elapsed>.91:
			fan.queue_free()
			fans.remove_at(i)
	for i in range(loose.size()-1,-1,-1):
		loose[i][1]-=dt
		if loose[i][1]<=0.:
			loose[i][0].queue_free()
			loose.remove_at(i)
	if timer>0:
		timer=maxf(0.,timer-dt)
		burst.light_energy=56.*pow(timer/.57,2.)
		if timer==0.:burst.visible=false
	for i in range(puffs.size()-1,-1,-1):
		var a=puffs[i]
		a[1]-=dt
		if a[1]<=0.:
			a[0].queue_free()
			puffs.remove_at(i)
		else:
			a[0].position+=a[3]*dt
			a[0].material_override.set_shader_parameter("age",1.-a[1]/a[2])

# Cases, empty magazines and debris only interact with level geometry.
var loose=[]
var smoke=[]
func discard(game,visual,center,size,velocity,spin,mass,life,cue):
	while loose.size()>=54:loose.pop_front()[0].queue_free()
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
func smoke_trail(origin,forward):
	var fog:GPUParticles3D
	for emitter in smoke:
		if !emitter.emitting:
			fog=emitter
			break
	if !fog:
		if smoke.size()>=9:return
		fog=GPUParticles3D.new()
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
	fog.global_position=origin
	fog.process_material.direction=forward
	fog.restart()
	fog.emitting=true
func freeze_items(on):
	for item in loose:item[0].freeze=on
	for emitter in smoke:emitter.speed_scale=0. if on else 1.

func wound(game,p,dir,head,lethal,victim):
	while fans.size()>=10:fans.pop_front().queue_free()
	var jet=preload("res://src/splatter.gd").new()
	add_child(jet)
	jet.launch(p,dir,head)
	fans.append(jet)
	cloud(p+dir*.09,.5 if head else .28,.235,dir*.87+Vector3.UP*.21,false,true)
	var wall=game.line(p,p+dir*3.1,1)
	if wall and wall.normal.y<.92:stain(wall.position,wall.normal,true,.66 if head else .34)
	if lethal:stain(p+dir*.66,Vector3.UP,true,.84 if head else .59)
	if !head:return
	if lethal:
		victim.expression.set_shader_parameter("fractured",true)
		var stump=MeshInstance3D.new()
		var cap=SphereMesh.new()
		cap.radius=.067
		cap.height=.134
		cap.radial_segments=15
		cap.rings=9
		stump.mesh=cap
		stump.material_override=ShaderMaterial.new()
		stump.material_override.shader=preload("res://fx/fragment.gdshader")
		victim.regions.areas[3].get_parent().add_child(stump)
		stump.position=Vector3(0,.039,.017)
		stump.scale=Vector3(1.,.76,.92)
	for i in (11 if lethal else 3):
		var ivory=i%4!=3
		var chip=MeshInstance3D.new()
		var s=randf_range(.012,.036)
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
		add_child(chip)
		chip.global_position=p+dir*.09
		var tumble=Vector3(randf_range(-24.,24.),randf_range(-17.,17.),randf_range(-18.,18.))
		var speed=dir*randf_range(.49,3.8)+tumble*.122+Vector3.UP*2.
		discard(game,chip,Vector3.ZERO,Vector3.ONE*s,speed,tumble,.023,4.2,"")

static func shard(p):
	var mesh=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in [0,1,5,1,2,5,2,3,5,3,0,5,0,4,1,1,4,2,2,4,3,3,4,0]:mesh.add_vertex(p[k])
	mesh.generate_normals()
	return mesh.commit()
