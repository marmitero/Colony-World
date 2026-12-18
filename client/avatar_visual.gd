extends RefCounted
const Motion=preload("res://character_motion.gd")
const MODEL=preload("res://world/assets/avatar_custom.glb")
# Shared, bounded variants hold strong references to mesh/material resources
# for the process lifetime, including across preview/world scene destruction.
static var variant_meshes:Dictionary={}
const PILOT_PATH := "res://cw_sidekick_pilot.glb"
static func create(a:Dictionary)->Node3D:
	var enabled := "--cs01" in OS.get_cmdline_user_args() or OS.get_environment("CW_CS01")=="1"
	if enabled and FileAccess.file_exists(PILOT_PATH) and ResourceLoader.exists(PILOT_PATH):
		var scene:=load(PILOT_PATH) as PackedScene
		if scene:
			var pilot:=scene.instantiate() as Node3D
			if pilot:
				pilot.set_meta("cs01",true)
				Motion.install(pilot)
				return pilot
	var n:=MODEL.instantiate() as Node3D
	apply(n,a)
	return n
static func apply(n:Node3D,a:Dictionary)->void:
	if n.has_meta("cs01"):return
	n.scale=Vector3(1.12,1,1.12) if a.get("body")=="sturdy" else Vector3.ONE
	var outfit:=Color.WHITE
	if a.get("outfit")=="forest":outfit=Color("#95c19a")
	elif a.get("outfit")=="ocean":outfit=Color("#9dbde6")
	var skin:=Color.WHITE
	if a.get("skin")=="warm":skin=Color("#e2ba91")
	elif a.get("skin")=="deep":skin=Color("#986c52")
	var hair_color:=Color("#70462c")
	if a.get("hair_color")=="black":hair_color=Color("#292728")
	elif a.get("hair_color")=="copper":hair_color=Color("#b76e39")
	var hairstyle:=String(a.get("hair","classic"))
	if hairstyle=="":hairstyle="classic"
	for o in n.find_children("*","MeshInstance3D",true,false):
		var mi:=o as MeshInstance3D
		var name_:=String(mi.name).to_lower().replace(".","_")
		if name_.contains("cw_hair_"):
			mi.visible=name_.ends_with(hairstyle) and hairstyle!="classic"
		if name_=="monk_001":
			mi.scale.x=.93 if a.get("face")=="angular" else 1.0
		if mi.mesh==null:continue
		# Always start from the source mesh, not a previously tinted variant.
		if not mi.has_meta("cw_base_mesh"):mi.set_meta("cw_base_mesh",mi.mesh)
		var base:Mesh=mi.get_meta("cw_base_mesh")
		var key:="%s:%s:%s:%s"%[base.get_instance_id(),outfit.to_html(),skin.to_html(),hair_color.to_html()]
		if not variant_meshes.has(key):
			var copy:Mesh=null
			for i in range(base.get_surface_count()):
				var original:=base.surface_get_material(i)
				if not original is StandardMaterial3D:continue
				var mat_name:=String(original.resource_name).to_lower()
				var tint:=Color.WHITE
				var absolute:=false
				if mat_name.contains("cw_hair"):tint=hair_color;absolute=true
				elif mat_name.contains("cw_skin"):tint=skin
				elif mat_name.contains("cw_outfit"):tint=outfit
				else:continue
				# These glTF materials omit metallicFactor, which makes fabric and skin
				# fully metallic on import and black under the outdoor diffuse fill.
				var is_matte:=mat_name.contains("cw_skin") or mat_name.contains("cw_outfit")
				if not absolute and tint==Color.WHITE and (not is_matte or original.metallic<=.01):continue
				if copy==null:copy=base.duplicate() as Mesh
				var m:=original.duplicate() as StandardMaterial3D
				m.albedo_color=tint if absolute else original.albedo_color*tint
				if is_matte:m.metallic=0.0
				copy.surface_set_material(i,m)
			variant_meshes[key]=copy if copy!=null else base
		mi.mesh=variant_meshes[key]
static func play(n:Node3D,clip:String,blend:float=.15)->void:
	if not n.has_meta("cw_animations"):n.set_meta("cw_animations",n.find_children("*","AnimationPlayer",true,false))
	for o in n.get_meta("cw_animations"):
		var ap:=o as AnimationPlayer
		if ap.has_animation(clip):
			if ap.get_animation(clip).loop_mode!=Animation.LOOP_LINEAR:ap.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
			if ap.current_animation!=clip:
				if n.has_meta("cs01") and blend>0:
					if ap.current_animation in ["Walk","Run"] and clip in ["Walk","Run"]:
						var phase:=ap.current_animation_position/ap.current_animation_length
						ap.play(clip,.09)
						ap.seek(phase*ap.get_animation(clip).length,true)
						continue
					blend=.1 if clip=="Idle" else .12
				ap.play(clip,blend)

static func play_once(n:Node3D,clip:String,blend:float=.05)->void:
	if not n.has_meta("cw_animations"):n.set_meta("cw_animations",n.find_children("*","AnimationPlayer",true,false))
	for o in n.get_meta("cw_animations"):
		var ap:=o as AnimationPlayer
		if ap.has_animation(clip):
			ap.get_animation(clip).loop_mode=Animation.LOOP_NONE
			if ap.current_animation==clip:ap.stop(true)
			ap.play(clip,blend)
