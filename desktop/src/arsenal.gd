extends Node3D
const Form=preload("res://src/foundry.gd")
const GUNS=[
	{"model":"AK-47","capacity":30,"cadence":.099,"reload":1.89,"damage":35,"cone":.013,"lift":.042,"sound":"shot","length":.765},
	{"model":"MARK 23","capacity":14,"cadence":.224,"reload":1.86,"damage":46,"cone":.009,"lift":.064,"sound":"shot","length":.219},
	{"model":"SHOTGUN","capacity":6,"cadence":.87,"damage":19,"cone":.058,"lift":.071,"sound":"shot","length":.83},
	{"model":"CARBINE","capacity":30,"cadence":.093,"reload":2.,"damage":32,"cone":.010,"lift":.037,"sound":"shot","length":.87}]
const CARBINE=3
const PISTOL=1
const Field=preload("res://src/field_rig.gd")
const Strike=preload("res://src/melee_motion.gd")
var sidearm=Field.new()
var carbine=Field.new()
var cues=[]
var blows=0
const SG=2
@export var tune:Resource=preload("res://Handling.tres")
var spring_pos=Vector3.ZERO
var spring_vel=Vector3.ZERO
var angles=Vector3.ZERO
var spin_vel=Vector3.ZERO
var camera_vel=Vector3.ZERO
var rounds=0
var shotgun=preload("res://ShotgunViewmodel.tscn").instantiate()
var akm=preload("res://src/view.gd").new()
var feed_count=0
var fed=0
var feed_scale=1.
var want_reload=false
var next_weapon=-1
var stop_feed=false

const BLUED="292e33"
const EDGE="737577"
const BLACK="15181b"
const WOOD="45473d"
const ORANGE="d6a049"
const FORE=Vector3(PI/2,0,0)
const PIN=Vector3(0,0,PI/2)
var view
var shot_age=2.
var flash_peak=0.
var heat=0.
var material=ShaderMaterial.new()
var muzzle=OmniLight3D.new()
var flare
var game
var slot=0
var loaded=[30,14,6,30]
var pockets=[120,42,36,90]
var timer=0.
var exchange=0.
var cooldown=0.
var weight=0.

var kick=0.
var sway=Vector2.ZERO
var flash=0.

var hurry=0.
var inspect=0.
var wall=0.
var land=0.
var falling=false
var empty=false
var clock_reload=0.
var total_reload=1.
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
const HOLSTER=.128
const DRAW=.192
const ENTRY=.67
var switch_pending=-1
var switch_time=0.
var punch=Vector3.ZERO
var vibration=0.
var drag=Vector2.ZERO
var roll=0.

var trace=RayCast3D.new()
const Content=preload("res://src/field_content.gd")
func slot_count():
	return 4 if Content.available() else 3
func mount(world):
	trace.enabled=false
	trace.collide_with_areas=true
	trace.collision_mask=1|8
	trace.hit_from_inside=true
	world.eye.add_child(trace)
	game=world
	material.shader=preload("res://fx/ignition.gdshader")
	var bounce=OmniLight3D.new()
	bounce.light_cull_mask=2
	bounce.position=Vector3(-.26,.31,.06)
	bounce.omni_range=1.65
	bounce.light_energy=tune.fill_strength
	bounce.light_color=Color("cadcef")
	bounce.light_volumetric_fog_energy=0.
	add_child(bounce)
	if !Content.rifle_ready():slot=SG
	for rig in [akm,shotgun]:
		add_child(rig)
		rig.mount()
		rig.visible=false
	akm.gloves=preload("res://src/glove_driver.gd").new()
	akm.gloves.setup(akm,shotgun)
	for extra in [sidearm,carbine]:
		add_child(extra)
		if extra!=carbine or Content.available():extra.mount(extra==carbine,akm.brass)
		extra.visible=false
	sidearm.gloves=preload("res://src/glove_driver.gd").new()
	sidearm.gloves.setup(sidearm,shotgun,true)
	var star=Form.new()
	for i in 7:
		var rot=Vector3(.38*sin(i*TAU/7),.38*cos(i*TAU/7),0)
		star.egg(Basis.from_euler(rot)*Vector3(0,0,-.071),Vector3(.026,.026,.186),ORANGE,rot,.03)
	star.egg(Vector3(0,0,-.088),Vector3(.058,.055,.27),"fff5b4",Vector3.ZERO,.05)
	# Blend into the transparent viewmodel target with a real alpha channel.
	star.primitive(QuadMesh.new().get_mesh_arrays(),Vector3(0,0,-.055),Vector3(.32,.32,1.),ORANGE,Vector3.ZERO,1.)
	flare=star.show(self,material,false)
	flare.layers=2
	flare.visible=false
	muzzle.layers=3
	muzzle.light_color=tune.flash_tint
	muzzle.light_specular=.18
	muzzle.omni_range=tune.flash_range
	muzzle.light_energy=10.
	muzzle.light_volumetric_fog_energy=.07
	muzzle.visible=false
	add_child(muzzle)
	reset()
