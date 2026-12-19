extends Node3D
## Visual-only clearing. Coordinates here are relative to the private parcel.
const Lamps=preload("res://world/visual/street_lamps.gd")
const Timber=preload("res://world/visual/timber_pier.gd")
const Palette=preload("res://world/visual/palette.gd")
const Pine=preload("res://world/forest_assets/pine.glb")
const Jacaranda=preload("res://world/forest_assets/cw_tree_jacaranda.glb")
const Bush=preload("res://world/assets/bush.glb")
const Fence=preload("res://menu_assets/fence.glb")
const Boulder=preload("res://world/visual/namaqualand_assets/cw_nama_namaqualand_boulder_02.glb")
const Flowers=[preload("res://world/visual/namaqualand_assets/cw_nama_flower_gazania.glb"),
	preload("res://world/visual/namaqualand_assets/cw_nama_flower_heliophila.glb")]
const SITES:Array[Vector2]=[Vector2(-2.1,16.6),Vector2(2.1,16.6),Vector2(-15,-16.5),Vector2(15,-16.5)]
var lamps:=Lamps.new()
var palette:Palette
var trails:=preload("res://world/visual/trails.gd").new()
var soil:ShaderMaterial
var materials:Dictionary={}
var details:=Node3D.new()
var meadow:=Node3D.new()
var yard:=Node3D.new()
var occupied:Array[Rect2]=[]
var timber:Dictionary={}
var rng:=RandomNumberGenerator.new()

func setup(colors:Palette)->void:
	palette=colors
	rng.seed=207
	add_child(lamps)
	add_child(hearth)
	hearth.hide()
	hearth.light_color=Color("#ff9b4c")
	hearth.omni_range=6.
	hearth.omni_attenuation=1.4
	add_child(details)
	add_child(meadow)
	add_child(yard)
	lamps.setup(SITES,height)
	build_ground()
	woodland()
	if palette.tuft_mesh==null:palette.build_tuft()
	for x in range(-3,3):
		for z in range(-3,3):
			if x in [-1,0] and z in [-1,0]:continue
			plant(meadow,x,z)
	replant([])
	set_low(palette.low)

func height(p:Vector2)->float:
	var edge:=maxf(absf(p.x),absf(p.y))
	var hill:=.5+.26*sin(.22*p.x+.1*p.y)+.24*cos(.28*p.y-.11*p.x)
	return smoothstep(18.,39.,edge)*(.4+6.7*hill)+smoothstep(36.,65.,edge)*(4.+6.*hill)

func path_weight(p:Vector2)->float:
	var lane:=absf(p.x-1.15*sin(p.y*.37)*sin((16.-p.y)*.17))
	var width:=1.05+.13*sin(p.y*1.7)+.35*smoothstep(11.,16.,p.y)
	var path:=(1.-smoothstep(width*.42,width,lane))*smoothstep(-6.,-1.,p.y)*(1.-smoothstep(19.,29.,p.y))
	var apron:=(1.-smoothstep(1.,2.55,p.length()))*.88
	var rim:=absf(maxf(absf(p.x),absf(p.y))-15.95)
	return maxf(maxf(path,apron),.68*(1.-smoothstep(.08,.54,rim)))

