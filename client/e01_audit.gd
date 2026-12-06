extends SceneTree
## Photographic baseline using the game's three cameras and two graphics profiles.

const World = preload("res://world/bravamar.gd")
const Player = preload("res://world/player.gd")
const STATIONS = [
	["bravamar", Vector2(-12.5,-2), 90.0],
	["bosque", Vector2(-44.5,-2), 90.0],
	["prado", Vector2(-146,-4), 80.0],
	["porto", Vector2(7,29), 180.0],
	["canal", Vector2(-189,218), 90.0],
	["foz", Vector2(65,213), 260.0],
]

# X/Z at the contact and a unit vector along the approach.
const JOINS = [
	["bravamar-bosque", -47.5, -2, 1, 0], ["bosque-prado", -142.5, -4, 1, 0],
	["prado-corredor", -237.5, -22, 1, 0], ["corredor-baixio", -290, -22, 1, 0],
	["baixio-forjaponte", -340, -25, 1, 0], ["forjaponte-encosta", -402, -40, 1, 0],
	["encosta-muralha", -802, -40, 1, 0], ["bravamar-recanto", 47.5, -2, 1, 0],
	["recanto-ferrugem", 447.5, -3, 1, 0], ["ferrugem-mata", 542.5, -3, 1, 0],
	["mata-vigilia-alta", 942.5, 247, 1, 0], ["vigilia-alta-cedros", 1142.5, 260, 1, 0],
	["bosque-varzea", -106, 41.5, 0, 1], ["varzea-charco", -215, 441.5, 0, 1],
	["charco-junco", -375, 841.5, 0, 1], ["junco-costa", -475, 947, 1, 0],
	["farol-ancoradouro", 1907, -485, 1, 0], ["ancoradouro-costa-cortante", 1777, -568, 0, 1],
	["costa-cortante-escarpa", 1753, -750, 0, 1], ["escarpa-coroa", 1900, -894, 1, 0],
	["farol-ruinas", 2001, -593, 0, 1], ["ruinas-coroa", 2024, -660, 0, 1],
	["coroa-jardim", 2100, -772, 1, 0], ["jardim-falesias", 2280, -785, 0, 1],
	["falesias-vale", 2248, -909, 1, 0], ["vale-ponta", 2104, -907, 1, 0],
]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var samples := args == PackedStringArray(["--amostras"])
	if args.size() != 1 or (DisplayServer.get_name() == "headless" and not samples):
		push_error("Informe um diretório para as capturas e execute com renderização gráfica.")
		quit(1)
		return
	var output := ProjectSettings.globalize_path(args[0])
	if not samples and DirAccess.make_dir_recursive_absolute(output) != OK:
		quit(1)
		return
	var world := World.new()
	root.add_child(world)
	world.set_process(false)
	var player := Player.new()
	world.add_child(player)
	world.player = player
	player.setup(world, {}, {"x": -12.5, "z": -2}, "")
	player.set_physics_process(false)
	if samples:
		print("divisa,x,z,regiao_a,regiao_b,caminhaveis,diferenca_y_m")
		for join in JOINS:
			var at := Vector2(join[1], join[2])
			var axis := Vector2(join[3], join[4])
			var a := at - axis
			var b := at + axis
			var difference := absf(world.ground_at(a) - world.ground_at(b))
			print("%s,%s,%s,%s,%s,%s,%.3f" % [join[0],at.x,at.y,world.region_at(a.x,a.y),
				world.region_at(b.x,b.y),player.walkable(a) and player.walkable(b),difference])
		quit()
		return
	var failed := false
	for station in STATIONS:
		var at: Vector2 = station[1]
		world.map_id = world.region_at(at.x, at.y)
		player.position = Vector3(at.x, world.ground_at(at), at.y)
		world.update_visual_cells(at, true)
		world.shoreline.focus(at)
		var walkable := player.walkable(at)
		print("E01 ", station[0], " ", world.map_id, " ", at, " y=", player.position.y, " walkable=", walkable)
		failed = failed or not walkable
		for low in [false, true]:
			world.set_low_effects(low)
			for mode in range(3):
				world.set_camera_mode(mode)
				world.azimuth = station[2]
				world.set_focus(player.position, 27.0)
				world.coastal_reflection.update_reflection(world.camera, 1.0, not low)
				await process_frame
				await RenderingServer.frame_post_draw
				var name := "%s-%s-%d.jpg" % [station[0], "leve" if low else "normal", mode]
				var result := root.get_texture().get_image().save_jpg(output.path_join(name), .88)
				failed = failed or result != OK
	quit(1 if failed else 0)