func reset():
	spring_pos=Vector3.ZERO
	spring_vel=Vector3.ZERO
	angles=Vector3.ZERO
	spin_vel=Vector3.ZERO
	camera_vel=Vector3.ZERO
	akm.reset()
	shotgun.reset()
	feed_count=0
	fed=0
	stop_feed=false
	clock_reload=0.
	punch=Vector3.ZERO
	vibration=0.
	drag=Vector2.ZERO
	roll=0.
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
	shot_age=2.
	heat=0.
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
	weight=0.
	select_rig()
func select_rig():
	view=[akm,sidearm,shotgun,carbine][slot]
	for rig in [akm,sidearm,shotgun,carbine]:rig.visible=rig==view
	if slot==0:akm.sample("Shoot",.0)
	else:view.reset()
	want_reload=false
	next_weapon=-1
	shot_age=2.
func switch_to(n):
	if n==0 and !Content.rifle_ready():
		game.message("AK-47 offline. Restart online to finish installation.")
		return
	if n==CARBINE and n>=slot_count():
		game.message("Carbine offline. Restart online to finish installation.")
		return
	if kick>0. or n<0 or n>=GUNS.size() or n==slot:return
	if slot==SG and (timer>0. or shot_age<shotgun.CYCLE):
		next_weapon=n
		stop_feed=true
		return
	inspect=0.
	ammo_check=0.
	if timer>0. or n==slot or switch_pending>=0:return
	switch_time=HOLSTER*(1.-stow_phase())
	switch_pending=n
	first=0.
	timer=0.
	exchange=switch_time+DRAW
	game.play("toggle",-8)
func stow_phase(offset=0.):
	if switch_pending>=0:return 1.-clampf((switch_time+offset)/HOLSTER,0.,1.)
	if exchange>0.:return clampf((exchange+offset)/DRAW,0.,1.)
	if first>0. and shot_age>.45:return clampf((first+offset)/ENTRY,0.,1.)
	return 0.
func examine():
	if kick>0. or timer>0. or exchange>0.:return
	if slot==SG and shot_age<shotgun.CYCLE:return
	if slot==1 and (inspect>0. or game.held("Crouch")):
		ammo_check=1.5
		inspect=0.
		game.play("detent",-11)
	else:inspect=2.5
func reload():
	if kick>0. or timer>0 or pockets[slot]<1 or loaded[slot]==GUNS[slot].capacity or exchange>0:return
	inspect=0.
	ammo_check=.0
	if slot==SG and shot_age<shotgun.CYCLE:
		want_reload=true
		return
	first=0.
	empty=loaded[slot]==0
	emergency=adrenaline>.58 or game.life<32
	total_reload=2.19 if emergency else 2.5
	cues=[[60./325.,"detent"],[95./325.,"cloth"],[173./325.,"cloth"],[279./325.,"detent"],[292./325.,"action"]]
	if slot==PISTOL:
		total_reload=2.51 if emergency else 2.93
		cues=[[.13,"detent"],[.22,"cloth"],[.45,"cloth"],[72./112.,"detent"],[95./112.,"action"]]
	elif slot==CARBINE:
		total_reload=(2.166667 if empty else 1.70)*(.92 if emergency else 1.)
		var span=2.166667 if empty else 1.7
		cues=[[.46/span,"detent"],[.68/span,"cloth"],[.87/span,"cloth"],[1.20/span,"detent"],[(1.78 if empty else 1.5)/span,"action"]]
	if slot==SG:
		feed_count=mini(pockets[slot],GUNS[slot].capacity-loaded[slot])
		fed=0
		feed_scale=.91 if emergency else 1.
		want_reload=false
		stop_feed=false
		total_reload=feed_duration()
	view.begin_reload()
	timer=total_reload
	clock_reload=0.
	if slot==SG:game.play("cloth",-10.)
	elif slot==0:game.play("load",-13,1.89/total_reload)

