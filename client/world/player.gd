extends CharacterBody3D
const AvatarVisual=preload("res://avatar_visual.gd")
var visual:Node3D
var geo:Dictionary
var forest_geo:Dictionary
var regions:Dictionary
var token:String
var character:Dictionary
var world:Node3D
var http:HTTPRequest
var busy:=false
var clock:=0.0
var target:Variant=null
var desired:=Vector2.ZERO
var test_direction:=Vector2.ZERO
var interaction_locked:=false
var running:=false
var authority:=Vector2.ZERO
var zone:="safe"
var online:=true
var dead:=false
var attack_event:=0
var hurt_event:=0
var action_until:=0
var action_clip:=""
var weapon:Node3D
var walk_clip:="Idle"
var sent:=0
var received:=0
signal state_changed
signal session_lost


func setup(w:Node3D,c:Dictionary,state:Dictionary,session:String)->void:
	world=w
	character=c
	token=session
	geo=JSON.parse_string(FileAccess.get_file_as_string("res://world/collision.json"))
	forest_geo=JSON.parse_string(FileAccess.get_file_as_string("res://world/forest_collision.json"))
	regions=JSON.parse_string(FileAccess.get_file_as_string("res://world/regions.json"))
	collision_layer=2
	collision_mask=1
	motion_mode=CharacterBody3D.MOTION_MODE_FLOATING
	var shape:=CollisionShape3D.new()
	var cap:=CapsuleShape3D.new()
	cap.radius=.32
	cap.height=1.7
	shape.shape=cap
	shape.position.y=.85
	add_child(shape)
	visual=AvatarVisual.create(c.get("appearance",{}))
	add_child(visual)
	AvatarVisual.play(visual,"Idle",0)
	for n in visual.find_children("*","Skeleton3D",true,false):
		var skeleton:=n as Skeleton3D
		var bone:=skeleton.find_bone("Weapon.R")
		if bone<0:bone=skeleton.find_bone("Fist.R")
		if bone<0:continue
		var socket:=BoneAttachment3D.new()
		socket.bone_idx=bone
		skeleton.add_child(socket)
		weapon=preload("res://world/combat_assets/wood_sword.glb").instantiate() as Node3D
		socket.add_child(weapon)
		var factor:=socket.global_transform.basis.get_scale().length()/sqrt(3.0)
		weapon.scale=Vector3.ONE/maxf(.001,factor)
		weapon.hide()
		break
	position=Vector3(state["x"],0,state["z"])
	authority=Vector2(position.x,position.z)
	zone=state.get("zone","safe")
	http=HTTPRequest.new()
	http.timeout=2
	add_child(http)
	http.request_completed.connect(on_response)

func walkable(p:Vector2)->bool:
	if p.x<float(regions["boundary_x"]):
		var o:Array=regions["forest_offset"]
		return local_walkable(p-Vector2(o[0],o[1]),forest_geo)
	return local_walkable(p,geo)

func local_walkable(p:Vector2,g:Dictionary)->bool:
	var r:=float(g["radius"])
	var b:Array=g["bounds"]
	if p.x<float(b[0]) or p.x>float(b[1]) or p.y<float(b[2]):return false
	var shore:=26.5+1.8*sin(p.x*.12)+.9*sin(p.x*.26+1.2)
	if g.has("max_z") and p.y>float(g["max_z"]):return false
	if not g.has("max_z") and p.y>shore-r:
		var on_pier:=false
		for pier in g["piers"]:
			if absf(p.x-float(pier["x"]))<=float(pier["hx"])-r and absf(p.y-float(pier["z"]))<=float(pier["hz"])-r:on_pier=true
		if not on_pier:return false
	for box in g["boxes"]:
		var a:=deg_to_rad(float(box["rot"]))
		var dx:=p.x-float(box["x"])
		var dz:=p.y-float(box["z"])
		var lx:=dx*cos(a)-dz*sin(a)
		var lz:=dx*sin(a)+dz*cos(a)
		var ox:=maxf(0,absf(lx)-float(box["hx"]))
		var oz:=maxf(0,absf(lz)-float(box["hz"]))
		if ox*ox+oz*oz<r*r:return false
	return true
