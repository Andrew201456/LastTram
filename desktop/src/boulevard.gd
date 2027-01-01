extends Node3D
const Form=preload("res://src/foundry.gd")
const VERTICAL=Vector3.UP
const STEEL="333d40"
const WHITE="cbbfab"
const DARK="181d23"
const RUST="784030"
const GOLD="f9ac39"
const GLASS="30404b"
const WINDOWS=["1b2832","24323d","181d24","202831","2b3441"]
const PAINT=["c19c77","918678","b6ae9c","c2ac8b","a68373","8e999b","aa8660"]
const SHOPS=["LEKARNA","BISTRO  32","HOTEL  EUROPA","TABAK","PEKARNA","KINO  MIR","POSTA","CAFE  ORION","VINARNA","KNIHY"]
var skyline=preload("res://src/roofline.gd").new()
var dressing=preload("res://src/district.gd").new()
var surface=ShaderMaterial.new()
var blocks=StaticBody3D.new()
var road=AStarGrid2D.new()
var rand=RandomNumberGenerator.new()
var fires=[]
var probes=[]
var searchlights=[]
var pillars=[]
var wrecks=[]
var bulbs=[]
var points={}
var pickup={}
var car
var entry
var gate
var barrier
var clock
var signal_light
var rngtime=0.
var endlight
var city_time=0.
func _init():
	rand.seed=824105
	surface.shader=preload("res://fx/masonry.gdshader")
	preload("res://src/materials.gd").set_maps(surface,["wall","brick","wood","wear"])
func build():
	add_child(blocks)
	road.region=Rect2i(-42,-84,85,110)
	road.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	road.update()
	road.fill_solid_region(road.region)
	road.fill_solid_region(Rect2i(-11,-73,23,91),false)
	road.fill_solid_region(Rect2i(-33,-17,67,11),false)
	floorways()
	for side in [-1,1]:
		for z in [12,0,-24,-36,-48,-60,-72]:
			house(Vector3(side*12.7,0,z),-side*PI/2,rand.randi_range(3,5),z in ([0,-36,-60] if side==-1 else [-24,-48]))
		for x in [18.7,30.7]:
			for facing in [-1,1]:
				house(Vector3(side*x,0,-12-facing*6),0. if facing==1 else PI,rand.randi_range(2,4),x>26 and side==facing)
		house(Vector3(side*35,0,-12),-side*PI/2,4,false)
		house(Vector3(side*6,0,20),PI,3,true)
		house(Vector3(side*8.15,0,-77),0,4,true)
		cover(Vector3(side*12.8,5,6),Vector3(.58,10,24.3))
		cover(Vector3(side*12.8,5,-48),Vector3(.58,10,60.3))
		cover(Vector3(side*23.65,5,-5.95),Vector3(22.3,10,.64))
		cover(Vector3(side*23.65,5,-18.05),Vector3(22.3,10,.64))
		cover(Vector3(side*34.7,5,-12),Vector3(.65,10,12))
	cover(Vector3(0,4,-74.7),Vector3(25,8,1))
	cover(Vector3(0,4,18.55),Vector3(25,8,1))
	tower(Vector3(0,0,-75))
	street()
	battlefield()
	for p in [[-5.3,5,.32,true],[6,-3,-.56,false],[-7,-23,.57,false],[6,-31,.16,true],[17,-14,1.08,true],[-20,-10,1.66,false],[-5.7,-47,.13,true],[8,-60,-.81,false],[-7,-68,.65,true],[8,11,-.27,false]]:
		vehicle(Vector3(p[0],0,p[1]),p[2],p[3])
	tram()
	outposts()
	dressing.furnish(self)
	preload("res://src/strewn.gd").fill(self)
	# Pools of reflected local light at the junction, station and evacuation line.
	for z in [6.,-15.,-41.,-64.]:
		var probe=ReflectionProbe.new()
		probe.position=Vector3(0,3.8,z)
		probe.size=Vector3(24.,12.,30.)
		probe.box_projection=true
		probe.cull_mask=1
		probe.enable_shadows=false
		probe.max_distance=24.
		probe.intensity=.84
		probe.update_mode=ReflectionProbe.UPDATE_ONCE
		probes.append(probe)
		probe.visible=false
		add_child(probe)
	for z in [1.,-26.,-54.]:
		var beacon=SpotLight3D.new()
		beacon.position=Vector3(8.7,6.6,z)
		beacon.spot_angle=23.
		beacon.spot_range=23.
		beacon.light_energy=9.4
		beacon.light_color=Color("acdfff")
		beacon.light_volumetric_fog_energy=2.46
		beacon.distance_fade_enabled=true
		beacon.distance_fade_begin=22.
		beacon.distance_fade_length=10.
		beacon.shadow_enabled=false
		add_child(beacon)
		searchlights.append(beacon)
		var bracket=Form.new()
		bracket.bar(beacon.position+Vector3.UP*.43,Vector3(12.74,7.03,z),.14,STEEL,.93)
		bracket.bar(Vector3(12.74,5.86,z),Vector3(9.46,7.03,z),.084,STEEL,.9)
		bracket.link(beacon.position,beacon.position+Vector3.UP*.43,.115,STEEL,.92)
		bracket.show(self,surface)
		var housing=Form.new()
		housing.drum(Vector3.ZERO,.59,.79,STEEL,Form.DEPTH,.91)
		housing.drum(Vector3(0,0,-.405),.476,.05,"d1efff",Form.DEPTH,.1)
		housing.show(beacon,surface,false)
		var cone=MeshInstance3D.new()
		cone.name="Shaft"
		cone.mesh=CylinderMesh.new()
		cone.mesh.top_radius=.04
		cone.mesh.bottom_radius=8.5
		cone.mesh.height=20.
		cone.position.z=-10.
		cone.rotation.x=PI*.5
		cone.material_override=ShaderMaterial.new()
		cone.material_override.shader=preload("res://fx/shaft.gdshader")
		cone.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beacon.add_child(cone)
		beacon.look_at(Vector3(-2,0,z-2))

	for item in find_children("*","MeshInstance3D",true,false):
		if item!=gate and !car.is_ancestor_of(item) and item.get_parent().get_parent()!=self and item.material_override==surface:
			item.gi_mode=GeometryInstance3D.GI_MODE_STATIC
