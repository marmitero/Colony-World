extends SceneTree

const World:=preload("res://world/bravamar.gd")
const Player:=preload("res://world/player.gd")
const Districts:=["encosta","muralha","ponta_tempestade"]
const Stations:=[
	["encosta",Vector2(-480.10,-86.40),Vector2(.55,.86)],
	["muralha",Vector2(-890.60,-96.30),Vector2(.85,.50)],
	["ponta_tempestade",Vector2(2069.10,-940.15),Vector2(.3,.95)],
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
	player.setup(world,{},{ "x":-12.5,"z":-2},"")
	player.set_physics_process(false)
	var species:Dictionary={}
	var checked:=0
	var hidden:=0
	var obstacles:=0
	var ok:=true
	for district in world.region_geometry["districts"]:
		var id:String=district["id"]
		if id not in Districts:continue
		var origin:=Vector2(district.origin[0],district.origin[1])
		var layout:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://world/"+id+".json"))
		var geo:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://world/"+id+"_collision.json"))
		var boxes:Dictionary={}
		for box in geo["boxes"]:
			if "_nama_n4_" in box.id:boxes[box.id]=box
		for item in layout["placements"]:
			if item.get("asset_source","")!="namaqualand_debris":continue
			checked+=1
			species[item.asset]=true
			var at:=origin+Vector2(item.x,item.z)
			var normal_only:bool=item.get("normal_only",false)
			var solid:bool=item.asset=="dead_quiver_trunk"
			# Alternate the profile in which a cell is first loaded.
			world.set_low_effects(checked%2==0)
			world.update_visual_cells(at,true)
			var cell:=world.visual_cell_roots[world.visual_cell_key(at)] as Node3D
			var prop:=find_debris(world,cell,item,at)
			if prop==null or not world.terrain.decorated(at) or world.terrain.trails.coverage(at)>.035:
				push_error("N4 assentamento ou material em "+item.id)
				ok=false
				continue
			if prop.visible==(normal_only and world.low_effects):
				push_error("N4 visibilidade na carga em "+item.id)
				ok=false
			world.set_low_effects(true)
			if prop.visible==normal_only:
				push_error("N4 visibilidade no perfil Leve em "+item.id)
				ok=false
			hidden+=int(not prop.visible)
			world.set_low_effects(false)
			if not prop.visible or not item.label.is_empty() or item.kind!="decor" or boxes.has(item.id)!=solid:
				push_error("N4 decoração em "+item.id)
				ok=false
			if solid:
				obstacles+=1
				if not verify_detour(player,at,boxes[item.id]):
					push_error("N4 colisor ou desvio em "+item.id)
					ok=false
			elif not player.walkable(at):
				push_error("N4 detrito decorativo bloqueia a passagem em "+item.id)
				ok=false
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name()!="headless":
		ok=await photos(world,args[0]) and ok
	ok=species.size()==5 and checked==66 and hidden==21 and obstacles==6 and ok
	print("N4 modelos=%d peças=%d ocultas_no_leve=%d colisores=%d"%[species.size(),checked,hidden,obstacles])
	if ok:print("CW_NAMAQUALAND_N4_OK")
	quit(0 if ok else 1)

func find_debris(world:Node3D,cell:Node3D,item:Dictionary,at:Vector2)->Node3D:
	for prop in cell.get_children():
		if not prop is Node3D or Vector2(prop.position.x,prop.position.z).distance_to(at)>.014:continue
		if absf(prop.position.y-world.terrain.ground(at)-float(item.y))>.04 or float(item.y)>=0.0:continue
		for part:MeshInstance3D in prop.find_children("*","MeshInstance3D",true,false):
			var wood:=part.get_active_material(0) as StandardMaterial3D
			if wood==null or wood.albedo_texture==null or not wood.normal_enabled:continue
			var bounds:=part.mesh.get_aabb()
			var visible_height:=bounds.size.y*float(item.scale)+float(item.y)
			if bounds.position.y<.04 and visible_height>.045:
				return prop
	return null

func verify_detour(player:Node3D,at:Vector2,box:Dictionary)->bool:
	if player.walkable(at):return false
	var radius:=Vector2(box.hx,box.hz).length()+2.35
	for axis in [Vector2.RIGHT,Vector2.DOWN]:
		var offset:Vector2=axis*radius
		var start:=at-offset
		var target:=at+offset
		if not player.walkable(start) or not player.walkable(target) or player.route_clear(start,target):continue
		var route:PackedVector2Array=player.route_to(start,target)
		if route.is_empty():continue
		var previous:=start
		var clear:=true
		for point in route:
			clear=clear and player.route_clear(previous,point)
			previous=point
		if clear and player.route_clear(previous,target):return true
	return false

func photos(world:Node3D,folder:String)->bool:
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:return false
	world.camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	world.camera.fov=63.0
	for station in Stations:
		var at:Vector2=station[1]
		var eye:Vector2=at-station[2].normalized()*4.8
		world.map_id=station[0]
		world.update_visual_cells(at,true)
		world.shoreline.focus(at)
		world.camera.look_at_from_position(Vector3(eye.x,world.ground_at(eye)+1.65,eye.y),
			Vector3(at.x,world.ground_at(at)+.20,at.y))
		for mode in ["normal","leve"]:
			world.set_low_effects(mode=="leve")
			world.day_cycle.anchor=1530
			world.day_cycle.elapsed=1.0
			world.update_daylight(8.0)
			world.coastal_reflection.update_reflection(world.camera,1.0,mode!="leve")
			for frame in 2:
				await process_frame
				await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_jpg(folder.path_join("%s-%s.jpg"%[station[0],mode]),.88)!=OK:
				return false
	return true
