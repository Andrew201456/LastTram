shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;
// XY ankle, Z signed yaw and W clearance above pavement. XZ is in metres.
uniform vec4 left_sole;
uniform vec4 right_sole;
varying vec2 plane;
void vertex(){plane=VERTEX.xz;}
float contact(vec4 ankle){
	vec2 along=vec2(sin(ankle.z),cos(ankle.z));
	vec2 v=plane-ankle.xy;
	vec2 p=vec2(dot(v,vec2(along.y,-along.x)),dot(v,along)-.057);
	float lift=smoothstep(.0,.24,ankle.w);
	float s=length(p/vec2(.124,.217));
	float core=(1.-smoothstep(.24,1.22+lift*.48,s))*(.88-.76*lift);
	float penumbra=(1.-smoothstep(.0,2.1,s))*(.55-.28*lift);
	return mix(core,1.,penumbra);
}
void fragment(){
	float a=contact(left_sole);
	float b=contact(right_sole);
	float body=.48*(1.-smoothstep(.04,.78,length(plane*vec2(1.05,.86))));
	ALBEDO=vec3(.002,.003,.006);
	ALPHA=(1.-(1.-a)*(1.-b)*(1.-body))*(1.-smoothstep(.88,1.,max(abs(plane.x),abs(plane.y))));
}
