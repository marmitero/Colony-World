extends Node3D

const CliffGull = preload("res://world/visual/cliff_gull.gd")
const RidgeCreature = preload("res://world/visual/ridge_creature.gd")
const CrownGuardian = preload("res://world/visual/crown_guardian.gd")
const CrownVein = preload("res://world/visual/crown_vein.gd")
const WatchCreature = preload("res://world/visual/watch_creature.gd")
const WatchStone = preload("res://world/visual/watch_stone.gd")
const WatchBell = preload("res://world/visual/watch_bell.gd")
const TideCreature = preload("res://world/visual/tide_creature.gd")
const TideCoral = preload("res://world/visual/tide_coral.gd")
const StormCreature = preload("res://world/visual/storm_creature.gd")
const StormCrystal = preload("res://world/visual/storm_crystal.gd")
const StormWarden = preload("res://world/visual/storm_warden.gd")
const StreetLamps = preload("res://world/visual/street_lamps.gd")
const VigilLantern = preload("res://world/visual/vigil_lantern.gd")
const AbyssCreature = preload("res://world/visual/abyss_creature.gd")
const AbyssOre = preload("res://world/visual/abyss_ore.gd")
const Fissure = preload("res://world/visual/valley_fissure.gdshader")
const Basalt = preload("res://world/visual/stratified_basalt.gdshader")
const Masonry = preload("res://world/visual/ridge_masonry.gdshader")
const OutdoorTerrain=preload("res://world/visual/terrain.gd")
const OutdoorPalette=preload("res://world/visual/palette.gd")
var terrain:=OutdoorTerrain.new()
var palette:=OutdoorPalette.new()
const OutdoorWind=preload("res://world/visual/outdoor_wind.gd")
var outdoor_wind:=OutdoorWind.new()
const Namaqualand=preload("res://world/visual/namaqualand.gd")
const WorldBiomes=preload("res://world/visual/world_biomes.gd")
const Daylight=preload("res://world/visual/daylight.gd")
var day_cycle:=Daylight.new()
var authored_surfaces:Array=[]
var air_motes:CPUParticles3D

const GameFonts=preload("res://ui/game_fonts.gd")
## P0.5 Bravamar, movement and collision; combat and NPC interaction pending.
const Player=preload("res://world/player.gd")
const RemoteAvatar=preload("res://world/remote_avatar.gd")
var peer_nodes:Dictionary={}
var pvp_targets:Dictionary={}
const Shoreline=preload("res://world/visual/shoreline.gd")
const CoastalReflection=preload("res://world/visual/coastal_reflection.gd")
const CoastalSurf=preload("res://world/visual/coastal_surf.gd")
var surf:CoastalSurf
const TimberPier=preload("res://world/visual/timber_pier.gd")

var coastal_reflection:Node3D
var deck_material:ShaderMaterial
var raft_material:ShaderMaterial
var masonry_material:ShaderMaterial
var basalt_material:ShaderMaterial
var fissure_material:ShaderMaterial
var shoreline:=Shoreline.new()
var shore_access:=preload("res://world/visual/shore_access.gd").new()
const CoastalBoat=preload("res://world/visual/coastal_boat.gd")
var naval:Dictionary={}
var coastal_regions:Array[Dictionary]=[]
var voyage:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://world/voyage.json"))
var coastal_boat:Node3D
var player:CharacterBody3D
var state:Dictionary={}
var session_token:String=""
var collision_count:=0
var layout:Dictionary
var map_id:="bravamar"
const Landscape=preload("res://world/visual/residence_landscape.gd")
var landscape:Landscape
var instance_id:=""
var public_root:Node3D
var street_lamps:Node3D
var residence_root:Node3D
var building_root:Node3D
var farm_root:Node3D
var farm:Array=[]
var farm_signature:=""
var building_preview:Node3D
var building_selection:Node3D
var selected_building_id:=0
var buildings:Array=[]
var building_catalog:Dictionary={}
var forest_offset:Vector2
var rust_offset:Vector2
var prado_offset:Vector2
var region_geometry:Dictionary
var camera:Camera3D
var focus:=Vector3(0,0,0)
var azimuth:=25.0
var zoom:=20.0
# 0: superior, 1: terceira pessoa, 2: primeira pessoa.
var camera_mode:=0
var pitch:=15.0
var third_distance:=5.5
var look_drag:=false
var player_marker:Label3D
signal camera_mode_changed(mode:int)
var boats:Array[Node3D]=[]
var markers:Array[Label3D]=[]
var anchors:Dictionary={}
var npc_catalog:Dictionary={}
var npc_markers:Dictionary={}
var mob_nodes:Dictionary={}
var mob_templates:Dictionary={}
var mob_markers:Dictionary={}
var mob_events:Dictionary={}
var mob_anim_until:Dictionary={}
var mob_states:Dictionary={}
var selected_mob:=""
var target_ring:MeshInstance3D
var combat:Dictionary={}
var inventory:Dictionary={}
var gathering:Dictionary={}
var careers:Dictionary={}
var craft_cd_ms:=0
var refining:Dictionary={}
var resource_nodes:Dictionary={}
var resource_markers:Dictionary={}
var resource_depleted:Dictionary={}
var resource_states:Dictionary={}
var labels_enabled:=true
var sky_dome:MeshInstance3D
var region_env:Environment
var label_clock:=0.0
var region_sun:DirectionalLight3D
var namaqualand:=Namaqualand.new()
var nama_horizon_strength:=0.0
var nama_dry_light:=0.0
var region_light_tint:=Color("#ffe0b8")
var city_night_grade:=0.0
var region_ambient_tint:=Color("#e0e6df")
const CELL_SIZE:=24.0
const CELL_LOAD_RADIUS:=44.0
const CELL_KEEP_RADIUS:=62.0
const CELL_FRAME_BUDGET_US:=2000
var visual_cells:Dictionary={}
var visual_cell_roots:Dictionary={}
var visual_cell_progress:Dictionary={}
var meadow_focus:=Vector2(INF,INF)
var grass_shadow_tiles:Array[MultiMeshInstance3D]=[]
var cell_asset_requests:Dictionary={}
var cell_asset_cache:Dictionary={}
var pilot_dust:CPUParticles3D
var low_effects:=false
signal gather_requested(continuous:bool)
signal attack_requested(kind:String)
signal target_changed
var dialog_open:=false
var map_open:=false
var build_mode:=false
signal npc_requested(id:String)
var instances:=0
var elapsed:=0.0
var animate:=true
var selected:Dictionary={}
var enabled:=true

