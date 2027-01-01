shader_type spatial;
render_mode cull_disabled;
#include "res://fx/grain.gdshaderinc"
uniform sampler2D weave:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D weave_n:repeat_enable,filter_linear_mipmap;
uniform sampler2D steel:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D relief:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D leather:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D leather_n:repeat_enable,filter_linear_mipmap;
uniform sampler2D pbr:repeat_enable,filter_linear_mipmap;
uniform bool vehicle=false;
uniform bool armour=false;
uniform bool burned=false;
uniform vec3 tint=vec3(1.);
uniform float lens_scale=1.;
uniform vec3 wrist;
uniform vec3 forearm;
uniform vec3 folds[9];
varying float sleeve_pos;
varying vec3 local;
varying vec3 normal;
void vertex(){
 local=VERTEX; normal=NORMAL;
 float along=clamp(dot(VERTEX-wrist,forearm)/max(dot(forearm,forearm),.001),0.,1.);
 sleeve_pos=along;
 if(dot(forearm,forearm)>.05 && COLOR.a<.405 && COLOR.a>.29){
  float t=clamp((along-.15)*9.41,0.,7.999);
  int i=int(t);
  float mask=1.-smoothstep(.35,.404,COLOR.a);
  vec3 displacement=mix(folds[i],folds[i+1],fract(t));
  float seam=sin(t*8.+dot(VERTEX,vec3(19.,9.,14.)));
  VERTEX+=mask*(displacement+NORMAL*(.005+.0027*seam))*smoothstep(.14,.223,along);
  NORMAL=normalize(NORMAL-normalize(forearm)*dot(NORMAL,folds[i+1]-folds[i])*13.);
 }
 vec4 q=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(VERTEX,1.);
 if(!vehicle){q.xy*=lens_scale;q.z=mix(q.z,q.w,.97);}
 POSITION=q;
}
void fragment(){
 vec3 n=abs(normal);
 vec2 p=n.x>.65?local.zy:(n.y>.65?local.xz:local.xy);
 vec2 uv=p*(vehicle?.76:4.7);
 float k=COLOR.a;
 vec3 c=COLOR.rgb*COLOR.rgb;
 float e=clamp(dot(NORMAL,VIEW),0.,1.);
 float grazing=pow(1.-e,3.);
 vec3 rust=texture(steel,uv).rgb;
 vec3 packed_orm=texture(pbr,uv).rgb;
 vec2 bump=texture(relief,uv).rg-.5;
 float dev=grit(uv*28.);
 float cut=smoothstep(.72,.93,grit(uv*vec2(4.,280.))*.6+.4*dev);
 float dirt=fnoise(uv*2.);
 float wet=smoothstep(.83,.94,grit(uv*92.)+.09*dev);
 float rough=.35;
 float metal=.0;
 if(k<.22){
  EMISSION=c*(vehicle?(burned?.07:.69):1.1);
  rough=.28;
 }else if(vehicle&&k<.32){
  c*=vec3(.32,.45,.53);c+=vec3(.11,.145,.16)*grazing;
  rough=.087+.15*dev;metal=.59;
 }else if(k<.6){
  vec3 fiber=texture(leather,uv*1.9).rgb;
  c*=.53+fiber.r*1.27+.38*dev;
  bump=texture(leather_n,uv*1.9).rg-.5;
  rough=.42+.31*dirt;
  if(!vehicle && k<.408){
   vec2 st=p*3.4;
   float mask=fnoise(st*3.8+vec2(.31,.1));
   float patch=smoothstep(.494,.54,mask)+.46*smoothstep(.51,.55,fnoise(st*7.+8.));
   c*=vec3(.39,.412,.398)+vec3(.53,.482,.4)*patch;
   c*=.55+2.65*texture(weave,st).g;
   c*=.77+.39*grit(st*6.+.9*grit(st*2.));
   c+=.015*pow(grit(st*93.),3.);
   bump=texture(weave_n,st).rg-.5;
   float thread=sin(sleeve_pos*1370.);
   float hem=smoothstep(.33,.9,cos(sleeve_pos*215.-.7));
   c*=vec3(.28,.306,.32)*(.93+.07*thread+.08*hem);
   bump+=vec2(thread*.088,.16*hem);
   rough=.73+.18*dev;
  }
 }else{
  metal=smoothstep(.58,.93,k);
  c*=.55+.72*dev+.57*rust.r;
  c+=vec3(.13)*cut*metal+vec3(.039)*grazing;
  rough=.21+.29*packed_orm.g+.24*(1.-metal);
  if(vehicle&&k>.803&&k<.839){c*=tint;rough=.23+dev*.15;}
 }
 if(armour){
  metal=step(.62,k)*.86;
  rough=mix(.81,.125+.179*packed_orm.g,metal);
  c+=vec3(.081)*grazing*metal;
 }else if(vehicle){
  float grime=(1.-smoothstep(.15,.83,local.y))*.69+.38*dirt;
  float scorch=burned?smoothstep(.08,.72,dirt*.61+abs(local.z)*.18-local.y*.09):.0;
  c=mix(c,vec3(.105,.058,.032)*(.15+rust.r),grime*.61);
  c*=1.-scorch*.87;
  rough+=scorch*.35;
  float flow=smoothstep(.52,.92,grit(p*vec2(84.,4.7)))*(.9-.7*n.y);
  float lacquer=(1.-scorch)*smoothstep(.27,.79,local.y);
  rough=mix(rough,.185+.1*dev,flow*lacquer);
  c*=1.-flow*.21;
  if(k>.803 && k<.839){
   CLEARCOAT=.69*lacquer;
   CLEARCOAT_ROUGHNESS=.22+.24*grime;
   metal*=.47;
  }
  if(k>=.22 && k<.32){
   metal=.17;
   bump*=.086;
   rough=.12+.158*flow+.21*scorch;
  }
 }
 if(!vehicle){
  float fiber=grit(UV*1380.);
  if(k>.41 && k<.49){
   float stitch=sin(UV.x*3900.)*sin(UV.y*4700.+sin(UV.x*890.));
   c=c*(.48+.38*fiber+.19*stitch)+vec3(.004)*grazing;
   rough=.61+.17*dev;
   bump+=(vec2(stitch,fiber-.5))*.21;
  }
  if(k>.56 && k<.67){
   c*=.53+.65*fiber; rough=.64+.18*fiber;
   bump+=vec2(.13*(fiber-.5),.09*(dev-.5));
  }
  if(k>.69){
   float printmask=smoothstep(.35,.68,dirt)*(.5+.5*cos(length(p*vec2(5200.,3700.))+.6*dev));
   rough+=.078*printmask-.108*cut;
   c+=vec3(.011*printmask+.012*fiber);
  }
  wet=smoothstep(.71,.97,wet)*smoothstep(.5,.8,dirt);
 }
 if(!vehicle){
  vec2 spot=fract(p*157.)-.5;
  float drop=(1.-smoothstep(.055,.185,length(spot*vec2(1.,.76))))*smoothstep(.4,.96,grit(floor(p*157.)));
  bump+=spot*drop*1.9;
  rough-=drop*.23;
  c+=drop*.029;
 }
 if(!vehicle && k>.42 && k<.53){
  c*=vec3(.53,.58,.61);
  c+=vec3(.018,.017,.014)*grazing;
 }
 if(!vehicle && k>.68){
  c*=vec3(1.03,1.01,.92);
  c+=vec3(.055,.047,.035)*grazing*(.3+dev);
  rough+=.063;
 }
 c+=wet*.023;
 ALBEDO=OUTPUT_IS_SRGB?sqrt(c):c;
 AO=.44+.56*packed_orm.r;
 METALLIC=metal;
 ROUGHNESS=clamp(rough-wet*.26,.08,.92);
 vec3 axis=n.x>.65?vec3(0.,bump.y,bump.x):(n.y>.65?vec3(bump.x,0.,bump.y):vec3(bump,0.));
 vec3 slope=mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*axis;
 slope-=dot(slope,NORMAL)*NORMAL;
 NORMAL=normalize(NORMAL+slope*(.44+.66*wet));
}
