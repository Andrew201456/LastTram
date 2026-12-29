shader_type spatial;
render_mode cull_disabled;
uniform sampler2D clothes:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D portrait:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D cloth_n:hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D cloth_p:repeat_enable,filter_linear_mipmap;
uniform sampler2D relief:hint_normal,repeat_enable,filter_linear_mipmap;
uniform vec4 trauma0;
uniform vec4 trauma1;
uniform vec4 trauma2;
uniform vec4 trauma3;
uniform vec2 injury=vec2(4.);
uniform float jaw;
uniform float profile;
uniform vec3 jacket:source_color;
#include "res://fx/grain.gdshaderinc"
uniform float blink;
uniform bool fractured=false;
varying vec3 bindpos;
void vertex(){ bindpos=VERTEX; }
float wound(vec4 hit){return hit.w>0.?1.-smoothstep(.018,hit.w,distance(hit.xyz,bindpos)):0.;}
void fragment(){
 vec2 uv=UV;
 float head=smoothstep(.15,.83,COLOR.g);
 float front=COLOR.r;
 float cloth=COLOR.b;
 float eye=COLOR.a;
 vec2 orbital=(vec2(abs(uv.x-.5),uv.y)-vec2(.15,.412))*vec2(11.,33.);
 float lid=(1.-smoothstep(.64,1.18,length(orbital)))*head*front;
 vec2 faceUV=uv;
 faceUV.y-=.036*blink*lid;
 vec3 base=mix(texture(clothes,UV2).rgb,mix(texture(clothes,uv).rgb,texture(portrait,faceUV).rgb,head),front);
 vec2 weave=uv*7.9;
 vec3 arm=texture(cloth_p,weave).rgb;
 vec2 fiber=texture(cloth_n,weave).rg*2.-1.;
 vec2 pores=texture(relief,fract(uv*4.)*.093+vec2(.515,.56)).rg*2.-1.;
 float hit=clamp(wound(trauma0)+wound(trauma1)+wound(trauma2)+wound(trauma3)+head*(1.-smoothstep(.017,.065,length(bindpos.xy-vec2(0.,1.63)-injury))),0.,1.);
 vec3 col=base*mix(1.,.72+.35*arm.r,cloth);
 float seed=profile*.317;
 float rot=fnoise(uv*31.+vec2(seed,-seed));
 float blotch=fnoise(uv*9.+seed+rot*.33);
 if(fractured){float rim=head+.32*rot;if(rim>1.085)discard;if(rim>.67)hit=1.;}
 float crust=smoothstep(.59,.82,blotch*.75+.25*rot);
 float damage=clamp(.17+profile*.13,.12,.87)*crust;
 col*=mix(vec3(1.),jacket*1.35+.17,cloth);
 col*=mix(vec3(.84,.9,.86),vec3(.39,.30,.32),damage);
 col=mix(col,col.r*vec3(.48,.044,.032),damage*(1.-lid)*.9);
 col*=1.-.28*smoothstep(.42,.79,rot)*(1.-head);
 // Offset grime and soaked seams per outfit without repeating on the eyes.
 float scuff=smoothstep(.52,.74,.57*rot+.43*blotch);
 float stain=smoothstep(.47,.67,blotch+.09*rot);
 float seam=grit(uv*vec2(180.,46.)+seed);
 col=mix(col,vec3(dot(col,vec3(.27,.58,.15))),.19);
 col*=mix(vec3(1.),vec3(.45,.31,.25),cloth*scuff);
 col*=1.-.25*stain*seam;
 col=mix(col,vec3(.086,.024,.016),.43*scuff*(1.-cloth)*(1.-lid));
 col+=.048*lid*vec3(.8,.9,1.);
 ALBEDO=mix(col,vec3(.11,.009,.006),hit*.84);
 ROUGHNESS=mix(mix(.49,.26,lid),.48+.34*arm.g-.14*stain,cloth)-hit*.12;
 SPECULAR=.27+.15*lid;
 AO=mix(.98,.65+.35*arm.r,cloth);
 NORMAL_MAP=vec3(.5+.5*mix(pores*.32,fiber*.29,cloth),1.);
}
