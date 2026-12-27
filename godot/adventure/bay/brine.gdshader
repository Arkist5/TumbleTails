shader_type spatial;
render_mode cull_disabled, depth_draw_never, fog_disabled, specular_schlick_ggx, diffuse_burley;

#include "wave.gdshaderinc"

// Modelled swell near the deck and the sharks. Past the channel, ease
// into the calm waterline modelled into each of the ten little islands.
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
instance uniform float grow = 0.;
instance uniform float warn = 0.;
varying vec3 world;
varying vec3 swell;
varying float latitude;
const vec3 key = vec3(-.472, .773, .423);

void vertex() {
	vec2 u = VERTEX.xz;
	vec2 u2 = u*u;
	vec2 p = u*(vec2(24.) + 214.*u2*u2*u2);
	VERTEX.xz = p;
	latitude = length(p);
	vec3 sample_wave = channel(p,grow,warn);
	VERTEX.y += sample_wave.y;
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	swell = vec3(sample_wave.x,1.,sample_wave.z);
}

void fragment() {
	float time = grow;
	vec2 p = world.xz;
	float distance_away = length(VERTEX);
	float fog = smoothstep(67.,203.,distance_away);
	float occlusion = textureLod(depth_map, SCREEN_UV, 0.).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV*2.-1., occlusion, 1.);
	float under = max(.0, -behind.z / max(.0001, behind.w) + VERTEX.z);
	vec3 eye = normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
	vec2 rate = vec2(.015,.004)*time;
	vec3 coast = texture(clouds,p*.013 + rate*.18).rgb;
	vec3 swell1 = texture(clouds,p*vec2(.069,.094) + rate).rgb;
	vec3 swell2 = texture(clouds,p.yx*vec2(.154,.134) + vec2(.33,.19) - rate.yx*.61).rgb;
	vec2 ripples = .58*(swell1.rg-.5) + .42*(swell2.gr-.5);
	float detail = 1.-smoothstep(21.,92.,distance_away);
	vec3 normal = normalize(swell + vec3(ripples.x,0.,ripples.y) * (.68+.28*warn)*(.41+.59*detail));
	float reflect_amount = pow(1.-clamp(dot(eye,normal),0.,1.),3.);
	float hue = min(1.,smoothstep(.28,.71,coast.b)*.79 + smoothstep(15.,114.,latitude)*.64);
	vec3 lagoon = mix(vec3(.012,.474,.487),vec3(.023,.172,.285),warn);
	vec3 offshore = mix(vec3(.003,.109,.332),vec3(.013,.037,.129),warn);
	vec3 body = mix(lagoon,offshore,hue);
	body *= .7 + .42*swell1.b + .19*swell2.b;
	float bright = smoothstep(.36,.66,coast.r);
	body += mix(vec3(.006,.092,.04),vec3(.005,.018,.02),warn)*bright;
	vec3 sky = mix(vec3(.44,.731,.932),vec3(.16,.264,.428),warn);
	body = mix(body,sky,.48 * reflect_amount);
	// Sunlight filters out under the strakes. Model the broadest shadow
	// explicitly so proximity to the keel still reads on low settings.
	vec2 frame = vec2(p.x+.85,p.y) + .44*ripples;
	vec2 edge = vec2(abs(frame.x)*.077,abs(frame.y)*.201);
	float rail = length(edge*edge) - 1.;
	vec2 shade = abs(frame + vec2(-1.31,1.01))*vec2(.0705,.165);
	float shadow = (1.-smoothstep(.72,1.35,length(shade*shade))) * .74;
	float rim = 1.-smoothstep(-.19, .38, rail);
	shadow = max(shadow,.81*rim);
	float bevel = .48*rim*(sin(2.91*p.y+5.1*grow+8.1*swell1.b)*.5+.5);
	body *= mix(vec3(1.),vec3(.201,.216,.354)+vec3(.26,.02,.01)*bevel,shadow*(1.-.18*warn));
	float reflection = max(0., dot(reflect(-eye,normal),key));
	vec3 sunlit = vec3(1.54,1.23,.67)*(1.-warn*.87);
	body += sunlit*(1.-shadow)*(.24*pow(reflection,28.) + .7*pow(reflection,518.));
	// The hull and any moving actors in the water refract just below
	// the surface. A thin ivory lace sits at real depth intersections.
	float depth = smoothstep(.0, 2.91, under);
	if (under < 3.0 && detail > .02) {
		vec2 offset = ripples*.022*smoothstep(.02,.64,under);
		vec2 refract_uv = clamp(SCREEN_UV+offset, vec2(.002), vec2(.998));
		float back = textureLod(depth_map,refract_uv,0.).r;
		vec3 floor_light = textureLod(scene,back > FRAGCOORD.z ? SCREEN_UV : refract_uv,0.).rgb;
		vec3 transmitted = floor_light*mix(vec3(.49,.91,.91),vec3(.12,.59,.74),depth);
		body = mix(body,transmitted,(1.-depth)*.77*detail);
	}
	float foam = (1. - smoothstep(.012, .18 + swell2.b*.4, under)) * detail;
	foam = max(foam, .59*(1.-smoothstep(.16,.55,under))*detail*swell1.b);
	float front = 1.-smoothstep(.02,.42,abs(rail-.072));
	float wake = (.5+.5*sin(.78*p.x+3.2*time+abs(p.y)*2.5))*.308;
	float shimmer = smoothstep(.49,.714,swell1.b*.7+swell2.b*.3+wake*front);
	float chop = (world.y+3.25) * (.93+warn*.18) + .075*(swell1.g-.5);
	float comb = smoothstep(.176,.276,chop);
	foam = max(foam, (.86*front + .52*comb)*shimmer);
	foam = max(foam,.52*comb*smoothstep(.33,.59,swell1.r));
	foam = max(foam, .91*smoothstep(.71,.765,swell1.b*.41 + swell2.b*.59)*detail);
	body = mix(body,sky,fog*.91);
	float sheet = clamp(foam,0.,1.);
	vec3 froth = mix(vec3(.759,.96,1.),vec3(.63,.82,.91),warn);
	NORMAL = normalize((VIEW_MATRIX*vec4(normal,0.)).xyz);
	ALBEDO = body*.32*(1.-sheet)*(1.-shadow*.57) + froth*sheet*.57;
	EMISSION = body*.756*(1.-sheet) + froth*sheet*.31;
	ROUGHNESS = mix(.295,.71,sheet);
	SPECULAR = (.135+.095*warn)*(1.-shadow)*(1.-.88*sheet)*(1.-fog);
	ALPHA = smoothstep(0.,.032,under);
}
