shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
#include "res://fx/grain.gdshaderinc"
uniform float age=0.;
uniform float phase=0.;
uniform bool flash=false;
uniform bool blood=false;
void vertex(){
 vec3 right=normalize(cross(vec3(0.,1.,0.),INV_VIEW_MATRIX[2].xyz));
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(right,0.),vec4(0.,1.,0.,0.),vec4(cross(right,vec3(0.,1.,0.)),0.),MODEL_MATRIX[3]);
 VERTEX.xy*=.16+1.23*sqrt(age);
}
void fragment(){
 vec2 p=UV*2.-1.;
 float v=fnoise((p+vec2(phase,age*1.35))*3.8);
 float q=length(p)+.62*(v-.5);
 float glow=flash?(1.-smoothstep(.0,.48,age))*(1.-smoothstep(.14,.81,q)):0.;
 vec3 soot=blood?vec3(.18,.008,.003):mix(vec3(.029,.031,.033),vec3(.37,.32,.28),v);
 ALBEDO=mix(soot,mix(vec3(3.2,.25,.004),vec3(9.,6.1,1.3),smoothstep(.16,.88,glow)),smoothstep(.02,.31,glow));
 ALPHA=(1.-smoothstep(.18,.96,q))*(1.-smoothstep(.18,1.,age))*(.35+v);
}
