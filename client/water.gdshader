shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(.075,.22,.29,1.0);
uniform vec4 glow_color : source_color = vec4(.28,.47,.47,1.0);
uniform float wave_height = .045;
uniform bool shoreline = false;
uniform bool fine_ripples = true;
varying vec3 water_world;

void vertex() {
	water_world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	vec2 p = water_world.xz;
	VERTEX.y += wave_height * (sin(dot(p,vec2(.71,.37))+TIME*1.25) + sin(dot(p,vec2(-.42,.96))-TIME*.94)*.55);
}

void fragment() {
	vec2 p = water_world.xz;
	float a = dot(p,vec2(1.16,.83)) + TIME*1.45 + .63*sin(p.y*.63-TIME*.69);
	float b = dot(p,vec2(-.53,2.12)) - TIME*1.72 + .41*cos(p.x*.58+TIME*.81);
	float ripple = sin(a)*.57 + sin(b)*.43;
	if (fine_ripples) ripple += .18*sin(dot(p,vec2(3.6,-3.2)) + TIME*2.4 + sin(b));
	vec3 wave_normal = mat3(VIEW_MATRIX) * vec3(.19*cos(a),0.0,.12*cos(b));
	vec3 disturbed = normalize(NORMAL + wave_normal);
	float fresnel = pow(1.0-clamp(dot(disturbed,VIEW),0.0,1.0),3.5);
	float glint = smoothstep(.70,.98,ripple)*(.22+.25*fresnel);
	vec3 tint = mix(deep_color.rgb,glow_color.rgb,.18+.15*ripple+.22*fresnel);
	tint += vec3(.19,.25,.24)*glint;
	if (shoreline) {
		float bank = 26.5 + 1.8*sin(p.x*.12) + .9*sin(p.x*.26+1.2);
		float foam_dist = p.y-bank;
		float foam = (1.0-smoothstep(.0,.55,abs(foam_dist-.64-.42*sin(p.x*1.3+TIME*1.6))));
		foam *= smoothstep(.32,.69,.5+.5*sin(a+b));
		tint = mix(tint,vec3(.75,.87,.81),foam*.68);
	}
	ALBEDO = tint;
	NORMAL = disturbed;
	ROUGHNESS = .46;
	SPECULAR = .18;
}
