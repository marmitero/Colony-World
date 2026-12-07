shader_type spatial;
render_mode cull_disabled, specular_disabled;

#include "res://world/visual/wind.gdshaderinc"
#include "res://world/visual/daylight.gdshaderinc"

global uniform vec2 meadow_focus;
uniform float wind_strength = 1.0;
uniform vec2 fade_range = vec2(30,46);
uniform vec4 footfalls[8];
uniform int footfall_count = 0;
varying float tip;
varying float variation;
varying float flower_part;

void vertex() {
	flower_part = UV.x;
	tip = max(UV.y, clamp(VERTEX.y * 1.45, 0.0, 1.0));
	vec2 root = MODEL_MATRIX[3].xz;
	float range = length(root - meadow_focus);
	float fade = smoothstep(fade_range.x, fade_range.y, range);
	variation = .5 + .5 * sin(dot(root, vec2(3.53,-4.96)));
	vec2 bend = wind_at(root) * (.28 * wind_strength);
	vec2 pressure = vec2(0.0);
	float flatten = 0.0;
	if (range < 19.0) {
		for (int i = 0; i < footfall_count; i++) {
			vec4 step = footfalls[i];
			vec2 away = root - step.xy;
			float weight = step.w * (1.0 - smoothstep(.15, 1.05, length(away)));
			if (weight > flatten) {
				vec2 heading = vec2(cos(step.z), sin(step.z));
				pressure = weight * (.23 * heading + .19 * away);
				flatten = weight;
			}
		}
	}
	float fade_size = 1.0 - smoothstep(variation*.41, .55+variation*.43, fade);
	VERTEX.xz += tip * tip * local_bend(MODEL_MATRIX, bend + pressure);
	VERTEX.y *= 1.0 - tip * flatten * .47;
	VERTEX *= fade_size;
}

void fragment() {
	vec3 root_color = vec3(.40,.48,.34);
	vec3 young_tip = vec3(1.09,1.11,.87);
	vec3 dry_tip = vec3(1.24,1.13,.83);
	vec3 blade = mix(root_color,mix(young_tip,dry_tip,variation),smoothstep(.03,.88,tip));
	vec3 pigment = COLOR.rgb * blade;
	if (flower_part > .80) {
		pigment = COLOR.rgb*mix(.76,.94,variation);
	} else if (flower_part > .50) {
		pigment = vec3(.86,.52,.095);
	} else if (flower_part > .12) {
		pigment = vec3(.32,.43,.17);
	}
	ALBEDO = moonlit_albedo(pigment);
	ROUGHNESS = .95;
}

void light() {
	float normal_light = dot(NORMAL,LIGHT);
	float diffuse = .22 + .55 * abs(normal_light);
	float transmission = pow(max(0.0,dot(-VIEW,LIGHT)),2.4) * (.07+.31*tip) * sky_daylight;
	DIFFUSE_LIGHT += (vec3(diffuse) + vec3(1.19,.99,.67) * transmission)
		* ATTENUATION * LIGHT_COLOR / PI;
}
