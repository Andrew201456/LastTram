shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://fx/grain.gdshaderinc"
uniform float coverage=.55;
void fragment(){
 // UV locked beads, so they follow the skinned hand during a reload.
 vec2 p=UV*136.;
 vec2 id=floor(p);
 float seed=hash2(id);
 vec2 d=fract(p)-.5+(vec2(seed,hash2(id+1.))-.5)*.51;
 d.x*=1.24;
 float r=.048+.134*hash2(id+58.);
 float grad=max(.015,min(fwidth(d.x)+fwidth(d.y),.5));
 float wet=1.-smoothstep(r-grad*.46,r+grad*.46,length(d));
 float sparkle=1.-smoothstep(.0,.68,length(d/r+vec2(.32,.33)));
 float facing=clamp(dot(NORMAL,VIEW),0.,1.);
 float exposure=.26+.74*max(0.,(mat3(INV_VIEW_MATRIX)*NORMAL).y);
 ALBEDO=mix(vec3(.012,.017,.024),vec3(.85,.92,1.),sparkle);
 ALPHA=wet*(.21+.53*sparkle)*exposure*(1.-smoothstep(.15,.43,grad))*smoothstep(.72,.93,seed)*coverage*(1.-.3*facing);
}
