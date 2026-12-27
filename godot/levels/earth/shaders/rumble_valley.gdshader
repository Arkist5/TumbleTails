shader_type spatial;
render_mode diffuse_lambert, shadows_disabled;

// The country far below. Vertex colour: r land (0 is river), g woods, b a tone. Cloud shadows wander over it.
uniform sampler2D cloud_map : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D moss_map : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 meadow : source_color = vec3(0.42, 0.62, 0.22);
uniform vec3 field : source_color = vec3(0.72, 0.72, 0.32);
uniform vec3 wood : source_color = vec3(0.13, 0.33, 0.19);
uniform vec3 water : source_color = vec3(0.34, 0.68, 0.84);
uniform vec3 haze : source_color = vec3(0.66, 0.84, 0.93);
varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float leaf = texture(moss_map, at.xz * 0.045).z;
	// Fields: a patchwork of plots, each its own green or gold, with hedges between them.
	vec2 plot = at.xz * 0.055 + vec2(at.z, -at.x) * 0.021;
	vec2 which = floor(plot);
	vec2 inside = abs(fract(plot) - 0.5);
	float kind = fract(sin(dot(which, vec2(12.99, 78.23))) * 43758.5);
	float farmed = smoothstep(0.35, 0.65, COLOR.b) * (1.0 - smoothstep(0.05, 0.3, COLOR.g));
	float rows = 0.93 + 0.07 * sin(dot(at.xz, vec2(sin(kind * 6.0), cos(kind * 6.0))) * 3.2);
	vec3 land = mix(meadow, field, smoothstep(0.35, 1.0, kind) * farmed) * mix(0.82, 1.15, leaf) * mix(1.0, rows, farmed);
	land = mix(land, wood * 1.25, 0.4 * farmed * smoothstep(0.44, 0.485, max(inside.x, inside.y)));
	float trees = smoothstep(0.35, 0.65, COLOR.g + (leaf - 0.5) * 0.7);
	land = mix(land, wood * mix(0.55, 1.5, leaf), trees);
	float shore = smoothstep(0.35, 0.6, COLOR.r);
	land = mix(vec3(0.80, 0.76, 0.56), land, smoothstep(0.5, 0.95, COLOR.r));
	vec3 colour = mix(water, land, shore);
	float cloud = texture(cloud_map, at.xz * 0.0065 + vec2(TIME * 0.0035, TIME * 0.0012)).z;
	colour *= mix(1.0, 0.62, smoothstep(0.42, 0.66, cloud));
	float away = smoothstep(30.0, 260.0, length(at.xz - vec2(0.0, 12.0)));
	ALBEDO = colour * (1.0 - away * 0.75);
	EMISSION = haze * (0.04 + away * 0.50);
	ROUGHNESS = mix(0.25, 1.0, shore);
	SPECULAR = mix(0.5, 0.0, shore);
}
