extends Node3D
const Form=preload("res://src/foundry.gd")
const GUNS=[
	{"model":"K-43","capacity":30,"cadence":.099,"reload":1.89,"damage":35,"cone":.013,"lift":.042,"sound":"shot","length":.765},
	{"model":"P-9","capacity":14,"cadence":.224,"reload":1.86,"damage":46,"cone":.009,"lift":.064,"sound":"handgun","length":.219}]
const BLUED="292e33"
const EDGE="737577"
const BLACK="15181b"
const WOOD="45473d"
const ORANGE="d6a049"
const FORE=Vector3(PI/2,0,0)
const PIN=Vector3(0,0,PI/2)
var parts=[]
var mags=[]
var tops=[]
var supports=[]
var bolts=[]
var material=ShaderMaterial.new()
var muzzle=OmniLight3D.new()
var flare
var game
var slot=0
var loaded=[30,14]
var pockets=[120,42]
var timer=0.
var exchange=0.
var cooldown=0.
var weight=0.
var recoil=0.
var kick=0.
var sway=Vector2.ZERO
var flash=0.
var buck=0.
var hurry=0.
var inspect=0.
var wall=0.
var land=0.
var falling=false
var empty=false
var trigger_chain=[]
var contact_point=Vector3.ZERO
var seconds
var left
var right
var frontmat=preload("res://src/finish.gd").coating()
var glass=ShaderMaterial.new()
var rigs=[]
var jackets=[]
var dials=[]
var crystal=ShaderMaterial.new()
var clock_reload=0.
var total_reload=1.
var chosen=0
var emergency=false
var incident=0.
var adrenaline=0.
var idle=0.
var first=0.
var shove=0.
var ammo_check=0.
var air=.0
var ads=0.
var breath=0.
var after_run=0.
var pulse=0.
var switch_pending=-1
var switch_time=0.
var lock_slide=0.
var punch=Vector3.ZERO
var vibration=0.
var drag=Vector2.ZERO
var roll=0.
var roll_impulse=0.
var trace=RayCast3D.new()
func mount(world):
	trace.enabled=false
	trace.collide_with_areas=true
	trace.collision_mask=1|8
	trace.hit_from_inside=true
	world.eye.add_child(trace)
	game=world
	material.shader=preload("res://fx/gear.gdshader")
	material.set_shader_parameter("carried",true)
	preload("res://src/materials.gd").set_maps(material,["cloth","wear"])
	var bounce=OmniLight3D.new()
	bounce.light_cull_mask=2
	bounce.position=Vector3(-.26,.31,.06)
	bounce.omni_range=1.65
	bounce.light_energy=.21 if OS.has_feature("web") else .53
	bounce.light_color=Color("cadcef")
	bounce.light_volumetric_fog_energy=0.
	add_child(bounce)
	install(false)
	install(true)
	var star=Form.new()
	for i in 7:
		var rot=Vector3(.38*sin(i*TAU/7),.38*cos(i*TAU/7),0)
		star.egg(Basis.from_euler(rot)*Vector3(0,0,-.071),Vector3(.026,.026,.186),ORANGE,rot,.03)
	star.egg(Vector3(0,0,-.088),Vector3(.058,.055,.27),"fff5b4",Vector3.ZERO,.05)
	flare=star.show(self,material,false)
	flare.visible=false
	muzzle.light_color=Color("ffb762")
	muzzle.omni_range=6.
	muzzle.light_energy=10.
	muzzle.light_volumetric_fog_energy=.07
	muzzle.visible=false
	add_child(muzzle)
	reset()
