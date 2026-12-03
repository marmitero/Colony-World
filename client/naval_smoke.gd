extends SceneTree

const World=preload("res://world/bravamar.gd")
const Player=preload("res://world/player.gd")

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var world:=World.new()
	root.add_child(world)
	world.set_process(false)
	var captain:=Player.new()
	world.player=captain
	world.add_child(captain)
	captain.setup(world,{"id":"captain"},{"x":-375,"z":1023,"boat_id":"captain"},"")
	captain.set_physics_process(false)
	world.apply_naval({"boat":{"owner":"captain","x":-375,"z":1023,"heading":0,"moored":true}})
	world.apply_peers([{"character_id":"crew","name":"Tripulação","x":-375,"z":1023,"boat_id":"captain","boat_seat":1}])
	await process_frame
	await process_frame
	var first:Vector3=world.crew_seat(0,Vector3.ZERO)
	var second:Vector3=world.crew_seat(1,Vector3.ZERO)
	var crew:Node3D=world.peer_nodes["crew"]
	var ok:=first.distance_to(second)>1.4 and absf(first.y)<.2 and crew.position.distance_to(second)<.09
	world.apply_naval({"boat":{"owner":"captain","x":-375,"z":1029,"heading":0,"moored":false}})
	await process_frame
	await process_frame
	ok=ok and crew.position.distance_to(world.crew_seat(1,Vector3.ZERO))<.09 and crew.position.z>1028
	world.apply_naval({})
	await process_frame
	ok=ok and not is_instance_valid(world.coastal_boat)
	world.queue_free()
	await process_frame
	if ok:print("CW_NAVAL_OK")
	else:push_error("CW_NAVAL crew must follow separate seats on the same hull")
	quit(0 if ok else 1)