func quality(n,forward):
	pools.quality(n)
	for lamp in searchlights:
		lamp.get_node("Shaft").visible=!forward or n==0
		lamp.shadow_enabled=forward and n>=3 and lamp==searchlights[0]
		lamp.distance_fade_shadow=16.
		lamp.shadow_blur=1.7
		lamp.light_volumetric_fog_energy=4.18
	for probe in probes:probe.visible=forward and n>=2
	for plume in pillars:plume.visible=forward and n>=2
	for i in fires.size():
		var lamp=fires[i]
		lamp.shadow_enabled=forward and n>=2 and i%2==1 and i<[0,0,2,4,6][n]
		lamp.shadow_blur=1.6
		lamp.distance_fade_shadow=10.
func area(p,s,filled):
	var x=ceili(p.x-s.x*.5-.48)
	var z=ceili(p.z-s.z*.5-.48)
	var rect=Rect2i(x,z,floori(p.x+s.x*.5+.48)-x+1,floori(p.z+s.z*.5+.48)-z+1)
	road.fill_solid_region(rect.intersection(road.region),filled)
func cover(p,s,nav=true):
	var a=CollisionShape3D.new()
	var shape=BoxShape3D.new()
	shape.size=s
	a.shape=shape
	a.position=p
	blocks.add_child(a)
	if nav:area(p,s,true)
	return a
func nearcell(p):
	var cell=Vector2i(roundi(p.x),roundi(p.z))
	if road.is_in_boundsv(cell) and !road.is_point_solid(cell):return cell
	var best=Vector2i.ZERO
	var dist=999.
	for i in range(-3,4):
		for j in range(-3,4):
			var c=cell+Vector2i(i,j)
			if road.is_in_boundsv(c) and !road.is_point_solid(c):
				var r=Vector3(c.x,0,c.y).distance_squared_to(p)
				if r<dist:
					dist=r
					best=c
	return best
func path(a,b):
	return road.get_id_path(nearcell(a),nearcell(b),true)
func light(p,col,watts,reach):
	var l=OmniLight3D.new()
	l.position=p
	l.light_color=Color(col)
	l.light_energy=watts
	l.shadow_blur=1.52
	l.omni_range=reach
	l.omni_attenuation=1.42
	l.distance_fade_enabled=true
	l.distance_fade_begin=27
	l.distance_fade_length=11
	add_child(l)
	return l
func sign_text(parent,text,pos,angle,px,col="f5e6cf"):
	var s=Label3D.new()
	s.font=preload("res://fonts/BarlowCondensed_700Bold.ttf")
	s.text=text
	s.font_size=82
	s.pixel_size=px
	s.alpha_cut=Label3D.ALPHA_CUT_DISCARD
	s.modulate=Color(col)
	s.outline_size=0
	s.double_sided=false
	s.position=pos
	s.rotation.y=angle
	s.visibility_range_end=48
	parent.add_child(s)
	return s
var pools=preload("res://src/puddles.gd").new()
func floorways():
	var slab=MeshInstance3D.new()
	var plane=PlaneMesh.new()
	plane.size=Vector2(94,117)
	plane.subdivide_width=234
	plane.subdivide_depth=291
	slab.extra_cull_margin=.04
	slab.mesh=plane
	slab.gi_mode=GeometryInstance3D.GI_MODE_STATIC
	slab.position.z=-29
	var wet=pools.wet
	wet.shader=preload("res://fx/cobbles.gdshader")
	for key in {"diffuse":"road_diff","relief":"road_nor_gl","orm":"road_arm","damage":"stone_diff","shattered":"stone_nor_gl"}.keys():
		var texture={"diffuse":"road_diff","relief":"road_nor_gl","orm":"road_arm","damage":"stone_diff","shattered":"stone_nor_gl"}[key]
		wet.set_shader_parameter(key,load("res://pbr/"+texture+".jpg"))
	for entry in ["diff","nor_gl","height","arm"]:
		wet.set_shader_parameter("tarmac_"+entry,load("res://pbr/worn_asphalt_"+entry+".jpg"))
		surface.set_shader_parameter("curb_"+entry,load("res://pbr/cracked_concrete_"+entry+".jpg"))
	# One continuous, seeded relief field for displacement, drainage and normals.
	var relief=FastNoiseLite.new()
	relief.seed=5482
	relief.frequency=.041
	relief.fractal_octaves=5
	var bed=relief.get_image(752,936)
	bed.generate_mipmaps()
	wet.set_shader_parameter("road_height",ImageTexture.create_from_image(bed))
	slab.material_override=wet
	add_child(slab)
	cover(Vector3(0,-.25,-29),Vector3(94,.5,117),false)
	var strip=Form.new()
	for side in [-1,1]:
		for y in range(-75,19):
			if y>=-18 and y<-6:continue
			strip.block(Vector3(side*10.83,.012,y+.5),Vector3(3.47,.098,.982),"7e7772")
			strip.block(Vector3(side*9,.037,y+.5),Vector3(.29,.1,.982),WHITE)
		for z in range(-74,19,3):
			strip.block(Vector3(side*4.12,.008,z),Vector3(.095,.012,1.4),"aba591")
		for rail in [-.76,.76]:
			var x=side*1.71+rail
			strip.block(Vector3(x,.007,-28),Vector3(.183,.016,100),DARK)
			strip.block(Vector3(x,.018,-28),Vector3(.081,.022,100),"aeb5b6",Vector3.ZERO,.91)
	for z in [-5,-19,-53]:
		for i in range(-9,10):strip.block(Vector3(i*.87,.009,z),Vector3(.41,.013,2.1),"c7baa0")
	strip.show(self,surface,false)
