extends Node3D
const Hostile=preload("res://src/infected.gd")
const TEXT={
	"notice":["CIVIL DEFENCE   /   18:20","The bridge is gone. Line 07 is our last way out.\n\nTwo traction fuses were removed after the shelling.\nFind one at the western hospital and the other at the\neastern power depot. Restart the line at the barricade.\n\nKeep the telephone bell silent. They follow sound."],
	"report":["FIELD POST   /   20:46","We tried to bring the wounded back from the station.\nOne of them woke up when the siren sounded.\n\nLeave the lights off. Keep a spare magazine for the\nother side of the barricade. Aim above the collar."]}
const NAMES={"west":"Collect the hospital fuse","east":"Collect the depot fuse","switch":"Restore power at the barricade","call":"Start tram 07","exit":"Board the last tram"}
var delivery
var street=preload("res://src/boulevard.gd").new()
var weather=preload("res://src/tempest.gd").new()
var arms=preload("res://src/arsenal.gd").new()
var display=preload("res://src/departures.gd").new()
var files=preload("res://src/filebox.gd").new()
var hero=CharacterBody3D.new()
var hull=CollisionShape3D.new()
var eye=Camera3D.new()
var beam=SpotLight3D.new()
var mode="Loading"
var page="Terminal"
var remapping=""
var note=""
var stamp=0.
var age=0.
var minutes=0.
var loaded=false
var quitting=false
var frozen=false
var low=false
var stamina=100.
var charge=100.
var pitch=0.
var yaw=0.
var walk=0.
var life=100
var bandages=2
var pain=0.
var immunity=0.
var indicator=0.
var critical=false
var fatal=false
var crowd=[]
var counter=0
var kills=0
var done=[]
var remaining=0.
var wave=0
var siege=preload("res://src/siege.gd").new()
var lockout=0.
var tip=""
var fade=0.
var target=""
var keys={}
var actions=[]
var snapshot={}
var report=false
var particles=[]
var effects=preload("res://src/effects.gd").new()
var sfx={}
var mix=preload("res://src/weapon_mix.gd").new()
var optic
var flat=[]
var positional=[]
var attached={}
var storm=AudioStreamPlayer.new()
var stage=[]
var dread=preload("res://src/dread.gd").new()
var spray=[]
var ambient=[]
var edge=ColorRect.new()
var next_vapor=1.
var last_noise=0.
var dive=0.
var slide=0.
var slide_dir=Vector3.ZERO
var slide_cooldown=0.
var bank=0.
var quake=0.
var wind_mix=1.
var roof_check=0.
var sprint_blend=0.
var cover_filter=AudioEffectLowPassFilter.new()
var tinnitus=0.
var storm_bus
var hit_dir=Vector2.ZERO
var ricochet_gate=0.
const FieldContent=preload("res://src/field_content.gd")
var sync_text=""
func _ready():
	get_tree().auto_accept_quit=false
	perf.begin(get_tree())
	files.preferences()
	if OS.has_feature("web"):files.opts.Fullscreen=0
	display.owner_game=self
	display.size=Vector2(1920,1080)
	display.mouse_filter=Control.MOUSE_FILTER_IGNORE
	edge.size=Vector2(1920,1080)
	edge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	edge.material=ShaderMaterial.new()
	edge.material.shader=preload("res://fx/visor.gdshader")
	add_child(edge)
	add_child(display)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if !OS.get_cmdline_user_args().has("qa"):
		await get_tree().process_frame
		await get_tree().process_frame
		if quitting:return
	await FieldContent.prepare(self)
	if !quitting:initialize()
func initialize():
	add_child(hero)
	hero.collision_layer=4
	hero.collision_mask=3
	hull.shape=CapsuleShape3D.new()
	hull.shape.radius=.348
	hull.shape.height=1.81
	hull.position.y=.905
	hero.add_child(hull)
	hero.add_child(eye)
	eye.current=true
	eye.near=.035
	eye.far=185
	eye.add_child(beam)
	beam.position=Vector3(.1,-.04,-.23)
	beam.light_cull_mask=1
	beam.spot_angle=25
	beam.spot_range=23
	beam.spot_attenuation=.94
	beam.spot_angle_attenuation=1.39
	beam.shadow_bias=.046
	beam.light_color=Color("f9ecd4")
	beam.light_volumetric_fog_energy=.19
	add_child(street)
	add_child(effects)
	street.build()
	add_child(weather)
	weather.setup(eye)
	street.pools.prepare(street,eye)
	Hostile.prepare(self)
	eye.add_child(arms)
	arms.mount(self)
	if DisplayServer.get_name()!="headless":
		optic=preload("res://src/optic.gd").new()
		add_child(optic)
		move_child(optic,0)
		optic.setup(self)
	soundscape()
	options(true)
	await warm()
	if quitting:return
	loaded=true
	snapshot=files.read_save(self)
	menu()
