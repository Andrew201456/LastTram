shader_type spatial;
uniform sampler2D emission_map:filter_linear_mipmap,repeat_disable;
void fragment(){
 float mask=texture(emission_map,UV).r;
 vec3 tint=OUTPUT_IS_SRGB?COLOR.rgb:COLOR.rgb*COLOR.rgb;
 ALBEDO=tint*.09;
 EMISSION=tint*mask*(UV.y>.5?2.3:1.55);
 SPECULAR=.42;
 ROUGHNESS=.14;
}
