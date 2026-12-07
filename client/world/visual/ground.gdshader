shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled, fog_disabled;

uniform bool detail = true;
uniform bool meadow = false;
uniform float soil : hint_range(0.0, 1.0) = 0.25;
#include "res://world/visual/coast_distance.gdshaderinc"
#include "res://world/visual/daylight.gdshaderinc"
global uniform vec2 terrain_air_range;
varying vec3 world_position;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * .1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float patches(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(i), hash(i + vec2(1,0)), f.x),
		mix(hash(i + vec2(0,1)), hash(i + vec2(1,1)), f.x), f.y);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 point = world_position.xz;
	float large = patches(point * .115);
	float small = patches(point * .61);
	vec3 base = pow(COLOR.rgb, vec3(1.7)) * (.79 + large * .26 + small * .13);
	vec3 moss = base * vec3(.99, 1.13, .80);
	vec3 earth = base * vec3(1.18, .99, .78);
	base = mix(moss, earth, smoothstep(.32, .82, large + .15 * small) * (0.65 + soil * .35));
	if (meadow) {
		float field = sin(point.x*.125 + sin(point.y*.081)*1.4) + .72*cos(point.y*.19-point.x*.087);
		float flecks = .18*sin(point.x*.65+point.y*.44)*cos(point.y*.61-point.x*.21);
		float cover = smoothstep(-1.4,1.44,field+flecks);
		float luma = dot(base,vec3(.2126,.7152,.0722));
		vec3 neutral = luma * vec3(.93,.99,.83);
		vec3 understory = mix(neutral,base,.62) * mix(vec3(.83,.76,.64),vec3(.51,.66,.43),cover);
		float litter = patches(point*2.1)*.57 + patches(point*5.2)*.43;
		base = understory * (.79+.38*litter);
	}
	if (use_coast) {
		float distance = shore_distance(point);
		float sand_cover = smoothstep(-14.0,-.7,distance+large*5.2+small*2.7-3.5);
		sand_cover *= 1.0-smoothstep(.18,1.9,world_position.y);
		// Split the straight sand edge into curved patches near the tidal mouth.
		float mouth = 1.0 - smoothstep(11.0, 34.0, length(point - vec2(66.0, 222.0)));
		float marsh_edge = distance + (large - .45) * 9.0 + (small - .5) * 2.6;
		float marsh_sand = smoothstep(-11.5, -2.5, marsh_edge);
		marsh_sand *= 1.0 - smoothstep(.12, 1.5, world_position.y);
		sand_cover = mix(sand_cover, marsh_sand, mouth);
		float wet = 1.0-smoothstep(-1.7,5.0,abs(distance+1.3));
		vec3 sand = mix(vec3(.32,.25,.155),vec3(.205,.158,.10),wet*.65);
		sand *= .87+.25*small+.12*large;
		base = mix(base,sand,sand_cover);
	}
	if (detail) {
		float close_fade = 1.0 - smoothstep(13.0, 44.0, length(VERTEX));
		float grain = patches(point * 16.0) * .58 + patches(point * 4.2) * .42;
		base *= mix(1.0, .84 + grain * .31, close_fade);
	}
	vec3 sight = world_position-CAMERA_POSITION_WORLD;
	float haze = smoothstep(terrain_air_range.x,terrain_air_range.y,length(sight));
	if (haze>0.0) {
		vec3 ray = normalize(sight);
		EMISSION = (atmospheric_color(ray)+celestial_glow(ray))*haze;
	}
	ALBEDO = moonlit_albedo(base)*(1.0-haze);
	ROUGHNESS = .96;
}
