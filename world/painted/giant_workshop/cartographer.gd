extends Node3D
# Esqueleto original de mara.glb. A cartógrafa acompanha o plano sem sair da mesa.
var rig: Skeleton3D
var cabeca: int
var base: Transform3D

func _ready():
	var modelo = preload("mara.scn").instantiate()
	add_child(modelo)
	rig = modelo.find_children("*","Skeleton3D",true,false)[0]
	rig.reset_bone_poses()
	inclinar("Spine02",Vector3(.095,0,0))
	apontar("RightArm","RightForeArm",Vector3(-.45,-1.,.43))
	apontar("RightForeArm","RightHand",Vector3(.53,-.42,1.))
	apontar("LeftArm","LeftForeArm",Vector3(.24,-1.,.11))
	apontar("LeftForeArm","LeftHand",Vector3(-.36,-.87,.52))
	cabeca = rig.find_bone("Head")
	base = rig.get_bone_global_pose(cabeca)
	acompanhar(0.)

func inclinar(osso,angulo):
	var i = rig.find_bone(osso)
	var g = rig.get_bone_global_pose(i)
	g.basis = Basis.from_euler(angulo)*g.basis
	rig.set_bone_global_pose(i,g)

func apontar(osso,filho,direcao):
	var i = rig.find_bone(osso)
	var g = rig.get_bone_global_pose(i)
	var atual = g.origin.direction_to(rig.get_bone_global_pose(rig.find_bone(filho)).origin)
	g.basis = Basis(Quaternion(atual,direcao.normalized()))*g.basis
	rig.set_bone_global_pose(i,g)

func acompanhar(t):
	var mapa = smoothstep(2.7,3.8,t)
	var caju = smoothstep(6.7,8.5,t)
	var sim = sin((t-8.8)*5.)*exp(-absf(t-9.3)*2.)
	var g = base
	g.basis = Basis.from_euler(Vector3(.18+.14*(mapa-caju)+.07*sim,
		-.26+.34*mapa+.29*caju,.035*sin(t*1.6)))*base.basis
	rig.set_bone_global_pose(cabeca,g)
