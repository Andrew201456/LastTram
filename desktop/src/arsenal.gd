extends Node3D
const Form=preload("res://src/foundry.gd")
const GUNS=[
	{"model":"AKM","capacity":30,"cadence":.099,"reload":1.89,"damage":35,"cone":.013,"lift":.042,"sound":"shot","length":.765},
	{"model":"AKM","capacity":14,"cadence":.224,"reload":1.86,"damage":46,"cone":.009,"lift":.064,"sound":"shot","length":.219},
	{"model":"SHOTGUN","capacity":6,"cadence":.87,"damage":19,"cone":.058,"lift":.071,"sound":"shot","length":.83}]
const SG=2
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
var heat=0.
var material=ShaderMaterial.new()
var muzzle=OmniLight3D.new()
var flare
var game
var slot=0
var loaded=[30,14,6]
var pockets=[120,42,36]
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
var switch_pending=-1
var switch_time=0.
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
	material.shader=preload("res://fx/ignition.gdshader")
	var bounce=OmniLight3D.new()
	bounce.light_cull_mask=2
	bounce.position=Vector3(-.26,.31,.06)
	bounce.omni_range=1.65
	bounce.light_energy=.21 if OS.has_feature("web") else .53
	bounce.light_color=Color("cadcef")
	bounce.light_volumetric_fog_energy=0.
	add_child(bounce)
	for rig in [akm,shotgun]:
		add_child(rig)
		rig.mount()
		rig.visible=false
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
	recoil=0.
	buck=0.
	weight=0.
	select_rig()
func select_rig():
	view=shotgun if slot==SG else akm
	shotgun.visible=slot==SG
	akm.visible=slot!=SG
	if slot==SG:shotgun.reset()
	else:akm.sample("Shoot",.0)
	want_reload=false
	next_weapon=-1
	shot_age=2.
func switch_to(n):
	if n<0 or n>=GUNS.size() or n==slot:return
	if slot==SG and (timer>0. or shot_age<shotgun.CYCLE):
		next_weapon=n
		stop_feed=true
		return
	inspect=0.
	ammo_check=0.
	if timer>0. or n==slot or switch_pending>=0:return
	switch_pending=n
	switch_time=.128
	timer=0.
	exchange=.32
	game.play("toggle",-8)
func examine():
	if timer>0. or exchange>0.:return
	if slot==SG and shot_age<shotgun.CYCLE:return
	if slot==1 and (inspect>0. or game.held("Crouch")):
		ammo_check=1.5
		inspect=0.
		game.play("detent",-11)
	else:inspect=2.5
