shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never;

// A shallow sheet over the banks. Keep the wood and wafers visible through
// the glaze, with cream along the toe and the edges of the crossings.
#include "surge.gdshaderinc"
uniform sampler2D cloud_map : filter_linear_mipmap, repeat_enable;
uniform vec4 tracks[8];
varying vec3 at;
varying vec3 facing;


void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	float t = since_wave(at.z);
	float lip = abs(edge_of_wave(at.z, t, at.x) - abs(at.x) - 0.18);
	float roll = 1.0 - smoothstep(0.0, 0.58, lip);
	VERTEX.y += 0.043 + 0.057 * spill(t) + 0.014 * sin(2.2 * at.z + t * 4.4) + roll * 0.064;
}


void fragment() {
	float t = since_wave(at.z);
	float more = spill(t);
	float x = abs(at.x);
	float edge = edge_of_wave(at.z, t, at.x) - x;
	// The roofed way stays dry all the way to its two porches.
	float sheltered = max(x - 5.4, abs(at.z + 12.1) - 1.82);
	edge = min(edge, sheltered);
	if (more < 0.002 || edge < -0.18) {
		discard;
	}

	vec2 uv = at.xz * vec2(0.106, 0.072);
	vec2 move = vec2(sign(at.x) * (0.055 * t + 0.21 * more), 0.078 * t);
	vec3 swirl = texture(cloud_map, uv - move).xyz;
	vec3 small = texture(cloud_map, 2.45 * uv.yx + (swirl.xy - 0.5) * 0.21 - 1.7 * move.yx).xyz;
	vec2 slope = 0.53 * (swirl.xy - 0.5) + 0.27 * (small.xy - 0.5);
	float froth = 0.0;
	for (int i = 0; i < 8; i++) {
		vec2 gap = at.xz - tracks[i].xy;
		float age = tracks[i].z;
		float d = length(gap) + 0.001;
		float mark = max(0.0, 1.0 - 1.9 * age) * (1.0 - smoothstep(0.028, 0.10, abs(d - age * 1.7))) * tracks[i].w;
		slope += gap / d * mark;
		froth += mark;
	}

	float line = edge + (small.z - 0.5) * 0.42;
	float skin = smoothstep(-0.08, 0.13, line);
	float gathered = 1.0 - smoothstep(0.035, 0.19, abs(line - 0.13));
	slope.x += sign(at.x) * (0.3 * gathered - 0.52 * (1.0 - smoothstep(0.1, 0.24, abs(line - 0.32))));
	float seam = abs(fract(2.1 * swirl.z + small.x * 0.75 + 0.05 * t) - 0.5);
	float white = (1.0 - smoothstep(0.015, 0.043, seam)) * smoothstep(0.44, 0.64, small.z) * 0.47;
	float glow = smoothstep(0.23, 0.82, swirl.z * 0.65 + small.z * 0.35);
	vec3 chocolate = mix(vec3(0.037, 0.010, 0.005), vec3(0.215, 0.052, 0.017), glow);
	vec3 caramel = vec3(0.96, 0.61, 0.29);
	float head = clamp(gathered * (0.58 + 0.4 * small.z) + froth + white, 0.0, 1.0);
	ALBEDO = mix(chocolate, caramel, head);
	ALPHA = skin * smoothstep(0.0, 0.09, more) * mix(x < 3.75 ? 0.64 : 0.94, 0.98, head);
	ROUGHNESS = 0.14;
	SPECULAR = 0.41;
	NORMAL = normalize(mat3(VIEW_MATRIX) * normalize(facing + vec3(slope.x, 0.0, slope.y)));
	RADIANCE = vec4(mix(vec3(0.20, 0.08, 0.03), caramel, glow * 0.35), 1.0);
}

#include "sugar_light.gdshaderinc"
