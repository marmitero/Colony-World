extends RefCounted
## Geography remains authoritative in X/Z. These low-slope hills deform the
## existing terrain, and grounding samples the actual rendered triangles.

const INDEX_METERS:=12.0
const HILLS:Array[Vector4]=[
	Vector4(-123,-27,15,1.2), Vector4(-77,17,15,1.1),
	Vector4(-209,-28,22,1.5), Vector4(-206,15,16,1.1),
	Vector4(-308,-63,13,1.1), Vector4(-299,-107,11,1.0),
	Vector4(-330,-170,29,2.8), Vector4(-410,-238,49,4.3),
	Vector4(-331,-226,49,3.4), Vector4(-254,-266,46,4.0), Vector4(-374,-355,65,4.6),
	Vector4(168,-48,32,2.8), Vector4(245,-118,69,5.1),
	Vector4(282,92,67,4.6), Vector4(381,10,32,2.5),
	Vector4(481,-20,17,1.6), Vector4(516,20,18,2.1),
	Vector4(-620,-130,63,4.5), Vector4(-576,66,60,4.2),
	Vector4(-966,-95,52,4.1), Vector4(-1025,65,66,4.4),
	Vector4(-153,169,38,2.3), Vector4(-255,293,47,2.8),
	Vector4(-189,572,27,1.9), Vector4(-381,730,31,2.6),
	Vector4(-705,873,50,3.5), Vector4(-824,931,22,2.4),
	Vector4(712,16,29,2.7), Vector4(766,97,49,4.3), Vector4(789,234,53,4.1),
	Vector4(870,217,35,2.6), Vector4(1287,382,32,3.1),
	Vector4(1374,316,53,5.0), Vector4(1380,496,52,4.4), Vector4(1480,425,22,2.4),
]

const Hydro=preload("res://world/visual/hydrology.gd")
var hydro:=Hydro.new()
var trails:=preload("res://world/visual/trails.gd").new()
var surfaces:Dictionary={}
var beaches:Dictionary={}
var overlays:Dictionary={}
var planted:Dictionary={}
var grass_faces:Dictionary={}
var grass_exclusions:Dictionary={}
var crowns:Dictionary={}

static func key(point:Vector2)->Vector2i:
	return Vector2i((point/INDEX_METERS).floor())

static func sculpt(xz:Vector2)->float:
	var height:=0.0
	for hill in HILLS:
		var d:=xz.distance_squared_to(Vector2(hill.x,hill.y))/(hill.z*hill.z)
		if d<1.0:
			var falloff:=1.0-d
			height=maxf(height,hill.w*falloff*falloff)
	return height

static func has_relief(values:Array)->bool:
	var lo:=Vector2(INF,INF)
	var hi:=Vector2(-INF,-INF)
	for value in values:
		var p:=Vector2(value[0],value[2])
		lo=lo.min(p)
		hi=hi.max(p)
	for hill in HILLS:
		var center:=Vector2(hill.x,hill.y)
		if center.distance_squared_to(center.clamp(lo,hi))<hill.z*hill.z:return true
	return false

func prepare_ground(data:Dictionary)->bool:
	var vertices:Array=data["vertices"]
	var extent:=Rect2(Vector2(vertices[0][0],vertices[0][2]),Vector2.ZERO)
	for v in vertices:extent=extent.expand(Vector2(v[0],v[2]))
	var nearby:Array=[]
	for channel in hydro.profiles:
		var group:=String(channel.get("terrain_group",""))
		var belongs:bool=group=="" or data["id"]==group or String(data["id"]).begins_with(group+"_")
		if belongs and extent.intersects(channel["terrain_band"]):nearby.append(channel)
	var raised:=has_relief(vertices)
	if not raised and nearby.is_empty():return false
	if not nearby.is_empty():
		var verts:Array=[]
		var faces:Array=[]
		var vertex_ids:Dictionary={}
		var rims:Array[Rect2]=[]
		for channel in nearby:
			for rim in channel["rims"]:
				if extent.intersects(rim):rims.append(rim)
		for f in data["faces"]:
			var a:Array=vertices[f[0]]
			var b:Array=vertices[f[1]]
			var c:Array=vertices[f[2]]
			append_bank(Vector2(a[0],a[2]),Vector2(b[0],b[2]),Vector2(c[0],c[2]),nearby,rims,verts,faces,vertex_ids)
		data["vertices"]=verts
		data["faces"]=faces
	else:
		for vertex in vertices:
			vertex[1]=sculpt(Vector2(vertex[0],vertex[2]))
	index(data,surfaces,true)
	return true