func house(p,angle,floors,ruined):
	var f=Form.new()
	var basis=Basis(Vector3.UP,angle)
	var color=PAINT[rand.randi_range(0,PAINT.size()-1)]
	var facade=Node3D.new()
	add_child(facade)
	facade.transform=Transform3D(basis,p)
	var cap=4.2+3.26*floors
	# Recess the street floor behind the original collision line. Shops stay inaccessible.
	f.block(Vector3(0,2,-5.78),Vector3(12.03,4.1,2.25),"514a40")
	f.block(Vector3(0,.044,-2.36),Vector3(12.,.11,4.9),"664739",Vector3.ZERO,.8)
	f.block(Vector3(0,3.54,-2.33),Vector3(12.,.68,4.98),"433b33")
	for post in [-5.64,-1.98,1.98,5.64]:
		f.block(Vector3(post,1.62,-2.26),Vector3(.66,3.25,4.7),"554e47",Vector3.ZERO,.7)
	var decor=RandomNumberGenerator.new()
	decor.seed=abs(hash(p))
	var lit_shop=!ruined and decor.randf()>.35
	if lit_shop:light(p+basis*Vector3(0,2.24,-1.56),"ffb579",4.9,5.26)
	for x in [-5.68,-2.,2.,5.68]:
		f.block(Vector3(x,1.98,.11),Vector3(.48,3.98,.32),WHITE)
		for j in 8:f.block(Vector3(x,.18+j*.46,.312),Vector3(.55,.38,.16),"958b7e")
	for x in [-3.88,0.,3.88]:
		var open=ruined or abs(x)<.1
		if open:
			for side in [-1,1]:
				f.block(Vector3(x+side*1.39,1.42,-2.56),Vector3(.13,2.7,2.36),"422f20",Vector3.ZERO,.8)
			for i in 5:
				var y=.41+i*.45
				f.block(Vector3(x,y,-3.79),Vector3(3.13,.052,.59),"674c3c",Vector3.ZERO,.8)
				for k in 6:
					if decor.randf()<.39:continue
					var height=decor.randf_range(.13,.36)
					f.block(Vector3(x+k*.49-1.22,y+height*.5,-3.79),Vector3(.34,height,.36),["624939","88836b","434b3a"][k%3],Vector3(0,decor.randf_range(-.3,.3),0))
			f.block(Vector3(x-.34,.55,-1.04),Vector3(2.16,.93,.6),"473124",Vector3(0,.23,0),.8)
			f.block(Vector3(x-.34,1.05,-1.04),Vector3(2.29,.08,.72),"938579",Vector3(0,.23,0))
			f.block(Vector3(x,2.97,-1.094),Vector3(1.34,.067,.2),"ffc38a" if lit_shop else "434343",Vector3(0,0,-.17 if ruined else 0.),.13 if lit_shop else .55)
		else:
			for s in [-1,1]:f.block(Vector3(x+s*.79,1.64,.16),Vector3(1.54,3.19,.054),GLASS,Vector3.ZERO,.34)
		for s in [-1,1]:
			f.block(Vector3(x+s*1.13,1.61,.21),Vector3(.055,3.17,.05),STEEL,Vector3.ZERO,.88)
		f.block(Vector3(x,2.58,.22),Vector3(3.11,.055,.05),STEEL)
		if rand.randf()<.46 or ruined:
			for j in 4:
				f.block(Vector3(x,rand.randf_range(.43,2.4),.26+j*.045),Vector3(rand.randf_range(3.,3.58),.18,.065),"71533c",Vector3(0,0,rand.randf_range(-.39,.38)),.8)
	f.block(Vector3(0,3.61,.18),Vector3(11.57,.82,.32),["632a25","20302f","393430","302d29"][rand.randi()%4])
	var letters=sign_text(facade,SHOPS[rand.randi()%10],Vector3(0,3.61,.36),0,.009)
	letters.modulate=Color(1.55,1.28,.97) if lit_shop else Color(.87,.86,.75)
	f.block(Vector3(0,4.09,.1),Vector3(12.17,.23,.79),WHITE)
	for i in 5:
		var x=(i-2)*2.399
		var stories=floors
		if ruined and i>=2:stories=rand.randi_range(0,floors-2)
		if stories>0:
			f.block(Vector3(x,4.12+stories*1.63,-4.26),Vector3(2.4,stories*3.26,7.85),color)
		for level in stories:
			var y=4.14+level*3.26
			var dark=ruined and (i>=2 or level>=2)
			f.block(Vector3(x,y+.22,.06),Vector3(2.39,.13,.22),"968376")
			for side in [-1,1]:
				f.block(Vector3(x+side*.946,y+1.63,-.162),Vector3(.504,3.26,.36),color)
			for offset in [.26,3.]:
				f.block(Vector3(x,y+offset,-.16),Vector3(1.39,.52,.36),color)
			f.block(Vector3(x,y+1.66,-.239),Vector3(1.42,2.23,.25),DARK)
			f.block(Vector3(x,y+.51,.19),Vector3(1.78,.155,.48),WHITE)
			f.block(Vector3(x,y+2.86,.13),Vector3(1.78,.19,.41),WHITE)
			var lit=!dark and rand.randf()<.13
			skyline.window(f,x,y,lit,absi(hash(p))%3)
			for side in [-1,1]:
				f.block(Vector3(x+side*.74,y+1.69,.055),Vector3(.125,2.21,.415),WHITE)
				f.block(Vector3(x+side*.319,y+1.66,-.076),Vector3(.56,2.,.06),"ea9b47" if lit else WINDOWS[rand.randi()%5],Vector3.ZERO,.24 if lit else .36)
			f.block(Vector3(x,y+2.04,-.023),Vector3(1.33,.092,.078),"796e60")
			if !dark and (i in [0,4] or (i==2 and level==0)):
				f.block(Vector3(x,y+.49,.55),Vector3(2.04,.156,1.15),WHITE)
				f.block(Vector3(x,y+1.29,1.08),Vector3(2.05,.076,.067),STEEL)
				for k in 10:f.block(Vector3(x-.93+k*.206,y+.87,1.08),Vector3(.037,.82,.042),STEEL)
				for t in [-1,1]:f.bar(Vector3(x+t,1.29+y,1.08),Vector3(x+t,1.29+y,0),.067,STEEL)
			if dark:
				f.block(Vector3(x,y+1.86,.33),Vector3(1.76,.123,.14),"443932",Vector3(0,0,.79))
		var roof=4.12+stories*3.26
		f.block(Vector3(x,roof,.12),Vector3(2.414,.28,.8),WHITE)
		if stories<floors:
			for j in 12:
				f.block(Vector3(x+rand.randf_range(-1.,1.),roof+rand.randf_range(0,.82),rand.randf_range(-1.5,.1)),Vector3(.37,rand.randf_range(.36,1.57),.47),RUST if j%3 else color,Vector3(.37,.2,rand.randf_range(-.68,.78)))
			f.bar(Vector3(x,roof-.15,0),Vector3(x+.72,roof+2.,.85),.153,STEEL)
		else:
			f.block(Vector3(x,roof+1.1,-1.69),Vector3(2.4,.31,4.44),"403c3d",Vector3(.65,0,0))
			if i%2==0:
				f.block(Vector3(x,roof+1.35,-1.14),Vector3(1.15,1.43,1.48),"6d6866")
				f.block(Vector3(x,roof+1.44,-.38),Vector3(.65,.94,.13),DARK)
				f.block(Vector3(x,roof+2.11,-1.1),Vector3(1.41,.2,1.92),STEEL)
			if i==1:f.block(Vector3(x,roof+2.18,-2.14),Vector3(.68,3.8,.66),RUST)
	for edge in [-5.84,5.84]:
		var hei=cap if edge<0 or !ruined else 4.12
		f.drum(Vector3(edge,hei*.5,.46),.139,hei,STEEL)
		for h in range(1,int(hei),3):f.drum(Vector3(edge,h,.46),.21,.094,"50483e")
	if ruined:
		for j in 45:
			var z=rand.randf_range(.7,3.14)
			f.block(Vector3(rand.randf_range(.5,5.5),.045+(3.14-z)*.064,z),Vector3(rand.randf_range(.16,.71),.19,.31),RUST if j%2 else "6b6259",Vector3(rand.randf(),rand.randf()*3.,rand.randf()))
		for j in 87:
			var size=decor.randf_range(.035,.31)
			var x=decor.randf_range(-4.3,5.9)
			var z=decor.randf_range(.56,5.4)
			var alt=.07+.17*maxf(0.,2.8-z)
			var r=Basis.from_euler(Vector3(decor.randf()*.65,decor.randf()*6.,decor.randf()*.5))
			f.frame=Transform3D(r,Vector3(x,alt,z))
			f.ringbody(Vector3.ZERO,[[-size,.43*size,.44*size],[0.,size,size*.86],[.51*size,.69*size,.55*size,.13*size],[size*.66,.02*size,.02*size]],["554b42","625752","925e49","353536"][j%4],.045,5)
		f.frame=Transform3D.IDENTITY
		for j in 5:
			var last=Vector3(j*1.14,4.3,.5)
			for k in range(1,13):
				var t=k/12.
				var next=Vector3(j*1.14+.77*t,4.3-t*(1.3+.32*j)+sin(t*3.)*.25,.5+sin(t*4.)*.15)
				f.link(last,next,.018,DARK,.9)
				last=next
		if p.z in [0.,-24.,-48.]:burn(p+basis*Vector3(4.,4.,.68),.85)
	skyline.details(f,facade,cap,ruined)
	dressing.facade(self,facade,p,ruined)
	if !OS.has_feature("web"):
		var occluder=OccluderInstance3D.new()
		occluder.occluder=BoxOccluder3D.new()
		occluder.occluder.size=Vector3(11.34,3.98,3.22)
		occluder.position=Vector3(0,2.,-4.9)
		facade.add_child(occluder)
	var exterior=f.show(facade,surface)
	exterior.gi_mode=GeometryInstance3D.GI_MODE_STATIC
	exterior.add_to_group("mirror")
