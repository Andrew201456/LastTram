shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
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
	vec3 core=mix(vec3(1.,.165,.018),vec3(1.,.72,.27),inner*inner);
	ALBEDO=core*mix(.86,2.1,inner);
	ALPHA=feather*(1.-d)*edge*.78;
}
