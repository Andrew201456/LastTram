shader_type spatial;
#include "res://fx/grain.gdshaderinc"
uniform bool carried=false;
uniform bool infected=false;
uniform sampler2D cloth:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D cloth_n:repeat_enable,filter_linear_mipmap;
uniform sampler2D cloth_p:repeat_enable,filter_linear_mipmap;
uniform sampler2D wear:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D wear_n:repeat_enable,filter_linear_mipmap;
uniform sampler2D wear_p:repeat_enable,filter_linear_mipmap;
varying vec3 loc;
varying vec3 norm;
void vertex(){
 loc=VERTEX;norm=NORMAL;
 vec4 q=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(VERTEX,1.);
 if(carried)q.z=mix(q.z,q.w,.973);
 POSITION=q;
}
void fragment(){
 vec2 p=UV*.58;
 if(carried){
  vec3 n=abs(norm);
  p=(n.x>.7?loc.zy:(n.y>.7?loc.xz:loc.xy))*5.7;
 }
 float kind=COLOR.a;
 vec3 c=COLOR.rgb*COLOR.rgb*(carried?1.01:.95);
 vec3 shine=vec3(0.);
 float rough=.6;
 float metal=.0;
 vec2 bumps=vec2(.5);
 if(kind<.32){
  shine=c*(kind<.15?4.:1.);
 }else if(kind>.84 || (carried && kind<.66)){
  vec3 surface=texture(wear,p).rgb;
  vec3 arm=texture(wear_p,p).rgb;
  bumps=texture(wear_n,p).rg;
  metal=kind>.84?.69:.29;
  float edge=smoothstep(.78,.93,grit(p*vec2(4.,184.))*.65+arm.g*.35);
  float etch=grit(p*vec2(240.,24.));
  float wearline=smoothstep(.81,.95,grit(p*vec2(29.,320.))*.65+grit(p*16.)*.35);
  c=c*(.37+surface.r*1.91+.64*etch)+vec3(.17)*edge+vec3(.139)*wearline;
  c+=vec3(.015,.018,.02)*pow(1.-max(0.,dot(NORMAL,VIEW)),3.);
  rough=.19+.36*arm.y;
  AO=arm.x;
 }else{
  vec3 denim=texture(cloth,p).rgb;
  vec3 arm=texture(cloth_p,p).rgb;
  bumps=texture(cloth_n,p).rg;
  c*=.5+denim.g*2.4;
  if(carried){
   float camo=fnoise(p*2.1);
   c*=mix(vec3(.38,.39,.33),vec3(1.16,1.04,.82),smoothstep(.42,.54,camo));
  }
  if(infected){
   float gore=smoothstep(.57,.74,.54*grit(p*6.)+.28*grit(p*29.)+.18*grit(p*85.));
   c=mix(c,vec3(.076,.005,.003),gore*.92);
   rough=.36+.39*arm.g-gore*.19;
  }else rough=.22+.58*arm.g;
  AO=arm.x;
 }
 NORMAL=normalize(NORMAL+vec3(bumps-.5,0.)*.95);
 ALBEDO=OUTPUT_IS_SRGB?sqrt(c):c;
 METALLIC=metal;
 ROUGHNESS=rough;
 EMISSION=OUTPUT_IS_SRGB?sqrt(shine):shine;
}
