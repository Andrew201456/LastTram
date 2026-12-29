extends SceneTree
var g
var passed=0
var failed=0
func _initialize():call_deferred("go")
func verify(ok,label):
	if ok:
		print("PASS ",label)
		passed+=1
	else:
		print("FAIL ",label)
		failed+=1
func ticks(n):
	for i in n:await physics_frame
func check_round(n):
	var frames=0
	var seen={}
	var total=6+3*n
	while g.siege.rest<=0 and frames<5000 and g.mode=="Street":
		await physics_frame
		frames+=1
		for e in g.crowd:
			if e.hp>0:
				if e.serial in seen:continue
				seen[e.serial]=true
				if g.street.path(e.position,g.hero.position).is_empty():verify(false,"reachable")
				e.struck(50000,false)
				e.struck(50000,true)
		if g.wave!=n:break
	verify(seen.size()==total and g.siege.rest>8.9 and g.siege.pending==0,"wave %d full quota %d and clear"%[n,total])
	verify(g.siege.alive==0 and g.mode=="Street","corpses excluded")
func go():
	if !"qa" in OS.get_cmdline_user_args():quit(2);return
	g=load("res://Square.tscn").instantiate()
	root.add_child(g)
	g.start()
	g.siege.random.seed=792
	await ticks(5)
	verify(g.wave==1 and g.siege.pending==8 and g.siege.alive==1,"wave one starts automatically")
	var e=g.crowd[0]
	var profiles=[]
	for serial in 8:
		var actor=g.spawn(Vector3(0,0,9),true,serial)
		profiles.append([actor.hp,actor.pace,actor.strength])
		g.crowd.erase(actor)
		actor.free()
	await ticks(151)
	verify(g.siege.alive>=3 and g.siege.pending>0,"staggered spawns")
	verify(g.save(),"mid-wave checkpoint")
	var p=g.siege.pending
	var alive=g.siege.alive
	g.start(true)
	verify(g.siege.alive==alive and g.siege.pending==p,"mid-wave restoration")
	var start=g.arms.pockets[0]
	await check_round(1)
	verify(g.arms.pockets[0]>start and g.bandages==3,"supply award")
	await ticks(60)
	g.save()
	var wait=g.siege.rest
	g.state("Break")
	await ticks(60)
	verify(wait==g.siege.rest,"intermission paused")
	g.start(true)
	verify(abs(g.siege.rest-wait)<.01 and g.siege.alive==0,"intermission resume")
	await ticks(440)
	verify(g.wave==1 and g.siege.rest>0,"nine second break")
	await ticks(50)
	verify(g.wave==2 and g.siege.alive==1 and g.siege.title>0 and !g.effects.puffs.is_empty(),"automatic next wave and blast")
	await ticks(80)
	for serial in 8:
		var z=g.spawn(Vector3(0,0,9),true,serial)
		var prev=profiles[serial]
		verify(z.hp>prev[0] and z.pace>prev[1] and z.strength>prev[2],"wave scaling for profile %d"%serial)
		g.crowd.erase(z)
		z.free()
	for n in range(2,7):
		await check_round(n)
		await ticks(550)
	verify(g.wave==7 and g.kills==99,"six complete waves with no double kills")
	g.start()
	g.siege.random.seed=188
	for i in 4200:
		await physics_frame
		if g.mode=="Lost":break
	verify(g.mode=="Lost" and g.life==0,"natural death to AI in survival")
	await ticks(4)
	g.display.activate("Reset",1)
	await ticks(2)
	verify(g.wave==1 and g.life==100 and g.kills==0 and g.siege.pending==8 and g.mode=="Street","game over restart")
	g.arms.shoot()
	await ticks(8)
	verify(g.arms.loaded[0]==29,"combat after restart")
	# Stress the budget independently of the timed survival and navigation runs.
	g.clean()
	g.wave=8
	g.siege.reset(g)
	g.siege.begin()
	g.files.opts.Graphics=1
	for j in 128:
		g.siege.delay=0.
		g.siege.tick(.01)
	verify(g.siege.alive==24 and g.siege.pending==9,"24 active cap retains extra spawns")
	verify(g.save() and g.snapshot.crowd.size()==24,"save full horde")
	g.start(true)
	verify(g.siege.alive==24 and g.siege.pending==9 and g.wave==9,"restore full horde")
	g.crowd[0].struck(50000,true)
	g.siege.delay=0.
	g.siege.tick(.01)
	verify(g.siege.alive==24 and g.siege.pending==8,"refill freed slot without changing quota")
	var clips=true
	var expected="action magfloor bodymark crown finishhit fluid rack detent cloth pulse breath crumple shell blast blaze boot clang handgun hurt impact load motor shot step0 step1 step2 step3 step4 step5 storm thunder toggle voice0 voice1 voice2 voice3 voice4 wave".split(" ")
	for id in expected:
		var sound=g.sfx.get(id)
		if !sound or sound.get_length()<=.02:
			print("Missing or short clip ",id)
			clips=false
	verify(clips and g.sfx.size()==expected.size(),"audio bank imported and matched by name")
	print("Survival ",passed," passed, ",failed," failed")
	g.shutdown()
