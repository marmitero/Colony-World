extends CharacterBody3D
const Hydrology=preload("res://world/visual/hydrology.gd")
const AvatarVisual=preload("res://avatar_visual.gd")
var visual:Node3D
var geo:Dictionary
var forest_geo:Dictionary
var rust_geo:Dictionary
var prado_geo:Dictionary
var districts_geo:Dictionary={}
var regions:Dictionary
var token:String
var character:Dictionary
var world:Node3D
var http:HTTPRequest
var busy:=false
const MAX_PENDING_MS:=400.0
const DEV_BOAT_PATH:="/v1/world/dev/boat"
var pending_steps:Array[Dictionary]=[]
var pending_ms:=0.0
var inflight_ms:=0.0
var last_send_at:=0
var sent_at:=0
var slow_connection:=false
var latency_ms:=0.0
var received_bytes:=0
var reconciliations:=0
var hard_corrections:=0
var compact_replies:=0
const ClickRoute=preload("res://world/click_route.gd")
const ClickRouteCorridors=preload("res://world/click_route_corridors.gd")
const COLLISION_CELL_METERS:=8.0
var route_corridors:=ClickRouteCorridors.new()
const AUTO_RUN_DISTANCE:=18.0
var target:Variant=null
var walk_path:=PackedVector2Array()
var route_request:=0
var route_pending:=false
var auto_run:=false
var route_stalled:=0.0
var route_best_distance:=INF
var route_retried:=false
var desired:=Vector2.ZERO
var test_direction:=Vector2.ZERO
var interaction_locked:=false
var creative:=false
var running:=false
var authority:=Vector2.ZERO
var zone:="safe"
var boat_id:=""
var boat_seat:=0
var online:=true
var retry_at:=0
var retry_delay:=1000
var recovering:=false
var dead:=false
var guard_until:=0
var attack_event:=0
var hurt_event:=0
var action_until:=0
var action_clip:=""
var weapon:Node3D
var iron_weapon:Node3D
var axe_tool:Node3D
var pickaxe_tool:Node3D
var work_at:=0
const Work=AvatarVisual.Motion.Work
var work_player:AnimationPlayer
var job_tools:Dictionary={}
var job_show_at:=0
var sent_operation:=""
var sent_plot:=0
const FARM_JOBS={"plant":"Plant","harvest":"Harvest","fertilize":"Sow","water":"Sow","feed":"Sow","collect":"Haul","clear":"Forage","adopt":"Gather"}
const GATHER_JOBS={"dew_herb":"Forage","wild_mushroom":"Forage","watch_fragment":"Forage","wheat":"Harvest","meadow_fiber":"Harvest","tide_fish":"Haul","resin":"Gather"}
var work_start:=0
var work_next:=0.
var work_period:=0.
var work_left:=0
var work_recovery:=false
var work_event:=-1
signal tool_impact(effect:String)
var gather_cancel_pending:=false
var gathering_requested:=false
var tree_id:=""
var tree_distance:=0.
var tree_deadline:=0
var tree_repeat:=false
var auto_target:=""
var auto_first:="basic"
var auto_status:=""
var auto_path:PackedVector2Array=[]
var auto_destination:=Vector2.ZERO
var auto_repath_at:=0
var auto_direct:=false
var auto_next_swing_at:=0
var auto_progress_pos:=Vector2.ZERO
var auto_progress_at:=0
signal auto_changed
var walk_clip:="Idle"
var sent:=0
var received:=0
signal state_changed
signal session_lost
signal resynchronized(data:Dictionary)


func setup(w:Node3D,c:Dictionary,state:Dictionary,session:String)->void:
	world=w
	character=c
	token=session
	geo=JSON.parse_string(FileAccess.get_file_as_string("res://world/collision.json"))
	forest_geo=JSON.parse_string(FileAccess.get_file_as_string("res://world/forest_collision.json"))
	prado_geo=JSON.parse_string(FileAccess.get_file_as_string("res://world/prado_collision.json"))
	rust_geo=JSON.parse_string(FileAccess.get_file_as_string("res://world/rust_collision.json"))
	regions=JSON.parse_string(FileAccess.get_file_as_string("res://world/regions.json"))
	for district in regions.get("districts",[]):
		var id:String=district["id"]
		districts_geo[id]=JSON.parse_string(FileAccess.get_file_as_string("res://world/"+id+"_collision.json"))
	for geometry:Dictionary in [geo,forest_geo,prado_geo,rust_geo]+districts_geo.values():
		index_collision_boxes(geometry)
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
	if visual.has_meta("cs01"):work_player=visual.find_children("*","AnimationPlayer",true,false)[0]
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
		iron_weapon=preload("res://world/combat_assets/iron_sword.glb").instantiate() as Node3D
		socket.add_child(iron_weapon)
		iron_weapon.scale=weapon.scale
		iron_weapon.hide()
		axe_tool=preload("res://world/gather_assets/axe.glb").instantiate() as Node3D
		pickaxe_tool=preload("res://world/gather_assets/pickaxe.glb").instantiate() as Node3D
		socket.add_child(axe_tool)
		socket.add_child(pickaxe_tool)
		axe_tool.scale=weapon.scale
		pickaxe_tool.scale=weapon.scale
		if visual.has_meta("cs01"):
			AvatarVisual.Motion.fit(weapon,"wood")
			AvatarVisual.Motion.fit(iron_weapon,"iron")
			AvatarVisual.Motion.fit(axe_tool,"axe")
			AvatarVisual.Motion.fit(pickaxe_tool,"pickaxe")
		hide_tools()
		break
	position=Vector3(state["x"],world.ground_at(Vector2(state["x"],state["z"])),state["z"])
	authority=Vector2(position.x,position.z)
	boat_id=state.get("boat_id","")
	boat_seat=int(state.get("boat_seat",0))
	if boat_id!="":position=world.crew_seat(boat_seat,position)
	zone=state.get("zone","safe")
	creative=state.get("creative",false)
	http=HTTPRequest.new()
	http.timeout=8
	http.use_threads=true
	last_send_at=Time.get_ticks_msec()
	add_child(http)
	http.request_completed.connect(on_response)
	if world.instance_id=="":route_corridors.prepare(self)