func _ready()->void:
	map_id=state.get("map","bravamar")
	city_night_grade=1.0 if map_id=="bravamar" else 0.0
	careers=state.get("careers",{})
	craft_cd_ms=int(state.get("craft_cd_ms",0))
	refining=state.get("refine",{})
	region_geometry=JSON.parse_string(FileAccess.get_file_as_string("res://world/regions.json"))
	var offset:Array=region_geometry["forest_offset"]
	forest_offset=Vector2(offset[0],offset[1])
	layout=JSON.parse_string(FileAccess.get_file_as_string("res://world/bravamar.json"))
	var city_placements:Array=layout["placements"]
	layout["placements"]=[]
	authored_surfaces=layout["meshes"]
	layout["meshes"]=[]
	for placement in city_placements:
		add_public_placement(placement)
	var forest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://world/forest.json"))
	var forest_collision:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://world/forest_collision.json"))
	for profile in forest_collision.get("waters",[]):terrain.hydro.add_profile(profile,forest_offset,"forest")
	for m in forest["meshes"]:
		if m["id"] in ["pond","pond_bank"]:continue
		m["id"]="forest_"+m["id"]
		for v in m["vertices"]:
			v[0]=maxf(float(v[0]),float(region_geometry["prado_boundary_x"])-forest_offset.x)+forest_offset.x
			v[2]+=forest_offset.y
		add_public_surface(m)
	for p in forest["placements"]:
		p["x"]+=forest_offset.x
		p["z"]+=forest_offset.y
		p["region"]="bosque"
		add_public_placement(p)
	var east:Array=region_geometry["rust_offset"]
	rust_offset=Vector2(east[0],east[1])
	var rust:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://world/rust.json"))
	for m in rust["meshes"]:
		for v in m["vertices"]:
			v[0]+=rust_offset.x
			v[2]+=rust_offset.y
		add_public_surface(m)
	for p in rust["placements"]:
		p["x"]+=rust_offset.x
		p["z"]+=rust_offset.y
		p["region"]="ferrugem"
		add_public_placement(p)
	var prado_origin:Array=region_geometry["prado_offset"]
	prado_offset=Vector2(prado_origin[0],prado_origin[1])
	var prado:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://world/prado.json"))
	for mesh in prado["meshes"]:
		for vertex in mesh["vertices"]:
			vertex[0]+=prado_offset.x
			vertex[2]+=prado_offset.y
		add_public_surface(mesh)
	for placement in prado["placements"]:
		placement["x"]+=prado_offset.x
		placement["z"]+=prado_offset.y
		add_public_placement(placement)
	for district in region_geometry.get("districts",[]):
		if district.has("coastal_land"):
			var outline:=PackedVector2Array()
			for p in district["coastal_land"]:outline.append(Vector2(p[0],p[1]))
			coastal_regions.append({"id":district["id"],"outline":outline,"bounds":district["coastal_bounds"]})
		var origin:Array=district["origin"]
		var geometry:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://world/"+String(district["id"])+"_collision.json"))
		for profile in geometry.get("waters",[]):
			if profile["mode"]=="sea":profile["level"]=shoreline.level
			terrain.hydro.add_profile(profile,Vector2(origin[0],origin[1]),String(district["id"]) if profile["mode"]=="sea" else "")
		var district_layout:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://world/"+String(district["id"])+".json"))
		for mesh in district_layout["meshes"]:
			for v in mesh["vertices"]:
				v[0]+=origin[0]
				v[2]+=origin[1]
			add_public_surface(mesh)
		for placement in district_layout["placements"]:
			placement["x"]+=origin[0]
			placement["z"]+=origin[1]
			add_public_placement(placement)
	palette.biomes.build_grade()
	namaqualand.index_clusters(CELL_SIZE)
	var port_footprints:=prepare_surfaces()
	for npc in JSON.parse_string(FileAccess.get_file_as_string("res://world/npcs.json")):
		npc_catalog[npc["id"]]=npc
	var env:=Environment.new()
	region_env=env
	env.background_mode=Environment.BG_COLOR
	env.sky=palette.sky()
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	env.background_color=Color("#abc7c7")
	env.fog_light_color=env.background_color
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_density=.92
	env.fog_sky_affect=0.0
	var initial_profile:=WorldBiomes.profile(map_id)
	var visibility:Vector2=initial_profile[2]
	region_light_tint=initial_profile[0]
	region_ambient_tint=initial_profile[1]
	env.fog_depth_begin=visibility.x
	env.fog_depth_end=visibility.y
	env.fog_depth_curve=1.3
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#c9dbed")
	env.ambient_light_energy=.70
	var world:=WorldEnvironment.new()
	world.environment=env
	add_child(world)
	var sun:=DirectionalLight3D.new()
	region_sun=sun
	sun.rotation_degrees=Vector3(-43,-34,0)
	sun.light_color=Color("#ffe4bf")
	sun.light_energy=.96
	sun.shadow_enabled=true
	add_child(sun)
	var first_public:=get_child_count()
	deck_material=TimberPier.material(shoreline.level,true)
	raft_material=TimberPier.material(shoreline.level,false)
	for m in layout["meshes"]:
		make_surface(m)
	for p in layout["placements"]:
		var model:=place(p)
		if p["kind"]=="boat":boats.append(model)
		if p["kind"]=="creature":
			mob_templates[String(p["asset"])]=p
			register_mob_visual(p,model)
		elif p["kind"]=="resource":
			resource_nodes[p["id"]]=model
			if p["asset"] in ["pine","rock","iron_vein","salt_vein","boulder","crown_vein","watch_fragment","coral_deposit","storm_quartz","abyss_ore"]:
				var exhausted:Node3D
				if p["asset"]=="pine":exhausted=preload("res://world/gather_assets/stump.glb").instantiate()
				else:exhausted=preload("res://menu_assets/rock.glb").instantiate()
				add_child(exhausted)
				exhausted.position=model.position
				exhausted.rotation=model.rotation
				exhausted.scale=model.scale
				exhausted.hide()
				resource_depleted[p["id"]]=exhausted
			add_marker(p["label"],model.position+Vector3(0,1.1,0),Color("#c3e6a2"),20)
			resource_markers[p["id"]]=markers.pop_back()
			model.hide()
			resource_markers[p["id"]].hide()
		elif p["kind"]=="landmark":
			add_marker(p["label"],model.position+Vector3(0,3,0),Color("#f4e3a7"),26)
		if p["kind"]=="npc":
			anchors[p["id"]]=model
			var npc:Dictionary=npc_catalog[p["id"]]
			add_marker(npc["name"]+" · "+npc["role"],model.position+Vector3(0,2.15,0),Color(npc["color"]),24,true)
			npc_markers[p["id"]]=markers[-1]
		elif p["kind"]=="building" and p.has("service") and not String(p["service"]).begins_with("home"):
			add_marker(p["label"],model.position+Vector3(0,6.5*model.scale.y,0),Color("#e0e5c8"),22)
	add_marker("← Bosque do Orvalho · Nv. 1–5",Vector3(-44,2.6,-3),Color("#d4e8b4"),28)
	add_marker("Bravamar →",Vector3(-53,2.6,-3),Color("#f4e3a7"),28)
	add_marker("Recanto do Cobre → Nv. 5–9",Vector3(46,2.6,-3),Color("#e9c3a0"),25)
	add_marker("← Bravamar",Vector3(53,2.6,-3),Color("#f4e3a7"),25)
	add_marker("Desfiladeiro Ferrugem → Nv. 10–15",Vector3(rust_offset.x-49,2.6,-3),Color("#e9c3a0"),28)
	add_marker("← Recanto do Cobre",Vector3(rust_offset.x-42,2.6,-3),Color("#f4e3a7"),25)
	add_marker("Mata do Sal → Nv. 17–26",Vector3(533,2.7,-3),Color("#e4dfaa"),27)
	add_marker("← Desfiladeiro Ferrugem",Vector3(552,2.6,-3),Color("#e4dfaa"),25)
	add_marker("Vigília Alta → Zona segura",Vector3(931,2.6,247),Color("#e4dfaa"),28)
	add_marker("← Mata do Sal",Vector3(953,2.6,247),Color("#e4dfaa"),25)
	add_marker("Passagem dos Cedros → Nv. 30–38",Vector3(1132,2.6,260),Color("#e4dfaa"),27)
	add_marker("← Vigília Alta",Vector3(1152,2.6,260),Color("#e4dfaa"),25)
	add_marker("ARENA · PvP livre",Vector3(0,2.8,-1),Color("#ffb697"),34)
	add_marker("← Prado das Cercas · Nv. 5–9",Vector3(-138,2.6,-3),Color("#efd898"),25)
	add_marker("Bosque do Orvalho →",Vector3(-148,2.6,-3),Color("#d4e8b4"),24)
	add_marker("Fazenda abandonada",Vector3(-204,2.5,13),Color("#efd898"),24)
	add_marker("← Corredor do Prado · Forjaponte",Vector3(-233,2.6,-4),Color("#efd898"),26)
	add_marker("← Baixio da Ferraria",Vector3(-285,2.6,-16),Color("#efd898"),25)
	add_marker("← Forjaponte · Zona segura",Vector3(-335,2.6,-31),Color("#efd898"),26)
	add_marker("Forjaponte",Vector3(-351,2.5,-34),Color("#efd898"),27)
	add_marker("← Encosta das Brasas · Nv. 12–16",Vector3(-398,2.6,-40),Color("#efd898"),28)
	add_marker("Forjaponte →",Vector3(-407,2.6,-40),Color("#efd898"),25)
	add_marker("← Muralha Rubra · PvP ativo",Vector3(-788,2.8,-40),Color("#ffad9e"),30)
	add_marker("Encosta das Brasas · rota segura →",Vector3(-811,2.8,-40),Color("#efd898"),28)
	add_marker("Várzea dos Salgueiros · siga ao sul",Vector3(-106,2.55,-3),Color("#e0e5c8"),28)
	add_marker("Várzea dos Salgueiros · Nv. 8–14 · Sul",Vector3(-108.5,2.5,36),Color("#e0e5c8"),28)
	add_marker("Bosque do Orvalho · Norte",Vector3(-108.5,2.5,49),Color("#e0e5c8"),25)
	add_marker("Charco das Lanternas · Nv. 14–21 · Sul",Vector3(-215,2.5,432),Color("#e0e5c8"),28)
	add_marker("Várzea dos Salgueiros · Norte",Vector3(-215,2.5,449),Color("#e0e5c8"),25)
	add_marker("Porto Junco · Zona segura · Sul",Vector3(-375,2.5,832),Color("#e0e5c8"),28)
	add_marker("Charco das Lanternas · Norte",Vector3(-375,2.5,851),Color("#e0e5c8"),25)
	add_marker("← Costa das Marés · Nv. 20–28",Vector3(-466,2.5,947),Color("#e0e5c8"),28)
	add_marker("Porto Junco →",Vector3(-487,2.5,947),Color("#e0e5c8"),25)
	add_marker("Porto de Bravamar",Vector3(7,2.2,25),Color("#e1d7bd"),30)
	var geo:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://world/collision.json"))
	var forest_geo:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://world/forest_collision.json"))
	for box in forest_geo["boxes"]:
		box["x"]+=forest_offset.x
		box["z"]+=forest_offset.y
		geo["boxes"].append(box)
	var rust_geo:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://world/rust_collision.json"))
	for box in rust_geo["boxes"]:
		box["x"]+=rust_offset.x
		box["z"]+=rust_offset.y
		geo["boxes"].append(box)
	var prado_geo:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://world/prado_collision.json"))
	for box in prado_geo["boxes"]:
		box["x"]+=prado_offset.x
		box["z"]+=prado_offset.y
		geo["boxes"].append(box)
	for district in region_geometry.get("districts",[]):
		var origin:Array=district["origin"]
		var district_geo:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://world/"+String(district["id"])+"_collision.json"))
		for box in district_geo["boxes"]:
			box["x"]+=origin[0]
			box["z"]+=origin[1]
			geo["boxes"].append(box)
	for box in geo["boxes"]:
		terrain.exclude_grass(box)
		var body:=StaticBody3D.new()
		body.collision_layer=1
		body.collision_mask=0
		body.position=Vector3(box["x"],terrain.ground(Vector2(box["x"],box["z"])),box["z"])
		body.rotation_degrees.y=box["rot"]
		var shape:=CollisionShape3D.new()
		var mesh:=BoxShape3D.new()
		mesh.size=Vector3(float(box["hx"])*2,maxf(.5,float(box["height"])),float(box["hz"])*2)
		shape.shape=mesh
		shape.position.y=mesh.size.y*.5
		body.add_child(shape)
		add_child(body)
		collision_count+=1
	var public_children:=get_children().slice(first_public)
	public_root=Node3D.new()
	public_root.name="PublicWorld"
	add_child(public_root)
	shoreline.attach(public_root,palette.low)
	for channel in terrain.hydro.profiles:
		if channel.get("tidal",false):
			shoreline.bind_tidal_channel(channel)
			break
	public_root.add_child(TimberPier.build(shoreline.level,port_footprints))
	surf=CoastalSurf.new()
	add_child(surf)
	surf.setup(shoreline.level,shoreline.material,shoreline.outlines,voyage["piers"],port_footprints,terrain.ground)
	for beach in shoreline.apron_meshes():
		terrain.index(beach,terrain.beaches,false,shoreline.level)
		make_surface(beach,public_root)
	for node in public_children:
		node.reparent(public_root)
	for dock in voyage["piers"]:
		var quay_marker:=Label3D.new()
		quay_marker.text=String(dock["name"]).to_upper()+"  ·  H"
		quay_marker.font_size=38
		quay_marker.pixel_size=.012
		quay_marker.layers=CoastalReflection.EXCLUDED_LAYER
		quay_marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		quay_marker.modulate=Color("#f4deb0")
		quay_marker.visibility_range_end=32.0
		var quay:=Vector2(dock["quay"][0],dock["quay"][1])
		quay_marker.position=Vector3(quay.x,ground_at(quay)+2.25,quay.y)
		public_root.add_child(quay_marker)
	for recipe in JSON.parse_string(FileAccess.get_file_as_string("res://world/buildings.json")):
		building_catalog[recipe["id"]]=recipe
	show_instance(state.get("instance",""))
	if state.has("buildings"):apply_buildings(state["buildings"])
	if state.has("farm"):apply_farm(state["farm"])
	if not selected.is_empty() and not state.is_empty():
		player=Player.new()
		add_child(player)
		inventory=state.get("inventory",{})
		gathering=state.get("gather",{})
		apply_naval(state.get("naval",{}))
		player.setup(self,selected,state,session_token)
		apply_combat(state.get("combat",{}))
		apply_gather(gathering)
		apply_peers(state.get("peers",[]))
		var mark:=Label3D.new()
		mark.text="%s · Nv. %d"%[selected.get("name","Viajante"),int(selected.get("level",1))]
		mark.font=GameFonts.ui()
		mark.font_size=32
		mark.pixel_size=.009
		mark.modulate=Color("#d1f9d5")
		mark.layers=CoastalReflection.EXCLUDED_LAYER
		mark.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		mark.position=Vector3(0,2.15,0)
		player.add_child(mark)
		player_marker=mark
		focus=player.position
		setup_pilot_dust()
		setup_air_motes()
		if instance_id=="":
			update_visual_cells(Vector2(focus.x,focus.z),true)
	shoreline.focus(Vector2(focus.x,focus.z))
	camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.near=.08
	add_child(camera)
	camera.make_current()
	sky_dome=palette.sky_dome()
	sky_dome.visible=true
	add_child(sky_dome)
	var sky_follow:=RemoteTransform3D.new()
	sky_follow.update_rotation=false
	sky_follow.update_scale=false
	camera.add_child(sky_follow)
	sky_follow.remote_path=sky_follow.get_path_to(sky_dome)
	coastal_reflection=CoastalReflection.new()
	add_child(coastal_reflection)
	coastal_reflection.setup(shoreline.material,shoreline.level,voyage["piers"])
	street_lamps=StreetLamps.new()
	street_lamps.name="PostesBravamar"
	public_root.add_child(street_lamps)
	street_lamps.setup(StreetLamps.BRAVAMAR_SITES,terrain.feet)
	day_cycle.synchronize(int(state.get("server_time_ms",0)))
	update_daylight(0.0)
	set_camera_mode(camera_mode)
	target_ring=MeshInstance3D.new()
	var ring_mesh:=TorusMesh.new()
	ring_mesh.inner_radius=.62
	ring_mesh.outer_radius=.72
	var ring_mat:=StandardMaterial3D.new()
	ring_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.albedo_color=Color("#f2c56b")
	ring_mesh.material=ring_mat
	target_ring.mesh=ring_mesh
	add_child(target_ring)
	target_ring.hide()
	print("CW_P05_WORLD_READY placements=",instances," npc=",anchors.size()," exits=",layout["exits"].size())

func ground_at(point:Vector2)->float:
	return terrain.feet(point) if instance_id=="" else 0.0

func add_public_surface(mesh:Dictionary)->void:
	authored_surfaces.append(mesh)