var space_reverb=AudioEffectReverb.new()
func soundscape():
	for id in ["action","magfloor","bodymark","crown","finishhit","fluid","rack","pulse","cloth","breath","detent","shell","crumple","step0","step1","step2","step3","step4","step5","impact","voice3","voice4","wave","blast","storm","blaze","voice0","voice1","voice2","load","shot","handgun","clang","hurt","boot","motor","thunder","toggle"]:
		sfx[id]=load("res://fx/"+id+".wav")
	AudioServer.add_bus()
	var bus=AudioServer.bus_count-1
	AudioServer.set_bus_name(bus,"Boulevard")
	var reverb=space_reverb
	reverb.room_size=.83
	reverb.damping=.68
	reverb.wet=.19
	AudioServer.add_bus_effect(bus,reverb)
	var master=AudioEffectHardLimiter.new()
	master.ceiling_db=-1.2
	AudioServer.add_bus_effect(0,master)
	add_child(mix)
	mix.setup(sfx)
	sfx.effort=preload("res://fx/effort.wav")
	sfx.fracture=preload("res://fx/vm_fracture.wav")
	for i in 28:
		var s=AudioStreamPlayer.new()
		add_child(s)
		flat.append(s)
		var a=AudioStreamPlayer3D.new()
		a.bus="Boulevard"
		a.unit_size=2.8
		a.max_db=-3.
		a.panning_strength=1.27
		a.max_distance=28.
		positional.append(a)
		add_child(a)
	AudioServer.add_bus()
	storm_bus=AudioServer.bus_count-1
	AudioServer.set_bus_name(storm_bus,"Rainfall")
	AudioServer.add_bus_effect(storm_bus,cover_filter)
	storm.bus="Rainfall"
	add_child(storm)
	storm.stream=sfx.storm
	storm.volume_db=-18
	storm.play()
	for p in street.wrecks:
		var a=AudioStreamPlayer3D.new()
		a.position=p+Vector3.UP
		a.stream=sfx.blaze
		a.unit_size=5.
		a.volume_db=-14.
		a.max_distance=15.
		add_child(a)
		a.play(randf_range(0.,2.8))
		ambient.append(a)
func play(id,db=-6.,speed=1.):
	for a in flat:
		if !a.playing:
			a.bus="Weapons" if id in ["rack","action","detent","load","cloth","magfloor","handgun"] else "Master"
			a.volume_db=db
			a.stream=sfx[id]
			a.pitch_scale=speed
			a.play()
			break
func noise(id,p,db,speed,source=null):
	if quitting:return
	if p.distance_squared_to(eye.global_position)>784:return
	for a in positional:
		if !a.playing:
			a.position=p
			attached.erase(a)
			if source!=null:attached[a]=[weakref(source),p-source.position]
			a.stream=sfx[id]
			a.pitch_scale=speed
			a.volume_db=db-(7. if line(p,eye.global_position,1) else 0.)
			a.play()
			break
var trap=preload("res://src/ankle.gd").new()
var perf=preload("res://src/frame_log.gd").new()
var adaptive=preload("res://src/adaptive.gd").new()
var applied={}
func options(first=false):
	var config=files.opts
	var diff=[]
	for id in config:
		if applied.get(id)!=config[id]:diff.append(id)
	if diff.is_empty():return
	perf.applying(diff)
	var t=Time.get_ticks_usec()
	var graphics="Graphics" in diff
	var screen="Resolution" in diff or "Fullscreen" in diff
	var budget=config.Graphics==5
	var level=1 if budget else config.Graphics
	var sampling="Anti-aliasing" in diff or (graphics and (budget or applied.get("Graphics")==5))
	var vp=get_viewport()
	var aa=config["Anti-aliasing"]
	if !weather.strong and aa!=2:aa=-1
	if "Audio" in diff:AudioServer.set_bus_volume_db(0,linear_to_db(config.Audio*.097))
	if "Intensity" in diff:trap.enabled(self)
	if "Gore" in diff:effects.gore=config.Gore
	if "Lamp power" in diff:beam.light_energy=config["Lamp power"]*.92
	t=perf.step("controls",t)
	if graphics:
		weather.quality(level,budget)
		t=perf.step("environment",t)
		if optic:optic.wet_surfaces(level>=2)
		var mq=Viewport.MSAA_2X if config.Graphics>=1 else Viewport.MSAA_DISABLED
		if optic and optic.target.msaa_3d!=mq:optic.target.msaa_3d=mq
		vp.mesh_lod_threshold=[2.5,1.8,1.3,1.,.75,2.1][config.Graphics]
		if beam.shadow_enabled!=(config.Graphics>=1):beam.shadow_enabled=config.Graphics>=1
		t=perf.step("viewmodel+lod",t)
		street.quality(level,weather.strong and !budget)
		t=perf.step("street+probes",t)
		weather.focus(mode in ["Terminal","Confirm","Lost"])
	if sampling:
		if aa!=1 and vp.use_taa:vp.use_taa=false
		var samples=Viewport.MSAA_2X if aa==2 else Viewport.MSAA_DISABLED
		if vp.msaa_3d!=samples:vp.msaa_3d=samples
		var fx=Viewport.SCREEN_SPACE_AA_FXAA if aa==0 else Viewport.SCREEN_SPACE_AA_DISABLED
		if weather.strong and vp.screen_space_aa!=fx:vp.screen_space_aa=fx
		var scaling=Viewport.SCALING_3D_MODE_FSR2 if aa==3 else Viewport.SCALING_3D_MODE_BILINEAR
		if vp.scaling_3d_mode!=scaling:vp.scaling_3d_mode=scaling
		if aa==1 and !vp.use_taa:vp.use_taa=true
		if aa==3:vp.fsr_sharpness=.38
		t=perf.step("AA",t)
	if "Lighting" in diff or graphics:
		weather.lighting(config.Lighting!=0,config.Lighting==2)
		t=perf.step("lighting",t)
	var window=DisplayServer.get_name()!="headless" and !(first and "--windowed" in OS.get_cmdline_args())
	if screen and window:
		var target_mode=DisplayServer.WINDOW_MODE_FULLSCREEN if config.Fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode()!=target_mode and !(first and OS.has_feature("web")):
			DisplayServer.window_set_mode(target_mode)
		t=perf.step("window_mode",t)
		if !config.Fullscreen and !OS.has_feature("web"):
			var dimensions=[Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1440),Vector2i(3840,2160)][config.Resolution]
			if DisplayServer.window_get_size()!=dimensions:DisplayServer.window_set_size(dimensions)
		t=perf.step("resolution",t)
	if screen or sampling:
		var ratio=.70 if aa==3 else 1.
		if window and config.Resolution and (config.Fullscreen or OS.has_feature("web")):
			var h=DisplayServer.window_get_size().y if OS.has_feature("web") else DisplayServer.screen_get_size().y
			ratio=clampf(ratio*[0.,1080.,1440.,2160.][config.Resolution]/maxf(h,1.),.25,2.)
		adaptive.setup(vp,optic,budget,ratio/.70 if aa==3 and budget else ratio)
		perf.step("render_scale",t)
	applied=config.duplicate()
