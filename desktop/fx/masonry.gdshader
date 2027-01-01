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
 float contact=1.;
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
  float recess=smoothstep(.005,.15,min(UV.x,1.-UV.x))*smoothstep(.003,.084,min(UV.y,1.-UV.y));
  // Offset of the shaded interior through recessed window glass.
  vec3 ray=mat3(INV_VIEW_MATRIX)*VIEW;
  vec2 pane=UV+.091*vec2(vertical_edge?ray.z:ray.x,-ray.y)/max(.37,abs(dot(n,ray)));
  float bands=1.-smoothstep(.26,.39,abs(fract(pane.y*12.3)-.5));
  float blind=bands*(1.-smoothstep(.36,.43,pane.y))*(1.-smoothstep(.018,.087,fwidth(pane.y)));
  c*=.53+.47*recess;
  c+=recess*blind*vec3(.028,.023,.015);
  rough=.135+.18*drips+.13*(1.-recess);
  metal=.265;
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
  rough=.225+.44*orm.y;
  if(horizontal_edge && w.y<.046){
   float dist=abs(abs(abs(w.x)-1.71)-.76);
   float polish=(1.-smoothstep(.009,.041,dist))*(.48+.38*grit(w.xz*vec2(85.,.73)));
   c=mix(c,vec3(.272,.265,.253),polish);
   metal=mix(metal,.89,polish);
   rough=mix(rough,.239,polish);
   bump=mix(bump,vec2(.5),polish*.81);
  }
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
  float story=mod(w.y-4.14,3.26);
  float line=smoothstep(.08,.51,story)*(1.-smoothstep(.51,.62,story));
  float seam=grit(p*vec2(8.7,.45))*.69+grit(p*vec2(44.,1.9))*.31;
  float streak=smoothstep(.45,.79,seam)*line*step(4.,w.y)*(1.-a.y);
  float shelter=(1.-smoothstep(.0,.54,3.18-w.y))*step(.15,w.y)*step(w.y,3.27);
  contact=1.-.42*streak-.22*shelter;
  c*=contact*(1.-.69*soot);
  c=mix(c,c*vec3(.49,.57,.39),streak);
  c*=.52+.48*smoothstep(.0,1.56,w.y);
  orm=mix(texture(wall_p,uv).rgb,texture(brick_p,uv2).rgb,chip);
  bump=mix(texture(wall_n,uv).rg,texture(brick_n,uv2).rg,chip);
  rough=.15+.65*orm.g-.13*pattern;
 }
 if(w.y<.027 && horizontal_edge && kind>.48 && kind<.75){
  float fade=smoothstep(.46,.79,grit(w.xz*13.)*.61+grit(w.xz*33.)*.39);
  c=mix(COLOR.rgb*COLOR.rgb*.64,vec3(.043,.047,.049),fade);
  rough=.48+.31*fade;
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
  rough=mix(rough,max(.195,rough*.78),rain);
 }
 vec2 tilt=(bump*2.-1.)*.64;
 vec3 axis=vertical_edge?vec3(0.,tilt.y,tilt.x):(horizontal_edge?vec3(tilt.x,0.,tilt.y):vec3(tilt,0.));
 NORMAL=normalize(mat3(VIEW_MATRIX)*normalize(n+axis));
 ALBEDO=OUTPUT_IS_SRGB?sqrt(c):c;
 METALLIC=metal;
 SPECULAR=metal>.55?.414:(kind<.48?.38:.255);
 AO=orm.r*contact;
 float footprint=clamp(dot(fwidth(axis),fwidth(axis)),0.,.16);
 rough=sqrt(rough*rough+footprint*.57+.032*smoothstep(12.,38.,length(VERTEX)));
 ROUGHNESS=clamp(rough,.115,.96);
 EMISSION=OUTPUT_IS_SRGB?sqrt(shine):shine;
}
