extends RefCounted
## Cross sections are authored in local map X/Z and shared with the Go server.

var profiles:Array[Dictionary]=[]

static func section(profile:Dictionary,station:float)->Vector3:
	var sections:Array=profile["sections"]
	var lo:=0
	var hi:=sections.size()-1
	while hi-lo>1:
		var middle:=(lo+hi)/2
		if float(sections[middle][0])>station:hi=middle
		else:lo=middle
	var a:Array=sections[lo]
	var b:Array=sections[hi]
	var f:=clampf((station-float(a[0]))/(float(b[0])-float(a[0])),0,1)
	return Vector3(a[1],a[2],a[3]).lerp(Vector3(b[1],b[2],b[3]),f)

static func xy(profile:Dictionary,point:Vector2)->Vector2:
	return Vector2(point.y,point.x) if profile["axis"]=="z" else point

static func blocks(profile:Dictionary,point:Vector2,radius:float)->bool:
	var st:=xy(profile,point)
	var sections:Array=profile["sections"]
	if st.x<float(sections[0][0]) or st.x>float(sections.back()[0]):return false
	var data:=section(profile,st.x)
	var sea:bool=profile["mode"]=="sea"
	for crossing in profile.get("crossings",[]):
		if st.x>=float(crossing[0])+radius and st.x<=float(crossing[1])-radius:
			if not sea or (crossing.size()==3 and st.y<=float(crossing[2])-radius):return false
	if sea:return st.y>=data.x-radius and st.y<=data.x+data.y+radius
	return data.y>.05 and absf(st.y-data.x)<=data.y+radius

func add_profile(source:Dictionary,origin:Vector2,terrain_group:String="")->void:
	var profile:=source.duplicate()
	profile["origin"]=origin
	profile["terrain_group"]=terrain_group
	var envelope:=Rect2()
	var wet_envelope:=Rect2()
	var rims:Array[Rect2]=[]
	var rim:=Rect2()
	var start_station:=float(source["sections"][0][0])
	for i in range(source["sections"].size()):
		var sample:Array=source["sections"][i]
		var width:=5.0 if source["mode"]=="sea" else float(sample[2])+4.0
		var terrain_band:=Rect2(xy(source,Vector2(sample[0],float(sample[1])-width))+origin,Vector2.ZERO)
		terrain_band=terrain_band.expand(xy(source,Vector2(sample[0],float(sample[1])+width))+origin)
		rim=terrain_band if i==0 else rim.merge(terrain_band)
		if float(sample[0])-start_station>=8.0 or i==source["sections"].size()-1:
			rims.append(rim.grow(1.25))
			rim=terrain_band
			start_station=float(sample[0])
		envelope=terrain_band if i==0 else envelope.merge(terrain_band)
		if source["mode"]=="sea":
			var offshore:=xy(source,Vector2(sample[0],float(sample[1])+float(sample[2])))+origin
			wet_envelope=terrain_band.expand(offshore) if i==0 else wet_envelope.expand(offshore)
	profile["rims"]=rims
	profile["rim_band"]=envelope.grow(1.25)
	profile["terrain_band"]=envelope.merge(wet_envelope).grow(1.25) if source["mode"]=="sea" else profile["rim_band"]
	profiles.append(profile)

func add_bravamar_coast(level:float)->void:
	var sections:Array=[]
	for x in range(-48,49,3):
		sections.append([x,26.5+1.8*sin(x*.12)+.9*sin(x*.26+1.2),135,7.5])
	add_profile({"id":"MarDeBravamar","mode":"sea","axis":"x","level":level,"current":0.0,"sections":sections},Vector2.ZERO,"terrain")

func carve(world:Vector2,height:float,nearby:Array)->float:
	var result:=height
	for channel in nearby:
		var p:=xy(channel,world-channel["origin"])
		var sections:Array=channel["sections"]
		if p.x<sections[0][0] or p.x>sections.back()[0]:continue
		var shape:=section(channel,p.x)
		var sea:bool=channel["mode"]=="sea"
		if sea and p.y>shape.x+shape.y:continue
		if not sea and shape.y<.05:continue
		var distance:=shape.x-p.y if sea else absf(p.y-shape.x)-shape.y
		if distance>(3.25 if sea else 4.6):continue
		var elevation:=float(channel["level"])
		if channel.get("tidal",false) and distance<0.0:
			# A broader shallow shelf leads into the central trench.
			var depth:=shape.z*tidal_depth_fraction(-distance,shape.y)
			result=minf(result,elevation-depth)
			continue
		if distance<0:
			var depth_progress:=smoothstep(0.0,6.8 if sea else shape.y,-distance)
			result=minf(result,elevation-shape.z*depth_progress)
		else:
			var strength:=1.0 if sea else smoothstep(0.0,2.2,shape.y)
			var bank_width:=3.25 if sea else 4.6
			for crossing in channel.get("crossings",[]):
				if p.x>=float(crossing[0])-1.4 and p.x<=float(crossing[1])+1.4:
					bank_width=lerpf(.98,bank_width,smoothstep(0.0,1.4,maxf(float(crossing[0])-p.x,p.x-float(crossing[1]))))
			result=minf(result,lerpf(height,lerpf(elevation,height,smoothstep(0.0,bank_width,distance)),strength))
	return result

