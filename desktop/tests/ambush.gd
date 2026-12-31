extends SceneTree
var g
var passed=0
var failed=0
func _initialize():call_deferred("go")
func verify(value,note):
	if value:passed+=1
	else:failed+=1
	print("PASS " if value else "FAIL ",note)
func step(n=3):
	for i in n:await physics_frame
func go():
	if !"qa" in OS.get_cmdline_user_args():quit(2);return
	g=load("res://Square.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.files.opts.Intensity=65
	g.options()
	var site=g.trap.SITE
	g.start()
	await step()
	var trap=g.trap
	var z=trap.z
	verify(z.visible and z.hp>0 and z not in g.crowd and g.siege.alive==1,"independent sleeper")
	var area=z.regions.areas[4]
	var skull=area.get_child(0).global_position
	print("skull ",skull)
	var hit=g.arms.trace_shot((skull-g.eye.global_position)*1.12)
	print("ray ", hit.collider.get_meta("bone",-1) if hit else -2)
	verify(hit and hit.collider==area and skull.y<.4 and skull.y>.05,"actual prone skull ray")
	if hit:g.impact(hit,3.)
	verify(z.hp<=0 and trap.phase==trap.SPENT,"one headshot")
	g.hero.position=site+Vector3.BACK
	trap.tick(g,.016)
	verify(!trap.holding() and g.save(),"no postmortem trap")
	g.start(true)
	verify(!g.trap.z,"cleared remains cleared")
	g.start()
	g.hero.position=site+Vector3.BACK*1.03
	g.immunity=0.
	z=trap.z
	await step()
	trap.tick(g,.016)
	verify(trap.holding(),"walking forward catches ankle")
	for j in 12:trap.tick(g,.016)
	var wrist=z.bones.to_global(z.bones.get_bone_global_pose(trap.limb+2).origin)
	print("grab ",wrist," ",trap.ankle)
	verify(wrist.distance_to(trap.ankle)<.11 and g.life<100,"hand reaches ankle + one damage")
	var at=g.hero.position
	g.keys[g.files.commands.Forward]=true
	g.controller(.016)
	verify(g.hero.position.distance_to(at)<.03,"movement constrained")
	g.state("Break")
	var held_time=trap.remaining
	await step()
	verify(trap.remaining==held_time,"pause freezes attack")
	g.state("Street")
	g.command("Strike")
	verify(!trap.holding() and trap.phase==trap.HUNT,"kick escape")
	verify(g.save(),"save awake")
	g.start(true)
	verify(trap.phase==trap.HUNT and !trap.holding(),"no second ambush on restore")
	g.start()
	g.hero.position=site+Vector3.BACK*1.03
	trap.tick(g,.016)
	for i in 200:trap.tick(g,.016)
	verify(trap.phase==trap.HUNT,"timeout releases")
	g.start()
	g.files.opts.Intensity=0
	g.options()
	g.hero.position=site+Vector3.BACK*1.03
	trap.tick(g,.016)
	verify(!trap.z.visible and !trap.holding() and trap.z.regions.areas[4].collision_layer==0,"zero intensity")
	g.files.opts.Intensity=65
	g.options()
	g.start()
	var first=g.crowd[0]
	var group=first.regions.areas[4]
	first.contact(first.global_position+Vector3.UP*1.6,Vector3.BACK,4)
	g.effects.gore=2
	first.struck(500,true)
	g.crowd.erase(first)
	g.park(first)
	var second=g.spawn(Vector3(0,0,2.),true,first.serial)
	verify(first==second and group==second.regions.areas[4] and group.collision_layer==8 and !second.corpse and !second.sections.detached and second.body.mesh==second.intact,"reuse after head loss")
	g.effects.stain(Vector3.ZERO,Vector3.UP,false,.2)
	var mark=g.effects.marks.back()
	g.effects.tick(38.)
	g.effects.stain(Vector3.ZERO,Vector3.UP,false,.2)
	verify(g.effects.marks.back()==mark,"decal recycled")
	g.state("Settings")
	var graph=g.street.get_instance_id()
	var env=g.weather.world
	var q=g.files.opts.Graphics
	g.files.opts.Graphics=1
	g.options(true)
	g.files.opts.Sensitivity=4
	g.change_option()
	g.files.opts.Graphics=q
	g.options(true)
	verify(graph==g.street.get_instance_id() and env==g.weather.world,"same environment and street")
	print("Ambush ",passed," passed, ",failed," failed")
	g.shutdown()
