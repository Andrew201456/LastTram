shader_type spatial;
uniform sampler2D emission_map:filter_linear_mipmap,repeat_disable;
void fragment(){
 vec2 glass=UV;
 if(UV.y<.5){
  vec2 parallax=(mat3(INV_VIEW_MATRIX)*VIEW).xy*.058;
  glass=clamp(UV+parallax,vec2(.001),vec2(.999,.495));
 }
 float mask=texture(emission_map,glass).r;
 if(UV.y<.5){
  float recess=smoothstep(.0,.18,min(UV.x,1.-UV.x))*smoothstep(.0,.044,min(UV.y,.5-UV.y));
  mask*=.36+.64*recess;
 }
 vec3 tint=OUTPUT_IS_SRGB?COLOR.rgb:COLOR.rgb*COLOR.rgb;
 ALBEDO=tint*.09;
 EMISSION=tint*mask*(UV.y>.5?2.3:1.55);
 SPECULAR=.42;
 ROUGHNESS=.14;
}