func feed_duration():
	return (shotgun.REACH+shotgun.INSERT*feed_count+shotgun.RETURN+(shotgun.RACK if empty else 0.))*feed_scale

func feed_update(dt):
	var before=(total_reload-timer)/feed_scale
	# Finish the current insertion before honouring a fire or switch request.
	if stop_feed:
		var keep=clampi(1+floori(maxf(0.,before-shotgun.REACH)/shotgun.INSERT),1,feed_count)
		if keep<feed_count:
			feed_count=keep
			total_reload=feed_duration()
			timer=total_reload-before*feed_scale
	timer=maxf(0.,timer-dt)
	var now=(total_reload-timer)/feed_scale
	var close=shotgun.REACH+feed_count*shotgun.INSERT+shotgun.RETURN
	for i in feed_count:
		var onset=shotgun.REACH+i*shotgun.INSERT
		if before<onset and now>=onset:game.play("cloth",-14.,randf_range(.96,1.04))
		if i==fed and now>=onset+shotgun.SEATED:
			loaded[SG]+=1
			pockets[SG]-=1
			fed+=1
			spring_vel.y+=tune.seat_force
			spin_vel.z-=tune.seat_force*.75
			game.play("detent",-7.,randf_range(.96,1.04))
	if empty:
		var back=close+shotgun.RACK*23./40.
		var forward=close+shotgun.RACK*32./40.
		if before<back and now>=back:game.play("rack",-8.,.94)
		if before<forward and now>=forward:game.play("action",-8.)
	clock_reload=1.-timer/total_reload
	if timer==0.:
		stop_feed=false
		game.play("toggle",-13.)

func cycle_update(prev,dt):
	if prev<shotgun.EJECT and shot_age>=shotgun.EJECT:
		shotgun.eject(game)
		spring_vel.z+=tune.pump_force*(1.-weight*.65)
		spin_vel.z-=tune.pump_force*.42
		game.play("rack",-6.,randf_range(.93,.99))
	if prev<shotgun.CLOSE and shot_age>=shotgun.CLOSE:
		spring_vel.z-=tune.pump_force*(1.-weight*.65)
		spin_vel.x+=tune.pump_force*.62
		game.play("action",-7.)
	if timer>0.:feed_update(dt)
	if shot_age>=shotgun.CYCLE and timer==0.:
		if next_weapon>=0:
			var n=next_weapon
			next_weapon=-1
			want_reload=false
			switch_to(n)
		elif want_reload:reload()

func spread(w):
	# A centre pellet plus eight stratified rays. Batch repeated strikes
	# on one damage area so hit and blood effects run once per area.
	var hits={}
	var angle=randf()*TAU
	var radius=w.cone*(1.-.28*weight)
	if game.hero.velocity.length()>3.8:radius*=1.24
	for i in 9:
		var scatter=Vector2.from_angle(angle+2.399963*i)*radius*sqrt(i/8.)*randf_range(.83,1.07)
		var direction=game.eye.global_basis*Vector3(scatter.x,scatter.y,-1.).normalized()
		var result=trace_shot(direction*65.)
		if i==0 and tune.tracer_every>0:
			game.effects.trail(flare.global_position,result.position if result else game.eye.global_position+direction*tune.tracer_distance,tune.tracer_life)
		if !result:continue
		var distance=game.eye.global_position.distance_to(result.position)
		var damage=w.damage*lerpf(1.,.26,smoothstep(7.,38.,distance))
		var key=result.collider if result.collider is Area3D else i
		if !hits.has(key):hits[key]=[result,0.]
		hits[key][1]+=damage
	# Keep each pellet decal and injury, with a single contact sound
	# per surface and one hit confirmation for the whole shell.
	var heard={}
	for hit in hits.values():game.impact(hit[0],hit[1],heard)

func ramp(t,a,b,c,d):
	return smoothstep(a,b,t)*(1.-smoothstep(c,d,t))
