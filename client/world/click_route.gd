extends RefCounted
## Discover a route against the same X/Z collision query used for movement.
## Reuse public corridors for long routes. A temporary grid handles local detours.

const CORRIDOR_DISTANCE:=140.0

static func find(player:Node,start:Vector2,goal:Vector2,request:int,use_corridors:bool=true)->PackedVector2Array:
	var use_network:bool=use_corridors and start.distance_to(goal)>=CORRIDOR_DISTANCE and player.world.instance_id==""
	var crosses_regions:bool=use_network and player.world.region_at(start.x,start.y)!=player.world.region_at(goal.x,goal.y)
	if not crosses_regions and player.route_clear(start,goal):return PackedVector2Array([goal])
	if use_network:
		var route:PackedVector2Array=player.route_corridors.find(player,start,goal)
		if not route.is_empty():return route
	if crosses_regions and player.route_clear(start,goal):return PackedVector2Array([goal])
	for padding in [12.0,48.0,160.0,510.0]:
		var path:=await sample(player,start,goal,padding,request)
		if not is_instance_valid(player) or player.route_request!=request:return PackedVector2Array()
		if not path.is_empty():return path
	return PackedVector2Array()

static func sample(player:Node,start:Vector2,goal:Vector2,padding:float,request:int)->PackedVector2Array:
	var lo:=start.min(goal)-Vector2.ONE*padding
	var hi:=start.max(goal)+Vector2.ONE*padding
	if player.world.instance_id!="":
		lo=lo.max(Vector2(-16,-16))
		hi=hi.min(Vector2(16,16))
	else:
		var bounds:Rect2=player.world.get_parent().public_map_bounds
		lo=lo.max(bounds.position)
		hi=hi.min(bounds.end)
	var dimensions:=hi-lo
	var distance:=start.distance_to(goal)
	var step:=maxf(.65 if distance<35 and padding<=48 else 1.6 if distance<160 else 3.0,maxf(dimensions.x,dimensions.y)/320.0)
	var grid:=AStarGrid2D.new()
	grid.region=Rect2i(Vector2i.ZERO,Vector2i((dimensions/step).ceil())+Vector2i.ONE)
	grid.cell_size=Vector2.ONE*step
	grid.offset=lo
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var deadline:=Time.get_ticks_usec()+4000
	for z in range(grid.region.size.y):
		for x in range(grid.region.size.x):
			var cell:=Vector2i(x,z)
			if not player.walkable(grid.get_point_position(cell)):grid.set_point_solid(cell)
		if Time.get_ticks_usec()>=deadline:
			await player.get_tree().process_frame
			if not is_instance_valid(player) or player.route_request!=request:return PackedVector2Array()
			deadline=Time.get_ticks_usec()+4000
	var from:=endpoint(player,grid,start)
	var to:=endpoint(player,grid,goal)
	if from.x<0 or to.x<0:return PackedVector2Array()
	for _attempt in range(12):
		if Time.get_ticks_usec()>=deadline:
			await player.get_tree().process_frame
			if not is_instance_valid(player) or player.route_request!=request:return PackedVector2Array()
			deadline=Time.get_ticks_usec()+4000
		var cells:=grid.get_id_path(from,to)
		if cells.is_empty():break
		var result:=PackedVector2Array()
		var cursor:=start
		var i:=0
		var blocked:=Vector2i(-1,-1)
		while i<cells.size():
			var last:=mini(cells.size()-1,i+12)
			while last>i and not player.route_clear(cursor,grid.get_point_position(cells[last])):last-=1
			var next:=grid.get_point_position(cells[last])
			if not player.route_clear(cursor,next):
				var local:PackedVector2Array=player.route_to(cursor,next)
				if local.is_empty() or not is_valid_local(player,local,cursor,next):
					blocked=cells[last]
					break
				result.append_array(local)
			if cursor.distance_to(next)>.15:result.append(next)
			cursor=next
			i=last+1
		if blocked.x<0:
			if not player.route_clear(cursor,goal):break
			result.append(goal)
			return result
		if blocked==from or blocked==to:break
		grid.set_point_solid(blocked)
	return PackedVector2Array()

static func endpoint(player:Node,grid:AStarGrid2D,point:Vector2)->Vector2i:
	var center:=Vector2i(((point-grid.offset)/grid.cell_size).round())
	var best:=INF
	var selected:=Vector2i(-1,-1)
	for z in range(center.y-2,center.y+3):
		for x in range(center.x-2,center.x+3):
			var cell:=Vector2i(x,z)
			if not grid.is_in_boundsv(cell) or grid.is_point_solid(cell):continue
			var at:=grid.get_point_position(cell)
			var d:=at.distance_squared_to(point)
			if d<best and player.route_clear(point,at):
				best=d
				selected=cell
	return selected

static func is_valid_local(player:Node,path:PackedVector2Array,start:Vector2,goal:Vector2)->bool:
	for point in path:
		if not player.route_clear(start,point):return false
		start=point
	return player.route_clear(start,goal)
