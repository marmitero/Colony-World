shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

varying vec3 world_position;

float hash(vec3 p) {
	vec3 q = fract(p * .1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise_field(vec3 p) {
	vec3 i = floor(p);
	vec3 f = smoothstep(vec3(0.0), vec3(1.0), fract(p));
	float lower = mix(mix(hash(i), hash(i+vec3(1,0,0)), f.x), mix(hash(i+vec3(0,1,0)), hash(i+vec3(1,1,0)), f.x), f.y);
	float upper = mix(mix(hash(i+vec3(0,0,1)), hash(i+vec3(1,0,1)), f.x), mix(hash(i+vec3(0,1,1)), hash(i+vec3(1,1,1)), f.x), f.y);
	return mix(lower, upper, f.z);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 p = world_position;
	float surface = noise_field(p * 1.1);
	float grit = noise_field(p * 9.5);
	float beds = p.y * 2.8 + p.x * .6 + p.z * .25 + surface * 1.22;
	float layers = smoothstep(.08,.27,abs(fract(beds)-.51));
	vec3 low = vec3(.17,.159,.148);
	vec3 high = vec3(.33,.314,.281);
	ALBEDO = mix(low, high, surface) * (.76 + .24*layers + .15*grit);
	ROUGHNESS = .95;
}
