extends SceneTree

const World := preload("res://world/bravamar.gd")
const Avatar := preload("res://avatar_visual.gd")
const Clock := preload("res://world/visual/daylight.gd")
const Weather := preload("res://world/visual/namaqualand_night.gd")

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var world:=World.new()
	root.add_child(world)
	world.set_process(false)
	var ok:=avatar_has_diffuse_materials({}) and avatar_has_diffuse_materials({"outfit":"ocean","skin":"warm"})

	# Compare matching solar times in different weather cycles.
	set_hour(world,10.0,1)
	var clear_sun:float=world.region_sun.light_energy
	var clear_shadow:float=world.region_sun.shadow_opacity
	ok=ok and world.day_cycle.cloud_cover<.10
	set_hour(world,10.0,2)
	var overcast_sun:float=world.region_sun.light_energy
	ok=ok and world.day_cycle.cloud_cover>.90
	ok=ok and overcast_sun<clear_sun*.80 and world.region_sun.shadow_opacity<clear_shadow*.55

	set_hour(world,20.15,2)
	var moon:float=world.region_sun.light_energy
	var moon_fog:float=world.region_env.fog_light_color.get_luminance()
	ok=ok and world.day_cycle.daylight<.01 and world.region_sun.shadow_enabled
	world.set_low_effects(true)
	set_hour(world,20.15,2)
	ok=ok and not world.region_sun.shadow_enabled
	ok=ok and is_equal_approx(world.region_sun.light_energy,moon)
	set_hour(world,20.15,0)
	var cloudy_moon:float=world.region_sun.light_energy
	ok=ok and cloudy_moon<moon*.70 and moon_fog>.15
	ok=ok and world.region_env.ambient_light_energy>=.49
	ok=ok and Weather.moon_exposure(.3,0.0)<Weather.moon_exposure(.7,0.0)
	ok=ok and Weather.moon_exposure(.7,1.0)<Weather.moon_exposure(.7,0.0)*.3

	var previous:=Weather.cloud_cover(0.0)
	for seconds in range(5,10801,5):
		var coverage:=Weather.cloud_cover(seconds)
		ok=ok and absf(coverage-previous)<.025
		previous=coverage
	ok=ok and is_equal_approx(Weather.cloud_cover(139.0),Weather.cloud_cover(5539.0))

	set_hour(world,6.14,1)
	ok=ok and world.day_cycle.daylight>.3 and world.region_env.fog_light_color.get_luminance()>moon_fog
	world.show_instance("n6-reference")
	set_hour(world,20.15,0)
	ok=ok and world.sky_dome.visible and is_equal_approx(world.region_sun.light_energy,cloudy_moon)
	world.show_instance("")
	set_hour(world,20.15,0)
	ok=ok and world.sky_dome.visible and is_equal_approx(world.region_sun.light_energy,cloudy_moon)

	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name()!="headless":
		ok=await capture(world,args[0]) and ok
	print("N6 sol limpo/encoberto: ",clear_sun," / ",overcast_sun," | lua limpa/encoberta: ",moon," / ",cloudy_moon)
	if ok:print("CW_NAMAQUALAND_N6_OK")
	else:push_error("N6 cobertura, luar, legibilidade ou transição do ciclo")
	quit(0 if ok else 1)

func avatar_has_diffuse_materials(appearance:Dictionary)->bool:
	var avatar:=Avatar.create(appearance)
	var surfaces:=0
	var ok:=true
	for mesh:MeshInstance3D in avatar.find_children("*","MeshInstance3D",true,false):
		var base:Mesh=mesh.get_meta("cw_base_mesh")
		for i in base.get_surface_count():
			var material:=mesh.get_active_material(i) as StandardMaterial3D
			if material==null:continue
			var name:=base.surface_get_material(i).resource_name.to_lower()
			if "cw_outfit" not in name and "cw_skin" not in name:continue
			ok=ok and is_zero_approx(material.metallic) and material.albedo_texture!=null
			surfaces+=1
	avatar.free()
	if not ok or surfaces<2:push_error("N6 materiais difusos do personagem: %d"%surfaces)
	return ok and surfaces>=2

func set_hour(world:Node3D,hour:float,day:int)->void:
	world.day_cycle.anchor=Clock.CYCLE_SECONDS*(day+hour/24.0)
	world.day_cycle.elapsed=Clock.LIGHT_INTERVAL
	world.outdoor_wind.update(0.0,world.day_cycle.anchor)
	world.update_daylight(0.0)

func capture(world:Node3D,output:String)->bool:
	if DirAccess.make_dir_recursive_absolute(output)!=OK:return false
	world.camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	world.camera.fov=68.0
	var avatar:=Avatar.create({"outfit":"ocean","skin":"warm"})
	world.add_child(avatar)
	Avatar.play(avatar,"Idle",0)
	var shots:=[
		[10.0,2,Vector2(9,46),Vector3(.91,.035,-.50),"bravamar"],
		[17.77,1,Vector2(13,46),Vector3(-.88,.045,.48),"bravamar"],
		[20.15,2,Vector2(9,46),Vector3(.85,.30,-.46),"bravamar"],
		[20.15,0,Vector2(9,46),Vector3(.85,.30,-.46),"bravamar"],
		[22.50,2,Vector2(-51.5,-7),Vector3(1.0,.12,-.10),"bosque"],
		[6.14,1,Vector2(9,46),Vector3(.91,.035,-.50),"bravamar"],
	]
	for i in shots.size():
		var shot:Array=shots[i]
		var at:Vector2=shot[2]
		var look:Vector3=shot[3]
		world.map_id=shot[4]
		world.update_daylight(8.0)
		world.update_visual_cells(at,true)
		world.shoreline.focus(at)
		var in_forest:bool=world.map_id=="bosque"
		avatar.visible=in_forest
		if in_forest:
			var feet:=at+Vector2(look.x,look.z).normalized()*4.6+Vector2(0,.8)
			avatar.position=Vector3(feet.x,world.ground_at(feet),feet.y)
			avatar.look_at(avatar.position+Vector3(-.9,0,.35),Vector3.UP,true)
		var eye:=Vector3(at.x,world.ground_at(at)+(1.65 if in_forest else 2.9),at.y)
		world.camera.look_at_from_position(eye,eye+look)
		for mode in ["normal","leve"]:
			world.set_low_effects(mode=="leve")
			set_hour(world,shot[0],shot[1])
			for frame in 3:
				world.coastal_reflection.update_reflection(world.camera,.08,mode=="normal")
				await process_frame
				await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_jpg(output.path_join("%d-%s.jpg"%[i,mode]),.88)!=OK:
				return false
	return true
