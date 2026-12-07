extends SceneTree

const World := preload("res://world/bravamar.gd")
const Nama := preload("res://world/visual/namaqualand.gd")
const Stations := [
	["baixio",Vector2(-308,-56),Vector2(-.84,-.54),8],
	["encosta",Vector2(-530,-54),Vector2(1,-.55),9],
	["encosta",Vector2(-621,-37),Vector2(.8,.5),10],
	["costa_cortante",Vector2(1777,-592),Vector2(-.15,-1),11],
	["falesias_trovao",Vector2(2280,-812),Vector2(.85,-.5),12],
]

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var world:=World.new()
	root.add_child(world)
	world.set_process(false)
	var ok:=true
	for i in Nama.Models.size():
		var mesh:ArrayMesh=world.namaqualand.get_mesh(i)
		if mesh==null:
			ok=false
			continue
		for surface in mesh.get_surface_count():
			var material:=mesh.surface_get_material(surface) as StandardMaterial3D
			if material==null or material.albedo_texture==null:
				push_error("Textura ausente: "+Nama.Models[i])
				ok=false
		var bounds:=mesh.get_aabb()
		if absf(bounds.position.y)>.05 or bounds.size.y>=1.8:
			push_error("Pivô ou escala: %s %s"%[Nama.Models[i],bounds])
			ok=false
	var unique_names:Dictionary={}
	for region:String in Nama.Clusters:
		var hits:=0
		var n1_counts:Dictionary={}
		for cluster:Vector3 in Nama.Clusters[region]:
			var at:=Vector2(cluster.x,cluster.y)
			world.update_visual_cells(at,true)
			for key:Vector2i in world.visual_cell_roots:
				var groups:=cell_placements(world,key)
				for id:int in groups:
					unique_names[Nama.Models[id]]=true
					for item:Transform3D in groups[id]:
						var pos:=item.origin
						var point:=Vector2(pos.x,pos.z)
						var at_region:=world.inland_region_at(point.x,point.y)
						if at_region==region:hits+=1
						if id>=Nama.MeadowSpecies[0]:
							if not Nama.N1Species.get(at_region,[]).has(id) or (id in Nama.TerraceSpecies and pos.y<.274):
								push_error("Espécie N1 fora da região ou acima da arrebentação: %s %s"%[Nama.Models[id],at_region])
								ok=false
							if at_region==region:n1_counts[id]=true
						if absf(world.ground_at(point)-pos.y)>=.09 or world.terrain.trails.coverage(point)>.12:
							push_error("Posição de decoração: %s terreno %.2f"%[pos,world.ground_at(point)])
							ok=false
		print("Namaqualand ",region," ",hits)
		ok=hits>0 and ok
		for id:int in Nama.N1Species.get(region,[]):
			if not n1_counts.has(id):
				push_error("Espécie N1 ausente em %s: %s"%[region,Nama.Models[id]])
				ok=false
	if unique_names.size()!=Nama.Models.size():
		push_error("Variedades encontradas: "+str(unique_names.keys()))
		ok=false
	world.update_visual_cells(Vector2.ZERO,true)
	ok=decorations(world).is_empty() and ok
	world.update_visual_cells(Stations[0][1],true)
	var first:=decoration_snapshot(world)
	world.update_visual_cells(Vector2.ZERO,true)
	world.update_visual_cells(Stations[0][1],true)
	if decoration_snapshot(world)!=first or first.is_empty():
		push_error("As manchas não foram reconstruídas com as mesmas posições")
		ok=false
	world.set_low_effects(true)
	for group in decorations(world):
		ok=group.multimesh.visible_instance_count<=group.multimesh.instance_count and ok
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name()!="headless":
		ok=await photos(world,args[0]) and ok
	if ok:print("CW_NAMAQUALAND_OK")
	else:push_error("Namaqualand: importação, cobertura, trilhas, altura ou streaming")
	quit(0 if ok else 1)

func decorations(world:Node3D)->Array[MultiMeshInstance3D]:
	var result:Array[MultiMeshInstance3D]=[]
	for cell in world.visual_cell_roots.values():
		for child in cell.get_children():
			if child.name.begins_with("Namaqualand_"):result.append(child)
	return result

func cell_placements(world:Node3D,key:Vector2i)->Dictionary:
	return world.namaqualand.placements(world.terrain,key,World.CELL_SIZE,
		world.inland_region_at,world.visual_cells[key]["props"])

func decoration_snapshot(world:Node3D)->Dictionary:
	var result:Dictionary={}
	for key:Vector2i in world.visual_cell_roots:
		var placements:=cell_placements(world,key)
		if not placements.is_empty():result[key]=placements
	return result

func photos(world:Node3D,folder:String)->bool:
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:return false
	world.camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	world.camera.fov=69.0
	for station in Stations:
		var at:Vector2=station[1]
		var facing:Vector2=station[2].normalized()
		world.map_id=station[0]
		world.update_visual_cells(at,true)
		var preferred:int=station[3]
		var target:=nearest_decoration(world,at,preferred)
		var eye:=target-facing*2.5
		world.shoreline.focus(at)
		world.camera.look_at_from_position(Vector3(eye.x,world.ground_at(eye)+1.75,eye.y),
			Vector3(target.x,world.ground_at(target)+.28,target.y))
		for mode in ["antes","normal","leve"]:
			world.set_low_effects(mode=="leve")
			for group in decorations(world):
				var model_id:=Nama.Models.find(String(group.name).trim_prefix("Namaqualand_"))
				group.visible=mode!="antes" or model_id<Nama.MeadowSpecies[0]
			world.day_cycle.anchor=2430.0 if station[0]=="falesias_trovao" else 1720.0
			world.day_cycle.elapsed=1.0
			world.update_daylight(8.0)
			world.coastal_reflection.update_reflection(world.camera,1.0,mode!="leve")
			for i in 2:
				await process_frame
				await RenderingServer.frame_post_draw
			var target_path:=folder.path_join("%s-%s.jpg"%[Nama.Models[preferred],mode])
			if root.get_texture().get_image().save_jpg(target_path,.89)!=OK:return false
	return true

func nearest_decoration(world:Node3D,anchor:Vector2,model:int)->Vector2:
	var nearest:=anchor
	var distance:=INF
	for key:Vector2i in world.visual_cell_roots:
		var groups:=cell_placements(world,key)
		for item:Transform3D in groups.get(model,[]):
			var point:=Vector2(item.origin.x,item.origin.z)
			var d:=point.distance_squared_to(anchor)
			if d<distance:
				nearest=point
				distance=d
	return nearest
