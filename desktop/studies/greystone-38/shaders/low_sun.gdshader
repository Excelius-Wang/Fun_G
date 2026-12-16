shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D depths : hint_depth_texture, repeat_disable, filter_nearest;
uniform float seconds;
uniform vec2 truck;
void vertex(){ POSITION=vec4(VERTEX.xy,1.,1.); }

float band(float x,float centre,float w){
    float d=(x-centre)/w;
    return exp(-d*d);
}

void fragment(){
    vec2 uv=SCREEN_UV;
    vec2 dx=vec2(1./VIEWPORT_SIZE.x,0.);
    vec2 dy=vec2(0.,1./VIEWPORT_SIZE.y);
    float depth=texture(depths,uv).r;
    vec4 pos=INV_PROJECTION_MATRIX*vec4(uv*2.-1.,depth,1.);
    vec3 p=(INV_VIEW_MATRIX*vec4(pos.xyz/pos.w,1.)).xyz;
    vec3 base=textureLod(scene,uv,0.).rgb;
    float dist=-pos.z/pos.w;
    // The four distant planes preserve the salt flats between the beacons.
    if (dist>65.) {
        float glow=1.-smoothstep(.0,.58,length((uv-vec2(.27,.1))*vec2(1.6,1.)));
        ALBEDO=mix(base*vec3(1.,.96,.97),vec3(.8,.64,.63),.07)+vec3(.21,.073,.021)*glow;
    } else {
        // Depth differences in metres. One pixel of light only on exposed edges.
        vec4 dz=INV_PROJECTION_MATRIX[2].z*(vec4(
            texture(depths,uv-dx).r,texture(depths,uv-dy).r,
            texture(depths,uv+dx).r,texture(depths,uv+dy).r)-depth);
        float near_step=max(max(dz.x,dz.y),max(dz.z,dz.w));
        float lip=smoothstep(.12,.78,max(-dz.x,-dz.y));
        float seam=smoothstep(.066,.25,abs(dz.x+dz.z)+abs(dz.y+dz.w));
        float occlusion=smoothstep(.16,1.13,near_step);
        // Soft shadows from gaps in the moving cloud layer. Anchor them to
        // the town rather than the centre of the frame as the camera follows.
        float k=p.x-1.61*p.z-.94*p.y+.77*sin(seconds*.35)+.15*seconds;
        float lanes=.83*band(k,-9.3,3.2)+.63*band(k,-3.5,1.78)
            +.95*band(k,2.,3.95)+.86*band(k,13.,4.9)+.41*band(k,22.,1.98);
        float wisps=.044*sin(k*3.4)+.022*sin(k*6.)+.015*sin(k*1.2);
        float sun=clamp(.1+lanes*(.94+wisps),0.,1.);
        // Extra sky bounce along the exposed upper metal of the truck.
        float cab=1.-smoothstep(1.65,2.24,length(p.xz-truck));
        float rim=cab*smoothstep(.32,1.65,p.y);
        float lum=dot(base,vec3(.24,.62,.14));
        vec3 ink=mix(vec3(lum),base,.94);
        ink*=mix(vec3(.44,.58,.88),vec3(1.57,1.30,1.03),sun);
        ink*=1.-.38*occlusion;
        ink+=vec3(1.,.76,.41)*(.028+.31*lum)*max(lip,seam*.5)*(1.-occlusion)*(.3+.7*sun);
        // Cooler distant silhouettes and a warm reflected light at street level.
        float haze=smoothstep(38.,47.,dist);
        float foreground=1.-smoothstep(29.8,34.7,dist);
        ink=mix(ink,vec3(.33,.36,.43),haze*.34);
        ink*=1.-vec3(.56,.47,.32)*foreground;
        ink+=vec3(.006,.006,.016);
        ink+=vec3(.23,.22,.16)*rim*base;
        // Shafts from the low sun on the left. They drift across the street
        // with the gaps in the clouds. Use projected world coordinates so the
        // stripe cannot stick to a moving car or to the middle of the screen.
        vec2 plane=vec2(p.x,p.y*.788011-p.z*.615661);
        float span=plane.x+.78*plane.y+.49*sin(seconds*.45);
        float shaft=.65*band(span,-4.2,1.82)+.38*band(span,-1.70,.31)
            +1.12*band(span,2.27,1.82)+.53*band(span,4.6,.67)+.68*band(span,14.83,1.8);
        shaft *= .86 + .08*sin(7.13*span) + .05*sin(span*15.1);
        ink+=vec3(.083,.043,.011)*shaft*(1.-foreground)*(.55+lum+smoothstep(34.,42.,dist));
        ink+=vec3(.042,.016,.005)*band(plane.x,-6.,2.1)*band(plane.y,1.53,1.7);
        ink+=vec3(.043,.023,.009)*lanes*lanes*(1.-foreground);
        float vignette=smoothstep(.22,.84,length((uv-.5)*vec2(1.06,.94)));
        ink*=1.-.37*vignette;
        ALBEDO=ink;
    }
}
