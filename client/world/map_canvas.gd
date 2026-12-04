extends Control

signal destination_chosen(point:Vector2)

const LABEL_COLOR=Color("#f0dfb0")
const SEA_TINT=Color("#294851")
const SHOAL_TINT=Color("#6e886b")
var world:Node3D
var regions:Array[Dictionary]=[]
var landmarks:Array[Dictionary]=[]
var waters:Array[PackedVector2Array]=[]
var tidal_waters:Array[PackedVector2Array]=[]
var voyage_route:=PackedVector2Array()
var coast_outlines:Array[PackedVector2Array]=[]
var coast_holes:Array[PackedVector2Array]=[]
var bounds:=Rect2()
var miniature:=false
var center:=Vector2.ZERO
var zoom:=1.0
var dragging:=false
var has_bounds:=false

func setup(village:Node3D, mini:bool)->void:
	world=village
	miniature=mini
	clip_contents=true
	mouse_filter=Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape=Control.CURSOR_CROSS
	coast_outlines=village.shoreline.outlines
	for chain in village.shoreline.data["lagoons"]:
		var outline:=PackedVector2Array()
		for p in chain:outline.append(Vector2(p[0],p[1]))
		coast_holes.append(outline)
	var geo:Dictionary=village.region_geometry
	add_region("Bravamar", [geo["boundary_x"],47.5,-66.3,26.5],Color("#798158"))
	for entry in [["Bosque do Orvalho","forest_offset",Color("#4d7158")],
			["Prado das Cercas","prado_offset",Color("#8b8e52")],
			["Desfiladeiro Ferrugem","rust_offset",Color("#8c6250")]]:
		var origin:Array=geo[entry[1]]
		add_region(entry[0],[origin[0]-47.5,origin[0]+47.5,origin[1]-44.5,origin[1]+44.5],entry[2])
	var tints:={"corredor":Color("#737d51"),"baixio":Color("#7e7855"),"forjaponte":Color("#88936d"),"recanto":Color("#a7935d"),"varzea":Color("#768c60"),"charco":Color("#506f83"),"porto_junco":Color("#708952"),"costa_mares":Color("#6895a3"),"mata_sal":Color("#598591"),"vigilia_alta":Color("#77905c"),"passagem_cedros":Color("#789ca9"),"farol_vigilia":Color("#799260")}
	for district in geo.get("districts",[]):
		var name:=String(district["title"]).split(" · ")[0]
		var tint:Color=Color("#ac5757") if district.get("pvp",false) else tints.get(district["id"],Color("#7a815b"))
		add_region(name,district["bounds"],tint)
		if district.has("coastal_land"):
			var outline:=PackedVector2Array()
			for p in district["coastal_land"]:outline.append(Vector2(p[0],p[1]))
			var b:Array=district["coastal_bounds"]
			var footprint:=Rect2(Vector2(b[0],b[2]),Vector2(b[1]-b[0],b[3]-b[2]))
			bounds=bounds.merge(footprint)
			regions.append({"name":name,"rect":footprint,"tint":tint,"outline":outline,"pieces":[outline]})
		for section in district.get("extensions",[]):
			add_region(name,section,tint)
	for surface in village.layout["meshes"]:
		if not surface.get("water",false) or surface.get("hide_from_map",false):continue
		var outline:PackedVector2Array=surface.get("water_outline",PackedVector2Array())
		if outline.is_empty():
			for v in surface["vertices"]:
				outline.append(Vector2(v[0],v[2]))
			outline=Geometry2D.convex_hull(outline)
		if outline.size()>2:
			if surface.get("tidal",false):tidal_waters.append(outline)
			else:waters.append(outline)
	for placement in village.layout["placements"]:
		if placement["kind"]=="landmark" and placement.get("label","")!="":
			landmarks.append({"at":Vector2(placement["x"],placement["z"]),"name":placement["label"]})
	for point in world.voyage["waypoints"]:
		var waypoint:=Vector2(point[0],point[1])
		voyage_route.append(waypoint)
		bounds=bounds.expand(waypoint)
	for dock in world.voyage["piers"]:
		landmarks.append({"at":Vector2(dock["quay"][0],dock["quay"][1]),"name":dock["name"]})
	bounds=bounds.grow(20)
	set_process(true)

func add_region(name:String, span:Array, tint:Color)->void:
	var rect:=Rect2(Vector2(span[0],span[2]),Vector2(float(span[1])-float(span[0]),float(span[3])-float(span[2])))
	bounds=rect if not has_bounds else bounds.merge(rect)
	has_bounds=true
	var pieces:Array[PackedVector2Array]=[]
	var rectangle:=rect_outline(rect)
	for coast in coast_outlines:pieces.append_array(Geometry2D.intersect_polygons(rectangle,coast))
	if not pieces.is_empty():
		regions.append({"name":name,"rect":rect,"tint":tint,"outline":pieces[0],"pieces":pieces})

func rect_outline(rect:Rect2)->PackedVector2Array:
	return PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)])