func walkable(p:Vector2)->bool:
	if world.instance_id!="":return world.residence_walkable(p)
	var inland:String=world.inland_region_at(p.x,p.y)
	if walkable_in_region(p,inland):return true
	var shore:String=world.shore_access.area(p)
	return shore!="" and walkable_in_region(p,shore,true)

func walkable_in_region(p:Vector2,id:String,shore:bool=false)->bool:
	if districts_geo.has(id):
		for district in regions.get("districts",[]):
			if district["id"]==id:
				var o:Array=district["origin"]
				return local_walkable(p-Vector2(o[0],o[1]),districts_geo[id],shore)
	match id:
		"prado":
			var o:Array=regions["prado_offset"]
			return local_walkable(p-Vector2(o[0],o[1]),prado_geo,shore)
		"bosque":
			var o:Array=regions["forest_offset"]
			return local_walkable(p-Vector2(o[0],o[1]),forest_geo,shore)
		"ferrugem":
			var o:Array=regions["rust_offset"]
			return local_walkable(p-Vector2(o[0],o[1]),rust_geo,shore)
	return local_walkable(p,geo,shore)

func collision_cell(point:Vector2)->Vector2i:
	return Vector2i((point/COLLISION_CELL_METERS).floor())

func index_collision_boxes(geometry:Dictionary)->void:
	var cells:Dictionary={}
	var radius:=float(geometry["radius"])
	for box in geometry["boxes"]:
		var center:=Vector2(box["x"],box["z"])
		var size:=Vector2(box["hx"],box["hz"])
		var angle:=deg_to_rad(float(box["rot"]))
		var direction:=Vector2(cos(angle),sin(angle))
		var basis:=direction.abs()
		var extent:=Vector2(basis.dot(size),Vector2(basis.y,basis.x).dot(size))+Vector2.ONE*radius
		var first:=collision_cell(center-extent)
		var last:=collision_cell(center+extent)
		for x in range(first.x,last.x+1):
			for z in range(first.y,last.y+1):
				var cell:=Vector2i(x,z)
				if not cells.has(cell):cells[cell]=[]
				cells[cell].append([center,size,direction])
	geometry["box_cells"]=cells
	if geometry.has("boundary"):
		var outline:=PackedVector2Array()
		for point in geometry["boundary"]:outline.append(Vector2(point[0],point[1]))
		geometry["footprint"]=outline

func local_walkable(p:Vector2,g:Dictionary,shore:bool=false)->bool:
	if shore:return clear_surface(p,g,true)
	var r:=float(g["radius"])
	var b:Array=g["bounds"]
	if p.x<float(b[0]) or p.x>float(b[1]) or p.y<float(b[2]):return false
	if g.has("max_z"):
		if p.y>float(g["max_z"]):return false
	else:
		var high_tide:=26.5+1.8*sin(p.x*.12)+.9*sin(p.x*.26+1.2)
		if p.y>high_tide-r:
			var on_pier:=false
			for pier in g.get("piers",[]):
				if absf(p.x-float(pier["x"]))<=float(pier["hx"])-r and absf(p.y-float(pier["z"]))<=float(pier["hz"])-r:on_pier=true
			if not on_pier:return false
	if g.has("boundary"):
		var outline:PackedVector2Array=g["footprint"]
		var inside:=Geometry2D.is_point_in_polygon(p,outline)
		if inside:
			for i in range(outline.size()):
				if p.distance_to(Geometry2D.get_closest_point_to_segment(p,outline[i],outline[(i+1)%outline.size()]))<r:
					inside=false
					break
		if not inside:
			for pier in g.get("piers",[]):
				if absf(p.x-float(pier["x"]))<=float(pier["hx"])-r and absf(p.y-float(pier["z"]))<=float(pier["hz"])-r:
					inside=true
					break
		if not inside:return false
	return clear_surface(p,g,false)

func clear_surface(p:Vector2,g:Dictionary,shore:bool)->bool:
	var r:=float(g["radius"])
	for water in g.get("waters",[]):
		if (not shore or water["mode"]!="sea") and Hydrology.blocks(water,p,r):return false
	for box in g["box_cells"].get(collision_cell(p),[]):
		var offset:Vector2=p-box[0]
		var direction:Vector2=box[2]
		var local:=Vector2(offset.dot(Vector2(direction.x,-direction.y)),offset.dot(Vector2(direction.y,direction.x)))
		var size:Vector2=box[1]
		if (local.abs()-size).max(Vector2.ZERO).length_squared()<r*r:return false
	return true