func danger(dt):
	var nearby=0
	for z in game.crowd:
		if z.hp>0 and z.position.distance_squared_to(game.hero.position)<17.:nearby+=1
	var target=clampf(maxf((52.-game.life)/37.,(nearby-1)*.34),0.,1.)
	if "dread" in game:target=maxf(target,game.dread.level)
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
	if slot==SG and timer>0.:
		stop_feed=true
		return
	inspect=0.
	ammo_check=.0
	if cooldown>0 or timer>0 or exchange>0 or kick>0.:return
	var w=GUNS[slot]
	if loaded[slot]<=0:
		game.play("detent",-8)
		reload()
		cooldown=.24
		return
	game.perf.event("shot")
	loaded[slot]-=1
	idle=0.
	game.mix.fire(slot==SG,game.wind_mix<.5,slot)
	rounds+=1
	cooldown=w.cadence
	var power=(tune.shotgun_scale if slot==SG else w.lift/.042)
	var amount=power*randf_range(1.-tune.recoil_variance,1.+tune.recoil_variance)*lerpf(1.,tune.ads_scale,weight)
	spring_vel+=tune.gun_impulse*amount*(.53 if slot==SG else 1.)
	spin_vel+=Vector3(tune.pitch_impulse,randf_range(-1.,1.)*tune.lateral_impulse,randf_range(-1.,1.)*tune.roll_impulse)*amount*(.51 if slot==SG else 1.)
	var control=lerpf(1.,tune.camera_ads_scale,weight)
	camera_vel+=Vector3(tune.camera_impulse,randf_range(-tune.camera_yaw,tune.camera_yaw),randf_range(-tune.camera_roll,tune.camera_roll))*power*control
	vibration=tune.shake_seconds*control
	flash=tune.flash_seconds
	flare.visible=true
	muzzle.visible=true
	first=0.
	shot_age=0.
	heat=minf(1.,heat+tune.shot_heat)
	flare.position=view.point(view.MUZZLE)
	flare.rotation.z=randf()*TAU
	flare.scale=tune.flash_size*Vector3(randf_range(.67,1.15),randf_range(.58,1.1),randf_range(.69,1.46))
	muzzle.position=flare.position
	material.set_shader_parameter("burst",randf_range(.1,98.))
	flash_peak=randf_range(.84,1.19)*tune.flash_energy*(1.25 if slot==SG else 1.)
	muzzle.light_energy=flash_peak
	game.attract(28)
	game.effects.smoke_trail(flare.global_position,-global_basis.z)
	if heat>tune.smoke_threshold:game.effects.cloud(flare.global_position,.18*heat*tune.smoke_gain,.16+heat*.26,Vector3.UP*.43-global_basis.z*.38,false,false)
	if slot==SG:
		spread(w)
		return
	var casing=MeshInstance3D.new()
	casing.mesh=view.brass.mesh
	var bounds=casing.mesh.get_aabb()
	casing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.add_child(casing)
	casing.global_transform=Transform3D(global_basis.orthonormalized(),to_global(view.point(view.PORT))-global_basis*bounds.get_center())
	var toss=global_basis*Vector3(randf_range(.81,1.14)*tune.shell_force,randf_range(1.,1.76),randf_range(.01,.61))
	game.effects.discard(game,casing,bounds.get_center(),bounds.size,toss+game.hero.velocity*.45,Vector3(randf_range(17.,39.),-9.,randf_range(-32.,23.)),.009,tune.casing_lifetime,"shell")
	var off=Vector2.from_angle(randf()*TAU)*w.cone*sqrt(randf())*(1.-weight*.77)
	if game.hero.velocity.length()>3.8:off*=1.68
	var shot=game.eye.global_basis*Vector3(off.x,off.y,-1.)
	var contact=trace_shot(shot*100.)
	if contact:game.impact(contact,w.damage)
	if tune.tracer_every>0 and rounds%tune.tracer_every==0:
		game.effects.trail(flare.global_position,contact.position if contact else game.eye.global_position+shot*tune.tracer_distance,tune.tracer_life)
func trace_shot(travel):
	trace.target_position=game.eye.global_basis.inverse()*travel
	trace.force_raycast_update()
	if !trace.is_colliding():return {}
	return {"collider":trace.get_collider(),"position":trace.get_collision_point(),"normal":trace.get_collision_normal()}
func melee():
	inspect=0.
	if kick>0 or timer>0 or exchange>0 or switch_pending>=0:return
	if slot==SG and shot_age<shotgun.CYCLE:return
	first=0.
	kick=Strike.DURATION
	blows=0
	ammo_check=.0
	game.play("cloth",-9.,1.24)
