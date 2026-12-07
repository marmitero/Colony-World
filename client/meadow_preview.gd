extends SceneTree

const World = preload("res://world/bravamar.gd")
const Avatar = preload("res://avatar_visual.gd")

func _initialize()->void:
	call_deferred("capture")

func capture()->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless" or DirAccess.make_dir_recursive_absolute(args[0])!=OK:
		quit(1)
		return
	var world:=World.new()
	root.add_child(world)
	world.set_process(false)
	world.camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	world.camera.fov=65.0
	var avatar:=Avatar.create({"outfit":"forest","skin":"warm"})
	world.public_root.add_child(avatar)
	Avatar.play(avatar,"Idle",0.0)
	var flower_study:=args.size()>1 and args[1]=="flores"
	avatar.visible=not flower_study
	var scenes:=[
		["bosque",Vector2(-115,-10),17.25,false],
		["prado",Vector2(-194,17),8.05,false],
		["varzea",Vector2(230,160),12.0,true],
		["noite",Vector2(-115,-10),21.75,false],
	]
	if args.size()>1 and args[1]=="cidades":
		scenes=[
			["forjaponte",Vector2(-370,-50),15.75,false],
			["porto-junco",Vector2(-378,966),8.05,false],
			["vigilia-alta",Vector2(958,250),14.5,true],
		]
	if flower_study:
		scenes=[
			["bravamar",Vector2(-33,-9),11.15,false],
			["bosque",Vector2(-121,-12),11.15,false],
			["prado",Vector2(-200,15),11.15,false],
			["varzea",Vector2(-178,177),11.15,false],
			["costa-cortante",Vector2(1768,-627),11.15,false],
			["jardim-de-coral",Vector2(2178,-736),11.15,false],
		]
		var comparisons:=[]
		for station in scenes:
			comparisons.append(station)
			comparisons.append([station[0]+"-leve",station[1],station[2],true])
		scenes=comparisons
	for frame in scenes:
		var at:Vector2=frame[1]
		world.map_id=world.inland_region_at(at.x,at.y)
		world.set_low_effects(frame[3])
		world.update_visual_cells(at,true)
		world.shoreline.focus(at)
		world.day_cycle.anchor=float(frame[2])*150.0
		world.day_cycle.target=world.day_cycle.anchor
		world.day_cycle.elapsed=1.0
		world.update_daylight(.25)
		var eye:=Vector3(at.x,world.ground_at(at)+1.58,at.y)
		var direction:Vector3=world.day_cycle.sun_direction
		if direction.y<0:direction=-direction
		direction.y=-.20 if flower_study else -.055
		world.camera.look_at_from_position(eye,eye+direction)
		var feet:=at+Vector2(direction.x,direction.z).normalized()*4.5
		avatar.position=Vector3(feet.x,world.ground_at(feet),feet.y)
		avatar.rotation.y=atan2(direction.x,direction.z)
		for iteration in 3:
			await process_frame
			await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		if image.save_jpg(String(args[0]).path_join(frame[0]+".jpg"),.90)!=OK:
			quit(1)
			return
	print("CW_MEADOW_CAPTURES_OK")
	quit()
