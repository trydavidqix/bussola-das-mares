extends "res://world/solid_room.gd"

var fogo_luz:OmniLight3D
var contato:=PlaneMesh.new()
var labaredas: MeshInstance3D
var velas: OmniLight3D
var acucar := Vector3(0,.775,.22)
var confete
var sopro:MeshInstance3D
func sombra(grupo:Node3D,p:Vector3,w:float,d:float) -> MeshInstance3D:
	var mancha:=MeshInstance3D.new()
	mancha.mesh=contato
	mancha.position=p+Vector3.UP*.004
	mancha.scale=Vector3(w,1.,d)
	mancha.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grupo.add_child(mancha)
	return mancha


func lume(p:Vector3,tom:Color,forca:float,raio:float,pai:Node3D=self) -> OmniLight3D:
	var l:=OmniLight3D.new()
	l.position=p
	l.light_color=tom
	l.light_energy=forca
	l.omni_range=raio
	l.omni_attenuation=1.07
	pai.add_child(l)
	if not fogo_luz: fogo_luz=l
	return l


func soprar(t:float) -> void:
	labaredas.hide()
	velas.hide()
	confete.visible=t<7.5
	if not confete.visible: return
	var m:MultiMesh=confete.multimesh
	for i in m.instance_count:
		var a:=i*2.39
		var u:=maxf(0.,t-float(i%9)*.082)
		var k:float=1.-exp(-u*2.38)
		var r:=k*(.64+.46*(i%6))
		var h:=.51+k*(1.68+.338*(i%5))-u*(.625+.211*sin(a))
		var p:=Vector3(sin(a)*r+.16*sin(a+u*2.),h,cos(a)*r*.69)
		var tam:=maxf(.001,k*(1.-smoothstep(4.5,7.4,t))*smoothstep(-.74,-.45,h))
		m.set_instance_transform(i,Transform3D(Basis(Vector3(1,.5,.5).normalized(),a+u*3.).scaled(Vector3.ONE*tam),acucar+p))


func vento(t:float) -> void:
	sopro.visible=t>.19 and t<.69
	if not sopro.visible: return
	var k:=smoothstep(.19,.69,t)
	sopro.position=Vector3(0,1.348-.064*k,-.297+.318*k)
	sopro.scale=Vector3.ONE*maxf(.001,sin(k*PI))
