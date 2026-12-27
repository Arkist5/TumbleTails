shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;

// A fabric panorama behind the bay, with weather on the match clock.
// Keep the reflection sky static. It only needs the broad lighting colours.
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
instance uniform float grow = 0.;
instance uniform float warn = 0.;
const vec3 sun = vec3(-.472, .773, .423);

void fragment() {
	vec3 dir = normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.)).xyz);
	float t = grow;
	float wet = warn;
	float setting = sin(PI*wet);
	float high = max(0., dir.y);
	float inner = max(0., dot(dir,sun));
	float gust = .0023 * t * (1. + .6 * wet);
	vec2 place = dir.xz / (.143 + high);
	vec2 dist = vec2(gust, gust * .33);
	vec3 horizon = mix(vec3(1.23,.907,.605),vec3(.313,.497,.645),wet);
	horizon += setting * vec3(1.23,.184,.018);
	vec3 blue = mix(vec3(.054,.413,.913),vec3(.059,.142,.311),wet);
	vec3 deep = mix(vec3(.019,.171,.482), vec3(.021,.031,.109),wet);
	vec3 sky = mix(horizon, blue, smoothstep(.001,.217,high));
	sky = mix(sky,deep,smoothstep(.25,1.,high));
	sky += vec3(.92,.7,.172) * pow(inner,6.0) * (.41-.25*wet);
	vec3 cotton = texture(clouds, place*.081 + dist).rgb;
	vec3 tufts = texture(clouds, place*.188 + vec2(.146,.731) + dist*.74).rgb;
	float fleck = texture(clouds, place*.45 + dist*1.41).b;
	float bed = dot(vec3(cotton.b, tufts.b, fleck),vec3(.66,.23,.11));
	float low = .557 - .214*wet;
	float rim = smoothstep(low-.019,low+.009,bed) * smoothstep(.035,.141,high);
	float warm = smoothstep(.26,1.,inner);
	float slope = clamp((cotton.r-.51)*1.65 - (cotton.g-.5)*.5 + (tufts.r-.48)*.56, -.57,.57);
	float p = smoothstep(low-.04,low+.27,bed + .32*slope);
	vec3 shadow = mix(vec3(.59,.744,.89),vec3(.036,.067,.167),wet);
	vec3 tip = mix(vec3(1.59,1.42,1.14),vec3(.268,.358,.523),wet);
	tip += setting * vec3(.531,.057,.018);
	vec3 cloud = mix(shadow, tip, p);
	cloud += vec3(1.,.64,.34) * (warm*.23 + .11) * (1. - smoothstep(low,low+.046,bed)) * (1.-wet*.55);
	sky = mix(sky,cloud,rim);
	float light = pow(inner, 36.)*.65 + pow(inner, 264.)*1.84 + smoothstep(.99835,.99868,inner)*5.0;
	sky += vec3(1., .79,.44)*light*mix(1.,.34,rim)*(1.0-wet*.97);
	ALBEDO = mix(vec3(.051,.337,.469),sky,smoothstep(-.085,.024,dir.y));
}