func change_option():
	var now=Time.get_ticks_usec()
	if !files.remember():message("Could not save preferences")
	perf.step("config_save",now)
	options()
var old_eye:Transform3D
var new_eye:Transform3D
var camera_ready=false
var gait=Vector2.ZERO
func state(s):
	if camera_ready:
		eye.global_transform=new_eye
		arms.undo_render()
	camera_ready=false
	mode=s
	Engine.max_fps=0 if s=="Street" else 90
	effects.freeze_items(s!="Street")
	if trap.z and trap.z.physics:trap.z.physics.pause(s!="Street",trap.z)
	for z in crowd:
		if z.physics:z.physics.pause(s!="Street",z)
	if OS.has_feature("web"):
		var win=JavaScriptBridge.get_interface("window")
		win.tramMode=s
		if s=="Settings":files.opts.Fullscreen=int(DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN)
	weather.focus(s in ["Terminal","Confirm","Lost"])
	stamp=0.
	actions.clear()
	keys.clear()
	lockout=.105
	remapping=""
	display.index=0
	display.rows.clear()
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if s=="Street" else Input.MOUSE_MODE_VISIBLE
	for a in positional:a.stream_paused=s not in ["Street","Terminal"]
var spare=[]
var planning=0
var budget_frame=-1
func can_plan():
	var frame=Engine.get_physics_frames()
	if frame!=budget_frame:
		planning=0
		budget_frame=frame
	if planning>=3:return false
	planning+=1
	return true
func borrow(p,n,rush):
	var z
	var kind=n%3
	var index=-1
	for i in range(spare.size()-1,-1,-1):
		if spare[i].model_id==kind:
			index=i
			break
	if index<0:
		for old in crowd:
			if old.model_id==kind and old.hp<=0 and old.corpse.sleeping:
				crowd.erase(old)
				park(old)
				index=spare.size()-1
				break
	if index<0:
		z=Hostile.new()
		add_child(z)
	else:z=spare.pop_at(index)
	z.spawn(self,p,n,rush)
	return z
func park(z):
	effects.corpses.erase(z)
	for sound in attached.keys():
		if attached[sound][0].get_ref()==z:
			sound.stop()
			attached.erase(sound)
	z.park()
	var count=0
	for other in spare:
		if other.model_id==z.model_id:count+=1
	if count<12:spare.append(z)
	else:z.queue_free()
func warm():
	# Keep the loader in front of actual first draws including the two weapon rigs.
	for i in 36:
		var z=Hostile.new()
		add_child(z)
		z.spawn(self,Vector3(0,0,-8.),i,true)
		park(z)
	effects.prepare()
	if DisplayServer.get_name()!="headless" and !"qa" in OS.get_cmdline_user_args():
		hero.position=Vector3(0,0,14.1)
		eye.position=Vector3.UP*1.61
		arms.visible=true
		var z=borrow(Vector3(0,0,10.),2,true)
		var other_a=borrow(Vector3(-1.,0.,10.),1,true)
		var other_b=borrow(Vector3(1.,0.,10.),0,true)
		var original=arms.slot
		arms.update(.016,Vector2.ZERO,false)
		for slot in arms.slot_count():
			if slot==0 and !FieldContent.rifle_ready():continue
			arms.slot=slot
			arms.select_rig()
			arms.animate(0.)
			arms.flare.visible=true
			effects.preview(eye.global_position)
			await RenderingServer.frame_post_draw
			if quitting:return
		arms.slot=original
		arms.reset()
		arms.select_rig()
		park(z)
		park(other_a)
		park(other_b)
		effects.reset()
		arms.visible=false
		await get_tree().process_frame
