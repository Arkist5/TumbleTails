shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "cotton.gdshaderinc"
// Never cleared for the view, such as a snowball with a player inside it.
instance uniform bool whole = false;

void vertex() {
	loom = VERTEX;
	fibre = UV.x;
	fabric = int(round(UV.y));
	shade = UV2.x;
	sew_vertex(VERTEX,NORMAL,COLOR,heat,seagoing);
}

void fragment() {
	if (!whole && !IN_SHADOW_PASS && in_the_way(VERTEX,FRAGCOORD.xy,CAMERA_VISIBLE_LAYERS,VIEW_MATRIX[1].xyz)) {
		discard;
	}
	vec3 hair = texture(strands,loom*(seagoing ? 4.84 : 3.39)).rgb;
	float age = 1. - smoothstep(10.,38.,length(VERTEX));
	float height = .49*hair.r + .51*hair.b;
	bool fuzzy = fabric <= 1 || fabric == 4;
	float wet = seagoing ? 1. : 0.;
	float rough = fuzzy ? .85-wet*.29 : (fabric==3 ? .285 : .193);
	float grain = fuzzy ? .29 : .041;
	float thread = .5 + .5*sin(22.*UV2.y);
	float pattern = fabric == 1 ? .67*height+.33*thread : height;
	float noise = age*grain*(pattern-.5);
	vec3 base = dye(COLOR.rgb,fabric,shade,fibre,pattern-.64) * (1.+noise);
	float rim = 1.-clamp(dot(VIEW,NORMAL),0.,1.);
	if (fuzzy) {
		float glint = rim*rim;
		base *= mix(vec3(1.),vec3(.81,.91,.97),wet);
		base += vec3(.33,.46,.61)*glint*wet*.293;
		EMISSION = base*glint*(.18+.3*wet);
		BACKLIGHT = base*.068;
	} else if (fabric == 5) {
		EMISSION = base*.981;
	}
	ALBEDO = mix(base,glow.rgb,glow.a);
	EMISSION += glow.rgb*glow.a*.44;
	ROUGHNESS = clamp(rough-noise*.43,.1,1.);
	METALLIC = fabric==3 ? .816 : .0;
	SPECULAR = fuzzy ? .26+.25*wet : .533;
	AO = .39+.61*shade;
	AO_LIGHT_AFFECT = .22;
}
