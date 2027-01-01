shader_type spatial;
#include "res://fx/grain.gdshaderinc"
uniform sampler2D wall:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D wall_n:repeat_enable,filter_linear_mipmap;
uniform sampler2D wall_p:repeat_enable,filter_linear_mipmap;
uniform sampler2D brick:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D brick_n:repeat_enable,filter_linear_mipmap;
uniform sampler2D brick_p:repeat_enable,filter_linear_mipmap;
uniform sampler2D wear:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D wear_n:repeat_enable,filter_linear_mipmap;
uniform sampler2D wear_p:repeat_enable,filter_linear_mipmap;
uniform sampler2D wood:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D wood_n:repeat_enable,filter_linear_mipmap;
uniform sampler2D wood_p:repeat_enable,filter_linear_mipmap;
uniform sampler2D curb_diff:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D curb_nor_gl:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D curb_height:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D curb_arm:repeat_enable,filter_linear_mipmap_anisotropic;
uniform float moisture=.73;
varying vec3 w;
void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
 vec3 a=abs(n);
 bool vertical_edge=a.x>.70;
 bool horizontal_edge=a.y>.70;
 vec2 p=vertical_edge?w.zy:(horizontal_edge?w.xz:w.xy);
 p.y=-p.y;
 float kind=COLOR.a;
 vec3 c=COLOR.rgb*COLOR.rgb;
 float pattern=grit(.72*p);
 float rough=.64;
 vec3 shine=vec3(0.);
 float metal=.02;
 vec3 orm=vec3(1.,.6,0.);
 vec2 bump=vec2(.5);
 if(kind<.32){
  shine=c*(kind<.15?3.6:.83);
  rough=.28;
 }else if(kind<.48){
  float drips=grit(p*vec2(98.,2.8));
  vec2 stream=p*vec2(34.,1.61);
  stream.x+=.12*sin(stream.y*2.+stream.x*.36);
  float beads=smoothstep(.59,.87,grit(stream-vec2(0.,TIME*.82)));
  drips=mix(drips,beads,moisture*.49);
  rough=.14+.25*drips;
  metal=.42;
  c+=vec3(.023,.037,.062)*pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
  c*=.53+.67*drips;
  bump=vec2(.5+.096*(drips-.5),.5);
 }else if(kind>.84){
  vec2 uv=p*.53;
  vec3 patina=texture(wear,uv).rgb;
  orm=texture(wear_p,uv).rgb;
  bump=texture(wear_n,uv).xy;
  float oxidation=smoothstep(.42,.82,pattern)*.6;
  c=mix(c*(.56+patina.r*1.6),patina,oxidation);
  metal=.8-oxidation;
  rough=.16+.43*orm.y;
 }else if(kind>.75){
  vec2 uv=p.yx*.66;
  c=texture(wood,uv).rgb*vec3(.92,.67,.53);
  orm=texture(wood_p,uv).rgb;
  bump=texture(wood_n,uv).rg;
  rough=orm.g*.76;
 }else if(horizontal_edge && w.y<.115 && abs(w.x)>8.78){
  vec2 uv=p*.34;
  c=texture(curb_diff,uv).rgb*(.45+.32*grit(p*.65));
  orm=texture(curb_arm,uv).rgb;
  bump=texture(curb_nor_gl,uv).rg;
  float water=smoothstep(.22,.58,.67*pattern+.36*(1.-texture(curb_height,uv).r));
  rough=mix(.14+.55*orm.g,.101,water);
 }else{
  vec2 uv=p*.24;
  vec2 uv2=p*.32+vec2(.13,.41);
  float chip=smoothstep(.51,.64,pattern*.67+.23*grit(p*5.)+.10*grit(p*33.)-.045);
  float soot=smoothstep(.42,.81,pattern*.74+.26*grit(p*vec2(10.,.79)));
  if(kind>.66)chip=1.;
  vec3 plaster=texture(wall,uv).rgb;
  vec3 paint=c*(.48+plaster*1.57);
  c=mix(paint,texture(brick,uv2).rgb*.8,chip);
  c*=1.-.74*soot;
  c*=.52+.48*smoothstep(.0,1.56,w.y);
  orm=mix(texture(wall_p,uv).rgb,texture(brick_p,uv2).rgb,chip);
  bump=mix(texture(wall_n,uv).rg,texture(brick_n,uv2).rg,chip);
  rough=.15+.65*orm.g-.13*pattern;
 }
 float splash_zone=1.-smoothstep(.07,1.24,w.y);
 float runoff=grit(p*vec2(8.7,.265)+pattern*.61);
 float rain=moisture*clamp(.24+splash_zone*.47+.6*smoothstep(.46,.79,runoff)+.46*max(n.y,0.),0.,1.);
 if(kind>.48){
  float flake=smoothstep(.48,.84,runoff)*smoothstep(.3,.72,1.-orm.r+.4*pattern);
  if(metal>.36){
   c=mix(c,vec3(.158,.058,.021),flake*.53);
   metal*=1.-.72*flake;
   rough+=.21*flake;
  }
  c*=1.-rain*(.24-.13*metal);
  rough=mix(rough,max(.145,rough*.63),rain);
 }
 vec2 tilt=(bump*2.-1.)*.64;
 vec3 axis=vertical_edge?vec3(0.,tilt.y,tilt.x):(horizontal_edge?vec3(tilt.x,0.,tilt.y):vec3(tilt,0.));
 NORMAL=normalize(mat3(VIEW_MATRIX)*normalize(n+axis));
 ALBEDO=OUTPUT_IS_SRGB?sqrt(c):c;
 METALLIC=metal;
 AO=orm.r;
 ROUGHNESS=clamp(rough,.115,.96);
 EMISSION=OUTPUT_IS_SRGB?sqrt(shine):shine;
}
