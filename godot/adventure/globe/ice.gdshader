shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Skated ice under a thin, quilted dusting of snow. Pale at the lip, so the
// edge always reads. Sunken cracks and bubbles give it depth.
uniform sampler2D noise : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float radius = 14.4;
varying vec3 at;
void vertex() { at = VERTEX; }
float groove(float d, float w) { float a = fwidth(d); return 1.-smoothstep(w-a,w+a,abs(d)); }
void fragment() {
	vec2 p = at.xz;
	float r = length(p);
	float soft = texture(noise,p*.045).r;
	float fine = texture(noise,p*.31+soft*.1).r;
	vec3 view = normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
	vec2 deep = p-view.xz/max(.25,view.y)*.45;
	float veins = texture(noise,deep*.072+.37).r;
	float crack = 1.-smoothstep(.0,.022,abs(veins-.5));
	float hair = 1.-smoothstep(.0,.016,abs(texture(noise,deep*.17).r-.52));
	vec3 base = mix(vec3(.085,.30,.52),vec3(.22,.54,.74),smoothstep(.25,.75,soft));
	base = mix(base,vec3(.55,.83,.95),crack*.42+hair*.16);
	// Two skate loops and a paw-stitched centre circle.
	float loops = groove(length(p-vec2(3.1,1.2))-4.9,.028)+groove(length(p+vec2(2.6,2.2))-5.6,.028);
	base = mix(base,vec3(.8,.95,1.),clamp(loops,0.,1.)*.45);
	float a = atan(p.x,p.y);
	float stitch = step(.38,fract(a*24./6.28318))*(groove(r-3.6,.06)+groove(r-10.6,.05));
	base = mix(base,vec3(.98,.80,.42),clamp(stitch,0.,1.)*.75);
	float snow = smoothstep(.55,.78,soft*.72+fine*.42)*.62;
	snow = max(snow,smoothstep(radius-1.9,radius-.35,r+(soft-.5)*1.7));
	base = mix(base,vec3(.86,.94,1.)*(.9+.12*fine),snow);
	if (at.y < -.02) { base = mix(vec3(.10,.36,.60),vec3(.62,.87,.98),smoothstep(-1.1,.0,at.y)); snow = .2; }
	float spark = smoothstep(.86,.95,texture(noise,p*2.7).r)*smoothstep(16.,4.,length(VERTEX));
	ALBEDO = base;
	ROUGHNESS = mix(.16+.14*fine,.86,snow);
	SPECULAR = mix(.62,.25,snow);
	EMISSION = base*.05+vec3(.7,.9,1.)*spark*snow*.6;
}