func clean():
	dread.reset(self)
	trap.clear(self)
	effects.reset()
	for e in crowd+stage:
		park(e)
	crowd.clear()
	stage.clear()
	attached.clear()
	for p in particles:p[0].queue_free()
	particles.clear()
	for a in flat+positional:
		a.stop()
		a.stream_paused=false
	storm.volume_db=-17.
func menu():
	clean()
	state("Terminal")
	hero.position=Vector3(0,.01,14.4)
	hero.rotation=Vector3.ZERO
	eye.position=Vector3(0,1.51,0)
	eye.fov=65
	beam.visible=false
	arms.visible=false
	street.car.position.z=-64.
	street.used([],true)
	eye.rotation=Vector3(-.085,0.,0.)
	for i in 12:
		var z=borrow(Vector3(0,0,2),i,true)
		z.collision_layer=0
		z.regions.disable()
		z.gait=1.
		z.phase=fposmod(1.7+i*2.35,TAU)
		stage.append(z)
		procession(z,i,.0)
# Split around the camera, then recycle behind the back rank out of view.
func procession(z,i,dt):
	var lane=i%3
	var speed=[.59,.66,.63][lane]
	var gap=[2.82,4.32,7.44][lane]+int(i/3)*4.37
	var d=fposmod(gap+.42-z.clock*speed+i*.719*speed,17.48)-.42
	var side=[1.,-1.,1.][lane]
	var base=[.96,.08,2.54][lane]
	var x=base+(1.-smoothstep(.0,2.65,d))*[.49,1.24,.22][lane]
	var prev=z.position
	z.position=Vector3(side*x,0,14.4-d)
	var step=z.position-prev
	var recycled=dt==.0 or step.length_squared()>4.
	if recycled:z.capture.locks=[null,null]
	z.rotation.y=lerp_angle(z.rotation.y,clampf(-side*.26*base/maxf(.75,d),-.31,.31),1.-exp(-dt*7.)) if !recycled else -.09*side
	z.pose(dt,speed if recycled else step.length()/dt)
	z.actor.sync()
	z.ground_contact()
	if recycled:z.reset_motion()
func spawn(p,rush,n=-1):
	perf.event("spawn")
	if n<0:
		n=counter
		counter+=1
	var e=borrow(p,n,rush)
	siege.tune(e)
	crowd.append(e)
	return e
func start(resume=false):
	dive=0.
	slide=0.
	slide_cooldown=0.
	quake=0.
	bank=0.
	roof_check=0.
	sprint_blend=0.
	tinnitus=0.
	hit_dir=Vector2.ZERO
	clean()
	state("Street")
	minutes=0.
	done=[]
	remaining=0.
	wave=0
	siege.reset(self)
	life=100
	pain=0.
	immunity=2.
	charge=100.
	stamina=100.
	bandages=2
	yaw=0.
	pitch=0.
	walk=0.
	low=false
	indicator=0.
	kills=0
	counter=0
	target=""
	hero.position=Vector3(0,.025,14.1)
	hero.velocity=Vector3.ZERO
	arms.visible=true
	arms.slot=arms.SG
	arms.loaded=[30,14,6,30]
	arms.pockets=[120,42,36,90]
	beam.visible=false
	street.car.position.z=-64.
	if resume and files.valid(self,snapshot):
		var a=snapshot.player
		hero.position=Vector3(a[0],.025,a[1])
		yaw=a[2]
		pitch=a[3]
		life=int(a[4])
		bandages=int(a[5])
		charge=a[6]
		beam.visible=bool(a[7])
		var w=snapshot.weapon
		arms.slot=int(w[0]) if int(w[0])<arms.slot_count() else (0 if FieldContent.rifle_ready() else arms.SG)
		if arms.slot==0 and !FieldContent.rifle_ready():arms.slot=arms.SG
		var rifle=snapshot.get("carbine",[30,90])
		var tube=snapshot.get("shotgun",[6,36])
		arms.loaded=[int(w[1]),int(w[2]),int(tube[0]),int(rifle[0])]
		arms.pockets=[int(w[3]),int(w[4]),int(tube[1]),int(rifle[1])]
		var q=snapshot.mission
		remaining=q[0]
		wave=int(q[1])
		kills=int(q[2])
		minutes=q[3]
		counter=int(q[4])
		done=snapshot.events.duplicate()
		for r in snapshot.crowd:
			var e=spawn(Vector3(r[0],0,r[1]),bool(r[4]),int(r[2]))
			e.hp=r[3]
			if snapshot.has("injured"):e.injured=int(snapshot.injured[crowd.size()-1])
			if snapshot.has("loss") and effects.gore==2:
				for id in range(2,6):
					if int(snapshot.loss[crowd.size()-1]) & (1<<id):e.sections.cut(e,id,false)
		siege.restore(snapshot)
		trap.start(self,snapshot.get("ankle",[]))
	else:
		siege.begin()
		trap.start(self,[trap.DORMANT,trap.SITE.x,trap.SITE.z,75.])
	street.used(done,true)
	hero.rotation.y=yaw
	eye.rotation=Vector3(pitch,0,0)
	eye.position=Vector3.UP*1.61
	arms.reset()
	gait=Vector2.ZERO
	arms.select_rig()
	if !resume:arms.first=arms.ENTRY
	message("Checkpoint restored" if resume else "Survive the waves. Restore Line 07 for optional extraction.")
	if !resume:
		siege.tick(0.)
		save()
