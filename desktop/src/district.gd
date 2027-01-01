extends RefCounted
const Form=preload("res://src/foundry.gd")
var cache={}
var footings={}
func prop(parent,key,x,y,z,yaw=0.,size=1.):
	if !cache.has(key):cache[key]=load("res://models/"+key+".glb")
	var item=cache[key].instantiate()
	parent.add_child(item)
	item.position=Vector3(x,y,z)
	item.rotation.y=yaw
	item.scale*=size
	var footprint=AABB()
	var valid=false
	for m in item.find_children("*","MeshInstance3D",true,false):
		m.visibility_range_end=41 if key in ["concrete_road_barrier_02","utility_box_01","wheelchair_01"] else 26
		m.visibility_range_end_margin=3.5
		m.lod_bias=.46
		if key=="jacaranda_tree":
			m.visibility_range_end=58.
			m.lod_bias=.38
			for i in m.mesh.get_surface_count():
				var material=m.mesh.surface_get_material(i)
				if material is StandardMaterial3D and material.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:
					material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					material.alpha_scissor_threshold=.4
					material.cull_mode=BaseMaterial3D.CULL_DISABLED
		if key in ["fern_02","weed_plant_02","wine_bottles_01"]:
			m.visibility_range_end=17.
			m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if key in ["wooden_crate_01","ammo_box","medical_box","old_military_crate"]:
			m.visibility_range_end=44.
			m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.gi_mode=GeometryInstance3D.GI_MODE_STATIC
		if key in ["trashbag","rusted_wheel_rim_01","cardboard_box_01","cement_bag","planter_box_02","metal_trash_can","fire_hydrant","shrub_02","power_box_01","wheelchair_01","concrete_road_barrier_02","painted_wooden_bench","utility_box_01","street_lamp_02","jacaranda_tree"] and y<.1:
			var local_box=(item.global_transform.affine_inverse()*m.global_transform)*m.get_aabb()
			footprint=local_box if !valid else footprint.merge(local_box)
			valid=true
			if key in ["trashbag","rusted_wheel_rim_01","cardboard_box_01","cement_bag","fire_hydrant"]:
				m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if valid:
		var extents=footprint.size*size
		var point=item.transform*footprint.get_center()
		if key in ["street_lamp_02","jacaranda_tree"]:
			point=item.position
			extents=Vector3.ONE*.86
		point.y=.074 if absf(x)>9. and (z<-18. or z>-6.) else .016
		var width=clampf(extents.x*1.52+.17,.33,4.)
		var depth=clampf(extents.z*1.52+.17,.33,4.)
		var cell=Vector2i(floori(x/17.),floori(z/20.))
		if !footings.has(cell):footings[cell]=[]
		footings[cell].append(Transform3D(Basis(Vector3.UP,yaw)*Basis.from_scale(Vector3(width,1.,depth)),point))
func furnish(street):
	# A broken transfer point at the first vehicle, and the abandoned clinic exit.
	for r in [
		["cardboard_box_01",-6.16,.025,7.77,.68,.67],
		["trashbag",-6.51,.02,8.04,.44,.74],
		["rusted_wheel_rim_01",-5.91,.014,8.67,.73,.77],
		["medical_box",8.44,.015,4.52,.53,.9],
		["wheelchair_01",9.78,.066,4.55,-.84,.93],
		["wine_bottles_01",9.22,.066,4.04,.91,.86],
		["medical_box",10.18,.065,4.89,.45,.77],
		["metal_trash_can",11.52,.065,5.75,-.53,.81],
		["concrete_road_barrier_02",-9.8,.061,9.12,-.33],["concrete_road_barrier_02",-6.8,0,-4.58,.36],
		["old_military_crate",-10.45,.062,8.16,.19],["ammo_box",-10.4,.375,8.,-.18],["cement_bag",-9.14,.074,9.55,.61],
		["utility_box_01",11.87,.064,3.8,-1.57],["metal_trash_can",11.1,.06,.65,-1.34],["trashbag",10.79,.062,1.72,.3],
		["trashbag",11.35,.062,2.14,-.38,.83],["cardboard_box_01",10.58,.062,-.36,.41],
		["rusted_wheel_rim_01",7.36,0.,-4.19,.72],["fire_hydrant",9.64,.061,-4.55,-.81],
		["wheelchair_01",-10.47,.062,3.6,.53],["medical_box",-10.19,.064,4.52,.25],
		["street_lamp_02",-11.62,.06,7.89,1.56,1.54],
		["wooden_crate_01",11.61,.062,-26.24,-1.38],["power_box_01",11.62,.06,-27.1,-1.57],
		["wheelchair_01",-23.63,0.,-16.2,.51],["medical_box",-22.66,.01,-16.04,.36],["trashbag",-24.52,.01,-15.93,1.4],
		["concrete_road_barrier_02",19.,0.,-7.5,-.46],["utility_box_01",23.59,.01,-6.8,3.1],["old_military_crate",22.13,.01,-7.12,-.1],
		["concrete_road_barrier_02",-8.89,.01,-37.4,.06],["concrete_road_barrier_02",9.1,.06,-37.89,-.29],
		["old_military_crate",8.65,.06,-36.92,.17],["ammo_box",8.42,.373,-36.83,.4],
		["metal_trash_can",-11.41,.06,-52.,1.62],["trashbag",-10.68,.06,-52.5,.51],["cardboard_box_01",-10.46,.06,-52.98,.8],
		["wheelchair_01",3.41,0.,-62.42,2.46],["medical_box",3.91,.01,-61.67,.31],
		["concrete_road_barrier_02",-5.,.01,-72.38,.21],["cement_bag",-5.1,.01,-71.65,2.2]]:
		prop(street,r[0],r[1],r[2],r[3],r[4],r[5] if r.size()==6 else 1.)
	metalwork(street)
	gardens(street)
	var shadow=PlaneMesh.new()
	shadow.size=Vector2.ONE
	shadow.material=ShaderMaterial.new()
	shadow.material.shader=preload("res://fx/footprint.gdshader")
	shadow.material.set_shader_parameter("prop",true)
	for batch in footings.values():preload("res://src/strewn.gd").batch(street,shadow,batch,27.,false)
	footings.clear()