func reset():
	punch=Vector3.ZERO
	vibration=0.
	drag=Vector2.ZERO
	roll=0.
	roll_impulse=0.
	drawn=false
	last_slot=-1
	first=0.
	ads=0.
	switch_pending=-1
	switch_time=0.
	incident=0.
	shove=0.
	ammo_check=.0
	air=0.
	idle=0.
	adrenaline=0.
	after_run=0.
	empty=false
	lock_slide=float(loaded[1]==0)
	for i in 2:
		rigs[i][0].reset_bone_poses()
		tops[i].visible=false
		mags[i].visible=true
		mags[i].transform=Transform3D.IDENTITY
		supports[i].transform=Transform3D.IDENTITY
		bolts[i].position=Vector3.ZERO
	hurry=0.
	inspect=0.
	land=0.
	wall=0.
	muzzle.visible=false
	flare.visible=false
	timer=0.
	exchange=0.
	cooldown=0.
	flash=0.
	sway=Vector2.ZERO
	kick=0.
	recoil=0.
	buck=0.
	weight=0.
	for i in 2:parts[i].visible=i==slot
func shroud(weapon):
	# Form a chamfered protective rim around the original optic and its glass.
	var f=Form.new()
	var path=[Vector2(-.04,-.026),Vector2(-.04,.023),Vector2(-.034,.036),Vector2(-.025,.041),Vector2(.025,.041),Vector2(.034,.036),Vector2(.04,.023),Vector2(.04,-.026)]
	for j in path.size()-1:
		var a=Vector3(path[j].x,path[j].y+.068,-.142)
		var b=Vector3(path[j+1].x,path[j+1].y+.068,-.142)
		f.bar(a,b,.0078,"373734",.87)
		f.bar(a+Vector3.BACK*.0039,b+Vector3.BACK*.0039,.0016,"6d695e",.94)
		for n in 4:f.bar(a-Vector3.BACK*(.0075*n+.0075),b-Vector3.BACK*(.0075*n+.0075),.008,"282825",.84)
	for sign_side in [-1,1]:
		var pin=Vector3(sign_side*.035,.048,-.079)
		f.drum(pin,.011,.006,"625e54",FORE,.9)
		f.block(pin+Vector3.BACK*.0032,Vector3(.007,.0016,.0007),"121211",Vector3(0,0,.57),.65)
		for i in 7:f.block(Vector3(.041*sign_side,.072,-.146-i*.0038),Vector3(.006,.021,.0018),"494a44",Vector3(.16,0,0),.8)
	for i in 8:f.block(Vector3(-.018+i*.0048,.038,-.071),Vector3(.002,.003,.001),"a69c72" if i%2 else "241f15",Vector3.ZERO,.71)
	f.show(weapon,frontmat,false).layers=2
func install(pistol):
	var weapon=preload("res://models/Nova.glb").instantiate() if pistol else preload("res://models/K43.glb").instantiate()
	var operator=preload("res://models/Guard.glb").instantiate() if pistol else preload("res://models/Ranger.glb").instantiate()
	add_child(weapon)
	weapon.add_child(operator)
	glass.shader=preload("res://fx/optic.gdshader")
	crystal.shader=preload("res://fx/crystal.gdshader")
	for m in weapon.find_children("*","MeshInstance3D",true,false):
		m.material_override=glass if m.name=="Window" else (crystal if m.name=="Crystal" else frontmat)
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.layers=2
		m.lod_bias=8.
	left=operator.get_node("SupportRig/Skeleton3D")
	right=operator.get_node("StrongRig/Skeleton3D")
	rigs.append([left,right])
	if !pistol:shroud(weapon)
	var cuffs=[]
	for rig in [left,right]:
		var cloth=preload("res://src/sleeve.gd").new()
		cloth.attach(rig,frontmat,cuffs.size())
		cuffs.append(cloth)
	jackets.append(cuffs)
	var support=Node3D.new()
	operator.add_child(support)
	for m in ["SupportRig","Watch","Seconds","Crystal"]:
		operator.get_node(m).reparent(support,false)
	seconds=support.get_node("Seconds")
	seconds.position=Vector3(-.117789,-.103377,.083476) if pistol else Vector3(-.118507,-.046087,-.25236)
	dials.append(seconds)
	parts.append(weapon)
	mags.append(weapon.get_node("Magazine"))
	var payload=Form.new()
	var bore=Vector3(0,-.065,-.191) if !pistol else Vector3(0,-.066,-.029)
	var length=.021 if pistol else .041
	payload.egg(bore-Vector3.BACK*length*.46,Vector3(.009,.009,.018),"ad6250",Vector3.ZERO,.76)
	payload.egg(bore,Vector3(.012,.012,length),"dec277",Vector3.ZERO,.81)
	var brass=payload.show(mags.back(),frontmat,false)
	brass.layers=2
	brass.visible=false
	tops.append(brass)
	bolts.append(weapon.get_node("Slide"))
	supports.append(support)
	select_rig()
