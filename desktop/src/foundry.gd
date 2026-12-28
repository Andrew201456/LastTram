extends RefCounted
# Build indexed, vertex-coloured geometry. Skeleton coordinates are in bind space.
static var shapes={}
var vert=PackedVector3Array()
var norm=PackedVector3Array()
var cols=PackedColorArray()
var tex=PackedVector2Array()
var idx=PackedInt32Array()
var joints=PackedInt32Array()
var weights=PackedFloat32Array()
var joint=-1
var frame=Transform3D.IDENTITY
const ACROSS=Vector3(0,0,PI/2)
const DEPTH=Vector3(PI/2,0,0)
const NONE=Vector3.ZERO
func _init():
	if shapes.size():return
	shapes.box=BoxMesh.new().get_mesh_arrays()
	var wheel=CylinderMesh.new()
	wheel.radial_segments=22
	wheel.rings=0
	wheel.height=1.
	shapes.drum=wheel.get_mesh_arrays()
	var dome=SphereMesh.new()
	dome.radial_segments=10
	dome.rings=5
	shapes.egg=dome.get_mesh_arrays()
func put(v,n,c,uv):
	vert.push_back(frame*v)
	norm.push_back(frame.basis*n)
	tex.push_back(uv)
	cols.push_back(c)
	if joint>=0:
		joints.append_array(PackedInt32Array([joint,0,0,0]))
		weights.append_array(PackedFloat32Array([1.,0.,0.,0.]))
func primitive(data,p,s,color,angle,type):
	var begin=vert.size()
	var b=angle if angle is Basis else Basis.from_euler(angle)
	var c=Color(color)
	c.a=type
	for i in data[0].size():
		put(p+b*(s*data[0][i]),b*(data[1][i]/s).normalized(),c,data[4][i])
	for j in data[12]:idx.push_back(begin+j)
func block(p,s,c,r=NONE,k=.6):
	primitive(shapes.box,p,s,c,r,k)
func drum(p,d,h,c,r=NONE,k=.6):
	primitive(shapes.drum,p,Vector3(d,h,d),c,r,k)
func egg(p,s,c,r=NONE,k=.6):
	primitive(shapes.egg,p,s,c,r,k)
func bar(a,b,width,c,k=.6):
	var v=b-a
	var y=v.normalized()
	var x=y.cross(Vector3.BACK if abs(y.z)<.95 else Vector3.RIGHT).normalized()
	block((a+b)*.5,Vector3(width,v.length()+.002,width),c,Basis(x,y,x.cross(y)),k)
func ringbody(p,rings,c,rag=0.,segments=20):
	var begin=vert.size()
	var color=Color(c)
	for row in rings.size():
		var r=rings[row]
		var before=rings[maxi(row-1,0)]
		var after=rings[mini(row+1,rings.size()-1)]
		for j in segments:
			var a=TAU*j/segments
			var y=r[0]+(rag*(.45+.55*sin(j*91.)) if row==0 else 0.)
			var tx=sin(a)
			var tz=cos(a)
			var rise=(before[1]-after[1])/maxf(.001,after[0]-before[0])
			var n=Vector3(tx*r[2]/r[1],rise,tz).normalized()
			var tone=color*(.93+.055*cos(a*3.1)+.045*sin(j*13.+row))
			tone.a=.71
			put(p+Vector3(tx*r[1],y,tz*r[2]+(r[3] if r.size()>3 else 0.)),n,tone,Vector2(float(j)/segments,row*.25))
			if row:
				var u=begin+(row-1)*segments+j
				var v=begin+(row-1)*segments+(j+1)%segments
				idx.append_array(PackedInt32Array([u,u+segments,v,v,u+segments,v+segments]))
func mesh():
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=vert
	a[Mesh.ARRAY_NORMAL]=norm
	a[Mesh.ARRAY_COLOR]=cols
	a[Mesh.ARRAY_TEX_UV]=tex
	a[Mesh.ARRAY_INDEX]=idx
	if joints.size():
		a[Mesh.ARRAY_BONES]=joints
		a[Mesh.ARRAY_WEIGHTS]=weights
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return m
func show(parent,mat,shadow=true):
	var part=MeshInstance3D.new()
	part.mesh=mesh()
	part.material_override=mat
	if !shadow:part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part
func link(a,b,width,c,k=.6):
	var delta=b-a
	var y=delta.normalized()
	var x=y.cross(Vector3.BACK if abs(y.z)<.95 else Vector3.RIGHT).normalized()
	drum((a+b)*.5,width,delta.length()+.002,c,Basis(x,y,x.cross(y)),k)