func prepare_surfaces()->Array[Rect2]:
	var port_footprints:Array[Rect2]=[]
	terrain.hydro.add_bravamar_coast(shoreline.level)
	authored_surfaces=authored_surfaces.filter(func(m:Dictionary)->bool:
		var id:=String(m["id"])
		return m.get("hydro","") not in ["ocean","sea"] and id!="baixio_riacho" and not id.begins_with("varzea_water_") and not id.begins_with("charco_water_") and not id.begins_with("porto_junco_water_") and not id.begins_with("costa_mares_water_"))
	for mesh in authored_surfaces:
		var id:=String(mesh["id"])
		var ground_mesh:=id=="terrain" or id.ends_with("_floor") or id.begins_with("baixio_floor_norte_")
		mesh["ground"]=ground_mesh
		if ground_mesh:
			if mesh.get("authored_relief",false):
				terrain.index(mesh,terrain.surfaces)
				mesh["raised"]=true
			else:
				mesh["raised"]=terrain.prepare_ground(mesh)
				if not mesh["raised"] and Namaqualand.surface_profile(id)>0:
					terrain.index(mesh,terrain.surfaces)
			mesh["grass"]=not mesh.get("bare_ground",false) and not id.begins_with("rust_") and not id.begins_with("muralha_")
			if mesh["grass"]:terrain.index(mesh,terrain.grass_faces,false,-.25,Color(mesh["color"]))
	for mesh in authored_surfaces:
		var id:=String(mesh["id"])
		var ground_mesh:bool=mesh["ground"]
		var water:bool=mesh.get("water",false) or id=="forest_pond"
		mesh["water"]=water
		var road:=terrain.trails.is_earth_path(id)
		# Dirt is drawn on the actual ground once, using one mask at all joins.
		if road and not water and not ground_mesh:continue
		mesh["road"]=road
		var deck:=id.contains("_deck_") or id.begins_with("baixio_ponte")
		var original_bravo_deck:=id.begins_with("pier_") or id.begins_with("side_plank")
		if id.begins_with("dock_post"):continue
		if deck or id in ["pier_base","pier_side"]:
			var extent:=Rect2(Vector2(mesh["vertices"][0][0],mesh["vertices"][0][2]),Vector2.ZERO)
			for v in mesh["vertices"]:extent=extent.expand(Vector2(v[0],v[2]))
			if deck:mesh["boards"]=1 if extent.size.x>extent.size.y else 2
			else:port_footprints.append(extent)
		if not ground_mesh and not id.begins_with("gable_"):
			if not water and not deck and not original_bravo_deck and not mesh.get("baked_overlay",false):
				terrain.conform(mesh,id.begins_with("farol_vigilia_") or id=="varzea_enseada_trail" or id.begins_with("ancoradouro_nevoa_trail_") or id.begins_with("costa_cortante_trail_") or id.begins_with("escarpa_vento_trail_"))
			if mesh.get("hydro","")!="ocean" and not mesh.get("visual_only",false):
				terrain.index(mesh,terrain.planted if water else terrain.overlays)
		if original_bravo_deck:continue # Keep the authored walk height beneath the new timber mesh.
		if ground_mesh:
			layout["meshes"].append(distant_patch(mesh))
			index_cell_surface(mesh)
		elif mesh.get("stream",false) or road or id.begins_with("baixio_ponte"):
			index_cell_surface(mesh)
		else:
			layout["meshes"].append(mesh)
	for profile in terrain.hydro.profiles:
		if profile["mode"]=="sea":continue
		var water:=terrain.hydro.bake_mesh(profile)
		terrain.index(water,terrain.planted)
		layout["meshes"].append(water)
	# A broad terrain triangle can cover a cell without placing a mesh in it.
	for grass_key:Vector2i in terrain.grass_faces:
		var center:=(Vector2(grass_key)+Vector2.ONE*.5)*OutdoorTerrain.INDEX_METERS
		visual_cell(visual_cell_key(center))
	for reed in terrain.hydro.reeds():
		var point:=Vector2(reed.x,reed.z)
		var cell:=visual_cell(visual_cell_key(point))
		cell["reeds"].append(Vector3(reed.x,terrain.ground(point),reed.z))
		cell["reed_sizes"].append(reed.y)
	authored_surfaces.clear()
	return port_footprints

func add_public_placement(placement:Dictionary)->void:
	if placement["asset"] in ["pine","tree"]:
		terrain.add_crown(Vector2(placement["x"],placement["z"]))
	elif placement["asset"]=="bush":
		var size:=float(placement["scale"])
		terrain.exclude_grass({"x":placement["x"],"z":placement["z"],
			"hx":.49*size,"hz":.41*size,"rot":placement["rotation"]})
	var kind:=String(placement["kind"])
	if kind=="decor" or (kind=="prop" and placement["asset"]!="fence"):
		var key:=visual_cell_key(Vector2(placement["x"],placement["z"]))
		visual_cell(key)["props"].append(placement)
	else:
		layout["placements"].append(placement)

func visual_cell_key(point:Vector2)->Vector2i:
	return Vector2i(floori(point.x/CELL_SIZE),floori(point.y/CELL_SIZE))

func visual_cell(key:Vector2i)->Dictionary:
	if not visual_cells.has(key):
		visual_cells[key]={"surfaces":[],"props":[],"reeds":[],"reed_sizes":[]}
	return visual_cells[key]

func index_cell_surface(surface:Dictionary)->void:
	var vertices:Array=surface["vertices"]
	var groups:Dictionary={}
	for face in surface["faces"]:
		var center:=Vector2.ZERO
		for i in face:
			center+=Vector2(vertices[i][0],vertices[i][2])
		var key:=visual_cell_key(center/3.0)
		if not groups.has(key):
			groups[key]={"id":surface["id"],"color":surface["color"],"variation":surface["variation"],"water":surface.get("water",false),"road":surface.get("road",false),"grass":surface.get("grass",false),"ground":surface.get("ground",false),"exposed_rock":surface.get("exposed_rock",false),"tide_terrace":surface.get("tide_terrace",false),"cast_shadow":surface.get("cast_shadow",false),"masonry":surface.get("masonry",false),"basalt":surface.get("basalt",false),"magma":surface.get("magma",false),"boards":surface.get("boards",0),"vertices":[], "faces":[]}
			visual_cell(key)["surfaces"].append(groups[key])
		var cell:Dictionary=groups[key]
		var offset:int=cell["vertices"].size()
		for i in face:cell["vertices"].append(vertices[i])
		cell["faces"].append([offset,offset+1,offset+2])

func cell_distance_squared(point:Vector2,key:Vector2i)->float:
	var start:=Vector2(key)*CELL_SIZE
	var extent:=Vector2.ONE*CELL_SIZE
	return point.distance_squared_to(point.clamp(start,start+extent))

func finish_cell_asset_requests()->void:
	for path in cell_asset_requests.keys():
		var status:=ResourceLoader.load_threaded_get_status(path)
		if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		if status==ResourceLoader.THREAD_LOAD_LOADED:
			cell_asset_cache[path]=ResourceLoader.load_threaded_get(path)
		cell_asset_requests.erase(path)

func update_visual_cells(point:Vector2,immediate:bool=false)->void:
	RenderingServer.global_shader_parameter_set("meadow_focus",point)
	for key in visual_cell_roots.keys():
		if cell_distance_squared(point,key)<=CELL_KEEP_RADIUS*CELL_KEEP_RADIUS:continue
		var root:Node3D=visual_cell_roots[key]
		root.get_parent().remove_child(root)
		root.queue_free()
		visual_cell_roots.erase(key)
		visual_cell_progress.erase(key)

	var pending:Array[Vector2i]=[]
	var first:=visual_cell_key(point-Vector2.ONE*CELL_LOAD_RADIUS)
	var last:=visual_cell_key(point+Vector2.ONE*CELL_LOAD_RADIUS)
	for x in range(first.x,last.x+1):
		for z in range(first.y,last.y+1):
			var key:=Vector2i(x,z)
			if not visual_cells.has(key) or cell_distance_squared(point,key)>CELL_LOAD_RADIUS*CELL_LOAD_RADIUS:continue
			var cell:Dictionary=visual_cells[key]
			var count:int=cell["surfaces"].size()+cell["props"].size()+4
			if int(visual_cell_progress.get(key,0))<count:pending.append(key)
	var center:=visual_cell_key(point)
	pending.sort_custom(func(a:Vector2i,b:Vector2i)->bool:
		if a==center or b==center:return a==center and b!=center
		return cell_distance_squared(point,a)<cell_distance_squared(point,b))

	var deadline:=Time.get_ticks_usec()+CELL_FRAME_BUDGET_US
	for key in pending:
		if not visual_cell_roots.has(key):
			var root:=Node3D.new()
			root.name="Cell_%d_%d"%[key.x,key.y]
			public_root.add_child(root)
			visual_cell_roots[key]=root
			palette.dress_bank(root,visual_cells[key]["reeds"],visual_cells[key]["reed_sizes"],key)
			namaqualand.scatter(root,terrain,key,CELL_SIZE,inland_region_at,visual_cells[key]["props"],palette)
		var cell:Dictionary=visual_cells[key]
		var surfaces:Array=cell["surfaces"]
		var props:Array=cell["props"]
		var index:int=visual_cell_progress.get(key,0)
		var authored_count:=surfaces.size()+props.size()
		while index<authored_count+4:
			if index>=authored_count:
				var section:=index-authored_count
				var section_center:=(Vector2(key)+Vector2(.25+.5*(section%2),.25+.5*(section>>1)))*CELL_SIZE
				palette.dress_cell(visual_cell_roots[key],terrain,key,CELL_SIZE,section,inland_region_at(section_center.x,section_center.y))
			elif index<surfaces.size():
				make_surface(surfaces[index],visual_cell_roots[key])
			else:
				var placement:Dictionary=props[index-surfaces.size()]
				var path:=placement_asset_path(placement)
				if not immediate and not cell_asset_cache.has(path):
					if cell_asset_requests.has(path):break
					if ResourceLoader.exists(path) and ResourceLoader.load_threaded_request(path,"PackedScene")==OK:
						cell_asset_requests[path]=true
						break
				var prop:=place(placement,visual_cell_roots[key],cell_asset_cache.get(path) as PackedScene)
				if placement["asset"] in ["grass","flowers"]:
					for mesh in prop.find_children("*","MeshInstance3D",true,false):
						mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			index+=1
			visual_cell_progress[key]=index
			if not immediate and Time.get_ticks_usec()>=deadline:
				refresh_grass_shadows(point)
				return
	refresh_grass_shadows(point,immediate or not pending.is_empty())

func refresh_grass_shadows(point:Vector2,force:bool=false)->void:
	if not force and point.distance_squared_to(meadow_focus)<4.0:return
	meadow_focus=point
	for tile in grass_shadow_tiles:
		if is_instance_valid(tile):tile.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grass_shadow_tiles.clear()
	if low_effects:return
	var nearby:Array[MultiMeshInstance3D]=[]
	var first:=visual_cell_key(point-Vector2.ONE*13.0)
	var last:=visual_cell_key(point+Vector2.ONE*13.0)
	for x in range(first.x,last.x+1):
		for z in range(first.y,last.y+1):
			var cell:Node3D=visual_cell_roots.get(Vector2i(x,z))
			if cell==null:continue
			for child in cell.get_children():
				if child is MultiMeshInstance3D and child.name.begins_with("Grama_"):
					var at:=Vector2(child.position.x,child.position.z)
					if at.distance_squared_to(point)<169.0:nearby.append(child)
	nearby.sort_custom(func(a:MultiMeshInstance3D,b:MultiMeshInstance3D)->bool:
		return Vector2(a.position.x,a.position.z).distance_squared_to(point) < Vector2(b.position.x,b.position.z).distance_squared_to(point))
	for tile in nearby.slice(0,2):
		tile.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		grass_shadow_tiles.append(tile)

func setup_pilot_dust()->void:
	pilot_dust=CPUParticles3D.new()
	pilot_dust.layers=CoastalReflection.EXCLUDED_LAYER
	pilot_dust.emitting=false
	pilot_dust.amount=12
	pilot_dust.lifetime=.45
	pilot_dust.gravity=Vector3(0,.4,0)
	pilot_dust.initial_velocity_min=.12
	pilot_dust.initial_velocity_max=.4
	pilot_dust.spread=55
	pilot_dust.direction=Vector3.UP
	var quad:=QuadMesh.new()
	quad.size=Vector2(.16,.16)
	var material:=StandardMaterial3D.new()
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	var fade:=Gradient.new()
	fade.colors=PackedColorArray([Color(.65,.53,.36,.35),Color(.65,.53,.36,0)])
	var texture:=GradientTexture2D.new()
	texture.gradient=fade
	texture.width=32
	texture.height=32
	texture.fill=GradientTexture2D.FILL_RADIAL
	texture.fill_from=Vector2(.5,.5)
	texture.fill_to=Vector2(1,.5)
	material.albedo_texture=texture
	quad.material=material
	pilot_dust.mesh=quad
	pilot_dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pilot_dust.position.y=.08
	player.add_child(pilot_dust)

