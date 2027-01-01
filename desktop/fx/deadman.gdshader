shader_type spatial;
render_mode cull_disabled;
uniform sampler2D base_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D mr_map : filter_linear_mipmap_anisotropic;
uniform sampler2D emit_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D n_map : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D spec_map : filter_linear_mipmap_anisotropic;
instance uniform vec4 trauma0;
instance uniform vec4 trauma1;
instance uniform vec4 trauma2;
instance uniform vec4 trauma3;
varying vec3 surface;
void vertex(){surface=VERTEX*.442;}
float wound(vec4 p){return 1.-smoothstep(.012,.026+p.w,length(surface-p.xyz)+float(p.w==0.));}
void fragment(){
	if (!FRONT_FACING) NORMAL=-NORMAL;
	ALBEDO=texture(base_map,UV).rgb;
	float blood=clamp(wound(trauma0)+wound(trauma1)+wound(trauma2)+wound(trauma3),0.,1.);
	ALBEDO*=mix(vec3(1.),vec3(.42,.038,.023),blood);
	vec3 mr=texture(mr_map,UV2).rgb;
	METALLIC=mr.b*.2024829761;
	ROUGHNESS=mr.g*.8993300488;
	SPECULAR=.5*sqrt(.740400015*texture(spec_map,UV).a);
	NORMAL_MAP=texture(n_map,UV).rgb;
	EMISSION=texture(emit_map,UV).rgb;
	float exposed=max(0.,(mat3(INV_VIEW_MATRIX)*NORMAL).y);
	ROUGHNESS=mix(clamp(ROUGHNESS*(1.-.21*exposed),.26,.94),.174,blood);
	SPECULAR=mix(SPECULAR,.57,blood);
}
