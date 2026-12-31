extends MultiMeshInstance3D
# A pressure fan and a smaller counter-spray. Every ligament necks down
# into separate droplets in flight. One instanced draw per active wound.
var tracks=[]
var elapsed=0.
var splats=0
var budget=2
func prepare():
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	var bead=SphereMesh.new()
	bead.radius=.5
	bead.height=1.
	bead.radial_segments=7
	bead.rings=4
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=.138
	mat.metallic_specular=.71
	mat.emission_enabled=true
	mat.emission=Color(.138,.0013,.00065)
	mat.rim_enabled=true
	mat.rim=.36
	mat.rim_tint=.16
	mat.clearcoat_enabled=true
	mat.clearcoat=.87
	mat.clearcoat_roughness=.12
	bead.material=mat
	mm.mesh=bead
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mm.instance_count=126
	multimesh=mm
func launch(p,dir,head):
	tracks.clear()
	splats=0
	elapsed=0.
	global_position=p
	budget=5 if head else 2
	var mm=multimesh
	var right=dir.cross(Vector3.UP).normalized()
	var up=right.cross(dir)
	var count=21 if head else 11
	mm.visible_instance_count=count*6
	for i in count:
		var theta=i*2.39996+randf_range(-.24,.24)
		var side=right*cos(theta)+up*sin(theta)
		var f=randf_range(.41,1.63) if i%3 else randf_range(-1.22,-.41)
		var velocity=(dir*f+side*randf_range(.36,1.36)+Vector3.UP*.43)*randf_range(1.47,3.8 if head else 2.85)
		var width=randf_range(.014,.044) if head else randf_range(.009,.025)
		for j in 6:
			var deviation=Vector3(randf_range(-.12,.12),randf_range(-.08,.12),randf_range(-.09,.09))
			tracks.append([velocity*(1.-j*.098)+deviation,width*randf_range(.47,1.02),randf_range(.44,.9),false])
			mm.set_instance_color(i*6+j,Color(randf_range(.43,.88),.004,.008))
	tick(0.)
func tick(dt):
	elapsed+=dt
	var t=elapsed+.008
	for i in tracks.size():
		var a=tracks[i]
		if a[3]:continue
		var v=a[0]
		var at=v*((1.-exp(-1.88*t))/1.88)-Vector3.UP*4.86*t*t
		if t>a[2] or at.y+global_position.y<.03:
			if at.y+global_position.y<.03 and splats<budget and i%3==0:
				get_parent().stain(at+global_position,Vector3.UP,true,randf_range(.105,.32))
				splats+=1
			a[3]=true
			multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.00001),Vector3.ZERO))
			continue
		var axis=(v*exp(-1.56*t)-Vector3.UP*9.72*t).normalized()
		var width=a[1]*(1.-.52*smoothstep(.04,.31,t))
		var stretch=width+.0095*v.length()*(1.-smoothstep(.056,.274,t))
		var b=Basis(Quaternion(Vector3.UP,axis))*Basis.from_scale(Vector3(width,stretch,width))
		multimesh.set_instance_transform(i,Transform3D(b,at))