func setup_air_motes()->void:
	air_motes=CPUParticles3D.new()
	air_motes.layers=CoastalReflection.EXCLUDED_LAYER
	air_motes.emitting=false
	air_motes.amount=15
	air_motes.lifetime=4.2
	air_motes.local_coords=false
	air_motes.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	air_motes.emission_box_extents=Vector3(10,1.3,10)
	air_motes.direction=Vector3(.65,.15,.45)
	air_motes.spread=28.0
	air_motes.gravity=Vector3.ZERO
	air_motes.initial_velocity_min=.33
	air_motes.initial_velocity_max=.83
	air_motes.color=Color(.94,.85,.56,.44)
	var quad:=QuadMesh.new()
	quad.size=Vector2(.062,.062)
	var material:=StandardMaterial3D.new()
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	quad.material=material
	air_motes.mesh=quad
	air_motes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(air_motes)

func set_low_effects(value:bool)->void:
	shoreline.set_low(value)
	low_effects=value
	region_sun.directional_shadow_max_distance=35.0 if value else 85.0
	palette.set_low(value)
	if is_instance_valid(landscape):landscape.set_low(value)
	for cell in visual_cell_roots.values():
		for child in cell.get_children():
			if child is MultiMeshInstance3D:palette.limit_grass(child)
			elif child.has_meta("normal_only"):child.visible=not value
	if meadow_focus.is_finite():refresh_grass_shadows(meadow_focus,true)
	if is_instance_valid(air_motes):
		air_motes.emitting=not value and instance_id==""
		air_motes.visible=not value
	if is_instance_valid(pilot_dust) and value:
		pilot_dust.emitting=false
		pilot_dust.hide()
	elif is_instance_valid(pilot_dust):
		pilot_dust.show()

# Keep the terrain silhouette visible beyond the active cells.
func distant_patch(source:Dictionary)->Dictionary:
	if source.get("raised",false) or source["id"]=="terrain":
		var relief:=source.duplicate()
		var vertices:Array=[]
		for v in source["vertices"]:vertices.append([v[0],v[1]-.09,v[2]])
		relief["vertices"]=vertices
		relief["id"]=String(source["id"])+"_distant"
		relief["distant"]=true
		return relief
	var low:=Vector2(INF,INF)
	var high:=Vector2(-INF,-INF)
	for vertex in source["vertices"]:
		var point:=Vector2(vertex[0],vertex[2])
		low=low.min(point)
		high=high.max(point)
	var y:=-.18
	return {
		"id":String(source["id"])+"_distant",
		"vertices":[[low.x,y,low.y],[high.x,y,low.y],[high.x,y,high.y],[low.x,y,high.y]],
		"faces":[[0,1,2],[0,2,3]],
		"color":source["color"],
		"variation":false,
		"ground":true,
		"grass":source.get("grass",false),
		"distant":true,
	}

func make_surface(data:Dictionary,parent:Node3D=null)->void:
	# The tidal outline still lives in the layout for vegetation and the map.
	if data.get("tidal",false):return
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base:=Color(data["color"])
	var boards:int=data.get("boards",0)
	var raft:=boards>0 and String(data["id"]).contains("_balsa_")
	for face in data["faces"]:
		for idx in face:
			var p:Array=data["vertices"][int(idx)]
			var v:=Vector3(p[0],p[1],p[2])
			var factor:=1.0
			if data["variation"]:factor=.94+.09*sin(v.x*.69+v.z*.37)*cos(v.z*.74)
			var tint:=base
			if data["id"]=="rust_floor":
				tint=base.lerp(Color("#a0a46b"),1.0-smoothstep(rust_offset.x-47.0,rust_offset.x-31.0,v.x))
			elif data["id"]=="rust_trail_0":
				tint=base.lerp(Color("#c0ad80"),1.0-smoothstep(rust_offset.x-47.0,rust_offset.x-31.0,v.x))
			elif data["id"] in ["forest_forest_floor","prado_floor"]:
				var meadow_edge:=1.0-smoothstep(0.0,18.0,absf(v.x+142.5))
				var grove_tint:=Color("#7d914f").lerp(Color("#899453"),.5+.5*sin(v.z*.24))
				tint=base.lerp(grove_tint,meadow_edge)
				if data["id"]=="forest_forest_floor":
					tint=tint.lerp(Color("#79975c"),smoothstep(-64.0,-48.0,v.x))
			elif data.get("road",false) and data["id"].begins_with("forest_"):
				tint=base.lerp(Color("#c5aa7e"),smoothstep(-64.0,-48.0,v.x))
				tint=tint.lerp(Color("#beaa7c"),1.0-smoothstep(0.0,17.0,absf(v.x+142.5)))
			elif data["id"].begins_with("prado_trail") or data["id"]=="prado_connector":
				tint=base.lerp(Color("#beaa7c"),1.0-smoothstep(0.0,17.0,absf(v.x+142.5)))
			if data.get("tide_terrace",false):
				var ledge:=1.0-smoothstep(1.25,6.0,v.y)
				tint=tint.lerp(Color("#ad9d82"),ledge*.78)
			if data.has("water_uv"):
				var uv:Array=data["water_uv"][idx]
				st.set_uv(Vector2(uv[0],uv[1]))
				st.set_uv2(Vector2(uv[2],uv[3]))
			elif raft:
				var beam:=floori(float(idx)/8.0)*8
				var origin:Array=data["vertices"][beam]
				var cap:Array=data["vertices"][beam+1]
				var axis:=Vector2(origin[0],origin[2]).direction_to(Vector2(cap[0],cap[2]))
				var point:=Vector2(v.x-origin[0],v.z-origin[2])
				st.set_uv(Vector2(point.cross(axis)+float(beam)*.217,point.dot(axis)))
			elif boards>0:
				st.set_uv(Vector2(v.x,v.z) if boards==1 else Vector2(v.z,v.x))
			elif data.get("littoral",false):
				tint=tint.lerp(Color("#77674f"),smoothstep(.14,.88,-v.y)*.72)
			elif v.y<-.025:
				tint=tint.lerp(Color("#8b7250"),smoothstep(.015,.55,-v.y)*.85)
			st.set_color(Color(tint.r*factor,tint.g*factor,tint.b*factor,1))
			st.add_vertex(v)
	st.generate_normals()
	st.index()
	var distant:bool=data.get("distant",false)
	var is_water:bool=data.get("water",false)
	var has_ground:bool=data.get("ground",false)
	var nama_profile:=Namaqualand.surface_profile(data["id"]) if has_ground and not distant else 0
	var material:=raft_material if raft else deck_material if boards>0 else palette.ground(distant,
		data.get("road",false),data.get("grass",false),terrain.trails if has_ground or data.get("littoral",false) else null,
		data.get("exposed_rock",false),nama_profile)
	if is_water:material=palette.water(base.darkened(.16),false,distant,data.get("hydro",""),data.get("current",0.0))
	if data.get("magma",false):
		if fissure_material==null:
			fissure_material=ShaderMaterial.new()
			fissure_material.shader=Fissure
		material=fissure_material
	elif data.get("basalt",false):
		if basalt_material==null:
			basalt_material=ShaderMaterial.new()
			basalt_material.shader=Basalt
		material=basalt_material
	elif data.get("masonry",false):
		if masonry_material==null:
			masonry_material=ShaderMaterial.new()
			masonry_material.shader=Masonry
		material=masonry_material
	elif data.get("hydro","")=="river" or (not is_water and boards==0):
		if not material.has_meta("shore_bound"):
			shoreline.bind_coast(material)
			material.set_meta("shore_bound",true)
	var node:=MeshInstance3D.new()
	node.name=data["id"]
	if is_water:node.layers=CoastalReflection.EXCLUDED_LAYER
	var surface:=st.commit()
	surface.surface_set_material(0,material)
	node.mesh=surface
	if boards>0 and not raft:
		node.add_child(TimberPier.deck_edges(data["vertices"],data["faces"],shoreline.level,base))
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if data.get("cast_shadow",false) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(self if parent==null else parent).add_child(node)

func placement_asset_path(p:Dictionary)->String:
	var id:=String(p["asset"])
	var path:="res://world/assets/"+id+".glb"
	if id=="tree":path="res://world/forest_assets/cw_tree_jacaranda.glb"
	if p.get("kind")=="resource" and id=="rock":path="res://world/gather_assets/copper_vein.glb"
	if p.get("region")=="bosque" and ResourceLoader.exists("res://world/forest_assets/"+id+".glb"):path="res://world/forest_assets/"+id+".glb"
	if p.get("region")=="ferrugem" and ResourceLoader.exists("res://world/rust_assets/"+id+".glb"):path="res://world/rust_assets/"+id+".glb"
	var source:=String(p.get("asset_source",""))
	if source in ["namaqualand","namaqualand_rock","namaqualand_debris"]:
		path=Namaqualand.Assets+"cw_nama_"+id+".glb"
	elif source!="":
		path="res://world/"+source+"_assets/"+id+".glb"
	if not ResourceLoader.exists(path):path="res://menu_assets/"+id+".glb"
	return path

func place(p:Dictionary,parent:Node3D=null,scene:PackedScene=null)->Node3D:
	var asset:=String(p["asset"])
	if scene==null and asset not in ["cliff_gull","ridge_harpy","ridge_cat","crown_guardian","crown_vein","watch_sentinel","watch_wraith","watch_fragment","watch_bell","tide_crab","tide_elemental","coral_deposit","coral_colony","storm_tern","storm_golem","storm_quartz","abyss_hound","abyss_sentinel","abyss_ore","storm_warden"]:
		var path:=placement_asset_path(p)
		if ResourceLoader.exists(path):scene=load(path) as PackedScene
		else:push_error("CW_ASSET_MISSING "+path+" (reimporte o projeto)")
	var node:Node3D
	if asset=="storm_warden":
		node=StormWarden.new()
	elif asset in ["abyss_hound","abyss_sentinel"]:
		node=AbyssCreature.new(asset=="abyss_sentinel")
	elif asset=="abyss_ore":
		node=AbyssOre.new()
	elif asset in ["storm_tern","storm_golem"]:
		node=StormCreature.new(asset=="storm_tern")
	elif asset=="storm_quartz":
		node=StormCrystal.new()
	elif asset in ["tide_crab","tide_elemental"]:
		node=TideCreature.new(asset=="tide_elemental")
	elif asset in ["coral_deposit","coral_colony"]:
		node=TideCoral.new(asset)
	elif asset=="watch_bell":
		node=WatchBell.new()
	elif asset in ["watch_sentinel","watch_wraith"]:
		node=WatchCreature.new(asset=="watch_wraith")
	elif asset=="watch_fragment":
		node=WatchStone.new(false)
	elif asset=="crown_guardian":
		node=CrownGuardian.new()
	elif asset=="crown_vein":
		node=CrownVein.new()
	elif asset=="cliff_gull":
		node=CliffGull.new()
	elif asset in ["ridge_harpy","ridge_cat"]:
		node=RidgeCreature.new(asset=="ridge_harpy")
	elif scene==null:
		node=Node3D.new()
	else:
		node=scene.instantiate() as Node3D
	(self if parent==null else parent).add_child(node)
	node.position=Vector3(p["x"],p["y"],p["z"])
	if (parent==null or parent!=residence_root) and p["kind"]!="boat":
		node.position.y+=terrain.ground(Vector2(node.position.x,node.position.z))
	if p.get("asset_source","")=="namaqualand_rock":
		palette.dress_rock(node,p.get("region",""),asset!="namaqualand_stones_01")
	elif p.get("asset_source","")=="namaqualand_debris":
		if asset!="dead_quiver_trunk":
			for piece:MeshInstance3D in node.find_children("*","MeshInstance3D",true,false):
				piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if p.get("normal_only",false):
			node.set_meta("normal_only",true)
			node.visible=not low_effects
	elif asset=="bush":
		palette.dress_tree(node,true)
	elif p.get("asset_source","")=="namaqualand":
		palette.dress_tree(node,true,asset=="quiver_tree_02")
	elif asset in ["tree","pine"]:
		palette.dress_tree(node)
	elif p["kind"] in ["prop","building","landmark","fence","boat","decoration","decor"] or asset.begins_with("house"):
		palette.dress_timber(node,shoreline.level,asset in ["bench","fence","cart"])
	node.rotation_degrees.y=p["rotation"]
	node.scale=Vector3.ONE*float(p["scale"])
	if p.has("scale_xyz"):
		var scales:Array=p["scale_xyz"]
		node.scale=Vector3(scales[0],scales[1],scales[2])
	if parent==null:instances+=1
	if p["kind"]=="npc":
		for item in node.find_children("*","AnimationPlayer",true,false):
			var ap:=item as AnimationPlayer
			for clip in ap.get_animation_list():
				if String(clip).to_lower().ends_with("idle"):
					ap.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
					ap.play(clip)
					break
	return node

