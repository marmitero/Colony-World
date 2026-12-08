extends Node3D
## A shared pole mesh and bulb material, with local lights that fade with the daylight cycle.

const Pole = preload("res://world/visual/street_assets/cw_street_lamp_01.glb")
const BRAVAMAR_SITES: Array[Vector2] = [
	# West gate, Botica and the approach to the mill.
	Vector2(-43,-6.2), Vector2(-33,-5.8), Vector2(-20,-2.85), Vector2(-29.75,-26.5),
	# Plaza, Pousada and the northern fork beside the Guild House.
	Vector2(-11,-8.7), Vector2(-5,-17.5), Vector2(-11.5,-25.5),
	Vector2(4.8,-29.6), Vector2(4.1,-38.0), Vector2(-1.5,-49.0),
	# Forge, travel house and east gate.
	Vector2(14,-14.75), Vector2(17.5,-7.5), Vector2(27.8,-2.2), Vector2(41,-5.2),
	# Market, southern loop and the land approach to the docks.
	Vector2(-24,10.2), Vector2(-11.7,11.1), Vector2(4.2,13.7),
	Vector2(18.6,9.3), Vector2(-5.4,18.2), Vector2(5.6,22.7),
]
const BULB_HEIGHT := 3.264
const WARM := Color("#ffd5a1")

var lights: Array[SpotLight3D] = []
var bulb: StandardMaterial3D
var glass: StandardMaterial3D
var previous_glow := -1.0

func setup(sites: Array[Vector2], ground_height: Callable) -> void:
	for site in sites:
		var pole := Pole.instantiate() as Node3D
		add_child(pole)
		pole.position = Vector3(site.x, ground_height.call(site), site.y)
		dress_lantern(pole)
		var light := SpotLight3D.new()
		light.position.y = BULB_HEIGHT
		light.rotation_degrees.x = -90.0
		light.light_color = WARM
		light.light_specular = .22
		light.spot_range = 11.0
		light.spot_angle = 65.0
		light.spot_attenuation = 1.35
		light.spot_angle_attenuation = .58
		light.hide()
		pole.add_child(light)
		lights.append(light)

func dress_lantern(pole: Node3D) -> void:
	for part: MeshInstance3D in pole.find_children("*","MeshInstance3D",true,false):
		for index in part.mesh.get_surface_count():
			var source := part.get_active_material(index) as StandardMaterial3D
			if source == null:
				continue
			if source.resource_name.ends_with("_bulb"):
				if bulb == null:
					bulb = source.duplicate() as StandardMaterial3D
					bulb.emission_enabled = true
					bulb.emission = WARM
				part.set_surface_override_material(index, bulb)
			elif source.resource_name.ends_with("_glass"):
				if glass == null:
					glass = source.duplicate() as StandardMaterial3D
					glass.emission_enabled = true
					glass.emission = WARM
				part.set_surface_override_material(index, glass)

func update(daylight: float, focus: Vector2, low: bool) -> void:
	var glow := 1.0 - smoothstep(.10, .58, daylight)
	if not is_equal_approx(previous_glow, glow):
		previous_glow = glow
		bulb.emission_energy_multiplier = 2.7 * glow
		glass.emission_energy_multiplier = .35 * glow
	var near := 19.0 if low else 27.0
	var far := 27.0 if low else 39.0
	for light in lights:
		var at := light.global_position
		var distance := focus.distance_to(Vector2(at.x, at.z))
		var strength := glow * (1.0 - smoothstep(near, far, distance))
		light.visible = strength > .002
		if light.visible:
			light.light_energy = strength * (3.6 if low else 4.1)
