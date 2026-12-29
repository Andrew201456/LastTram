extends RefCounted
# Cross-section displacements of the existing skinned jacket. Both ends are
# pinned and the constrained chain is solved in forearm space.
var material:ShaderMaterial
var sleeve:Skeleton3D
var offsets=PackedVector3Array()
var speeds=PackedVector3Array()
var axis:Vector3
var time=0.
var debt=0.
const STEP=1./120.
func attach(rig,base,side):
	sleeve=rig
	time=2.76*side
	material=base.duplicate()
	var wrist=rig.get_bone_global_rest(1).origin
	axis=rig.get_bone_global_rest(0).origin-wrist
	material.set_shader_parameter("wrist",wrist)
	material.set_shader_parameter("forearm",axis)
	axis=axis.normalized()
	offsets.resize(9)
	speeds.resize(9)
	for child in rig.find_children("*","MeshInstance3D",true,false):child.material_override=material
func solve(dt,flow,zoom):
	debt+=minf(dt,.066)
	var v=sleeve.global_basis.inverse()*flow
	v-=axis*v.dot(axis)
	while debt>=STEP:
		debt-=STEP
		time+=STEP
		for i in range(1,8):
			var pressure=v*(.49+.22*sin(time*13.-.96*i)+.14*sin(time*23.-i*1.94))
			var bend=(offsets[i+1]+offsets[i-1]-offsets[i]*2.)*621.
			speeds[i]+=(pressure+bend-offsets[i]*327.-speeds[i]*15.)*STEP
		for i in range(1,8):offsets[i]=(offsets[i]+speeds[i]*STEP).limit_length(.012)
	material.set_shader_parameter("lens_scale",zoom)
	material.set_shader_parameter("folds",offsets)
