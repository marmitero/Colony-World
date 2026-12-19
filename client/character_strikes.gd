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
		elif current.gap>.005 or not current.closed or current.fastest<Visual.Motion.Work.CONTACT[clip]*8-16 or current.fastest>Visual.Motion.Work.CONTACT[clip]*8 or current.error>.04:
			failed=true
		elif clip=="Mine" and (current.high<1.95 or current.drop<1.1 or current.sweep>.15):
			failed=true
		elif clip=="Chop" and (current.sweep<.25 or current.drop<.43 or current.tilt>.1 or current.line>.002 or current.clearance<.14 or current.step>9. or not current.blade_first):
			failed=true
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
	var gap:=0.0
	var high:=-INF
	var prev_head:=Vector3.ZERO
	var peak_speed:=0.0
	var fastest:=0
	var error:=0.
	var first:=Transform3D.IDENTITY
	var closed:=true
	var min_x:=INF
	var max_x:=-INF
	var start:=Vector3.ZERO
	var end:=Vector3.ZERO
	var blade_first:=true
	var frontmost:=-INF
	var clearance:=INF
	var step:=0.
	var tilt:=0.
	var line:=0.
	var initial_basis:=Basis.IDENTITY
	var last_arm:Dictionary={}
	var work:=clip in ["Chop","Mine"]
	var left_grip:=Vector3(.079,.025,0) if clip=="Chop" else Vector3(-.0075,.11,0)
	var right_grip:Vector3=Visual.Motion.GRIPS[Kinds[clip]]
	if work:ap.get_animation(clip).loop_mode=Animation.LOOP_NONE
	ap.play(clip)
	for i in range(roundi(ap.current_animation_length*(240 if work else 120))+1):
		ap.seek(i/(240. if work else 120.),true)
		sk.force_update_all_bone_transforms()
		var hand:=sk.global_transform*sk.get_bone_global_pose(sk.find_bone("Weapon.R"))
		var forward:=(hand.origin+hand.basis.y.normalized()*.68).z
		if forward>reach:
			peak=i
			reach=forward
		if work:
			var tool:=hand.orthonormalized()*item.transform
			if clip=="Chop":
				right_grip.y=.025+Visual.Motion.Work.grip_span(i/8.)
				if i==16*8:assert(is_equal_approx(right_grip.y,.262))
				if i==26*8:assert(is_equal_approx(right_grip.y,.15))
				if i==0:initial_basis=tool.basis
				tilt=maxf(tilt,absf(rad_to_deg(asin(tool.basis.y.normalized().y))-45.))
				for axis in [0,1,2]:
					tilt=maxf(tilt,rad_to_deg(initial_basis[axis].angle_to(tool.basis[axis])))
				var offset:Vector3=tool*Vector3(-.1513,.95,0)-Visual.Motion.Work.TARGET.Chop
				var diagonal:=Vector3(-sin(.65),1.,-cos(.65)).normalized()
				line=maxf(line,offset.slide(diagonal).length())
				var butt:=tool*Vector3(.079,0,0)
				var top:=tool*Vector3(.079,.96,0)
				for bone in ["spine_01","spine_02","spine_03","neck_01","Head"]:
					var joint:Vector3=sk.global_transform*sk.get_bone_global_pose(sk.find_bone(bone)).origin
					clearance=minf(clearance,joint.distance_to(Geometry3D.get_closest_point_to_segment(joint,butt,top)))
				for bone in ["upperarm_r","upperarm_l","lowerarm_r","lowerarm_l"]:
					var rotation:=sk.get_bone_global_pose(sk.find_bone(bone)).basis.get_rotation_quaternion()
					if i>0:step=maxf(step,rad_to_deg(rotation.angle_to(last_arm[bone])))
					last_arm[bone]=rotation
			var left:=sk.global_transform*sk.get_bone_global_pose(sk.find_bone("hand_l"))
			var right:=sk.global_transform*sk.get_bone_global_pose(sk.find_bone("hand_r"))
			# Calibrated palm centres in the UAL hand bones, independent of the tool pivot.
			gap=maxf(gap,(left*Vector3(.02733,.09905,-.00028)).distance_to(tool*left_grip))
			gap=maxf(gap,(right*Vector3(-.02733,.09905,-.00028)).distance_to(tool*right_grip))
			var head:=tool*Vector3(0,.88,0)
			var contact:int=Visual.Motion.Work.CONTACT[clip]*8
			if i>0 and i<=contact:
				var speed:=head.distance_to(prev_head)*240.
				if speed>peak_speed:
					peak_speed=speed
					fastest=i
			prev_head=head
			high=maxf(high,head.y)
			min_x=minf(min_x,head.x)
			max_x=maxf(max_x,head.x)
			if i==0:
				first=tool
				closed=true
			if i==roundi(ap.current_animation_length*240):
				closed=closed and first.is_equal_approx(tool)
			if i==contact-64:
				start=head
				print(clip," top ",head)
				if clip=="Chop":assert(head.y>1.78 and head.x<-.23)
			if i==contact:
				end=head
				var edge:=tool*(Vector3(-.1513,.95,0) if clip=="Chop" else Vector3(.339,.816,0))
				if clip=="Chop":
					# The cutting corner must lead the whole head, not the poll or shaft.
					var surface:=hand.orthonormalized()*mesh.global_transform
					for vertex in vertices:frontmost=maxf(frontmost,(surface*vertex).z)
					blade_first=tool.basis.y.z>.70 and absf(frontmost-edge.z)<.002
					print("blade first ",blade_first," forward ",tool.basis.y.z," reach ",frontmost)
				error=edge.distance_to(Visual.Motion.Work.TARGET[clip])
				print(clip," edge ",edge," err ",error)
		var pose:=hand.orthonormalized()*mesh.global_transform
		for point in vertices:
			var v:=pose*point
			low=minf(low,v.y)
			if clip=="Chop":frontmost=maxf(frontmost,v.z)
	if clip=="Chop":print("45 deg max error ",tilt," line mm ",line*1000.," shaft to spine/head joints ",clearance," max arm degrees/240Hz ",step)
	var sweep:=max_x-min_x
	if work:
		# Peak speed belongs in the last 67 ms before contact.
		print(clip," speed=",peak_speed," frame=",fastest," closed=",closed," gap_mm=",gap*1000," highest_head=",high," low=",low," drop=",start.y-end.y," sweep=",sweep)
	else:print("pilot=",pilot," ",clip," peak/120=",peak," low=",low)
	item.free()
	return {"tilt":tilt,"line":line,"blade_first":blade_first,"step":step,"clearance":clearance,"error":error,"fastest":fastest,"closed":closed,"peak":peak,"low":low,"gap":gap,"high":high,"drop":start.y-end.y,"sweep":sweep}