func _physics_process(delta:float)->void:
	if not is_instance_valid(visual) or not online:return
	var d:=Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W):d.y-=1
	if Input.is_physical_key_pressed(KEY_S):d.y+=1
	if Input.is_physical_key_pressed(KEY_A):d.x-=1
	if Input.is_physical_key_pressed(KEY_D):d.x+=1
	if interaction_locked or dead or Time.get_ticks_msec()<action_until and action_clip.begins_with("Attack"):
		desired=Vector2.ZERO
		target=null
	elif test_direction!=Vector2.ZERO:
		desired=test_direction.normalized()
	elif d!=Vector2.ZERO:
		target=null
		var r:=deg_to_rad(world.azimuth)
		var v:=Vector3(d.x,0,d.y).rotated(Vector3.UP,r)
		desired=Vector2(v.x,v.z).normalized()
	elif target is Vector2:
		var gap:Vector2=target-Vector2(position.x,position.z)
		desired=gap.normalized() if gap.length()>.35 else Vector2.ZERO
		if desired==Vector2.ZERO:target=null
	else:desired=Vector2.ZERO
	running=Input.is_physical_key_pressed(KEY_SHIFT)
	var speed:=6.0 if running else 4.5
	var prev:=position
	var step:=desired*speed*delta
	var p:=Vector2(position.x,position.z)
	var next:=p+step
	if not walkable(next):
		if walkable(Vector2(next.x,p.y)):next.y=p.y
		elif walkable(Vector2(p.x,next.y)):next.x=p.x
		else:next=p
	var valid_step:=next-p
	velocity=Vector3(valid_step.x,0,valid_step.y)/maxf(delta,.001)
	move_and_slide()
	position.y=0
	var actual:=Vector2(position.x-prev.x,position.z-prev.z)
	if target is Vector2 and actual.length()<.0001:target=null
	if actual.length()>.0002:
		visual.rotation.y=lerp_angle(visual.rotation.y,atan2(actual.x,actual.y),minf(delta*15,1))
		walk_clip="Run" if running else "Walk"
	else:walk_clip="Idle"
	if dead:
		if action_clip!="Death":play_action("Death",300000)
	elif Time.get_ticks_msec()>=action_until:
		if is_instance_valid(weapon):weapon.hide()
		action_clip=""
		AvatarVisual.play(visual,walk_clip)
	clock+=delta
	if not busy and queued_path!="":
		var path:=queued_path
		var body:=queued_body
		queued_path=""
		action(path,body)
		return
	if clock>=.1 and not busy:
		clock=0
		send()
func send()->void:
	var headers:=PackedStringArray(["Content-Type: application/json","Authorization: Bearer "+token])
	var body:=JSON.stringify({"dx":desired.x,"dz":desired.y,"run":running})
	busy=true
	var err:=http.request("http://127.0.0.1:3000/v1/world/move",headers,HTTPClient.METHOD_POST,body)
	if err!=OK:busy=false;online=false;state_changed.emit()
	else:sent+=1
var request_action:=""
var queued_path:=""
var queued_body:Dictionary={}
signal action_feedback(message:String)
func action(path:String,body:Dictionary)->void:
	if not online:return
	if busy:
		queued_path=path
		queued_body=body
		return
	request_action=path
	busy=true
	var e:=http.request("http://127.0.0.1:3000"+path,PackedStringArray(["Content-Type: application/json","Authorization: Bearer "+token]),HTTPClient.METHOD_POST,JSON.stringify(body))
	if e!=OK:busy=false;request_action="";action_feedback.emit("Não foi possível enviar a ação.")
func on_response(result:int,code:int,_headers:PackedStringArray,body:PackedByteArray)->void:
	busy=false
	var action_path:=request_action
	request_action=""
	if action_path!="" and code==409:
		var rejected:Variant=JSON.parse_string(body.get_string_from_utf8())
		if rejected is Dictionary and rejected.has("state"):world.apply_combat(rejected["state"]["combat"])
		action_feedback.emit("Ação indisponível: verifique alcance, recarga ou pontos.")
		return
	if result!=HTTPRequest.RESULT_SUCCESS or code!=200:
		online=false
		state_changed.emit()
		if code==401 or code==404:session_lost.emit()
		return
	var data:Variant=JSON.parse_string(body.get_string_from_utf8())
	if not data is Dictionary or data.get("character_id")!=character.get("id"):
		online=false;state_changed.emit();return
	world.map_id=data.get("map","bravamar")
	world.apply_combat(data.get("combat",{}))
	received+=1
	authority=Vector2(data["x"],data["z"])
	zone=data.get("zone","safe")
	var local:=Vector2(position.x,position.z)
	var error:=authority-local
	# Prediction is visual only; correct from authoritative response, including blocked motion.
	if action_path=="/v1/world/respawn" or error.length()>.6 or desired==Vector2.ZERO:
		position.x=authority.x
		position.z=authority.y
	elif error.length()>.12:
		var correction:=local.lerp(authority,.28)
		if walkable(correction):
			position.x=correction.x
			position.z=correction.y
	state_changed.emit()

func play_action(clip:String,duration:int)->void:
	action_clip=clip
	action_until=Time.get_ticks_msec()+duration
	for a in visual.find_children("*","AnimationPlayer",true,false):
		var ap:=a as AnimationPlayer
		if ap.has_animation(clip):
			ap.get_animation(clip).loop_mode=Animation.LOOP_NONE
			ap.play(clip,.05)

func apply_combat(data:Dictionary)->void:
	var was_dead:=dead
	dead=data.get("dead",false)
	if dead and not was_dead:
		play_action("Death",300000)
		if is_instance_valid(weapon):weapon.hide()
	elif was_dead and not dead:
		action_clip=""
		action_until=0
		if is_instance_valid(weapon):weapon.hide()
		AvatarVisual.play(visual,"Idle")
	if not dead and int(data.get("attack_event",0))!=attack_event:
		attack_event=data["attack_event"]
		play_action("Attack" if attack_event%2 else "Attack2",650)
		if is_instance_valid(weapon):weapon.show()
		if world.mob_states.has(world.selected_mob):
			var m:Dictionary=world.mob_states[world.selected_mob]
			var d:=Vector2(m["x"],m["z"])-authority
			if d.length()>.1:visual.rotation.y=atan2(d.x,d.y)
	elif not dead and int(data.get("hurt_event",0))!=hurt_event and Time.get_ticks_msec()>=action_until:
		play_action("RecieveHit",350)
	hurt_event=data.get("hurt_event",0)