func strike_step(dt):
	if kick<=0.:return
	var before=(Strike.DURATION-kick)*30.
	kick=maxf(0.,kick-dt)
	var now=(Strike.DURATION-kick)*30.
	for cue in [6.,10.,23.,28.]:
		if before>=cue or now<cue:continue
		if cue==6. or cue==23.:
			game.play("effort",-5. if cue==23. else -9.,randf_range(.85,.96) if cue==23. else randf_range(1.02,1.12))
			continue
		blows+=1
		shove=.34
		var result=trace_shot(-game.eye.global_basis.z*2.21)
		game.play("boot",-7. if result else -15.,randf_range(1.22,1.55))
		if result:
			game.impact(result,54)
			camera_vel.x+=.6*game.files.opts["Camera sway"]
		game.attract(4.)
func update(dt,walk,run):
	step=dt
	danger(dt)
	if switch_pending>=0:
		switch_time-=dt
		if switch_time<=0:
			slot=switch_pending
			switch_pending=-1
			select_rig()
			ads=0.
			weight=0.
	incident=move_toward(incident,0.,dt*2.6)
	shove=maxf(0.,shove-dt)
	idle=0. if run or walk.length()>.001 or timer>0. else idle+dt
	first=maxf(0.,first-dt)
	after_run=move_toward(after_run,float(run),dt*(1.45 if run else .54))
	var w=GUNS[slot]
	heat=maxf(0.,heat-dt*.72)
	var old_age=shot_age
	shot_age+=dt
	cooldown-=dt
	exchange=maxf(0.,exchange-dt)
	strike_step(dt)
	flash-=dt
	if flash>0.:muzzle.light_energy=flash_peak*lerpf(.18,1.,smoothstep(.0,.022,flash))
	if slot!=SG and old_age<.055 and shot_age>=.055 and timer<=0.:
		spring_vel.z-=tune.bolt_return*(1.-weight*.66)
		spin_vel.x-=tune.bolt_return*.74*(1.-weight*.66)
	flare.visible=flash>0.
	muzzle.visible=flash>0
	if slot==SG:cycle_update(old_age,dt)
	elif timer>0:
		timer=maxf(0.,timer-dt)
		var stage=1.-timer/total_reload
		for cue in cues:
			if clock_reload<cue[0] and stage>=cue[0]:game.play(cue[1],-9.,randf_range(.96,1.04))
		if clock_reload<cues[3][0] and stage>=cues[3][0]:
			spring_vel.y+=tune.seat_force*1.6
			spin_vel.z+=tune.seat_force
		clock_reload=stage
		if timer==0.:
			view.reload_at(1.)
			var n=mini(pockets[slot],w.capacity-loaded[slot])
			pockets[slot]-=n
			loaded[slot]+=n
			game.play("toggle",-10)
	var striking=kick>0.
	var sight=game.held("Aim") and timer<=0 and exchange<=0 and kick<=0 and !run
	ads=move_toward(ads,float(sight),dt*(1. if sight else 1.2)/maxf(.04,tune.ads_seconds))
	weight=smoothstep(0.,1.,ads)
	game.eye.fov=lerpf(float(game.files.opts.FOV)+game.sprint_blend*5.*game.files.opts["Camera sway"],(39. if slot==CARBINE else tune.aim_zoom),weight)+tune.fov_kick*absf(punch.x)/.019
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
	drag=drag.lerp(sway,1.-exp(-dt*tune.sway_lag))
	roll=lerpf(roll,clampf(drag.x*4.8+game.bank*tune.strafe_tilt,-.132,.132),1.-exp(-dt*13.))
	hurry=move_toward(hurry,float(run and !striking and timer<=0 and cooldown<=0 and !game.held("Fire")),dt*5.5)
	var breathing=tune.breathing*sin(game.minutes*2.08)*(1.-weight)
	var base=tune.carry+Vector3(walk.x*tune.bob_strength,walk.y*tune.bob_strength+breathing,0.)
	base+=Vector3(0,-land*.49+.012*float(game.low),0.)
	base+=Vector3(-.091,-.025+.021*sin(game.walk*2.),.018)*hurry
	var aim_pos=tune.shotgun_aim if slot==SG else tune.rifle_aim
	if slot==PISTOL:
		base+=tune.sidearm_carry
		aim_pos=Vector3(.004,-.024,-.365)
	elif slot==CARBINE:
		base+=tune.carbine_carry
		aim_pos=Vector3(.0,-.0584,-.347)
	elif slot==SG:base+=tune.shotgun_carry
	position=base.lerp(aim_pos,weight)
	rotation=Vector3((.014 if slot==SG else .002)*weight,.15*(1.-weight),0.)+Vector3(-.19,.46,.39)*hurry
	if timer>0. and slot==SG:
		var elapsed=(total_reload-timer)/feed_scale
		var hold=smoothstep(0.,shotgun.REACH,elapsed)*(1.-smoothstep(0.,shotgun.RETURN,elapsed-shotgun.REACH-shotgun.INSERT*feed_count))
		position+=tune.tube_shift*hold
		rotation+=tune.tube_angle*hold
	elif timer>0.:
		var carry=ramp(clock_reload,0.,.20,.69,1.)
		var shift=tune.reload_shift
		if slot==PISTOL:shift=tune.sidearm_reload
		elif slot==CARBINE:shift=tune.carbine_reload
		position+=shift*carry
		rotation+=tune.reload_angle*(.23 if view is Field else 1.)*carry
	rotation.x-=wall*.06*(1.-weight)+land*.93
	rotation.z+=breathing*1.36+walk.x*.96
	rotation.x+=walk.y*.57
	watch=0. if slot==SG else maxf(watch,sin(PI*ammo_check/1.5))
	position=position.lerp(Vector3(.039,-.093,-.247),watch)
	rotation=rotation.lerp(Vector3(.21,.41,.38),watch)
	sway*=exp(-dt*tune.sway_decay)
	var steady=(1.-weight*.91)*game.files.opts["Camera sway"]
	var breath_t=game.minutes*1.71
	var drift=Vector2(sin(breath_t),sin(breath_t*2.))*tune.aim_drift*weight*game.files.opts["Camera sway"]
	var follow=drag*steady+drift
	var steps=ceili(minf(dt,.3)*180.)
	var h=minf(dt,.3)/maxi(steps,1)
	var w0=tune.gun_frequency
	for j in steps:
		spring_vel-=(spring_pos*w0*w0+spring_vel*2.*w0*tune.gun_damping)*h
		spin_vel-=(angles*w0*w0+spin_vel*2.*w0*tune.gun_damping)*h
		spring_pos+=spring_vel*h
		angles+=spin_vel*h
	position+=Vector3(follow.x,follow.y,0.)+spring_pos
	rotation+=Vector3(follow.y,follow.x*.93,roll*steady)+angles
	# Apply a shared curve to the whole assembly, preserving local contacts.
	var lowered=smoothstep(0.,1.,stow_phase())
	position+=tune.stow_shift*lowered
	rotation+=tune.stow_angle*lowered
	if striking:
		# The weapon and native hand rig share the captured trajectory.
		var delta=Strike.for_grip(Strike.DURATION-kick,slot==PISTOL)
		position+=delta.origin
		basis=delta.basis*basis