func select_rig():
	left=rigs[slot][0]
	right=rigs[slot][1]
	seconds=dials[slot]
	trigger_chain.clear()
	for i in 4:trigger_chain.append(right.find_bone("F0_"+str(i)))
	contact_point=right.get_bone_global_rest(trigger_chain.back()).origin
func flex(rig,amount):
	for i in range(2,rig.get_bone_count()):
		var bind=rig.get_bone_rest(i).basis.get_rotation_quaternion()
		rig.set_bone_pose_rotation(i,bind*Quaternion(Vector3.RIGHT,amount*(.47+.092*(i%4))))
# Cyclic coordinate descent over the index finger in armature space.
# The last knuckle follows the trigger through a 4 mm stroke.
func press_trigger():
	var tip=trigger_chain.back()
	var stroke=clampf(recoil/.042,0.,1.)
	if stroke<=.001:return
	var target=contact_point+Vector3(0.,-.0006,.004)*stroke
	for iteration in 3:
		for k in [2,1,0]:
			var bone=trigger_chain[k]
			var joint=right.get_bone_global_pose(bone)
			var end=right.get_bone_global_pose(tip).origin
			if end.distance_squared_to(target)<.00000006:return
			var from=(end-joint.origin).normalized()
			var dest=(target-joint.origin).normalized()
			var delta=Quaternion(from,dest)
			var parent=right.get_bone_global_pose(right.get_bone_parent(bone)).basis.get_rotation_quaternion()
			var local=parent.inverse()*delta*joint.basis.get_rotation_quaternion()
			right.set_bone_pose_rotation(bone,right.get_bone_pose_rotation(bone).slerp(local.normalized(),.62))
func switch_to(n):
	inspect=0.
	ammo_check=0.
	if n==slot or switch_pending>=0:return
	mags[slot].visible=true
	left.reset_bone_pose(1)
	switch_pending=n
	switch_time=.128
	timer=0.
	exchange=.32
	game.play("toggle",-8)
func examine():
	if timer>0. or exchange>0.:return
	if slot and (inspect>0. or game.held("Crouch")):
		ammo_check=1.5
		inspect=0.
		game.play("detent",-11)
	else:inspect=2.5
func reload():
	if timer>0 or pockets[slot]<1 or loaded[slot]==GUNS[slot].capacity or exchange>0:return
	inspect=0.
	ammo_check=.0
	empty=loaded[slot]==0
	emergency=adrenaline>.58 or game.life<32
	chosen=(chosen+1)%3
	total_reload=(1.61 if emergency else (2.38 if empty else 1.86)) if slot else GUNS[slot].reload
	timer=total_reload
	clock_reload=0.
	game.play("load",-15 if slot else -7,1. if slot==0 else 1.78/total_reload)
func ramp(t,a,b,c,d):
	return smoothstep(a,b,t)*(1.-smoothstep(c,d,t))
func danger(dt):
	var nearby=0
	for z in game.crowd:
		if z.hp>0 and z.position.distance_squared_to(game.hero.position)<17.:nearby+=1
	var target=clampf(maxf((52.-game.life)/37.,(nearby-1)*.34),0.,1.)
	adrenaline=move_toward(adrenaline,target,dt*(1.9 if target>adrenaline else .43))
	pulse-=dt
	breath-=dt
	if adrenaline>.18:
		if pulse<=0.:
			pulse=.88-.41*adrenaline
			game.play("pulse",-26.+adrenaline*11.,.94+.19*adrenaline)
		if breath<=0.:
			breath=2.34-adrenaline
			game.play("breath",-26.+adrenaline*9.,.88+.3*adrenaline)
