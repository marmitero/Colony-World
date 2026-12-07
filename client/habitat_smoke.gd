extends SceneTree

const World = preload("res://world/bravamar.gd")

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var args:=OS.get_cmdline_user_args()
	var file:=String(args[0]) if not args.is_empty() else ProjectSettings.globalize_path("res://../server/internal/world/habitats.json")
	var habitat_data:Variant=JSON.parse_string(FileAccess.get_file_as_string(file))
	if not habitat_data is Array or habitat_data.size()<8:
		push_error("E06 needs the server's habitat catalog")
		quit(1)
		return
	var world:=World.new()
	root.add_child(world)
	world.set_process(false)
	var ok:=true
	for habitat in habitat_data:
		for point in habitat["points"]:
			var center:=Vector2(point.x,point.z)
			ok=ok and world.terrain.ground(center)>=-.20
			for direction in range(16):
				var radial:=Vector2.from_angle(TAU*direction/16.0)
				var previous:float=world.terrain.ground(center)
				for step in range(1,roundi(float(point.leash)*2.0)+1):
					var at:=center+radial*step*.5
					var height:float=world.terrain.ground(at)
					ok=ok and world.region_at(at.x,at.y)==habitat.region
					ok=ok and height>=-.32 and absf(height-previous)<=.25
					previous=height
	var new_id:="e06_gosma_clareira"
	var mob:={"id":new_id,"hp":147,"max_hp":147,"state":"idle","event":0,"hit":0,
		"x":-77.0,"z":15.0,"heading":0.0,"species":"slime","name":"Gosma","level":1}
	world.apply_combat({"mobs":[mob],"mobs_complete":true})
	ok=ok and world.mob_nodes.has(new_id)
	if not world.mob_nodes.has(new_id):
		push_error("E06 mob snapshot did not create a visual")
		quit(1)
		return
	var node:Node3D=world.mob_nodes[new_id]
	ok=ok and node.visible and node.get_parent()==world.public_root
	world.apply_combat({"mobs":[],"mobs_complete":true})
	ok=ok and not node.visible and not world.mob_states.has(new_id)
	mob["x"]=-66.0
	mob["z"]=14.0
	mob["event"]=1
	world.apply_combat({"mobs":[mob],"mobs_complete":true})
	ok=ok and node.visible and node.position.x==-66.0 and node.position.z==14.0
	if args.size()>1 and DisplayServer.get_name()!="headless":
		ok=await capture(world,habitat_data,String(args[1])) and ok
	if ok: print("CW_HABITATS_OK")
	else: push_error("E06 terrain, sight range or respawn visual")
	quit(0 if ok else 1)

func capture(world:Node3D,habitats:Array,output:String)->bool:
	if DirAccess.make_dir_recursive_absolute(output)!=OK:return false
	world.camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	world.camera.fov=64.0
	world.day_cycle.anchor=12.0*150.0
	world.day_cycle.target=world.day_cycle.anchor
	world.day_cycle.elapsed=1.0
	var scenes:=[["bosque_territorio_03","slime","Gosma",1,false],
		["baixio_territorio_05","rust_raider","Salteador",9,true],
		["ponta_tempestade_territorio_03","storm_tern","Andorinha da Tormenta",50,false]]
	for scene in scenes:
		var group:Dictionary=habitats.filter(func(h:Dictionary)->bool:return h.id==scene[0])[0]
		var mobs:Array=[]
		var focus:=Vector2.ZERO
		for i in group.members.size():
			var point:Dictionary=group.points[i]
			focus+=Vector2(point.x,point.z)
			mobs.append({"id":group.members[i],"hp":147,"max_hp":147,"state":"idle","event":0,"hit":0,
				"x":point.x,"z":point.z,"heading":.7,"species":scene[1],"name":scene[2],"level":scene[3]})
		focus/=float(mobs.size())
		world.set_low_effects(scene[4])
		world.update_visual_cells(focus,true)
		world.shoreline.focus(focus)
		world.day_cycle.elapsed=1.0
		world.update_daylight(0.0)
		world.apply_combat({"mobs":mobs,"mobs_complete":true})
		var at:=Vector3(focus.x,world.ground_at(focus),focus.y)
		world.camera.look_at_from_position(at+Vector3(4,11,15),at+Vector3.UP)
		for frame in range(3):
			await process_frame
			await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_jpg(output.path_join(scene[0]+".jpg"),.9)!=OK:return false
	return true
