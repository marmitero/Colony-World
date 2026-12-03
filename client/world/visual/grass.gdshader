shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform float wind_strength = 1.0;
varying float tip;

void vertex() {
	tip = clamp(VERTEX.y * 2.15,0.0,1.0);
	float gust = sin(TIME*1.8 + dot(MODEL_MATRIX[3].xz,vec2(.28,.20)));
	VERTEX.x += tip * tip * gust * .18 * wind_strength;
	VERTEX.z += tip * tip * sin(TIME*2.4+MODEL_MATRIX[3].z*.2)*.10 * wind_strength;
}

void fragment() {
	ALBEDO = COLOR.rgb * mix(vec3(.48,.59,.41),vec3(1.18,1.13,.85),tip);
	ROUGHNESS = .96;
	BACKLIGHT = COLOR.rgb * .16;
}
