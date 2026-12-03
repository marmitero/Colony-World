shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(.075,.22,.29,1.0);
uniform vec4 glow_color : source_color = vec4(.28,.47,.47,1.0);
uniform float wave_height = .045;
uniform bool shoreline = false;
uniform bool fine_ripples = true;
uniform int profile = 0; // Legacy, river, sea, pond and ocean.
uniform float flow_rate = 0.0;
uniform float sea_level = -.58;
uniform vec4 sheltered_cove = vec4(0.0);
#include "res://world/visual/coast_distance.gdshaderinc"
varying vec3 water_world;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*.1031);
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

float noise_2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0),vec2(1),fract(p));
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}

float cove_shelter(vec2 position) {
	vec2 local = (position-sheltered_cove.xy)/max(vec2(1.0),sheltered_cove.zw);
	return 1.0-smoothstep(.54,1.02,length(local));
}

void vertex() {
	water_world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	vec2 p = water_world.xz;
	float coast_fade = profile==2 ? smoothstep(.5,5.0,UV2.x) : 1.0;
	if (profile==4) { coast_fade = smoothstep(1.0,9.0,shore_distance(p))*mix(1.0,.18,cove_shelter(p)); }
	if (profile==1 && use_coast) {
		float estuary = smoothstep(-4.0,2.6,shore_distance(p));
		VERTEX.y = mix(VERTEX.y,sea_level+.012,estuary);
	}
	VERTEX.y += coast_fade * wave_height * (
		sin(dot(p,vec2(.18,.61))+TIME*1.31) + .40*sin(dot(p,vec2(-.29,.41))+TIME*.92+.7*sin(p.x*.23)));
}

void fragment() {
	vec2 p = water_world.xz;
	float bank = profile==4 ? max(0.0, shore_distance(p)) : profile==0 ? 5.0 : max(0.0,UV2.x);
	float depth = profile==4 ? 7.0*smoothstep(-1.7,18.0,bank) : profile==0 ? 1.3 : max(0.0,UV2.y);
	float shelter = profile==4 ? cove_shelter(p) : 0.0;
	depth *= mix(1.0,.47,shelter);
	vec2 detail_uv = profile==1 ? vec2(UV.x-TIME*flow_rate,UV.y) : p;
	float a;
	float b;
	if (profile==1) {
		a = dot(detail_uv,vec2(.85,2.9))+1.10*sin(detail_uv.x*.83)+1.1*noise_2d(detail_uv*.85);
		b = dot(detail_uv,vec2(1.97,-4.3))+.71*sin(detail_uv.x*1.17+detail_uv.y)+1.4*noise_2d(detail_uv*1.13);
	} else {
		a = dot(p,vec2(.53,1.62))+TIME*1.43+.83*sin(p.x*.65)+1.25*noise_2d(p*.18);
		b = dot(p,vec2(-.93,2.25))+TIME*1.92+.65*sin(p.y*.28)+.88*noise_2d(p*.27);
	}
	float ripple = .60*sin(a)+.40*sin(b);
	if (fine_ripples) ripple += .14*sin(dot(detail_uv,vec2(3.7,-5.8))+TIME*.22+b);
	vec3 wave_normal = mat3(VIEW_MATRIX)*vec3(.075*cos(a),0,.092*cos(b));
	vec3 disturbed = normalize(NORMAL+wave_normal*mix(1.0,.24,shelter));
	float fresnel = pow(1.0-clamp(dot(disturbed,VIEW),0.0,1.0),3.0);
	float surface_glint = smoothstep(.75,.99,ripple)*(.20+.18*fresnel);

	// Use authored bathymetry to attenuate the submerged sediment texture.
	float attenuation = exp(-depth * ((profile==2 || profile==4) ? .73 : 1.24));
	float sediment = noise_2d(p*2.5 + vec2(.057*sin(a),.057*cos(b)));
	float stone = smoothstep(.61,.90,noise_2d(p*5.8)) * .18;
	vec3 bed = mix(vec3(.103,.091,.053),vec3(.26,.22,.129),sediment)+stone*vec3(.6,.55,.40);
	vec3 water = mix(deep_color.rgb,glow_color.rgb,.18+.12*ripple+.32*fresnel);
	water = mix(water,vec3(.085,.28,.26),shelter*.44);
	vec3 tint = mix(water,bed,attenuation*(.90-.47*fresnel));
	float caustic = smoothstep(.67,.98,sin(a+b)*.51+.54*sin(1.53*b-a));
	tint += vec3(.12,.145,.096)*caustic*attenuation*.52;
	tint += vec3(.18,.23,.23)*surface_glint*mix(1.0,.38,shelter);

	float foam = 0.0;
	if (profile==2 || profile==4) {
		float swell = sin(bank*1.24+TIME*1.55+noise_2d(p*.06)*3.8);
		float beach_rim = 1.0-smoothstep(.1,3.2,bank);
		float breaking = smoothstep(.7,2.7,bank)*(1.0-smoothstep(3.8,9.2,bank));
		foam = (beach_rim*.83+breaking*.72)*smoothstep(.28,.94,swell+.46*noise_2d(p*.74+TIME*.1));
	} else if (profile==1) {
		float flecks = noise_2d(detail_uv*vec2(2.2,5.2));
		float channel_centre = smoothstep(.13,.95,bank);
		foam = smoothstep(.65,.91,flecks) * smoothstep(.55,.96,ripple) * (.27+.19*channel_centre);
		foam += (1.0-smoothstep(.08,.42,bank)) * smoothstep(.5,.84,flecks)*.31;
	} else if (shoreline) {
		float edge = 26.5+1.8*sin(p.x*.12)+.9*sin(p.x*.26+1.2);
		foam=(1.0-smoothstep(.1,.62,abs(p.y-edge-.57)))*smoothstep(.48,.96,ripple);
	}
	if (profile==1 && use_coast) {
		float outlet = shore_distance(p);
		if (outlet>3.5) { discard; }
		float mix_tide = smoothstep(-2.5,3.5,outlet);
		tint = mix(tint,vec3(.17,.32,.32),mix_tide);
		foam *= 1.0-mix_tide;
	}
	ALBEDO=mix(tint,vec3(.63,.74,.69),foam*.68*mix(1.0,.36,shelter));
	NORMAL=disturbed;
	ROUGHNESS=mix(.31,.66,foam)+.09*shelter;
	SPECULAR=.22;
}