func camera_kick(dt):
	var shake=Vector3(sin(game.minutes*127.),cos(game.minutes*151.),sin(game.minutes*97.))*vibration*tune.shake/maxf(.001,tune.shake_seconds)*game.files.opts["Camera sway"]
	var w=tune.camera_frequency
	var n=maxi(1,ceili(minf(dt,.3)*180.))
	var h=minf(dt,.3)/n
	for i in n:
		camera_vel-=(punch*w*w+camera_vel*2.*w*tune.camera_damping)*h
		punch+=camera_vel*h
	var force=punch.limit_length(tune.camera_limit)+shake
	vibration=maxf(0.,vibration-dt)
	return force


var drawn=false
var last_slot=-1
var previous:Transform3D
var current:Transform3D
var step=.01667
func begin_step():
	last_slot=slot
	previous=transform
func end_step():
	current=transform
	if last_slot!=slot:previous=current
func undo_render():
	if drawn:transform=current
	drawn=false
func animate(offset):
	if view is Field:view.present(self,offset)
	elif slot==SG:
		shotgun.present(self,offset,clampf(get_process_delta_time(),0.,.05))
	elif timer>0.:view.reload_at(clampf(clock_reload-offset/total_reload,0.,1.))
	elif switch_pending>=0:view.sample("Hide",.625*stow_phase(offset))
	elif exchange>0. or first>0.:view.sample("Take",.625*(1.-stow_phase(offset)))
	else:view.sample("Shoot",clampf(shot_age-offset,0.,.416666) if shot_age<.417 else 0.)
	if flash>0.:
		flare.position=view.point(view.MUZZLE)
		muzzle.position=flare.position
func render(alpha):
	if last_slot!=slot:return
	transform=previous.interpolate_with(current,alpha)
	animate((1.-alpha)*step)
	drawn=true