func shoot():
	inspect=0.
	ammo_check=.0
	if cooldown>0 or timer>0 or exchange>0 or kick>.23:return
	var w=GUNS[slot]
	if loaded[slot]<=0:
		game.play("detent",-8)
		reload()
		cooldown=.24
		return
	loaded[slot]-=1
	idle=0.
	game.play("action",-8.5,randf_range(.96,1.04))
	cooldown=w.cadence
	recoil=w.lift
	buck=randf_range(-.019,.019)
	roll_impulse=randf_range(.025,.058)*(-1. if randf()<.5 else 1.)
	var control=1.-.56*weight
	punch+=Vector3(w.lift*.39,buck*.29,roll_impulse*.067)*control
	punch=punch.limit_length(.037)
	vibration=.065*control
	game.pitch=clampf(game.pitch+w.lift*.091*control,-1.47,1.47)
	flash=.03
	flare.visible=true
	muzzle.visible=true
	flare.position=Vector3(0,-.019,-w.length-.02)
	flare.rotation.z=randf()*TAU
	muzzle.position=flare.position
	game.play(w.sound,-4,randf_range(.96,1.04))
	game.attract(28)
	game.effects.smoke_trail(flare.global_position,-global_basis.z)
	var casing=MeshInstance3D.new()
	casing.mesh=CylinderMesh.new()
	casing.mesh.top_radius=.0047
	casing.mesh.bottom_radius=.0054
	casing.mesh.height=.019 if slot else .034
	casing.mesh.radial_segments=9
	casing.mesh.rings=0
	var brass=StandardMaterial3D.new()
	brass.albedo_color=Color("ca953f")
	brass.metallic=.87
	brass.roughness=.29
	casing.material_override=brass
	casing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.add_child(casing)
	casing.global_position=to_global(Vector3(.025,-.017,-.103) if slot else Vector3(.047,-.034,-.24))
	var toss=global_basis*Vector3(randf_range(1.69,2.4),randf_range(1.,1.76),randf_range(.01,.61))
	game.effects.discard(game,casing,Vector3.ZERO,Vector3(.011,casing.mesh.height,.011),toss+game.hero.velocity*.45,Vector3(randf_range(17.,39.),-9.,randf_range(-32.,23.)),.009,3.8,"shell")
	var off=Vector2.from_angle(randf()*TAU)*w.cone*sqrt(randf())*(1.-weight*.77)
	if game.hero.velocity.length()>3.8:off*=1.68
	var shot=game.eye.global_basis*Vector3(off.x,off.y,-1.)
	var contact=trace_shot(shot*100.)
	if contact:game.impact(contact,w.damage)
func trace_shot(travel):
	trace.target_position=game.eye.global_basis.inverse()*travel
	trace.force_raycast_update()
	if !trace.is_colliding():return {}
	return {"collider":trace.get_collider(),"position":trace.get_collision_point(),"normal":trace.get_collision_normal()}
func melee():
	inspect=0.
	if kick>0 or timer>0:return
	kick=.54
	shove=.52
	var result=trace_shot(-game.eye.global_basis.z*2.21)
	game.play("boot",-6,1.64)
	if result:game.impact(result,54)
