float hash2(vec2 v){
 vec3 p=fract(vec3(v.xyx)*vec3(.1031,.1030,.0973));
 p+=dot(p,p.yzx+33.33);
 return fract((p.x+p.y)*p.z);
}
float grit(vec2 p){
 vec2 a=floor(p),b=fract(p);
 b=b*b*(3.-2.*b);
 return mix(mix(hash2(a),hash2(a+vec2(1.,0.)),b.x),mix(hash2(a+vec2(0.,1.)),hash2(a+1.),b.x),b.y);
}
float fnoise(vec2 p){
 return .55*grit(p)+.26*grit(p*2.35)+.13*grit(p*5.25)+.06*grit(p*12.);
}
