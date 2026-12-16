shader_type spatial;
render_mode cull_disabled,unshaded;
varying float shade;
void vertex(){
	float d=VERTEX.x-7.9;
	float f=sin(TIME*3.9-d*5.7);
	VERTEX.z+=f*d*.105;
	VERTEX.y+=sin(d*3.-TIME*3.7)*d*.085-.11*d;
	shade=.83+.13*f;
}
void fragment(){ALBEDO=pow(COLOR.rgb*shade,vec3(2.2));}
