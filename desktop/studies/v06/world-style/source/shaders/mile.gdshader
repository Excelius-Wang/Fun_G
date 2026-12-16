shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
varying vec2 ground;
uniform float winter=0.0;
uniform float salt=0.0;
uniform float aligned=0.;
uniform vec2 rider;
uniform vec2 car;
uniform vec2 local;
void vertex(){
	ground=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
float hash(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);
}
float noise(vec2 p) {
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void fragment(){
	vec2 r=ground-car;
	float an=radians(26.)*aligned;
	vec2 p=floor((mat2(vec2(cos(an),sin(an)),vec2(-sin(an),cos(an)))*r+car)*27.)/27.;
	float gut=hash(p*27.);
	float chips=hash(floor(p*8.));
	float n=noise(p*.45)*.59+.27*noise(p*1.73)+.14*noise(p*5.);
	float a=abs(p.y-3.12);
	float road=a+1.3*(n-.5)+.16*chips;
	float rut=abs(a-.98);
	if(salt<.5 && p.y < -10.-n*2.)discard;
	if(salt>.5 && SCREEN_UV.y<.319+.039*(n-.5) && ground.y< -3.)discard;
	float t=floor(6.*n)/6.;
	vec3 c=mix(vec3(.18,.36,.25),vec3(.72,.79,.32),t);
	vec3 rd=mix(vec3(.27,.245,.31),vec3(.72,.61,.43),t);
	if(winter>.5){
		c=mix(vec3(.60,.75,.86),vec3(.996,.981,.948),floor(5.*n)/5.);
		rd=mix(vec3(.23,.27,.39),vec3(.66,.65,.71),t);
		if(road>1.85 && road<2.6)c=mix(c,vec3(.52,.63,.79),.69);
	} else if(salt>.5){
		c=mix(vec3(.73,.62,.49),vec3(.98,.94,.82),min(1.,t+.25));
		rd=mix(vec3(.46,.35,.31),vec3(.94,.74,.53),t);
		float vein=noise(p*vec2(1.13,.93))+chips*.042;
		if(abs(vein-.55)<.036)c=mix(c,vec3(.72,.595,.57),.33);
		if(n<.26)c=mix(c,vec3(.32,.58,.65),.86);
	}
	if(road<2.36){
		float runs=noise(vec2(p.x*.74,p.y*5.));
		if(rut<.147&&gut>.07)rd*=.65+.26*runs;
		if(rut<.23&&rut>.16&&chips>.22)rd*=1.16;
		float lines=abs(noise(p*vec2(.67,1.68)+n*.4)-.5);
		if(lines<.023&&n<.51)rd*=.67;
		if(salt<.5 && abs(a-1.97)<.083 && gut>.16 && chips>.31)rd=vec3(.89,.73,.48);
		if(winter>.5&&n+(a*.04)+gut*.08>.63)rd=mix(rd,c,.81);
		if(winter<.5&&salt<.5&&n<.37&&a>.4){
			float ripple=noise(p*vec2(2.,28.));
			rd=mix(vec3(.15,.27,.32),vec3(.70,.83,.6),ripple*ripple);
		}
		c=mix(rd,c,smoothstep(1.82,2.4,road));
	}
	c*=.966+.068*gut;
	if(gut<.017)c*=1.18;
	if(gut>.96&&chips>.44)c*=.76;
	float occ=1.-smoothstep(.17,.52,length((p-rider)*vec2(1,1.3)));
	occ=max(occ,1.-smoothstep(.19,.47,length((p-local)*vec2(1,1.5))));
	vec2 q=abs(p-car)-vec2(1.66,.87);
	occ=max(occ,1.-smoothstep(.0,.59,max(q.x,q.y)));
	c*=1.-vec3(.68,.60,.49)*occ;
	ALBEDO=pow(c,vec3(2.2));
	EMISSION=ALBEDO*mix(vec3(.36,.47,.6),vec3(.41,.50,.73),winter);
}
void light(){ DIFFUSE_LIGHT+=mix(vec3(.91,.88,.61),vec3(.66,.54,.55),winter)*ATTENUATION;}
