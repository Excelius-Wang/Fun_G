shader_type spatial;
render_mode specular_disabled,ambient_light_disabled;
uniform vec2 puddle;
uniform vec2 radii;
uniform vec3 car;
uniform float vehicle_scale;
uniform vec2 feet;
uniform vec2 residents[3];
uniform vec4 wakes[10];
uniform vec4 tracks[64];
uniform float clock;
varying vec2 ground;
void vertex(){ground=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
float hash(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
	vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void fragment(){
	vec2 p=floor(ground*25.)/25.;
	float m=noise(p*1.8)*.6+noise(p*.48)*.4;
	float grit=hash(floor(p*22.));
	float chip=hash(floor(p*9.));
	// Broken lip of the escarpment. Let salt and gravel meet unevenly.
	if (p.y < -7.45-m*.96-.14*chip) discard;
	float frontage=abs(p.y-2.75);
	float side=abs(p.y-20.);
	float cross_street=(p.y>1.8 && p.y<21.)? abs(abs(p.x)-25.): 64.;
	float alley=(p.y>4.3 && p.y<19.) ? abs(p.x-10.5)+1.36 : 64.;
	float lane=min(min(frontage,side),min(cross_street,alley));
	float edge=lane-.44-(m-.5)*1.05;
	float track=abs(lane-.86);
	float rock=noise(p*.81)+.09*grit+.03*chip;
	vec3 sand=mix(vec3(.49,.30,.23),vec3(.94,.73,.48),floor(m*6.)/6.);
	if(rock>.67)sand=mix(sand,vec3(.91,.76,.56),.49);
	if(rock<.35)sand*=vec3(.64,.71,.76);
	vec3 c=mix(sand,vec3(.49,.39,.24),step(.56,m)*smoothstep(2.6,3.3,edge)*.85);
	if (edge<2.35+(grit-.5)*.24) {
		c=mix(vec3(.32,.29,.33),vec3(.68,.54,.44),floor(m*7.)/7.);
		c+=.065*(1.-smoothstep(.04,.3,track));
		c=mix(c,sand,smoothstep(1.38,2.64,edge)*.92);
		if(abs(abs(p.x)-25.)>3.0 && (frontage<.055 && mod(p.x+.3,3.)<1.43 || abs(frontage-2.31)<.05)&&grit>.24&&chip>.2) c=vec3(.93,.76,.47);
		float fault=noise(vec2(p.x*2.2,p.y*.85)+m*.3);
		float line=abs(fault-.5);
		if(line<.037&&m<.46)c*=.62;
		if(line<.013&&m<.46)c*=.58;
		if(rock>.82)c=mix(c,sand,.65);
		if(rock<.27&&grit>.35)c=mix(c,sand,.62);
	}
	c*=.95+.035*grit+.05*chip;
	c+=step(.968,grit)*.08-step(.98,chip)*.10;
	float shore=length((p-puddle)/radii)+(m-.5)*.74+(chip-.5)*.083;
	if(shore<1.21) c*=.70;
	for(int i=0;i<64;i++){
		vec4 t=tracks[i]; vec2 off=p-t.xy;
		if(t.w>0. && dot(off,off)<.078) {
			float k=abs(dot(off,vec2(sin(t.z),cos(t.z))));
			if(k<.116*vehicle_scale && grit>.16) c*=1.-.20*t.w;
		}
	}
	if (shore<1.0) {
		vec2 q=p*vec2(2.,14.);
		float wave=noise(q+vec2(clock*.54,0.))*.65+noise(q*.4-clock*.32)*.35;
		c=mix(vec3(.15,.21,.25),vec3(.47,.62,.61),floor(wave*5.)/5.);
		if(p.x>6.8 && wave>.56)c=mix(c,vec3(.97,.61,.33),.68);
		if(wave>.69) c=vec3(1.,.91,.62);
		if(shore>.84) c=mix(c,sand,.51);
		if(shore>.956&&chip>.56)c=vec3(.84,.68,.47);
		for(int i=0;i<10;i++){
			vec4 a=wakes[i];
			float d=length(p-a.xy);
			if (abs(d-a.z)<.055 && a.w>0. && grit>.12) c=mix(c,vec3(1.,.99,.81),a.w);
		}
	}
	// Short occlusion shadows remain legible even at the smaller pixel scale.
	vec2 arm=vec2(cos(car.z),-sin(car.z));
	vec2 delta=p-car.xy-vec2(.16,.08);
	vec2 sd=abs(vec2(dot(delta,arm),dot(delta,vec2(-arm.y,arm.x))))-vec2(2.33,1.09)*vehicle_scale;
	float ao=1.-smoothstep(.0,.45,max(sd.x,sd.y));
	ao=max(ao,1.-smoothstep(.22,.41,length((p-feet)*vec2(1.,1.38))));
	for(int i=0;i<3;i++){ao=max(ao,1.-smoothstep(.22,.46,length((p-residents[i])*vec2(1.,1.38))));}
	ao=max(ao,(1.-smoothstep(.0,1.,p.y+1.))*(1.-smoothstep(3.6,5.3,abs(p.x+6.4))));
	c=mix(c,c*vec3(.35,.39,.55),ao);
	ALBEDO=pow(max(c,vec3(0.)),vec3(2.2));
	EMISSION=ALBEDO*vec3(.24,.32,.49);
}
void light(){ DIFFUSE_LIGHT+=vec3(.77,.56,.33)*ATTENUATION; }
