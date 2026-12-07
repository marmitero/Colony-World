extends SceneTree

const World:=preload("res://world/bravamar.gd")
const Player:=preload("res://world/player.gd")
const Districts:=["muralha","escarpa_vento","falesias_trovao","vale_abismo"]
const Stations:=[
	["muralha",Vector2(-834.75,-31),Vector2(.35,.80),5.2],
	["escarpa_vento",Vector2(1771.50,-777.25),Vector2(.8,.22),7.6],
	["falesias_trovao",Vector2(2308.75,-841.75),Vector2(-.45,.8),7.2],
	["vale_abismo",Vector2(2202.25,-901),Vector2(.58,-.84),5.3],
]

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var world:=World.new()
	root.add_child(world)
	world.set_process(false)
	var player:=Player.new()
	world.add_child(player)
	world.player=player
	player.setup(world,{},{"x":-12.5,"z":-2},"")
	player.set_physics_process(false)
	var ok:=true
	var species:Dictionary={}
	var rocks:=0
	var obstacles:=0
	for district in world.region_geometry["districts"]:
		var id:String=district["id"]
		if id not in Districts:continue
		var origin:=Vector2(district.origin[0],district.origin[1])
		var placements:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://world/"+id+".json"))
		var geometry:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://world/"+id+"_collision.json"))
		var boxes:Dictionary={}
		for box in geometry["boxes"]:
			if "_nama_n3_" in box.id:boxes[box.id]=box
		for item in placements["placements"]:
			if item.get("asset_source","")!="namaqualand_rock":continue
			rocks+=1
			species[item.asset]=true
			var at:=origin+Vector2(item.x,item.z)
			world.update_visual_cells(at,true)
			var cell:=world.visual_cell_roots[world.visual_cell_key(at)] as Node3D
			var grounded:=false
			for rock in cell.get_children():
				if not rock is Node3D or Vector2(rock.position.x,rock.position.z).distance_to(at)>.014:continue
				if absf(rock.position.y-world.ground_at(at)-float(item.y))>.06:continue
				for patch:MeshInstance3D in rock.find_children("*","MeshInstance3D",true,false):
					var stone:=patch.get_active_material(0) as StandardMaterial3D
					if stone==null or stone.albedo_texture==null or not stone.normal_enabled:continue
					var mesh_bounds:=patch.mesh.get_aabb()
					var visible_height:=mesh_bounds.size.y*float(item.scale)+float(item.y)
					grounded=mesh_bounds.position.y<.04 and float(item.y)<=-.025 and visible_height>.12
			if not grounded or world.terrain.trails.coverage(at)>.04:
				push_error("N3 modelo, material, apoio ou posição em %s"%item.id)
				ok=false
			if not boxes.has(item.id):continue
			obstacles+=1
			var box:Dictionary=boxes[item.id]
			var clearance:=Vector2(box.hx,box.hz).length()+.95
			var a:=at-Vector2.RIGHT*clearance
			var b:=at+Vector2.RIGHT*clearance
			if box.x!=item.x or box.z!=item.z or player.walkable(at) or not player.walkable(a) or not player.walkable(b) or player.route_clear(a,b):
				push_error("N3 colisor ou espaço lateral em %s"%item.id)
				ok=false
			var has_detour:=false
			for axis in [Vector2.RIGHT,Vector2.DOWN]:
				var side:Vector2=axis*(clearance+1.3)
				if clear_detour(player,at-side,at+side):
					has_detour=true
					break
			if not has_detour:
				push_error("N3 sem desvio por clique em %s"%item.id)
				ok=false
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name()!="headless":
		ok=await photos(world,args[0]) and ok
	ok=species.size()==7 and rocks==49 and obstacles==36 and ok
	print("N3 modelos=%d peças=%d colisores=%d"%[species.size(),rocks,obstacles])
	if ok:print("CW_NAMAQUALAND_N3_OK")
	quit(0 if ok else 1)

func clear_detour(player:Node3D,start:Vector2,target:Vector2)->bool:
	if not player.walkable(start) or not player.walkable(target) or player.route_clear(start,target):
		return false
	var route:PackedVector2Array=player.route_to(start,target)
	if route.is_empty():return false
	var previous:=start
	for point in route:
		if not player.route_clear(previous,point):return false
		previous=point
	return player.route_clear(previous,target)

func photos(world:Node3D,folder:String)->bool:
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:return false
	world.camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	world.camera.fov=69.0
	for station in Stations:
		var at:Vector2=station[1]
		var facing:Vector2=station[2].normalized()
		var eye:=at-facing*float(station[3])
		world.map_id=world.inland_region_at(at.x,at.y)
		world.update_visual_cells(at,true)
		world.shoreline.focus(at)
		world.camera.look_at_from_position(Vector3(eye.x,world.ground_at(eye)+1.72,eye.y),
			Vector3(at.x,world.ground_at(at)+1.1,at.y))
		for mode in ["normal","leve"]:
			world.set_low_effects(mode=="leve")
			world.day_cycle.anchor=1530
			world.day_cycle.elapsed=1.0
			world.update_daylight(8.0)
			world.coastal_reflection.update_reflection(world.camera,1.0,mode!="leve")
			for j in 2:
				await process_frame
				await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_jpg(folder.path_join("%s-%s.jpg"%[station[0],mode]),.88)!=OK:
				return false
	return true
