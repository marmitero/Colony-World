extends Node3D

const EXCLUDED_LAYER:=1 << 19
const CAPTURE_WIDTH:=416
const CAPTURE_INTERVAL:=1.0/15.0

var capture:SubViewport
var mirror:Camera3D
var coast_material:ShaderMaterial
var water_level:float
var quays:=PackedVector2Array()
var elapsed:=0.0
var frames_since_capture:=0
var active:=false

func setup(material:ShaderMaterial,level:float,docks:Array)->void:
	coast_material=material
	water_level=level
	quays.append(Vector2(9,30))
	for dock in docks:
		quays.append(Vector2(dock["quay"][0],dock["quay"][1]))

func update_reflection(source:Camera3D,delta:float,enabled:bool)->void:
	var eye:=source.global_position
	var nearby:=false
	if enabled and eye.y>water_level+.18:
		for quay in quays:
			if quay.distance_squared_to(Vector2(eye.x,eye.z))<(68.0 if active else 62.0)**2 and coast_in_view(source,quay):
				nearby=true
				break
	if not nearby:
		if active:coast_material.set_shader_parameter("reflect_scene",false)
		active=false
		return
	if capture==null:build_capture()
	elapsed+=delta
	frames_since_capture+=1
	# Do not redraw the world every frame when the renderer is already GPU-bound.
	if active and (elapsed<CAPTURE_INTERVAL or frames_since_capture<3):return
	elapsed=0.0
	frames_since_capture=0

	var size:=source.get_viewport().get_visible_rect().size
	if size.x<2 or size.y<2:return
	var capture_size:=Vector2i(CAPTURE_WIDTH,clampi(roundi(CAPTURE_WIDTH*size.y/size.x),2,640))
	if capture.size!=capture_size:capture.size=capture_size
	mirror.projection=source.projection
	mirror.keep_aspect=source.keep_aspect
	mirror.size=source.size
	mirror.fov=source.fov
	mirror.near=source.near
	mirror.far=minf(source.far,132.0)
	var against_water:=Vector3(1,-1,1)
	var mirrored_eye:=Vector3(eye.x,2.0*water_level-eye.y,eye.z)
	var forward:=-source.global_basis.z*against_water
	var up:=-source.global_basis.y*against_water
	mirror.look_at_from_position(mirrored_eye,mirrored_eye+forward,up)
	# Store the sampled camera so world-space reflections still line up between captures.
	# Rebase on the eye first, so distant ports retain sub-meter precision on GLES.
	var view_rotation:=Transform3D(mirror.global_basis.inverse(),Vector3.ZERO)
	coast_material.set_shader_parameter("reflection_eye",mirrored_eye)
	coast_material.set_shader_parameter("reflection_projection",mirror.get_camera_projection()*Projection(view_rotation))
	coast_material.set_shader_parameter("reflect_scene",true)
	capture.render_target_update_mode=SubViewport.UPDATE_ONCE
	active=true

func coast_in_view(source:Camera3D,quay:Vector2)->bool:
	# All three quays open toward +Z. Test water around them with a small margin.
	var bounds:=source.get_viewport().get_visible_rect().grow(100.0)
	for offset:Vector2 in [Vector2(-22,4),Vector2(0,4),Vector2(22,4),Vector2(0,34),Vector2(0,62)]:
		var point:=Vector3(quay.x+offset.x,water_level,quay.y+offset.y)
		if not source.is_position_behind(point) and bounds.has_point(source.unproject_position(point)):return true
	return false

func build_capture()->void:
	capture=SubViewport.new()
	capture.transparent_bg=true
	capture.positional_shadow_atlas_size=0
	capture.render_target_update_mode=SubViewport.UPDATE_DISABLED
	capture.world_3d=get_world_3d()
	add_child(capture)
	mirror=Camera3D.new()
	mirror.cull_mask=mirror.cull_mask & ~EXCLUDED_LAYER
	capture.add_child(mirror)
	mirror.make_current()
	coast_material.set_shader_parameter("reflection_frame",capture.get_texture())
