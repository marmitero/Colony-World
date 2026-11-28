extends SceneTree
const Visual=preload("res://avatar_visual.gd")
func _initialize()->void:
	call_deferred("run")
func fail(message:String)->void:
	push_error("CW_MATERIAL_FAIL "+message)
	quit(1)
func run()->void:
	var stage:=Node3D.new()
	root.add_child(stage)
	var choice:={"body":"sturdy","outfit":"forest","skin":"warm","hair":"swept","hair_color":"copper","face":"angular"}
	var first:=Visual.create(choice)
	stage.add_child(first)
	var count:=0
	for node in first.find_children("*","MeshInstance3D",true,false):
		var mi:=node as MeshInstance3D
		if mi.mesh==null:continue
		for i in range(mi.mesh.get_surface_count()):
			var material:=mi.mesh.surface_get_material(i)
			if material==null:fail("null mesh surface");return
			if mi.get_surface_override_material(i)!=null or mi.material_override!=null:fail("override retained");return
			var base:Mesh=mi.get_meta("cw_base_mesh")
			var original:=base.surface_get_material(i) as StandardMaterial3D
			if original!=null and String(original.resource_name).to_lower().contains("cw_outfit"):
				var expected:=original.albedo_color*Color("#95c19a")
				if not (material as StandardMaterial3D).albedo_color.is_equal_approx(expected):fail("outfit tint");return
				count+=1
	if count==0:fail("outfit not tested");return
	var cache_size:=Visual.variant_meshes.size()
	first.queue_free()
	await process_frame
	await process_frame
	for j in range(12):
		var avatar:=Visual.create(choice)
		stage.add_child(avatar)
		Visual.apply(avatar,choice)
		if Visual.variant_meshes.size()!=cache_size:fail("cache growth");return
		avatar.queue_free()
		await process_frame
		await process_frame
	stage.queue_free()
	await process_frame
	print("CW_MATERIAL_LIFETIME_OK")
	quit(0)