func append_bank(a:Vector2,b:Vector2,c:Vector2,nearby:Array,rims:Array[Rect2],vertices:Array,faces:Array,vertex_ids:Dictionary)->void:
	var box:=Rect2(a,Vector2.ZERO).expand(b).expand(c).grow(.01)
	var adjacent:=false
	for rim in rims:
		if box.intersects(rim):
			adjacent=true
			break
	if adjacent and maxf(a.distance_squared_to(b),maxf(b.distance_squared_to(c),c.distance_squared_to(a)))>4.0:
		var ab:=(a+b)*.5
		var bc:=(b+c)*.5
		var ca:=(c+a)*.5
		append_bank(a,ab,ca,nearby,rims,vertices,faces,vertex_ids)
		append_bank(ab,b,bc,nearby,rims,vertices,faces,vertex_ids)
		append_bank(ca,bc,c,nearby,rims,vertices,faces,vertex_ids)
		append_bank(ab,bc,ca,nearby,rims,vertices,faces,vertex_ids)
		return
	var face:Array[int]=[]
	for point in [a,b,c]:
		if not vertex_ids.has(point):
			vertex_ids[point]=vertices.size()
			vertices.append([point.x,hydro.carve(point,sculpt(point),nearby),point.y])
		face.append(vertex_ids[point])
	faces.append(face)

func index(data:Dictionary,destination:Dictionary,raised_only:bool=false,min_y:float=-INF,grass_tint:Variant=null)->void:
	var vertices:Array=data["vertices"]
	for face in data["faces"]:
		var points:=PackedVector3Array()
		for i in face:
			var p:Array=vertices[i]
			points.append(Vector3(p[0],p[1],p[2]))
		if raised_only and points[0].y==0.0 and points[1].y==0.0 and points[2].y==0.0:continue
		var low:=points[0].min(points[1]).min(points[2])
		var high:=points[0].max(points[1]).max(points[2])
		if high.y<min_y:continue
		var first:=key(Vector2(low.x,low.z))
		var last:=key(Vector2(high.x,high.z))
		for x in range(first.x,last.x+1):
			for z in range(first.y,last.y+1):
				var cell:=Vector2i(x,z)
				if not destination.has(cell):destination[cell]=[]
				destination[cell].append(points if grass_tint==null else [points,grass_tint])

static func triangle_height(xz:Vector2,face:PackedVector3Array)->float:
	var a:=Vector2(face[0].x,face[0].z)
	var ab:=Vector2(face[1].x,face[1].z)-a
	var ac:=Vector2(face[2].x,face[2].z)-a
	var denominator:=ab.cross(ac)
	if absf(denominator)<.00001:return -INF
	var ap:=xz-a
	var u:=ap.cross(ac)/denominator
	var v:=ab.cross(ap)/denominator
	if u<-.0001 or v<-.0001 or u+v>1.0001:return -INF
	return face[0].y+u*(face[1].y-face[0].y)+v*(face[2].y-face[0].y)

func ground(xz:Vector2)->float:
	var height:=sample_height(xz,surfaces.get(key(xz),[]))
	return height if is_finite(height) else 0.0

func feet(xz:Vector2)->float:
	var cell:=key(xz)
	var natural:=sample_height(xz,surfaces.get(cell,[]))
	var beach:=sample_height(xz,beaches.get(cell,[]))
	var height:=maxf(natural,beach)
	if not is_finite(height):height=0.0
	return maxf(height,sample_height(xz,overlays.get(cell,[])))

func sample_height(xz:Vector2,faces:Array)->float:
	var height:=-INF
	for face in faces:height=maxf(height,triangle_height(xz,face))
	return height

