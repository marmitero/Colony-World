extends Node
## Runtime audio: two music channels with smooth regional crossfade, ambient loop and bounded SFX.
const TRACKS={
	"mata_sal":preload("res://world/audio/bosque.ogg"),
	"vigilia_alta":preload("res://world/audio/bravamar.ogg"),
	"passagem_cedros":preload("res://world/audio/ferrugem.ogg"),
	"varzea":preload("res://world/audio/bosque.ogg"),
	"charco":preload("res://world/audio/ferrugem.ogg"),
	"porto_junco":preload("res://world/audio/bravamar.ogg"),
	"costa_mares":preload("res://world/audio/bosque.ogg"),
	"bravamar":preload("res://world/audio/bravamar.ogg"),
	"bosque":preload("res://world/audio/bosque.ogg"),
	"prado":preload("res://world/audio/bravamar.ogg"),
	"corredor":preload("res://world/audio/bosque.ogg"),
	"baixio":preload("res://world/audio/ferrugem.ogg"),
	"forjaponte":preload("res://world/audio/bravamar.ogg"),
	"recanto":preload("res://world/audio/bosque.ogg"),
	"encosta":preload("res://world/audio/bosque.ogg"),
	"muralha":preload("res://world/audio/ferrugem.ogg"),
	"ancoradouro_nevoa":preload("res://world/audio/ferrugem.ogg"),
	"ferrugem":preload("res://world/audio/ferrugem.ogg")
}
const EFFECTS={
	"swing":preload("res://world/audio/swing.ogg"),
	"cut":preload("res://world/audio/cut.ogg"),
	"hit":preload("res://world/audio/hit.ogg"),
	"defeat":preload("res://world/audio/defeat.ogg"),
	"loot":preload("res://world/audio/loot.ogg"),
	"heal":preload("res://world/audio/heal.ogg"),
	"wood":preload("res://world/audio/wood.ogg"),
	"stone":preload("res://world/audio/stone.ogg"),
	"herb":preload("res://world/audio/herb.ogg"),
	"level":preload("res://world/audio/level.ogg")
}
var channels:Array[AudioStreamPlayer]=[]
var voices:Array[AudioStreamPlayer]=[]
var ambient:AudioStreamPlayer
var active:=0
var region:=""
var music_gain:=0.55
var effects_gain:=0.65
var ambient_gain:=0.45
var master_gain:=0.45
var blend:=1.0
var ambient_mix:=0.0
var ambient_target:=0.0
var voice_index:=0
var event_count:=0
var last_effect:=""
func _ready()->void:
	for i in range(2):
		var stream:=AudioStreamPlayer.new()
		add_child(stream)
		channels.append(stream)
	ambient=AudioStreamPlayer.new()
	var loop:AudioStreamMP3=preload("res://menu_assets/ambience.mp3").duplicate()
	loop.loop=true
	ambient.stream=loop
	ambient.volume_db=-80
	add_child(ambient)
	ambient.play()
	for i in range(5):
		var voice:=AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)
func configure(master:float,music:float,effects:float,amb:float)->void:
	master_gain=clampf(master,0,1)
	music_gain=clampf(music,0,1)
	effects_gain=clampf(effects,0,1)
	ambient_gain=clampf(amb,0,1)
	for voice in voices:voice.volume_db=db(master_gain*effects_gain*.75)
func db(gain:float)->float:
	return linear_to_db(maxf(.0001,gain))
func set_region(id:String)->void:
	if id==region or not TRACKS.has(id):return
	region=id
	active=1-active
	var track:AudioStreamOggVorbis=TRACKS[id].duplicate()
	track.loop=true
	channels[active].stream=track
	channels[active].volume_db=-80
	channels[active].play()
	blend=0.0
	ambient_target=0.9 if id=="bosque" else 0.45 if id=="prado" else 0.25 if id=="bravamar" else 0.0
func play_effect(id:String)->void:
	if not EFFECTS.has(id):return
	event_count+=1
	last_effect=id
	var voice:=voices[voice_index]
	voice_index=(voice_index+1)%voices.size()
	voice.stop()
	voice.stream=EFFECTS[id]
	voice.pitch_scale=1.0
	voice.volume_db=db(master_gain*effects_gain*.75)
	voice.play()
func _process(delta:float)->void:
	if region=="":return
	blend=minf(1,blend+delta/1.5)
	channels[active].volume_db=db(master_gain*music_gain*blend)
	channels[1-active].volume_db=db(master_gain*music_gain*(1-blend))
	if blend>=1 and channels[1-active].playing:channels[1-active].stop()
	ambient_mix=move_toward(ambient_mix,ambient_target,delta*.7)
	ambient.volume_db=db(master_gain*ambient_gain*ambient_mix*.55)


func stop_all()->void:
	for channel in channels:channel.stop()
	for voice in voices:voice.stop()
	if is_instance_valid(ambient):ambient.stop()

func _exit_tree()->void:
	stop_all()
