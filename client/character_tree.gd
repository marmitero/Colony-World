extends SceneTree

class LocalPlayer extends "res://world/player.gd":
	var requests:Array=[]
	func action(route:String,body:Dictionary)->void:
		requests.append([route,body])

class Forest extends Node3D:
	var resource_nodes:Dictionary={}
	var resource_states:={"pine":{"x":0.,"z":0.,"tool":"axe","charges":2}}
	var inventory:Dictionary={}
	var gathering:Dictionary={}
	func ground_at(_point:Vector2)->float:return 0.

func _initialize()->void:call_deferred("run")

func run()->void:
	var forest:=Forest.new()
	root.add_child(forest)
	var trunk:=MeshInstance3D.new()
	var shape:=CylinderMesh.new()
	shape.top_radius=.12
	shape.bottom_radius=.12
	shape.height=3.
	trunk.mesh=shape
	forest.add_child(trunk)
	trunk.position.y=1.5
	forest.resource_nodes.pine=trunk
	var player:=LocalPlayer.new()
	forest.add_child(player)
	player.set_physics_process(false)
	player.world=forest
	player.work_player=AnimationPlayer.new()
	player.add_child(player.work_player)
	for start in [.78,2.64]:
		player.position=Vector3(0,0,-start)
		player.authority=Vector2(0,-start)
		player.start_gather("pine",true)
		assert(absf(player.tree_distance-1.234)<.002)
		for i in 30:
			var step:=player.approach_tree(1./60.)*4.5/60.
			player.position+=Vector3(step.x,0,step.y)
		assert(absf(player.position.z+1.234)<.006 and player.requests.is_empty())
		if start<1.:
			player.cancel_gather()
			assert(player.tree_id=="" and not player.gathering_requested)
		else:
			player.authority=Vector2(0,player.position.z)
			player.approach_tree(1./60.)
			assert(player.requests==[["/v1/world/gather",{"node":"pine","continuous":true}]])
	print("CS02 PASS tree approach, cancellation, acknowledgement")
	forest.free()
	quit()
