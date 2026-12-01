extends Node3D
const GameFonts=preload("res://ui/game_fonts.gd")
const AvatarVisual=preload("res://avatar_visual.gd")
var visual:Node3D
var marker:Label3D
var destination:=Vector3.ZERO
var heading:=0.0
var motion:="idle"
var dead:=false
var attack_event:=0
var attack_until:=0
var appearance:Dictionary={}
func setup(data:Dictionary)->void:
	appearance=data.get("appearance",{})
	visual=AvatarVisual.create(appearance)
	add_child(visual)
	marker=Label3D.new()
	marker.font=GameFonts.ui()
	marker.font_size=30
	marker.pixel_size=.009
	marker.modulate=Color("#9cddf4")
	marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	marker.position.y=2.15
	add_child(marker)
	attack_event=int(data.get("attack_event",0))
	apply(data)
	position=destination
	visual.rotation.y=heading
func apply(data:Dictionary)->void:
	destination=Vector3(data["x"],0,data["z"])
	heading=float(data.get("heading",0))
	motion=data.get("motion","idle")
	dead=bool(data.get("dead",false))
	if appearance!=data.get("appearance",{}):
		appearance=data.get("appearance",{})
		AvatarVisual.apply(visual,appearance)
	marker.text="%s  •  Nv. %d"%[data.get("name","Viajante"),int(data.get("level",1))]
	marker.modulate=Color("#ffb294") if data.get("arena",false) and not dead else Color("#9cddf4")
	var event:=int(data.get("attack_event",0))
	if event>attack_event:
		attack_until=Time.get_ticks_msec()+650
	attack_event=event
func set_labels(enabled:bool)->void:
	if is_instance_valid(marker):marker.visible=enabled
func _process(delta:float)->void:
	if not is_instance_valid(visual):return
	if position.distance_to(destination)>4:position=destination
	else:position=position.lerp(destination,minf(delta*12,1))
	visual.rotation.y=lerp_angle(visual.rotation.y,heading,minf(delta*15,1))
	var clip:="Idle"
	if dead:clip="Death"
	elif Time.get_ticks_msec()<attack_until:clip="Attack" if attack_event%2 else "Attack2"
	elif motion=="run":clip="Run"
	elif motion=="walk":clip="Walk"
	AvatarVisual.play(visual,clip)
