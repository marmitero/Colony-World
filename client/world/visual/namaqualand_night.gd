extends RefCounted
## Relative linear RGB from high sky, the horizon and the brightest broad sector.

const Overcast := [Vector3(.357,.548,1.0),Vector3(.399,.574,1.0),Vector3(.349,.543,1.0)]
const Clear := [Vector3(.924,.958,1.0),Vector3(1.0,.861,.758)]
const Moonlit := [Vector3(.453,.657,1.0),Vector3(.586,.724,1.0),Vector3(.542,.715,1.0)]

static func cloud_cover(seconds:float)->float:
	# The weather period differs from the length of the day so successive evenings can differ.
	var phase:=fposmod(seconds,5400.0)*TAU/5400.0
	var density:=.51-.34*cos(phase)-.21*sin(phase*3.0+.48)
	return smoothstep(.29,.84,density)

static func moon_exposure(elevation:float,cover:float)->float:
	return smoothstep(.02,.67,elevation)*(1.0-cover*.78)
