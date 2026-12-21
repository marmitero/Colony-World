extends SceneTree

const Village=preload("res://world/bravamar.gd")
const Player=preload("res://world/player.gd")

func _initialize()->void:
	call_deferred("run")

func expect(ok:bool,message:String)->bool:
	if not ok:push_error("CW_VISUAL " + message)
	return ok

func run()->void:
	var world:=Village.new()
	root.add_child(world)
	world.set_process(false)
	var p:=Player.new()
	world.add_child(p)
	var hillside:=Vector2(-404,-224)
	p.setup(world,{},{"x":hillside.x,"z":hillside.y},"")
	p.set_physics_process(false)
	world.player=p
	world.update_visual_cells(hillside,true)
	await physics_frame
	var ok:=expect(world.ground_at(hillside)>1.0 and is_equal_approx(p.position.y,world.ground_at(hillside)),
		"player spawn must touch raised ground")
	var point:Vector2
	var ground_mesh:MeshInstance3D
	for cell in world.visual_cell_roots.values():
		for node in cell.get_children():
			if node is MeshInstance3D and str(node.name).begins_with("baixio_floor_norte_2"):
				var verts:PackedVector3Array=node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
				for i in range(0,verts.size(),3):
					var pos:Vector3=(verts[i]+verts[i+1]+verts[i+2])/3.0
					if pos.y<1.0:continue
					point=Vector2(pos.x,pos.z)
					if absf(pos.y-world.ground_at(point))<.03:
						ground_mesh=node
						break
			if ground_mesh!=null:break
		if ground_mesh!=null:break
	ok=expect(ground_mesh!=null,"walk height must match a real rendered triangle") and ok
	var walked:=0
	var first_y:=p.position.y
	p.test_direction=Vector2(1,0)
	for step in range(120):
		p.pending_steps.clear()
		p.pending_ms=0.0
		p.last_send_at=Time.get_ticks_msec()
		p._physics_process(1.0/60.0)
		var xz:=Vector2(p.position.x,p.position.z)
		if absf(p.position.y-world.ground_at(xz))<.002:walked+=1
	p.test_direction=Vector2.ZERO
	ok=expect(walked==120 and absf(p.position.y-first_y)>.02,"walking must follow the slope") and ok
	p.visual.position=Vector3(1.8,2.5,0)
	p.ground_visual()
	var display:Vector3=p.position+p.visual.position
	ok=expect(absf(display.y-world.ground_at(Vector2(display.x,display.z)))<.002,
		"prediction correction must keep the visible feet on the surface") and ok
	world.apply_peers([{"character_id":"hy_test","x":hillside.x,"z":hillside.y,"motion":"walk"}])
	var remote:Node3D=world.peer_nodes["hy_test"]
	remote.apply({"x":hillside.x+2,"z":hillside.y+1,"motion":"walk"})
	remote._process(.043)
	ok=expect(absf(remote.position.y-world.ground_at(Vector2(remote.position.x,remote.position.z)))<.002,
		"remote avatar must follow the same ground") and ok
	world.set_camera_mode(0)
	world.focus=Vector3(hillside.x,world.ground_at(hillside),hillside.y)
	world.update_camera()
	await process_frame
	var screen:=world.camera.unproject_position(world.focus)
	var picked:Variant=world.ground_point_at_screen(screen)
	ok=expect(picked is Vector2 and picked.distance_to(hillside)<.02,"clicking must target the slope rather than sea level (%s)"%[picked]) and ok
	world.update_visual_cells(Vector2(-318,-25),true)
	var water:MeshInstance3D=world.public_root.get_node("baixio_riacho")
	ok=expect(water.mesh.surface_get_material(0) is ShaderMaterial and world.region_env.sky!=null,"sky and water materials missing") and ok
	var sky_material:=world.sky_dome.material_override as ShaderMaterial
	ok=expect(world.sky_dome.visible and sky_material!=null and sky_material.get_shader_parameter("cloud_density")!=null,
		"outdoors must have a textured sky outside the fog pass") and ok
	for mode in [0,1,2]:
		world.set_camera_mode(mode)
		await process_frame
		ok=expect(world.sky_dome.global_position.distance_to(world.camera.global_position)<.01,
			"sky dome must follow camera mode %s"%mode) and ok
	ok=expect(not world.palette.foliage_materials.is_empty() and world.palette.tuft_mesh!=null,"wind materials missing") and ok
	var meadow:=Vector2(-132,-12)
	world.update_visual_cells(meadow,true)
	var cell:=world.visual_cell_key(meadow)
	var grass:=world.visual_cell_roots[cell].get_node("Grama_0") as MultiMeshInstance3D
	var count:=grass.multimesh.instance_count
	var first:=grass.multimesh.get_instance_transform(0)
	ok=expect(count>400 and (DisplayServer.get_name()=="headless" or world.visual_cell_key(Vector2(grass.to_global(first.origin).x,grass.to_global(first.origin).z))==cell),
		"meadow needs dense grass rooted in its own cell") and ok
	var flowers:Array[Node]=world.visual_cell_roots[cell].find_children("FloresSilvestres_*","MultiMeshInstance3D",false,false)
	var flower_count:=0
	for flower in flowers:
		var batch:MultiMesh=flower.multimesh
		flower_count+=batch.instance_count
		ok=expect(batch.instance_count<=world.palette.FlowerLimit,"flower batches must remain capped") and ok
		if DisplayServer.get_name()!="headless":
			for i in batch.instance_count:
				var flower_root:Vector3=flower.to_global(batch.get_instance_transform(i).origin)
				ok=expect(world.terrain.trails.coverage(Vector2(flower_root.x,flower_root.z))<=.12,
					"flower roots must leave the route clear") and ok
	ok=expect(flower_count>=30,"the forest meadow should have visible wildflower patches") and ok
	var copy:=Node3D.new()
	root.add_child(copy)
	world.palette.dress_cell(copy,world.terrain,cell,world.CELL_SIZE,0)
	var repeated:=copy.get_node("Grama_0") as MultiMeshInstance3D
	ok=expect(repeated.multimesh.instance_count==count and repeated.multimesh.get_instance_transform(0)==first,
		"planting must be deterministic on cell reload") and ok
	copy.queue_free()
	ok=expect(not world.grass_shadow_tiles.is_empty() and world.grass_shadow_tiles.size()<=2,
		"only the nearest grass tiles should cast shadows in Normal") and ok
	world.set_low_effects(true)
	ok=expect(world.grass_shadow_tiles.is_empty(),"grass should stop casting shadows in Leve") and ok
	for flower in flowers:
		var batch:MultiMesh=flower.multimesh
		ok=expect(batch.visible_instance_count==ceili(batch.instance_count*.55),
			"Leve must budget wildflower instances") and ok
	ok=expect(grass.multimesh.visible_instance_count==-1 and grass.multimesh.mesh==world.palette.low_tuft_mesh,"Leve must retain ground coverage with a simpler mesh") and ok
	world.set_low_effects(false)
	ok=expect(not is_finite(world.terrain.grass_sample(Vector2(-95,-3)).w),
		"forest road must stay clear") and ok
	for site:Vector2 in [Vector2(-370,-50),Vector2(-378,966),Vector2(958,250)]:
		world.update_visual_cells(site,true)
		var city_cell:Node3D=world.visual_cell_roots[world.visual_cell_key(site)]
		ok=expect(is_finite(world.terrain.grass_sample(site).w)
			and not city_cell.find_children("Grama_*","MultiMeshInstance3D",false,false).is_empty(),
			"city grass should follow the same coverage rules as meadows: %s"%site) and ok
	var wind=world.outdoor_wind
	p.position=Vector3(meadow.x,world.ground_at(meadow),meadow.y)
	world.update_outdoor_wind(.14)
	p.position.x+=.50
	world.update_outdoor_wind(.14)
	ok=expect(wind.footfalls.size()==1 and is_zero_approx(wind.footfalls[0].z),
		"walking east must leave a directional footfall") and ok
	world.update_outdoor_wind(1.20)
	ok=expect(wind.footfalls.is_empty(),"grass must recover after the footfall expires") and ok
	ok=expect(is_equal_approx(wind.wind.length(),1.30),"automatic wind must have strength 130%") and ok
	var pier:=world.public_root.get_node_or_null("MadeiramentoDoPorto") as MeshInstance3D
	ok=expect(pier!=null and pier.mesh.get_aabb().position.y<world.shoreline.level
		and world.ground_at(Vector2(7,32))>=.13,"the pier needs submerged supports and a walkable deck") and ok
	world.camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	world.camera.look_at_from_position(Vector3(15.5,1.05,39),Vector3(9.5,2.6,22))
	var reflections=world.coastal_reflection
	reflections.update_reflection(world.camera,.1,false)
	ok=expect(reflections.capture==null,"the low preset must not allocate a reflection pass") and ok
	reflections.update_reflection(world.camera,.1,true)
	ok=expect(reflections.active and not reflections.mirror.get_cull_mask_value(20),
		"the coastal capture must reflect the scene without sampling its own water") and ok
	world.camera.position=Vector3(-318,4,-25)
	reflections.update_reflection(world.camera,.1,true)
	ok=expect(not reflections.active and world.shoreline.material.get_shader_parameter("reflect_sky"),
		"open water must keep the sky beyond the pier capture range") and ok
	var h:=world.ground_at(Vector2(-318,-25))
	world.set_low_effects(true)
	ok=expect(is_equal_approx(world.ground_at(Vector2(-318,-25)),h) and world.palette.low,"low preset changed ground") and ok
	world.show_instance("visual_smoke")
	ok=expect(world.ground_at(hillside)==0.0 and world.sky_dome.visible and world.region_env.fog_enabled,"private parcel must stay flat under the outdoor sky") and ok
	world.show_instance("")
	ok=expect(world.sky_dome.visible,"public sky must return after leaving a residence") and ok
	world.queue_free()
	await process_frame
	if ok:print("CW_OUTDOOR_VISUAL_OK")
	quit(0 if ok else 1)
