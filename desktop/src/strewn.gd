extends RefCounted
# Small static batches per block so the occluders can reject the next street.
static func batch(street,mesh,poses,range_end,shadow):
	var m=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.mesh=mesh
	m.instance_count=poses.size()
	for i in poses.size():m.set_instance_transform(i,poses[i])
	var n=MultiMeshInstance3D.new()
	n.multimesh=m
	n.visibility_range_end=range_end
	n.visibility_range_end_margin=2.
	if !shadow:n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	street.add_child(n)
static func fill(street):
	var rng=RandomNumberGenerator.new()
	rng.seed=739
	var page=PlaneMesh.new()
	page.size=Vector2(.186,.265)
	var paper=StandardMaterial3D.new()
	paper.albedo_texture=preload("res://pbr/poster.png")
	paper.albedo_color=Color("afa690")
	paper.roughness=.76
	page.material=paper
	# Use the imported sack silhouette with the canvas material on the berms.
	var prop=load("res://models/cement_bag.glb").instantiate()
	var inst=prop.find_children("*","MeshInstance3D",true,false)[0]
	var sack=inst.mesh.duplicate()
	var cloth=ORMMaterial3D.new()
	cloth.albedo_texture=preload("res://pbr/cloth_diff.jpg")
	cloth.albedo_color=Color("98896b")
	cloth.orm_texture=preload("res://pbr/cloth_arm.jpg")
	cloth.normal_enabled=true
	cloth.normal_texture=preload("res://pbr/cloth_nor_gl.jpg")
	cloth.normal_scale=.58
	for i in sack.get_surface_count():sack.surface_set_material(i,cloth)
	var box=sack.get_aabb()
	prop.free()
	# Pages blown into the two gutters, instanced once per street section.
	for section in 4:
		var scatter=[]
		for j in 34:
			var side=1. if j%2 else -1.
			var location=Vector3(side*(8.07+rng.randf_range(-.51,.69)),.023+j*.00016,12.-section*21.-rng.randf_range(.0,19.))
			var fold=Basis(Vector3.UP,rng.randf()*TAU)*Basis(Vector3.RIGHT,rng.randf_range(-.08,.14))
			scatter.append(Transform3D(fold.scaled(Vector3.ONE*rng.randf_range(.68,1.08)),location))
		batch(street,page,scatter,24.,false)
	for zone in 5:
		var list=[]
		for i in 38:
			var x=rng.randf_range(3.,8.15)*(1. if i%2 else -1.)
			var p=Vector3(x,.037+rng.randf_range(0.,.005),13.-zone*17.-rng.randf_range(0.,16.8))
			list.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.74,1.31)),p))
		batch(street,page,list,22.,false)
	for p in [Vector3(-7.3,0,3.8),Vector3(8.,0,-22.3),Vector3(-6.3,0,-38.1),Vector3(8.15,0,-58.1)]:
		var list=[]
		for row in 4:
			for k in 4-row%2:
				var pos=p+Vector3((k-1.5+row%2*.5)*.51,.112+row*.17,.08*sin(k)+.044*row)
				var basis=Basis(Vector3.UP,rng.randf_range(-.19,.19))*Basis.from_scale(Vector3(.56,.225,.41)/box.size)
				list.append(Transform3D(basis,pos-basis*box.get_center()))
		batch(street,sack,list,35.,true)
		street.cover(p+Vector3(0,.35,.08),Vector3(2.,.7,.45))
	# Concrete spalled from the curbs. Share the road material across all blocks.
	var rubble=ORMMaterial3D.new()
	rubble.albedo_texture=preload("res://pbr/cracked_concrete_diff.jpg")
	rubble.orm_texture=preload("res://pbr/cracked_concrete_arm.jpg")
	rubble.normal_enabled=true
	rubble.normal_texture=preload("res://pbr/cracked_concrete_nor_gl.jpg")
	var chunk=PrismMesh.new()
	chunk.material=rubble
	chunk.size=Vector3.ONE
	for block in 5:
		var pieces=[]
		for group in 7:
			var anchor=Vector3((1. if group%2 else -1.)*rng.randf_range(3.,6.9),.012,12.-block*16.-rng.randf_range(0.,14.))
			for j in 9:
				var k=rng.randf_range(.035,.21)
				var axis=Basis(Vector3.UP,rng.randf()*TAU)*Basis(Vector3.RIGHT,rng.randf_range(-.33,.33))*Basis.from_scale(Vector3(k,.5*k,1.54*k))
				pieces.append(Transform3D(axis,anchor+Vector3(rng.randf_range(-.54,.54),.18*k,rng.randf_range(-.75,.75))))
		batch(street,chunk,pieces,23.,false)
	if RenderingServer.get_current_rendering_method()!="forward_plus":return
	var mask=Image.create_empty(256,256,false,Image.FORMAT_RGBA8)
	var noise=FastNoiseLite.new()
	noise.frequency=.037
	for y in 256:
		for x in 256:
			var d=Vector2(x-128,y-128).length()/128.
			var grit=absf(noise.get_noise_2d(x,y))
			var alpha=(1.-smoothstep(.58,1.,d))*(.2+.67*(1.-smoothstep(.008,.038,grit)))
			mask.set_pixel(x,y,Color(.13,.095,.073,alpha))
	mask.generate_mipmaps()
	var tex=ImageTexture.create_from_image(mask)
	for i in 29:
		var n=Decal.new()
		n.texture_albedo=tex
		n.position=Vector3(rng.randf_range(-7.,7.),.041,rng.randf_range(-67.,14.))
		n.rotation.y=rng.randf()*TAU
		n.size=Vector3(2.1,.14,2.4)
		n.cull_mask=1
		n.distance_fade_enabled=true
		n.distance_fade_begin=18.
		n.distance_fade_length=6.
		street.add_child(n)