func _physics_process(delta:float)->void:
	if not is_instance_valid(visual):return
	if not online:
		if not busy and Time.get_ticks_msec()>=retry_at:retry_state()
		return
	var d:=Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W):d.y-=1
	if Input.is_physical_key_pressed(KEY_S):d.y+=1
	if Input.is_physical_key_pressed(KEY_A):d.x-=1
	if Input.is_physical_key_pressed(KEY_D):d.x+=1
	if world.map_open:d=Vector2.ZERO
	var directional:=d!=Vector2.ZERO or test_direction!=Vector2.ZERO
	if directional and (target is Vector2 or route_pending):cancel_destination()
	var manual:bool=directional or target is Vector2
	if manual and not interaction_locked and not dead:
		if work_recovery:
			hide_tools()
			action_until=0
		cancel_gather()
		if auto_target!="":cancel_auto_attack()
		if action_clip.begins_with("Attack"):
			action_until=0
			action_clip=""
			hide_weapons()
	if interaction_locked or dead:
		cancel_gather()
		cancel_auto_attack()
		desired=Vector2.ZERO
		if target is Vector2 or route_pending:cancel_destination()
	elif test_direction!=Vector2.ZERO:
		desired=test_direction.normalized()
	elif d!=Vector2.ZERO:
		var r:=deg_to_rad(world.azimuth)
		var v:=Vector3(d.x,0,d.y).rotated(Vector3.UP,r)
		desired=Vector2(v.x,v.z).normalized()
	elif target is Vector2:
		var pos:=Vector2(position.x,position.z)
		while not walk_path.is_empty() and pos.distance_to(walk_path[0])<.25:
			walk_path.remove_at(0)
			route_best_distance=INF
			route_stalled=0.0
		if walk_path.is_empty():
			cancel_destination()
			desired=Vector2.ZERO
		else:
			desired=(walk_path[0]-pos).normalized()
	elif tree_id!="":
		desired=approach_tree(delta)
	elif auto_target!="":
		desired=auto_step()
	else:desired=Vector2.ZERO
	running=tree_id=="" and (Input.is_physical_key_pressed(KEY_SHIFT) or (target is Vector2 and auto_run))
	var speed:=(6.0 if running else 4.5)*float(world.inventory.get("move_factor",1.0))
	var prev:=position
	# Record the exact bounded simulation time the client predicts.
	var accepted_ms:=record_input(delta*1000.0)
	var step:=desired*speed*(accepted_ms/1000.0)
	var p:=Vector2(position.x,position.z)
	var next:=p+step
	if boat_id!="":
		position=world.crew_seat(boat_seat,position)
		visual.position=Vector3.ZERO
		velocity=Vector3.ZERO
	else:
		if not walkable(next):
			if walkable(Vector2(next.x,p.y)):next.y=p.y
			elif walkable(Vector2(p.x,next.y)):next.x=p.x
			else:next=p
		var valid_step:=next-p
		velocity=Vector3(valid_step.x,0,valid_step.y)/maxf(delta,.001)
		move_and_slide()
		position.y=world.ground_at(Vector2(position.x,position.z))
		visual.position=visual.position.lerp(Vector3.ZERO,minf(delta*12.0,1.0))
		ground_visual()
	var actual:=Vector2(position.x-prev.x,position.z-prev.z) if boat_id=="" else Vector2.ZERO
	if target is Vector2 and accepted_ms>.001:
		var remaining:=Vector2(position.x,position.z).distance_to(walk_path[0])
		if remaining<route_best_distance-.04:
			route_best_distance=remaining
			route_stalled=0.0
		else:
			route_stalled+=delta
		if route_stalled>.6:
			if route_retried:
				cancel_destination()
				action_feedback.emit("Caminho bloqueado. Escolha outro destino.")
			else:
				walk_to(target,true)
	if actual.length()>.0002:
		visual.rotation.y=lerp_angle(visual.rotation.y,atan2(actual.x,actual.y),minf(delta*15,1))
		walk_clip="Run" if running else "Walk"
	else:walk_clip="Idle"
	if manual and not interaction_locked and action_clip in Work.JOBS:
		action_until=0
		hide_tools()
		action_clip=""
	if not dead and boat_id!="" and visual.has_meta("cs01"):
		guard_until=0
		hide_tools()
		hide_weapons()
		action_clip=""
		action_until=0
		AvatarVisual.play(visual,"Idle")
	elif not dead and interaction_locked and world.refining.get("active","")!="":
		var recipe:String=world.refining.get("active","")
		if work_player==null:
			hide_tools()
			hide_weapons()
			AvatarVisual.play(visual,"PickUp")
		elif action_until<=Time.get_ticks_msec() or action_clip in Work.JOBS:
			var craft:="Gather"
			if recipe in ["pine_plank_t1","charcoal_t1"]:craft="Split"
			elif recipe.contains("ingot") or recipe.contains("quartz") or recipe=="crown_iron_t2":craft="Hammer"
			play_job(craft,true)
	elif not dead and not manual and not interaction_locked and not gather_cancel_pending and world.gathering.get("active","")!="":
		play_work()
	elif dead:
		hide_tools()
		if action_clip!="Death":play_action("Death",0)
	elif action_clip=="Plant" and Time.get_ticks_msec()>=action_until and desired==Vector2.ZERO and world.gathering.get("active","")=="" and boat_id=="":
		play_job("Sow")
	elif Time.get_ticks_msec()>=action_until:
		hide_tools()
		hide_weapons()
		action_clip=""
		if work_player!=null and walk_clip=="Idle" and Time.get_ticks_msec()<guard_until and not interaction_locked and world.inventory.get("equipment",{}).get("weapon","")!="":
			show_equipped_weapon()
			AvatarVisual.play(visual,"Idle_Attacking",.09)
		else:
			AvatarVisual.play(visual,walk_clip)
	if action_clip in Work.JOBS and Time.get_ticks_msec()>=job_show_at:
		show_job_tool()
	var now:=Time.get_ticks_msec()
	var stalled:=busy and now-sent_at>=1200
	if stalled!=slow_connection:
		slow_connection=stalled
		state_changed.emit()
	if not busy and queued_path!="":
		var path:=queued_path
		var body:=queued_body
		queued_path=""
		action(path,body)
		return
	var active:bool=desired!=Vector2.ZERO or auto_target!="" or world.gathering.get("active","")!="" or world.refining.get("active","")!=""
	var interval:=100 if active or zone in ["arena","pvp"] else 160 if not world.peer_nodes.is_empty() else 220
	if not busy and (now-last_send_at>=interval or pending_ms>=MAX_PENDING_MS-.1):
		send()

func ground_visual()->void:
	if boat_id!="":return
	var displayed:=position+visual.position
	visual.position.y=world.ground_at(Vector2(displayed.x,displayed.z))-position.y

func record_input(ms:float)->float:
	var allowed:=minf(ms,maxf(0,MAX_PENDING_MS-pending_ms-inflight_ms))
	if allowed<=.001:return 0.0
	if pending_steps.size()>0:
		var last:Dictionary=pending_steps[-1]
		if is_equal_approx(float(last["dx"]),desired.x) and is_equal_approx(float(last["dz"]),desired.y) and bool(last["run"])==running:
			last["ms"]=float(last["ms"])+allowed
			pending_steps[-1]=last
			pending_ms+=allowed
			return allowed
	if pending_steps.size()>=32:return 0.0
	pending_steps.append({"dx":desired.x,"dz":desired.y,"run":running,"ms":allowed})
	pending_ms+=allowed
	return allowed

func replay_pending(start:Vector2)->Vector2:
	var p:=start
	var factor:=float(world.inventory.get("move_factor",1.0))
	for sample in pending_steps:
		var dir:=Vector2(sample["dx"],sample["dz"])
		if dir.length()>1.0:dir=dir.normalized()
		var amount:=dir*(6.0 if sample["run"] else 4.5)*factor*float(sample["ms"])/1000.0
		var steps:=maxi(1,ceili(amount.length()/.12))
		var part:=amount/float(steps)
		for i in range(steps):
			var next:=p+part
			if walkable(next):p=next
			else:
				if walkable(Vector2(next.x,p.y)):p.x=next.x
				if walkable(Vector2(p.x,next.y)):p.y=next.y
	return p

