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
var action_until:=0
var hurt_event:=0
var segment_start:=Vector3.ZERO
var segment_elapsed:=0.0
var segment_duration:=.16
var last_position_at:=0
var initialized:=false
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
	hurt_event=int(data.get("hurt_event",0))
	apply(data)
	position=destination
	segment_start=destination
	initialized=true
	visual.rotation.y=heading
var ground_height:Callable
var seat_position:Callable
var seat:=-1

func apply(data:Dictionary)->void:
	seat=int(data.get("boat_seat",0)) if data.get("boat_id","")!="" else -1
	var point:=Vector2(data["x"],data["z"])
	var next:=Vector3(point.x,ground_height.call(point) if ground_height.is_valid() else 0.0,point.y)
	var now:=Time.get_ticks_msec()
	if not initialized or next.distance_to(destination)>4.0:
		position=next
		destination=next
		segment_start=next
		segment_elapsed=segment_duration
		last_position_at=now
	elif next.distance_squared_to(destination)>.000001:
		segment_start=position
		destination=next
		segment_elapsed=0.0
		segment_duration=clampf(float(now-last_position_at)/1000.0,.10,.30)
		last_position_at=now
	heading=float(data.get("heading",0))
	motion=data.get("motion","idle")
	var was_dead:=dead
	dead=bool(data.get("dead",false))
	if appearance!=data.get("appearance",{}):
		appearance=data.get("appearance",{})
		AvatarVisual.apply(visual,appearance)
	marker.text="%s  •  Nv. %d"%[data.get("name","Viajante"),int(data.get("level",1))]
	marker.modulate=Color("#ffb294") if data.get("pvp",false) and not dead else Color("#9cddf4")
	var attack:=int(data.get("attack_event",0))
	var hurt:=int(data.get("hurt_event",0))
	if dead:
		if not was_dead:
			position=destination
			segment_start=destination
			AvatarVisual.play_once(visual,"Death")
	elif hurt!=hurt_event:
		AvatarVisual.play_once(visual,"RecieveHit")
		action_until=now+350
	elif attack!=attack_event:
		AvatarVisual.play_once(visual,"Attack" if attack%2 else "Attack2")
		action_until=now+650
	elif was_dead:
		action_until=0
		AvatarVisual.play(visual,"Idle")
	attack_event=attack
	hurt_event=hurt
func set_labels(enabled:bool)->void:
	if is_instance_valid(marker):marker.visible=enabled
func _process(delta:float)->void:
	if not is_instance_valid(visual):return
	var moving:=false
	if seat>=0 and seat_position.is_valid():
		position=seat_position.call(seat,destination)
		AvatarVisual.play(visual,"Idle")
		return
	if not dead and segment_elapsed<segment_duration:
		segment_elapsed=minf(segment_elapsed+delta,segment_duration)
		position=segment_start.lerp(destination,segment_elapsed/segment_duration)
		if ground_height.is_valid():position.y=ground_height.call(Vector2(position.x,position.z))
		moving=position.distance_squared_to(destination)>.000001
	visual.rotation.y=lerp_angle(visual.rotation.y,heading,minf(delta*15,1))
	if dead or Time.get_ticks_msec()<action_until:return
	var clip:="Idle"
	if motion=="run":clip="Run"
	elif motion=="walk" or moving:clip="Walk"
	AvatarVisual.play(visual,clip)
