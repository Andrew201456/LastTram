extends SceneTree
var g
var failed=0
var passed=0
func _initialize():call_deferred("go")
func verify(value,what):
	if value:
		print("PASS ",what)
		passed+=1
	else:
		print("FAIL ",what)
		failed+=1
func press(code):
	var k=InputEventKey.new()
	k.physical_keycode=code
	k.pressed=true
	g._input(k)
func ticks(n):
	for i in n:await physics_frame
func push(id):
	await ticks(3)
	for row in g.display.rows:
		if row[1]==id:
			var e=InputEventMouseButton.new()
			e.position=row[0].get_center()+Vector2(7,0)
			e.button_index=MOUSE_BUTTON_LEFT
			e.pressed=true
			g._input(e)
			return
	verify(false,"button not found "+id)
func go():
	if !OS.get_cmdline_user_args().has("qa"):
		quit(2)
		return
	g=load("res://Square.tscn").instantiate()
	root.add_child(g)
	await ticks(4)
	verify(g.mode=="Terminal" and g.stage.size()>10,"menu")
	await push("Settings")
	var vol=g.files.opts.Audio
	await push("Audio")
	verify(g.files.opts.Audio!=vol,"volume")
	await push("Sound")
	verify(g.flat.any(func(a):return a.playing),"audio stream active")
	var oldfov=g.files.opts.FOV
	var mode=g.files.opts.Resolution
	await push("FOV")
	await push("Resolution")
	verify(g.files.opts.FOV!=oldfov and mode!=g.files.opts.Resolution,"FOV and resolution controls")
	var original=g.files.opts.Graphics
	var modes={}
	for i in 5:
		await push("Graphics")
		modes[g.files.opts.Graphics]=true
	verify(modes.size()==5 and original==g.files.opts.Graphics,"all five graphics presets")
	await push("Controls")
	await push("Reload")
	press(KEY_G)
	verify(g.files.commands.Reload==KEY_G,"key remap")
	await push("Factory")
	await push("Done")
	await push("Back")
	await push("Start")
	if g.mode=="Confirm":await push("Reset")
	await ticks(6)
	verify(g.mode=="Street" and !g.snapshot.is_empty(),"new mission")
	verify(g.arms.left.get_bone_count()==22 and g.arms.right.get_bone_count()==22,"two 22-bone operator rigs")
	verify(g.eye.fov==g.files.opts.FOV,"FOV applied")
	press(KEY_I)
	await ticks(3)
	verify(g.arms.inspect>2.,"inspect input")
	g.keys[-2]=true
	await ticks(14)
	verify(g.arms.inspect==0 and g.arms.weight>.99 and is_equal_approx(g.eye.fov,51.),"aim interrupts inspect")
	g.keys.clear()
	var z=g.crowd[0]
	verify(z.models.size()==8 and z.faces.size()==8 and FileAccess.file_exists("res://models/ward.bin"),"8 infected meshes and body data")
	var ok=z.bones.get_bone_count()==19 and z.binding.get_bind_count()==19
	var array=z.body.mesh.surface_get_arrays(0)
	var bone_data=array[Mesh.ARRAY_BONES]
	var weights=array[Mesh.ARRAY_WEIGHTS]
	var active={}
	for j in bone_data.size():
		if weights[j]>.01:active[bone_data[j]]=true
	var mount=z.head_model.get_parent()
	for i in 19:
		var attached=mount is BoneAttachment3D and mount.bone_idx==i and mount.get_parent()==z.bones and z.head_model.mesh!=null
		ok=ok and (active.has(i) or (i==4 and attached)) and (i==0 or z.bones.get_bone_parent(i)>=0)
	verify(ok,"19 connected bones with weighted body and attached head")
	var q=[]
	for i in 19:q.append(z.bones.get_bone_pose(i))
	var changed={}
	# Both feet pass through stance and swing. Idle head movement also uses wall time.
	for frame in 60:
		z.clock+=1./60.
		z.pose(1./60.,2.1)
		for i in 19:
			if !q[i].is_equal_approx(z.bones.get_bone_pose(i)):changed[i]=true
	print("Moving joint count ",changed.size())
	verify(changed.size()==19,"mocap blend moves all 19 bones over a stride")
	press(KEY_W)
	press(KEY_SHIFT)
	await ticks(26)
	g.keys.clear()
	verify(g.hero.position.z<12.66 and g.stamina<100.,"run")
	press(KEY_SPACE)
	await ticks(11)
	verify(g.hero.position.y>.22,"jump")
	await ticks(39)
	press(KEY_CTRL)
	await ticks(16)
	verify(g.hull.shape.height<1.28,"crouch")
	g.keys.clear()
	press(KEY_F)
	await ticks(4)
	verify(g.beam.visible and g.charge<100.,"flashlight")
	g.charge=.02
	await ticks(5)
	verify(!g.beam.visible and g.charge>0,"battery recharges")
	press(KEY_M)
	await ticks(2)
	verify(g.mode=="Plan","map")
	press(KEY_ESCAPE)
	g.use("notice")
	verify(g.mode=="Read","dispatch")
	await push("Unpause")
	g.use("switch")
	verify(!g.done.has("switch"),"fuse lock")
	g.use("exit")
	verify(g.mode=="Street","departure lock")
	verify(g.arms.slot==1,"starts with Nova")
	g.arms.switch_to(0)
	await ticks(23)
	g.arms.shoot()
	await ticks(8)
	verify(g.arms.loaded[0]==29,"automatic rifle")
	g.arms.reload()
	await ticks(119)
	verify(g.arms.loaded[0]==30 and g.arms.pockets[0]==119,"reload")
	g.arms.switch_to(1)
	await ticks(23)
	g.arms.shoot()
	verify(g.arms.loaded[1]==13,"pistol")
	g.keys[-2]=true
	await ticks(12)
	g.keys.clear()
	verify(g.eye.fov<=52,"iron sights")
	g.immunity=0
	z.position=g.hero.position+Vector3(0,0,-1.23)
	z.position.y=0.
	z.cooldown=0.
	z.sample=0.
	await ticks(53)
	verify(g.life<100,"zombie attack and health")
	press(KEY_H)
	await ticks(2)
	verify(g.life==100 and g.bandages==1,"bandage")
	press(KEY_ESCAPE)
	var frozen=g.minutes
	await ticks(4)
	verify(g.mode=="Break" and g.minutes==frozen,"pause")
	await push("Save")
	verify(g.mode=="Street" and g.snapshot.weapon[0]==1,"manual save")
	g.immunity=0
	g.damage(120)
	verify(g.mode=="Lost","death")
	await push("Continue")
	verify(g.life==100 and g.arms.slot==1 and g.mode=="Street","checkpoint gear")
	var corrupted=g.snapshot.duplicate(true)
	corrupted.crowd=[["bad"]]
	verify(!g.files.valid(g,corrupted),"reject invalid save schema")
	var f=FileAccess.open(g.files.SAVE,FileAccess.WRITE)
	f.store_string("invalid json")
	f.close()
	verify(!g.files.read_save(g).is_empty(),"recover previous checkpoint")
	press(KEY_ESCAPE)
	await push("Home")
	verify(g.mode=="Terminal" and g.stage.size()==13,"return to main menu")
	print("Systems ",passed," passed, ",failed," failed")
	g.shutdown()