func send()->void:
	var headers:=PackedStringArray(["Content-Type: application/json","Authorization: Bearer "+token])
	var body:=JSON.stringify({"dx":desired.x,"dz":desired.y,"run":running,"steps":pending_steps,"compact":true})
	inflight_ms=pending_ms
	pending_steps=[]
	pending_ms=0
	busy=true
	sent_at=Time.get_ticks_msec()
	last_send_at=sent_at
	var err:=http.request("http://127.0.0.1:3000/v1/world/move",headers,HTTPClient.METHOD_POST,body)
	if err!=OK:
		busy=false
		begin_reconnect()
	else:sent+=1
var request_action:=""
var queued_path:=""
var queued_body:Dictionary={}
signal action_feedback(message:String)
signal residence_response(data:Dictionary,success:bool)
signal building_response(success:bool)
signal farm_response(success:bool)
signal market_response(data:Dictionary,success:bool)
signal contract_response(data:Dictionary,success:bool)
func action(path:String,body:Dictionary)->void:
	if not online:return
	if busy:
		queued_path=path
		queued_body=body
		return
	if path in ["/v1/world/gather","/v1/world/craft","/v1/world/respawn","/v1/world/residence","/v1/world/building","/v1/world/dev/residence",DEV_BOAT_PATH,"/v1/world/naval"]:
		pending_steps.clear()
		pending_ms=0.0
	sent_plot=int(body.get("building_id",0)) if path=="/v1/world/farm" else 0
	sent_operation=body.get("op","")
	request_action=path
	busy=true
	sent_at=Time.get_ticks_msec()
	var e:=http.request("http://127.0.0.1:3000"+path,PackedStringArray(["Content-Type: application/json","Authorization: Bearer "+token]),HTTPClient.METHOD_POST,JSON.stringify(body))
	if e!=OK:busy=false;request_action="";begin_reconnect()
