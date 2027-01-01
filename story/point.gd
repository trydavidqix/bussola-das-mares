extends RefCounted
## Lê o ponto gravado de um capítulo. Devolve null se não houver nenhum válido.

static func ler(ficheiro: String, trechos) -> Variant:
	var cfg := ConfigFile.new()
	if cfg.load(ficheiro)!=OK: return null
	var e = cfg.get_value("jogo","ponto",{})
	if e is Dictionary and e.get("trecho") in trechos and e.get("bagagem") is Dictionary: return e
	return null
