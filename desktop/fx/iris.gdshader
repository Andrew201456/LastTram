shader_type spatial;
render_mode cull_disabled;
#include "res://fx/grain.gdshaderinc"
uniform float gaze;
uniform float blink;
uniform float milky;
uniform float faded;
varying vec3 p;
void vertex(){
 p=VERTEX;
 VERTEX.y=mix(VERTEX.y,1.59,blink*.985);
}
void fragment(){
 vec2 d=vec2(abs(p.x)-.646,p.y-1.59);
 d.x+=sign(p.x)*gaze*.028;
 d.y-=faded*.071;
 float r=length(d);
 float angle=atan(d.y,d.x);
 float rad=grit(vec2(angle*29.,r*23.));
 vec3 iris=mix(vec3(.008,.006,.003),vec3(.091,.077,.054)*(.46+rad),smoothstep(.028,.039,r));
 iris*=1.-.6*smoothstep(.062,.089,r);
 float veins=1.-smoothstep(.0,.046,abs(grit(vec2(d.x*7.,d.y*43.))-.5));
 vec3 eye=mix(iris,vec3(.244,.179,.124)*(1.-veins*.63),smoothstep(.086,.098,r));
 eye=mix(eye,vec3(.192,.212,.191),milky*(.42+.26*sign(p.x))+.12*faded);
 ALBEDO=eye*(1.-smoothstep(.08,.27,abs(d.x))*.87);
 ROUGHNESS=.21+.16*faded;
 SPECULAR=.56;
}