func on_response(result:int,code:int,_headers:PackedStringArray,body:PackedByteArray)->void:
	busy=false
	inflight_ms=0.0
	slow_connection=false
	latency_ms=lerpf(latency_ms,float(Time.get_ticks_msec()-sent_at),.25) if latency_ms>0 else float(Time.get_ticks_msec()-sent_at)
	received_bytes+=body.size()
	var operation:=sent_operation
	var plot_id:=sent_plot
	var action_path:=request_action
	request_action=""
	if action_path=="/v1/world/gather":gathering_requested=false
	if action_path==DEV_BOAT_PATH and code in [404,405,409]:
		var rejection:Variant=JSON.parse_string(body.get_string_from_utf8())
		if rejection is Dictionary and rejection.get("error")=="travel_unavailable":
			action_feedback.emit("Use /barco em terra, com o personagem vivo e fora de uma zona PvP.")
		else:
			action_feedback.emit("Comando /barco indisponível. Feche o jogo e abra a versão atualizada pelo launcher local.")
		state_changed.emit()
		return
	if action_path in ["/v1/world/dev/residence","/v1/world/dev/creative"] and code in [404,405,409]:
		if code in [404,405]:
			action_feedback.emit("Comando indisponível nesta versão do servidor. Feche o jogo e inicie a versão P1.7 pelo jogar.bat.")
			state_changed.emit()
			return
		action_feedback.emit("Comando de teste indisponível. Inicie pelo jogar.bat com personagem vivo.")
		state_changed.emit()
		return
	if action_path=="/v1/world/naval" and code==409:
		action_feedback.emit("Manobra indisponível. Confira o cais, a tripulação ou o porão.")
		state_changed.emit()
		return
	if action_path=="/v1/world/contracts" and code==409:
		var rejected:Variant=JSON.parse_string(body.get_string_from_utf8())
		contract_response.emit(rejected if rejected is Dictionary else {},false)
		state_changed.emit()
		return
	if action_path=="/v1/world/market" and code==409:
		var rejected:Variant=JSON.parse_string(body.get_string_from_utf8())
		market_response.emit(rejected if rejected is Dictionary else {},false)
		state_changed.emit()
		return
	if action_path=="/v1/world/farm" and code==409:
		farm_response.emit(false)
		state_changed.emit()
		return
	if action_path=="/v1/world/building" and code==409:
		building_response.emit(false)
		action_feedback.emit("Construção indisponível: confira materiais, nível, espaço e propriedade.")
		state_changed.emit()
		return
	if action_path=="/v1/world/residence" and code==409:
		var rejection:Variant=JSON.parse_string(body.get_string_from_utf8())
		if rejection is Dictionary:residence_response.emit(rejection,false)
		state_changed.emit()
		return
	if action_path!="" and code==409:
		var rejected:Variant=JSON.parse_string(body.get_string_from_utf8())
		if rejected is Dictionary and rejected.has("state"):
			world.inventory=rejected["state"].get("inventory",world.inventory)
			world.apply_gather(rejected["state"].get("gather",world.gathering))
			world.apply_combat(rejected["state"]["combat"])
		action_feedback.emit("Ação indisponível: confira requisitos, ouro, espaço, vida ou recarga.")
		state_changed.emit()
		return
	if result!=HTTPRequest.RESULT_SUCCESS or code!=200:
		if code==401 or code==404:
			online=false
			state_changed.emit()
			set_physics_process(false)
			session_lost.emit()
		else:begin_reconnect()
		return
	var data:Variant=JSON.parse_string(body.get_string_from_utf8())
	if not data is Dictionary or data.get("character_id")!=character.get("id"):
		begin_reconnect();return
	if recovering:
		recovering=false
		online=true
		retry_delay=1000
		attack_event=int(data.get("combat",{}).get("attack_event",0))
		hurt_event=int(data.get("combat",{}).get("hurt_event",0))
		world.mob_events.clear()
		for m in data.get("combat",{}).get("mobs",[]):world.mob_events[m["id"]]=int(m.get("event",0))
		resynchronized.emit(data)
		action_feedback.emit("Conexão restabelecida.")
	world.day_cycle.synchronize(int(data.get("server_time_ms",0)),Time.get_ticks_msec()-sent_at)
	creative=data.get("creative",false)
	world.careers=data.get("careers",world.careers)
	world.craft_cd_ms=int(data.get("craft_cd_ms",0))
	world.refining=data.get("refine",{})
	var changed_instance:bool=world.instance_id!=data.get("instance","")
	world.map_id=data.get("map","bravamar")
	if changed_instance:world.show_instance(data.get("instance",""))
	if data.has("buildings"):world.apply_buildings(data["buildings"])
	if data.has("farm"):world.apply_farm(data["farm"])
	world.inventory=data.get("inventory",world.inventory)
	var old_event:=int(world.gathering.get("event",0))
	world.apply_gather(data.get("gather",{}))
	var awarded:=int(world.gathering.get("event",0))>old_event and action_path!="reconnect" and not gather_cancel_pending
	if awarded and action_clip in Work.CONTACT and work_player!=null:
		confirm_work(world.gathering)

	if world.gathering.get("active","")=="":
		gather_cancel_pending=false
		if not work_recovery and action_clip not in Work.JOBS:hide_tools()
	authority=Vector2(data["x"],data["z"])
	zone=data.get("zone","safe")
	world.apply_combat(data.get("combat",{}))
	var next_boat:=String(data.get("boat_id",""))
	var changed_boat:=next_boat!=boat_id
	boat_id=next_boat
	boat_seat=int(data.get("boat_seat",0))
	world.apply_naval(data.get("naval",{}))
	world.apply_peers(data.get("peers",[]))
	received+=1
	if data.get("compact",false):compact_replies+=1
	# A response acknowledges only sent inputs. Replay unsent input on the
	# authoritative position instead of comparing it to a newer client frame.
	var previous_display:=position+visual.position
	var repositioned:=action_path in ["/v1/world/dev/residence",DEV_BOAT_PATH,"/v1/world/respawn"]
	var hard:bool=changed_boat or changed_instance or repositioned or action_path=="reconnect" or dead
	if hard:
		if tree_id!="":cancel_gather()
		pending_steps.clear()
		pending_ms=0.0
	var predicted:=authority if hard or boat_id!="" else replay_pending(authority)
	if boat_id!="":
		position=world.crew_seat(boat_seat,position)
	else:
		position=Vector3(predicted.x,world.ground_at(predicted),predicted.y)
	var correction:=previous_display-position
	if hard or boat_id!="" or correction.length()>2.4:
		if not hard and boat_id=="":hard_corrections+=1
		visual.position=Vector3.ZERO
	else:
		if correction.length()>.05:reconciliations+=1
		visual.position=correction
	ground_visual()
	if changed_boat or changed_instance or repositioned:
		cancel_destination()
		cancel_auto_attack()
		world.set_focus(position,world.zoom)
	state_changed.emit()
	if action_path=="/v1/world/dev/creative":
		action_feedback.emit("Modo criativo ATIVADO · sem custo ou XP." if creative else "Modo criativo DESATIVADO.")
	elif action_path=="/v1/world/dev/residence":
		action_feedback.emit("Teste de residência preparado. Abra R ou fale com Sela.")
	elif action_path==DEV_BOAT_PATH:
		action_feedback.emit("Teste naval pronto. Pressione H no cais de Porto Junco.")
	elif action_path=="/v1/world/contracts":
		contract_response.emit(data,true)
	elif action_path=="/v1/world/market":
		market_response.emit(data,true)
	elif action_path=="/v1/world/farm":
		var job:String=FARM_JOBS.get(operation,"")
		play_job(job,false,plot_id)
		farm_response.emit(true)
	elif action_path=="/v1/world/building":
		if operation in ["place","edit","dismantle"]:play_job("Hammer")
		building_response.emit(true)
		action_feedback.emit("Construção atualizada.")
	elif action_path=="/v1/world/residence":residence_response.emit(data,true)
	elif action_path=="/v1/world/craft":
		action_feedback.emit("Refino iniciado. Permaneça na estação." if world.refining.get("active","")!="" else "Preparo concluído: lote produzido.")
	elif action_path=="/v1/world/refine_stop":action_feedback.emit("Refino cancelado; materiais preservados.")
	elif action_path=="/v1/world/equipment":action_feedback.emit("Equipamento atualizado.")
	elif action_path=="/v1/world/buy":action_feedback.emit("Compra concluída. Item adicionado à bolsa.")
	elif action_path=="/v1/world/potion":action_feedback.emit("Poção consumida. Vida recuperada.")
	elif action_path=="/v1/world/consume":action_feedback.emit("Consumível usado. Efeito temporário ativo.")

func play_action(clip:String,duration:int)->void:
	if clip in ["Attack","Attack2","RecieveHit"]:
		guard_until=Time.get_ticks_msec()+duration+1250
	else:
		guard_until=0
	if visual.has_meta("cs01"):
		hide_tools()
		hide_weapons()
	action_clip=clip
	action_until=Time.get_ticks_msec()+duration
	AvatarVisual.play_once(visual,clip)

func apply_combat(data:Dictionary)->void:
	var was_dead:=dead
	dead=data.get("dead",false)
	if dead:cancel_auto_attack()
	if dead and not was_dead:
		play_action("Death",0)
		hide_weapons()
	elif was_dead and not dead:
		action_clip=""
		action_until=0
		hide_weapons()
		AvatarVisual.play(visual,"Idle")
	if not dead and int(data.get("attack_event",0))!=attack_event:
		attack_event=data["attack_event"]
		play_action("Attack" if attack_event%2 else "Attack2",650)
		show_equipped_weapon()
		var targets:Dictionary=world.combat_targets()
		if targets.has(world.selected_mob):
			var m:Dictionary=targets[world.selected_mob]
			var d:=Vector2(m["x"],m["z"])-authority
			if d.length()>.1:visual.rotation.y=atan2(d.x,d.y)
	if not dead and int(data.get("hurt_event",0))!=hurt_event:
		play_action("RecieveHit",350)
	hurt_event=data.get("hurt_event",0)

