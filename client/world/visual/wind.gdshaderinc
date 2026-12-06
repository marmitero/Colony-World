global uniform vec2 outdoor_wind;

vec2 wind_at(vec2 point) {
	float phase = dot(point, vec2(.19, .13));
	float gust = .80 + .20 * sin(TIME * 1.4 - phase) + .09 * sin(TIME * 2.8 - phase * .61);
	return outdoor_wind * gust;
}

vec2 local_bend(mat4 model, vec2 world_bend) {
	return vec2(dot(model[0].xz, world_bend) / max(dot(model[0].xz, model[0].xz), .001),
		dot(model[2].xz, world_bend) / max(dot(model[2].xz, model[2].xz), .001));
}