func gardens(street):
	var dice=RandomNumberGenerator.new()
	dice.seed=8824
	for row in [[-1,12.4,.33],[1,5.9,.36],[-1,-1.7,.39],[1,-23.6,.38],[-1,-30.8,.31],[1,-40.2,.37],[-1,-54.4,.32],[1,-67.,.34]]:
		var x=row[0]*9.83
		var z=row[1]
		prop(street,"jacaranda_tree",x,.015,z,dice.randf()*TAU,row[2])
		street.cover(Vector3(x,1.4,z),Vector3(.4,2.8,.4))
		for k in 5:
			var a=k*1.3
			prop(street,"fern_02",x+.39*cos(a),.058,z+.43*sin(a),a,dice.randf_range(.62,1.19))
		prop(street,"shrub_02",x,.044,z+.68,z,.58)
	for pair in [[1,2.55],[-1,6.53],[1,-27.92],[-1,-34.11],[1,-49.7]]:
		var x=pair[0]*10.08
		var z=pair[1]
		prop(street,"painted_wooden_bench",x,.065,z,-pair[0]*PI*.5,1.26)
		prop(street,"wine_bottles_01",x-.17,.062,z+.89,.71)
		street.cover(Vector3(x,.51,z),Vector3(.56,.91,1.4))
		prop(street,"planter_box_02",x,.064,z-1.6,PI*.5)
		for j in [-1,0,1]:prop(street,"shrub_02",x,.436,z-1.6+j*.4,dice.randf()*TAU,.42+abs(j)*.04)
		for k in 4:prop(street,"weed_plant_02",x-.26,.065,z-1.6+k*.37,k*1.36,1.2)
	for side in [-1,1]:
		for z in [-47,-34,-22,-4,2,8,13]:
			for i in 3:prop(street,"weed_plant_02",side*8.81,.006,z+dice.randf_range(-.37,.37),dice.randf()*TAU,dice.randf_range(.7,1.7))

func metalwork(street):
	var f=Form.new()
	for side in [-1,1]:
		for offset in [-.76,.76]:
			var x=side*1.71+offset
			f.block(Vector3(x+.059,.021,-28),Vector3(.021,.017,96),"775448",Vector3.ZERO,.92)
			f.block(Vector3(x-.064,.016,-28),Vector3(.016,.017,96),"161819")
		for z in [-65,-47,-32,-21,-4,7,16]:
			var p=Vector3(side*8.6,.019,z)
			f.block(p,Vector3(.52,.026,.72),"181919")
			for j in 17:f.block(p+Vector3(0,.019,j*.04-.32),Vector3(.51,.012,.014),"7e7870",Vector3.ZERO,.9)
	for loc in [Vector3(-3.1,.023,7.),Vector3(2.94,.023,-8.),Vector3(-2.87,.023,-30.),Vector3(4.63,.023,-47.)]:
		f.drum(loc,.79,.027,"252724",Vector3.ZERO,.91)
		for j in range(-9,10):
			var length=sqrt(.13-pow(j*.039,2.))*2.
			f.block(loc+Vector3(0,.018,j*.039),Vector3(length,.01,.014),"605c55",Vector3.ZERO,.94)
	f.show(street,street.surface,false)
	var fixtures=Form.new()
	fixtures.block(Vector3.ZERO,Vector3(.21,.02,.055),"4f463d",Vector3.ZERO,.94)
	for side in [-1,1]:fixtures.drum(Vector3(.081*side,.012,0.),.026,.018,"837965",Vector3.ZERO,.92)
	var mesh=fixtures.mesh()
	mesh.surface_set_material(0,street.surface)
	for zone in 5:
		var inst=MultiMeshInstance3D.new()
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=mesh
		mm.instance_count=4*24
		for i in 96:
			var x=[-2.47,-.95,.95,2.47][i%4]
			mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(x,.022,18.-zone*18.6-floori(i/4.)*.775)))
		inst.multimesh=mm
		inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		inst.visibility_range_end=28
		street.add_child(inst)
