shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled, fog_disabled;

uniform bool detail = true;
uniform bool meadow = false;
uniform bool exposed_rock = false;
uniform bool nama_detail = false;
uniform sampler2D nama_sediment_color : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D nama_sediment_surface : filter_linear_mipmap, repeat_enable;
uniform sampler2D nama_rock_color : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D nama_rock_surface : filter_linear_mipmap, repeat_enable;
uniform sampler2D world_grade : filter_linear, repeat_disable;
uniform vec4 world_grade_extent;
uniform float soil : hint_range(0.0, 1.0) = 0.25;
#include "res://world/visual/coast_distance.gdshaderinc"
#include "res://world/visual/daylight.gdshaderinc"
#include "res://world/visual/trail_surface.gdshaderinc"
global uniform vec2 terrain_air_range;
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
	vec3 ground_tint = COLOR.rgb;
	float grade_weight = 0.0;
	float up = abs(normalize(mat3(INV_VIEW_MATRIX)*NORMAL).y);
	if (exposed_rock) {
		float strata = .5+.5*sin(world_position.y*1.92+large*.8);
		vec3 stone = mix(vec3(.49,.47,.44),vec3(.33,.34,.33),strata*.55);
		ground_tint = mix(ground_tint,stone,1.0-smoothstep(.56,.89,up));
	}
	if (use_trails && world_grade_extent.z > 0.0 && world_position.y > -.08) {
		vec2 grade_uv = (point-world_grade_extent.xy)/world_grade_extent.zw;
		float flatness = smoothstep(.69,.9,up);
		vec4 grade = texture(world_grade,grade_uv);
		grade_weight = grade.a*flatness;
		ground_tint = mix(ground_tint,grade.rgb,grade_weight);
	}
	vec3 base = pow(ground_tint, vec3(1.7)) * (.79 + large * .26 + small * .13);
	vec3 moss = base * vec3(.99, 1.13, .80);
	vec3 earth = base * vec3(1.18, .99, .78);
	base = mix(moss, earth, smoothstep(.32, .82, large + .15 * small) * (0.65 + soil * .35));
	if (meadow) {
		float field = sin(point.x*.125 + sin(point.y*.081)*1.4) + .72*cos(point.y*.19-point.x*.087);
		float flecks = .18*sin(point.x*.65+point.y*.44)*cos(point.y*.61-point.x*.21);
		float cover = smoothstep(-1.4,1.44,field+flecks);
		float luma = dot(base,vec3(.2126,.7152,.0722));
		vec3 neutral = luma * vec3(.93,.99,.83);
		vec3 understory = mix(neutral,base,.62) * mix(vec3(.83,.76,.64),vec3(.51,.66,.43),cover);
		float litter = patches(point*2.1)*.57 + patches(point*5.2)*.43;
		base = mix(understory * (.79+.38*litter),base,grade_weight*.8);
	}
	float shore = use_coast ? shore_distance(point) : -20.0;
	if (use_coast) {
		float distance = shore;
		float sand_cover = smoothstep(-14.0,-.7,distance+large*5.2+small*2.7-3.5);
		sand_cover *= 1.0-smoothstep(.18,1.9,world_position.y);
		// Split the straight sand edge into curved patches near the tidal mouth.
		float mouth = 1.0 - smoothstep(11.0, 34.0, length(point - vec2(66.0, 222.0)));
		float marsh_edge = distance + (large - .45) * 9.0 + (small - .5) * 2.6;
		float marsh_sand = smoothstep(-11.5, -2.5, marsh_edge);
		marsh_sand *= 1.0 - smoothstep(.12, 1.5, world_position.y);
		sand_cover = mix(sand_cover, marsh_sand, mouth);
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
	float roughness=.96;
	float path=use_trails ? trail_mask(point) : 0.0;
	if (nama_detail) {
		float distance_fade = 1.0-smoothstep(16.0,35.0,length(VERTEX));
		float amount = distance_fade*(1.0-grade_weight)*smoothstep(.23,.72,large+.10*small);
		amount *= smoothstep(-.2,.06,world_position.y);
		if (use_trails) amount *= 1.0-smoothstep(.08,.62,path);
		if (use_coast) amount *= 1.0-smoothstep(-8.0,-1.6,shore);
		if (amount>.01) {
			vec3 world_normal = normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
			float stone = max(1.0-smoothstep(.68,.84,up),smoothstep(.61,.76,large));
			vec2 cliff_uv = vec2(dot(point,abs(world_normal.x)>abs(world_normal.z)?
				vec2(0,1):vec2(1,0)),world_position.y);
			vec2 uv=point*.63;
			vec2 rock_uv=up<.69 ? cliff_uv*.52 : uv;
			vec3 pigment=vec3(0.0);
			if (stone<.999) pigment += texture(nama_sediment_color,uv).rgb*(1.0-stone);
			if (stone>.001) pigment += texture(nama_rock_color,rock_uv).rgb*stone;
			float luminance = dot(pigment,vec3(.2126,.7152,.0722));
			vec3 mottled = base*(.69 + .70*sqrt(luminance)) + pigment*.095;
			base = mix(base,mottled,amount*.74);
			if (detail) {
				vec3 relief=vec3(0.0);
				if (stone<.999) relief += texture(nama_sediment_surface,uv).rgb*(1.0-stone);
				if (stone>.001) relief += texture(nama_rock_surface,rock_uv).rgb*stone;
				if (up>.78) NORMAL=trail_normal(NORMAL,(relief.rg*2.0-1.0)*amount*.28,VIEW_MATRIX,INV_VIEW_MATRIX);
				roughness=mix(roughness,relief.b,amount*.54);
			}
		}
	}
	if (use_trails) {
		float edge=(large-.5)*.13+(small-.5)*.17;
		float cover=smoothstep(.15,.77,path+edge*smoothstep(.03,.28,path));
		if (cover>.001) {
			cover*=smoothstep(.49,.80,up);
			vec2 uv=point/2.25;
			vec3 surface=texture(sand_surface,uv).rgb;
			float close_fade=1.0-smoothstep(12.0,35.0,length(VERTEX));
			if (detail && close_fade>.001) {
				vec3 eye=mat3(INV_VIEW_MATRIX)*VIEW;
				uv-=eye.xz*(surface.b-.50)*.032*close_fade/max(.26,abs(eye.y));
			}
			vec4 sand=texture(sand_color,uv);
			vec3 grains=sand.rgb*vec3(1.08,.97,.80)*(.79+.26*large+.13*small);
			vec3 imprint=vec3(0.0);
			if (length(VERTEX)<32.0 && trail_print_count>0) imprint=trail_deformation(point);
			grains*=1.0-.32*imprint.z;
			base=mix(base,grains,cover);
			vec2 slopes=(surface.rg*2.0-1.0)*vec2(.86,-.86)+imprint.xy;
			NORMAL=trail_normal(NORMAL,slopes*cover,VIEW_MATRIX,INV_VIEW_MATRIX);
			roughness=mix(roughness,max(.62,sand.a)-imprint.z*.12,cover);
		}
	}
	vec3 sight = world_position-CAMERA_POSITION_WORLD;
	float haze = smoothstep(terrain_air_range.x,terrain_air_range.y,length(sight));
	if (haze>0.0) {
		vec3 ray = normalize(sight);
		EMISSION = (atmospheric_color(ray)+celestial_glow(ray))*haze;
	}
	ALBEDO = moonlit_albedo(base)*(1.0-haze);
	ROUGHNESS = roughness;
}
