extends RefCounted
# Javelin-Yu, FPS Melee Animation (CC BY 4.0). AK_47 relative to frame zero,
# metres in the source camera basis, Take 001 at 30 Hz through return to rest.
const DURATION=1.5
const KEYS=[
	Transform3D(Basis(Quaternion(0.0000000,0.0000000,0.0000000,1.0000000)),Vector3(0.0000000,0.0000000,0.0000000)),
	Transform3D(Basis(Quaternion(0.0000000,0.0282706,0.0000000,0.9996003)),Vector3(0.0441344,0.0000000,0.0241242)),
	Transform3D(Basis(Quaternion(0.0000000,0.1003617,0.0000000,0.9949510)),Vector3(0.1493781,-0.0000000,0.0816511)),
	Transform3D(Basis(Quaternion(0.0000000,0.1966307,0.0000000,0.9804776)),Vector3(0.2749914,-0.0000000,0.1503122)),
	Transform3D(Basis(Quaternion(-0.0000000,0.2970415,0.0000000,0.9548646)),Vector3(0.3802350,-0.0000000,0.2078391)),
	Transform3D(Basis(Quaternion(0.0000000,0.3826834,0.0000000,0.9238795)),Vector3(0.4243695,-0.0000000,0.2319633)),
	Transform3D(Basis(Quaternion(0.0000000,0.4651511,0.0000000,0.8852313)),Vector3(0.3608175,-0.0000000,0.2179260)),
	Transform3D(Basis(Quaternion(0.0000000,0.5542635,0.0000000,0.8323413)),Vector3(0.2092707,-0.0000000,0.1830249)),
	Transform3D(Basis(Quaternion(0.0000000,0.6325702,0.0000000,0.7745031)),Vector3(0.0283922,-0.0000000,0.1380764)),
	Transform3D(Basis(Quaternion(-0.0000000,0.6868339,0.0000000,0.7268144)),Vector3(-0.1231548,-0.0000000,0.0938968)),
	Transform3D(Basis(Quaternion(0.0000000,0.7071068,0.0000000,0.7071068)),Vector3(-0.1867067,0.0000000,0.0613024)),
	Transform3D(Basis(Quaternion(-0.0000000,0.6470560,0.0000000,0.7624425)),Vector3(-0.1703671,0.0000000,0.0400813)),
	Transform3D(Basis(Quaternion(0.0000000,0.4872501,0.0000000,0.8732625)),Vector3(-0.1302197,0.0000000,0.0230226)),
	Transform3D(Basis(Quaternion(-0.0000000,0.2729518,0.0000000,0.9620277)),Vector3(-0.0795714,0.0000000,0.0104442)),
	Transform3D(Basis(Quaternion(0.0000000,0.0815906,0.0000000,0.9966659)),Vector3(-0.0317292,0.0000000,0.0026640)),
	Transform3D(Basis(Quaternion(0.0000000,0.0000000,0.0000000,1.0000000)),Vector3(0.0000000,0.0000000,0.0000000)),
	Transform3D(Basis(Quaternion(0.0378646,-0.0000000,-0.0000000,0.9992829)),Vector3(0.0184338,0.0081765,0.0046409)),
	Transform3D(Basis(Quaternion(0.1402100,0.0000000,-0.0000000,0.9901218)),Vector3(0.0352158,0.0303697,0.0172377)),
	Transform3D(Basis(Quaternion(0.2880292,0.0000000,-0.0000000,0.9576216)),Vector3(0.0502779,0.0630754,0.0358014)),
	Transform3D(Basis(Quaternion(0.4583394,0.0000000,-0.0000000,0.8887772)),Vector3(0.0635523,0.1027896,0.0583431)),
	Transform3D(Basis(Quaternion(0.6259235,0.0000000,-0.0000000,0.7798844)),Vector3(0.0749709,0.1460079,0.0828737)),
	Transform3D(Basis(Quaternion(0.7685069,0.0000000,-0.0000000,0.6398415)),Vector3(0.0844659,0.1892263,0.1074043)),
	Transform3D(Basis(Quaternion(0.8725813,0.0000000,-0.0000000,0.4884690)),Vector3(0.0919691,0.2289404,0.1299460)),
	Transform3D(Basis(Quaternion(0.9363050,0.0000000,-0.0000000,0.3511879)),Vector3(0.0974128,0.2616463,0.1485097)),
	Transform3D(Basis(Quaternion(0.9674005,0.0000000,-0.0000000,0.2532513)),Vector3(0.1007288,0.2838395,0.1611065)),
	Transform3D(Basis(Quaternion(0.9762960,0.0000000,-0.0000000,0.2164395)),Vector3(0.1018493,0.2920159,0.1657474)),
	Transform3D(Basis(Quaternion(0.9762960,0.0000000,-0.0000000,0.2164395)),Vector3(0.1018493,0.2585597,0.0551301)),
	Transform3D(Basis(Quaternion(0.9762960,0.0000000,-0.0000000,0.2164395)),Vector3(0.1018493,0.1964268,-0.1503018)),
	Transform3D(Basis(Quaternion(0.9762960,0.0000000,-0.0000000,0.2164395)),Vector3(0.1018493,0.1629705,-0.2609192)),
	Transform3D(Basis(Quaternion(0.9762960,0.0000000,-0.0000000,0.2164395)),Vector3(0.1018493,0.1701188,-0.2372846)),
	Transform3D(Basis(Quaternion(0.9762960,0.0000000,-0.0000000,0.2164395)),Vector3(0.1018493,0.1885539,-0.1763322)),
	Transform3D(Basis(Quaternion(0.9762960,0.0000000,-0.0000000,0.2164395)),Vector3(0.1018493,0.2137609,-0.0929893)),
	Transform3D(Basis(Quaternion(0.9762960,0.0000000,-0.0000000,0.2164395)),Vector3(0.1018493,0.2412255,-0.0021826)),
	Transform3D(Basis(Quaternion(0.9762960,0.0000000,-0.0000000,0.2164395)),Vector3(0.1018493,0.2664326,0.0811604)),
	Transform3D(Basis(Quaternion(0.9762960,0.0000000,-0.0000000,0.2164395)),Vector3(0.1018493,0.2848676,0.1421128)),
	Transform3D(Basis(Quaternion(0.9762960,0.0000000,-0.0000000,0.2164395)),Vector3(0.1018493,0.2920159,0.1657474)),
	Transform3D(Basis(Quaternion(0.9674005,0.0000000,-0.0000000,0.2532513)),Vector3(0.0989975,0.2838395,0.1611065)),
	Transform3D(Basis(Quaternion(0.9363050,0.0000000,-0.0000000,0.3511879)),Vector3(0.0912569,0.2616463,0.1485097)),
	Transform3D(Basis(Quaternion(0.8725813,0.0000000,-0.0000000,0.4884689)),Vector3(0.0798498,0.2289405,0.1299460)),
	Transform3D(Basis(Quaternion(0.7685071,0.0000000,-0.0000000,0.6398413)),Vector3(0.0659983,0.1892264,0.1074044)),
	Transform3D(Basis(Quaternion(0.6259235,0.0000000,-0.0000000,0.7798844)),Vector3(0.0509246,0.1460079,0.0828737)),
	Transform3D(Basis(Quaternion(0.4583393,0.0000000,-0.0000000,0.8887773)),Vector3(0.0358509,0.1027896,0.0583431)),
	Transform3D(Basis(Quaternion(0.2880292,0.0000000,-0.0000000,0.9576216)),Vector3(0.0219994,0.0630754,0.0358014)),
	Transform3D(Basis(Quaternion(0.1402102,0.0000000,-0.0000000,0.9901218)),Vector3(0.0105923,0.0303697,0.0172377)),
	Transform3D(Basis(Quaternion(0.0378646,-0.0000000,-0.0000000,0.9992829)),Vector3(0.0028518,0.0081764,0.0046409)),
	Transform3D(Basis(Quaternion(0.0000000,0.0000000,0.0000000,1.0000000)),Vector3(0.0000000,0.0000000,0.0000000)),
]
static func sample(t):
	var f=clampf(t*30.,0.,45.)
	var j=mini(44,int(f))
	return KEYS[j].interpolate_with(KEYS[j+1],f-j)

# Take 001 has a bare weapon pivot. Our shoulders share the viewmodel
# transform, so keep the upper sleeve ends below the camera on the upswing.
static func for_grip(t,pistol):
	var delta=sample(t)
	var q=delta.basis.get_rotation_quaternion()
	if absf(q.x)>.00001:
		var extension=1.-smoothstep(-.17,.04,delta.origin.z)
		delta.basis=Basis(Quaternion.IDENTITY.slerp(q,.41-.14*extension))
		delta.origin.y*=.54-.37*extension
		delta.origin.x*=.57
		if !pistol:
			delta.origin.z=maxf(-.038,delta.origin.z)
			delta.origin.y-=absf(q.x)*lerpf(.164,.079,extension)
	else:
		delta.origin.y+=.117*absf(q.y)
	return delta
