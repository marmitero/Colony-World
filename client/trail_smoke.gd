extends SceneTree

const World = preload("res://world/bravamar.gd")
const JOIN_CHECKS:= [
	[Vector2(-146,-4),Vector2(-133,-4.7)],
	[Vector2(-241,-7),Vector2(-234,-6.5)],
	[Vector2(-294,-18.8),Vector2(-286,-19.35)],
	[Vector2(-344,-30.3),Vector2(-335,-30.1)],
	[Vector2(-407,-40),Vector2(-395,-40)],
	[Vector2(-108.5,37.5),Vector2(-106.4,46)],
	[Vector2(2090,-770),Vector2(2106,-774)],
]

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var world:=World.new()
	root.add_child(world)
	world.set_process(false)
	var trails=world.terrain.trails
	var ok:=true
	for road in JOIN_CHECKS:
		var start:Vector2=road[0]
		for i in 21:
			var point:=start.lerp(road[1],i/20.0)
			if trails.coverage(point)<.50:
				push_error("Trail join is discontinuous at %s"%point)
				ok=false
				break
	ok=ok and trails.coverage(Vector2(-95,-3))>.40
	ok=ok and trails.coverage(Vector2(-80,-12))<.32
	ok=ok and not is_finite(world.terrain.grass_sample(Vector2(-95,-3)).w)
	trails.step(Vector2(-145,-4))
	trails.step(Vector2(-145,-4))
	ok=ok and trails.prints.is_empty()
	trails.step(Vector2(-144.45,-4))
	trails.step(Vector2(-143.93,-4))
	ok=ok and trails.prints.size()==2
	if trails.prints.size()==2:
		ok=ok and ((trails.prints[0].y+4.0)*(trails.prints[1].y+4.0))<0.0
	trails.step(Vector2(8,140))
	ok=ok and trails.prints.size()==2
	trails.advance(10.0)
	ok=ok and trails.prints.is_empty()
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name()!="headless":
		ok=await capture(world,String(args[0])) and ok
	if ok:print("CW_EARTH_TRAILS_OK")
	else:push_error("Trail mask, grass exclusion or footprint cadence failed")
	quit(0 if ok else 1)

func capture(world:Node3D,output:String)->bool:
	if DirAccess.make_dir_recursive_absolute(output)!=OK:return false
	var trails=world.terrain.trails
	world.camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	world.camera.fov=63
	var views:=[
		["bosque-prado",Vector2(-133,-5),Vector3(14,9,-7),16.6,false],
		["forjaponte",Vector2(-402,-40),Vector3(-11,10,5),10.0,true],
		["pegadas",Vector2(-143,-4.2),Vector3(-1.9,1.4,1.5),16.6,false],
	]
	for frame in views:
		var at:Vector2=frame[1]
		world.set_low_effects(frame[4])
		world.update_visual_cells(at,true)
		world.shoreline.focus(at)
		world.day_cycle.anchor=float(frame[3])*150.0
		world.day_cycle.target=world.day_cycle.anchor
		world.day_cycle.elapsed=1.0
		world.update_daylight(.3)
		var aim:=Vector3(at.x,world.ground_at(at),at.y)
		world.camera.look_at_from_position(aim+frame[2],aim)
		if frame[0]=="pegadas":
			trails.clear_track()
			for i in 11:trails.step(Vector2(-146.7+i*.53,-4.15))
			trails.upload(world.palette.ground_materials)
		for i in 3:
			await process_frame
			await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_jpg(output.path_join(frame[0]+".jpg"),.9)!=OK:return false
	return true
