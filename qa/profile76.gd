extends SceneTree
var g
var bad={}
func _initialize():call_deferred("go")
func check(z,context):
	var sk=z.actor.skeleton
	var idx=[[9,11,33,35],[35,37,17,19],[9,11,33,35]][z.model_id]
	var v=sk.get_bone_global_pose(idx[1]).origin-sk.get_bone_global_pose(idx[0]).origin
	var b=sk.get_bone_global_pose(idx[3]).origin-sk.get_bone_global_pose(idx[2]).origin
	var t=v.normalized().x>.84 and b.normalized().x<-.84
	if t:bad[context+str(z.serial)]=bad.get(context+str(z.serial),0)+1
func report(label,a):
	a.sort()
	print("BENCH ",label," med=",a[a.size()/2]," p95=",a[int(a.size()*.95)]," samples=",a.size())
func go():
	if OS.get_environment("PATCH"):
		if !ProjectSettings.load_resource_pack(OS.get_environment("PATCH")):quit(3);return
	if EngineDebugger.has_profiler("visual"):EngineDebugger.profiler_enable("visual",true,[])
	seed(176)
	g=load("res://Square.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	var dt=1./60.
	print("REV ",g.display.PANEL_REVISION," ",g.stage.size())
	var samples=[]
	var from=g.stage[0].position
	for i in 100:
		var t=Time.get_ticks_usec()
		g._process(dt)
		samples.append(Time.get_ticks_usec()-t)
		for z in g.stage:check(z,"menu")
	report("menu_us",samples)
	print("ADVANCE ",g.stage[0].position.z-from.z)
	if OS.get_environment("LONG"):
		var recycled={}
		var visible_jumps=0
		var count=0
		# Extend the stage check through one complete pass on the slowest lane.
		for i in 960:
			var dt_menu=1./30.
			if i%2==0:dt_menu=1./60.
			else:dt_menu=1./20.
			var old=g.stage.map(func(z):return z.position)
			g._process(dt_menu)
			for j in g.stage.size():
				var actor=g.stage[j]
				check(actor,"loop")
				count+=1
				if actor.position.z<old[j].z:
					recycled[j]=true
					if g.eye.is_position_in_frustum(old[j]+Vector3.UP):visible_jumps+=1
		print("LOOP poses ",count," recycled ",recycled.size()," visible resets ",visible_jumps)
		if recycled.size()!=g.stage.size() or visible_jumps>0:bad["loop"]=true
	g.start()
	for i in range(1,24):
		g.spawn(Vector3((i%6-3)*1.5,0.,14.+(1 if i%2 else -1)*(5+i*.6)),true)
	var pts=[]
	var skin=[]
	var undo=[]
	for i in 120:
		var t=Time.get_ticks_usec()
		for z in g.crowd:z.physics_pose()
		var q=Time.get_ticks_usec()
		undo.append(q-t)
		for z in g.crowd:
			z.clock+=dt
			z.pose(dt,z.pace)
			z.snapshot_pose()
		t=Time.get_ticks_usec()
		pts.append(t-q)
		var camera=g.eye.global_transform.affine_inverse()
		var width=tan(deg_to_rad(g.eye.fov)*.5)*root.get_visible_rect().size.aspect()
		for z in g.crowd:
			if !z.has_method("in_view") or z.in_view(camera,width):z.present(.6)
		skin.append(Time.get_ticks_usec()-t)
		for z in g.crowd:check(z,"walk")
		if i%30==0:await process_frame
	report("undo_us",undo)
	report("pose_us",pts)
	report("skin_us",skin)
	if OS.get_environment("LONG"):
		for i in 20:g.effects.sparks(Vector3(0,1.3,1.),Vector3.UP)
		print("SPARKS ",g.effects.sparks_live.size()," limit 32")
		g.effects.tick(.35)
		if g.effects.streak_pool.size()!=32 or g.effects.sparks_live:bad["pool"]=true
	print("BAD ",bad)
	if bad:quit(1);return
	g.shutdown()
