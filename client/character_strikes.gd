extends SceneTree

const Visual=preload("res://avatar_visual.gd")
const Items={"Attack":"combat_assets/wood_sword","Attack2":"combat_assets/iron_sword","Chop":"gather_assets/axe","Mine":"gather_assets/pickaxe"}
const Kinds={"Attack":"wood","Attack2":"iron","Chop":"axe","Mine":"pickaxe"}

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var pilot:=Visual.create({})
	if not pilot.has_meta("cs01"):
		push_error("CS02 requires --cs01 and the converted pilot")
		quit(1)
		return
	var original:=Visual.MODEL.instantiate() as Node3D
	root.add_child(original)
	root.add_child(pilot)
	var failed:=false
	for clip in Items:
		var current:=measure(pilot,clip)
		if clip.begins_with("Attack"):
			var baseline:=measure(original,clip)
			if abs(current.peak-baseline.peak)>1:failed=true
		if current.low<-.002:failed=true
	quit(1 if failed else 0)

func measure(model:Node3D,clip:String)->Dictionary:
	var sk:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
	var ap:AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
	var item:=load("res://world/"+Items[clip]+".glb").instantiate() as Node3D
	root.add_child(item)
	var pilot:=model.has_meta("cs01")
	if pilot:Visual.Motion.fit(item,Kinds[clip])
	var mesh:MeshInstance3D=item.find_children("*","MeshInstance3D",true,false)[0]
	var vertices:=PackedVector3Array()
	for i in mesh.mesh.get_surface_count():
		vertices.append_array(mesh.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX])
	var low:=INF
	var reach:=-INF
	var peak:=0
	ap.play(clip)
	for i in range(roundi(ap.current_animation_length*120)+1):
		ap.seek(i/120.,true)
		sk.force_update_all_bone_transforms()
		var hand:=sk.global_transform*sk.get_bone_global_pose(sk.find_bone("Weapon.R"))
		var forward:=(hand.origin+hand.basis.y.normalized()*.68).z
		if forward>reach:
			peak=i
			reach=forward
		var pose:=hand.orthonormalized()*mesh.global_transform
		for point in vertices:low=minf(low,(pose*point).y)
	print("pilot=",pilot," ",clip," peak/120=",peak," low=",low)
	item.free()
	return {"peak":peak,"low":low}
