extends RefCounted
const Form=preload("res://src/foundry.gd")
static var shell:Mesh
static var finish:ShaderMaterial
static func build():
	var f=Form.new()
	# Rigid islands follow thorax, lumbar vertebrae and both upper arms.
	f.joint=2
	f.ringbody(Vector3.ZERO,[[1.192,.161,.121],[1.22,.184,.146],[1.351,.205,.157],[1.403,.195,.149],[1.469,.144,.103],[1.475,.102,.087]],"313632",0.,28)
	for i in 3:
		f.joint=1 if i<2 else 2
		var h=1.09+.066*i
		f.ringbody(Vector3.ZERO,[[h,.156,.121],[h+.009,.182,.139],[h+.024,.183,.139],[h+.083,.164,.122]],"3b4141",0.,24)
	f.joint=2
	for s in [-1,1]:
		f.bar(Vector3(s*.121,1.49,.07),Vector3(s*.126,1.297,.14),.045,"342f26",.34)
		f.bar(Vector3(s*.121,1.49,.07),Vector3(s*.116,1.465,-.094),.045,"342f26",.34)
		f.block(Vector3(s*.124,1.38,.13),Vector3(.059,.046,.039),"666155",Vector3(-.25,0,0),.9)
		for j in 3:
			f.block(Vector3(s*.056,1.31-j*.036,.152),Vector3(.109,.017,.017),"201f1d",Vector3(0,s*.119,0),.33)
		f.joint=6 if s==1 else 10
		f.ringbody(Vector3(.244*s,1.461,0),[[-.102,.067,.077],[-.086,.092,.093],[-.023,.095,.102],[.038,.081,.087],[.076,.045,.052],[.079,.001,.001]],"525b5c",0.,20)
		f.drum(Vector3(.244*s,1.397,0),.198,.011,"997044",Vector3.ZERO,.96)
		f.joint=2
	shell=f.mesh()
	finish=preload("res://src/finish.gd").coating(true)
	finish.set_shader_parameter("armour",true)
static func fit(rig,skin):
	if !shell:build()
	var plate=MeshInstance3D.new()
	rig.add_child(plate)
	plate.mesh=shell
	plate.material_override=finish
	plate.layers=5
	plate.skeleton=NodePath("..")
	plate.skin=skin
	plate.custom_aabb=AABB(Vector3(-1,-.28,-1),Vector3(2,2.7,2.4))
	return plate
