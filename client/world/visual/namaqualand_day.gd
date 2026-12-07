extends RefCounted
## Relative linear RGB from elevated sky, haze above the horizon and the brightest horizon sector.

const OpenSky := [Vector3(.183,.365,1.0),Vector3(.312,.476,1.0),Vector3(.630,.680,1.0)]
const DryRoad := [Vector3(.327,.568,1.0),Vector3(.517,.745,1.0),Vector3(1.0,.933,.728)]
const Dawn1 := [Vector3(.403,.586,1.0),Vector3(.587,.696,1.0),Vector3(.761,.795,1.0)]
const Sunrise1 := [Vector3(.447,.633,1.0),Vector3(.878,.881,1.0),Vector3(1.0,.885,.892)]
const Sunrise2 := [Vector3(.567,.713,1.0),Vector3(1.0,.953,.949),Vector3(1.0,.801,.630)]

static func weight(hour:float)->float:
	return smoothstep(4.76,5.62,hour)*(1.0-smoothstep(15.2,17.10,hour))

static func sample(hour:float,dry:float)->Array[Vector3]:
	var first_light:=smoothstep(5.60,6.34,hour)
	var golden_hour:=smoothstep(6.12,7.24,hour)
	var clear_day:=smoothstep(7.17,9.75,hour)
	var result:Array[Vector3]=[]
	for band in 3:
		var dawn:Vector3=Dawn1[band].lerp(Sunrise1[band],first_light).lerp(Sunrise2[band],golden_hour)
		var day:Vector3=OpenSky[band].lerp(DryRoad[band],dry*.51)
		result.append(dawn.lerp(day,clear_day))
	return result
