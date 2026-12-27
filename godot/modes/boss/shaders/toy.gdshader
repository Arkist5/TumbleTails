shader_type spatial;
render_mode cull_back, diffuse_burley;
#include "res://arena/shaders/ruins_common.gdshaderinc"
#include "res://modes/boss/shaders/peek.gdshaderinc"

// Everything solid in the toybox. Vertex colour is the paint. UV: which stuff, how open to the sky.
// 0 plush, 0.25 cloth and wood, 0.5 glossy paint, 0.75 brass, 1 lamp glass.
uniform sampler2D grain_map : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler3D strands : repeat_enable, filter_linear_mipmap;
uniform float bump = 1.0;
instance uniform vec4 glow : source_color = vec4(1.0, 0.2, 0.1, 0.0);
instance uniform float flash = 0.0;

varying vec3 at;
varying vec3 facing;

void vertex() {
	for (int i = 0; i < SIGHT_SLOTS; i++) {
		if (holes[i].w == 0.0) {
			break;
		}
		sight[i] = (VIEW_MATRIX * holes[i]).xyz;
	}
	at = VERTEX;
	facing = NORMAL;
}

void fragment() {
	if (!IN_SHADOW_PASS && peeks(VERTEX, FRAGCOORD.xy)) {
		discard;
	}
	vec3 n = normalize(facing);
	vec3 bent = n;
	float grain = 0.5;
	float stuff = UV.x;
	float open = UV.y;
	vec3 colour = COLOR.rgb;
	vec3 light = vec3(0.0);
	METALLIC = 0.0;
	SPECULAR = 0.4;
	RIM = 0.0;
	if (stuff < 0.12) {
		vec3 pile = texture(strands, at / 0.34).rgb;
		colour *= mix(0.62, 1.08, pile.r) * mix(0.9, 1.08, pile.g);
		ROUGHNESS = 0.96;
		SPECULAR = 0.12;
		RIM = 0.5;
		RIM_TINT = 0.8;
	} else if (stuff < 0.37) {
		triplanar(grain_map, at * vec3(0.4, 1.6, 1.6), n, 0.8, 0.10 * bump, bent, grain);
		colour *= mix(0.80, 1.16, grain);
		ROUGHNESS = mix(0.86, 0.62, grain);
	} else if (stuff < 0.62) {
		triplanar(grain_map, at, n, 0.9, 0.025 * bump, bent, grain);
		colour *= mix(0.94, 1.05, grain);
		ROUGHNESS = mix(0.20, 0.38, grain);
		SPECULAR = 0.55;
		CLEARCOAT = 0.5;
		CLEARCOAT_ROUGHNESS = 0.12;
	} else if (stuff < 0.87) {
		triplanar(grain_map, at, n, 1.3, 0.05 * bump, bent, grain);
		colour = mix(colour * vec3(0.62, 0.40, 0.26), colour * 1.08, smoothstep(0.2, 0.7, open)) * mix(0.86, 1.12, grain);
		METALLIC = 0.35;
		ROUGHNESS = mix(0.36, 0.24, grain);
		// There is no sky in an attic for brass to mirror, so it gets a warm sheen of its own.
		light = colour * (0.10 + 0.22 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0)) + glow.rgb * glow.a * 0.9;
	} else if (stuff > 1.12) {
		light = colour * 1.5;
		ROUGHNESS = 0.4;
	} else {
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		colour = mix(vec3(0.22, 0.06, 0.08), glow.rgb, 0.25 + 0.5 * glow.a);
		light = glow.rgb * glow.a * mix(1.5, 0.75, rim);
		ROUGHNESS = 0.12;
		SPECULAR = 0.7;
		CLEARCOAT = 1.0;
	}
	colour *= mix(0.42, 1.0, open);
	ALBEDO = colour;
	EMISSION = light + vec3(1.0, 0.92, 0.8) * flash * mix(0.25, 0.8, COLOR.g);
	NORMAL = normalize(mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * bent);
	AO = mix(0.45, 1.0, open);
	AO_LIGHT_AFFECT = 0.25;
}
