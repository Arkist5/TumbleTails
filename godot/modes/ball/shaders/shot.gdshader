shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;

// One centre line in world space. Each pane spreads the ribbon towards
// its own eye, even while the two cameras are moving or facing each other.
uniform vec4 path[64]; // xyz position, w remaining strength
uniform int samples = 0;
uniform float radius = 0.78;
uniform vec4 team : source_color = vec4(1.);
uniform vec4 stripe : source_color = vec4(1.);
varying float side;
varying float heat;

void vertex() {
	// The two vertices at each step carry their index and side. Collapse
	// any unused pairs onto the last one, keeping the same surface at rest.
	int last = max(0, samples - 1);
	int i = min(int(VERTEX.x + 0.5), last);
	side = VERTEX.y;
	vec4 here = path[i];
	vec3 along = path[min(i + 1, last)].xyz - path[max(i - 1, 0)].xyz;
	vec3 across = cross(along, INV_VIEW_MATRIX[3].xyz - here.xyz);
	float length_sq = dot(across, across);
	across = length_sq > 0.000001 ? across * inversesqrt(length_sq) : INV_VIEW_MATRIX[0].xyz;
	heat = samples < 3 ? 0.0 : here.w;
	float width = 0.74 * radius * (0.25 + 0.75 * heat);
	VERTEX = samples < 3 ? vec3(0.) : here.xyz + across * side * width;
}

void fragment() {
	// Feather the edge of the team colour. Blend the hot centre stripe
	// here so the two layers never swap draw order in the opposite view.
	float x = abs(side);
	float fade = heat * heat;
	float outer = 0.52 * fade * (1. - smoothstep(0.69, 1., x));
	float inner = 0.88 * fade * (1. - smoothstep(0.27, 0.5, x));
	float opacity = inner + outer * (1. - inner);
	ALBEDO = mix(team.rgb, stripe.rgb, inner / max(0.0001, opacity));
	ALPHA = opacity;
}
