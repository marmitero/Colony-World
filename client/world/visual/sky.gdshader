shader_type sky;

uniform bool detailed_clouds = true;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * .1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float cloud_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(i), hash(i + vec2(1,0)), f.x),
		mix(hash(i + vec2(0,1)), hash(i + vec2(1,1)), f.x), f.y);
}

void sky() {
	float up = max(EYEDIR.y, 0.0);
	vec3 hazy = vec3(.67,.78,.78);
	vec3 zenith = vec3(.14,.36,.57);
	vec3 color = mix(hazy, zenith, smoothstep(0.0,.76,up));
	vec3 sun = normalize(vec3(-.45,.58,-.68));
	float facing = max(dot(EYEDIR,sun), 0.0);
	color += vec3(.32,.20,.10) * pow(facing, 13.0);
	if (EYEDIR.y > .01 && !AT_CUBEMAP_PASS) {
		vec2 point = EYEDIR.xz / (up + .22) * 5.8 + vec2(6.1,4.2);
		float clouds = cloud_noise(point)*.72 + cloud_noise(point*2.1)*.28;
		if (detailed_clouds) {
			clouds += .105 * cloud_noise(point*5.3) + .045 * cloud_noise(point*12.2) - .065;
		}
		float cover = smoothstep(.55,.75,clouds) * smoothstep(.02,.19,up);
		vec3 shade = mix(vec3(.61,.69,.72),vec3(1.0,.98,.90),smoothstep(.50,.78,clouds + facing*.15));
		color = mix(color,shade,cover*.91);
	}
	color += vec3(1.0,.82,.51) * smoothstep(.9991,.9996,facing);
	COLOR = color;
}
