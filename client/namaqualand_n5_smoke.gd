extends SceneTree

const World := preload("res://world/bravamar.gd")
const Clock := preload("res://world/visual/daylight.gd")
const DayGrade := preload("res://world/visual/namaqualand_day.gd")
const Hours := [5.38,6.14,7.35,12.0]

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var world:=World.new()
	root.add_child(world)
	world.set_process(false)
	var ok:=true
	var open_sky:=DayGrade.sample(12.0,0.0)
	var dry_sky:=DayGrade.sample(12.0,1.0)
	ok=ok and open_sky[0].is_equal_approx(DayGrade.OpenSky[0])
	ok=ok and dry_sky[1].x>open_sky[1].x and dry_sky[1].y>open_sky[1].y
	var before:=DayGrade.sample(5.38,0.0)
	var sunrise:=DayGrade.sample(6.14,0.0)
	var after:=DayGrade.sample(7.35,0.0)
	ok=ok and before[2].z>before[2].x and after[2].x>after[2].z
	ok=ok and sunrise[2].x>before[2].x and sunrise[2].z>after[2].z
	ok=ok and DayGrade.weight(0.0)==0.0 and DayGrade.weight(17.77)==0.0
	ok=ok and DayGrade.weight(12.0)==1.0

	# Sample both sides of each blend window and follow the actual light into midday.
	for center:float in [4.76,5.60,5.62,6.12,6.34,7.17,7.24,9.75,15.20,17.10]:
		var left:=DayGrade.sample(center-.001,.5)
		var right:=DayGrade.sample(center+.001,.5)
		for band in 3:
			ok=ok and left[band].distance_to(right[band])<.003
		ok=ok and absf(DayGrade.weight(center-.001)-DayGrade.weight(center+.001))<.003
	var day:Array[float]=[]
	var energy:Array[float]=[]
	var fog:Array[float]=[]
	for hour:float in Hours:
		set_hour(world,hour)
		day.append(world.day_cycle.daylight)
		energy.append(world.region_sun.light_energy)
		fog.append(world.region_env.fog_light_color.get_luminance())
	ok=ok and day[0]<day[1] and day[1]<day[2] and day[3]>.99
	ok=ok and fog[0]<fog[1] and fog[1]<fog[2] and fog[3]>.70
	# The fixture reports the single light shared by the moon and sun.
	ok=ok and maxf(energy[0],energy[1])<.3 and minf(energy[2],energy[3])>.9

	world.map_id="muralha"
	world.update_daylight(.5)
	ok=ok and world.nama_dry_light>0.0 and world.nama_dry_light<1.0
	var previous:float=world.nama_dry_light
	world.map_id="bravamar"
	world.update_daylight(.5)
	ok=ok and world.nama_dry_light<previous and world.nama_dry_light>0.0

	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name()!="headless":
		ok=await capture(world,args[0]) and ok
	print("N5 energia solar: ",energy," | luminância da névoa: ",fog)
	if ok:print("CW_NAMAQUALAND_N5_OK")
	else:push_error("N5 transição de luz, névoa ou perfil regional")
	quit(0 if ok else 1)

func set_hour(world:Node3D,hour:float)->void:
	# This cycle provides open daylight for the N5 reference.
	world.day_cycle.anchor=Clock.CYCLE_SECONDS+hour*Clock.CYCLE_SECONDS/24.0
	world.day_cycle.elapsed=Clock.LIGHT_INTERVAL
	world.outdoor_wind.update(0.0,world.day_cycle.anchor)
	world.update_daylight(0.0)

func capture(world:Node3D,output:String)->bool:
	if DirAccess.make_dir_recursive_absolute(output)!=OK:return false
	world.camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	world.camera.fov=68.0
	var coast:=Vector2(9,46)
	var dry:=Vector2(-893,-100)
	for i in Hours.size():
		var point:=dry if i==3 else coast
		world.map_id="muralha" if i==3 else "bravamar"
		world.update_daylight(8.0)
		world.update_visual_cells(point,true)
		world.shoreline.focus(point)
		var eye:=Vector3(point.x,world.ground_at(point)+2.9,point.y)
		var look:=Vector3(.91,.035,-.50) if i<3 else Vector3(.72,.19,.69)
		world.camera.look_at_from_position(eye,eye+look)
		set_hour(world,Hours[i])
		for mode in ["normal","leve"]:
			world.set_low_effects(mode=="leve")
			set_hour(world,Hours[i])
			for frame in 3:
				world.coastal_reflection.update_reflection(world.camera,.08,mode=="normal")
				await process_frame
				await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_jpg(output.path_join("%d-%s.jpg"%[i,mode]),.88)!=OK:
				return false
	return true
