shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, fog_disabled;

#define WATER_OCEAN
#include "res://world/visual/water_surface.gdshaderinc"