func start_auto_attack(id:String,kind:String="basic")->void:
	if boat_id!="":return
	cancel_gather()
	var targets:Dictionary=world.combat_targets()
	if dead or interaction_locked or not targets.has(id):return
	var mob:Dictionary=targets[id]
	if int(mob["hp"])<=0:return
	if auto_target!=id:
		auto_path.clear()
		auto_repath_at=0
		auto_direct=false
		auto_next_swing_at=0
		auto_progress_pos=authority
		auto_progress_at=Time.get_ticks_msec()
	auto_target=id
	auto_first=kind
	cancel_destination()
	auto_status="Aproximando"
	auto_changed.emit()

func cancel_auto_attack()->void:
	if auto_target=="":return
	auto_target=""
	auto_first="basic"
	auto_path.clear()
	auto_status=""
	# Don't enqueue a further hit after cancel. An already accepted server hit remains valid.
	if queued_path=="/v1/world/attack":
		queued_path=""
		queued_body={}
	auto_changed.emit()

func cancel_destination()->void:
	route_request+=1
	route_pending=false
	target=null
	walk_path.clear()
	auto_run=false
	route_stalled=0.0
	route_best_distance=INF

func walk_to(destination:Vector2,retry:bool=false)->void:
	if boat_id!="":return
	if dead or interaction_locked:return
	if not walkable(destination):
		action_feedback.emit("Escolha um destino em terreno acessível.")
		return
	cancel_destination()
	cancel_auto_attack()
	cancel_gather()
	var request:=route_request
	route_pending=true
	var start:=Vector2(position.x,position.z)
	var path:=await ClickRoute.find(self,start,destination,request,not retry)
	if not is_inside_tree() or request!=route_request:return
	route_pending=false
	if path.is_empty():
		action_feedback.emit("Caminho bloqueado. Escolha outro destino.")
		return
	var length:=0.0
	var last:=start
	for point in path:
		length+=last.distance_to(point)
		last=point
	auto_run=length>=AUTO_RUN_DISTANCE
	route_retried=retry
	walk_path=path
	target=destination

func route_clear(a:Vector2,b:Vector2)->bool:
	var n:=maxi(1,ceili(a.distance_to(b)/.35))
	for i in range(1,n+1):
		if not walkable(a.lerp(b,float(i)/n)):return false
	return true

func route_to(a:Vector2,b:Vector2)->PackedVector2Array:
	# Local navigation grid around the player and target; no teleport or client position command.
	var spacing:=.65
	var origin:=Vector2(minf(a.x,b.x)-4,minf(a.y,b.y)-4)
	var size:=Vector2i(ceili((absf(a.x-b.x)+8)/spacing)+1,ceili((absf(a.y-b.y)+8)/spacing)+1)
	var grid:=AStarGrid2D.new()
	grid.region=Rect2i(Vector2i.ZERO,size)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var start:=Vector2i(((a-origin)/spacing).round())
	for x in range(size.x):
		for z in range(size.y):
			var cell:=Vector2i(x,z)
			if not walkable(origin+Vector2(cell)*spacing):grid.set_point_solid(cell)
	grid.set_point_solid(start,false)
	var goals:Array[Vector2i]=[]
	for x in range(size.x):
		for z in range(size.y):
			var cell:=Vector2i(x,z)
			var p:=origin+Vector2(cell)*spacing
			if p.distance_to(b)<=1.7 and not grid.is_point_solid(cell) and route_clear(p,b):goals.append(cell)
	goals.sort_custom(func(x:Vector2i,y:Vector2i):return Vector2(x).distance_squared_to(Vector2(start))<Vector2(y).distance_squared_to(Vector2(start)))
	for end in goals:
		var ids:=grid.get_id_path(start,end)
		if not ids.is_empty():
			var path:=PackedVector2Array()
			for i in range(1,ids.size()):path.append(origin+Vector2(ids[i])*spacing)
			return path
	return PackedVector2Array()

func auto_step()->Vector2:
	var targets:Dictionary=world.combat_targets()
	if dead or interaction_locked or world.inventory.get("equipment",{}).get("weapon","")=="" or auto_target!=world.selected_mob or not targets.has(auto_target):
		cancel_auto_attack()
		return Vector2.ZERO
	var mob:Dictionary=targets[auto_target]
	var destination:=Vector2(mob["x"],mob["z"])
	var pos:=Vector2(position.x,position.z)
	var gap:=destination-authority
	if int(mob["hp"])<=0 or world.region_at(float(mob["x"]),float(mob["z"]))!=world.map_id or gap.length()>22:
		cancel_auto_attack()
		return Vector2.ZERO
	var in_range:=gap.length()<=2.05 and pos.distance_to(destination)<=2.1 and route_clear(authority,destination)
	if in_range:
		auto_status="Atacando"
		auto_path.clear()
		auto_repath_at=0
		auto_progress_at=Time.get_ticks_msec()
		if gap.length()>.1:visual.rotation.y=atan2(gap.x,gap.y)
		if not busy and queued_path=="" and Time.get_ticks_msec()>=auto_next_swing_at and int(world.combat.get("basic_cd_ms",0))<=0:
			auto_next_swing_at=Time.get_ticks_msec()+250
			var kind:=auto_first
			if kind=="cut" and (int(world.combat.get("cut_cd_ms",0))>0 or int(world.combat.get("energy",0))<12):kind="basic"
			auto_first="basic"
			action("/v1/world/attack",{"target":auto_target,"kind":kind})
		return Vector2.ZERO
	auto_status="Aproximando"
	if Time.get_ticks_msec()<action_until and action_clip.begins_with("Attack"):return Vector2.ZERO
	var now:=Time.get_ticks_msec()
	if authority.distance_to(auto_progress_pos)>.45:
		auto_progress_pos=authority
		auto_progress_at=now
	if now-auto_progress_at>4500:
		cancel_auto_attack()
		action_feedback.emit("Caminho bloqueado. Aproxime-se manualmente e ataque novamente.")
		return Vector2.ZERO
	if now>=auto_repath_at or destination.distance_to(auto_destination)>1.1:
		auto_repath_at=now+850
		auto_destination=destination
		auto_direct=route_clear(pos,destination)
		auto_path=PackedVector2Array() if auto_direct else route_to(pos,destination)
	if auto_direct:return (destination-pos).normalized()
	while not auto_path.is_empty() and pos.distance_to(auto_path[0])<.3:auto_path.remove_at(0)
	if auto_path.is_empty():return Vector2.ZERO
	return (auto_path[0]-pos).normalized()


