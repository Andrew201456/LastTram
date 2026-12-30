extends SceneTree
var caps=[]
var g
class Old extends Node:
	var sfx={}
	var flat=[]
	var positional=[]
	var ambient=[]
	var street={"wrecks":[]}
	var storm_bus
	var mix
	var storm=AudioStreamPlayer.new()
	var cover_filter=AudioEffectLowPassFilter.new()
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
		AudioServer.add_bus_effect(0,AudioEffectLimiter.new())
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
				a.bus="Boulevard" if id in ["shot","handgun","rack"] else "Master"
				a.volume_db=db
				a.stream=sfx[id]
				a.pitch_scale=speed
				a.play()
				break
func cap(i):
	var e=AudioEffectCapture.new()
	e.buffer_length=6.
	AudioServer.add_bus_effect(i,e)
	caps.append(e)
func _initialize():call_deferred("go")
func go():
	seed(731)
	var newer="new" in OS.get_cmdline_user_args()
	var host=Node.new()
	root.add_child(host)
	g=Old.new()
	host.add_child(g)
	g.soundscape()
	g.storm.stop()
	if newer:
		g.mix=load("res://src/weapon_mix.gd").new()
		g.add_child(g.mix)
		g.mix.setup(g.sfx)
	AudioServer.set_bus_volume_db(0,linear_to_db(.679))
	cap(0)
	var limiter=AudioServer.get_bus_effect(0,0)
	AudioServer.swap_bus_effects(0,0,1)
	cap(0)
	if newer:cap(AudioServer.get_bus_index("Weapons"))
	var mx=0
	var first_peaks=[]
	var t=Time.get_ticks_msec()
	for n in 30:
		if newer:g.mix.fire(false,false)
		else:
			g.play("action",-8.5,randf_range(.96,1.04))
			g.play("shot",-4.,randf_range(.96,1.04))
		mx=maxi(mx,g.flat.filter(func(x):return x.playing).size())
		while Time.get_ticks_msec()<t+(n+1)*100:await process_frame
	await create_timer(1.).timeout
	if newer:print("voices ",g.mix.voices.size())
	print("30 shots max pooled players ",mx," limiter ",limiter)
	for c in caps:
		var data=c.get_buffer(c.get_frames_available())
		var peak=0.
		var clips=0
		var first=-1.
		var sq=0.
		for i in data.size():
			var a=maxf(absf(data[i].x),absf(data[i].y))
			peak=maxf(peak,a)
			sq+=a*a
			if a>=1.:
				clips+=1
				if first<0:first=i/AudioServer.get_mix_rate()
		var stats=[]
		for j in 6:
			var top=0.
			for i in range(j*4410,mini(data.size(),(j+1)*4410)):top=maxf(top,abs(data[i].x))
			stats.append(snappedf(linear_to_db(top),.01))
		print("first six 100ms peaks ",stats)
		print("frames ",data.size()," peak dB ",linear_to_db(peak)," RMS ",linear_to_db(sqrt(sq/maxi(1,data.size())))," >=0dB ",clips," first ",first)
	g.free()
	quit()
