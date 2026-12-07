extends RefCounted

const Wood=preload("res://world/visual/pier_wood.gdshader")
const BOARD_TOP:=.15

static func material(level:float,joined:bool)->ShaderMaterial:
	var result:=ShaderMaterial.new()
	result.shader=Wood
	result.set_shader_parameter("joined_boards",joined)
	result.set_shader_parameter("water_level",level)
	return result

static func build(level:float,footprints:Array[Rect2])->MeshInstance3D:
	var rng:=RandomNumberGenerator.new()
	rng.seed=5729
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for deck in footprints:
		var rows:=ceili(deck.size.y/.32)
		var pitch:=deck.size.y/rows
		for row in range(rows):
			var z:=deck.position.y+(row+.5)*pitch
			var join:=deck.get_center().x+float(row%3-1)*.76
			for span:Vector2 in [Vector2(deck.position.x+.03,join-.009),Vector2(join+.009,deck.end.x-.03)]:
				var y:=BOARD_TOP-.066+rng.randf_range(-.007,.007)
				var tint:=Color("#9b6845").lerp(Color("#553722"),rng.randf_range(.15,.72))
				timber(mesh,Vector3(span.x,y,z),Vector3(span.y,y,z),pitch-.014,.132,.025,tint)
		var first:=deck.position.x+.16
		var last:=deck.end.x-.16
		for x in [first,last,deck.get_center().x]:
			timber(mesh,Vector3(x,-.075,deck.position.y),Vector3(x,-.075,deck.end.y),.28,.28,.036,Color("#785137"))
		var bays:=ceili(deck.size.y/2.8)
		for row in range(bays+1):
			var z:=lerpf(deck.position.y+.30,deck.end.y-.30,float(row)/bays)
			timber(mesh,Vector3(first-.10,-.23,z),Vector3(last+.10,-.23,z),.30,.24,.033,Color("#795334"))
			for x in [first,last]:
				var top:=Vector3(x,BOARD_TOP+rng.randf_range(.50,.86),z)
				var sunk:=Vector3(x+rng.randf_range(-.065,.065),level-1.32,z+rng.randf_range(-.07,.07))
				var width:=rng.randf_range(.30,.43)
				timber(mesh,sunk,top,width,width,.066,Color("#704b31").darkened(rng.randf_range(0,.17)))
				if row<bays:
					var cross_z:=minf(z+.95,deck.end.y-.22)
					timber(mesh,Vector3(x,level-.05,z),Vector3(x,-.10,cross_z),.14,.19,.022,Color("#62452e"))
	mesh.index()
	mesh.set_material(material(level,false))
	var result:=MeshInstance3D.new()
	result.name="MadeiramentoDoPorto"
	result.mesh=mesh.commit()
	return result

static func deck_edges(vertices:Array,faces:Array,level:float,tint:Color)->MeshInstance3D:
	var boundary:Dictionary={}
	for face in faces:
		for i in 3:
			var a:int=face[i]
			var b:int=face[(i+1)%3]
			var edge:=Vector2i(mini(a,b),maxi(a,b))
			boundary[edge]=int(boundary.get(edge,0))+1
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for key:Vector2i in boundary:
		if boundary[key]!=1:continue
		var a:Array=vertices[key.x]
		var b:Array=vertices[key.y]
		var start:=Vector3(a[0],a[1]-.11,a[2])
		var end:=Vector3(b[0],b[1]-.11,b[2])
		if start.distance_squared_to(end)<.04:continue
		timber(mesh,start,end,.085,.18,.018,tint.darkened(.15))
		var span:=start.distance_to(end)
		if span<3.0:continue
		for point in [start.lerp(end,.20),start.lerp(end,.80)]:
			var bottom:=Vector3(point.x,minf(level-.55,point.y-.33),point.z)
			timber(mesh,bottom,point,.22,.22,.036,tint.darkened(.20))
	mesh.index()
	mesh.set_material(material(level,false))
	var result:=MeshInstance3D.new()
	result.name="VigasEEstacas"
	result.mesh=mesh.commit()
	return result

static func timber(mesh:SurfaceTool,start:Vector3,end:Vector3,width:float,thickness:float,bevel:float,tint:Color)->void:
	var along:=start.direction_to(end)
	var length:=start.distance_to(end)
	var right:=along.cross(Vector3.UP if absf(along.y)<.92 else Vector3.FORWARD).normalized()
	var up:=along.cross(right)
	# Chamfered faces give the rough-sawn wood actual silhouettes and highlights.
	var w:=width*.5
	var h:=thickness*.5
	var ring:=PackedVector2Array([
		Vector2(w-bevel,h),Vector2(-w+bevel,h),Vector2(-w,h-bevel),Vector2(-w,-h+bevel),
		Vector2(-w+bevel,-h),Vector2(w-bevel,-h),Vector2(w,-h+bevel),Vector2(w,h-bevel)
	])
	var variation:=fposmod(start.x*.73+start.y*.31+start.z*.17,9.0)
	for i in range(ring.size()):
		var a:=ring[i]
		var b:=ring[(i+1)%ring.size()]
		var p:=right*a.x+up*a.y
		var q:=right*b.x+up*b.y
		var normal:=(q-p).cross(along).normalized()
		var offset:=variation+float(i)*.53
		var side_length:=a.distance_to(b)
		var ta:=Vector2(offset,variation)
		var tb:=ta+Vector2(side_length,0)
		var tc:=tb+Vector2(0,length)
		var td:=ta+Vector2(0,length)
		for part in [[start+p,ta],[end+q,tc],[start+q,tb],[start+p,ta],[end+p,td],[end+q,tc]]:
			point(mesh,part[0],part[1],normal,tint,0.0)
		for cap in [0,1]:
			var origin:=start if cap==0 else end
			var cap_normal:=along if cap==1 else -along
			point(mesh,origin,Vector2.ZERO,cap_normal,tint,1.0)
			var edge:=[b,a] if cap==1 else [a,b]
			for uv:Vector2 in edge:
				point(mesh,origin+right*uv.x+up*uv.y,uv,cap_normal,tint,1.0)

static func point(mesh:SurfaceTool,position:Vector3,uv:Vector2,normal:Vector3,tint:Color,cap:float)->void:
	mesh.set_normal(normal)
	mesh.set_color(tint)
	mesh.set_uv(uv)
	mesh.set_uv2(Vector2(cap,0))
	mesh.add_vertex(position)