func update(dt,walk,run):
	danger(dt)
	if switch_pending>=0:
		switch_time-=dt
		if switch_time<=0:
			slot=switch_pending
			switch_pending=-1
			select_rig()
			for i in 2:parts[i].visible=i==slot
			ads=0.
			recoil=0.
			weight=0.
	incident=move_toward(incident,0.,dt*2.6)
	shove=maxf(0.,shove-dt)
	idle=0. if run or walk.length()>.001 or timer>0. else idle+dt
	first=maxf(0.,first-dt)
	after_run=move_toward(after_run,float(run),dt*(1.45 if run else .54))
	var w=GUNS[slot]
	cooldown-=dt
	exchange=maxf(0.,exchange-dt)
	kick=maxf(0.,kick-dt)
	flash-=dt
	flare.visible=flash>0.
	muzzle.visible=flash>0
	if timer>0:
		timer=maxf(0.,timer-dt)
		var stage=1.-timer/total_reload
		if clock_reload<.158 and stage>=.158:release_mag()
		if !slot:
			for mark in [.145,.265,.595,.69,.834]:
				if clock_reload<mark and stage>=mark:
					if mark<.8:game.play("detent" if mark==.145 or mark==.69 else "cloth",-9.,.88+mark*.31)
					elif empty:game.play("rack",-7,.89)
		if slot:
			for mark in [.146,.266,.557,.682,.818]:
				if clock_reload<mark and stage>=mark:
					if mark<.8:game.play("detent" if mark==.146 or mark==.682 else "cloth",-9.-mark*5,1.+.037*chosen)
					elif empty:game.play("rack",-7,1.06)
		clock_reload=stage
		if timer==0.:
			var n=mini(pockets[slot],w.capacity-loaded[slot])
			pockets[slot]-=n
			loaded[slot]+=n
			game.play("toggle",-10)
	var lower=sin(PI*exchange/.32)
	var bash=sin(PI*kick/.54)
	var sight=game.held("Aim") and timer<=0 and exchange<=0 and kick<=0 and !run
	ads=move_toward(ads,float(sight),dt*(4.88 if sight else 5.85))
	weight=smoothstep(0.,1.,ads)
	game.eye.fov=lerpf(float(game.files.opts.FOV)+game.sprint_blend*5.*game.files.opts["Camera sway"],51.,weight)
	var scale_factor=tan(deg_to_rad(game.eye.fov)*.5)/tan(deg_to_rad(lerpf(72.,51.,weight))*.5)
	frontmat.set_shader_parameter("lens_scale",scale_factor)
	var breeze=game.weather.drops.direction*14.*game.wind_mix
	breeze.y=0.
	for cuff in jackets[slot]:cuff.solve(dt,breeze-game.hero.velocity,scale_factor)
	crystal.set_shader_parameter("lens_scale",scale_factor)
	glass.set_shader_parameter("lens_scale",scale_factor)
	if run or sight:
		inspect=0.
		ammo_check=0.
	ammo_check=maxf(.0,ammo_check-dt)
	air=move_toward(air,float(game.hero.velocity.y>1.3),dt*4.)
	inspect=maxf(0.,inspect-dt)
	var watch=sin(PI*smoothstep(0.,2.5,inspect))
	var pos=game.eye.global_position
	var ray=game.line(pos,pos-game.eye.global_basis.z*.91,1)
	wall=move_toward(wall,1. if ray and !sight else 0.,dt*6.)
	if falling and game.hero.is_on_floor():land=.09
	falling=game.hero.velocity.y< -1.
	land=move_toward(land,0.,dt*.56)
	var stroke=recoil
	recoil*=exp(-dt*(19. if !slot else 15.))
	if recoil<.00012:recoil=0.
	drag=drag.lerp(sway,1.-exp(-dt*23.))
	roll=lerpf(roll,clampf(drag.x*4.8+game.bank*1.76,-.132,.132),1.-exp(-dt*13.))
	buck=move_toward(buck,0.,dt*.24)
	hurry=move_toward(hurry,float(run and timer<=0 and cooldown<=0 and !game.held("Fire")),dt*5.5)
	var breathing=.0024*sin(game.minutes*2.08)*(1.-weight)
	var base=Vector3(.141+walk.x,-.156+walk.y+breathing,-.292 if !slot else -.387)
	if !slot:base+=Vector3(.023,.043,.027)
	base+=Vector3(.0,-land*.49+.012*float(game.low),.051*wall)
	base+=Vector3(-.091,-.025+.021*sin(game.walk*2.),.018)*hurry
	position=base.lerp(Vector3(0,-.068,-.303),weight)+Vector3(0,-.17*lower,-.24*bash)
	rotation=Vector3(-.47*lower,0,bash*.67)+Vector3(-.19,.46,.39)*hurry
	rotation.x-=wall*.62+land*.93
	rotation.z+=breathing*1.36+walk.x*.96
	rotation.x+=walk.y*.57
	position=position.lerp(Vector3(.171,-.061,-.32),watch)
	rotation=rotation.lerp(Vector3(.13,1.14,-.27),watch)
	seconds.basis=Basis(Quaternion(Vector3.BACK,Vector3(-.19,.76,.62).normalized()))*Basis(Vector3.BACK,-TAU*game.minutes/60.)
	sway*=exp(-dt*10.)
	if slot:
		pose_pistol(dt,walk,run,watch,lower,bash,breathing)
	else:
		rotation.y+=.135*(1.-weight)*(1.-hurry)*(1.-watch)
		var j=adrenaline*game.files.opts["Camera sway"]*(1.-weight)
		position+=Vector3(-.016*incident+.002*j*sin(game.minutes*25.),-.028*incident,.016*after_run*(1.-weight))
		rotation.z+=.16*incident
		bolts[0].position.z=1.13*recoil
		supports[0].transform=Transform3D.IDENTITY
		mags[0].transform=Transform3D.IDENTITY
		flex(left,.024*watch)
		flex(right,recoil*.66)
		press_trigger()
	left.reset_bone_pose(0)
	left.reset_bone_pose(1)
	tops[slot].visible=timer>0. and clock_reload>.33 and clock_reload<.68
	if timer>0.:mag_change(1.-timer/total_reload)
	else:
		mags[slot].visible=true
		if slot==0:
			mags[0].transform=Transform3D.IDENTITY
			anchor_elbow(.71*(1.-watch)*(1.-hurry))
	var steady=(1.-weight*.91)*game.files.opts["Camera sway"]
	var breath_t=game.minutes*1.71
	var drift=Vector2(sin(breath_t),sin(breath_t*2.))*.00012*weight*game.files.opts["Camera sway"]
	var follow=drag*steady+drift
	var kickback=stroke*(1.-weight*.64)
	position+=Vector3(follow.x,follow.y+kickback*.35,kickback*1.46)
	rotation+=Vector3(kickback*(2.08 if slot else 1.52)+follow.y,follow.x*.93+buck*(1.-.82*weight),roll*steady+roll_impulse*kickback/w.lift)