func exclude_grass(box:Dictionary)->void:
	var center:=Vector2(box["x"],box["z"])
	var half:=Vector2(box["hx"],box["hz"])+Vector2.ONE*.25
	var angle:=deg_to_rad(float(box["rot"]))
	var reach:=half.length()*Vector2.ONE
	var first:=key(center-reach)
	var last:=key(center+reach)
	for x in range(first.x,last.x+1):
		for z in range(first.y,last.y+1):
			var cell:=Vector2i(x,z)
			if not grass_exclusions.has(cell):grass_exclusions[cell]=[]
			grass_exclusions[cell].append([center,half,angle])

func add_crown(point:Vector2)->void:
	var region:=key(point)
	if not crowns.has(region):crowns[region]=PackedVector2Array()
	crowns[region].append(point)

func under_crown(point:Vector2)->bool:
	var first:=key(point-Vector2.ONE*6.6)
	var last:=key(point+Vector2.ONE*6.6)
	var closest:=INF
	for x in range(first.x,last.x+1):
		for z in range(first.y,last.y+1):
			for crown:Vector2 in crowns.get(Vector2i(x,z),PackedVector2Array()):
				closest=minf(closest,point.distance_squared_to(crown))
	return closest>=6.25 and closest<=43.56

func excluded(point:Vector2)->bool:
	for exclusion in grass_exclusions.get(key(point),[]):
		var local:Vector2=(point-exclusion[0]).rotated(exclusion[2]).abs()
		if local.x<exclusion[1].x and local.y<exclusion[1].y:return true
	return false

func grass_sample(point:Vector2)->Vector4:
	if excluded(point):return Vector4(0,0,0,-INF)
	var cell:=key(point)
	var selected:=Vector4(0,0,0,-INF)
	for patch in grass_faces.get(cell,[]):
		var height:=triangle_height(point,patch[0])
		if height>selected.w:
			var triangle:PackedVector3Array=patch[0]
			var normal:Vector3=(triangle[1]-triangle[0]).cross(triangle[2]-triangle[0]).normalized()
			if absf(normal.y)<.73:continue
			var tint:Color=patch[1]
			selected=Vector4(tint.r,tint.g,tint.b,height)
	if selected.w<-.25 or not decorated(point) or trails.coverage(point)>.32:return Vector4(0,0,0,-INF)
	if ground(point)>selected.w+.09:return Vector4(0,0,0,-INF)
	return selected

func decorated(xz:Vector2)->bool:
	var cell:=key(xz)
	for index_ in [overlays,planted]:
		for face in index_.get(cell,[]):
			if triangle_height(xz,face)>-INF:return false
	return true

func conform(data:Dictionary,force:bool=false)->void:
	if not force and not has_relief(data["vertices"]):
		var seed:Array=data["vertices"][0]
		var bounds:=Rect2(Vector2(seed[0],seed[2]),Vector2.ZERO)
		for point in data["vertices"]:bounds=bounds.expand(Vector2(point[0],point[2]))
		var adjacent:=false
		for channel in hydro.profiles:
			if bounds.intersects(channel["terrain_band"]):
				adjacent=true
				break
		if not adjacent:return
	var original:Array=data["vertices"]
	var cut:Array=[]
	var faces:Array=[]
	for face in data["faces"]:
		var p:Array=original[face[0]]
		var q:Array=original[face[1]]
		var r:Array=original[face[2]]
		append_overlay(Vector3(p[0],p[1],p[2]),Vector3(q[0],q[1],q[2]),Vector3(r[0],r[1],r[2]),cut,faces)
	data["vertices"]=cut
	data["faces"]=faces

func append_overlay(a:Vector3,b:Vector3,c:Vector3,vertices:Array,faces:Array)->void:
	if maxf(a.distance_squared_to(b),maxf(b.distance_squared_to(c),c.distance_squared_to(a)))>16.0:
		var ab:=(a+b)*.5
		var bc:=(b+c)*.5
		var ca:=(c+a)*.5
		append_overlay(a,ab,ca,vertices,faces)
		append_overlay(ab,b,bc,vertices,faces)
		append_overlay(ca,bc,c,vertices,faces)
		append_overlay(ab,bc,ca,vertices,faces)
		return
	var i:=vertices.size()
	for point in [a,b,c]:
		vertices.append([point.x,point.y+ground(Vector2(point.x,point.z)),point.z])
	faces.append([i,i+1,i+2])
