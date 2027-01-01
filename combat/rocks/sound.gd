extends Node
## Mantém a chamada usada pela arena, inclusive altura e ganho relativos.
func tocar(nome: String, altura := 1., db := -5.) -> void:
	var arena := get_parent()
	var origem: Node3D = arena.get("fera")
	if nome == "caju": origem = arena.get("caju")
	if nome in ["aco","passo","aparar","escudo"]: origem = arena.get("menino")
	var pos := origem.global_position if is_instance_valid(origem) else Vector3.INF
	var evento: String = {"pedra":"pedra_impacto","queda":"queda_golpe","passo":"pegar","caju":"mico_aviso"}.get(nome,nome)
	SomDaCena.tocar(evento,pos,db+4.,altura)
