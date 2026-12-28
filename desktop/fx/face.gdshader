shader_type spatial;
#include "res://fx/grain.gdshaderinc"
uniform sampler2D skin:source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D relief:hint_normal,filter_linear_mipmap_anisotropic;
uniform sampler2D oil:filter_linear_mipmap;
uniform float morph;
uniform vec2 injury=vec2(4.);
uniform float jaw;
uniform float blink;
uniform float tense;
uniform float gaze;
uniform float stage;
uniform float dead;
varying vec3 local;
void vertex(){
 local=VERTEX;
 float x=abs(local.x);
 float front=smoothstep(.85,1.74,local.z);
 float lip=(1.-smoothstep(.255,.471,local.y))*smoothstep(-1.1,-.28,local.y)*front;
 vec2 socket=(vec2(x,local.y)-vec2(.65,1.58))*vec2(2.5,4.);
 float orbit=exp(-dot(socket,socket));
 float jawside=sin(morph*23.4);
 VERTEX.x*=1.+jawside*.038-.137*stage*exp(-pow(abs(local.y-.68)*2.,2.));
 VERTEX.z-=orbit*.032+lip*jaw*.17;
 VERTEX.y-=lip*(.06+jaw*.40);
 VERTEX.x+=lip*.049*jawside*jaw;
 float brow=exp(-abs(local.y-1.94)*9.)*front;
 VERTEX.y-=brow*.097*tense;
 VERTEX.z+=.076*brow*tense;
 VERTEX.y+=.078*tense*front*exp(-abs(local.y-.59)*6.)*x;
 VERTEX.z-=.118*stage*front*exp(-abs(local.y-.94)*4.)*x;
 if(local.y< -1.02){ VERTEX.y=max(VERTEX.y,-1.47); VERTEX.z*=smoothstep(-2.2,-1.02,local.y); VERTEX.x*=smoothstep(-2.4,-1.02,local.y); }
}
void fragment(){
 vec2 uv=UV;
 vec3 tint=texture(skin,uv).rgb;
 float luma=dot(tint,vec3(.31,.59,.1));
 float n=fnoise(uv*43.+morph);
 float m=grit(uv*479.);
 float vein=1.-smoothstep(.0,.019,abs(grit(uv*138.+grit(uv*53.))-.5));
 float side=sign(local.x);
 vec2 eye=(vec2(abs(local.x),local.y)-vec2(.646,1.59));
 eye.y-=eye.x*.052;
 float d=length(eye*vec2(1.7,2.6))+n*.18;
 float front=smoothstep(.72,1.75,local.z);
 vec2 mouth=vec2(local.x*2.31,(local.y-.368)*mix(13.,6.9,jaw));
 float bruise=(1.-smoothstep(.21,1.34,d))*front;
 float rot=smoothstep(.51,.76,n*.66+m*.17+.28*grit(uv*19.+morph))*stage;
 float smear=front*(1.-smoothstep(.61,1.83,length(vec2(local.x*1.57,(local.y-.29)*2.46))+.64*n));
 float gore=clamp(.81*rot+smear+.25*bruise,0.,1.);
 gore=max(gore,front*(1.-smoothstep(.013,.063,distance(local.xy*vec2(.058,.052),injury)+n*.023)));
 vec3 flesh=mix(tint,vec3(luma)*vec3(.97,.985,.81),.53+.39*stage);
 flesh*=.61+.56*m;
 flesh=mix(flesh,vec3(.035,.013,.012),stage*(.35*vein+.46*smoothstep(.59,.83,n)));
 float hairline=2.76+.22*grit(local.xy*5.)+.13*cos(local.x*3.)-.56*abs(local.x)-.27*(1.-front);
 if(morph<.5 || abs(morph-4.)<1.1)flesh*=1.-smoothstep(hairline,hairline+.17,local.y)*.87;
 flesh=mix(flesh,vec3(.096,.008,.004)*(.13+.79*m),gore);
 flesh*=1.-bruise*.89;
 float hole=front*(1.-smoothstep(.78,1.03,length(mouth)+.21*n));
 flesh=mix(flesh,vec3(.005,.0004,.0002),hole);
 float width=eye.x/.261;
 float aperture=(1.-width*width)*(.088+.011*side)*(1.-.94*blink)*(1.-.29*tense);
 float white=(1.-smoothstep(aperture-.016,aperture+.008,abs(eye.y+.015*blink)+.008*n))*front;
 float pupil=length(eye-vec2(.021*gaze*side+.01*side,.019+.058*dead));
 vec3 iris=mix(vec3(.009,.007,.004),vec3(.064,.061,.041),smoothstep(.031,.041,pupil));
 iris=mix(iris,vec3(.245,.202,.152)*(1.-.54*vein),smoothstep(.083,.098,pupil));
 iris=mix(iris,vec3(.205,.223,.181),(.25+.22*side)*stage+.14*dead);
 flesh=mix(flesh,iris*(.58+.42*m),white);
 ALBEDO=flesh;
 NORMAL_MAP=texture(relief,uv).rgb;
 NORMAL_MAP_DEPTH=1.21-white*.89;
 ROUGHNESS=clamp(.73-texture(oil,uv).r*.29-.23*gore-.46*white,.18,.81);
 SPECULAR=.33+.22*white;
 #if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
 SSS_STRENGTH=.078*(1.-gore);
 #endif
}
