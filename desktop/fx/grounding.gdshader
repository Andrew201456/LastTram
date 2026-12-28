shader_type spatial;
render_mode unshaded,shadows_disabled,depth_draw_never;
void fragment(){
 vec2 d=(UV-.5)*2.;
 ALBEDO=vec3(.008,.011,.014);
 ALPHA=.54*pow(1.-smoothstep(.06,.98,length(d)),1.6);
}