func add_marker(text:String,pos:Vector3,color:Color,font:int,narrative:bool=false)->void:
	var m:=Label3D.new()
	m.layers=CoastalReflection.EXCLUDED_LAYER
	m.text=text
	m.font=GameFonts.narrative() if narrative else GameFonts.ui()
	m.font_size=font
	m.pixel_size=.012
	m.modulate=color
	m.outline_size=6
	m.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	m.no_depth_test=false
	m.position=pos
	add_child(m)
	markers.append(m)

func release_mouse()->void:
	if look_drag:
		look_drag=false
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
func set_camera_mode(mode:int)->void:
	camera_mode=clampi(mode,0,2)
	release_mouse()
	pitch=0.0 if camera_mode==2 else 15.0
	if is_instance_valid(player):
		focus=player.position
		player.visual.visible=camera_mode!=2
		player.cancel_destination()
		if is_instance_valid(player_marker):player_marker.visible=camera_mode!=2
	if is_instance_valid(camera):update_camera()
	camera_mode_changed.emit(camera_mode)
func recenter_camera()->void:
	azimuth=25
	zoom=20
	third_distance=5.5
	pitch=0.0 if camera_mode==2 else 15.0
	update_camera()
func update_camera()->void:
	if not is_instance_valid(camera):return
	var r:=deg_to_rad(azimuth)
	var back:=Vector3(sin(r),0,cos(r))
	if camera_mode==0:
		camera.projection=Camera3D.PROJECTION_ORTHOGONAL
		camera.position=focus+back*23+Vector3(0,28,0)
		camera.look_at(focus)
		camera.size=zoom
		return
	camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	camera.fov=75 if camera_mode==2 else 65
	var angle:=deg_to_rad(pitch)
	var forward:=-back*cos(angle)+Vector3.DOWN*sin(angle)
	if camera_mode==2:
		var eye:=player.position+Vector3(0,1.55,0) if is_instance_valid(player) else focus+Vector3(0,1.55,0)
		camera.position=eye
		camera.look_at(eye+forward)
		return
	var pivot:=focus+Vector3(0,1.35,0)
	var desired_position:=pivot-forward*third_distance
	# Cast only against the existing solid world colliders, not the avatar.
	var query:=PhysicsRayQueryParameters3D.create(pivot,desired_position,1)
	var hit:=get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var distance:=maxf(.15,pivot.distance_to(hit["position"])-.25)
		desired_position=pivot-forward*distance
	desired_position.y=maxf(desired_position.y,ground_at(Vector2(desired_position.x,desired_position.z))+.22)
	camera.position=desired_position
	camera.look_at(pivot)
func set_focus(pos:Vector3,size_:float)->void:
	focus=pos
	zoom=size_
	update_camera()
func update_outdoor_wind(delta:float)->void:
	outdoor_wind.update(delta,day_cycle.visual_time(),day_cycle.preview_rate)
	var active_trails=terrain.trails if instance_id=="" else landscape.trails
	active_trails.advance(delta)
	if outdoor_wind.sampling_time<OutdoorWind.SAMPLE_SECONDS:return
	outdoor_wind.sampling_time=fmod(outdoor_wind.sampling_time,OutdoorWind.SAMPLE_SECONDS)
	var previous:=outdoor_wind.last_positions
	outdoor_wind.last_positions={}
	if is_instance_valid(player) and enabled and player.boat_id=="" and not player.dead:
		var point:=Vector2(player.position.x,player.position.z)
		outdoor_wind.last_positions[""]=previous.get("",point)
		outdoor_wind.sample("",point)
		active_trails.step(point)
		var nearby:Array[String]=[]
		for id in peer_nodes:
			var peer=peer_nodes[id]
			if peer.dead or peer.seat>=0 or peer.position.distance_squared_to(player.position)>100.0:continue
			nearby.append(id)
		nearby.sort_custom(func(a:String,b:String)->bool:
			return peer_nodes[a].position.distance_squared_to(player.position)<peer_nodes[b].position.distance_squared_to(player.position))
		for id in nearby.slice(0,1 if low_effects else 2):
			var pos:Vector3=peer_nodes[id].position
			var at:=Vector2(pos.x,pos.z)
			outdoor_wind.last_positions[id]=previous.get(id,at)
			outdoor_wind.sample(id,at)
	else:
		active_trails.clear_track()
	outdoor_wind.upload(palette.grass_material)
	active_trails.upload(palette.ground_materials if instance_id=="" else landscape.materials)

func update_daylight(delta:float)->void:
	var profile:=WorldBiomes.profile("bravamar" if instance_id!="" else map_id)
	var light_target:Color=profile[0]
	var ambient_target:Color=profile[1]
	var visibility:Vector2=profile[2]
	var blend:=1.0-exp(-delta*.84)
	var has_nama:=instance_id!="" or Namaqualand.Profiles.has(map_id)
	nama_horizon_strength=lerpf(nama_horizon_strength,1.0 if has_nama else 0.0,blend)
	nama_dry_light=lerpf(nama_dry_light,1.0 if map_id in ["encosta","muralha"] else 0.0,blend)
	region_light_tint=region_light_tint.lerp(light_target,blend)
	region_ambient_tint=region_ambient_tint.lerp(ambient_target,blend)
	if instance_id!="":
		region_env.fog_depth_begin=48. if camera_mode==0 else 28.
		region_env.fog_depth_end=83. if camera_mode==0 else 66.
		RenderingServer.global_shader_parameter_set("terrain_air_range",Vector2(region_env.fog_depth_begin,region_env.fog_depth_end))
	else:
		region_env.fog_depth_begin=lerpf(region_env.fog_depth_begin,visibility.x,blend)
		region_env.fog_depth_end=lerpf(region_env.fog_depth_end,visibility.y,blend)
		RenderingServer.global_shader_parameter_set("terrain_air_range",
			Vector2(region_env.fog_depth_begin,region_env.fog_depth_end))
	city_night_grade=lerpf(city_night_grade,1.0 if map_id=="bravamar" or instance_id!="" else 0.0,blend)
	day_cycle.illuminate(region_sun,region_env,outdoor_wind.cloud_shift,region_light_tint,
		region_ambient_tint,false,low_effects,nama_dry_light,city_night_grade)
	var viewer:=player.position if is_instance_valid(player) else camera.position
	var at:=Vector2(viewer.x,viewer.z)
	if instance_id=="":street_lamps.update(day_cycle.sun_direction.y,at,low_effects)
	else:landscape.illuminate(day_cycle.sun_direction.y,at,low_effects)
	var sky_sample:=Namaqualand.DawnLight if day_cycle.sun_direction.x>=0 else Namaqualand.SunsetLight
	RenderingServer.global_shader_parameter_set("sky_nama_horizon",
		Vector4(sky_sample.x,sky_sample.y,sky_sample.z,nama_horizon_strength))

func _process(delta:float)->void:
	if not is_instance_valid(camera):return
	day_cycle.advance(delta)
	update_outdoor_wind(delta)
	update_daylight(delta)
	var listener:=player.position if is_instance_valid(player) else camera.position
	surf.update_surf(delta,listener,instance_id=="",is_instance_valid(coastal_boat),outdoor_wind.wind,low_effects)
	if is_instance_valid(coastal_boat):coastal_boat.sea_phase=surf.phase
	coastal_reflection.update_reflection(camera,delta,instance_id=="" and not low_effects)
	finish_cell_asset_requests()
	if is_instance_valid(air_motes) and is_instance_valid(player):
		air_motes.position=player.position+Vector3(0,1.0,0)
		var breeze:=outdoor_wind.wind
		air_motes.direction=Vector3(breeze.x,.10,breeze.y).normalized()
		air_motes.initial_velocity_min=breeze.length()*.42
		air_motes.initial_velocity_max=breeze.length()*1.25
		air_motes.emitting=not low_effects and enabled and map_id not in ["bravamar","vigilia_alta","porto_junco","forjaponte"]
	if is_instance_valid(pilot_dust):
		var foot:=Vector2(player.position.x,player.position.z)
		pilot_dust.emitting=instance_id=="" and not low_effects and enabled and not player.dead and player.boat_id=="" \
			and player.velocity.length_squared()>4.0 and (map_id=="baixio" or terrain.trails.coverage(foot)>.58)
	if instance_id!="":
		if is_instance_valid(player):
			RenderingServer.global_shader_parameter_set("meadow_focus",Vector2(player.position.x,player.position.z))
			focus=focus.lerp(player.position,minf(delta*9,1))
			update_camera()
		return
	if is_instance_valid(player):
		shoreline.focus(Vector2(player.position.x,player.position.z))
		update_visual_cells(Vector2(player.position.x,player.position.z))
	if animate:
		elapsed+=delta
		for i in range(boats.size()):
			var mooring:=Vector2(boats[i].position.x,boats[i].position.z)
			boats[i].position.y=shoreline.level+.12+sin(mooring.dot(CoastalSurf.WAVE_VECTOR)+surf.phase)*.055
			boats[i].rotation.z=sin(elapsed*.7+i)*.025
	if not enabled:return
	label_clock+=delta
	var refresh_labels:=label_clock>=.20
	if refresh_labels:label_clock=0.0
	if is_instance_valid(player):
		if refresh_labels:
			for marker in markers:
				marker.visible=labels_enabled and marker.position.distance_to(player.position)<34
			for id in npc_markers:
				npc_markers[id].visible=labels_enabled and npc_markers[id].position.distance_to(player.position)<22
	for id in peer_nodes:
		peer_nodes[id].set_labels(labels_enabled and (not is_instance_valid(player) or peer_nodes[id].position.distance_to(player.position)<27))
	for id in mob_states:
		var node:Node3D=mob_nodes[id]
		if is_instance_valid(node):
			var m:Dictionary=mob_states[id]
			node.position.x=lerpf(node.position.x,float(m["x"]),minf(delta*12,1))
			node.position.z=lerpf(node.position.z,float(m["z"]),minf(delta*12,1))
			node.position.y=ground_at(Vector2(node.position.x,node.position.z))
			mob_markers[id].position=node.position+Vector3(0,mob_head_height(m["species"]),0)
			if m["hp"]<=0:
				mob_markers[id].hide()
				if Time.get_ticks_msec()>int(mob_anim_until.get(id,0)):node.hide()
			elif m["hp"]>0:
				mob_markers[id].visible=labels_enabled and (id==selected_mob or (is_instance_valid(player) and node.position.distance_to(player.position)<20))
				if Time.get_ticks_msec()>int(mob_anim_until.get(id,0)):mob_clip(node,m["species"],"idle" if m["state"] in ["attack","hit"] else m["state"])
	if is_instance_valid(target_ring):
		var chosen:Node3D=combat_target_node(selected_mob)
		target_ring.visible=is_instance_valid(chosen)
		if target_ring.visible:
			target_ring.position=chosen.position+Vector3(0,.08,0)
	if is_instance_valid(player):
		if refresh_labels:
			for id in resource_states:
				var n:Node3D=resource_nodes[id]
				resource_markers[id].visible=labels_enabled and player.position.distance_to(n.position)<15
		focus=focus.lerp(player.position,minf(delta*9,1))
		update_camera()
func ground_point_at_screen(screen:Vector2)->Variant:
	var ray:=camera.project_ray_origin(screen)
	var dir:=camera.project_ray_normal(screen)
	if dir.y>=-.001:return null
	var lo:=maxf(0.0,(ray.y-6.0)/-dir.y)
	var hi:=(ray.y+11.5)/-dir.y
	if hi<=0.0:return null
	for i in range(13):
		var distance:=(lo+hi)*.5
		var at:=ray+dir*distance
		if at.y>ground_at(Vector2(at.x,at.z)):lo=distance
		else:hi=distance
	var point:=ray+dir*((lo+hi)*.5)
	return Vector2(point.x,point.z)

