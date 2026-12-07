extends SceneTree

const World = preload("res://world/bravamar.gd")
const Surf = preload("res://world/visual/coastal_surf.gd")

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var world:=World.new()
	root.add_child(world)
	world.set_process(false)
	var surf:Surf=world.surf
	var ok:=surf.sites.size()>100 and surf.voices.size()==Surf.POOL_SIZE
	ok=ok and Surf.crest_crossed(Vector2.ZERO,Surf.CREST-.1,.12)
	ok=ok and not Surf.crest_crossed(Vector2.ZERO,Surf.CREST+.01,.12)
	var wraps:=Vector2((Surf.CREST-.02)/Surf.WAVE_VECTOR.x,0)
	ok=ok and Surf.crest_crossed(wraps,TAU-.02,.05)
	var pier:=Vector3(11.84,0,33.7)
	surf.find_nearby(Vector2(pier.x,pier.z),Surf.POOL_SIZE)
	ok=ok and surf.nearby.size()==Surf.POOL_SIZE
	var wind:=Vector2(.85,-1)
	for i in range(210):surf.update_surf(1.0/30.0,pier,true,false,wind,false)
	ok=ok and surf.impacts>=2 and surf.bed_gain>.25
	ok=ok and is_equal_approx(float(world.shoreline.material.get_shader_parameter("sea_phase")),surf.phase)
	world.set_low_effects(true)
	surf.find_nearby(Vector2(pier.x,pier.z),1)
	ok=ok and surf.nearby.size()==1 and world.shoreline.ocean.mesh.subdivide_width==95
	var count:=surf.impacts
	for i in range(210):surf.update_surf(1.0/30.0,pier,false,false,wind,true)
	ok=ok and surf.impacts==count and surf.bed_gain<.001
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name()!="headless":
		ok=await capture(world,args[0]) and ok
	if ok:print("CW_COASTAL_SURF_OK")
	else:push_error("E05 wave phase, pool, shoreline audio or capture")
	quit(0 if ok else 1)

func capture(world:Node3D,output:String)->bool:
	if DirAccess.make_dir_recursive_absolute(output)!=OK:return false
	var surf:Surf=world.surf
	var frames:=[
		["porto",Vector3(15,1.05,38),Vector3(7,.2,25),Vector2(11.84,33.7),false],
		["foz",Vector3(85,3.4,223),Vector3(63,-.24,224),Vector2(73,223),true],
		["falésia",Vector3(2328,3.1,-801),Vector3(2310,1.1,-811),Vector2(2314.8,-809.5),false],
		["ponte",Vector3(-308,2.8,-32),Vector3(-313,.04,-25),Vector2(-312,-25),true],
	]
	world.camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	world.camera.fov=69.0
	for frame in frames:
		var eye:Vector3=frame[1]
		var target:Vector3=frame[2]
		var at:Vector2=frame[3]
		world.set_low_effects(frame[4])
		world.day_cycle.anchor=(17.25 if frame[4] else 12.0)*150.0
		world.day_cycle.elapsed=1.0
		world.update_daylight(0.0)
		world.update_visual_cells(at,true)
		world.shoreline.focus(at)
		world.camera.look_at_from_position(eye,target)
		for n in 3:
			world.coastal_reflection.update_reflection(world.camera,.08,not frame[4])
			await process_frame
			await RenderingServer.frame_post_draw
		if frame[0] in ["porto","falésia"]:
			var spray:=surf.splashes[surf.slot] as CPUParticles3D
			spray.preprocess=.24
			surf.impact(at,Vector2.RIGHT,1.0,.88,false)
			surf.update_surf(0.0,eye,true,false,Vector2.RIGHT,false)
			await process_frame
			await RenderingServer.frame_post_draw
			spray.preprocess=0.0
		if root.get_texture().get_image().save_jpg(output.path_join(frame[0]+".jpg"),.88)!=OK:return false
	return true
