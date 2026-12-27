shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled, shadows_disabled, depth_draw_never;
#include "wave.gdshaderinc"

// Foamy collar round the dorsal and two turbulent threads behind it.
// Local +Z points along the swimmer. A separate spreading ring marks the
// launch and splashdown, even once the swimmer has changed direction.
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform int mode = 0;
instance uniform float grow = 0.;
instance uniform float warn = 0.;
instance uniform float heat = 0.;
instance uniform float ring = 0.;
varying vec2 off;

void vertex() {
	off = VERTEX.xz;
	vec2 water = (MODEL_MATRIX * vec4(VERTEX,1.)).xz;
	VERTEX.y += channel(water,grow,warn).y + .026;
}

void fragment() {
	vec2 p = off;
	float t = grow;
	vec3 fleck = texture(clouds,p*.311+vec2(.027*t,.51*t)).rgb;
	vec3 froth = texture(clouds,p*.682-vec2(.06*t,-.79*t)).rgb;
	float patch = fleck.b*.64+froth.b*.36;
	float shadow = 0.;
	float pearl = 0.;
	float ice = 0.;
	float m = 0.;
	vec3 depth = mix(vec3(.006,.092,.199),vec3(.009,.026,.085),warn);
	vec3 white = mix(vec3(.89,1.13,1.12),vec3(.52,.85,1.),warn);
	if (mode == 1) {
		float distance_out = length(p)+.23*(fleck.b-.5);
		float d = distance_out - mix(.82,3.37,ring);
		pearl = (1.-smoothstep(.12,.49,abs(d)))*smoothstep(.17,.62,patch);
		ice = (1.-smoothstep(.18,1.26,abs(d+.34)))*smoothstep(.38,.79,froth.b);
		m = heat*(1.-smoothstep(.02,.96,ring));
	} else if (mode == 2) {
		vec2 band = abs(p + .37*(fleck.rg-.5))*vec2(.085,.223);
		float d = length(band*band);
		shadow = 1.-smoothstep(.85,1.43,d);
		pearl = (1.-smoothstep(.07,.34,abs(d-1.13))) * smoothstep(.28,.77,patch);
		ice = .25*(1.-smoothstep(.12,.79,abs(d-1.11)))*froth.b;
		m = .87;
	} else {
		float x = abs(p.x);
		float z = p.y;
		float width = .52- .43*min(z,0.);
		float dist = length(vec2(x*1.22,(z+.27)*.623))+.197*(fleck.b-.5);
		float line = abs(x-width+.31*(fleck.b-.5));
		float tip = min(abs(dist-.89), line+max(.0,z-.42));
		float curve = 1.-smoothstep(.054,.416,tip);
		float tail = smoothstep(-4.45,-.83,z);
		shadow = .63*(1.-smoothstep(.21,1.69,dist));
		pearl = curve*smoothstep(.25,.73,patch)*tail;
		ice = (1.-smoothstep(.06,.77,tip))*smoothstep(.26,.71,froth.b)*tail;
		ice += .42*(1.-smoothstep(.0,.30,abs(dist-1.43)))*patch;
		m = heat;
	}
	vec3 bubbles = mix(vec3(.25,.81,.89),white,clamp(pearl*1.51,0.,1.));
	ALBEDO = mix(depth,bubbles,smoothstep(.0,.28,pearl+ice));
	ALPHA = min(1.,max(.48*shadow,pearl+.61*ice)*m);
}
