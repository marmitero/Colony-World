// Shared terrain material. A tile table keeps the world mask small at 0.5 m per texel.
uniform bool use_trails = false;
uniform sampler2D trail_atlas : filter_linear, repeat_disable;
uniform sampler2D trail_tiles : filter_nearest, repeat_disable;
uniform vec4 trail_extent;
uniform float trail_padding;
uniform sampler2D sand_color : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D sand_surface : filter_linear_mipmap, repeat_enable;
uniform vec4 trail_prints[24];
uniform int trail_print_count = 0;

float trail_mask(vec2 point) {
	vec2 grid = (point-trail_extent.xy)/trail_extent.z;
	ivec2 tile = ivec2(floor(grid));
	ivec2 count = textureSize(trail_tiles,0);
	if (any(lessThan(tile,ivec2(0))) || any(greaterThanEqual(tile,count))) {
		return 0.0;
	}
	vec3 page = texelFetch(trail_tiles,tile,0).rgb;
	if (page.b<.5) return 0.0;
	float blocks = trail_extent.w;
	vec2 atlas_pixel = round(page.rg*255.0)*(blocks+2.0*trail_padding) + vec2(trail_padding) + fract(grid)*blocks;
	return texture(trail_atlas,atlas_pixel/vec2(textureSize(trail_atlas,0))).r;
}

vec3 trail_deformation(vec2 point) {
	vec3 imprint = vec3(0.0);
	for (int i=0; i<trail_print_count; i++) {
		vec4 step = trail_prints[i];
		vec2 delta = point-step.xy;
		if (dot(delta,delta)>.047) continue;
		vec2 forward = vec2(cos(step.z),sin(step.z));
		vec2 left = vec2(-forward.y,forward.x);
		vec2 local = vec2(dot(delta,left),dot(delta,forward));
		vec2 toe = (local-vec2(0.0,.060))/vec2(.064,.104);
		vec2 heel = (local+vec2(.006,.069))/vec2(.049,.071);
		float t=length(toe);
		float h=length(heel);
		float outline=min(t,h);
		float inner=(1.0-smoothstep(.66,1.0,outline))*step.w;
		float ridge=smoothstep(.59,.95,outline)*(1.0-smoothstep(1.0,1.22,outline))*step.w;
		vec2 radial=normalize((t<h ? toe : heel)+vec2(.0001));
		imprint.xy -= (left*radial.x+forward*radial.y)*ridge*.83;
		imprint.z=max(imprint.z,inner);
	}
	return imprint;
}

vec3 trail_normal(vec3 normal, vec2 slope, mat4 view, mat4 inverse_view) {
	vec3 up=normalize(mat3(inverse_view)*normal);
	vec3 across=normalize(vec3(1.0,-up.x/max(.25,up.y),0.0));
	vec3 forward=normalize(cross(across,up));
	return normalize(mat3(view)*normalize(up+across*slope.x+forward*slope.y));
}