func tower(p):
	var a=Form.new()
	a.frame.origin=p
	a.block(Vector3(0,12,0),Vector3(6,24,5.7),"a2957a")
	for h in [4,8,14,18,23]:
		a.block(Vector3(0,h,0),Vector3(6.6,.41,6.3),WHITE)
		if h<18:
			for x in [-1.76,0,1.76]:a.block(Vector3(x,h+1.74,2.9),Vector3(.77,2.7,.25),DARK)
	a.drum(Vector3(0,20.55,3.02),4.34,.4,DARK,Form.DEPTH)
	a.drum(Vector3(0,20.55,3.27),3.91,.128,"ffe0ab",Form.DEPTH,.23)
	for j in 12:
		var b=j*PI/6.
		a.block(Vector3(sin(b)*1.62,20.55+cos(b)*1.62,3.39),Vector3(.13,.41,.13),DARK,Vector3(0,0,-b))
	a.bar(Vector3(0,20.55,3.39),Vector3(-1.25,21.32,3.39),.15,DARK)
	a.bar(Vector3(0,20.55,3.39),Vector3(.64,21.38,3.39),.21,DARK)
	for j in 23:
		a.drum(Vector3(0,24+j*.42,0),7.*pow(1.-j/23.,1.43),.55,"293034")
	a.drum(Vector3(0,33.52,0),.17,4.,STEEL)
	a.show(self,surface).add_to_group("mirror")