func paint_polygon(outline:PackedVector2Array,tint:Color,visible_area:PackedVector2Array)->void:
	for clipped in Geometry2D.intersect_polygons(outline,visible_area):
		var screen:=PackedVector2Array()
		for point in clipped:screen.append(screen_of(point))
		draw_colored_polygon(screen,tint)

func recenter()->void:
	center=bounds.get_center()
	zoom=1.0
	dragging=false
	queue_redraw()

func map_scale()->float:
	if miniature:return 2.2
	if world.instance_id!="":return minf(size.x,size.y)/36.0*zoom
	return maxf(.02,minf(size.x/bounds.size.x,size.y/bounds.size.y))*zoom

func screen_of(point:Vector2)->Vector2:
	return (point-center)*map_scale()+size*.5

func world_of(point:Vector2)->Vector2:
	return (point-size*.5)/map_scale()+center

func _process(_delta:float)->void:
	if not is_visible_in_tree() or not is_instance_valid(world.player):return
	if miniature:
		center=Vector2(world.player.position.x,world.player.position.z)
	queue_redraw()

func _draw()->void:
	draw_rect(Rect2(Vector2.ZERO,size),SEA_TINT)
	if not is_instance_valid(world) or not is_instance_valid(world.player):return
	var font:=ThemeDB.fallback_font
	var view:=Rect2(Vector2.ZERO,size).grow(2)
	if world.instance_id!="":
		var plot:=Rect2(screen_of(Vector2(-16,-16)),Vector2.ONE*32*map_scale())
		draw_rect(plot,Color("#65794c"))
		draw_rect(plot,Color("#a99c69"),false,1)
	else:
		var names:Dictionary={}
		var clip:=rect_outline(Rect2(world_of(view.position),view.size/map_scale()))
		for coast in coast_outlines:paint_polygon(coast,SHOAL_TINT,clip)
		for region in regions:
			var rect:Rect2=region["rect"]
			var projected:=Rect2(screen_of(rect.position),rect.size*map_scale())
			if not projected.intersects(view):continue
			for piece in region["pieces"]:paint_polygon(piece,region["tint"],clip)
			if not names.has(region["name"]) or rect.get_area()>names[region["name"]].get_area():
				names[region["name"]]=rect
		for hole in coast_holes:paint_polygon(hole,SEA_TINT,clip)
		for water in waters:paint_polygon(water,Color("#416c74"),clip)
		for water in tidal_waters:paint_polygon(water,SEA_TINT,clip)
		if world.naval.get("licensed",false) and voyage_route.size()>1:
			var route_points:=PackedVector2Array()
			for point in voyage_route:route_points.append(screen_of(point))
			draw_polyline(route_points,Color("#d9b369"),1.7,true)
			for pin in route_points:
				if view.has_point(pin):draw_circle(pin,2.8,Color("#f2d49b"),true,-1,true)
		if not miniature:
			for name in names:
				var rect:Rect2=names[name]
				if rect.size.x*map_scale()<45:continue
				var label:=screen_of(rect.get_center())
				var width:=font.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
				draw_string_outline(font,label-Vector2(width*.5,0),name,HORIZONTAL_ALIGNMENT_LEFT,-1,13,4,Color("#203128"))
				draw_string(font,label-Vector2(width*.5,0),name,HORIZONTAL_ALIGNMENT_LEFT,-1,13,LABEL_COLOR)
		for place in landmarks:
			var at:=screen_of(place["at"])
			if not view.has_point(at):continue
			draw_circle(at,3.0,Color("#eccb76"),true,-1,true)
			if not miniature and map_scale()>1.2:
				draw_string(font,at+Vector2(6,-4),place["name"],HORIZONTAL_ALIGNMENT_LEFT,-1,11,LABEL_COLOR)
	var player:Node=world.player
	var pin:=screen_of(Vector2(player.position.x,player.position.z))
	if player.target is Vector2:
		var points:=PackedVector2Array([pin])
		for hop in player.walk_path:points.append(screen_of(hop))
		if points.size()>1:draw_polyline(points,Color("#f4da93"),1.8,true)
		draw_arc(screen_of(player.target),5.5,0,TAU,20,Color("#f4da93"),2.0,true)
	draw_circle(pin,6,Color("#22352e"),true,-1,true)
	draw_circle(pin,4,Color("#adf1bb"),true,-1,true)
	draw_string_outline(font,Vector2(size.x-19,17),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,12,3,Color("#203128"))
	draw_string(font,Vector2(size.x-19,17),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,12,LABEL_COLOR)

func _gui_input(event:InputEvent)->void:
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
			destination_chosen.emit(world_of(event.position))
			accept_event()
		elif not miniature and event.button_index in [MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]:
			dragging=event.pressed
			accept_event()
		elif not miniature and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var before:=world_of(event.position)
			zoom=clampf(zoom*(1.22 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/1.22),.65,16.0)
			center+=before-world_of(event.position)
			accept_event()
	elif event is InputEventMouseMotion and dragging:
		center-=event.relative/map_scale()
		accept_event()
