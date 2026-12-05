shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

varying vec3 world_position;

float mottling(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * .1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 masonry(vec2 p) {
	vec2 course = p / vec2(.71, .32);
	course.x += mod(floor(course.y), 2.0) * .5;
	vec2 tile = floor(course);
	vec2 cell = fract(course);
	float joints = min(min(cell.x,1.0-cell.x) * 2.2, min(cell.y,1.0-cell.y));
	float grout = 1.0 - smoothstep(.035, .085, joints);
	float shade = mottling(tile);
	float grit = mottling(floor(p*52.0));
	vec3 stone = mix(vec3(.21,.202,.181), vec3(.38,.365,.324), shade);
	stone *= .91 + .17 * grit;
	return mix(stone, vec3(.14,.138,.12), grout * .85);
}

void fragment() {
	vec3 axis = abs(mat3(INV_VIEW_MATRIX) * NORMAL);
	vec3 along_x = masonry(world_position.zy);
	vec3 along_z = masonry(world_position.xy);
	vec3 cap = masonry(world_position.xz * .79);
	float slope = smoothstep(.28,.75,axis.y);
	float corner = smoothstep(-.14,.14,axis.z-axis.x);
	float stain = .96 + .09*sin(world_position.y*.91+world_position.z*.32);
	ALBEDO = mix(mix(along_x,along_z,corner), cap, slope) * stain;
	ROUGHNESS = .94;
}
