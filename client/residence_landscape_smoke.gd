extends SceneTree

func _initialize()->void:call_deferred("run")

func run()->void:
	var w:=preload("res://world/bravamar.gd").new()
	root.add_child(w)
	w.set_process(false)
	var start:=Time.get_ticks_msec()
	w.show_instance("home")
	var garden=w.landscape
	print("Private landscape build ms ",Time.get_ticks_msec()-start)
	assert(w.sky_dome.visible and w.region_env.fog_enabled and not w.public_root.visible)
	assert(garden.height(Vector2(16,16))==0. and garden.height(Vector2(42,0))>0.)
	assert(garden.trails.coverage(Vector2(1000,16))>.9)
	assert(garden.trails.coverage(Vector2(1008,7))<.1)
	assert(garden.find_children("*","CollisionObject3D",true,false).is_empty())
	assert(w.residence_walkable(Vector2(1004,4)))
	var initial:=count_yard(garden)
	assert(initial>1000)
	var bed:={"recipe":"crop_bed","id":1,"rotation":0,"x":4,"z":4}
	assert(w.valid_build_preview(bed))
	w.apply_buildings([bed,{"recipe":"bonfire","id":2,"rotation":0,"x":-5,"z":2}])
	assert(not w.residence_walkable(Vector2(1004,4)))
	assert(count_yard(garden)<initial)
	w.apply_farm([{"building_id":1,"kind":"crop","stage":2,"status":"growing","product":"wheat"}])
	assert(w.farm_root.get_child(0).get_child_count()==9)
	w.set_low_effects(true)
	assert(not garden.details.visible and garden.yard.get_child(0).multimesh.mesh==w.palette.low_tuft_mesh)
	garden.illuminate(-.8,Vector2(1000,0),true)
	assert(garden.lamps.lights[0].visible and garden.hearth.visible)
	garden.illuminate(.8,Vector2(1000,0),true)
	assert(not garden.lamps.lights[0].visible)
	w.apply_buildings([])
	assert(count_yard(garden)==initial and w.farm_root.get_child_count()==0)
	w.set_low_effects(false)
	assert(garden.details.visible)
	w.show_instance("")
	assert(w.public_root.visible and not w.residence_root.visible)
	w.show_instance("other")
	assert(w.landscape==garden and garden.fires.is_empty())
	print("CW_RESIDENCE_LANDSCAPE_OK meadow instances ",initial)
	w.queue_free()
	await process_frame
	quit()

func count_yard(garden:Node3D)->int:
	var total:=0
	for group in garden.yard.get_children():
		var mesh:MultiMesh=group.multimesh
		total+=mesh.instance_count
		for i in mesh.instance_count:
			var pos:Vector3=group.position+mesh.get_instance_transform(i).origin
			for footprint in garden.occupied:assert(not footprint.has_point(Vector2(pos.x,pos.z)))
	return total
