shader_type spatial;
render_mode diffuse_burley, specular_disabled;
// Old boards far below the stage. The RGB mask holds warm light, contact shade and
// moonlight for the fixed scenery. Only the train's headlamp needs to move.
uniform sampler2D grain_map : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D loft_light : hint_default_black, filter_linear, repeat_disable;
uniform vec4 headlight = vec4(100.0, 100.0, 1.0, 0.0);
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	float row = floor(p.y / 2.2);
	float shift = fract(sin(row * 12.99) * 437.5) * 9.0;
	float board = floor((p.x + shift) / 11.0);
	float tone = fract(sin(row * 78.2 + board * 37.7) * 981.3);
	float grain = texture(grain_map, vec2(p.x * 0.03 + tone, p.y * 0.22)).b;
	float seam = min(abs(fract(p.y / 2.2) - 0.5) * -2.0 + 1.0, 1.0);
	float crack = smoothstep(0.0, 0.035, seam) * smoothstep(0.0, 0.01, abs(fract((p.x + shift) / 11.0) - 0.0));
	vec3 colour = mix(vec3(0.045, 0.040, 0.085), vec3(0.095, 0.070, 0.115), tone) * mix(0.6, 1.3, grain) * mix(0.25, 1.0, crack);
	vec3 light = texture(loft_light, p * 0.01 + vec2(0.5, 0.55)).rgb;
	vec2 to_lamp = p - headlight.xy;
	vec2 beam = vec2(dot(to_lamp, headlight.zw), dot(to_lamp, vec2(-headlight.w, headlight.z))) * vec2(0.43, 0.88);
	float glow = max(0.0, 1.0 - dot(beam, beam));
	float warmth = (0.72 * light.r + glow * glow) * (1.0 - 0.92 * light.g);
	colour *= (1.0 - 0.88 * light.g) * mix(vec3(1.0), vec3(1.0, 0.7, 0.18), light.r);
	ALBEDO = colour;
	ROUGHNESS = 0.9;
	EMISSION = colour * vec3(0.55, 0.85, 1.7) * (light.b * 4.2 + 0.22);
	EMISSION += vec3(0.72, 0.29, 0.029) * warmth * crack * mix(0.55, 1.06, grain);
}
