shader_type sky;
uniform sampler2D clouds:filter_linear,repeat_enable;
uniform float flash=0.;
uniform bool daylight=true;
uniform bool dusk=false;
uniform vec3 key_dir=vec3(.276,.326,-.904);
// Measured radiance peak of Kloppenheim 07 at (.597656,.285156).
// Match its position to the scene light, keeping the skyline level.
void sky(){
 vec3 d=EYEDIR;
 float u=atan(d.x,-d.z+1.e-6)-atan(key_dir.x,-key_dir.z);
 float h=asin(clamp(d.y,0.,1.))/3.141593;
 float level=asin(clamp(key_dir.y,.001,.998))/3.141593;
 float y=h<level?.214844*h/level:.214844+.285156*(h-level)/(.5-level);
 vec3 cloud=texture(clouds,vec2(fract(.597656+u*.15915494),.4999-y)).rgb;
 float l=dot(cloud,vec3(.2126,.7152,.0722));
 float angle=clamp(dot(d,key_dir),0.,1.);
 float gap=smoothstep(.22,.74,l);
 float horizon=exp(-abs(d.y)*7.);
 float veil=pow(angle,7.)*.28+pow(angle,69.)*.85+pow(angle,510.)*2.35;
 vec3 overcast=mix(vec3(.067,.098,.147),vec3(.79,.88,.99),smoothstep(.085,.79,l));
 overcast*=.62+.42*gap;
 vec3 env;
 if(dusk){
  vec3 breaklight=vec3(1.,.61,.297);
  env=overcast*.67+breaklight*(veil*(.115+.53*gap)+horizon*.135*pow(angle,3.))+vec3(.116,.134,.153)*horizon;
 }else if(daylight){
  env=overcast*1.1+vec3(.84,.901,1.)*.32*horizon+vec3(1.,.95,.84)*veil*(.19+.44*gap);
 }else{
  env=overcast*vec3(.12,.207,.335)+vec3(.08,.121,.19)*veil;
  env+=horizon*(vec3(.097,.107,.136)+vec3(.167,.051,.014)*pow(max(0.,-d.z),9.));
 }
 vec3 ground=(daylight?vec3(.11,.104,.099):vec3(.051,.059,.074))*(1.+.32*horizon);
 env=mix(ground,env,smoothstep(-.21,-.001,d.y));
 COLOR=env+vec3(.66,.813,1.)*(.25+overcast)*flash*1.7;
}
