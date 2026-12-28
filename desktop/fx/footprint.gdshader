shader_type spatial;
render_mode unshaded,depth_draw_never,shadows_disabled;
uniform bool car=true;
void fragment(){
 vec2 d=abs(UV-.5)*2.;
 float e=length(max(d-vec2(.52,.63),vec2(0.)));
 float a=1.-smoothstep(.0,.37,e);
 if(car){
  float tyre=1.-smoothstep(.04,.305,length((d-vec2(.581,.492))*vec2(1.,1.66)));
  a=clamp(.65*a+.55*tyre,0.,.92);
 }
 ALBEDO=vec3(.002,.003,.006);
 ALPHA=a*.91;
}