func hide_weapons()->void:
	if is_instance_valid(weapon):weapon.hide()
	if is_instance_valid(iron_weapon):iron_weapon.hide()
func show_equipped_weapon()->void:
	hide_weapons()
	var id:String=world.inventory.get("equipment",{}).get("weapon","")
	if id in ["weapon_iron_sword","weapon_steel_sword"] and is_instance_valid(iron_weapon):iron_weapon.show()
	elif id=="weapon_wood_sword" and is_instance_valid(weapon):weapon.show()


# Find the near bark once, at blade height, ignoring foliage above the cut.
# Sample the actual mesh since several resources have no trunk collider.
func chop_distance(id:String,center:Vector2)->float:
	var outward:=(authority-center).normalized()
	var reach:float=Work.TARGET.Chop.z
	var tree:Node3D=world.resource_nodes.get(id)
	if tree==null or outward==Vector2.ZERO:return reach
	var foot:=center+outward*reach
	var at:=Vector3(center.x,world.ground_at(foot)+Work.TARGET.Chop.y,center.y)
	var axis:=Vector3(outward.x,0,outward.y)
	var surface:=-INF
	var meshes:=tree.find_children("*","MeshInstance3D",true,false)
	if tree is MeshInstance3D:meshes.append(tree)
	for part:MeshInstance3D in meshes:
		if part.mesh==null:continue
		var a:=part.to_local(at+axis*.65)
		var b:=part.to_local(at-axis*.35)
		var faces:=part.mesh.get_faces()
		for j in range(0,faces.size(),3):
			var point:Variant=Geometry3D.segment_intersects_triangle(a,b,faces[j],faces[j+1],faces[j+2])
			if point!=null:surface=maxf(surface,axis.dot(part.to_global(point)-at))
	return reach if not is_finite(surface) else reach+surface-.025

# Move through ordinary input prediction and wait for the server position.
func approach_tree(delta:float)->Vector2:
	var resource:Dictionary=world.resource_states.get(tree_id,{})
	if resource.is_empty() or resource.get("charges",0)<=0 or boat_id!="" or Time.get_ticks_msec()>tree_deadline:
		cancel_gather()
		action_feedback.emit("Aproxime-se do tronco por um lado livre.")
		return Vector2.ZERO
	var center:=Vector2(resource.x,resource.z)
	var gap:=center-Vector2(position.x,position.z)
	var error:=gap.length()-tree_distance
	if absf(error)>.006:
		var direction:=gap.normalized() if gap.length_squared()>.0001 else Vector2.RIGHT
		var stride:=4.5*delta*float(world.inventory.get("move_factor",1.0))
		return direction*clampf(error/maxf(.001,stride),-1.,1.)
	if not busy and absf(authority.distance_to(center)-tree_distance)<=.012:
		var id:=tree_id
		tree_id=""
		desired=Vector2.ZERO
		action("/v1/world/gather",{"node":id,"continuous":tree_repeat})
	return Vector2.ZERO

func start_gather(id:String,continuous:bool)->void:
	if boat_id!="":return
	if dead or interaction_locked or gathering_requested or id=="":return
	cancel_auto_attack()
	cancel_destination()
	desired=Vector2.ZERO
	gather_cancel_pending=false
	gathering_requested=true
	work_at=0
	if work_player!=null and world.resource_states.get(id,{}).get("tool","")=="axe":
		var resource:Dictionary=world.resource_states[id]
		tree_id=id
		tree_distance=chop_distance(id,Vector2(resource.x,resource.z))
		tree_deadline=Time.get_ticks_msec()+2200
		tree_repeat=continuous
		return
	action("/v1/world/gather",{"node":id,"continuous":continuous})

func cancel_gather()->void:
	if tree_id!="":
		tree_id=""
		gathering_requested=false
		return
	if gather_cancel_pending:return
	if world==null or (world.gathering.get("active","")=="" and not gathering_requested):return
	gather_cancel_pending=true
	gathering_requested=false
	hide_tools()
	action_until=0
	action_clip=""
	if queued_path=="/v1/world/gather":
		queued_path=""
		queued_body={}
	action("/v1/world/gather_stop",{})

# The server grants a charge after several strokes. Fit any surplus time
# into the ready pose, preserving the authored downswing and recovery.
func schedule_work(ms:int,after_hit:bool)->void:
	var hit:float=Work.CONTACT[action_clip]/30.
	var length:float=Work.FRAMES[action_clip]/30.
	var remaining:=ms/1000.
	var lead:=length if after_hit else hit
	work_left=maxi(0,floori((remaining-lead)/length))
	work_period=length+maxf(0.,remaining-lead-work_left*length)/(work_left+1)
	work_next=remaining-work_left*work_period
	work_start=Time.get_ticks_msec()

func drive_work(now:int)->void:
	var elapsed:=(now-work_start)/1000.
	var hit:float=Work.CONTACT[action_clip]/30.
	var length:float=Work.FRAMES[action_clip]/30.
	var until:=work_next-elapsed
	if until<=0. and work_left>0:
		work_left-=1
		work_next+=work_period
		work_player.seek(hit,true)
		impact_feedback()
		return
	# Stretch only the breathing segment. Recovery runs at authored speed.
	var phase:=hit-until
	var ready:=4./30. if action_clip=="Chop" else 7./30.
	var spare:=work_period-length
	if phase<ready:
		phase+=spare
		if phase<-.00001:phase+=length
		else:phase=maxf(0.,phase)*ready/(ready+spare)
	elif work_left==0:
		# Hold one pose sample before contact until the authoritative award arrives.
		phase=minf(phase,hit-1./240.)
	work_player.seek(phase,true)

func confirm_work(data:Dictionary)->void:
	var event:=int(data.get("event",0))
	if event==work_event:return
	work_event=event
	var hit:float=Work.CONTACT[action_clip]/30.
	work_player.speed_scale=1.
	work_player.seek(hit,true)
	impact_feedback()
	work_recovery=true
	action_until=Time.get_ticks_msec()+roundi((Work.FRAMES[action_clip]/30.-hit)*1000.)
	if data.get("active","")!="":
		schedule_work(int(data["remaining_ms"]),true)

