shader_type canvas_item;
render_mode unshaded;
uniform vec2 shutter=vec2(0.);
uniform float timecode=0.;
uniform float wet=0.;
uniform vec2 epicentre;
uniform float wave_power=0.;
uniform float hurt=0.;
uniform float dread=0.;
uniform vec2 side;
uniform sampler2D lens:hint_screen_texture,filter_linear,repeat_disable;
float randf(vec2 p){return fract(sin(dot(p,vec2(54.65,79.18)))*4371.319);}
vec3 rain(vec2 uv,float scale,float tim){
 vec2 p=uv*scale;
 p.x+=.12*p.y;
 vec2 id=floor(p);
 float seed=randf(id);
 float age=fract(seed*7.+tim*(.26+.26*seed));
 vec2 center=vec2(.17+.62*seed,.14+.42*randf(id+8.)+.31*age*age);
 vec2 d=(fract(p)-center)*vec2(1.,.79);
 float radius=(.028+.092*seed)*smoothstep(.0,.09,age)*(1.-smoothstep(.5,.91,age));
 float bead=(1.-smoothstep(.66,1.,length(d)/max(.0001,radius)))*smoothstep(.14,.43,seed);
 return vec3(d*bead,bead);
}
void fragment(){
 vec2 uv=UV-.5;
 float edge=length(uv*vec2(1.05,1.));
 float vignette=smoothstep(.22,.85,edge)*.115;
 vec2 q=SCREEN_UV-uv*dot(uv,uv)*.032;
 float spec=0.;
 float rain_amount=wet*smoothstep(.29,.64,edge);
 if(rain_amount>.01){
  vec3 bead=rain(UV*vec2(1.78,1.),14.,timecode)+rain(UV*vec2(1.78,1.),26.,timecode*.7);
  q-=bead.xy*.059*rain_amount;
  spec=rain_amount*(bead.z*.063+bead.y*1.48);
 }
 if(wave_power>.01){
  vec2 shock=SCREEN_UV-epicentre;
  float radius=length(shock*vec2(1.78,1.));
  float wave=1.-smoothstep(.0,.092,abs(radius-(.75-wave_power)*1.78));
  q+=shock*wave*wave_power*.018;
 }
 vec3 scene=texture(lens,q).rgb;
 // Short camera shutter at the periphery only. Reticle and HUD are drawn later.
 if(dot(shutter,shutter)>.00000001 && edge>.19){
  vec2 step_uv=shutter*smoothstep(.19,.62,edge);
  scene=scene*.52+.24*(texture(lens,q-step_uv).rgb+texture(lens,q+step_uv).rgb);
 }
 float ink=randf(floor(FRAGCOORD.xy*.83)+fract(timecode*24.))*.007;
 float dir=max(.0,dot(normalize(uv+.00001),side));
 float stress=hurt*smoothstep(.16,.67,edge)*(.37+dir*dir*.92);
 scene*=1.-vignette-dread*smoothstep(.19,.62,edge)*.31-.49*stress;
 scene+=vec3(.39,.021,.009)*stress+spec+ink-.0035;
 COLOR=vec4(scene,1.);
}