func save():
	var rec=files.record(self)
	if !files.valid(self,rec) or !files.put(files.SAVE,rec):
		message("Could not write checkpoint")
		return false
	snapshot=rec
	return true
func message(s):
	tip=s
	fade=4.
func line(a,b,mask):
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,mask))
func attract(radius):
	for z in crowd:
		if z.position.distance_to(hero.position)<radius:z.investigate(hero.position)
func damage(amount,source=null):
	if mode!="Street" or immunity>0:return
	life=maxi(0,life-amount)
	immunity=.59
	pain=.78
	hit_dir=Vector2.ZERO
	if source:
		var offset=hero.global_basis.inverse()*(source.position-hero.position)
		hit_dir=Vector2(offset.x,offset.z).normalized()
	quake=maxf(quake,.44)
	arms.incident=1.
	play("hurt",-5)
	if !life:
		state("Lost")
		play("voice0",-6,.73)
func impact(r,harm,heard={}):
	perf.event("impact")
	var target=r.collider.get_meta("target",null) if r.collider is Area3D else null
	var infected=target!=null
	if infected:
		if !is_instance_valid(target) or target.hp<=0:return
		var joint=int(r.collider.get_meta("bone"))
		critical=joint==4
		var dir=eye.global_position.direction_to(r.position)
		target.contact(r.position,dir,joint)
		if target==trap.z and critical:harm=maxf(harm,target.hp)
		target.struck(harm,critical)
		if target==trap.z:trap.after_hit()
		var killed=target.hp<=0
		effects.wound(self,r.position,dir,critical,killed,target)
		if critical and !heard.has("head"):
			heard["head"]=true
			play("crown",arms.tune.hit_volume,randf_range(.96,1.04))
		if killed and !heard.has("kill"):
			heard["kill"]=true
			play("finishhit",arms.tune.hit_volume-1.,randf_range(.96,1.04))
		if !heard.has("flesh"):
			heard["flesh"]=true
			if !critical and !killed:play("bodymark",arms.tune.hit_volume,randf_range(.96,1.04))
			if effects.gore>0:noise("fluid",r.position,-10. if critical else -13.,randf_range(.88,1.12))
		critical=heard.has("head")
		fatal=heard.has("kill")
		indicator=arms.tune.kill_seconds if fatal else (arms.tune.critical_seconds if critical else arms.tune.hit_seconds)
		return
	var track=absf(absf(r.position.x)-1.71)
	var metal=r.position.y<.1 and absf(track-.76)<.12
	for wreck in street.wrecks:
		if wreck.distance_squared_to(r.position)<7.5:
			metal=true
			break
	if !heard.has(metal):
		heard[metal]=true
		noise("clang" if metal else "impact",r.position,-12 if metal else -10,randf_range(.88,1.16))
		if metal:effects.sparks(r.position,r.normal)
		else:effects.hit(r.position,r.normal,false)
	else:effects.stain(r.position,r.normal,false,.084)
func blast():
	var nearest=street.wrecks[0]
	for pos in street.wrecks:
		if pos.distance_squared_to(hero.position)<nearest.distance_squared_to(hero.position):nearest=pos
	var location=nearest+Vector3.UP*1.64
	effects.explode(location,self)
	var force=1.-smoothstep(2.,21.,location.distance_to(hero.position))
	quake=maxf(quake,.75*force)
	tinnitus=.47*force
	edge.material.set_shader_parameter("epicentre",eye.unproject_position(location)/get_viewport().get_visible_rect().size if !eye.is_position_behind(location) else Vector2(.5,.5))
	noise("blast",location,-2.,randf_range(.88,1.13))
	play("blast",-17.,.87)
func mission():
	for k in NAMES:
		if k not in done:return k
	return "exit"
func objective():
	if remaining>0:return "Defend tram 07   /   %02ds"%ceili(remaining)
	if "west" not in done and "east" not in done:return "Recover both fuses   /   0 of 2"
	return NAMES[mission()]
func focus_item():
	target=""
	var score=.75
	for id in street.points:
		if id in done:continue
		var p=street.points[id].pos
		var direction=p-eye.global_position
		var value=-eye.global_basis.z.dot(direction.normalized())
		if direction.length()>2.78 or value<=score:continue
		var hit=line(eye.global_position,p,1)
		if hit and hit.position.distance_to(p)>.82:continue
		target=id
		score=value
