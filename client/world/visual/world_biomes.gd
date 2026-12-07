extends RefCounted
## Regional color targets and shared terrain colors at surveyed land routes.

const BIOMES := [
	[Color("#ffe0b8"), Color("#e0e6df"), Vector2(48,105)], # Settlements
	[Color("#dfe9be"), Color("#d5e2cc"), Vector2(43,101)], # Woodland
	[Color("#f4e2a4"), Color("#e4e5bf"), Vector2(52,115)], # Open fields
	[Color("#ffd3a4"), Color("#e4cabb"), Vector2(49,108)], # Ore and dry uplands
	[Color("#e9e6bf"), Color("#c4d9cf"), Vector2(38,99)],  # Wetlands
	[Color("#fff0d0"), Color("#c9dfe2"), Vector2(54,121)], # Sandy coast and open water
	[Color("#e5dcc5"), Color("#c1cddd"), Vector2(25,86)],  # Sheltered fog
	[Color("#e1d4bc"), Color("#aebed3"), Vector2(49,110)], # Exposed cliffs
	[Color("#e8be99"), Color("#bdb1bc"), Vector2(34,94)],  # Volcanic basin
]
const PROFILES := {
	"bravamar":0, "bosque":1, "prado":2, "ferrugem":3,
	"corredor":2, "baixio":3, "forjaponte":0, "encosta":3, "muralha":3,
	"recanto":2, "mata_sal":1, "vigilia_alta":0, "passagem_cedros":1,
	"varzea":4, "charco":4, "porto_junco":5, "costa_mares":5,
	"farol_vigilia":5, "ancoradouro_nevoa":6, "costa_cortante":7,
	"escarpa_vento":7, "coroa_ilha":7, "ruinas_vigia":1, "jardim_coral":5,
	"falesias_trovao":7, "vale_abismo":8, "ponta_tempestade":7, "alto_mar":5,
}
const ATLAS_ORIGIN := Vector2(-880,-1000)
const ATLAS_SIZE := Vector2i(816,512)
const TEXEL_METERS := 4.0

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

# Shared accents mix the neighboring soil palettes at the actual passages.
const JOIN_TINTS := [
	Color("#789353"), Color("#87964f"), Color("#9ca558"), Color("#938d59"),
	Color("#8e895f"), Color("#93835c"), Color("#987657"), Color("#849653"),
	Color("#93905e"), Color("#7e845c"), Color("#7e8e62"), Color("#718a58"),
	Color("#708a54"), Color("#6f8456"), Color("#7f8963"), Color("#8e9367"),
	Color("#889172"), Color("#868a6c"), Color("#777f67"), Color("#78836e"),
	Color("#84886b"), Color("#767a66"), Color("#828a6e"), Color("#83816c"),
	Color("#7c7764"), Color("#807966"),
]

var grade:Image
var texture:ImageTexture

static func profile(region:String)->Array:
	return BIOMES[PROFILES.get(region,0)]

func build_grade()->void:
	grade=Image.create_empty(ATLAS_SIZE.x,ATLAS_SIZE.y,false,Image.FORMAT_RGBA8)
	grade.fill(Color(.5,.54,.37,0.0))
	for index in JOINS.size():
		var join:Array=JOINS[index]
		var center:=Vector2(join[1],join[2])
		var axis:=Vector2(join[3],join[4])
		var cell:=Vector2i(((center-ATLAS_ORIGIN)/TEXEL_METERS).floor())
		for z in range(maxi(0,cell.y-13),mini(ATLAS_SIZE.y,cell.y+14)):
			for x in range(maxi(0,cell.x-13),mini(ATLAS_SIZE.x,cell.x+14)):
				var point:=ATLAS_ORIGIN+(Vector2(x,z)+Vector2.ONE*.5)*TEXEL_METERS
				var delta:=point-center
				var across:=delta.dot(axis)
				var along:=delta.cross(axis)
				var distance:=Vector2(across*.86,along).length()
				var strength:=1.0-smoothstep(6.0,43.0,distance)
				if strength>grade.get_pixel(x,z).a:
					grade.set_pixel(x,z,Color(JOIN_TINTS[index],strength))
	texture=ImageTexture.create_from_image(grade)

func grade_at(point:Vector2)->Color:
	var pixel:=Vector2i(((point-ATLAS_ORIGIN)/TEXEL_METERS).floor())
	if grade==null or not Rect2i(Vector2i.ZERO,ATLAS_SIZE).has_point(pixel):return Color.TRANSPARENT
	return grade.get_pixelv(pixel)

func bind_grade(material:ShaderMaterial)->void:
	material.set_shader_parameter("world_grade",texture)
	material.set_shader_parameter("world_grade_extent",Vector4(ATLAS_ORIGIN.x,ATLAS_ORIGIN.y,
		ATLAS_SIZE.x*TEXEL_METERS,ATLAS_SIZE.y*TEXEL_METERS))
