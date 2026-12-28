shader_type spatial;
render_mode cull_disabled;
#include "res://fx/grain.gdshaderinc"
uniform bool bone;
varying vec3 obj;
void vertex(){
 obj=VERTEX;
 if (!bone) VERTEX*=1.+.27*sin(VERTEX.y*451.+VERTEX.x*273.)*cos(VERTEX.z*382.);
}
void fragment(){
 float stain=fnoise(obj.xy*141.+obj.z*76.);
 ALBEDO=mix(vec3(.184,.006,.003),bone?vec3(.76,.56,.34):vec3(.44,.102,.111),smoothstep(.16,.64,stain));
 EMISSION=ALBEDO*(bone?.26:.17);
 ROUGHNESS=.24;
 SPECULAR=.68;
}