func _input(event:InputEvent)->void:
	if not enabled or map_open or (dialog_open and not build_mode):return
	if build_mode and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:return
	if build_mode and event is InputEventKey:return
	if event is InputEventMouseMotion and look_drag:
		azimuth-=event.relative.x*.18
		if camera_mode!=0:pitch=clampf(pitch+event.relative.y*.16,-65.0,65.0)
		update_camera()
		return
	if event is InputEventMouseButton:
		if event.pressed and get_parent().has_method("is_hud_point") and get_parent().is_hud_point(event.position):return
		if event.button_index==MOUSE_BUTTON_RIGHT:
			if event.pressed:
				look_drag=true
				Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
			else:release_mouse()
			return
		if not event.pressed:return
		if event.button_index==MOUSE_BUTTON_LEFT and is_instance_valid(player):
			var id:=mob_at_screen(event.position)
			if id!="":
				select_mob(id)
				get_viewport().set_input_as_handled()
				return
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:
			if camera_mode==0:zoom=maxf(12,zoom-2)
			elif camera_mode==1:third_distance=maxf(2.5,third_distance-.5)
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
			if camera_mode==0:zoom=minf(35,zoom+2)
			elif camera_mode==1:third_distance=minf(10,third_distance+.5)
		elif event.button_index==MOUSE_BUTTON_LEFT and camera_mode==0 and is_instance_valid(player):
			var dest:Variant=ground_point_at_screen(event.position)
			if dest is Vector2:player.walk_to(dest)
		update_camera()
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_G or event.keycode==KEY_T:
			gather_requested.emit(event.keycode==KEY_G)
			get_viewport().set_input_as_handled()
		elif event.keycode==KEY_TAB:
			select_nearest()
			get_viewport().set_input_as_handled()
		elif event.keycode==KEY_F5:
			set_camera_mode((camera_mode+1)%3)
			get_viewport().set_input_as_handled()
		elif event.keycode==KEY_Q:azimuth-=15
		elif event.keycode==KEY_E:
			var id:=nearest_npc()
			if id!="":
				npc_requested.emit(id)
				get_viewport().set_input_as_handled()
			else:azimuth+=15
		update_camera()
func _exit_tree()->void:
	for path in cell_asset_requests:
		ResourceLoader.load_threaded_get(path)
	cell_asset_requests.clear()
	release_mouse()
func toggle_markers()->void:
	labels_enabled=not labels_enabled
	for m in markers:m.visible=labels_enabled


func nearest_npc()->String:
	if not is_instance_valid(player) or instance_id!="":return ""
	var closest:=""
	var distance:=2.8
	for id in npc_catalog:
		var npc:Dictionary=npc_catalog[id]
		if npc.get("region","bravamar")!=map_id:continue
		var d:float=player.authority.distance_to(Vector2(npc["x"],npc["z"]))
		if d<=distance:
			distance=d
			closest=id
	return closest

func set_quest_targets(targets:Array)->void:
	for id in npc_markers:
		var npc:Dictionary=npc_catalog[id]
		var mark:Label3D=npc_markers[id]
		mark.text=("! " if id in targets else "")+npc["name"]+" · "+npc["role"]
		mark.modulate=Color("#ffdb80") if id in targets else Color(npc["color"])

func register_mob_visual(placement:Dictionary,node:Node3D)->void:
	var id:String=placement["id"]
	mob_nodes[id]=node
	add_marker(String(placement["label"])+" · Nv. "+str(int(placement["level"])),
		node.position+Vector3(0,mob_head_height(placement["asset"]),0),Color("#e5c9a2"),25)
	mob_markers[id]=markers.pop_back()
	if is_instance_valid(public_root):
		mob_markers[id].reparent(public_root)
	node.hide()
	node.process_mode=Node.PROCESS_MODE_DISABLED
	mob_markers[id].hide()
	for item in node.find_children("*","AnimationPlayer",true,false):
		var animator:=item as AnimationPlayer
		for clip in animator.get_animation_list():
			if String(clip).to_lower().contains("idle") or String(clip).to_lower()=="flying":
				animator.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
				animator.play(clip)
				break

func spawn_habitat_visual(state:Dictionary)->bool:
	var template:Dictionary=mob_templates.get(state["species"],{})
	if template.is_empty() or not String(state["id"]).begins_with("e06_"):
		return false
	var placement:=template.duplicate()
	placement["id"]=state["id"]
	placement["label"]=state["name"]
	placement["level"]=state["level"]
	placement["x"]=state["x"]
	placement["z"]=state["z"]
	register_mob_visual(placement,place(placement,public_root))
	return true

func apply_combat(data:Dictionary)->void:
	if data.is_empty():return
	combat=data
	var nearby:Array=data.get("mobs",[])
	if data.get("mobs_complete",false):
		var seen:Dictionary={}
		for m in nearby:seen[m["id"]]=true
		for id in mob_states.keys():
			if seen.has(id):continue
			mob_states.erase(id)
			mob_events.erase(id)
			mob_anim_until.erase(id)
			mob_nodes[id].hide()
			mob_nodes[id].process_mode=Node.PROCESS_MODE_DISABLED
			mob_markers[id].hide()
			if id==selected_mob:
				selected_mob=""
				if is_instance_valid(player):player.cancel_auto_attack()
	for m in nearby:
		var id:String=m["id"]
		if not mob_nodes.has(id) and not spawn_habitat_visual(m):continue
		var node:Node3D=mob_nodes[id]
		var mark:Label3D=mob_markers[id]
		var old:Dictionary=mob_states.get(id,{})
		var was_dead:bool=not old.is_empty() and int(old.get("hp",1))<=0
		var dead:bool=int(m["hp"])<=0
		node.process_mode=Node.PROCESS_MODE_INHERIT
		if not dead:
			node.show()
			if was_dead or old.is_empty():
				node.rotation.x=0
				mark.show()
				node.position.x=m["x"]
				node.position.z=m["z"]
				node.position.y=ground_at(Vector2(node.position.x,node.position.z))
		if old.is_empty() or int(m["event"])!=int(mob_events.get(id,-1)):
			mob_events[id]=m["event"]
			var action:String=m["state"]
			if not old.is_empty() and action in ["hit","attack","dead"]:
				mob_anim_until[id]=Time.get_ticks_msec()+850
				mob_clip(node,m["species"],action)
				if action in ["hit","dead"] and int(m["hit"])>0:
					float_damage(node.position,int(m["hit"]))
					if action=="dead" and m["species"]=="pig":
						create_tween().tween_property(node,"rotation:x",PI*.5,.55)
				if action=="attack":
					node.rotation.y=mob_heading(m)
		if node is StormWarden and m["state"]=="charge":
			if String(old.get("state",""))!="charge":
				var warden:=node as StormWarden
				warden.position=Vector3(float(m["x"]),ground_at(Vector2(m["x"],m["z"])),float(m["z"]))
				mob_clip(node,m["species"],"charge")
				warden.show_charge(ground_at)
			if int(m["event"])!=int(old.get("event",-1)) and int(m["hit"])>0:
				float_damage(node.position,int(m["hit"]))
		if not dead and m["state"] in ["patrol","chase","return","attack","idle","charge"]:
			node.rotation.y=mob_heading(m)
		mob_states[id]=m
		mark.text=("%s%s · Nv. %d\n%d/%d" % ["▶ " if id==selected_mob else "",m["name"],int(m["level"]),int(m["hp"]),int(m["max_hp"])])
		mark.modulate=Color("#ffd76e") if id==selected_mob else Color("#e5c9a2")
		if dead and old.is_empty():node.hide();mark.hide()
		if id==selected_mob and dead:
			selected_mob=""
			if is_instance_valid(player):player.cancel_auto_attack()
	if is_instance_valid(player):player.apply_combat(data)

func mob_clip(node:Node3D,species:String,action:String)->void:
	var once:bool=action in ["attack","hit","dead"]
	if not once and node.get_meta("cw_motion","")==action:return
	node.set_meta("cw_motion",action)
	if node is CliffGull or node is RidgeCreature or node is CrownGuardian or node is WatchCreature or node is TideCreature or node is StormCreature or node is AbyssCreature or node is StormWarden:
		node.play_motion(action)
		return
	var clips:Dictionary={
		"slime":{"idle":"Slime_Idle","chase":"Slime_Walk","return":"Slime_Walk","attack":"Slime_Attack","hit":"Slime_Idle","dead":"Slime_Death"},
		"deer":{"idle":"Idle","chase":"Walk","return":"Walk","attack":"Bite_InPlace","hit":"HitRecieve","dead":"Death"},
		"bee":{"idle":"Flying","chase":"Flying","return":"Flying","attack":"Bite_Front","hit":"Flying","dead":"Death"},
		"pig":{"idle":"Idle","chase":"Jump","return":"Jump","attack":"Jump","hit":"Idle","dead":"Idle"},
		"cave_bat":{"idle":"Flying","chase":"Flying","return":"Flying","attack":"Bite_Front","hit":"Flying","dead":"Death"},
		"rust_raider":{"idle":"Idle","chase":"Walk","return":"Walk","attack":"Bite_InPlace","hit":"HitRecieve","dead":"Death"},
		"rock_crab":{"idle":"Idle","chase":"Walk","return":"Walk","attack":"Bite_InPlace","hit":"HitRecieve","dead":"Death"},
		"stone_cyclops":{"idle":"Idle","chase":"Walk","return":"Walk","attack":"Bite_Front","hit":"HitRecieve","dead":"Death"}}
	var clip:String=clips[species].get("chase" if action=="patrol" else action,clips[species]["idle"])
	if not node.has_meta("cw_animations"):node.set_meta("cw_animations",node.find_children("*","AnimationPlayer",true,false))
	for a in node.get_meta("cw_animations"):
		var ap:=a as AnimationPlayer
		if ap.has_animation(clip):
			ap.get_animation(clip).loop_mode=Animation.LOOP_NONE if once else Animation.LOOP_LINEAR
			if ap.current_animation!=clip or (once and not ap.is_playing()):ap.play(clip,.1)

func combat_targets()->Dictionary:
	if instance_id!="":return {}
	if map_id!="bravamar":
		if is_instance_valid(player) and player.zone=="pvp":
			var targets:=mob_states.duplicate()
			targets.merge(pvp_targets)
			return targets
		return mob_states
	if is_instance_valid(player) and player.zone=="arena":return pvp_targets
	return {}

func combat_target_node(id:String)->Node3D:
	if id.begins_with("player:"):
		if not pvp_targets.has(id):return null
		return peer_nodes.get(id.trim_prefix("player:"))
	return mob_nodes.get(id)

func select_mob(id:String)->void:
	var targets:=combat_targets()
	if targets.has(id) and int(targets[id].get("hp",0))>0:
		if selected_mob!=id and is_instance_valid(player):player.cancel_auto_attack()
		selected_mob=id
		target_changed.emit()

func select_nearest()->void:
	var nearest:=""
	var best:=14.0
	var targets:=combat_targets()
	for id in targets:
		var m:Dictionary=targets[id]
		if int(m["hp"])<=0 or region_at(float(m["x"]),float(m["z"]))!=map_id:continue
		var d:float=player.authority.distance_to(Vector2(m["x"],m["z"]))
		if d<best:best=d;nearest=id
	if selected_mob!=nearest and is_instance_valid(player):player.cancel_auto_attack()
	selected_mob=nearest
	target_changed.emit()

func mob_at_screen(point:Vector2)->String:
	var best:=40.0
	var result:=""
	var targets:=combat_targets()
	for id in targets:
		var m:Dictionary=targets[id]
		if int(m["hp"])<=0 or region_at(float(m["x"]),float(m["z"]))!=map_id:continue
		if player.authority.distance_to(Vector2(m["x"],m["z"]))>14:continue
		var node:=combat_target_node(id)
		if not is_instance_valid(node):continue
		var p:=node.position+Vector3(0,.85 if id.begins_with("player:") else .65,0)
		if camera.is_position_behind(p):continue
		var d:=camera.unproject_position(p).distance_to(point)
		if d<best:best=d;result=id
	return result


