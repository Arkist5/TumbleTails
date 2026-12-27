shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://front/camera/foreground.gdshaderinc"

uniform sampler3D strands : repeat_enable, filter_linear_mipmap;
instance uniform vec4 ring = vec4(.0,.0,1.,.0); // pivot xz and forward xz
instance uniform float warn = 0.;
instance uniform float heat = 0.;
instance uniform float grow = 0.;
instance uniform vec4 glow = vec4(0.); // heart direction, chapter beat, brightness
varying vec3 local;
varying flat int finish;
varying float allowance;

void vertex() {
	local = VERTEX;
	allowance = COLOR.a;
	finish = int(round(UV.y));
}

// A row of stitches separates from its shadow. It stays sewn to the
// drawer even after it turns a quarter circle and falls over the edge.
float tear(vec2 p, float t) {
	float fold = p.y * 2.25;
	float jag = sin(fold)*.21 + sin(fold*2.8)*.072 + sin(fold*5.9)*.031;
	float seam = abs(p.x - jag);
	float edge = 1.-smoothstep(.018,.058,seam);
	float thread = step(seam,.142) * step(.2,fract(p.y*4.9));
	return max(edge,.78*thread) * (1.-smoothstep(.0,.6,p.y+3.8-8.*t));
}

void fragment() {
	if (!IN_SHADOW_PASS && in_the_way(VERTEX,FRAGCOORD.xy,CAMERA_VISIBLE_LAYERS,VIEW_MATRIX[1].xyz)) {
		discard;
	}
	bool gilt = finish == 3;
	bool lamp = finish == 5;
	bool plush = finish < 2 || finish == 4;
	vec3 home = vec3(local.xz + ring.xy,local.y);
	float age = 1. - smoothstep(12.,42.,length(VERTEX));
	float fibre = texture(strands,home*3.04).g - .5;
	float cut = UV2.y;
	vec2 weave = mat2(vec2(cos(cut),sin(cut)),vec2(-sin(cut),cos(cut))) * home.xy;
	float rib = sin(76.*weave.x)*cos(78.*weave.y)*.15;
	float bump = (fibre + rib) * age * smoothstep(.0,.024,UV.x);
	vec3 dye = COLOR.rgb * (.63 + .37 * UV2.x);
	dye *= 1. + bump * .28;
	float grazing = 1.-max(.0,dot(VIEW,NORMAL));
	if (plush) {
		dye += vec3(.9,.715,1.) * grazing*grazing * (.072 + bump*.013);
	}
	vec3 lit = lamp ? dye * (1.04+.62*grow) : vec3(.0);
	// A turquoise hem signals the heart's lane. A flashing scarlet
	// border and a widening split always take precedence over it.
	if (local.y > -.47 && (warn > 0. || heat > 0.)) {
		float line = smoothstep(.19,.91,allowance);
		vec3 origin = vec3(.018,.96,.73);
		float ready = line * heat;
		dye = mix(dye,origin,.62*ready);
		lit += origin * ready * 1.68;
		if (warn > 0.) {
			vec2 radius = ring.zw;
			vec2 along = vec2(dot(local.xz,vec2(radius.y,-radius.x)),dot(local.xz,radius));
			float damage = tear(along,warn);
			float pulse = .66+.34*cos(TAU*(warn*2.+warn*warn*3.));
			vec3 danger = mix(vec3(1.,.18,.033),vec3(.91,.026,.032),warn);
			float lid = smoothstep(-.265,-.076,local.y);
			float fade = smoothstep(.0,.105,warn) * lid;
			dye = mix(dye,danger,clamp(fade*(.26+.32*warn+.41*line),.0,1.));
			lit += danger * fade * pulse * (.13+line*1.83);
			lit += vec3(1.,.737,.252) * damage * fade * (1.+.94*warn);
		}
	}
	// Chase lights run along the two safe arcs around the king's back.
	// A pulse crosses stationary chevrons so the route stays legible at rest.
	if (glow.w > 0. && local.y > -.13) {
		float width = abs(length(local.xz) - 3.412);
		if (width < .446) {
			float path = acos(clamp(dot(normalize(local.xz),glow.xy),-1.,1.)) * 3.412;
			float stamp = abs(fract((path - .73 * width) * .945) - .5);
			float v = max(stamp - .117,width - .309);
			float end = smoothstep(.59,1.27,path) * (1. - smoothstep(10.23,10.66,path));
			float bound = end * glow.w;
			float pulse = .69 + .31 * cos(path * 1.979 + glow.z * 9.55);
			float tip = bound * (1. - smoothstep(-.018,.024,v));
			dye = mix(dye,vec3(.012,.046,.106),bound * (1. - smoothstep(.051,.093,v)));
			vec3 mint = mix(vec3(.046,.737,.635),vec3(.466,1.,.81),pulse);
			dye = mix(dye,mint,tip);
			lit += mint * tip * pulse * 1.47;
		}
	}
	ALBEDO = dye;
	EMISSION = lit;
	AO = .44+.56*UV2.x;
	AO_LIGHT_AFFECT = .28;
	METALLIC = gilt ? .69 : .0;
	ROUGHNESS = plush ? .82 - bump*.2 : (gilt ? .314 : .251);
	SPECULAR = plush ? .239 : .47;
}
