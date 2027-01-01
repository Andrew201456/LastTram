extends RefCounted
# Per-kind rings. Reuse an idle emitter before recycling the oldest one.
var pool={}
const TYPES={
	"dust":[12,.43,.115,1.3,Color(.67,.58,.49,.42),Vector3(.32,.08,0)],
	"mist":[16,.36,.15,2.4,Color(.45,.006,.008,.52),Vector3(.25,-1.,0)],
	"spray":[29,.47,.018,5.9,Color(.38,.004,.008,.93),Vector3(0,-8.8,0)],
	"breath":[7,.85,.155,.62,Color(.68,.77,.88,.17),Vector3(.26,.26,0)],
	"smoke":[17,2.54,1.7,1.8,Color(.1,.107,.116,.6),Vector3(.64,.76,0)],
	"flame":[21,1.02,.66,2.1,Color(1.,.34,.073,.68),Vector3(.62,1.51,0)],
	"ember":[52,2.1,.021,3.8,Color(1.,.32,.062,1.),Vector3(1.71,.68,0)]
}
static func make(host,kind,loop=false):
	var spec=TYPES[kind]
	var e=GPUParticles3D.new()
	e.emitting=false
	e.one_shot=!loop
	e.explosiveness=.84 if !loop else .0
	e.amount=spec[0]
	e.lifetime=spec[1]
	e.preprocess=spec[1]*.8 if loop else 0.
	e.visibility_aabb=AABB(Vector3(-5,-4,-5),Vector3(12,16,10))
	e.fixed_fps=0
	e.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	e.visibility_range_end=48 if loop else 28
	var m=ParticleProcessMaterial.new()
	m.gravity=spec[5]
	m.spread=19. if kind=="spray" else 32.
	m.initial_velocity_min=.34*spec[3]
	m.initial_velocity_max=spec[3]
	m.scale_min=.51
	m.scale_max=1.36
	m.direction=Vector3.UP
	if loop:
		m.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
		m.emission_box_extents=Vector3(.67,.13,.43)
	var fade=GradientTexture1D.new()
	fade.gradient=Gradient.new()
	fade.gradient.offsets=PackedFloat32Array([0.,.18,1.])
	var color=spec[4]
	fade.gradient.colors=PackedColorArray([Color(color,0. if loop else color.a),color,Color(color,0.)])
	m.color_ramp=fade
	e.process_material=m
	var q=QuadMesh.new()
	q.size=Vector2(1.,2.2 if kind in ["ember","flame","spray"] else 1.)*float(spec[2])
	q.material=ShaderMaterial.new()
	q.material.shader=preload("res://fx/plume.gdshader")
	if kind in ["ember","flame"]:q.material.set_shader_parameter("hot",true)
	e.draw_pass_1=q
	host.add_child(e)
	return e
func emit(host,kind,at,axis):
	if !pool.has(kind):pool[kind]=[]
	var list=pool[kind]
	var e
	for item in list:
		if !item.emitting:
			e=item
			list.erase(item)
			break
	if !e:e=make(host,kind) if list.size()<7 else list.pop_front()
	list.append(e)
	e.global_position=at
	e.process_material.direction=axis
	e.restart()
	e.emitting=true
func pause(on):
	for list in pool.values():
		for e in list:e.speed_scale=0. if on else 1.
func reset():
	for list in pool.values():
		for e in list:e.emitting=false
