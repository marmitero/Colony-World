shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform bool detail = true;
uniform bool boards = false;
uniform float soil : hint_range(0.0, 1.0) = 0.25;
#include "res://world/visual/coast_distance.gdshaderinc"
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
	if (use_coast && !boards) {
		float distance = shore_distance(point);
		float sand_cover = smoothstep(-14.0,-.7,distance+large*5.2+small*2.7-3.5);
		sand_cover *= 1.0-smoothstep(.18,1.9,world_position.y);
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
	if (boards) {
		float seam=smoothstep(.015,.075,abs(fract(UV.x*3.5)-.5));
		float grain=patches(vec2(UV.x*37.0,UV.y*3.1));
		base=mix(vec3(.143,.080,.041),vec3(.34,.214,.127),grain);
		base*=mix(.44,1.0,seam)*(.84+.20*hash(vec2(floor(UV.x*3.5),0.0)));
	}
	ALBEDO = base;
	ROUGHNESS = .96;
}
