extends LivroBrasoes

const SOL = 1

func abrir():
	super()
	_titulo_mapa.text = "Selo dourado"
	_brasao_mapa.indice = SOL

func direcao_ajuda() -> int:
	return signi(SOL-pagina_atual) if erros>=3 and not _resolvendo else 0

func _aplicar_conteudo_dupla(idx: int):
	super(idx)
	if idx == SOL: _lbl_reino.text = "Reino do Sol"

func _tentar_escolher():
	if not aberto or _resolvendo: return
	if esta_virando(): _livro.concluir_virada_agora()
	if pagina_atual == SOL:
		_iniciar_acerto()
		_brasao_voo_mapa.indice = SOL
		_brasao_voo_livro.indice = SOL
		_lbl_acerto.text = "Reino do Sol!"
	else:
		erros += 1
		_texto_dica = "Procure o sol sozinho, sem a torre."
		_mostrar_dica = true
		_lbl_dica.text = _texto_dica
		_caixa_dica.show()
		_tempo_abano = DURACAO_ABANO
		efeito.emit(&"errado")
		_atualizar_destaques()