func camera_kick(dt):
	var shake=Vector3(sin(game.minutes*127.),cos(game.minutes*151.),sin(game.minutes*97.))*vibration*.039*game.files.opts["Camera sway"]
	var force=punch+shake
	punch*=exp(-dt*23.)
	vibration=maxf(0.,vibration-dt)
	return force

func release_mag():
	var source=mags[slot]
	var dropped=MeshInstance3D.new()
	dropped.mesh=source.mesh
	dropped.material_override=preload("res://src/finish.gd").coating(true)
	game.effects.add_child(dropped)
	dropped.global_transform=source.global_transform
	source.visible=false
	var box=dropped.mesh.get_aabb()
	game.effects.discard(game,dropped,box.get_center(),box.size,game.hero.velocity*.67+global_basis*Vector3(-.29,-1.7,.16),Vector3(randf_range(-3.,-1.),2.,-3.1),.19 if slot else .38,18.,"magfloor")

# Positions in gun space. Bring the fresh magazine from a fixed chest pocket
# in camera space to a point below the well, then drive it along the well axis.
func mag_change(t):
	var tilt=ramp(t,.0,.235,.824,1.)
	var seat=ramp(t,.66,.702,.706,.754)
	var rack=ramp(t,.735,.81,.844,.926) if empty else 0.
	var pull=ramp(t,.8,.839,.845,.873) if empty else 0.
	var mag=mags[slot]
	var palm=supports[slot]
	var c=Vector3(0,-.142,-.013) if slot else Vector3(0,-.177,-.207)
	var grip=Vector3(-.003,-.114,-.036) if slot else Vector3(0,-.023,-.399)
	var base=Vector3(.123,.045,-.424) if slot else Vector3(.144,.076,-.407)
	var angles=Vector3(.215,.56,-.52) if slot else Vector3(.163,.644,-.54)
	position=position.lerp(base,tilt)+Vector3(.0,.011*seat,-.014*pull)
	rotation=rotation.lerp(angles,tilt)+Vector3(-.048*seat+.055*pull,0,.033*seat)
	position+=Vector3(-.054,-.121,-.102)*rack
	rotation+=Vector3(-.101,-.298,.313)*rack
	if !slot:bolts[0].position.z=.071*pull
	var begin=smoothstep(.052,.31,t)
	var draw=smoothstep(.355,.585,t)
	var insert=smoothstep(.58,.692,t)
	var release=smoothstep(.714,.932,t)
	var below=Vector3(0,-.138,.032) if slot else Vector3(0,-.155,.023)
	var pocket=transform.affine_inverse()*Transform3D(Basis.from_euler(Vector3(.29,.48,.12)),Vector3(-.206,-.527,-.305))
	var held=pocket.interpolate_with(Transform3D(Basis.IDENTITY,c+below),draw)
	held.origin-=below*insert
	held.origin+=Vector3(-.047*sin(PI*draw),.003*seat,-.049*sin(PI*draw))
	if t>=.158:
		mag.visible=t>=.333
		mag.transform=Transform3D(held.basis,held.origin-held.basis*c)
	else:
		mag.visible=true
		mag.transform=Transform3D.IDENTITY
	var grasp=Basis.from_euler(Vector3(-.11,.05,-.08) if slot else Vector3(PI*.5,.0,0))
	var approach=Transform3D(held.basis*grasp,held.origin)
	if slot:approach.origin+=held.basis*Vector3(-.002,-.018,.009)
	var hold=Transform3D(Basis.IDENTITY,grip)
	var aim=hold.interpolate_with(approach,begin)
	aim.origin.x-=.088*sin(PI*begin)
	if t>.71:
		aim=aim.interpolate_with(hold,release)
		aim.origin.x-=.084*sin(PI*release)
		var lever=Vector3(-.01,-.013,-.053+.043*pull) if slot else Vector3(-.05,-.015,.011+.071*pull)
		aim=aim.interpolate_with(Transform3D(Basis.from_euler(Vector3(.65,.39,-.32) if !slot else Vector3(.0,.02,-.16)),lever),rack)
	palm.transform=Transform3D(aim.basis,aim.origin-aim.basis*grip)
	flex(left,-.11*sin(PI*begin)+.036*draw-.17*sin(PI*release))
	anchor_elbow(ramp(t,.04,.22,.899,.996))

