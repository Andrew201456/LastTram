extends SceneTree
var g
var last:int
var tag="loading"
var start:int
func _initialize():
	last=Time.get_ticks_usec()
	process_frame.connect(report)
	call_deferred("go")
func report():
	var now=Time.get_ticks_usec()
	if now-last>33000:print("SPIKE ",tag," ",(now-last)/1000.," ms draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	last=now
	tag="idle"
func finish(label):
	tag=label
	print("STEP ",label," ",(Time.get_ticks_usec()-start)/1000.)
func go():
	if OS.get_environment("PATCH"):
		if !ProjectSettings.load_resource_pack(OS.get_environment("PATCH")):quit(3);return
	print("PROFILERS ",EngineDebugger.has_profiler("visual")," ",EngineDebugger.has_profiler("servers"))
	if EngineDebugger.has_profiler("visual"):EngineDebugger.profiler_enable("visual",true,[])
	seed(739)
	g=load("res://Square.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.start()
	g.arms.slot=0
	g.arms.select_rig()
	g.arms.first=0.
	print("PANEL ",g.display.PANEL_REVISION)
	for i in 3:await process_frame
	for change in [["Graphics",1],["Sensitivity",6],["Graphics",2],["Gore",2]]:
		start=Time.get_ticks_usec()
		g.files.opts[change[0]]=change[1]
		g.files.remember()
		g.options(true)
		finish(change[0])
		for i in 2:await process_frame
	for j in 6:
		start=Time.get_ticks_usec()
		var z=g.spawn(Vector3(j-3,0.,5.),true)
		finish("spawn")
		await process_frame
		g.arms.cooldown=0.
		g.eye.rotation.x=.45
		start=Time.get_ticks_usec()
		g.arms.shoot()
		finish("shot")
		await process_frame
		var area=z.regions.areas[4]
		start=Time.get_ticks_usec()
		g.impact({"collider":area,"position":area.get_child(0).global_position},500.)
		finish("death")
		await process_frame
	g.shutdown()
