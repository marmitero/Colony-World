extends Node3D
## A bounded pool of surf emitters. Impact audio and spray share a visible crest.

const Reflection = preload("res://world/visual/coastal_reflection.gd")
const Wash = preload("res://world/audio/sea_wash.ogg")
const Beach = preload("res://world/audio/wave_beach.ogg")
const Rock = preload("res://world/audio/wave_rock.ogg")
const WAVE_VECTOR := Vector2(.12,.36)
const WAVE_SPEED := 1.31
const CREST := PI*.5
const MAX_RANGE := 46.0
const POOL_SIZE := 4
# Near-vertical sea faces: Costa Cortante, Falésias and Ponta.
const HARD_COAST := [Vector2(1701,-743),Vector2(2259,-799),Vector2(2314,-810),Vector2(2090,-956)]

var level:float
var ocean:ShaderMaterial
var phase := 0.0
var scan_clock := 0.0
var bed_gain := 0.0
var volume := .45*.45
var sites:Array[Vector4]=[]
var nearby:Array[int]=[]
var splashes:Array[CPUParticles3D]=[]
var voices:Array[AudioStreamPlayer3D]=[]
var wash:AudioStreamPlayer
var slot := 0
var impacts := 0
var foam_contacts := PackedVector4Array()

func setup(sea_level:float, material:ShaderMaterial, outlines:Array[PackedVector2Array],
		piers:Array, decks:Array[Rect2], ground:Callable) -> void:
	level=sea_level
	ocean=material
	foam_contacts.resize(POOL_SIZE)
	for outline in outlines:
		var area:=0.0
		for i in outline.size():area+=outline[i].cross(outline[(i+1)%outline.size()])
		var previous:=Vector2(INF,INF)
		for i in outline.size():
			var point:=outline[i]
			if point.distance_squared_to(previous)<17.0*17.0:continue
			var tangent:=outline[i-1].direction_to(outline[(i+1)%outline.size()])
			var outward:=Vector2(tangent.y,-tangent.x)*signf(area)
			add_site(point+outward*.75,outward,shore_hardness(point,outward,level,ground))
			previous=point
	for dock in piers:
		var quay:=Vector2(dock["quay"][0],dock["quay"][1])
		var berth:=Vector2(dock["berth"][0],dock["berth"][1])
		add_site(quay.lerp(berth,.6),quay.direction_to(berth),.67)
	for deck in decks:
		for x in [deck.position.x+.16,deck.end.x-.16]:
			add_site(Vector2(x,deck.end.y-.3),Vector2.DOWN,.67)
	wash=AudioStreamPlayer.new()
	var loop:=Wash.duplicate() as AudioStreamOggVorbis
	loop.loop=true
	wash.stream=loop
	wash.volume_db=-80
	add_child(wash)
	wash.play()
	var droplet_material:=StandardMaterial3D.new()
	droplet_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	droplet_material.vertex_color_use_as_albedo=true
	droplet_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	var fade:=Gradient.new()
	fade.colors=PackedColorArray([Color(1,1,1,1),Color(1,1,1,0)])
	var mask:=GradientTexture2D.new()
	mask.width=16
	mask.height=16
	mask.fill=GradientTexture2D.FILL_RADIAL
	mask.fill_from=Vector2(.5,.5)
	mask.fill_to=Vector2(1,.5)
	mask.gradient=fade
	droplet_material.albedo_texture=mask
	droplet_material.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	var droplet:=QuadMesh.new()
	droplet.size=Vector2(.16,.11)
	droplet.material=droplet_material
	for i in POOL_SIZE:
		var voice:=AudioStreamPlayer3D.new()
		voice.unit_size=10
		voice.max_distance=MAX_RANGE+6
		add_child(voice)
		voices.append(voice)
		var spray:=CPUParticles3D.new()
		spray.emitting=false
		spray.one_shot=true
		spray.explosiveness=.88
		spray.lifetime=.78
		spray.gravity=Vector3(0,-7,0)
		spray.spread=35
		spray.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
		spray.emission_box_extents=Vector3(.32,.025,.23)
		spray.mesh=droplet
		spray.layers=Reflection.EXCLUDED_LAYER
		spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var gradient:=Gradient.new()
		gradient.colors=PackedColorArray([Color(.91,.98,1,.85),Color(.77,.91,.98,0)])
		spray.color_ramp=gradient
		add_child(spray)
		splashes.append(spray)