func use(id):
	if id=="" or id in done:return
	if id in TEXT:
		note=id
		state("Read")
		play("toggle")
		return
	if id=="switch" and !("east" in done and "west" in done):
		message("Two traction fuses required. Check the map.")
		return
	if id=="call" and "switch" not in done:
		message("Restore line power first.")
		return
	if id=="exit":
		if "call" not in done or remaining>0:
			message("The tram has no traction yet.")
			return
		state("Leaving")
		arms.visible=false
		beam.visible=false
		play("motor",-8)
		play("clang",-6)
		return
	done.append(id)
	play("toggle",-8)
	if id.begins_with("aid"):
		bandages=mini(30,bandages+1)
		message("Bandage   +1")
	elif id.begins_with("ammo"):
		arms.pockets[0]=mini(999,arms.pockets[0]+60)
		arms.pockets[1]=mini(999,arms.pockets[1]+18)
		arms.pockets[2]=mini(999,arms.pockets[2]+10)
		arms.pockets[3]=mini(999,arms.pockets[3]+60)
		message("AK-47 +60   Mark 23 +18   Shotgun +10   Carbine +60")
	elif id in ["west","east"]:
		message("Traction fuse secured. Check the evacuation map.")
		play("voice2",-8,.76)
	elif id=="switch":
		play("motor",-9)
		message("Barricade lowered. Follow the tracks north.")
	elif id=="call":
		remaining=48.
		arms.pockets[0]=mini(999,arms.pockets[0]+105)
		arms.pockets[1]=mini(999,arms.pockets[1]+42)
		arms.pockets[2]=mini(999,arms.pockets[2]+18)
		arms.pockets[3]=mini(999,arms.pockets[3]+90)
		bandages=mini(30,bandages+1)
		play("clang",-4)
		message("Starter engaged. Hold out until the bell rings.")
	street.used(done,false)
	if !street.points[id].supply:save()
func assault(dt):
	siege.tick(dt)
	dread.tick(self,dt)
	if remaining>0:
		remaining=maxf(0.,remaining-dt)
		if remaining<=0:
			play("clang",-3)
			message("Tram ready. Board on the left or keep fighting.")
			save()
func held(action):
	return keys.has(files.commands[action])
func _input(e):
	if !loaded or quitting:return
	if mode=="Settings" and display.slider_input(e):return
	if e is InputEventMouseMotion:
		if mode=="Street" and lockout<=0 and (!OS.has_feature("web") or e.screen_relative.length_squared()<160000):
			var v=e.screen_relative*.00031*files.opts.Sensitivity*(1.-arms.weight*.41)
			yaw-=v.x
			pitch=clampf(pitch-v.y,-1.47,1.47)
			arms.sway=(arms.sway-.078*v).limit_length(.031)
		return
	var code=0
	if e is InputEventKey and !e.echo:code=int(e.physical_keycode if e.physical_keycode else e.keycode)
	elif e is InputEventMouseButton:code=-int(e.button_index)
	if !code:return
	if !e.pressed:
		keys.erase(code)
		return
	if remapping!="":
		if code not in [KEY_ESCAPE,KEY_F8]:
			var other=files.commands.find_key(code)
			if other!=null:files.commands[other]=files.commands[remapping]
			files.commands[remapping]=code
			files.remember()
		remapping=""
		return
	if code==KEY_F8:
		report=!report
		return
	if code==KEY_ESCAPE:
		match mode:
			"Street":state("Break")
			"Break","Plan","Read":state("Street")
			"Lost","Won","Confirm":menu()
			"Settings":state(page)
			"Keys":state("Settings")
		return
	if mode=="Plan" and code==files.commands.Map:
		state("Street")
		return
	if mode!="Street":
		display.select_event(e,code)
		return
	keys[code]=true
	var action=files.commands.find_key(code)
	if action!=null:actions.append(action)
	if code in [-4,-5]:
		keys.erase(code)
		if action==null:
			var first_slot=0 if FieldContent.rifle_ready() else 1
			arms.switch_to(first_slot+posmod(arms.slot-first_slot+(1 if code==-5 else -1),arms.slot_count()-first_slot))
func command(id):
	match id:
		"Fire":arms.shoot()
		"Inspect":
			arms.examine()
		"Reload":arms.reload()
		"Rifle":arms.switch_to(0)
		"Pistol":arms.switch_to(1)
		"Shotgun":arms.switch_to(arms.SG)
		"Carbine":arms.switch_to(arms.CARBINE)
		"Strike":
			if trap.holding():trap.kick(self)
			else:arms.melee()
		"Jump":
			if hero.is_on_floor() and !low and !trap.holding():hero.velocity.y=4.35
		"Map":state("Plan")
		"Interact":use(target)
		"Lamp":
			if charge>4 or beam.visible:
				beam.visible=!beam.visible
				play("toggle")
		"Bandage":
			if bandages and life<100:
				life=mini(100,life+48)
				bandages-=1
				play("toggle",-5,.73)
			else:message("No bandages" if !bandages else "Health full")