func reload():
	if timer>0 or pockets[slot]<1 or loaded[slot]==GUNS[slot].capacity or exchange>0:return
	inspect=0.
	ammo_check=.0
	if slot==SG and shot_age<shotgun.CYCLE:
		want_reload=true
		return
	empty=loaded[slot]==0
	emergency=adrenaline>.58 or game.life<32
	total_reload=2.19 if emergency else 2.5
	if slot==SG:
		first=0.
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
	else:game.play("load",-13,1.89/total_reload)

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
		game.play("rack",-6.,randf_range(.93,.99))
	if prev<shotgun.CLOSE and shot_age>=shotgun.CLOSE:game.play("action",-7.)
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
		if !result:continue
		var distance=game.eye.global_position.distance_to(result.position)
		var damage=w.damage*lerpf(1.,.26,smoothstep(7.,38.,distance))
		var key=result.collider if result.collider is Area3D else i
		if !hits.has(key):hits[key]=[result,0.]
		hits[key][1]+=damage
	for hit in hits.values():game.impact(hit[0],hit[1])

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
	if slot==SG and timer>0.:
		stop_feed=true
		return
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
	first=0.
	shot_age=0.
	heat=minf(1.,heat+.21)
	flare.position=view.point(view.MUZZLE)
	flare.rotation.z=randf()*TAU
	flare.scale=Vector3(randf_range(.67,1.15),randf_range(.58,1.1),randf_range(.69,1.46))
	muzzle.position=flare.position
	material.set_shader_parameter("burst",randf_range(.1,98.))
	muzzle.light_energy=randf_range(3.9,6.6)
	game.play(w.sound,-4,randf_range(.79,.86) if slot==SG else randf_range(.96,1.04))
	if slot==SG:game.play("blast",-13.,randf_range(1.34,1.46))
	game.noise("shot",flare.global_position,-15. if game.wind_mix<.5 else -23.,randf_range(.96,1.04))
	game.attract(28)
	game.effects.smoke_trail(flare.global_position,-global_basis.z)
	if heat>.37:game.effects.cloud(flare.global_position,.18*heat,.16+heat*.26,Vector3.UP*.43-global_basis.z*.38,false,false)
	if slot==SG:
		spread(w)
		return
	var casing=MeshInstance3D.new()
	casing.mesh=view.brass.mesh
	var bounds=casing.mesh.get_aabb()
	casing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.add_child(casing)
	casing.global_transform=Transform3D(global_basis.orthonormalized(),to_global(view.point(view.PORT))-global_basis*bounds.get_center())
	var toss=global_basis*Vector3(randf_range(1.69,2.4),randf_range(1.,1.76),randf_range(.01,.61))
	game.effects.discard(game,casing,bounds.get_center(),bounds.size,toss+game.hero.velocity*.45,Vector3(randf_range(17.,39.),-9.,randf_range(-32.,23.)),.009,3.8,"shell")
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
	step=dt
	danger(dt)
	if switch_pending>=0:
		switch_time-=dt
		if switch_time<=0:
			slot=switch_pending
			switch_pending=-1
			select_rig()
			ads=0.
			recoil=0.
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
	kick=maxf(0.,kick-dt)
	flash-=dt
	flare.visible=flash>0.
	muzzle.visible=flash>0
	if slot==SG:cycle_update(old_age,dt)
	elif timer>0:
		timer=maxf(0.,timer-dt)
		var stage=1.-timer/total_reload
		for cue in [[.1846,"detent"],[.2923,"cloth"],[.5323,"cloth"],[.846,"detent"],[.8585,"action"]]:
			if clock_reload<cue[0] and stage>=cue[0]:game.play(cue[1],-9.,randf_range(.96,1.04))
		clock_reload=stage
		if timer==0.:
			view.reload_at(1.)
			var n=mini(pockets[slot],w.capacity-loaded[slot])
			pockets[slot]-=n
			loaded[slot]+=n
			game.play("toggle",-10)
	var bash=sin(PI*kick/.54)
	var sight=game.held("Aim") and timer<=0 and exchange<=0 and kick<=0 and !run
	ads=move_toward(ads,float(sight),dt*(4.88 if sight else 5.85))
	weight=smoothstep(0.,1.,ads)
	game.eye.fov=lerpf(float(game.files.opts.FOV)+game.sprint_blend*5.*game.files.opts["Camera sway"],51.,weight)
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
	var base=Vector3(.148+walk.x,-.126+walk.y+breathing,-.351)
	base+=Vector3(0,-land*.49+.012*float(game.low),.051*wall)
	base+=Vector3(-.091,-.025+.021*sin(game.walk*2.),.018)*hurry
	var aim_pos=Vector3(0,-.077,-.358) if slot==SG else Vector3(0,-.056,-.402)
	position=base.lerp(aim_pos,weight)+Vector3(0,0,-.18*bash)
	rotation=Vector3((.014 if slot==SG else .002)*weight,.15*(1.-weight),bash*.67)+Vector3(-.19,.46,.39)*hurry
	if timer>0. and slot==SG:
		var elapsed=(total_reload-timer)/feed_scale
		var hold=smoothstep(0.,shotgun.REACH,elapsed)*(1.-smoothstep(0.,shotgun.RETURN,elapsed-shotgun.REACH-shotgun.INSERT*feed_count))
		position+=Vector3(-.052,.065,-.047)*hold
		rotation+=Vector3(.0,.14,.13)*hold
	elif timer>0.:
		var carry=ramp(clock_reload,0.,.20,.69,1.)
		position+=Vector3(-.016,.098,-.087)*carry
		rotation.z-=.32*carry
		rotation.y+=.21*carry
		rotation.x+=.05*carry
	rotation.x-=wall*.62+land*.93
	rotation.z+=breathing*1.36+walk.x*.96
	rotation.x+=walk.y*.57
	watch=0. if slot==SG else maxf(watch,sin(PI*ammo_check/1.5))
	position=position.lerp(Vector3(.039,-.093,-.247),watch)
	rotation=rotation.lerp(Vector3(.21,.41,.38),watch)
	sway*=exp(-dt*10.)
	var steady=(1.-weight*.91)*game.files.opts["Camera sway"]
	var breath_t=game.minutes*1.71
	var drift=Vector2(sin(breath_t),sin(breath_t*2.))*.00012*weight*game.files.opts["Camera sway"]
	var follow=drag*steady+drift
	var kickback=stroke*(1.-weight*.64)*(.25 if slot==SG else 1.)
	position+=Vector3(follow.x,follow.y+kickback*.35,kickback*1.46)
	rotation+=Vector3(kickback*(2.08 if slot else 1.52)+follow.y,follow.x*.93+buck*(1.-.82*weight),roll*steady+roll_impulse*kickback/w.lift)

func camera_kick(dt):
	var shake=Vector3(sin(game.minutes*127.),cos(game.minutes*151.),sin(game.minutes*97.))*vibration*.039*game.files.opts["Camera sway"]
	var force=punch+shake
	punch*=exp(-dt*23.)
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
	if slot==SG:
		shotgun.present(self,offset,clampf(get_process_delta_time(),0.,.05))
	elif timer>0.:view.reload_at(clampf(clock_reload-offset/total_reload,0.,1.))
	elif switch_pending>=0:view.sample("Hide",.625*clampf(1.-(switch_time+offset)/.128,0.,1.))
	elif exchange>0.:view.sample("Take",.625*clampf(1.-(exchange+offset)/.192,0.,1.))
	elif first>0. and shot_age>.45:view.sample("Take",clampf(.67-first-offset,0.,.625))
	else:view.sample("Shoot",clampf(shot_age-offset,0.,.416666) if shot_age<.417 else 0.)
	if flash>0.:
		flare.position=view.point(view.MUZZLE)
		muzzle.position=flare.position
func render(alpha):
	if last_slot!=slot:return
	transform=previous.interpolate_with(current,alpha)
	animate((1.-alpha)*step)
	drawn=true
