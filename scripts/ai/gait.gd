extends Node3D
const Art = preload("res://scripts/ai/animal_art.gd")
const G = preload("res://scripts/world/geometry.gd")
const Field = preload("res://scripts/world/height_field.gd")
const HIPS := [Vector3(.054,.163,.102),Vector3(.152,1.04,.483),Vector3(.106,.667,.367),Vector3(.231,.851,.473)]
const FOOT_HEIGHT := [.022,.05,.044,.083]
const REACH := [.098,.382,.271,.36]
var species: int
var body: MeshInstance3D
var head: MeshInstance3D
var tail: MeshInstance3D
var legs: Array[MeshInstance3D]=[]
var elapsed := 0.
var stride := 0.
var motion := 0.
var nod := 0.

func setup(kind: int) -> void:
	species=kind
	body=G.put(self,Art.shape(kind,"body"),113.)
	head=G.put(self,Art.shape(kind,"head"),113.)
	tail=G.put(self,Art.shape(kind,"tail"),113.)
	for i in 4:
		for part: String in ["thigh","shin","ankle","foot"]:
			legs.append(G.put(self,Art.shape(kind,part),113.))
	pose(null,0.,0.,false,false)

func link(id: int, upper: Vector3, lower: Vector3) -> void:
	var delta := upper-lower
	var y := delta.normalized()
	var z := Vector3.RIGHT.cross(y).normalized()
	var x := y.cross(z)
	legs[id].transform=Transform3D(Basis(x,delta,z),upper)

func pose(field: Field,dt: float,speed: float,alert: bool,attacking: bool) -> void:
	elapsed+=dt
	var hip: Vector3=HIPS[species]
	var reach: float=REACH[species]
	var small := species==Art.HARE
	motion=move_toward(motion,minf(speed*1.6,1.),dt*6.)
	stride+=minf(speed/reach*1.43,24.)*dt
	var hop := maxf(0.,sin(stride)) if small else 0.
	var offset := motion*(hop*.136 if small else absf(sin(stride))*.041)
	body.position.y=offset+sin(3.*elapsed)*hip.y*.008
	nod=lerpf(nod,.16 if alert else -.18,1.-exp(-dt*5.))
	var pulse := maxf(0.,sin(elapsed*7.)) if attacking else 0.
	head.position=Art.HEAD[species]+Vector3.UP*(offset+hip.y*(nod*.26+cos(elapsed*2.)*.015))-Vector3.BACK*pulse*.105
	head.rotation.x=nod+.037*sin(elapsed*2.4)+motion*.047*cos(stride)-pulse*.31
	head.rotation.y=sin(elapsed*1.51)*(.026 if alert else .263)
	tail.position=Art.TAIL[species]+body.position
	tail.rotation.y=.21*sin(elapsed*2.8)+.28*motion*sin(stride)
	tail.rotation.x=motion*(-.51 if species==Art.WOLF else -.16)
	var transform_world := global_transform
	for i in 4:
		var front := i<2
		var side := 1. if i%2==0 else -1.
		var phase := stride+(PI if i in [0,3] else 0.)
		if small: phase=stride+(.52 if front else PI)
		var origin := Vector3(hip.x*side,hip.y,(-hip.z if front else hip.z))
		var foot := Vector3(origin.x*1.09,FOOT_HEIGHT[species],origin.z)
		foot.z+=reach*motion*cos(phase)
		foot.y+=motion*maxf(sin(phase),0.)*reach*.41
		if small: foot.y+=hop*.079*motion
		if field:
			var w := transform_world*foot
			var h := field.surface(w.x,w.z)-transform_world.origin.y
			foot.y+=clampf(h,-hip.y*.34,hip.y*.32)
		origin+=body.position
		var middle := origin.lerp(foot,.43)+Vector3.BACK*hip.y*(.079 if front else -.198)
		var ankle := origin.lerp(foot,.71)+Vector3.BACK*hip.y*(-.024 if front else .091)
		link(i*4,origin,middle)
		link(i*4+1,middle,ankle)
		link(i*4+2,ankle,foot)
		legs[i*4+3].position=foot