func controller(dt):
	hero.rotation.y=yaw
	var duck=held("Crouch")
	slide_cooldown=maxf(0.,slide_cooldown-dt)
	slide=maxf(0.,slide-dt)
	var momentum=Vector3(hero.velocity.x,0,hero.velocity.z)
	dive=maxf(0.,dive-dt)
	# Sprint, jump and tuck in midair to commit to a short forward dive.
	if duck and !low and !hero.is_on_floor() and held("Sprint") and held("Forward") and momentum.length()>4.6 and slide_cooldown<=0. and stamina>=12.:
		dive=.48
		slide_cooldown=1.5
		slide_dir=momentum.normalized()
		hero.velocity=slide_dir*8.15+Vector3.DOWN*1.5
		stamina-=12.
		play("cloth",-6,.84)
	if duck and !low and hero.is_on_floor() and held("Sprint") and slide_cooldown<=0. and momentum.length()>5. and stamina>=12.:
		slide=.58
		slide_cooldown=1.5
		slide_dir=momentum.normalized()
		stamina-=12.
		play("cloth",-6,.72)
		play("step3",-8,.69)
		quake=.22
	if !duck or hero.is_on_wall():slide=0.
	low=duck
	hull.shape.height=move_toward(hull.shape.height,1.19 if low else 1.81,dt*4.3)
	hull.position.y=hull.shape.height*.5
	var stick=Vector3(int(held("Strafe right"))-int(held("Strafe left")),0,int(held("Reverse"))-int(held("Forward"))).normalized()
	var run=held("Sprint") and !held("Aim") and stick.length() and !low and stamina>0
	stamina=clampf(stamina+dt*(-12. if run else (0. if held("Sprint") else 17.)),0.,100.)
	var speed=1.66 if low else (6.34 if run else (2.31 if held("Aim") else 3.97))
	var wish=hero.basis*stick*speed
	if dive>0.:wish=slide_dir*7.65
	if slide>0.:
		wish=slide_dir*lerpf(2.,8.35,smoothstep(.0,.54,slide))+hero.basis*stick*.57
	var accel=(32 if hero.is_on_floor() else 9)*dt
	hero.velocity.x=move_toward(hero.velocity.x,wish.x,accel)
	hero.velocity.z=move_toward(hero.velocity.z,wish.z,accel)
	if trap.holding():hero.velocity=Vector3.ZERO
	hero.velocity.y-=dt*13.8
	hero.move_and_slide()
	if dive>0. and (hero.is_on_wall() or hero.is_on_floor()):
		dive=0.
		if duck and !hero.is_on_wall():slide=.33
	var pace=Vector2(hero.velocity.x,hero.velocity.z).length() if hero.is_on_floor() else .0
	var old=floori(walk/PI)
	walk+=dt*pace*1.83
	if old!=floori(walk/PI):
		play("step"+str(randi()%6),-18 if low else -11,randf_range(.91,1.15))
		attract(1.6 if low else (11. if run else 4.1))
	var footfall=Vector2(sin(walk),sin(walk*2))*.0036*pace*files.opts["Camera sway"]
	gait=gait.lerp(footfall,1.-exp(-dt*22.))
	var motion=gait*files.opts["Camera sway"]
	eye.position=Vector3(motion.x*.54,hull.shape.height-.18+.57*motion.y+.0031*sin(age*2.2),0)
	eye.rotation=arms.camera_kick(dt)+Vector3(pitch,0,files.opts["Camera sway"]*(motion.x*(.52-.26*arms.weight)+pain*.042))
	var sway=files.opts["Camera sway"]
	sprint_blend=move_toward(sprint_blend,1. if run or slide>0 else 0.,dt*4.)
	bank=lerpf(bank,-stick.x*(.043 if run else .023)-.061*sin(PI*slide/.58),1.-exp(-dt*9.))
	quake=move_toward(quake,0.,dt*1.68)
	eye.rotation.z+=sway*.104*sin(PI*dive/.48)
	eye.rotation.z+=sway*(bank+quake*.023*sin(minutes*59.))*(1.-arms.weight*.87)
	eye.rotation.x+=sway*(.026*quake*sin(minutes*82.)-.43*arms.land+.12*motion.y)*(.99-.84*arms.weight)
	eye.position.y-=.088*sin(PI*slide/.58)
	arms.update(dt,motion,run)
	roof_check-=dt
	if roof_check<=0.:
		roof_check=.21
		wind_mix=.17 if line(eye.global_position,eye.global_position+Vector3.UP*18.,1) else 1.
		space_reverb.wet=.18 if wind_mix>.5 else .36
		space_reverb.room_size=.83 if wind_mix>.5 else .48
		space_reverb.predelay_msec=76. if wind_mix>.5 else 19.
		weather.splash.visible=wind_mix>.5
		weather.drops.visible=wind_mix>.5
	tinnitus=maxf(0.,tinnitus-dt)
	cover_filter.cutoff_hz=lerpf(cover_filter.cutoff_hz,lerpf(880.,17800.,wind_mix*wind_mix)*(1.-tinnitus),1.-exp(-6.*dt))
	AudioServer.set_bus_volume_db(storm_bus,lerpf(AudioServer.get_bus_volume_db(storm_bus),-10.*(1.-wind_mix)-tinnitus*10.,dt*5.))
	if beam.visible:
		charge=maxf(0.,charge-dt*.96)
		if charge<=0:
			beam.visible=false
			message("Lamp exhausted. Recharging.")
	else:charge=minf(100.,charge+dt*1.9)
