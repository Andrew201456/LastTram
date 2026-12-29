extends SceneTree
var failed=0
var passed=0
func _initialize():call_deferred("go")
func verify(value,title):
	if value:passed+=1
	else:failed+=1
	print(("PASS " if value else "FAIL ")+title)
func go():
	if !"qa" in OS.get_cmdline_user_args():quit(2);return
	var g=load("res://Square.tscn").instantiate()
	root.add_child(g)
	g.files.commands=g.files.BINDS.duplicate()
	g.start()
	g.files.opts.Graphics=2
	g.options(true)
	var a=g.arms
	await physics_frame
	var wet=g.street.pools.wet
	verify(wet.get_shader_parameter("road_height").get_size()==Vector2(752,936),"road height data")
	verify(g.street.searchlights.all(func(l):return l.shadow_enabled and l.has_node("Shaft")),"sweeping shadow casters")
	verify(g.street.skyline.panels.get_shader_parameter("emission_map")!=null,"emissive facade atlas")
	var z=g.spawn(Vector3(1.,0.,6.),true,3)
	verify(z.armour.skin==z.body.skin and z.armour.get_parent()==z.bones,"armor skin")
	var sleeve=a.jackets[0][0]
	verify(sleeve.sleeve.find_children("*","MeshInstance3D",true,false).any(func(part):return part.material_override==sleeve.material),"sleeve assigned")
	for i in 48:sleeve.solve(1./120.,Vector3(5,0,1),1.)
	verify(sleeve.offsets[0]==Vector3.ZERO and sleeve.offsets[8]==Vector3.ZERO and sleeve.offsets[4].length()>.0004,"gust moves only free sections")
	for i in 110:sleeve.solve(1./120.,Vector3.ZERO,1.)
	verify(sleeve.offsets[4].length()<.0001,"cloth settles")
	g.keys[KEY_W]=true
	g.keys[KEY_SHIFT]=true
	for i in 29:await physics_frame
	g.command("Jump")
	for i in 9:await physics_frame
	g.keys[KEY_CTRL]=true
	for i in 3:await physics_frame
	verify(g.dive>0. and g.hero.velocity.y<0.,"sprint jump tuck")
	g.weather.wind(g.eye,g.hero.velocity,1.,g.dive)
	verify(g.weather.streaks.mesh.size.y>.31 and g.weather.streaks.direction.z>0.,"motion-relative streaks")
	for i in 12:await physics_frame
	verify(g.hero.is_on_floor() and g.dive==0.,"dive landing")
	g.keys.clear()
	g.files.opts.Lighting=0
	g.files.opts.Graphics=0
	g.options(true)
	verify(!g.weather.daylight and !g.street.pools.wet.get_shader_parameter("reflecting") and !g.weather.moon.shadow_enabled,"night and low settings")
	print("Rainfall ",passed," passed, ",failed," failed")
	g.shutdown()