static func shore_hardness(point:Vector2,outward:Vector2,sea_level:float,ground:Callable)->float:
	for cliff in HARD_COAST:
		if point.distance_squared_to(cliff)<37.0*37.0:return 1.0
	var rim:float=ground.call(point-outward*2.0)
	var slope:float=ground.call(point-outward*6.0)
	# Gradual sand ramps stay in beach mode. The visible face of a steep bank catches the crest.
	return smoothstep(1.7,3.75,maxf(rim,slope)-sea_level)*smoothstep(.75,2.3,slope-rim)

func add_site(point:Vector2, outward:Vector2, hardness:float)->void:
	sites.append(Vector4(point.x,point.y,outward.angle(),hardness))

static func crest_crossed(point:Vector2,old_phase:float,advance:float)->bool:
	return fposmod(CREST-point.dot(WAVE_VECTOR)-old_phase,TAU)<advance

func update_surf(delta:float, listener:Vector3, outdoors:bool, under_way:bool, wind:Vector2, low:bool)->void:
	var old_phase:=phase
	var advance:=delta*WAVE_SPEED
	phase=fposmod(phase+advance,TAU)
	ocean.set_shader_parameter("sea_phase",phase)
	visible=outdoors
	for i in POOL_SIZE:
		var contact:=foam_contacts[i]
		contact.z=maxf(0.0,contact.z-delta)
		foam_contacts[i]=contact
	var at:=Vector2(listener.x,listener.z)
	if outdoors:
		scan_clock-=delta
		if scan_clock<=0.0:
			scan_clock=.24
			find_nearby(at,1 if low else POOL_SIZE)
	else:
		scan_clock=0.0
		nearby.clear()
		for i in POOL_SIZE:
			if voices[i].playing:voices[i].stop()
			splashes[i].emitting=false
	var target:=.0
	if not nearby.is_empty():
		var first:=sites[nearby[0]]
		target=(1.0-smoothstep(7.0,MAX_RANGE,at.distance_to(Vector2(first.x,first.y))))*.68
	if outdoors and under_way:target=maxf(target,.50)
	bed_gain=lerpf(bed_gain,target,1.0-exp(-delta*3.0))
	var swell:=.85+.15*sin(at.dot(WAVE_VECTOR)+phase)
	wash.volume_db=linear_to_db(maxf(.0001,volume*bed_gain*swell))
	for index in nearby:
		var site:=sites[index]
		var point:=Vector2(site.x,site.y)
		if at.distance_squared_to(point)>MAX_RANGE*MAX_RANGE:continue
		if crest_crossed(point,old_phase,advance):
			var outward:=Vector2.from_angle(site.z)
			var incidence:=clampf(outward.dot(WAVE_VECTOR.normalized()),0,1)
			var chop:=.65+.35*clampf(wind.length()/1.3,0,1)*absf(wind.normalized().dot(outward))
			var strength:=lerpf(.42,1.0,incidence)*chop
			impact(point,outward,site.w,strength,low)
	ocean.set_shader_parameter("foam_contacts",foam_contacts)

func find_nearby(at:Vector2, limit:int)->void:
	nearby.clear()
	var distances:Array[float]=[]
	for i in sites.size():
		var site:=sites[i]
		var d:=at.distance_squared_to(Vector2(site.x,site.y))
		if d>MAX_RANGE*MAX_RANGE:continue
		var insertion:=distances.bsearch(d)
		if insertion>=limit:continue
		nearby.insert(insertion,i)
		distances.insert(insertion,d)
		if nearby.size()>limit:
			nearby.pop_back()
			distances.pop_back()

func impact(point:Vector2,outward:Vector2,hardness:float,strength:float,low:bool)->void:
	impacts+=1
	var voice:=voices[slot]
	voice.stop()
	voice.position=Vector3(point.x,level,point.y)
	voice.stream=Rock if hardness>.5 else Beach
	voice.volume_db=linear_to_db(maxf(.0001,volume*strength*(.76 if hardness>.5 else .48)))
	voice.pitch_scale=lerpf(.88,1.09,strength)
	if volume>0.0:voice.play()
	if hardness>.5:
		foam_contacts[slot]=Vector4(point.x,point.y,1.0,strength)
		var spray:=splashes[slot]
		spray.position=voice.position+Vector3(0,.11,0)
		spray.amount=7 if low else roundi(lerpf(18,44,strength))
		spray.direction=Vector3(outward.x*.48,1.0,outward.y*.48).normalized()
		spray.initial_velocity_min=1.4+strength
		spray.initial_velocity_max=2.1+strength*(2.8 if not low else 1.5)*hardness
		spray.restart()
		spray.emitting=true
	slot=(slot+1)%POOL_SIZE
