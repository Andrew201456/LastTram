shader_type spatial;
render_mode depth_draw_never,cull_disabled;
#include "res://fx/grain.gdshaderinc"
uniform float offset;
uniform bool organic;
uniform float opacity=1.;
void fragment(){
 vec2 p=UV*2.-1.;
 float r=length(p);
 float a=atan(p.y,p.x);
 float k=grit(UV*16.+offset);
 float cuts=pow(max(0.,cos(9.*a+offset+2.*k)),11.);
 float d=r+k*.14-.22*cuts;
 if(organic){
  float trail=smoothstep(.69,.94,grit(UV*37.+offset));
  ALPHA=max((1.-smoothstep(.21,.56,d+.25*grit(p*6.))),trail*(1.-smoothstep(.58,.86,d)))*.88;
  ALBEDO=vec3(.12,.008,.003)*(.62+k);ROUGHNESS=.21;
 }else{
  ALPHA=1.-smoothstep(.51,.68,d);
  ALBEDO=mix(vec3(.012,.009,.007),vec3(.36,.325,.28)*k,smoothstep(.21,.44,d));ROUGHNESS=.82;
 }
 ALPHA*=opacity;
}
