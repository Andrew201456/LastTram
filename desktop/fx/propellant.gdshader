shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
#include "res://fx/grain.gdshaderinc"
void vertex(){
 float s=length(MODEL_MATRIX[0].xyz);
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz,0.),vec4(INV_VIEW_MATRIX[1].xyz,0.),vec4(INV_VIEW_MATRIX[2].xyz,0.),MODEL_MATRIX[3]);
 VERTEX.xy*=s*(.28+1.6*INSTANCE_CUSTOM.y);
}
void fragment(){
 vec2 p=UV-.5;
 float w=fnoise(p*5.+vec2(.4,TIME*.91));
 ALBEDO=vec3(.39,.402,.43)*(.65+.5*w);
 ALPHA=(1.-smoothstep(.06,.48,length(p)+.31*(w-.5)))*COLOR.a*w;
}