func build_ground()->void:
	# Private one-tile atlas keeps the public map at the same XZ untouched.
	const RES:=256
	trails.atlas=Image.create(RES+2,RES+2,false,Image.FORMAT_R8)
	trails.tiles=Image.create(1,1,false,Image.FORMAT_RGB8)
	trails.tiles.fill(Color.BLUE)
	trails.padding=1
	trails.extent=Vector4(global_position.x-32.,global_position.z-32.,64.,RES)
	for i in RES:
		for j in RES:
			var p:=(Vector2(i,j)+Vector2(.5,.5))*.25-Vector2(32,32)
			trails.atlas.set_pixel(i+1,j+1,Color(path_weight(p),0,0))
	soil=palette.ground(false,false,true,null,false,1).duplicate() as ShaderMaterial
	trails.bind(soil)
	soil.set_shader_parameter("use_trails",true)
	soil.set_shader_parameter("trail_atlas",ImageTexture.create_from_image(trails.atlas))
	soil.set_shader_parameter("trail_tiles",ImageTexture.create_from_image(trails.tiles))
	materials[Vector4i(0,0,1,1)]=soil
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N:=144
	for z in N+1:
		for x in N+1:
			var p:=Vector2(x-N/2,z-N/2)
			var tone:=.5+.25*sin(p.x*.64+p.y*.14)+.25*cos(p.y*.49-p.x*.34)
			surface.set_color(Color("#687942").lerp(Color("#a3a260"),tone))
			surface.add_vertex(Vector3(p.x,height(p),p.y))
			if x<N and z<N:
				var i:=x+z*(N+1)
				for index in [i,i+1,i+N+1,i+1,i+N+2,i+N+1]:surface.add_index(index)
	surface.generate_normals()
	var ground:=MeshInstance3D.new()
	ground.mesh=surface.commit()
	ground.material_override=soil
	ground.name="Clareira"
	add_child(ground)

func prop(scene:PackedScene,p:Vector2,size:float,optional:=false)->Node3D:
	var model:=scene.instantiate() as Node3D
	(details if optional else self).add_child(model)
	model.position=Vector3(p.x,height(p),p.y)
	model.rotation.y=rng.randf_range(0,TAU)
	model.scale*=size
	if scene==Pine or scene==Jacaranda:palette.dress_tree(model)
	elif scene==Boulder:palette.dress_rock(model,"bosque",true)
	elif scene==Fence:palette.dress_timber(model,-1.,true)
	else:palette.dress_tree(model,true)
	return model

func woodland()->void:
	# Keep the four sides readable while leaving the gateway open to the south.
	for side in 4:
		for i in range(-7,7):
			if side==0 and i in [-1,0]:continue
			var p:=Vector2((i+.5)*2.36,16.55).rotated(side*PI*.5)
			var fence:=prop(Fence,p,.98)
			fence.rotation.y=-side*PI*.5
		for i in 9:
			var center:=Vector2(rng.randf_range(-16.,16.),rng.randf_range(17.5,20.)).rotated(side*PI*.5)
			if path_weight(center)>.12 or (absf(center.x)<2.7 and center.y>0.):continue
			prop(Bush,center,rng.randf_range(.58,1.12))
			if i%2==0:prop(Boulder,center+Vector2(.44,.0),rng.randf_range(.86,1.9))
			for j in 2:prop(Flowers[i%2],center*.99+Vector2.RIGHT.rotated(rng.randf()*TAU)*.48,1.08,true)
		for i in 14:
			var p:=Vector2(-22.+i*3.4+rng.randf_range(-1.,1.),rng.randf_range(21.,29.)).rotated(side*PI*.5)
			if path_weight(p)>.1:continue
			var tree:=prop(Jacaranda if i%3==0 else Pine,p,rng.randf_range(1.13,1.94),i%3==1)
			tree.position.y-=.16
			if i%3==0:prop(Boulder,p+Vector2(1,-1),rng.randf_range(2.,3.8))

func replant(rects:Array[Rect2])->void:
	occupied=rects
	for child in yard.get_children():child.free()
	for x in [-1,0]:
		for z in [-1,0]:plant(yard,x,z)

