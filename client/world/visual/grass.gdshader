shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

#include "res://world/visual/wind.gdshaderinc"
#include "res://world/visual/daylight.gdshaderinc"

uniform float wind_strength = 1.0;
uniform vec4 footfalls[8];
uniform int footfall_count = 0;
varying float tip;

void vertex() {
	tip = clamp(VERTEX.y * 2.15, 0.0, 1.0);
	vec2 root = MODEL_MATRIX[3].xz;
	vec2 bend = wind_at(root) * (.21 * wind_strength);
	vec2 pressure = vec2(0.0);
	float flatten = 0.0;
	for (int i = 0; i < footfall_count; i++) {
		vec4 step = footfalls[i];
		vec2 away = root - step.xy;
		float weight = step.w * (1.0 - smoothstep(.17, 1.04, length(away)));
		if (weight > flatten) {
			vec2 heading = vec2(cos(step.z), sin(step.z));
			pressure = weight * (.25 * heading + .16 * away);
			flatten = weight;
		}
	}
	VERTEX.xz += tip * tip * local_bend(MODEL_MATRIX, bend + pressure);
	VERTEX.y *= 1.0 - tip * flatten * .38;
}

void fragment() {
	ALBEDO = moonlit_albedo(COLOR.rgb * mix(vec3(.54,.62,.46),vec3(1.15,1.11,.90),tip));
	ROUGHNESS = .96;
	BACKLIGHT = COLOR.rgb * .16;
}