func _physics_process(dt):
	if mode!="Street" or quitting:return
	if OS.has_feature("web") and lockout<=0. and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
		state("Break")
		return
	if camera_ready:
		eye.global_transform=new_eye
		arms.undo_render()
	arms.begin_step()
	old_eye=eye.global_transform
	for z in crowd:z.physics_pose()
	if trap.z:trap.z.physics_pose()
	minutes+=dt
	lockout-=dt
	pain=maxf(0.,pain-dt*1.25)
	immunity-=dt
	indicator-=dt
	fade-=dt
	controller(dt)
	arms.end_step()
	new_eye=eye.global_transform
	camera_ready=true
	focus_item()
	for cmd in actions.duplicate():
		command(cmd)
		if mode!="Street":return
	actions.clear()
	if arms.slot in [0,arms.CARBINE] and held("Fire"):arms.shoot()
	assault(dt)
	street.tick(dt,done)
	trap.tick(self,dt)
	if mode!="Street":return
	for i in range(crowd.size()-1,-1,-1):
		var z=crowd[i]
		z.tick(dt)
		if z.death>10.:
			crowd.remove_at(i)
			park(z)
		if mode!="Street":return
	siege.count()
	next_vapor-=dt
	if next_vapor<=0. and wind_mix>.52 and arms.weight<.2:
		next_vapor=randf_range(3.,4.7)
		effects.jets.emit(effects,"breath",eye.to_global(Vector3(-.105,-.18,-.34)),-eye.global_basis.z)
	effects.tick(dt)
	for sound in attached.keys():
		var pair=attached[sound]
		var enemy=pair[0].get_ref()
		if !sound.playing or !enemy:attached.erase(sound)
		else:sound.position=enemy.position+pair[1]
	for i in range(particles.size()-1,-1,-1):
		var p=particles[i]
		p[1]-=dt
		p[2].y-=dt*12
		if p.size()>3:p[0].rotate_x(dt*32.)
		p[0].position+=p[2]*dt
		if p.size()>3 and p[0].position.y<.015:
			p[1]=0.
			noise("shell",p[0].position,-13,randf_range(.8,1.3))
		if p[1]<=0.:
			p[0].queue_free()
			particles.remove_at(i)
var last_view=Vector3.ZERO
func _process(dt):
	if quitting:return
	display.queue_redraw()
	edge.material.set_shader_parameter("timecode",age)
	edge.material.set_shader_parameter("wave_power",quake*files.opts["Camera sway"] if mode=="Street" else 0.)
	edge.material.set_shader_parameter("wet",wind_mix*(1.-.78*arms.weight) if mode=="Street" and files.opts.Graphics>=1 else 0.)
	edge.material.set_shader_parameter("hurt",pain if mode=="Street" else 0.)
	edge.material.set_shader_parameter("side",hit_dir)
	stamp+=dt
	age+=dt
	if !loaded:return
	adaptive.tick(get_viewport(),mode=="Street")
	if mode=="Street" and camera_ready:
		var alpha=Engine.get_physics_interpolation_fraction()
		eye.global_transform=old_eye.interpolate_with(new_eye,alpha)
		arms.render(alpha)
		var frustum=eye.global_transform.affine_inverse()
		var slope=tan(deg_to_rad(eye.fov)*.5)*get_viewport().get_visible_rect().size.aspect()
		for z in crowd:
			if z.in_view(frustum,slope):z.present(alpha)
		if trap.z and trap.phase!=trap.DORMANT:trap.z.present(alpha)
	if weather.update(dt,eye,!files.opts.Lightning):play("thunder",-7,randf_range(.86,1.06))
	var facing=-eye.global_basis.z
	var shutter=Vector2.ZERO
	if mode=="Street" and files.opts.Graphics in [2,3,4] and files.opts["Camera sway"] and arms.weight<.2 and dt>.0001 and dt<.085:
		var turn=eye.global_basis.transposed()*last_view
		var vel=Vector2(turn.x,-turn.y)/dt
		var speed=vel.length()
		if speed>2.65 and speed<24. and turn.z<-.75:
			shutter=vel.normalized()*Vector2(.0016,.00284)*smoothstep(2.65,7.8,speed)
	last_view=facing
	edge.material.set_shader_parameter("shutter",shutter)
	weather.meter(dt,eye,wind_mix,street.fires)
	street.rain(weather.wetness,weather.gust,weather.rain_level)
	if !stage.is_empty() and mode in ["Terminal","Confirm"]:
		dread.menu(self,dt)
		street.tick(dt,[])
		eye.rotation=Vector3(-.085+.005*sin(age*.71),-.012*sin(age*.47),0.)
		for i in stage.size():
			var z=stage[i]
			z.clock+=dt
			procession(z,i,dt)
	if mode=="Lost":
		eye.position.y=move_toward(eye.position.y,.34,dt*1.9)
		eye.rotation.z=move_toward(eye.rotation.z,1.3,dt*1.8)
	elif mode=="Leaving":
		hero.position=Vector3(-6,0,-53)
		hero.rotation.y=0.
		eye.position=Vector3(0,1.26+stamp*.28,0)
		street.car.position.z=-64.-minf(4.05,stamp*stamp*.27)
		eye.look_at(street.car.position+Vector3.UP*1.68)
		if stamp>4.:state("Won")
	weather.wind(eye,hero.velocity,wind_mix,slide+dive)
	street.pools.refresh(dt,eye)
func _exit_tree():
	perf.close(get_tree())
func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and mode=="Street":state("Break")
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():shutdown()
func shutdown():
	if quitting:return
	quitting=true
	perf.close(get_tree())
	var start_ms=Time.get_ticks_msec()
	while Time.get_ticks_msec()-start_ms<110:await get_tree().process_frame
	for a in flat+positional+ambient+[storm]:
		a.stop()
		a.stream=null
	for a in mix.voices.values():a.stop()
	sfx.clear()
	while Time.get_ticks_msec()-start_ms<506:await get_tree().process_frame
	get_tree().quit()