func plant(parent:Node3D,x:int,z:int)->void:
	var random:=RandomNumberGenerator.new()
	random.seed=8117+73*x+z
	var center:=Vector3(x*16+8,0,z*16+8)
	var grass:Array[Transform3D]=[]
	var flowers:Array[Transform3D]=[]
	var colors:Array[Color]=[]
	var petals:Array[Color]=[]
	const TINT=[Color("#ffd962"),Color("#ff9678"),Color("#eedcff"),Color("#fff7da")]
	var inner:=parent==yard
	for i in (1320 if inner else 630):
		var p:=Vector2(x+random.randf(),z+random.randf())*16.
		if p.length()>43. or path_weight(p)>.16:continue
		var cluster:=sin(p.x*1.15+p.y*.7)+cos(p.y*1.55-p.x*.42)
		var h:=random.randf_range(.14,.46) if inner else random.randf_range(.53,1.28)
		var rot:=Basis(Vector3.UP,random.randf()*TAU)
		var shade:=random.randf()
		var bloom:=cluster>1.12 and random.randf()<.37
		var blocked:=false
		if inner:
			for rect in occupied:
				if rect.has_point(p):
					blocked=true
					break
		if blocked:continue
		var pos:=Vector3(p.x,height(p)-.009,p.y)-center
		grass.append(Transform3D(rot.scaled(Vector3(1.3,h,1.3)),pos))
		colors.append(Color("#58743c").lerp(Color("#a6aa57"),shade))
		if bloom:
			flowers.append(Transform3D(rot.scaled(Vector3.ONE*(.69 if inner else 1.)),pos))
			petals.append(TINT[posmod(floori(p.x*.36+p.y*.3),4)])
	palette.add_plant_group(parent,"Grama_%s_%s"%[x,z],palette.tuft_mesh,grass,colors,center)
	palette.add_plant_group(parent,"Flores_%s_%s"%[x,z],palette.wildflower_mesh,flowers,petals,center)

func set_low(low:bool)->void:
	details.visible=not low
	soil.set_shader_parameter("detail",not low)
	for group in meadow.get_children()+yard.get_children():palette.limit_grass(group)

func wood(color:Color,horizontal:bool)->ShaderMaterial:
	var key:=str(color)+str(horizontal)
	if not timber.has(key):
		var mat:=Timber.material(-1.,false)
		mat.set_shader_parameter("model_timber",true)
		mat.set_shader_parameter("horizontal_timber",horizontal)
		mat.set_shader_parameter("timber_tint",color)
		timber[key]=mat
	return timber[key]

# Share emission across placed buildings without altering the public GLBs or ghosts.
var luminous:Dictionary={}
func dress_building(model:Node3D,horizontal:bool)->void:
	palette.dress_timber(model,-1.,horizontal)
	for part:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		for i in part.mesh.get_surface_count():
			var source:=part.get_active_material(i) as StandardMaterial3D
			if source==null or source.resource_name not in ["Windows","Fire"]:continue
			if not luminous.has(source):
				var warm:=source.duplicate() as StandardMaterial3D
				warm.emission_enabled=true
				warm.emission=Color("#ffad54")
				warm.emission_energy_multiplier=.48 if source.resource_name=="Fire" else 0.
				luminous[source]=warm
			part.set_surface_override_material(i,luminous[source])

func illuminate(sun_y:float,focus:Vector2,low:bool)->void:
	lamps.update(sun_y,focus,low)
	night_fill=smoothstep(0.,.26,-sun_y)
	update_hearth(focus,low)
	for source in luminous:
		if source.resource_name=="Windows":
			luminous[source].emission_energy_multiplier=1.8*smoothstep(.02,.25,-sun_y)

# One pooled light even when a player builds many fires.
var hearth:=OmniLight3D.new()
var fires:Array[Vector3]=[]
var night_fill:=0.

func update_hearth(focus:Vector2,low:bool)->void:
	var best:=144. if low else 400.
	var chosen:=-1
	for i in fires.size():
		var point:=fires[i]+global_position
		var d:=focus.distance_squared_to(Vector2(point.x,point.z))
		if d<best:
			chosen=i
			best=d
	hearth.visible=chosen>=0
	if chosen>=0:
		hearth.position=fires[chosen]
		hearth.light_energy=(.55+night_fill*2.7)*(1.+.055*sin(Time.get_ticks_msec()*.009))
