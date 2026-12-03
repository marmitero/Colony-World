extends RefCounted

const ROW_METERS:=8.0
var origin:Vector2
var cell:float
var width:int
var height:int
var ids:Array
var grid:PackedByteArray
var rows:Dictionary={}

func _init()->void:
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://world/shore_access.json"))
	origin=Vector2(data["origin"][0],data["origin"][1])
	cell=float(data["cell"])
	width=int(data["width"])
	height=int(data["height"])
	ids=data["ids"]
	grid=Marshalls.base64_to_raw(data["deflate"]).decompress(width*height,FileAccess.COMPRESSION_DEFLATE)
	for ring in data["rings"]:
		for i in range(ring.size()):
			var a:=Vector2(ring[i][0],ring[i][1])
			var after:Array=ring[(i+1)%ring.size()]
			var b:=Vector2(after[0],after[1])
			if a.y==b.y:continue
			for row in range(floori(minf(a.y,b.y)/ROW_METERS),floori(maxf(a.y,b.y)/ROW_METERS)+1):
				if not rows.has(row):rows[row]=[]
				rows[row].append(Vector4(a.x,a.y,b.x,b.y))

func area(point:Vector2)->String:
	var sample:=Vector2i(((point-origin)/cell).floor())
	if sample.x<0 or sample.y<0 or sample.x>=width or sample.y>=height:return ""
	var id:=int(grid[sample.y*width+sample.x])
	if id==0 or id>ids.size():return ""
	var inside:=false
	for edge:Vector4 in rows.get(floori(point.y/ROW_METERS),[]):
		if (edge.y>point.y)!=(edge.w>point.y) and point.x<edge.x+(edge.z-edge.x)*(point.y-edge.y)/(edge.w-edge.y):
			inside=not inside
	return ids[id-1] if inside else ""