func street():
	var f=Form.new()
	for z in [11,-4,-20,-35,-51,-67]:
		for s in [-1,1]:
			var pos=Vector3(8.82*s,0,z)
			f.drum(pos+Vector3.UP*3.75,.165,7.5,STEEL)
			f.drum(pos+Vector3.UP*.61,.32,1.22,DARK)
			f.drum(pos+Vector3.UP*7.57,.28,.24,DARK)
			f.bar(pos+Vector3(0,6.38,0),pos+Vector3(-s*2.08,6.38,0),.107,STEEL)
			f.bar(pos+Vector3(0,5.39,0),pos+Vector3(-s*1.54,6.38,0),.093,STEEL)
			f.bar(pos+Vector3(0,7.22,0),Vector3(0,6.48,z),.045,DARK)
			var lamp=pos+Vector3(-s*2.,6.26,0)
			f.block(lamp,Vector3(.76,.19,.48),STEEL)
			var on=rand.randf()>.25
			f.block(lamp-Vector3.UP*.13,Vector3(.68,.1,.41),"ffcf87" if on else DARK,Vector3.ZERO,.07 if on else .6)
			if on:bulbs.append(light(lamp-Vector3.UP*.46,"ffc283",7.,9.2))
			cover(pos+Vector3.UP*3.6,Vector3(.35,7.2,.35))
			if z==-4 and s==1:
				f.block(pos+Vector3(0,2.64,.24),Vector3(1.67,1.03,.12),"194458")
				sign_text(self,"CENTRUM",pos+Vector3(0,2.83,.32),0,.0048)
				sign_text(self,"<  07",pos+Vector3(0,2.42,.32),0,.0056)
	for x in [-1.71,1.71]:
		f.bar(Vector3(x,6.46,19),Vector3(x,6.46,-75),.057,DARK)
		for i in 6:
			var z=12-i*15.78
			for j in 5:
				var p=Vector3(x,6.96-.42*sin(j*PI/5),z-3.156*j)
				f.bar(p,Vector3(x,6.96-.42*sin((j+1)*PI/5),z-3.156*(j+1)),.03,DARK)
	for j in 470:
		var p=Vector3(rand.randf_range(-10,10),.063,rand.randf_range(-72,18))
		var radius=rand.randf_range(.032,.122)
		var width=rand.randf_range(.039,.147)
		p.y=.059 if abs(p.x)>8.95 and (p.z<-18 or p.z>-6) else .002
		f.ringbody(p,[[0.,radius,width],[radius*.44,radius*.81,width*.95],[radius*.68,radius*.005,width*.005]],["7d6a5a","463734","a99b84"][j%3],-rand.randf()*.013,6)
	for i in 10:
		var p=Vector3(-9+i*2.,0,17.92)
		f.block(p+Vector3.UP*.93,Vector3(1.91,1.82,.62),"645e4a")
		for j in 4:f.block(p+Vector3(-.72+j*.44,1.36,-.34),Vector3(.21,.56,.05),GOLD,Vector3(0,0,.55))
	f.show(self,surface,false)
var fronts=[]
var runoff=.0
func rain(wet,gust,intensity):
	if absf(runoff-gust)<.006:return
	runoff=gust
	pools.wet.set_shader_parameter("moisture",wet)
	pools.wet.set_shader_parameter("rain_rate",intensity)
	surface.set_shader_parameter("moisture",wet)
	for material in fronts:material.set_shader_parameter("draft",gust)
func burn(p,size):
	var source=light(p+Vector3.UP*.94,"ff641c",14.*size,7.3*size)
	source.light_volumetric_fog_energy=1.81
	source.light_specular=.67
	fires.append(source)
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		var plume=FogVolume.new()
		plume.shape=RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
		plume.position=p+Vector3(.61,3.54,.05)*size
		plume.rotation.z=-.29
		plume.size=Vector3(2.84,8.35,2.4)*size
		var smoke_mat=FogMaterial.new()
		smoke_mat.density=.19
		smoke_mat.albedo=Color("2c323b")
		smoke_mat.edge_fade=.85
		plume.material=smoke_mat
		add_child(plume)
		pillars.append(plume)
	for i in 4:
		var smoke=i==3
		var panel=MeshInstance3D.new()
		panel.mesh=QuadMesh.new()
		panel.mesh.size=(Vector2(6.4,10.8) if smoke else Vector2(2.29,rand.randf_range(1.94,3.37)))*size
		var m=ShaderMaterial.new()
		m.shader=preload("res://fx/fire.gdshader")
		m.set_shader_parameter("shift",rand.randf()*41.)
		m.set_shader_parameter("smoke",smoke)
		fronts.append(m)
		panel.material_override=m
		panel.position=p+Vector3((i-1)*.29*size,panel.mesh.size.y*.5-.19,(i-1)*.24)
		panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		panel.extra_cull_margin=6.
		add_child(panel)
	for kind in ["ember","smoke","flame"]:
		var particles=preload("res://src/plumes.gd").make(self,kind,true)
		particles.position=p+Vector3.UP*(1.21 if kind=="smoke" else .28)
		particles.emitting=true
	var sparks=CPUParticles3D.new()
	sparks.position=p
	sparks.amount=14
	sparks.preprocess=1.14
	sparks.lifetime=1.92
	sparks.direction=Vector3(.12,1,0)
	sparks.gravity=Vector3(2.6,.71,.2)
	sparks.initial_velocity_min=1.
	sparks.initial_velocity_max=3.6
	sparks.mesh=BoxMesh.new()
	sparks.mesh.size=Vector3(.012,.036,.012)
	sparks.particle_flag_align_y=true
	var glow=StandardMaterial3D.new()
	glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color=Color(5.2,.89,.075)
	sparks.material_override=glow
	add_child(sparks)
