shader_type spatial;
render_mode unshaded,blend_add,cull_front,depth_draw_never,depth_test_disabled;
uniform sampler2D scene_depth:hint_depth_texture,repeat_disable,filter_nearest;
varying vec3 tip;
varying vec3 axis;
void vertex(){
 tip=(MODELVIEW_MATRIX*vec4(0.,10.,0.,1.)).xyz;
 axis=-MODELVIEW_MATRIX[1].xyz;
}
// Accumulate only the visible segment, ending at the nearest opaque surface.
void fragment(){
 float depth=textureLod(scene_depth,SCREEN_UV,0.).x;
 vec4 v=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,mix(CLIP_SPACE_FAR,1.,depth),1.);
 vec3 ray=-VIEW;
 float end_t=min(length(VERTEX),max(0.,-v.z/max(v.w,.00001))/max(.001,-ray.z));
 float start=max(0.,length(tip)-20.);
 float step_size=max(0.,end_t-start)/12.;
 float density=0.;
 for(int i=0;i<12;i++){
  vec3 p=ray*(start+(float(i)+.5)*step_size)-tip;
  float t=dot(axis,p);
  float r=length(p-t*axis)/max(.04,.424*t);
  density+=(1.-smoothstep(.15,.98,r))*smoothstep(0.,.48,t)*(1.-smoothstep(10.,19.,t))/(1.+.043*t*t);
 }
 ALBEDO=vec3(.55,.79,1.);
 ALPHA=min(.47,density*step_size*.059);
}
