shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://fx/grain.gdshaderinc"
varying vec3 local;
uniform float burst;
void vertex(){local=VERTEX;}
void fragment(){
	float d=clamp(-local.z*5.,0.,1.);
	float flame=fnoise(local.xy*95.+vec2(local.z*44.,burst));
	float inner=1.-smoothstep(.0,.046,length(local.xy)+d*.018);
	float feather=pow(max(0.,dot(NORMAL,VIEW)),.86);
	float edge=smoothstep(.14,.66,flame+.25*inner-.18*d);
	float rays=pow(abs(cos(atan(local.y,local.x+.00001)*3.5+burst)),6.);
	edge=mix(edge,1.,inner*.47+rays*.18);
	vec3 core=mix(vec3(1.,.165,.018),vec3(1.,.86,.51),inner*inner);
	ALBEDO=core*mix(.95,2.7,inner);
	ALPHA=feather*(1.-d)*edge*.86;
	if(COLOR.a>.9){
		vec2 p=UV*2.-1.;
		float r=length(p);
		float angle=atan(p.y,p.x+.00001);
		float jet=pow(.5+.5*cos(angle*5.+burst+1.1*flame),6.);
		float radius=.22+.1*flame+.38*jet;
		float hot=1.-smoothstep(.0,radius,r);
		float halo=1.-smoothstep(.0,.97,r);
		ALBEDO=mix(vec3(1.,.21,.012),vec3(3.2,2.38,.94),hot);
		ALPHA=clamp(.42*halo*halo+hot,.0,1.);
	}
}
