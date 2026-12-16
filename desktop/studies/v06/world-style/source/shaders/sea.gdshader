shader_type spatial;
render_mode unshaded;
float hash(vec2 p){
 vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
 q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);
}
void fragment(){
 vec2 u=SCREEN_UV;
 float g=hash(floor(u*vec2(48.,201.)));
 float k=hash(floor(u*vec2(17.,90.)));
 float f=hash(floor(u*vec2(83.,360.)));
 if(u.y<.20+.005*g)discard;
 vec3 water=mix(vec3(.06,.28,.36),vec3(.29,.67,.65),.82-.83*u.y+k*.39);
 float sun=1.-smoothstep(.0,.19,abs(u.x-.675)+g*.12);
 vec3 c=mix(water,vec3(1.,.92,.68),.77*(1.-smoothstep(.20,.35,u.y))+.54*sun);
 if(g>.93 || f>.966)c=mix(c,vec3(1.,1.,.84),.3+sun*.65);
 if(k>.69 && f>.68)c*=.85;
 ALBEDO=pow(c,vec3(2.2));
}
