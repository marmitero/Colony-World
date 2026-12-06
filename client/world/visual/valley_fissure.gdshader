shader_type spatial;
render_mode cull_disabled, unshaded;

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}

void fragment() {
	vec2 p = world_position.xz;
	float filament = .52+.48*sin(dot(p,vec2(18.1,11.7))+sin(p.y*16.0)*.86);
	float current = .65+.20*sin(p.x*1.35+p.y*.73+TIME*.57);
	ALBEDO = mix(vec3(.30,.066,.014),vec3(.82,.30,.062),filament*current);
}