func footprint(parent,size,origin,yaw,is_car):
	var shadow=MeshInstance3D.new()
	shadow.mesh=PlaneMesh.new()
	shadow.mesh.size=size
	shadow.position=origin
	shadow.rotation.y=yaw
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.material_override=ShaderMaterial.new()
	shadow.material_override.shader=preload("res://fx/footprint.gdshader")
	shadow.material_override.set_shader_parameter("car",is_car)
	shadow.visibility_range_end=36
	parent.add_child(shadow)
func vehicle(p,angle,burning):
	footprint(self,Vector2(2.94,5.75),p+Vector3.UP*.021,angle,true)
	var rot=Basis(Vector3.UP,angle)
	var which="Cinder" if burning else ("covered_car" if p.z in [-60.,-10.] else "Saloon")
	var vehicle_mesh=load("res://models/"+which+".glb").instantiate()
	add_child(vehicle_mesh)
	vehicle_mesh.transform=Transform3D(rot,p)
	var tone=[Vector3(1.33,.68,.44),Vector3(.57,.84,1.01),Vector3(.78,1.,.68)][int(abs(p.z))%3]
	if which!="covered_car":
		var body=vehicle_mesh.get_node("Coachwork")
		body.add_to_group("mirror")
		body.material_override=preload("res://src/finish.gd").coating(true,burning,tone)
		body.gi_mode=GeometryInstance3D.GI_MODE_STATIC
	if burning:
		burn(p+rot*Vector3(0,.82,-.67),1.25)
		burn(p+rot*Vector3(.09,1.02,1.25),.72)
		wrecks.append(p)
	for offset in [-1.37,0.,1.37]:
		cover(p+rot*Vector3(0,.72,offset),Vector3(2.12,1.5,1.81))
func tram():
	car=Node3D.new()
	add_child(car)
	car.position=Vector3(1.71,0,-64.)
	var f=Form.new()
	f.block(Vector3(0,.82,0),Vector3(2.84,.93,11.86),"95221d",Vector3.ZERO,.85)
	f.block(Vector3(0,2.38,0),Vector3(2.7,2.26,11.65),"25272a")
	f.block(Vector3(0,3.54,0),Vector3(2.96,.21,11.96),"373b3a")
	for h in [1.32,3.13]:
		f.block(Vector3(0,h,0),Vector3(2.88,.41,11.9),"e6d5aa")
	for s in [-1,1]:
		for z in [-4.3,-3.38,3.38,4.3]:f.drum(Vector3(s,.42,z),.84,.35,STEEL,Form.ACROSS)
		for j in 8:
			var z=-5.14+j*1.46
			f.block(Vector3(s*1.36,2.23,z),Vector3(.1,1.43,1.32),GLASS,Vector3.ZERO,.41)
			f.block(Vector3(s*1.44,2.24,z+.697),Vector3(.1,1.52,.11),WHITE)
			f.block(Vector3(s*1.44,2.69,z),Vector3(.06,.069,1.34),WHITE)
		f.block(Vector3(.678*s,2.24,5.91),Vector3(1.23,1.41,.138),GLASS,Vector3.ZERO,.37)
		f.block(Vector3(1.357*s,2.24,5.94),Vector3(.14,1.54,.12),WHITE)
		f.drum(Vector3(s*.97,1.03,5.96),.31,.11,DARK,Form.DEPTH)
		f.drum(Vector3(s*.97,1.03,6.03),.232,.06,"ffca7b",Form.DEPTH,.08)
		f.bar(Vector3(s,3.61,-2.14),Vector3(s,5.,.66),.063,DARK)
		f.bar(Vector3(s,5.,.66),Vector3(s,6.42,-2.14),.063,DARK)
	f.block(Vector3(0,6.44,-2.14),Vector3(2.59,.07,.07),STEEL)
	f.block(Vector3(0,3.23,5.972),Vector3(2.21,.55,.09),DARK)
	f.block(Vector3(0,.51,5.964),Vector3(2.93,.19,.28),STEEL)
	f.show(car,surface)
	sign_text(car,"07   HLAVNI NADRAZI",Vector3(0,3.22,6.04),0,.00334,"ffbd5b")
	sign_text(car,"147",Vector3(0,.98,5.96),0,.0048)
	cover(car.position+Vector3.UP*1.81,Vector3(2.94,3.62,12.1))
	endlight=light(Vector3(1.71,1.17,-57.42),"ffd595",1.3,6.)
func outposts():
	var cable=Form.new()
	for i in range(-6,7):
		cable.block(Vector3(i*1.94,.76,-39),Vector3(1.912,1.51,.85),"63625b")
		cable.block(Vector3(i*1.94,1.15,-38.55),Vector3(1.91,.56,.11),"222529")
		for n in range(-2,3):cable.block(Vector3(i*1.94+n*.39,1.15,-38.474),Vector3(.17,.57,.035),GOLD,Vector3(0,0,.39))
		for s in [-1,1]:cable.bar(Vector3(i*1.94-.57,1.52,-39+.36*s),Vector3(i*1.94+.57,2.4,-39-.36*s),.083,STEEL)
	gate=cable.show(self,surface)
	barrier=cover(Vector3(0,1.39,-39),Vector3(25,2.78,1.18))
	for s in [-1,1]:
		var station=Form.new()
		station.frame.origin=Vector3(26*s,0,-12)
		for x in [-2.57,2.57]:
			for z in [-2.5,2.5]:
				station.drum(Vector3(x,1.64,z),.112,3.28,STEEL)
				cover(station.frame.origin+Vector3(x,1.64,z),Vector3(.17,3.28,.17))
			station.block(Vector3(x*.54,3.36,0),Vector3(2.97,.16,5.68),"586050",Vector3(0,0,-.256*sign(x)))
		station.block(Vector3(0,2.56,0),Vector3(.142,.81,4.34),"5e221c")
		station.show(self,surface)
		sign_text(self,"FIELD HOSPITAL" if s<0 else "POWER DEPOT",Vector3(25.89*s,2.58,-12),-s*PI/2,.0067)
		light(Vector3(s*24.8,2.61,-12),"9cd4f6" if s<0 else "ffc071",5.,6.)
		point("west" if s<0 else "east",Vector3(s*26,0,-12),"Take traction fuse")
	point("switch",Vector3(-3.59,0,-35.61),"Energise line 07")
	point("call",Vector3(-1.86,0,-55.),"Start the tram")
	point("exit",Vector3(-.84,0,-60.4),"Board the last tram")
	point("notice",Vector3(4.6,0,9.3),"Read evacuation order")
	point("report",Vector3(-11,0,-14.5),"Read field report")
	var i=0
	for p in [[3,5],[-10,1],[9,-14],[-16,-15],[21,-8],[-4,-28],[5,-34],[-9,-44],[4,-50],[-6,-55],[7,-68],[-3,-63]]:
		i+=1
		var med=i in [2,4,7,9,11]
		point(("aid" if med else "ammo")+str(i),Vector3(p[0],0,p[1]),"Take first aid" if med else "Take ammunition")
