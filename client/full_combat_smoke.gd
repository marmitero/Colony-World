extends SceneTree

const Full=preload("res://full_combat.gd")
const Visual=preload("res://avatar_visual.gd")

func _initialize()->void:call_deferred("run")

func run()->void:
	var model:=Visual.create({})
	root.add_child(model)
	if not model.has_meta("cs01") or not Full.available():
		push_error("Precisa do piloto convertido e de cw_combat.bin")
		quit(1)
		return
	var total:=0
	var samples:=0
	var moving:=0
	for id:String in Full.clips:
		var anim:=Full.convert(model,id)
		if not anim or anim.length<=0 or absf(anim.length-float(Full.clips[id][3]))>.0001:
			push_error(id)
			quit(1)
			return
		var count:=int(Full.clips[id][4])+1
		for track in Full.bones.size()+2:
			if anim.track_get_key_count(track)!=count:
				push_error(id+" sample count")
				quit(1)
				return
			for k in count:
				var v=anim.track_get_key_value(track,k)
				if not v.is_finite() or (v is Quaternion and absf(v.length()-1.)>.001):
					push_error(id+" transform")
					quit(1)
					return
		var travel:Vector3=anim.track_get_key_value(Full.bones.size(),count-1)
		if id.ends_with("_RM"):
			if travel.length()<.1:
				push_error(id+" missing root motion")
				quit(1)
				return
			moving+=1
		elif travel.length()>.001:
			push_error(id+" root drift")
			quit(1)
			return
		samples+=count
		total+=1
	print("FULL_COMBAT ",total," clips / ",moving," RM / ",samples," frames / ",Full.bones.size()," bones")
	model.free()
	quit(0 if total==197 and moving==60 else 1)