func facade(s,wall,origin,ruined):
	var f=Form.new()
	var id=absi(hash(origin))%5
	var ink="202126"
	var metal="736f66"
	var bone="c7b899"
	if id in [0,2,4]:
		var x=-3.48 if id==2 else 3.42
		f.block(Vector3(x,4.84,.46),Vector3(1.38,.74,.62),bone)
		f.drum(Vector3(x-.19,4.84,.781),.596,.034,ink,Form.DEPTH)
		for j in range(-6,7):
			f.block(Vector3(x-.19+j*.04,4.84,.812),Vector3(.012,.566,.019),metal)
		for j in 15:f.block(Vector3(x+.424,4.594+.034*j,.788),Vector3(.36,.011,.02),ink)
		for side in [-1,1]:f.link(Vector3(x+side*.51,4.49,.71),Vector3(x+side*.51,4.36,.13),.04,ink)
		for i in 2:
			var p=Vector3(x+.69,4.8+i*.055,.43)
			for j in 12:
				var next=Vector3(lerpf(x+.69,5.74,j/11.),4.8-.39*sin(j*PI/11.)+i*.055,.43)
				if j:f.link(p,next,.026,ink)
				p=next
	if id!=1:
		prop(wall,"industrial_wall_lamp",-1.92,2.44,.52,0.,1.32)
		prop(wall,"power_box_01",1.94,.88,.57,0.,.9)
		for j in range(2):f.link(Vector3(1.84+j*.09,.03,.43),Vector3(1.84+j*.09,.94,.43),.036,metal)
	for level in 3:
		if ruined and level>0:break
		for i in 5:
			if (i+level+id)%4:continue
			var x=(i-2)*2.399
			var y=4.14+level*3.26
			for side in [-1,1]:
				for j in 5:
					var z=.303+.024*cos(j*2.7)
					f.block(Vector3(x+side*(.57-j*.039),y+1.55,z),Vector3(.05,1.74,.026),"796757" if id%2 else "413c38",Vector3(0,0,.014*sin(j)))
			for j in range(7):
				var t=j*PI/6.
				f.link(Vector3(x+cos(t)*.67,y+2.56+.38*sin(t),.313),Vector3(x+cos(t+.16)*.67,y+2.56+.38*sin(t+.16),.313),.027,ink)
	if origin.z in [0.,12.,-24.,-36.,-48.,-60.]:
		var side=signf(origin.x)
		var xx=side*3.87
		if id%2==0 or origin.z in [0.,12.]:
			f.block(Vector3(xx,1.49,.487),Vector3(1.11,1.663,.066),"292927")
			var paper=MeshInstance3D.new()
			paper.mesh=QuadMesh.new()
			paper.mesh.size=Vector2(1.045,1.57)
			paper.position=Vector3(xx,1.49,.524)
			paper.rotation.z=sin(origin.z+origin.x)*.023
			paper.material_override=StandardMaterial3D.new()
			paper.material_override.albedo_texture=preload("res://pbr/poster.png")
			paper.material_override.roughness=.65
			paper.visibility_range_end=36
			wall.add_child(paper)
		if origin.z==0. or origin.z==-24.:
			f.block(Vector3(-xx,1.31,.53),Vector3(3.12,2.4,.136),"534733",Vector3.ZERO,.79)
			var tag=s.sign_text(wall,"STAY OUT" if ruined else "WE ARE HERE",Vector3(-xx,1.5,.612),0.,.0067,"dd633d" if ruined else "b1c2ba")
			tag.rotation.z=.19 if ruined else -.123
			for j in 12:
				var h=.15+.47*abs(sin(j*.7))
				var x=-xx+sin(j*3.7)*1.14
				f.block(Vector3(x,1.33-h*.5+.14*(x+xx),.61),Vector3(.014,h,.019),"b4482e" if ruined else "a0b7ae")
	if !f.vert.is_empty():f.show(wall,s.surface).visibility_range_end=34