func impact_feedback()->void:
	var wood:=action_clip=="Chop"
	tool_impact.emit("wood" if wood else "stone")
	var fx:=CPUParticles3D.new()
	fx.emitting=false
	fx.one_shot=true
	fx.amount=7
	fx.explosiveness=.96
	fx.lifetime=.32
	fx.direction=Vector3.UP
	fx.spread=65.
	fx.initial_velocity_min=.65
	fx.initial_velocity_max=1.65
	fx.gravity=Vector3.DOWN*6.
	var chip:=BoxMesh.new()
	chip.size=Vector3(.018,.012,.045 if wood else .022)
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("#bc8652") if wood else Color("#acb4bd")
	chip.material=mat
	fx.mesh=chip
	add_child(fx)
	fx.top_level=true
	fx.global_position=visual.to_global(Work.TARGET[action_clip])
	fx.finished.connect(fx.queue_free)
	fx.emitting=true

# Visual only. Start single jobs after the accepted server response.
func play_job(clip:String,continuous:=false,plot_id:=0)->void:
	if work_player==null or clip not in Work.JOBS or dead or boat_id!="":return
	if continuous and action_clip==clip and work_player.current_animation==clip:return
	var now:=Time.get_ticks_msec()
	if not continuous and (desired!=Vector2.ZERO or world.gathering.get("active","")!="" or (now<action_until and action_clip not in Work.JOBS)):return
	if plot_id>0:
		var plot:Dictionary=world.building_by_id(plot_id)
		if not plot.is_empty():
			var toward:=Vector2(plot.x,plot.z)-authority
			if toward.length_squared()>.01:visual.rotation.y=atan2(toward.x,toward.y)
	hide_tools()
	hide_weapons()
	guard_until=0
	action_clip=clip
	action_until=0 if continuous else now+roundi(Work.JOBS[clip]*1000.)
	job_show_at=now+120
	AvatarVisual.play(visual,clip,.12)
	if not continuous:work_player.seek(0.,true)

func show_job_tool()->void:
	if action_clip=="Split":
		axe_tool.show()
		return
	if action_clip not in ["Plant","Hammer"]:return
	if not job_tools.has(action_clip):
		var scene:=preload("res://world/gather_assets/cw_hoe.glb") if action_clip=="Plant" else preload("res://world/gather_assets/cw_hammer.glb")
		var prop:=scene.instantiate() as Node3D
		axe_tool.get_parent().add_child(prop)
		prop.transform=axe_tool.transform
		job_tools[action_clip]=prop
	job_tools[action_clip].show()

func hide_tools()->void:
	for prop in job_tools.values():prop.hide()
	if work_player!=null and (work_start!=0 or work_recovery):
		work_player.speed_scale=1.
		work_recovery=false
		work_start=0
	if is_instance_valid(axe_tool):axe_tool.hide()
	if is_instance_valid(pickaxe_tool):pickaxe_tool.hide()

func play_work()->void:
	guard_until=0
	var id:String=world.gathering.get("active","")
	if not world.resource_states.has(id):
		hide_tools()
		if action_clip in Work.CONTACT or action_clip in Work.JOBS:
			action_clip=""
			AvatarVisual.play(visual,"Idle")
		return
	var resource:Dictionary=world.resource_states[id]
	var gap:=Vector2(resource["x"],resource["z"])-authority
	if gap.length()>.1:visual.rotation.y=atan2(gap.x,gap.y)
	hide_weapons()
	var tool:String=resource["tool"]
	if visual.has_meta("cs01"):
		var clip:String=AvatarVisual.Motion.TOOLS.get(tool,"PickUp")
		var now:=Time.get_ticks_msec()
		if now<action_until and action_clip not in ["Chop","Mine","PickUp"]:
			hide_tools()
			return
		if clip in ["Chop","Mine"]:
			# Blend only on entry. AnimationPlayer owns the full strike and recovery.
			if action_clip!=clip or work_at==0:
				hide_tools()
				action_clip=clip
				action_until=0
				work_at=now+120
				work_recovery=false
				if world.gathering.has("remaining_ms"):schedule_work(int(world.gathering["remaining_ms"]),false)
			AvatarVisual.play(visual,clip)
			if work_start!=0 and now>=work_at:
				if work_recovery and now<action_until:return
				work_recovery=false
				work_player.speed_scale=0.
				drive_work(now)
			axe_tool.visible=clip=="Chop" and now>=work_at
			pickaxe_tool.visible=clip=="Mine" and now>=work_at
			return
		if resource.has("item"):
			play_job(GATHER_JOBS.get(resource.item,"Gather"),true)
			return
		hide_tools()
		if now>=work_at or action_clip in ["Chop","Mine"]:
			play_action(clip,850)
			work_at=now+1350
		if now>=action_until:AvatarVisual.play(visual,"Idle")
		return
	if is_instance_valid(axe_tool):axe_tool.visible=tool=="axe"
	if is_instance_valid(pickaxe_tool):pickaxe_tool.visible=tool=="pickaxe"
	if Time.get_ticks_msec()>=work_at:
		play_action("PickUp" if tool=="hand" else "Attack",850)
		work_at=Time.get_ticks_msec()+1350


func begin_reconnect()->void:
	guard_until=0
	online=false
	recovering=true
	work_event=-1
	slow_connection=false
	pending_steps.clear()
	pending_ms=0.0
	inflight_ms=0.0
	visual.position=Vector3.ZERO
	desired=Vector2.ZERO
	cancel_destination()
	velocity=Vector3.ZERO
	queued_path=""
	queued_body={}
	auto_target=""
	auto_status=""
	auto_path.clear()
	tree_id=""
	gathering_requested=false
	gather_cancel_pending=false
	action_until=0
	action_clip=""
	hide_tools()
	hide_weapons()
	AvatarVisual.play(visual,"Idle")
	world.apply_peers([])
	retry_at=Time.get_ticks_msec()+retry_delay
	retry_delay=mini(retry_delay*2,8000)
	state_changed.emit()

func retry_state()->void:
	busy=true
	request_action="reconnect"
	sent_at=Time.get_ticks_msec()
	var e:=http.request("http://127.0.0.1:3000/v1/world/state",PackedStringArray(["Authorization: Bearer "+token]),HTTPClient.METHOD_GET)
	if e!=OK:
		busy=false
		request_action=""
		begin_reconnect()