static func tidal_depth_fraction(inset:float,width:float)->float:
	var shelf:=minf(1.1,width*.28)
	return .16*smoothstep(0.0,shelf,inset)+.84*smoothstep(shelf,width,inset)

func bake_mesh(channel:Dictionary)->Dictionary:
	var origin:Vector2=channel["origin"]
	var sea:bool=channel["mode"]=="sea"
	var sections:Array=channel["sections"]
	var vertices:Array=[]
	var faces:Array=[]
	var texcoords:Array=[]
	var left:=PackedVector2Array()
	var right:=PackedVector2Array()
	var fractions:=[0.0,.02,.055,.13,.28,.52,1.0] if sea else [0.0,.06,.18,.34,.5,.66,.82,.94,1.0]
	var stations:Array[float]=[]
	for i in range(sections.size()-1):
		var start:=float(sections[i][0])
		var stop:=float(sections[i+1][0])
		var count:=maxi(1,ceili((stop-start)/(3.5 if sea else 2.2)))
		for j in range(count):stations.append(lerpf(start,stop,float(j)/count))
	stations.append(float(sections.back()[0]))
	for station in stations:
		var shape:=section(channel,station)
		var y:=float(channel["level"])+.009
		for index in range(fractions.size()):
			var u:float=fractions[index]
			var t:=u if sea else u*2.0-1.0
			var lateral:=shape.x+shape.y*t
			var p:=xy(channel,Vector2(station,lateral))+origin
			var edge_distance:=shape.y*t if sea else shape.y*(1-absf(t))
			var depth:=shape.z*smoothstep(0.0,6.8 if sea else maxf(.01,shape.y),edge_distance)
			vertices.append([p.x,y,p.y])
			texcoords.append([station-float(sections[0][0]),shape.y*t,edge_distance,depth])
			if index==0:left.append(p)
			if index==fractions.size()-1:right.append(p)
	var width:=fractions.size()
	for row in range(stations.size()-1):
		for col in range(width-1):
			var a:=row*width+col
			var b:=a+width
			if channel["axis"]=="z":
				faces.append_array([[a,a+1,b+1],[a,b+1,b]])
			else:
				faces.append_array([[a,b,b+1],[a,b+1,a+1]])
	var outline:=PackedVector2Array()
	for i in range(0,left.size(),2):outline.append(left[i])
	if outline[-1]!=left[-1]:outline.append(left[-1])
	for i in range(right.size()-1,-1,-2):
		if right[i]!=outline[-1] and right[i]!=outline[0]:outline.append(right[i])
	if right[0]!=outline[0] and right[0]!=outline[-1]:outline.append(right[0])
	return {"id":channel["id"],"vertices":vertices,"faces":faces,"color":"#285a60",
		"variation":false,"water":true,"hydro":channel["mode"],"current":channel["current"],"water_uv":texcoords,"water_outline":outline, "tidal":channel.get("tidal",false)}

func reeds()->Array[Vector3]:
	var points:Array[Vector3]=[]
	var rng:=RandomNumberGenerator.new()
	rng.seed=419
	for channel in profiles:
		if channel["mode"]=="sea":continue
		var origin:Vector2=channel["origin"]
		var sections:Array=channel["sections"]
		for s in range(ceili(float(sections.front()[0])+3.0),floori(float(sections.back()[0])-3.0),3):
			var span:=section(channel,s)
			var near_crossing:=false
			for bridge in channel.get("crossings",[]):
				if s>float(bridge[0])-3 and s<float(bridge[1])+3:near_crossing=true
			if span.y<1.4 or near_crossing or rng.randf()<.38:continue
			for side in [-1,1]:
				for i in range(rng.randi_range(2,5)):
					var xz:=xy(channel,Vector2(float(s)+rng.randf_range(-1,1),span.x+side*(span.y+rng.randf_range(-.30,.9))))+origin
					var scale:=rng.randf_range(.65,1.4)
					points.append(Vector3(xz.x,scale,xz.y))
	return points
