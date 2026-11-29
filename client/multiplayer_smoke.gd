extends SceneTree
const Village=preload("res://world/bravamar.gd")
var village:Node3D
func _initialize()->void:
	call_deferred("run")
func fail(message:String)->void:
	push_error("CW_P12_MULTI_FAIL "+message)
	quit(1)
func run()->void:
	var config:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("CW_PEER_FIXTURE")))
	village=Village.new()
	village.selected=config["character"]
	village.state=config["state"]
	village.session_token=config["token"]
	root.add_child(village)
	var other:String=config["other"]
	var moving:bool=config["moving"]
	for i in range(100):
		if village.peer_nodes.has(other):break
		await create_timer(.1).timeout
	if not village.peer_nodes.has(other):fail("peer never visible");return
	var remote:Node3D=village.peer_nodes[other]
	var start:Vector3=remote.position
	if remote.marker.text.find(config["other_name"])<0:fail("name");return
	if remote.appearance.get("outfit")!=config["other_outfit"]:fail("appearance");return
	print("CW_P12_PEER_VISIBLE ",config["character"]["name"])
	if moving:
		village.player.test_direction=Vector2(1,0)
		await create_timer(1.2).timeout
		village.player.test_direction=Vector2.ZERO
		await create_timer(1).timeout
		if village.player.authority.distance_to(Vector2(config["state"]["x"],config["state"]["z"]))<2:fail("local movement");return
		print("CW_P12_DRIVER_MOVED")
		# Keep alive until the observer has measured interpolation.
		await create_timer(2.0).timeout
		village.player.set_physics_process(false)
		print("CW_P12_DRIVER_DISCONNECTED")
		quit(0)
	else:
		var saw_motion:=false
		for i in range(80):
			await create_timer(.1).timeout
			if not village.peer_nodes.has(other):break
			if remote.position.distance_to(start)>1.0 and remote.motion in ["walk","run"]:saw_motion=true
		if not saw_motion:fail("remote motion/interpolation");return
		print("CW_P12_REMOTE_MOVEMENT_OK")
		for i in range(100):
			if not village.peer_nodes.has(other):break
			await create_timer(.1).timeout
		if village.peer_nodes.has(other):fail("stale avatar");return
		print("CW_P12_REMOTE_DESPAWN_OK")
		quit(0)