func point(id,p,description):
	var node=Node3D.new()
	node.position=p
	add_child(node)
	var f=Form.new()
	var solid
	var aid=id.begins_with("aid")
	var supply=aid or id.begins_with("ammo")
	var paper=id in ["report","notice"]
	var tone="ed6046" if aid else ("b8dfc7" if supply else "ffc041")
	var h=.62 if supply else 1.22
	if id=="exit":
		for j in 3:f.block(Vector3(.21*j,.11+.19*j,0),Vector3(.36,.21,1.21),GOLD)
	elif supply or paper:
		var base=.061 if abs(p.x)>9 and (p.z<-18 or p.z>-6) else 0.
		footprint(node,Vector2(1.53,1.08),Vector3(0,base+.029,0),.0,false)
		var count=3 if paper else 2
		for j in count:
			dressing.prop(node,"wooden_crate_01",.0,base+j*.35,0.,.034*(j-1),1.)
		var top=base+count*.35
		if paper:
			dressing.prop(node,"old_military_crate",0.,top,0.,-.16,.52)
			f.block(Vector3(.0,top+.161,.037),Vector3(.36,.009,.246),"e7dac1",Vector3(0,-.18,0))
			for j in 8:f.block(Vector3(0,top+.168,.107-.023*j),Vector3(.235,.002,.006),DARK,Vector3(0,-.18,0))
			dressing.prop(node,"ammo_box",-.344,top+.156,.053,.31,.9)
		elif aid:
			dressing.prop(node,"medical_box",0.,top,0.,.016,1.14)
		else:
			dressing.prop(node,"ammo_box",.162,top,-.02,1.43,1.48)
			dressing.prop(node,"ammo_box",-.135,top,.09,1.69,1.25)
		for side in [-1,1]:
			f.block(Vector3(0,base+.533,.218*side),Vector3(.43,.156,.016),"2e302a",Vector3.ZERO,.91)
			sign_text(node,"DISPATCH" if paper else ("+ AID +" if aid else "AMMO"),Vector3(0,base+.528,.234*side),PI if side<0 else 0.,.00128,tone)
			f.block(Vector3(0,base+.639,.222*side),Vector3(.306,.011,.008),tone,Vector3.ZERO,.15)
		solid=cover(p+Vector3.UP*h*.55,Vector3(.96,h+.17,.74))
	else:
		f.block(Vector3(0,h*.5,0),Vector3(.94,h,.7),"545454")
		for x in [-.38,.38]:f.block(Vector3(x,h*.5,0),Vector3(.05,h+.08,.73),DARK)
		f.block(Vector3(0,h,0),Vector3(.99,.058,.749),"535646",Vector3.ZERO,.92)
		for s in [-1,1]:
			f.block(Vector3(0,h-.06,s*.371),Vector3(.33,.018,.012),tone,Vector3.ZERO,.24)
			for x in [-.36,.36]:
				f.block(Vector3(x,h-.087,.38*s),Vector3(.096,.186,.025),"73766a",Vector3.ZERO,.9)
				f.block(Vector3(x,h-.067,.406*s),Vector3(.073,.073,.021),DARK)
			for j in 4:
				f.block(Vector3(0,.115+j*(h-.26)/4.,s*.351),Vector3(.74,.026,.018),"30352e",Vector3.ZERO,.86)
		if paper:
			for j in 6:f.block(Vector3(.0,h+.264,.15-.047*j),Vector3(.4,.003,.008),"665a4d")
			f.link(Vector3(-.26,h+.275,-.14),Vector3(-.22,h+.275,.17),.018,DARK)
		f.block(Vector3(0,h+.147,0),Vector3(.59,.22,.48),"eee1c4" if paper else "2c302d")
		if aid:
			for s in [-1,1]:
				f.block(Vector3(0,.35,s*.36),Vector3(.33,.081,.05),tone,Vector3.ZERO,.09)
				f.block(Vector3(0,.35,s*.36),Vector3(.081,.33,.05),tone,Vector3.ZERO,.09)
		elif !supply and !paper:
			for s in [-1,1]:f.drum(Vector3(s*.14,h+.29,0),.108,.43,GOLD,Form.DEPTH,.24)
			f.drum(Vector3(0,h+.56,0),.113,.62,STEEL)
			f.egg(Vector3(0,h+.93,0),Vector3(.196,.237,.196),tone,Vector3.ZERO,.07)
		solid=cover(p+Vector3.UP*h*.55,Vector3(.96,h+.17,.74))
	f.show(node,surface)
	points[id]={"pos":p+Vector3.UP*h,"name":description,"mesh":node,"solid":solid,"supply":supply,"paper":paper}
func used(list,instant):
	for k in points:
		var obj=points[k]
		obj.mesh.visible=k not in list
		if obj.solid!=null:
			obj.solid.disabled=k in list
			area(obj.solid.position,obj.solid.shape.size,k not in list)
	if instant:
		gate.position.y=-2.68 if "switch" in list else 0.
		barrier.disabled="switch" in list
		area(barrier.position,barrier.shape.size,"switch" not in list)
