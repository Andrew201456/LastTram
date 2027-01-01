shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
#include "res://fx/grain.gdshaderinc"
uniform float shift=0.;
uniform float draft=.3;
uniform bool smoke=false;
void vertex(){
 vec3 right=normalize(cross(vec3(0.,1.,0.),INV_VIEW_MATRIX[2].xyz));
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(right,0.),vec4(0.,1.,0.,0.),vec4(cross(right,vec3(0.,1.,0.)),0.),MODEL_MATRIX[3]);
}
void fragment(){
 float t=TIME+shift;
 float h=1.-UV.y;
 vec2 x=vec2((UV.x-.5)*2.,h);
 if(smoke){
  x.x-=(.32+draft*.73)*h+.105*h*sin(6.4*h-t*.86);
  float w=fnoise(x*vec2(2.7,4.6)-vec2(t*.06,t*.32));
  float a=(1.-smoothstep(.26,1.,abs(x.x)+.43*(1.-w)))*(1.-smoothstep(.73,1.,abs(2.*UV.x-1.)))*smoothstep(0.,.1,h)*(1.-smoothstep(.43,1.,h));
  ALBEDO=mix(vec3(.32,.107,.026),vec3(.047,.051,.056),smoothstep(.0,.31,h))*(.6+w);
  ALPHA=a*smoothstep(.22,.62,w)*.78;
 }else{
  x.x-=(draft-.27)*h+.063*sin(t*4.1-9.*h)*h;
  vec2 p=x*vec2(2.7,2.)-vec2(.38,1.73)*t;
  float w=fnoise(p+vec2(2.*fnoise(p*.67),0.));
  float detail=fnoise(p*2.9+vec2(w*1.93,-t*.47));
  float d=abs(x.x-h*.31+(w-.5)*.77+(detail-.5)*.26)*.82+h*.88+.15;
  d+=(.5-detail)*(.43+h*.34);
  float hot=clamp(w*1.32+.296-d,.0,1.);
  vec3 c=mix(vec3(1.,.026,.001),vec3(1.,.245,.016),smoothstep(.08,.38,hot));
  c=mix(c,vec3(1.,.81,.36),smoothstep(.37,.73,hot));
  float veil=(1.-smoothstep(.14,.97,abs(x.x)))*(1.-smoothstep(.08,.75,h));
  ALBEDO=c*(1.19+hot*3.95)+vec3(.245,.046,.006)*veil;
  ALPHA=(.88*smoothstep(.0,.275,hot)+.12*veil)*smoothstep(0.,.105,h)*(1.-smoothstep(.71,1.,h))*(1.-smoothstep(.74,.99,abs(2.*UV.x-1.)));
 }
}
