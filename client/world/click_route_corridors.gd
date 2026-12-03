extends RefCounted
## Public roads are sparse waypoints through known passages. Local collision
## queries connect arbitrary click positions and the grid remains the fallback.

const START_ID:=0
const GOAL_ID:=1
const LINK_RANGE:=250.0
const LINK_ATTEMPTS:=12
const LINK_COUNT:=3
const PREPARE_BUDGET_US:=1500

var graph:=AStar2D.new()
var points:Dictionary={}
var edges:Array[Vector2i]=[]
var checked_edges:Dictionary={}

func _init()->void:
	var routes:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://world/route_corridors.json"))
	for route in routes.values():
		var previous:=-1
		for coordinates in route:
			var point:=Vector2(coordinates[0],coordinates[1])
			if not points.has(point):
				var id:=points.size()+2
				points[point]=id
				graph.add_point(id,point)
			var id:int=points[point]
			if previous>=0:
				graph.connect_points(previous,id)
				edges.append(Vector2i(mini(previous,id),maxi(previous,id)))
			previous=id

func prepare(player:Node)->void:
	await player.get_tree().process_frame
	var deadline:=Time.get_ticks_usec()+PREPARE_BUDGET_US
	for edge in edges:
		if not is_instance_valid(player) or not player.is_inside_tree() or player.world.instance_id!="":return
		validate_edge(player,edge)
		if Time.get_ticks_usec()>=deadline:
			await player.get_tree().process_frame
			deadline=Time.get_ticks_usec()+PREPARE_BUDGET_US

func validate_edge(player:Node,edge:Vector2i)->bool:
	if not checked_edges.has(edge):
		var clear:bool=player.route_clear(graph.get_point_position(edge.x),graph.get_point_position(edge.y))
		checked_edges[edge]=clear
		if not clear:graph.disconnect_points(edge.x,edge.y)
	return checked_edges[edge]

func connect_endpoint(player:Node,id:int,point:Vector2)->void:
	graph.add_point(id,point)
	var nearby:Array=[]
	for anchor:Vector2 in points:
		var distance:=point.distance_squared_to(anchor)
		if distance<=LINK_RANGE*LINK_RANGE:
			nearby.append([distance,points[anchor]])
	nearby.sort_custom(func(a:Array,b:Array)->bool:return a[0]<b[0])
	var linked:=0
	for i in range(mini(LINK_ATTEMPTS,nearby.size())):
		var anchor:int=nearby[i][1]
		if player.route_clear(point,graph.get_point_position(anchor)):
			graph.connect_points(id,anchor)
			linked+=1
			if linked==LINK_COUNT:break

func find(player:Node,start:Vector2,goal:Vector2)->PackedVector2Array:
	connect_endpoint(player,START_ID,start)
	connect_endpoint(player,GOAL_ID,goal)
	var path:=PackedVector2Array()
	# A layout edit can close an authored link. Drop it and try the remaining
	# links once, then let the local grid search with the current geometry.
	for _attempt in range(2):
		var ids:=graph.get_id_path(START_ID,GOAL_ID)
		if ids.is_empty():break
		var clear:=true
		for i in range(2,ids.size()-1):
			var a:=ids[i-1]
			var b:=ids[i]
			var edge:=Vector2i(mini(a,b),maxi(a,b))
			if not validate_edge(player,edge):
				clear=false
				break
		if clear:
			for i in range(1,ids.size()):
				path.append(graph.get_point_position(ids[i]))
			break
	graph.remove_point(START_ID)
	graph.remove_point(GOAL_ID)
	return path
