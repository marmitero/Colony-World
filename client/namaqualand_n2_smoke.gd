extends SceneTree

const World:=preload("res://world/bravamar.gd")
const Player:=preload("res://world/player.gd")
const Districts:=["baixio","encosta","escarpa_vento"]
const Stations:=[
	["baixio",Vector2(-320.25,-36),Vector2(.9,-.4)],
	["encosta",Vector2(-422,-47.50),Vector2(.8,.3)],
	["escarpa_vento",Vector2(1752,-783.50),Vector2(.85,.2),2.9],
	["escarpa_vento-suculenta",Vector2(1804.50,-839.00),Vector2(.8,-.5),2.5],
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
	var plants:=0
	var obstacles:=0
	for district in world.region_geometry["districts"]:
		var id:String=district["id"]
		if id not in Districts:continue
		var origin:=Vector2(district.origin[0],district.origin[1])
		var placements:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://world/"+id+".json"))
		var geometry:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://world/"+id+"_collision.json"))
		var boxes:Dictionary={}
		for box in geometry["boxes"]:
			if "_nama_n2_" in box.id:boxes[box.id]=box
		for item in placements["placements"]:
			if item.get("asset_source","")!="namaqualand":continue
			plants+=1
			species[item.asset]=true
			var at:=origin+Vector2(item.x,item.z)
			world.update_visual_cells(at,true)
			var cell:=world.visual_cell_roots[world.visual_cell_key(at)] as Node3D
			var planted:=false
			for plant in cell.get_children():
				if not plant is Node3D or Vector2(plant.position.x,plant.position.z).distance_to(at)>.014:continue
				if absf(plant.position.y-world.ground_at(at))>.06:continue
				for foliage:MeshInstance3D in plant.find_children("*","MeshInstance3D",true,false):
					var mat:=foliage.get_active_material(0) as ShaderMaterial
					if mat==null or not mat.get_shader_parameter("woody_plant"):continue
					var bend:Vector2=mat.get_shader_parameter("canopy_range")
					planted=bend.x>0.0 and bend.y>bend.x and mat.get_shader_parameter("leaf_texture")!=null
			if not planted or world.terrain.trails.coverage(at)>.08:
				push_error("N2 modelo, vento ou posição em %s"%item.id)
				ok=false
			if not boxes.has(item.id):continue
			obstacles+=1
			var box:Dictionary=boxes[item.id]
			var a:=at-Vector2.RIGHT*1.65
			var b:=at+Vector2.RIGHT*1.65
			if box.x!=item.x or box.z!=item.z or player.walkable(at) or not player.walkable(a) or not player.walkable(b) or player.route_clear(a,b):
				push_error("N2 colisor ou espaço lateral em %s"%item.id)
				ok=false
			var route:=player.route_to(a,b)
			var previous:=a
			var clears_obstacle:=not route.is_empty()
			for point in route:
				clears_obstacle=player.route_clear(previous,point) and clears_obstacle
				previous=point
			if not clears_obstacle or not player.route_clear(previous,b):
				push_error("N2 sem desvio por clique em %s"%item.id)
				ok=false
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name()!="headless":
		ok=await photos(world,args[0]) and ok
	ok=species.size()==5 and plants==39 and obstacles==14 and ok
	print("N2 espécies=%d plantas=%d colisores=%d"%[species.size(),plants,obstacles])
	if ok:print("CW_NAMAQUALAND_N2_OK")
	quit(0 if ok else 1)

func photos(world:Node3D,folder:String)->bool:
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:return false
	world.camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	world.camera.fov=69.0
	for station in Stations:
		var at:Vector2=station[1]
		var facing:Vector2=station[2].normalized()
		var eye:=at-facing*(float(station[3]) if station.size()>3 else 6.0)
		world.map_id=world.inland_region_at(at.x,at.y)
		world.update_visual_cells(at,true)
		world.shoreline.focus(at)
		world.camera.look_at_from_position(Vector3(eye.x,world.ground_at(eye)+1.72,eye.y),
			Vector3(at.x,world.ground_at(at)+(.44 if station.size()>3 else 1.1),at.y))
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
