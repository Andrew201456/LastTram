shader_type spatial;
render_mode cull_disabled;
#include "res://fx/grain.gdshaderinc"
uniform sampler2D cloth:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D cloth_n:repeat_enable,filter_linear_mipmap;
uniform sampler2D cloth_p:repeat_enable,filter_linear_mipmap;
uniform sampler2D skin:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D relief:hint_normal,repeat_enable,filter_linear_mipmap;
uniform vec3 jacket:source_color;
uniform vec3 denim:source_color;
uniform vec3 tone:source_color;
uniform float morph;
uniform float stage;
uniform vec4 trauma0;
uniform vec4 trauma1;
uniform vec4 trauma2;
uniform vec4 trauma3;
varying vec3 bindpos;
void vertex(){ bindpos=VERTEX; }
float wound(vec4 hit){return hit.w>0.?1.-smoothstep(.018,hit.w,distance(hit.xyz,bindpos)):0.;}
void fragment(){
 vec2 uv=UV;
 float kind=floor(COLOR.r*8.+.5);
 float bump=COLOR.g;
 float grain=grit(uv*750.);
 float speck=fnoise(uv*73.+morph*11.);
 float stain=fnoise(uv*14.+morph)+.34*speck;
 float split=abs(grit(uv*66.+grit(uv*15.))-.5);
 float veins=.95-smoothstep(.002,.021,split);
 float pit=clamp(smoothstep(.66,.93,stain+.17*grain)*stage+.84*bump,0.,1.);
 pit=max(pit,clamp((wound(trauma0)+wound(trauma1)+wound(trauma2)+wound(trauma3))*(1.12+grain),0.,1.));
 float wet=smoothstep(.69,.94,pit+.17*speck);
 vec3 c;
 vec2 relief_xy;
 float rough;
 if(kind<.5){
  vec3 pore=texture(skin,fract(uv*6.)*.047+vec2(.52,.61)).rgb;
  c=tone*(.43+.75*speck+.22*grain+.21*pore.g);
  c=mix(c,c*vec3(.39,.46,.51),.58*stage*veins+.18*stage);
  c=mix(c,vec3(.087,.033,.02)*(.48+grain),smoothstep(.48,.83,stain)*stage*.57);
  rough=.68+.13*grain;
  relief_xy=texture(relief,uv*4.).rg-.5;
  #if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
  SSS_STRENGTH=.075*(1.-pit);
  #endif
 }else{
  c=kind<1.5?jacket:(kind<2.5?denim:(kind>4.5?vec3(.28,.155,.05):vec3(.039,.032,.029)));
  vec2 tex=uv*7.;
  c*=.47+texture(cloth,tex).r*2.9+.38*grain;
  c*=.54+.7*speck;
  rough=.56+texture(cloth_p,tex).g*.29;
  relief_xy=texture(cloth_n,tex).rg-.5;
  wet*=.48;pit*=.78;
 }
 c=mix(c,mix(vec3(.045,.009,.006),vec3(.22,.009,.006),wet)*(.18+1.06*grain),pit);
 ALBEDO=c;
 ROUGHNESS=clamp(rough-.32*wet,.21,.92);
 NORMAL=normalize((FRONT_FACING?NORMAL:-NORMAL)+vec3(relief_xy*.62+vec2(grain-.5,speck-.5)*(.12+pit*.49),0.));
 SPECULAR=.31+.23*wet;
}
