shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform bool hot=false;
void vertex(){
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz*length(MODEL_MATRIX[0].xyz),0.0),vec4(INV_VIEW_MATRIX[1].xyz*length(MODEL_MATRIX[1].xyz),0.0),INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
 vec2 d=UV*2.-1.;
 float r=dot(d,d);
 ALBEDO=hot?vec3(2.42,.405,.036)*(.85+.15*COLOR.r):COLOR.rgb;
 ALPHA=COLOR.a*(1.-smoothstep(.0,.97,r));
}