func float_damage(pos:Vector3,amount:int)->void:
	var label:=Label3D.new()
	label.text=str(amount)
	label.font=GameFonts.ui()
	label.font_size=42
	label.pixel_size=.009
	label.modulate=Color("#ffd6a0")
	label.outline_size=7
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test=true
	label.position=pos+Vector3(0,1.7,0)
	add_child(label)
	var tween:=create_tween().set_parallel(true)
	tween.tween_property(label,"position:y",label.position.y+.8,.75)
	tween.tween_property(label,"modulate:a",0.0,.75)
	tween.chain().tween_callback(label.queue_free)

func mob_head_height(species:String)->float:
	match species:
		"storm_warden":return 2.78
		"ridge_harpy","crown_guardian","abyss_sentinel":return 2.85
		"watch_sentinel","watch_wraith","tide_elemental","storm_tern","storm_golem":return 2.2
	return 1.6

func mob_heading(m:Dictionary)->float:
	return float(m.get("heading",0.0))-(PI/2.0 if m["species"]=="slime" else 0.0)


func apply_gather(data:Dictionary)->void:
	if data.is_empty():return
	gathering=data
	var nearby:Array=data.get("nodes",[])
	if data.get("nodes_complete",false):
		var seen:Dictionary={}
		for r in nearby:seen[r["id"]]=true
		for id in resource_states.keys():
			if seen.has(id):continue
			resource_states.erase(id)
			resource_nodes[id].hide()
			resource_markers[id].hide()
			if resource_depleted.has(id):resource_depleted[id].hide()
	for r in nearby:
		var id:String=r["id"]
		if not resource_nodes.has(id):continue
		resource_states[id]=r
		var depleted:bool=int(r["charges"])==0
		resource_nodes[id].visible=not depleted
		if resource_depleted.has(id):resource_depleted[id].visible=depleted
		var mark:Label3D=resource_markers[id]
		mark.text="%s · %d/%d"%[r["name"],r["charges"],r["capacity"]]
		mark.modulate=Color("#c3e6a2")
		if depleted:
			mark.text="%s · %ds"%[r["name"],ceili(float(r["remaining_ms"])/1000.0)]
			mark.modulate=Color("#aaa99b")
		elif r.get("reserved",false):
			mark.text+=" · ocupado"
			mark.modulate=Color("#e8b5a0")

func nearest_resource()->String:
	if map_id in ["bravamar","residence"] or not is_instance_valid(player):return ""
	var result:=""
	var best:=2.8
	for id in resource_states:
		var r:Dictionary=resource_states[id]
		if region_at(float(r["x"]),float(r["z"]))!=map_id:continue
		var d:float=player.authority.distance_to(Vector2(r["x"],r["z"]))
		if d<=best:best=d;result=id
	return result


func within_region_bounds(bounds:Array,x:float,z:float)->bool:
	return x>=float(bounds[0]) and x<float(bounds[1]) and z>=float(bounds[2]) and z<=float(bounds[3])

func region_at(x:float,z:float)->String:
	var inland:=inland_region_at(x,z)
	var point:=Vector2(x,z)
	if is_instance_valid(player) and player.has_method("walkable_in_region") and not player.geo.is_empty():
		var shore:=shore_access.area(point)
		if shore!="" and not player.walkable_in_region(point,inland) and player.walkable_in_region(point,shore,true):
			return shore
	return inland

func inland_region_at(x:float,z:float)->String:
	for district in region_geometry.get("districts",[]):
		if within_region_bounds(district["bounds"],x,z):return district["id"]
		for bounds in district.get("extensions",[]):
			if within_region_bounds(bounds,x,z):return district["id"]
	for region in coastal_regions:
		if within_region_bounds(region["bounds"],x,z) and Geometry2D.is_point_in_polygon(Vector2(x,z),region["outline"]):
			return region["id"]
	if x<float(region_geometry["prado_boundary_x"]):return "prado"
	if x<float(region_geometry["boundary_x"]):return "bosque"
	if x>=float(region_geometry["rust_boundary_x"]):return "ferrugem"
	return "bravamar"


func apply_naval(data:Dictionary)->void:
	naval=data
	var boat:Dictionary=data.get("boat",{})
	if boat.is_empty() or instance_id!="":
		if is_instance_valid(coastal_boat):coastal_boat.queue_free()
		coastal_boat=null
		return
	if not is_instance_valid(coastal_boat):
		coastal_boat=CoastalBoat.new()
		public_root.add_child(coastal_boat)
		coastal_boat.setup(palette.low,shoreline.level)
	coastal_boat.apply(boat)

func crew_seat(index:int,fallback:Vector3)->Vector3:
	return coastal_boat.seat(index) if is_instance_valid(coastal_boat) else fallback

func apply_peers(peers:Array)->void:
	pvp_targets.clear()
	var seen:Dictionary={}
	for data in peers:
		if not data is Dictionary:continue
		var id:String=data.get("character_id","")
		if id=="" or id==selected.get("id"):continue
		seen[id]=true
		if data.get("pvp",false) and not data.get("dead",false):
			pvp_targets["player:"+id]=data
		if not peer_nodes.has(id):
			var remote:=RemoteAvatar.new()
			remote.ground_height=ground_at
			remote.seat_position=crew_seat
			add_child(remote)
			remote.setup(data)
			peer_nodes[id]=remote
		else:
			peer_nodes[id].apply(data)
		peer_nodes[id].set_labels(labels_enabled)
	for id in peer_nodes.keys():
		if not seen.has(id):
			peer_nodes[id].queue_free()
			peer_nodes.erase(id)
	if selected_mob.begins_with("player:") and not combat_targets().has(selected_mob):
		selected_mob=""
		player.cancel_auto_attack()
		target_changed.emit()


func show_instance(id:String)->void:
	if id!=instance_id:
		clear_build_preview()
		show_building_selection(0)
		apply_buildings([])
		apply_farm([])
		for peer in peer_nodes.values():peer.queue_free()
		peer_nodes.clear()
	instance_id=id
	day_cycle.elapsed=Daylight.LIGHT_INTERVAL
	region_env.fog_enabled=true
	RenderingServer.global_shader_parameter_set("terrain_air_range",Vector2(48,105))
	terrain.trails.clear_track()
	if is_instance_valid(landscape):landscape.trails.clear_track()
	if id!="" and not is_instance_valid(residence_root):build_residence()
	if is_instance_valid(public_root):
		public_root.visible=id==""
		public_root.process_mode=Node.PROCESS_MODE_INHERIT if id=="" else Node.PROCESS_MODE_DISABLED
	if is_instance_valid(residence_root):
		residence_root.visible=id!=""
		residence_root.process_mode=Node.PROCESS_MODE_INHERIT if id!="" else Node.PROCESS_MODE_DISABLED
	if id!="":
		selected_mob=""
		if is_instance_valid(target_ring):target_ring.hide()

func plot_plane(parent:Node3D,size_:Vector2,pos:Vector3,color:Color)->void:
	var n:=MeshInstance3D.new()
	var mesh:=PlaneMesh.new()
	mesh.size=size_
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=color
	mat.roughness=1.0
	mesh.material=mat
	n.mesh=mesh
	n.position=pos
	parent.add_child(n)

func build_residence()->void:
	residence_root=Node3D.new()
	residence_root.name="PrivateResidence"
	residence_root.position=Vector3(1000,0,0)
	add_child(residence_root)
	building_root=Node3D.new()
	building_root.name="Structures"
	residence_root.add_child(building_root)
	farm_root=Node3D.new()
	farm_root.name="FarmContents"
	residence_root.add_child(farm_root)
	landscape=Landscape.new()
	residence_root.add_child(landscape)
	landscape.setup(palette)

func building_half(b:Dictionary)->Vector2:
	var r:Dictionary=building_catalog.get(b.get("recipe",""),{})
	var half:=Vector2(float(r.get("width",1)),float(r.get("depth",1)))*.5
	return Vector2(half.y,half.x) if int(b.get("rotation",0))%180==90 else half

func residence_walkable(p:Vector2)->bool:
	var local:=p-Vector2(1000,0)
	if absf(local.x)>15.65 or absf(local.y)>15.65:return false
	for b in buildings:
		if building_connection(b)=="floor":continue
		var half:=building_half(b)+Vector2(.35,.35)
		var d:=local-Vector2(b["x"],b["z"])
		if absf(d.x)<half.x and absf(d.y)<half.y:return false
	return true

func valid_build_preview(b:Dictionary)->bool:
	var h:=building_half(b)
	var p:=Vector2(b["x"],b["z"])
	if absf(p.x)+h.x>15 or absf(p.y)+h.y>15:return false
	var connection:=building_connection(b)
	if connection!="floor" and absf(p.x)<h.x+2.5 and p.y+h.y>8:return false
	for other in buildings:
		if int(b.get("id",0))>0 and int(other["id"])==int(b["id"]):continue
		var other_connection:=building_connection(other)
		if (connection=="floor")!=(other_connection=="floor"):continue
		var d:=p-Vector2(other["x"],other["z"])
		var margin:=0.0 if connection!="" and connection==other_connection else .2
		var extent:=h+building_half(other)+Vector2(margin,margin)
		if absf(d.x)<extent.x and absf(d.y)<extent.y:return false
	if connection=="floor":return true
	if is_instance_valid(player):
		var d:Vector2=p-(player.authority-Vector2(1000,0))
		if absf(d.x)<h.x+.45 and absf(d.y)<h.y+.45:return false
	for peer in peer_nodes.values():
		var d:=p-Vector2(peer.position.x-1000,peer.position.z)
		if absf(d.x)<h.x+.45 and absf(d.y)<h.y+.45:return false
	return true

func apply_buildings(value:Array)->void:
	if buildings==value:return
	buildings=value.duplicate(true)
	if not is_instance_valid(building_root):return
	for child in building_root.get_children():
		building_root.remove_child(child)
		child.queue_free()
	landscape.fires.clear()
	var footprints:Array[Rect2]=[]
	for b in buildings:
		if building_catalog.has(b.get("recipe","")):
			make_building(building_root,b,false)
			if b.recipe=="bonfire":landscape.fires.append(Vector3(b.x,.85,b.z))
			var half:=building_half(b)
			footprints.append(Rect2(Vector2(b.x,b.z)-half,half*2.).grow(.24))
	landscape.replant(footprints)
	show_building_selection(selected_building_id)
	farm_signature=""
	apply_farm(farm)

func make_building(parent:Node3D,b:Dictionary,ghost:bool)->Node3D:
	var r:Dictionary=building_catalog[b["recipe"]]
	var wrapper:=Node3D.new()
	parent.add_child(wrapper)
	wrapper.position=Vector3(b["x"],0,b["z"])
	wrapper.set_meta("building_id",int(b.get("id",0)))
	wrapper.rotation_degrees.y=float(b["rotation"])
	if building_connection(b)!="":
		make_connected_piece(wrapper,b,ghost)
		wrapper.set_meta("pick_height",.12 if building_connection(b)=="floor" else .65 if building_connection(b)=="crop" else 1.18)
		return wrapper
	var model:Node3D
	if r["asset"]=="watch_relief":
		model=WatchStone.new(true)
	elif r["asset"]=="vigil_lantern":
		model=VigilLantern.new()
	elif r["asset"]=="coral_lantern":
		model=TideCoral.new("coral_lantern")
	else:
		var path:="res://world/assets/"+str(r["asset"])+".glb"
		if not ResourceLoader.exists(path):path="res://menu_assets/"+str(r["asset"])+".glb"
		model=load(path).instantiate()
	wrapper.add_child(model)
	if not ghost:landscape.dress_building(model,r["asset"]=="bench")
	var meshes:=model.find_children("*","MeshInstance3D",true,false)
	var bounds:=AABB()
	var first:=true
	for child in meshes:
		var m:=child as MeshInstance3D
		var relative:=wrapper.global_transform.affine_inverse()*m.global_transform
		var a:=relative*m.get_aabb()
		bounds=a if first else bounds.merge(a)
		first=false
	if not first:
		var ratio:=minf(float(r["width"])/maxf(.01,bounds.size.x),float(r["depth"])/maxf(.01,bounds.size.z))*.9
		model.scale=Vector3.ONE*ratio
		model.position=Vector3(-bounds.get_center().x,-bounds.position.y,-bounds.get_center().z)*ratio
	wrapper.set_meta("pick_height",maxf(1,bounds.size.y*model.scale.y))
	if ghost:
		var mat:=StandardMaterial3D.new()
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color=Color(.36,.85,.55,.48) if valid_build_preview(b) else Color(.92,.26,.25,.48)
		for child in meshes:
			var m:=child as MeshInstance3D
			m.material_override=mat
		plot_plane(wrapper,Vector2(r["width"],r["depth"]),Vector3(0,.025,0),Color("#59b57f") if valid_build_preview(b) else Color("#bb5e51"))
	else:
		var body:=StaticBody3D.new()
		body.collision_layer=1
		body.collision_mask=0
		var shape:=CollisionShape3D.new()
		var box:=BoxShape3D.new()
		box.size=Vector3(r["width"],maxf(1,bounds.size.y*model.scale.y),r["depth"])
		shape.shape=box
		shape.position.y=box.size.y*.5
		body.add_child(shape)
		wrapper.add_child(body)
	return wrapper

