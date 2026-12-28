shader_type sky;
uniform sampler2D clouds:filter_linear_mipmap,repeat_enable;
uniform float flash=0.;
void sky(){
 vec3 dir=EYEDIR;
 vec3 cloud=texture(clouds,vec2(fract(SKY_COORDS.x+.31),min(SKY_COORDS.y,.498))).rgb;
 vec3 blue=cloud*vec3(.39,.61,.90);
 float band=exp(-abs(dir.y)*10.);
 vec3 afterglow=vec3(.31,.142,.054)*pow(max(0.,-dir.z),7.);
 COLOR=(blue+band*(afterglow+vec3(.11,.12,.14)))*(.84+flash*3.4);
}