func anchor_elbow(influence):
	var wrist=left.get_bone_global_rest(1).origin
	var fore=left.get_bone_global_rest(0)
	var socket=supports[slot]
	var space=transform*socket.transform
	var goal=space.affine_inverse()*Vector3(-.405,-.528,.096)
	var correction=Basis(Quaternion((fore.origin-wrist).normalized(),(goal-wrist).normalized()))
	correction=Basis.IDENTITY.slerp(correction,influence)
	var fix=Transform3D(correction,wrist-correction*wrist)
	socket.transform=socket.transform*fix
	left.set_bone_pose(1,fore.affine_inverse()*fix.affine_inverse()*left.get_bone_global_rest(1))

func pose_pistol(dt,walk,run,watch,lower,bash,breathing):
	var t=1.-timer/total_reload
	var look_mag=ramp(1.-ammo_check/1.5,.04,.43,.62,.94)
	var lift=.71*look_mag
	var extract=.33*look_mag
	var catch_mag=look_mag
	var rack=0.
	var variant=chosen-1.
	var clk=game.minutes
	var flinch=incident*incident
	var unequip=sin(PI*first/.67)
	var extend=sin(PI*smoothstep(.0,.52,shove))
	var jitter=adrenaline*(1.-weight)*game.files.opts["Camera sway"]
	var float_idle=smoothstep(5.,8.,idle)*sin(clk*1.14)
	var breath_y=breathing*(1.+after_run+adrenaline)+.0018*float_idle
	var hip=Vector3(.135+walk.x,-.106+walk.y+breath_y,-.309)
	hip+=Vector3(-.062,-.026,.061)*hurry+Vector3(.002*sin(32.*clk),.002*cos(41.*clk),.0)*jitter
	hip+=Vector3(.005,-.51*land+.016*float(game.low),.045*wall)
	var base_angle=Vector3(-wall*.68-land-.044*float_idle+.51*walk.y,.172,.035+walk.x)
	base_angle+=Vector3(.67,.52,-.61)*hurry+Vector3(.43,-.14,.28)*hurry*after_run+Vector3(.17,-.08,.12)*air
	position=hip.lerp(Vector3(0,-.008,-.301),weight)
	rotation=base_angle.lerp(Vector3.ZERO,weight)
	position=position.lerp(Vector3(.109,.013,-.407),watch)
	rotation=rotation.lerp(Vector3(-.085,1.11,-.19),watch)
	position+=Vector3(-.044+.011*variant,.093,.027)*lift+Vector3(.0,-.21*lower-.17*smoothstep(.15,.67,first),-.143*bash)
	rotation+=Vector3(.39+.04*variant,.51+.11*variant,-.77)*lift+Vector3(-.76*lower+-.49*unequip,.32*unequip,.24*unequip+.68*bash)
	position+=Vector3(.031,-.052,.008)*flinch
	rotation.z+=.27*flinch
	var drop=Vector3(-.069*smoothstep(.39,.91,extract),-.243*extract,.066*extract)
	var twist=-.27*smoothstep(.43,1.,extract)
	var mag=mags[1]
	mag.rotation.z=twist
	var floorplate=Vector3(0,-.166,-.012)
	mag.position=drop+floorplate-mag.basis*floorplate
	var arm=supports[1]
	arm.rotation=Vector3(.16*catch_mag,-.24*catch_mag-.24*rack,twist-.16*catch_mag+.47*rack)
	var palm=Vector3(-.044,-.117,-.049)
	arm.position=palm-arm.basis*palm+Vector3(.004,-.055,.042)*catch_mag+drop
	arm.position+=Vector3(.018,.068,.035)*rack+Vector3(-.07,.04,-.211)*extend
	arm.position+=Vector3(-.047,-.176,-.081)*watch
	lock_slide=move_toward(lock_slide,float(loaded[1]==0 and (timer<=0 or t<.81)),dt*18.)
	bolts[1].position.z=.049*maxf(lock_slide,clampf(recoil*21.,0.,1.))+.024*ramp(first,.21,.27,.33,.41)
	parts[1].get_node("Trigger").position.z=.004*clampf(recoil*30.,0.,1.)
	flex(left,.18*catch_mag-.24*extend-.12*rack+.052*watch)
	flex(right,recoil*.7)
	press_trigger()


# Interpolate local gun parts with the same clock as the camera.
var drawn=false
var roots=[]
var old_pose=[]
var new_pose=[]
var last_slot=-1
func begin_step():
	roots=[self,supports[slot],mags[slot],bolts[slot]]
	last_slot=slot
	old_pose.clear()
	for root in roots:old_pose.append(root.transform)
	old_pose.append(left.get_bone_pose(1))
func end_step():
	if last_slot!=slot:begin_step()
	new_pose.clear()
	for root in roots:new_pose.append(root.transform)
	new_pose.append(left.get_bone_pose(1))
func undo_render():
	if drawn:
		for i in roots.size():roots[i].transform=new_pose[i]
		left.set_bone_pose(1,new_pose[4])
		drawn=false
func render(alpha):
	if roots.size()+1!=new_pose.size() or last_slot!=slot:return
	for i in roots.size():roots[i].transform=old_pose[i].interpolate_with(new_pose[i],alpha)
	left.set_bone_pose(1,old_pose[4].interpolate_with(new_pose[4],alpha))
	drawn=true
