extends SceneTree
var g
var a
var passed=0
var failed=0
func _initialize():call_deferred("go")
func verify(value,note):
	if value:passed+=1
	else:failed+=1
	print("PASS " if value else "FAIL ",note)
func advance(n):
	for i in n:
		g.minutes+=1./120.
		a.update(1./120.,Vector2.ZERO,false)
func go():
	if !"qa" in OS.get_cmdline_user_args():quit(2);return
	g=load("res://Square.tscn").instantiate()
	root.add_child(g)
	g.start()
	g.set_physics_process(false)
	g.set_process(false)
	a=g.arms
	advance(90)
	verify(a.slot==1 and a.first==0 and a.loaded==[30,14],"fresh game selects pistol, keeps rifle")
	verify(a.parts[1].has_node("Trigger") and a.left.get_bone_count()==22 and a.right.get_bone_count()==22,"articulated components")
	g.keys[-2]=true
	advance(26)
	verify(a.weight==1 and a.position.distance_to(Vector3(0,-.008,-.301))<.0002,"aligned ADS")
	g.keys.clear()
	advance(22)
	verify(a.weight==0.,"ADS exit")
	a.examine()
	a.examine()
	advance(85)
	verify(a.mags[1].position.y<-.04 and a.loaded[1]==14,"ammo check without transfer")
	advance(100)
	a.loaded[1]=1
	a.shoot()
	advance(36)
	verify(a.loaded[1]==0 and a.bolts[1].position.z>.044,"last round slide lock")
	a.reload()
	verify(is_equal_approx(a.timer,2.38),"empty reload length")
	advance(126)
	verify(a.loaded[1]==0 and a.mags[1].position.y<-.18,"magazine leaves well before refill")
	a.switch_to(0)
	advance(51)
	verify(a.loaded[1]==0 and a.pockets[1]==42 and a.slot==0,"interruption preserves ammunition")
	g.save()
	g.start(true)
	verify(a.slot==0 and a.pockets==[120,42],"rifle save restored")
	a.switch_to(1)
	advance(49)
	for k in 3:
		a.loaded[1]=[0,8,2][k]
		g.life=[100,100,21][k]
		var total=a.loaded[1]+a.pockets[1]
		a.reload()
		verify(is_equal_approx(a.timer,[2.38,1.86,1.61][k]),"duration %d"%k)
		advance(295)
		verify(a.loaded[1]==14 and a.pockets[1]+14==total and a.mags[1].position.length()<.001,"transfer once and reseat %d"%k)
	g.life=100
	advance(300)
	verify(a.adrenaline<.01,"stress recovery")
	for serial in 8:
		var z=g.spawn(Vector3(.0,0,10.),true,serial)
		z.rotation.y=0.
		var coord=[Vector3(0,1.66,0),Vector3(0,1.48,0),Vector3(0,1.32,0),Vector3(0,1.022,0),Vector3(.23,1.25,0),Vector3(-.23,1.25,0),Vector3(.12,.77,0),Vector3(-.12,.77,0)][serial]
		z.swing=.58
		z.contact(z.to_global(coord),Vector3(.3,0,-1))
		z.struck(1,false)
		verify(z.swing==0 and z.hit_joint==[4,3,2,1,6,10,13,16][serial],"interrupt and region %d"%serial)
		z.struck(500,false)
		for frame in 190:z.tick(1./60.)
		var settled=z.corpse.sleeping
		for point in z.corpse.point:settled=settled and point.is_finite() and point.y>.0
		verify(settled and z.corpse.point[4].y<.56,"articulated fall %d"%serial)
	var tap=AudioEffectCapture.new()
	tap.buffer_length=.5
	var bus=AudioServer.get_bus_index("Boulevard")
	AudioServer.add_bus_effect(bus,tap,0)
	for player in g.flat+g.positional:player.stop()
	g.noise("voice3",g.eye.global_position+Vector3.RIGHT,-3,1.)
	for f in 30:
		OS.delay_msec(8)
		await process_frame
	var peak=0.
	var buf=tap.get_buffer(tap.get_frames_available())
	for frame in buf:peak=maxf(peak,frame.length())
	print("Captured positional stream samples ",buf.size()," peak ",peak)
	verify(peak>.0001,"nonzero spatial bus signal")
	AudioServer.remove_bus_effect(bus,0)
	print("Contact ",passed," passed, ",failed," failed")
	g.shutdown()
