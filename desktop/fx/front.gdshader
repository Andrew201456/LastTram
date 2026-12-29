shader_type sky;
uniform sampler2D clouds:filter_linear_mipmap,repeat_enable;
uniform float flash=0.;
uniform bool daylight=true;
void sky(){
 vec3 dir=EYEDIR;
 vec3 cloud=texture(clouds,vec2(fract(SKY_COORDS.x+.31),min(SKY_COORDS.y,.498))).rgb;
 vec3 blue=cloud*vec3(.39,.61,.90);
 float band=exp(-abs(dir.y)*10.);
 vec3 afterglow=vec3(.31,.142,.054)*pow(max(0.,-dir.z),7.);
 if(daylight){
  float sun=pow(max(0.,dot(dir,normalize(vec3(-.27,.45,-1.)))),15.);
  vec3 slate=mix(cloud,vec3(dot(cloud,vec3(.25,.65,.1))),.77);
  COLOR=(min(slate,vec3(1.1))*vec3(.86,.95,1.04)+band*.43+vec3(1.,.98,.86)*(.086+sun*.46))*(.92+flash*1.6);
 }else COLOR=(blue+band*(afterglow+vec3(.11,.12,.14)))*(.84+flash*3.4);
}
