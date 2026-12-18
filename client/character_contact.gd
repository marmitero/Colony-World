extends SceneTree

func _initialize()->void:
	call_deferred("check")

func check()->void:
	var model:=preload("res://avatar_visual.gd").create({})
	if not model.has_meta("cs01"):
		push_error("Execute com -- --cs01 e o piloto convertido")
		quit(1)
		return
	root.add_child(model)
	var sk:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
	var mesh:MeshInstance3D=model.find_children("*","MeshInstance3D",true,false)[0]
	var ap:AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
	var arrays:=mesh.mesh.surface_get_arrays(0)
	var positions:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var joints:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
	if sk.find_bone("foot_r")<0 or sk.find_bone("Weapon.R")<0:
		push_error("Reconverta o Sidekick usando validar_cs01.bat")
		quit(1)
		return
	var ids:Array[int]=[]
	var feet:Array[int]=[]
	for j in mesh.skin.get_bind_count():
		ids.append(sk.find_bone(mesh.skin.get_bind_name(j)))
	for i in positions.size():
		if positions[i].y<.18:feet.append(i)
	print("feet ",feet.size()," joints ",ids.size()," scale ",sk.global_basis.get_scale())
	var failed:=false
	for clip in ["Idle","Walk","Run","Attack","Attack2","PickUp","RecieveHit","Death","Roll","Chop","Mine","Idle_Attacking","RecieveHit_Attacking"]:
		ap.play(clip)
		var low:=INF
		var high:=-INF
		for frame in range(0,ceili(ap.current_animation_length*120)+1):
			ap.seek(minf(frame/120.0,ap.current_animation_length),true)
			sk.force_update_all_bone_transforms()
			var matrices:Array[Transform3D]=[]
			for j in ids.size():
				matrices.append(sk.global_transform*sk.get_bone_global_pose(ids[j])*mesh.skin.get_bind_pose(j))
			var bottom:=INF
			for i in feet:
				var y:=0.0
				for k in range(i*4,i*4+4):
					if weights[k]>0:y+=(matrices[joints[k]]*positions[i]).y*weights[k]
				bottom=minf(bottom,y)
			low=minf(low,bottom)
			high=maxf(high,bottom)
		print(clip," ",low," ",high)
		if low<-.002 or (clip in ["Walk","Idle"] and high>.006):failed=true
	quit(1 if failed else 0)