func tick(dt,list):
	rngtime+=dt
	for beam in searchlights:
		var z=beam.position.z
		beam.look_at(Vector3(-2.8+3.*cos(rngtime*.75+z),0,z+8.*sin(rngtime*.42+z)))
	for i in pillars.size():
		if pillars[i].visible:pillars[i].rotation.z=-.29+.09*sin(rngtime*.75+i)
	if "switch" in list and gate.position.y> -2.68:
		gate.position.y=move_toward(gate.position.y,-2.68,dt*1.52)
		if gate.position.y< -2.54 and !barrier.disabled:
			barrier.disabled=true
			area(barrier.position,barrier.shape.size,false)
	endlight.light_energy=8. if "call" in list else 1.3
	var i=0
	for l in fires:
		i+=1
		l.light_energy=15.3+2.9*sin(14*rngtime+i*4.)+2.1*sin(23*rngtime+i)+.93*sin(6.7*rngtime+i*3.)

func battlefield():
	var kit=Form.new()
	var tank=Vector3(6.7,0,-21.96)
	var turn=Basis(Vector3.UP,-.27)
	kit.frame=Transform3D(turn,tank)
	var armor="535342"
	var coal="272529"
	kit.block(Vector3(0,.84,0),Vector3(3.28,.79,5.87),armor)
	kit.block(Vector3(0,1.29,-.28),Vector3(2.94,.39,4.91),armor)
	kit.block(Vector3(0,1.19,2.38),Vector3(3.01,.26,1.24),armor,Vector3(.34,0,0))
	for side in [-1,1]:
		for i in 7:
			var z=-2.46+i*.82
			var h=Vector3(side*1.52,.51,z)
			kit.drum(h,.88,.71,coal,Form.ACROSS)
			kit.drum(h+Vector3(side*.384,0,0),.67,.126,armor,Form.ACROSS)
			kit.drum(h+Vector3(side*.458,0,0),.24,.088,coal,Form.ACROSS)
		for j in 28:
			for y in [.09,1.]:
				kit.block(Vector3(side*1.57,y,-2.698+j*.2),Vector3(.83,.095,.167),coal)
		for end in [-1,1]:
			for j in 7:
				var a=j*PI/6.
				kit.block(Vector3(side*1.54,.54+.46*cos(a),end*(2.61+.46*sin(a))),Vector3(.82,.084,.18),coal,Vector3(end*a,0.,0.))
		kit.block(Vector3(side*1.58,1.212,-.25),Vector3(.83,.24,5.42),armor)
		for j in 6:
			kit.block(Vector3(side*1.98,1.02,-2.52+j*.903),Vector3(.15,.55,.813),armor,Vector3(.03,0.,side*.09))
		kit.drum(Vector3(side*1.34,1.38,2.47),.198,.25,STEEL,Form.DEPTH)
	kit.drum(Vector3(0,1.58,0),2.48,.27,STEEL)
	kit.frame=Transform3D(turn*Basis(Vector3.UP,-.64),tank)
	kit.drum(Vector3(0,2,0),2.71,.76,armor)
	kit.block(Vector3(0,1.974,-.98),Vector3(1.94,.68,1.53),armor)
	kit.drum(Vector3(.5,2.43,-.32),.75,.19,coal)
	kit.drum(Vector3(.5,2.673,-.62),.79,.154,armor,Vector3(-1.11,0,0))
	kit.drum(Vector3(-.69,2.4,.15),.47,.16,STEEL)
	kit.drum(Vector3(0,2.,1.5),.68,1.04,coal,Form.DEPTH)
	kit.drum(Vector3(0,2.,3.55),.214,4.36,STEEL,Form.DEPTH,.88)
	kit.drum(Vector3(0,2.,5.46),.282,.55,coal,Form.DEPTH)
	kit.drum(Vector3(0,2.,2.14),.32,.81,armor,Form.DEPTH)
	kit.bar(Vector3(-1.12,2.24,-.31),Vector3(-1.23,4.67,-.45),.036,STEEL)
	kit.show(self,surface)
	for z in [-1.97,.0,1.97]:cover(tank+turn*Vector3(0,1.,z),Vector3(4.01,2.24,2.43))
	var ruins=Form.new()
	for loc in [Vector3(-6,0,-4),Vector3(-9,0,-6),Vector3(9,0,-34),Vector3(-7,0,-36),Vector3(-10,0,9),Vector3(6,0,-72)]:
		ruins.frame=Transform3D(Basis(Vector3.UP,rand.randf()*3.),loc)
		for j in [-1,1]:
			ruins.bar(Vector3(-.81*j,.05,0),Vector3(.81*j,1.59,0),.179,STEEL,.94)
			ruins.bar(Vector3(.0,.79,0),Vector3(.0,.79,j*1.17),.18,STEEL,.94)
			for i in [-1,1]:
				ruins.block(Vector3(j*.67,.33+i*.12,.0),Vector3(.071,.058,.203),"675443")
		cover(loc+Vector3.UP*.78,Vector3(1.71,1.56,1.71))
	for a in [Vector3(-7,0,-32),Vector3(10,0,-52),Vector3(-10,0,2),Vector3(10,0,1)]:
		ruins.frame=Transform3D(Basis(Vector3.UP,rand.randf()*3.1),a)
		for j in 51:
			var phi=j*TAU/51.
			var r=rand.randf_range(.27,1.56)
			ruins.block(Vector3(r*sin(phi),.076,r*cos(phi)),Vector3(.237,.157,.36),RUST if j%2 else "635c58",Vector3(rand.randf()*.37,phi,rand.randf()*.54))
		for j in 3:ruins.bar(Vector3(-1.42,.09,.38*j),Vector3(1.38,.23,.22*j),.18,STEEL)
	ruins.show(self,surface)
