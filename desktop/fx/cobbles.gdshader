shader_type spatial;
#include "res://fx/grain.gdshaderinc"
uniform sampler2D diffuse:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D relief:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D orm:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D damage:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D shattered:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D tarmac_diff:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D tarmac_nor_gl:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D tarmac_height:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D tarmac_arm:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D road_height:repeat_disable,filter_linear_mipmap;
uniform sampler2D reflection:repeat_disable,filter_linear;
uniform mat4 reflected_camera;
uniform bool reflecting=false;
uniform bool detailed=false;
uniform float moisture=.73;
uniform float rain_rate=.81;
vec2 ripple(vec2 p,float t){
 vec2 cell=floor(p);
 float seed=hash2(cell);
 float phase=fract(t+seed*9.);
 vec2 r=fract(p)-.5+(vec2(seed,hash2(cell+8.))-.5)*.24;
 float rad=length(r);
 float delta=rad-.36*phase;
 float amplitude=(1.-phase)*smoothstep(.0,.11,phase)*(1.-smoothstep(.012,.068,abs(delta)));
 return r/max(.003,rad)*amplitude*cos(96.*delta)*smoothstep(.0,.18,rain_rate-seed);
}
varying vec3 position;
float bed(vec2 p){
 return textureLod(road_height,(p+vec2(47.,87.5))/vec2(94.,117.),0.).r;
}
void vertex(){
 position=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float h=bed(position.xz);
 // Water settles on a common plane. Limit relief under track caps and paint.
 float lift=clamp((h-.46)*.061,-.002,.013);
 VERTEX.y=lift*(.38+.62*smoothstep(2.6,3.8,abs(position.x)));
 position.y+=VERTEX.y;
}
void fragment(){
 vec2 p=position.xz;
 vec3 eye=CAMERA_POSITION_WORLD-position;
 float view_dist=length(eye);
 float near_detail=1.-smoothstep(4.,13.,view_dist);
 float far_filter=smoothstep(6.,36.,view_dist);
 float height=bed(p);
 vec2 grad=vec2(bed(p+vec2(.125,0.))-bed(p-vec2(.125,0.)),bed(p+vec2(0.,.125))-bed(p-vec2(0.,.125)))*.244;
 vec2 uv=p/3.18;
 float turn=smoothstep(.435,.56,fnoise(p*.27+3.4));
 vec2 alt=vec2(uv.y,-uv.x)*1.21;
 vec3 packed=texture(orm,uv).rgb;
 float breaks=fnoise(.41*p+63.)+.115*grit(p*16.);
 float broken=smoothstep(.64,.74,breaks);
 vec2 rubble_uv=p*.37;
 vec3 base=mix(texture(diffuse,uv).rgb,texture(diffuse,alt).rgb,turn);
 packed=mix(packed,texture(orm,alt).rgb,turn);
 vec3 stone=mix(base,texture(damage,rubble_uv).rgb,broken);
 vec2 rt=texture(relief,alt).rg;
 vec2 shape=mix(mix(texture(relief,uv).rg,vec2(1.-rt.g,rt.r),turn),texture(shattered,rubble_uv).rg,broken)*2.-1.;
 vec2 auv=p*.358;
 float grain=texture(tarmac_height,auv).r;
 if(detailed && near_detail>0.){
  vec2 slope_view=eye.xz/max(abs(eye.y),.28*length(eye));
  vec2 step_uv=slope_view*.00155*near_detail;
  float layer=.0;
  vec2 displaced=auv-step_uv*2.;
  for(int i=0;i<5;i++){
   float road=1.-textureLod(tarmac_height,displaced,0.).r;
   if(layer>=road)break;
   displaced+=step_uv;
   layer+=.2;
  }
  auv=displaced;
 }
 float lane=smoothstep(2.84,3.22,abs(p.x)+.62*(breaks-.51)+.39*(grain-.43));
 float tarmac=max(lane,smoothstep(.658,.79,breaks*.82+grain*.27))*(1.-.81*broken);
 float tread=abs(abs(abs(p.x)-5.9)-.83);
 float tyre=1.-smoothstep(.068,.206,tread+grit(vec2(p.x*11.,p.y*.41))*.1);
 vec3 asphalt=texture(tarmac_diff,auv).rgb*(.64+.47*grit(.77*p))*(1.-.35*tyre);
 stone=mix(stone,asphalt,tarmac);
 shape=mix(shape,texture(tarmac_nor_gl,auv).rg*2.-1.,tarmac);
 packed=mix(packed,texture(tarmac_arm,auv).rgb,tarmac);
 float pool=(1.-smoothstep(.415,.488,height+.085*(.81-moisture)+.068*(grit(p*6.)-.5)+.058*(packed.r-.9)))*(1.-.77*broken);
 pool=max(pool,smoothstep(8.13,8.91,abs(p.x))*(1.-smoothstep(8.96,9.23,abs(p.x)))*.9);
 float tracks=1.-smoothstep(.056,.2,abs(abs(p.x)-1.65));
 vec2 waves=vec2(0.);
 if(pool>.015 && near_detail>0.) {
  waves=ripple(p*2.13,TIME*1.72);
  if(detailed) waves+=ripple(p.yx*3.49+.3,TIME*2.21).yx*.64;
 }
 // Attenuate subpixel slopes as the projected footprint widens.
 float variance=clamp(dot(fwidth(shape),fwidth(shape)),0.,1.);
 vec2 slope=-shape*mix(.68,.064,pool)*(1.-.55*far_filter);
 slope+=waves*.079*pool*near_detail+vec2(.016,-.015)*(grit(p*18.+TIME*1.35)-.5)*near_detail;
 slope+=vec2(.012,-.015)*(grit(p*vec2(4.,14.)-TIME*.78)-.5)*pool;
 vec3 local_normal=normalize(vec3(slope.x,1.,-slope.y)-vec3(grad.x,0.,grad.y)*(1.-pool));
 NORMAL=normalize(mat3(VIEW_MATRIX)*local_normal);
 ALBEDO=stone*(1.-pool*.39)*(.52+.47*grit(p*.58))*(1.-.22*tracks);
 float damp=clamp(moisture*(.6+.5*grain+.2*tyre),.0,1.);
 float mud=smoothstep(.43,.88,breaks)*smoothstep(.44,.69,grit(p*2.7));
 float glaze=smoothstep(.53,.82,damp+.1*tyre-.14*mud);
 ROUGHNESS=mix(.345+packed.g*.43-.19*damp-.063*glaze,.116+.068*(1.-grain),pool);
 ROUGHNESS=min(.9,sqrt(ROUGHNESS*ROUGHNESS+.074*variance*(1.-pool)+.026*far_filter));
 ALBEDO=mix(ALBEDO,ALBEDO*vec3(.69,.57,.45),.63*mud);
 // The actual rail centrelines are +-1.71m plus or minus .76m.
 float flange=abs(abs(abs(p.x)-1.71)-.76);
 float seam=1.-smoothstep(.086,.181,flange+.04*(grain-.5));
 float residue=1.-smoothstep(.1,.38,flange);
 ALBEDO=mix(ALBEDO,ALBEDO*vec3(.87,.64,.49),residue*(.29+.48*grain));
 ALBEDO*=1.-seam*.53;
 float curb=(1.-smoothstep(.0,.84,abs(abs(p.x)-8.98)))*smoothstep(5.4,6.1,abs(p.y+12.));
 ALBEDO*=1.-.41*curb;
 ALBEDO*=1.-.19*damp;
 SPECULAR=.335+.119*pool;
 AO=packed.r*(1.-.24*(1.-grain)*tarmac)*(1.-seam*.68)*(1.-curb*.52);
 if(reflecting){
  vec4 q=reflected_camera*vec4(position.x,0.,position.z,1.);
  vec2 tc=q.xy/max(q.w,.001)*vec2(.5,-.5)+.5;
  tc+=vec2(slope.x,slope.y)*vec2(.056,.097);
  float edge=min(min(tc.x,1.-tc.x),min(tc.y,1.-tc.y));
  float fresnel=pow(1.-clamp(dot(normalize(eye),local_normal),0.,1.),3.);
  float film=(pool+.082*glaze*(1.-pool))*smoothstep(.002,.046,edge)*(.3+.495*fresnel)*step(.1,q.w);
  vec3 city=texture(reflection,tc).rgb;
  if(detailed && film>.055) {
   vec2 spread=vec2(.00039,.0027+.0049*grain)*(.43+.57*fresnel);
   city=city*.54+.23*(texture(reflection,tc+spread).rgb+texture(reflection,tc-spread).rgb);
  }
  city*=vec3(.96,.982,1.)*(1.-seam*.72);
  ALBEDO*=1.-film*.78;
  SPECULAR*=1.-film*.9;
  EMISSION=city*film;
 }
}
