extends SceneTree

const World = preload("res://world/bravamar.gd")
const Clock = preload("res://world/visual/daylight.gd")
const WeatherTools = preload("res://ui/weather_tools.gd")
const RPGUI = preload("res://ui/rpg_ui.gd")
const Wind = preload("res://world/visual/outdoor_wind.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var clock := Clock.new()
	var late := Clock.new()
	clock.synchronize(1_781_222_400_000)
	clock.advance(22.0)
	late.synchronize(1_781_222_422_000)
	late.synchronize(1_781_222_421_000)
	clock.sample(clock.anchor)
	late.sample(late.anchor)
	var ok := clock.sun_direction.is_equal_approx(late.sun_direction)
	for i in range(3):
		var compass_angle:=deg_to_rad(float(Wind.AUTOMATIC_BEARINGS[i]))
		var expected:=Vector2(sin(compass_angle),-cos(compass_angle))*1.3
		var start:=i*Wind.SEGMENT_SECONDS
		ok = ok and Wind.automatic_wind(start+30.0).is_equal_approx(expected)
		ok = ok and is_equal_approx(Wind.automatic_wind(start+98.0).length(),1.3)
		ok = ok and Wind.automatic_wind(start+74.999).distance_to(Wind.automatic_wind(start+75.001))<.001
	ok = ok and Wind.automatic_wind(359.999).distance_to(Wind.automatic_wind(360.001))<.001
	var wind := Wind.new()
	wind.update(0.0,clock.anchor)
	var first_cloud := wind.cloud_shift
	wind.update(0.0,late.anchor)
	ok = ok and first_cloud.is_equal_approx(wind.cloud_shift)
	var first_wind := wind.wind
	wind.update(.10,late.anchor+.10)
	var cloud_delta := wind.cloud_shift-first_cloud
	cloud_delta = Vector2(wrapf(cloud_delta.x,-.5,.5),wrapf(cloud_delta.y,-.5,.5))
	ok = ok and cloud_delta.dot(first_wind)>0.0
	var panel := WeatherTools.new()
	root.add_child(panel)
	panel.setup(clock,wind,RPGUI.panel(StyleBoxFlat.new()))
	panel.rate.value=30
	var now:=clock.visual_time()
	var server_now:=clock.anchor
	clock.advance(2.0)
	ok = ok and is_equal_approx(clock.visual_time()-now,60.0)
	ok = ok and is_equal_approx(clock.anchor-server_now,2.0)
	panel.automatic.button_pressed=false
	panel.force.value=150
	panel.bearing.value=0
	var old_cloud:=wind.cloud_shift
	wind.update(.1,clock.visual_time(),clock.preview_rate)
	ok = ok and wind.wind.is_equal_approx(Vector2(0,-1.5))
	ok = ok and wrapf(wind.cloud_shift.y-old_cloud.y,-.5,.5)<0.0
	panel.restore()
	ok = ok and clock.preview_rate==1 and clock.preview_offset==0 and not wind.manual
	panel.queue_free()
	var world := World.new()
	root.add_child(world)
	world.set_process(false)
	# Advance through the same update called while the game is running.
	world.day_cycle.synchronize(1_781_222_400_000)
	world.update_daylight(0.0)
	var initial_direction:Vector3 = world.day_cycle.sun_direction
	for frame in range(90):
		world._process(1.0/30.0)
	ok = ok and initial_direction.angle_to(world.day_cycle.sun_direction)>.001
	var hours := [6.18,12.0,17.48,21.1]
	var daylight_values: Array[float] = []
	var colors: Array[Color] = []
	var args := OS.get_cmdline_user_args()
	var capture := not args.is_empty() and DisplayServer.get_name()!="headless"
	if capture and DirAccess.make_dir_recursive_absolute(args[0])!=OK:
		quit(1)
		return
	if capture and args.size()>1 and args[1]=="nuvens":
		quit(0 if await capture_clouds(world,String(args[0])) and ok else 1)
		return
	world.update_visual_cells(Vector2(9,30),true)
	world.shoreline.focus(Vector2(9,30))
	for hour in hours:
		world.day_cycle.anchor = hour*150.0
		world.day_cycle.target = world.day_cycle.anchor
		world.day_cycle.elapsed = Clock.LIGHT_INTERVAL
		world.outdoor_wind.update(0.0,world.day_cycle.anchor)
		world.update_daylight(1.0)
		daylight_values.append(world.day_cycle.daylight)
		colors.append(world.region_env.fog_light_color)
		if capture:
			world.camera.projection = Camera3D.PROJECTION_PERSPECTIVE
			world.camera.fov = 73
			var eye := Vector3(9,3.8,34)
			var direction:Vector3 = world.day_cycle.sun_direction
			if hour>=21.0:direction=-direction
			direction.y=clampf(direction.y,-.03,.44 if hour>=21.0 else .16)
			world.camera.look_at_from_position(eye,eye+direction)
			for frame in range(4):
				world.coastal_reflection.update_reflection(world.camera,.08,true)
				await process_frame
				await RenderingServer.frame_post_draw
			var path := String(args[0]).path_join("hora-%s.jpg"%hour)
			ok = root.get_texture().get_image().save_jpg(path,.9)==OK and ok
	ok = ok and daylight_values[0]>0.0 and daylight_values[0]<.8
	ok = ok and daylight_values[1]>.99 and daylight_values[2]<.85 and daylight_values[3]<.01
	ok = ok and colors[1].get_luminance()>colors[3].get_luminance()
	ok = ok and world.region_sun.shadow_enabled
	world.set_low_effects(true)
	world.day_cycle.elapsed = Clock.LIGHT_INTERVAL
	world.update_daylight(0.0)
	if capture:
		world.day_cycle.anchor = 17.77*150.0
		world.day_cycle.elapsed = Clock.LIGHT_INTERVAL
		world.outdoor_wind.update(0.0,world.day_cycle.anchor)
		world.update_daylight(0.0)
		var offshore := Vector2(300,400)
		world.shoreline.focus(offshore)
		var eye := Vector3(offshore.x,2.5,offshore.y)
		var direction := world.day_cycle.sun_direction
		world.camera.look_at_from_position(eye,eye+direction)
		world.coastal_reflection.update_reflection(world.camera,.08,false)
		await process_frame
		await RenderingServer.frame_post_draw
		var path := String(args[0]).path_join("mar-aberto-leve.jpg")
		ok = root.get_texture().get_image().save_jpg(path,.9)==OK and ok
		var tools_panel:=WeatherTools.new()
		root.add_child(tools_panel)
		tools_panel.setup(world.day_cycle,world.outdoor_wind,RPGUI.panel(StyleBoxFlat.new()))
		tools_panel.position=Vector2(24,62)
		tools_panel.show()
		tools_panel.rate.value=30
		tools_panel.refresh_status()
		await process_frame
		await RenderingServer.frame_post_draw
		path = String(args[0]).path_join("ferramentas-e04.jpg")
		ok = root.get_texture().get_image().save_jpg(path,.9)==OK and ok
		tools_panel.restore()
		tools_panel.queue_free()
		world.day_cycle.anchor = 21.1*150.0
		world.day_cycle.elapsed = Clock.LIGHT_INTERVAL
		world.update_daylight(0.0)
		var forest:=Vector2(-51.5,-7)
		world.update_visual_cells(forest,true)
		world.shoreline.focus(forest)
		var forest_eye:=Vector3(forest.x,world.ground_at(forest)+1.65,forest.y)
		world.camera.look_at_from_position(forest_eye,forest_eye+Vector3(1,.23,-.10))
		await process_frame
		await RenderingServer.frame_post_draw
		path = String(args[0]).path_join("bosque-noturno.jpg")
		ok = root.get_texture().get_image().save_jpg(path,.9)==OK and ok
	ok = ok and not world.region_sun.shadow_enabled and world.region_sun.directional_shadow_max_distance<=35.0
	world.show_instance("e04-smoke")
	world.update_daylight(0.0)
	ok = ok and not world.sky_dome.visible and world.region_sun.light_energy>.9
	world.show_instance("")
	world.update_daylight(0.0)
	ok = ok and world.sky_dome.visible and world.region_sun.light_energy<.3
	print("E04 luz: ",daylight_values)
	if not ok:push_error("E04 clock, cycle, wind or lighting regression")
	else:print("CW_DAYLIGHT_OK")
	quit(0 if ok else 1)

func capture_clouds(world: Node3D, output: String) -> bool:
	var valley := Vector2(230,160)
	world.update_visual_cells(valley,true)
	world.shoreline.focus(valley)
	var eye := Vector3(valley.x,world.ground_at(valley)+1.65,valley.y)
	world.camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	world.camera.fov = 73
	var headings := [Vector3.FORWARD,Vector3.RIGHT,Vector3.BACK,Vector3.LEFT]
	for hour in [12.0,21.1]:
		var night:bool = hour>18.0
		world.set_low_effects(night)
		world.day_cycle.anchor=hour*150.0
		world.day_cycle.target=world.day_cycle.anchor
		world.day_cycle.elapsed=Clock.LIGHT_INTERVAL
		world.outdoor_wind.update(0.0,world.day_cycle.anchor)
		world.update_daylight(0.0)
		for i in headings.size():
			var direction:Vector3 = headings[i]+Vector3.UP*.40
			world.camera.look_at_from_position(eye,eye+direction)
			await process_frame
			await RenderingServer.frame_post_draw
			var path := output.path_join("varzea-%s-%s.jpg"%[hour,i])
			if root.get_texture().get_image().save_jpg(path,.9)!=OK:
				return false
	print("CW_CLOUD_COVERAGE_CAPTURED")
	return true
