shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
// The lower street can hide the entire near lane in an orthographic view.
// Project the driver and both axles into the same plane as this fragment.
uniform vec4 sight = vec4(0.,100.,0.,0.);
uniform vec3 up_axis;
varying vec3 world;
varying vec3 local;
void vertex(){local=VERTEX;world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float chips(vec3 q) {
	vec3 p=fract(floor(q)*vec3(.1031,.11369,.13787));
	p+=dot(p,p.yzx+19.19);
	return fract((p.x+p.y)*p.z);
}
void fragment(){
	if (world.z > 8.5 && world.z > sight.y + .55 && sight.y < 10.) {
		vec2 screen=vec2(world.x,dot(world,up_axis));
		vec2 offset=screen-vec2(sight.x,sight.y*up_axis.z+.76);
		vec2 segment=sight.zw*vec2(1.,up_axis.z);
		float t=clamp(dot(offset,segment)/max(.001,dot(segment,segment)),-1.,1.);
		bool driving=dot(segment,segment)>.001;
		vec2 local_pos=(offset-segment*t)*(driving ? vec2(1.,.94) : vec2(1.42,1.));
		float edge=length(local_pos)-(driving ? 1.60 : 1.12);
		vec2 grid=mod(floor(screen*32.),2.);
		float pattern=mod(grid.x+grid.y,2.)*.5+grid.y*.25;
		if(edge<.42*pattern) discard;
	}
	vec3 ink=COLOR.rgb;
	float speck=chips(local*18.);
	float grain=chips(local*vec3(3.,6.,3.));
	ink*=0.93+0.09*grain+0.08*step(.8,speck);
	if (grain<.23 && speck<.17) ink=mix(ink,vec3(.35,.18,.16),.4);
	ALBEDO=pow(ink,vec3(2.2));
	EMISSION=ALBEDO*vec3(.32,.41,.56);
	if(COLOR.r>.97 && COLOR.g>.76 && COLOR.b<.52) EMISSION+=vec3(.55,.23,.035);
}
void light(){
	float d=max(dot(NORMAL,LIGHT),0.);
	DIFFUSE_LIGHT+=vec3(1.15,.85,.52)*ATTENUATION*(.25+.85*floor(d*5.+.5)/5.);
}
