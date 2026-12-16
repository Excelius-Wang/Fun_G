shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D depth_tex : hint_depth_texture,repeat_disable,filter_nearest;
uniform float slide = 0.0;
uniform float ink_amount = 0.5;
uniform float gleam = 0.45;
uniform float amber = 1.;
uniform float dusk = 0.;
uniform float lantern=0.;
uniform float opening = 1.0;
void vertex(){
	POSITION=vec4(VERTEX.xy,1.0,1.0);
}
float value(float x){return fract(sin(x)*2437.15);}
float waves(float x){
	float a=floor(x);
	return mix(value(a),value(a+1.),smoothstep(0.,1.,fract(x)));
}
void fragment(){
	vec2 uv=SCREEN_UV; vec2 px=1./VIEWPORT_SIZE;
	vec2 horizontal=vec2(px.x,0.);
	vec2 vertical=vec2(0.,px.y);
	float raw=texture(depth_tex,uv).r;
	vec4 pos=INV_PROJECTION_MATRIX*vec4(uv*2.-1.,raw,1.);
	vec3 world=(INV_VIEW_MATRIX*vec4(pos.xyz/pos.w,1.)).xyz;
	float z=-pos.z/pos.w;
	vec3 col=textureLod(scene,uv,0.).rgb;
	float adjacent=INV_PROJECTION_MATRIX[2].z;
	vec4 delta=adjacent*(vec4(texture(depth_tex,uv-horizontal).r,texture(depth_tex,uv-vertical).r,texture(depth_tex,uv+horizontal).r,texture(depth_tex,uv+vertical).r)-raw);
	float closer=max(max(delta.x,delta.y),max(delta.z,delta.w));
	float away=max(-delta.x,-delta.y);
	float crease=abs(delta.x+delta.z)+abs(delta.y+delta.w);
	float edge=smoothstep(.24,1.2,closer);
	float ridge=smoothstep(.052,.18,crease)*(1.-smoothstep(.13,.65,closer));
	float brim=smoothstep(.14,.87,away);
	float wall=1.-smoothstep(51.,60.,z);
	float sky=1.-wall;
	// A changing rift in the cloud cover. Slant the light in world space.
	float k=dot(world.xz,vec2(.42,1.))+.21*world.y+slide;
	float gap=waves(.31*k+13.)*.64+waves(.17*k+3.)*.36;
	float dapple=smoothstep(.26,.8,gap);
	float screenK=uv.y-uv.x*.62+slide*.052;
	float gate=smoothstep(.15,.87, opening);
	float ray=exp(-pow(abs(screenK-.29)*6.3,2.))*gate;
	float ray2=exp(-pow(abs(screenK+.043)*14.,2.))*gate;
	float ribbon=ray*.81+ray2*.53;
	float pixel=waves(floor(uv.x*VIEWPORT_SIZE.x)+floor(uv.y*VIEWPORT_SIZE.y)*438.43);
	float shaft=smoothstep(.19,.83,waves(8.*screenK+2.1)*.6+waves(16.*screenK+7.2)*.4);
	shaft*=.8+.20*waves(87.*screenK);
	float pool=1.-smoothstep(.16,.43,abs(screenK-.235-slide*.052));
	float light=clamp(.18*shaft+.25*dapple+pool*.25+ribbon*.82,0.,1.);
	float front=(1.-smoothstep(31.4,36.,z))*(1.-smoothstep(.08,.44,world.y)*.08);
	vec3 shadow=vec3(.515,.685,.95);
	vec3 sun=vec3(1.49,1.39,1.28);
	float middle=1.-smoothstep(.22,.78,length((uv-vec2(.49,.52))*vec2(1.2,1.)));
	vec3 mixlight=mix(shadow,sun,light);
	float lum=dot(col,vec3(.28,.57,.15));
	vec3 faded=mix(col,vec3(lum),.10);
	vec3 shaded=faded*mixlight;
	shaded*=1.-.54*front;
	shaded=mix(shaded,vec3(.015,.016,.039),.07);
	shaded+=vec3(.023,.031,.032)*ribbon*(.38+shaft*.64+lum)*(.94+.12*pixel)*(1.-front*.8);
	shaded+=vec3(.012,.007,.002)*gate*pool;
	shaded+=vec3(.072,.103,.124)*smoothstep(38.,48.,z);
	shaded*=.78+.22*middle;
	shaded*=1.-ink_amount*edge;
	shaded+=(.038+lum*.5)*gleam*vec3(1.,.68,.39)*max(brim,ridge*.66)*(.23+.77*light);
	vec3 horizon=mix(col*vec3(.95,.98,1.),vec3(.83,.82,.72),.11);
	// Dusk is a second lighting study. Lamps belong to the shops, not the sky.
	vec3 warm=shaded*vec3(1.05,.74,.54)+vec3(.071,.025,.012)*pool*shaft;
	float bulb=smoothstep(.46,.93,col.r)*smoothstep(.16,.46,col.g)*(1.-smoothstep(.22,.46,col.b));
	vec3 twilight=shaded*vec3(.205,.342,.636)+vec3(.002,.009,.036);
	vec3 lvec=(world-vec3(5.54,1.81,1.73));
	float gleaming=lantern*exp(-.50*dot(lvec,lvec));
	vec3 shop=(world-vec3(-5.,2.4,-.73))*vec3(.65,.8,1.);
	float repair=exp(-.28*dot(shop,shop));
	vec3 window=vec3(1.07,.42,.071)*bulb*.38;
	window+=vec3(.81,.30,.049)*gleaming*(.22+lum);
	window+=vec3(1.1,.475,.11)*repair*(.036+lum*.69);
	vec4 loc=PROJECTION_MATRIX*VIEW_MATRIX*vec4(5.54,1.81,1.68,1.);
	vec2 d=(uv-loc.xy*.5-.5)*vec2(1.7777,1.);
	window+=lantern*(vec3(.76,.31,.041)*exp(-length(d)*69.)+vec3(.15,.061,.015)*exp(-length(d)*19.));

	shaded=mix(shaded,mix(warm,twilight,.89)+window,dusk);
	horizon=mix(horizon,horizon*vec3(.52,.44,.61)+vec3(.107,.024,.054),dusk);
	horizon+=vec3(.98,.58,.24)*smoothstep(.90,1.08,col.r)*smoothstep(.66,.88,col.g)*(1.-smoothstep(.42,.86,col.b))*dusk;
	ALBEDO=mix(col,mix(shaded,horizon,sky),amber);
}
