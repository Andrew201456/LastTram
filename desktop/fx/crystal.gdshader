shader_type spatial;
render_mode cull_disabled,depth_draw_never;
uniform float lens_scale=1.;
void vertex(){
 vec4 q=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(VERTEX,1.);
 q.xy*=lens_scale;q.z=mix(q.z,q.w,.97); POSITION=q;
}
void fragment(){
 float v=pow(1.-abs(dot(NORMAL,VIEW)),3.);
 ALBEDO=vec3(.18,.28,.33);ROUGHNESS=.12;METALLIC=.46;ALPHA=.042+.31*v;
}
