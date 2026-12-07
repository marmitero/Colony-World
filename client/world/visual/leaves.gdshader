shader_type spatial;
render_mode cull_disabled, diffuse_burley;

#include "res://world/visual/wind.gdshaderinc"
#include "res://world/visual/daylight.gdshaderinc"

uniform sampler2D leaf_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 leaf_color : source_color = vec4(1.0);
uniform float wind_strength = 1.0;
uniform vec2 canopy_range = vec2(.72,3.8);
uniform float bend_strength = .20;
uniform bool woody_plant = false;
varying float canopy_height;
varying float canopy_variation;

void vertex() {
	vec2 root = MODEL_MATRIX[3].xz;
	float height = max(VERTEX.y, 0.0);
	float crown = smoothstep(canopy_range.x, canopy_range.y, height);
	canopy_height = woody_plant ? crown : smoothstep(.62,4.6,height);
	vec3 world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	canopy_variation = .5 + .5*sin(dot(world,vec3(.83,1.08,-.75)) + sin(root.x*.40));
	float flutter = .90 + .10 * sin(TIME * 3.2 + height * 1.8);
	VERTEX.xz += local_bend(MODEL_MATRIX, wind_at(root) * (bend_strength * wind_strength * crown * flutter));
}

void fragment() {
	vec4 leaf = texture(leaf_texture,UV) * leaf_color;
	vec3 shade = mix(vec3(.70,.78,.59),vec3(1.05,1.04,.82),canopy_height);
	shade *= mix(.85,1.11,canopy_variation);
	float luminance = dot(leaf.rgb,vec3(.2126,.7152,.0722));
	vec3 muted_leaf = mix(luminance*vec3(.92,1.02,.77),leaf.rgb,.71);
	vec3 pigment = woody_plant ? leaf.rgb * mix(.86,1.07,canopy_variation) : muted_leaf * shade * .82;
	ALBEDO = moonlit_albedo(pigment);
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = .22;
	ROUGHNESS = .91;
}

void light() {
	float facing = dot(NORMAL,LIGHT);
	float diffuse = .17 + .69 * max(0.0,facing) + .13 * max(0.0,-facing);
	float transmission = pow(max(0.0,dot(-VIEW,LIGHT)),2.75)
		* (.11 + .19 * canopy_height) * sky_daylight;
	DIFFUSE_LIGHT += (vec3(diffuse) + vec3(1.09,1.0,.52) * transmission)
		* ATTENUATION * LIGHT_COLOR / PI;
}
