shader_type spatial;
render_mode cull_back,depth_draw_never;
varying float fade;
void vertex(){
 float d=length((MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz);
 fade=smoothstep(.72,2.4,d)*(1.-smoothstep(11.,17.,d));
}
void fragment(){
 ALBEDO=vec3(.69,.78,.9);
 EMISSION=vec3(.27,.34,.45);
 ROUGHNESS=.14;
 ALPHA=fade*.29*smoothstep(.0,.4,1.-abs(UV.y*2.-1.));
}
