shader_type spatial;
render_mode cull_disabled;
uniform bool spec_gloss;
uniform sampler2D diffuse_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D spec_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D orm_map : filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D emission_map : source_color, filter_linear_mipmap_anisotropic;
instance uniform vec4 trauma0;
instance uniform vec4 trauma1;
instance uniform vec4 trauma2;
instance uniform vec4 trauma3;
varying vec3 surface;
void vertex(){surface=VERTEX*(spec_gloss ? 0.01024 : 0.01032);}
float wound(vec4 p){return 1.-smoothstep(.012,.026+p.w,length(surface-p.xyz)+float(p.w==0.));}
void fragment(){
	if (!FRONT_FACING) NORMAL=-NORMAL;
	ALBEDO=texture(diffuse_map,UV).rgb;
	float blood=clamp(wound(trauma0)+wound(trauma1)+wound(trauma2)+wound(trauma3),0.,1.);
	ALBEDO*=mix(vec3(1.),vec3(.42,.038,.023),blood);
	NORMAL_MAP=texture(normal_map,UV).rgb;
	METALLIC=0.;
	if (spec_gloss){
		vec4 sg=texture(spec_map,UV);
		SPECULAR=clamp(sg.r*.349275915/.08,0.,1.);
		ROUGHNESS=1.-sg.a;
	} else {
		vec3 orm=texture(orm_map,UV).rgb;
		AO=orm.r;
		ROUGHNESS=orm.g;
		EMISSION=texture(emission_map,UV).rgb;
	}
	float exposed=max(0.,(mat3(INV_VIEW_MATRIX)*NORMAL).y);
	ROUGHNESS=mix(clamp(ROUGHNESS*(1.-.21*exposed),.26,.94),.174,blood);
	SPECULAR=mix(SPECULAR,.57,blood);
}
