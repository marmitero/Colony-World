extends RefCounted
## Shared local wind and the short-lived trail used by the grass shader.

const MAX_FOOTFALLS := 8
const RECOVERY_SECONDS := 1.15
const SAMPLE_SECONDS := .13

var time := 0.0
var sampling_time := 0.0
var wind := Vector2(.6,.35)
var footfalls := PackedVector4Array()
var last_positions: Dictionary = {}

func update(delta: float) -> void:
	time += delta
	var heading := .52 + .89*sin(time*.039) + .65*sin(time*.017)
	var strength := .64 + .24*sin(time*.19) + .18*sin(time*.081+.7)
	wind = Vector2.from_angle(heading)*strength
	RenderingServer.global_shader_parameter_set("outdoor_wind",wind)
	sampling_time += delta

func sample(id: String, point: Vector2) -> void:
	var previous: Vector2 = last_positions.get(id,point)
	last_positions[id] = point
	var step := point-previous
	if step.length_squared() < .08 or step.length_squared() > 4.0:
		return
	if footfalls.size() == MAX_FOOTFALLS:
		footfalls.remove_at(0)
	footfalls.append(Vector4(point.x,point.y,step.angle(),time))

func upload(material: ShaderMaterial) -> void:
	while not footfalls.is_empty() and time-footfalls[0].w >= RECOVERY_SECONDS:
		footfalls.remove_at(0)
	if material == null:
		return
	var packed := PackedVector4Array()
	packed.resize(MAX_FOOTFALLS)
	for i in range(footfalls.size()):
		var entry := footfalls[i]
		entry.w = 1.0 - smoothstep(0.0,RECOVERY_SECONDS,time-entry.w)
		packed[i] = entry
	material.set_shader_parameter("footfalls",packed)
	material.set_shader_parameter("footfall_count",footfalls.size())