func clear_build_preview()->void:
	if is_instance_valid(building_preview):
		building_preview.queue_free()
		building_preview=null

func show_build_preview(b:Dictionary)->void:
	clear_build_preview()
	if instance_id!="" and is_instance_valid(residence_root) and building_catalog.has(b.get("recipe","")):
		building_preview=make_building(residence_root,b,true)

func building_connection(b:Dictionary)->String:
	return str(building_catalog.get(b.get("recipe",""),{}).get("connection",""))

func snap_build_position(b:Dictionary,raw:Vector2)->Vector2:
	var result:=raw.round()
	var best:=.85
	var connection:=building_connection(b)
	if connection=="":return result
	var h:=building_half(b)
	for other in buildings:
		if int(b.get("id",0))>0 and int(other["id"])==int(b["id"]):continue
		if building_connection(other)!=connection:continue
		var q:=Vector2(other["x"],other["z"])
		var ext:=h+building_half(other)
		for offset in [Vector2(ext.x,0),Vector2(-ext.x,0),Vector2(0,ext.y),Vector2(0,-ext.y)]:
			var candidate:Vector2=(q+offset).round()
			var trial:=b.duplicate()
			trial["x"]=int(candidate.x)
			trial["z"]=int(candidate.y)
			var distance:=raw.distance_to(candidate)
			if distance<best and valid_build_preview(trial):
				best=distance
				result=candidate
	return result

func piece_box(parent:Node3D,at:Vector3,dimensions:Vector3,color:Color)->MeshInstance3D:
	var n:=MeshInstance3D.new()
	var mesh:=BoxMesh.new()
	mesh.size=dimensions
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=color
	mat.roughness=.93
	if color.a<1:mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material=mat
	n.mesh=mesh
	if color.a==1. and is_instance_valid(landscape) and parent.has_meta("building_id"):
		if color in [Color("#725033"),Color("#9c8d61")]:
			var dirt:=StandardMaterial3D.new()
			dirt.albedo_texture=preload("res://world/visual/trail_assets/sand_color.webp")
			dirt.albedo_color=color.lightened(.21)
			dirt.uv1_triplanar=true
			dirt.uv1_scale=Vector3.ONE*.65
			n.material_override=dirt
		elif color in [Color("#a77c4d"),Color("#b58a59"),Color("#93663f"),Color("#af8051")]:
			n.material_override=landscape.wood(color,dimensions.x>dimensions.y)
	n.position=at
	parent.add_child(n)
	return n

func fence_ends(b:Dictionary)->Array[Vector2]:
	var center:=Vector2(b["x"],b["z"])
	var axis:=Vector2(0,1) if int(b["rotation"])%180==90 else Vector2(1,0)
	return [center-axis*1.5,center+axis*1.5]

func make_connected_piece(wrapper:Node3D,b:Dictionary,ghost:bool)->void:
	var valid:=valid_build_preview(b) if ghost else true
	var tint:=Color(.36,.85,.55,.48) if valid else Color(.92,.26,.25,.48)
	if building_connection(b) in ["crop","pen"]:
		var size:=Vector2(3,3) if building_connection(b)=="crop" else Vector2(4,4)
		piece_box(wrapper,Vector3(0,.09,0),Vector3(size.x,.18,size.y),tint if ghost else Color("#725033") if building_connection(b)=="crop" else Color("#9c8d61"))
		var color:=tint if ghost else Color("#a77c4d")
		for v in [-1,1]:
			piece_box(wrapper,Vector3(0,.23,v*(size.y*.5-.1)),Vector3(size.x,.30,.18),color)
			piece_box(wrapper,Vector3(v*(size.x*.5-.1),.23,0),Vector3(.18,.30,size.y),color)
		if building_connection(b)=="pen":
			for v in [-1,1]:
				for y in [.5,1.0]:
					piece_box(wrapper,Vector3(0,y,v*1.9),Vector3(4,.13,.14),color)
					piece_box(wrapper,Vector3(v*1.9,y,0),Vector3(.14,.13,4),color)
			for x in [-1.9,1.9]:
				for z in [-1.9,1.9]:piece_box(wrapper,Vector3(x,.6,z),Vector3(.18,1.2,.18),color)
		if not ghost:
			var body:=StaticBody3D.new()
			body.collision_layer=1
			body.collision_mask=0
			var shape:=CollisionShape3D.new()
			var collider:=BoxShape3D.new()
			collider.size=Vector3(size.x,.5 if building_connection(b)=="crop" else 1.2,size.y)
			shape.shape=collider
			shape.position.y=collider.size.y*.5
			body.add_child(shape)
			wrapper.add_child(body)
		return
	if building_connection(b)=="floor":
		if b["recipe"] in ["quartz_floor","obsidian_floor"]:
			var obsidian:bool=b["recipe"]=="obsidian_floor"
			var grout:=Color("#524b4c") if obsidian else Color("#65686a")
			var light_tile:=Color("#4d485b") if obsidian else Color("#d2cfc5")
			var dark_tile:=Color("#393644") if obsidian else Color("#bcbbb5")
			piece_box(wrapper,Vector3(0,.022,0),Vector3(2,.044,2),tint if ghost else grout)
			for x in [-.5,.5]:
				for z in [-.5,.5]:
					var color:=tint if ghost else light_tile if x==z else dark_tile
					piece_box(wrapper,Vector3(x,.047,z),Vector3(.97,.054,.97),color)
			return
		for i in range(5):
			var color:=tint if ghost else Color("#a77c4d") if i%2==0 else Color("#b58a59")
			piece_box(wrapper,Vector3(-.8+i*.4,.035,0),Vector3(.4,.07,2),color)
		return
	var wood:=tint if ghost else Color("#93663f")
	var rail:=tint if ghost else Color("#af8051")
	for y in [.42,.86]:
		piece_box(wrapper,Vector3(0,y,0),Vector3(3,.14,.16),rail)
	for x in [-1.5,0,1.5]:
		piece_box(wrapper,Vector3(x,.59,0),Vector3(.18,1.18,.18),wood)
	# Join endpoints to adjacent fence center-lines, including perpendicular corners.
	for end in fence_ends(b):
		for other in buildings:
			if building_connection(other)!="fence" or (int(b.get("id",0))>0 and int(other["id"])==int(b["id"])) or (other["x"]==b["x"] and other["z"]==b["z"]):continue
			var ends:=fence_ends(other)
			var nearest:=Geometry2D.get_closest_point_to_segment(end,ends[0],ends[1])
			var distance:=end.distance_to(nearest)
			if distance<.01 or distance>.76:continue
			var a:Vector3=wrapper.to_local(Vector3(1000+end.x,0,end.y))
			var z:Vector3=wrapper.to_local(Vector3(1000+nearest.x,0,nearest.y))
			for y in [.42,.86]:
				var bridge:=piece_box(wrapper,(a+z)*.5+Vector3(0,y,0),Vector3(distance,.14,.16),rail)
				bridge.rotation.y=-atan2(z.z-a.z,z.x-a.x)
	if not ghost:
		var body:=StaticBody3D.new()
		body.collision_layer=1
		body.collision_mask=0
		var shape:=CollisionShape3D.new()
		var collider:=BoxShape3D.new()
		collider.size=Vector3(3,1.18,1)
		shape.shape=collider
		shape.position.y=.59
		body.add_child(shape)
		wrapper.add_child(body)

func building_by_id(id:int)->Dictionary:
	for b in buildings:
		if int(b["id"])==id:return b
	return {}

func building_at_screen(point:Vector2)->int:
	if not is_instance_valid(building_root) or not is_instance_valid(camera):return 0
	var ray:=camera.project_ray_origin(point)
	var direction:=camera.project_ray_normal(point)
	var nearest:=INF
	var chosen:=0
	for node in building_root.get_children():
		var id:=int(node.get_meta("building_id",0))
		var b:=building_by_id(id)
		if b.is_empty():continue
		var r:Dictionary=building_catalog[b["recipe"]]
		var height:=float(node.get_meta("pick_height",1.0))
		var box:=AABB(Vector3(-float(r["width"])*.5,0,-float(r["depth"])*.5),Vector3(r["width"],height,r["depth"]))
		var transform:Transform3D=node.global_transform.affine_inverse()
		var hit:Variant=box.intersects_ray(transform*ray,transform.basis*direction)
		if hit is Vector3:
			var world_hit:Vector3=node.global_transform*hit
			var distance:float=ray.distance_to(world_hit)
			if distance<nearest:
				nearest=distance
				chosen=id
	return chosen

func show_building_selection(id:int)->void:
	selected_building_id=id
	if is_instance_valid(building_selection):
		building_selection.queue_free()
		building_selection=null
	var b:=building_by_id(id)
	if b.is_empty() or not is_instance_valid(residence_root):return
	building_selection=Node3D.new()
	residence_root.add_child(building_selection)
	building_selection.position=Vector3(b["x"],.12,b["z"])
	var h:=building_half(b)
	var color:=Color("#f9cf65")
	for side in [-1,1]:
		piece_box(building_selection,Vector3(0,0,side*h.y),Vector3(h.x*2+.1,.08,.09),color)
		piece_box(building_selection,Vector3(side*h.x,0,0),Vector3(.09,.08,h.y*2+.1),color)

func farm_slot(id:int)->Dictionary:
	for slot in farm:
		if int(slot["building_id"])==id:return slot
	return {}

func apply_farm(value:Array)->void:
	farm=value.duplicate(true)
	if not is_instance_valid(farm_root):return
	var signature:Array=[]
	for slot in farm:signature.append([slot["building_id"],slot["product"],slot["status"],slot["stage"],building_by_id(int(slot["building_id"]))])
	var key:=JSON.stringify(signature)
	if key==farm_signature:return
	farm_signature=key
	for child in farm_root.get_children():
		farm_root.remove_child(child)
		child.queue_free()
	for slot in farm:
		var b:=building_by_id(int(slot["building_id"]))
		if b.is_empty():continue
		var parent:=Node3D.new()
		farm_root.add_child(parent)
		parent.position=Vector3(b["x"],.18,b["z"])
		parent.rotation_degrees.y=float(b["rotation"])
		if slot["kind"]=="crop":
			var stage:=int(slot["stage"])
			if stage==0:
				for x in [-.8,0,.8]:
					for z in [-.8,0,.8]:piece_box(parent,Vector3(x,.05,z),Vector3(.12,.08,.12),Color("#dcb775"))
				continue
			var path:="res://world/assets/"+str(slot["product"])+".glb"
			var model:PackedScene=load(path)
			for x in [-.8,0,.8]:
				for z in [-.8,0,.8]:
					var crop:Node3D=model.instantiate()
					parent.add_child(crop)
					crop.position=Vector3(x,0,z)
					crop.scale=Vector3.ONE*(.22 if stage==1 else .40 if stage==2 else .62)
		else:
			var pig:Node3D=preload("res://world/forest_assets/pig.glb").instantiate()
			parent.add_child(pig)
			pig.position=Vector3(0,0,.2)
			pig.scale=Vector3.ONE*.72
			for ap in pig.find_children("*","AnimationPlayer",true,false):
				for clip in ap.get_animation_list():
					if str(clip).to_lower().contains("idle"):
						ap.play(clip)
						break
		if int(slot["stage"])==3:
			var marker:=Label3D.new()
			marker.text="PRONTO"
			marker.font=GameFonts.ui()
			marker.font_size=24
			marker.pixel_size=.008
			marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			marker.modulate=Color("#f9d77c")
			marker.position=Vector3(0,1.8,0)
			parent.add_child(marker)
