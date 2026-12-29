shader_type spatial;
render_mode unshaded,depth_draw_never,cull_back;
uniform float lens_scale=1.;
varying vec2 p;
void vertex(){
 p=VERTEX.xy-vec2(0.,.068);
 vec4 q=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(VERTEX,1.);
 q.xy*=lens_scale;q.z=mix(q.z,q.w,.97);
 POSITION=q;
}
void fragment(){
 float d=length(p);
 float ret=1.-smoothstep(.00083,.00148,d);
 ret+=.58*(1.-smoothstep(.00029,.00071,abs(d-.005)))*smoothstep(.002,.003,abs(p.x));
 float glint=smoothstep(.013,.031,d);
 ALBEDO=mix(vec3(.19,.084,.057)+glint*vec3(.31,.17,.073),vec3(4.,.042,.002),ret);
 ALPHA=clamp(.115+glint*.29+ret,.0,1.);
}
