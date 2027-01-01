extends CameraOrbital
## No túnel o teto limita a altura. O próprio braço retrai na curva
## sem a compensação vertical usada para enxergar por cima de rochas.
func _proteger_lente(dt: float, corda_manual: float = 0.) -> void:
	if alvo and alvo.global_position.x>500:
		if _comprimento>=0.: _limpar_lente()
		braco.spring_length = minf(braco.spring_length,2.1)
		return
	# O vão das raízes abre para oeste. A copa cobre a linha de visão
	# vertical, por isso enquadramos o tronco pela abertura lateral.
	if alvo:
		var p := alvo.global_position
		if p.x<59.8 and p.distance_to(Vector3(60.6,10,-105.35))<5.4:
			if _comprimento>=0.: _limpar_lente()
			braco.spring_length = minf(braco.spring_length,3.2)
			return
	super(dt,corda_manual)

