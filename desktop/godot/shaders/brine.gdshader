shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D bed : source_color, filter_nearest, repeat_disable;
uniform sampler2D pool : source_color, filter_nearest, repeat_disable;
uniform float clock;
void fragment(){
	vec4 base = texture(bed,UV);
	vec4 liquid = texture(pool, UV);
	if (liquid.a > .5) {
		// Local, horizontal ripples. Keep the skyline and the real waterline still.
		vec2 size = vec2(textureSize(pool, 0));
		vec2 p = floor(UV * size);
		float phase = floor(clock*12.)/12.;
		float gust = sin(p.y*1.81+phase*3.2) + .74*sin(p.x*.081-p.y*.65-phase*2.);
		float chop = sin(p.x*.096+p.y*3.01+phase*2.7);
		vec2 shift = vec2(round(gust*1.64),round(chop*.57));
		vec4 r = texture(pool, UV+shift/size);
		if (r.a>.5) liquid.rgb=mix(liquid.rgb,r.rgb,.68);
		if (chop>.85 && gust>1.28) liquid.rgb+=vec3(.12,.09,.035);
		ALBEDO=liquid.rgb;
	} else {
		if (base.a < .5) discard;
		ALBEDO=base.rgb;
	}
}
